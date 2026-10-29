-- Day planner sync (phase 1b): life_categories, plan_blocks,
-- block_day_statuses.
--
-- 1. Creates the three tables (RLS, server_version and updated_at triggers,
--    indexes). block_day_statuses keeps one row per user, block and day.
-- 2. Adds public.sync_push_planner_v1(), which handles push operations for
--    the three tables (same checks and response shape as the reminder
--    branch of sync_push_v1, plus a natural-key conflict for a second status
--    row of the same block and day). Clients cannot call it directly.
-- 3. Patches the live public.sync_phase6_row_state (table list) and
--    public.sync_push_v1 (routes the planner tables to the new function).
-- 4. Patches the live public.sync_pull_v1 and
--    public.sync_bootstrap_restore_v2: they accept schemaVersion 2 and only
--    then return the planner tables. App builds up to 2.0.5+59 send no
--    schemaVersion (pull) or 1 (bootstrap) and reject unknown tables, so they
--    keep getting exactly what they get today.
--
-- Written from the live function definitions of 2026-10-28 (repo copies are
-- stale). Functions are patched by text replacement, like 0058/0059; every
-- anchor is checked first and the script stops before changing anything if
-- one is missing. Re-running the script is a no-op.

begin;

--------------------------------------------------------------------------------
-- 1. Tables
--------------------------------------------------------------------------------

create table if not exists public.life_categories (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  server_version bigint not null default nextval('public.sync_server_version_seq'::regclass),

  name text not null check (char_length(name) between 1 and 200),
  icon_key text not null default 'star' check (char_length(icon_key) between 1 and 50),
  color_key text not null default 'accent' check (char_length(color_key) between 1 and 50),
  sort_order integer not null default 0,
  is_archived boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create table if not exists public.plan_blocks (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  server_version bigint not null default nextval('public.sync_server_version_seq'::regclass),

  title text not null check (char_length(title) between 1 and 300),
  note text check (note is null or char_length(note) <= 2000),
  -- A built-in category key (ibadah, study, ...) or a life_categories id.
  category text not null check (char_length(category) between 1 and 100),
  start_anchor text not null check (start_anchor in ('fixed', 'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha')),
  start_minutes integer not null check (start_minutes between -1440 and 2880),
  end_anchor text not null check (end_anchor in ('fixed', 'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha')),
  end_minutes integer not null check (end_minutes between -1440 and 2880),
  weekdays_mask integer not null default 127 check (weekdays_mask between 0 and 127),
  on_date date,
  reminder_offset_minutes integer check (reminder_offset_minutes is null or reminder_offset_minutes between -1440 and 1440),
  sort_order integer not null default 0,
  is_archived boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

-- No foreign key to plan_blocks: a status may be pushed before its block.
create table if not exists public.block_day_statuses (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  server_version bigint not null default nextval('public.sync_server_version_seq'::regclass),

  block_id uuid not null,
  day date not null,
  status text not null check (status in ('done', 'partial', 'skipped')),
  note text check (note is null or char_length(note) <= 2000),
  metadata_json jsonb not null default '{}'::jsonb,

  constraint block_day_statuses_user_block_day_key unique (user_id, block_id, day)
);

do $$
declare
  t text;
begin
  foreach t in array array['life_categories', 'plan_blocks', 'block_day_statuses'] loop
    execute format('create index if not exists %I on public.%I (user_id, server_version)', t || '_user_id_server_version_idx', t);
    execute format('create index if not exists %I on public.%I (user_id, deleted_at)', t || '_user_id_deleted_at_idx', t);

    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', 'Users can select own ' || t, t);
    execute format('create policy %I on public.%I for select using (user_id = auth.uid())', 'Users can select own ' || t, t);
    execute format('drop policy if exists %I on public.%I', 'Users can insert own ' || t, t);
    execute format('create policy %I on public.%I for insert with check (user_id = auth.uid())', 'Users can insert own ' || t, t);
    execute format('drop policy if exists %I on public.%I', 'Users can update own ' || t, t);
    execute format('create policy %I on public.%I for update using (user_id = auth.uid()) with check (user_id = auth.uid())', 'Users can update own ' || t, t);
    execute format('drop policy if exists %I on public.%I', 'Users can delete own ' || t, t);
    execute format('create policy %I on public.%I for delete using (user_id = auth.uid())', 'Users can delete own ' || t, t);

    execute format('drop trigger if exists %I on public.%I', 'set_' || t || '_updated_at', t);
    execute format('create trigger %I before update on public.%I for each row execute function public.set_updated_at()', 'set_' || t || '_updated_at', t);
    execute format('drop trigger if exists %I on public.%I', 'set_' || t || '_server_version', t);
    execute format('create trigger %I before insert or update on public.%I for each row execute function public.sync_set_server_version()', 'set_' || t || '_server_version', t);
  end loop;
end;
$$;

--------------------------------------------------------------------------------
-- 2. Push for the planner tables
--------------------------------------------------------------------------------

create or replace function public.sync_push_planner_v1(request_body jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $function$
declare
  owner_user_id uuid := auth.uid();
  device_id uuid;
  operation jsonb;

  operation_id_text text;
  operation_uuid uuid;
  table_name text;
  record_remote_id_text text;
  record_remote_uuid uuid;
  operation_type text;
  payload jsonb;
  payload_remote_id_text text;
  base_version integer;
  existing_version integer;
  payload_version integer;
  server_state jsonb;
  twin_id uuid;

  created_at_value timestamptz;
  updated_at_value timestamptz;
  deleted_at_value timestamptz;
  block_uuid uuid;
  day_value date;
  on_date_value date;

  reject_code text;
  reject_message text;

  accepted jsonb := '[]'::jsonb;
  conflicts jsonb := '[]'::jsonb;
  rejected jsonb := '[]'::jsonb;

  k text;
  common_keys constant text[] := array['remote_id', 'remoteId', 'created_at', 'createdAt', 'updated_at', 'updatedAt', 'deleted_at', 'deletedAt', 'version'];
  category_keys constant text[] := array['name', 'icon_key', 'color_key', 'sort_order', 'is_archived', 'metadata_json'];
  block_keys constant text[] := array['title', 'note', 'category', 'start_anchor', 'start_minutes', 'end_anchor', 'end_minutes', 'weekdays_mask', 'on_date', 'reminder_offset_minutes', 'sort_order', 'is_archived', 'metadata_json'];
  status_keys constant text[] := array['block_id', 'day', 'status', 'note', 'metadata_json'];
  anchors constant text[] := array['fixed', 'fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_push_v1.' using errcode = '28000';
  end if;

  device_id := public.sync_phase6_try_uuid(request_body->>'deviceId');
  if device_id is null then
    raise exception 'sync_push_v1 requires a valid deviceId UUID' using errcode = '22023';
  end if;

  for operation in select value from jsonb_array_elements(coalesce(request_body->'operations', '[]'::jsonb))
  loop
    operation_id_text := operation->>'operationId';
    table_name := operation->>'tableName';
    record_remote_id_text := operation->>'recordRemoteId';
    operation_type := operation->>'operationType';
    operation_uuid := public.sync_phase6_try_uuid(operation_id_text);
    record_remote_uuid := public.sync_phase6_try_uuid(record_remote_id_text);
    base_version := null;
    existing_version := null;
    server_state := null;
    payload := null;
    twin_id := null;
    block_uuid := null;
    day_value := null;
    on_date_value := null;

    begin
      if table_name is null or table_name not in ('life_categories', 'plan_blocks', 'block_day_statuses') then
        raise exception using errcode = 'PL600', message = 'table_not_allowed', detail = 'Table is not a day planner table.';
      end if;

      for k in select jsonb_object_keys(operation) loop
        if k not in ('operationId', 'tableName', 'recordRemoteId', 'operationType', 'baseVersion', 'payload', 'payloadJson', 'createdAt') then
          raise exception using errcode = 'PL600', message = 'unknown_field', detail = 'Operation contains unknown fields.';
        end if;
      end loop;

      if operation_uuid is null then
        raise exception using errcode = 'PL600', message = 'invalid_operation_id', detail = 'operationId must be a UUID.';
      end if;
      if record_remote_uuid is null then
        raise exception using errcode = 'PL600', message = 'invalid_record_remote_id', detail = 'recordRemoteId must be a UUID.';
      end if;
      if operation_type is null or operation_type not in ('upsert', 'delete') then
        raise exception using errcode = 'PL600', message = 'operation_type_not_allowed', detail = 'operationType must be upsert or delete.';
      end if;

      -- A replayed operation is answered with the current row state.
      if exists (select 1 from public.sync_operation_log log where log.operation_id = operation_uuid and log.user_id = owner_user_id) then
        server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
        accepted := accepted || jsonb_build_array(public.sync_phase6_accepted_operation(operation_uuid, table_name, record_remote_uuid, coalesce(server_state, jsonb_build_object('serverVersion', 0, 'serverUpdatedAt', now(), 'serverPayloadJson', '{}'::jsonb))));
        continue;
      end if;

      if operation ? 'baseVersion' and operation->'baseVersion' <> 'null'::jsonb then
        if jsonb_typeof(operation->'baseVersion') <> 'number' then
          raise exception using errcode = 'PL600', message = 'invalid_base_version', detail = 'baseVersion must be an integer when provided.';
        end if;
        base_version := (operation->>'baseVersion')::integer;
      end if;

      if operation ? 'payload' then
        payload := operation->'payload';
      elsif operation ? 'payloadJson' and jsonb_typeof(operation->'payloadJson') = 'string' then
        begin
          payload := (operation->>'payloadJson')::jsonb;
        exception when others then payload := null;
        end;
      end if;

      if operation_type = 'upsert' and (payload is null or jsonb_typeof(payload) <> 'object') then
        raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'Payload must be a JSON object.';
      end if;
      if payload is not null and jsonb_typeof(payload) <> 'object' then
        payload := null;
      end if;
      if payload is not null and octet_length(payload::text) > 32768 then
        raise exception using errcode = 'PL600', message = 'payload_too_large', detail = 'Payload exceeds 32KB limit.';
      end if;

      if payload is not null then
        for k in select jsonb_object_keys(payload) loop
          if not (
            k = any (common_keys)
            or (table_name = 'life_categories' and k = any (category_keys))
            or (table_name = 'plan_blocks' and k = any (block_keys))
            or (table_name = 'block_day_statuses' and k = any (status_keys))
          ) then
            raise exception using errcode = 'PL600', message = 'unknown_payload_field', detail = 'Payload contains unknown field: ' || k;
          end if;
        end loop;

        payload_remote_id_text := coalesce(payload->>'remote_id', payload->>'remoteId');
        if payload_remote_id_text is not null and payload_remote_id_text <> record_remote_uuid::text then
          raise exception using errcode = 'PL600', message = 'remote_id_mismatch', detail = 'Payload remote_id/remoteId must match recordRemoteId.';
        end if;
      end if;

      if operation_type = 'upsert' then
        if table_name = 'life_categories' then
          if nullif(btrim(coalesce(payload->>'name', '')), '') is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'life_categories payload requires name.';
          end if;
        elsif table_name = 'plan_blocks' then
          if nullif(btrim(coalesce(payload->>'title', '')), '') is null or nullif(payload->>'category', '') is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'plan_blocks payload requires title and category.';
          end if;
          if not (coalesce(payload->>'start_anchor', '') = any (anchors)) or not (coalesce(payload->>'end_anchor', '') = any (anchors)) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid start_anchor or end_anchor.';
          end if;
          if coalesce(jsonb_typeof(payload->'start_minutes'), '') <> 'number' or coalesce(jsonb_typeof(payload->'end_minutes'), '') <> 'number' then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'plan_blocks payload requires start_minutes and end_minutes.';
          end if;
          if payload ? 'weekdays_mask' and jsonb_typeof(payload->'weekdays_mask') <> 'number' then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'weekdays_mask must be a number.';
          end if;
          if payload ? 'on_date' and jsonb_typeof(payload->'on_date') <> 'null' then
            if coalesce(payload->>'on_date', '') !~ '^\d{4}-\d{2}-\d{2}$' then
              raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'on_date must be YYYY-MM-DD.';
            end if;
            on_date_value := (payload->>'on_date')::date;
          end if;
        else
          block_uuid := public.sync_phase6_try_uuid(payload->>'block_id');
          if block_uuid is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'block_day_statuses payload requires a block_id UUID.';
          end if;
          if coalesce(payload->>'day', '') !~ '^\d{4}-\d{2}-\d{2}$' then
            raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'day must be YYYY-MM-DD.';
          end if;
          day_value := (payload->>'day')::date;
          if not (coalesce(payload->>'status', '') = any (array['done', 'partial', 'skipped'])) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid status.';
          end if;
        end if;
      end if;

      server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
      if server_state is not null then
        existing_version := (server_state->>'serverVersion')::integer;
      end if;
      if existing_version is not null and coalesce(base_version, 0) <> existing_version then
        conflicts := conflicts || jsonb_build_array(jsonb_build_object(
          'operationId', operation_uuid::text,
          'tableName', table_name,
          'recordRemoteId', record_remote_uuid::text,
          'operationType', operation_type,
          'baseVersion', base_version,
          'serverVersion', existing_version,
          'localPayload', payload,
          'serverPayload', server_state->'serverPayloadJson',
          'resolutionHint', 'version_mismatch'
        ));
        continue;
      end if;

      -- A second row for the same block and day (made on another phone) is a
      -- conflict naming the existing row, never a silent takeover.
      if table_name = 'block_day_statuses' and operation_type = 'upsert' then
        select r.id into twin_id
        from public.block_day_statuses r
        where r.user_id = owner_user_id
          and r.block_id = block_uuid
          and r.day = day_value
          and r.id <> record_remote_uuid
        limit 1;
        if twin_id is not null then
          server_state := public.sync_phase6_row_state(table_name, owner_user_id, twin_id);
          conflicts := conflicts || jsonb_build_array(jsonb_build_object(
            'operationId', operation_uuid::text,
            'tableName', table_name,
            'recordRemoteId', record_remote_uuid::text,
            'operationType', operation_type,
            'baseVersion', base_version,
            'serverVersion', coalesce((server_state->>'serverVersion')::integer, 0),
            'localPayload', payload,
            'serverPayload', coalesce(server_state->'serverPayloadJson', '{}'::jsonb),
            'resolutionHint', 'natural_key_conflict'
          ));
          continue;
        end if;
      end if;

      created_at_value := now();
      updated_at_value := now();
      deleted_at_value := null;
      payload_version := 1;
      if payload is not null then
        created_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'created_at'), public.sync_phase6_try_timestamptz(payload->>'createdAt'), now());
        updated_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'updated_at'), public.sync_phase6_try_timestamptz(payload->>'updatedAt'), now());
        deleted_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'deleted_at'), public.sync_phase6_try_timestamptz(payload->>'deletedAt'));
        if payload ? 'version' and jsonb_typeof(payload->'version') = 'number' then
          payload_version := greatest((payload->>'version')::integer, 1);
        end if;
      end if;

      if operation_type = 'delete' then
        if table_name = 'life_categories' then
          update public.life_categories as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id, is_archived = true
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'plan_blocks' then
          update public.plan_blocks as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id, is_archived = true
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        else
          update public.block_day_statuses as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        end if;
      elsif table_name = 'life_categories' then
        insert into public.life_categories (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, name, icon_key, color_key, sort_order, is_archived, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          btrim(payload->>'name'),
          coalesce(nullif(payload->>'icon_key', ''), 'star'),
          coalesce(nullif(payload->>'color_key', ''), 'accent'),
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = life_categories.version + 1, source_device_id = excluded.source_device_id,
          name = excluded.name, icon_key = excluded.icon_key, color_key = excluded.color_key, sort_order = excluded.sort_order,
          is_archived = excluded.is_archived, metadata_json = excluded.metadata_json
        where life_categories.user_id = excluded.user_id;
      elsif table_name = 'plan_blocks' then
        insert into public.plan_blocks (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, note, category, start_anchor, start_minutes, end_anchor, end_minutes, weekdays_mask, on_date, reminder_offset_minutes, sort_order, is_archived, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          btrim(payload->>'title'),
          nullif(payload->>'note', ''),
          payload->>'category',
          payload->>'start_anchor',
          (payload->>'start_minutes')::integer,
          payload->>'end_anchor',
          (payload->>'end_minutes')::integer,
          case when jsonb_typeof(payload->'weekdays_mask') = 'number' then (payload->>'weekdays_mask')::integer else 127 end,
          on_date_value,
          case when jsonb_typeof(payload->'reminder_offset_minutes') = 'number' then (payload->>'reminder_offset_minutes')::integer else null end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = plan_blocks.version + 1, source_device_id = excluded.source_device_id,
          title = excluded.title, note = excluded.note, category = excluded.category,
          start_anchor = excluded.start_anchor, start_minutes = excluded.start_minutes,
          end_anchor = excluded.end_anchor, end_minutes = excluded.end_minutes,
          weekdays_mask = excluded.weekdays_mask, on_date = excluded.on_date,
          reminder_offset_minutes = excluded.reminder_offset_minutes, sort_order = excluded.sort_order,
          is_archived = excluded.is_archived, metadata_json = excluded.metadata_json
        where plan_blocks.user_id = excluded.user_id;
      else
        insert into public.block_day_statuses (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, block_id, day, status, note, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          block_uuid, day_value, payload->>'status', nullif(payload->>'note', ''),
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = block_day_statuses.version + 1, source_device_id = excluded.source_device_id,
          block_id = excluded.block_id, day = excluded.day, status = excluded.status, note = excluded.note, metadata_json = excluded.metadata_json
        where block_day_statuses.user_id = excluded.user_id;
      end if;

      server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
      if server_state is null then
        if operation_type = 'delete' then
          server_state := jsonb_build_object('serverVersion', 0, 'serverUpdatedAt', coalesce(deleted_at_value, updated_at_value, now()), 'serverPayloadJson', '{}'::jsonb);
        else
          raise exception using errcode = 'PL600', message = 'record_not_found', detail = 'Target row was not found for the authenticated user.';
        end if;
      end if;

      insert into public.sync_operation_log (operation_id, user_id, device_id, table_name, record_id, operation_type, metadata_json)
      values (operation_uuid, owner_user_id, device_id, table_name, record_remote_uuid, operation_type, jsonb_build_object('phase', 'day_planner_1b', 'serverVersion', server_state->'serverVersion', 'serverUpdatedAt', server_state->>'serverUpdatedAt'))
      on conflict (operation_id) do nothing;

      accepted := accepted || jsonb_build_array(public.sync_phase6_accepted_operation(operation_uuid, table_name, record_remote_uuid, server_state));
    exception
      when sqlstate 'PL600' then
        get stacked diagnostics reject_code = message_text, reject_message = pg_exception_detail;
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, reject_code, reject_message));
      when others then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'database_error', sqlerrm));
    end;
  end loop;

  return jsonb_build_object('accepted', accepted, 'conflicts', conflicts, 'rejected', rejected);
end;
$function$;

revoke all on function public.sync_push_planner_v1(jsonb) from public;
do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function public.sync_push_planner_v1(jsonb) from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'revoke all on function public.sync_push_planner_v1(jsonb) from authenticated';
  end if;
end;
$$;

--------------------------------------------------------------------------------
-- 3 and 4. Patch the live functions
--------------------------------------------------------------------------------

-- Replaces each anchor once in the live definition of one function and
-- executes the result. Stops if an anchor is not found exactly once. Does
-- nothing if [marker] is already in the definition. (A first run on
-- 2026-10-29 stopped at anchor 1 of sync_phase6_row_state because the live
-- bodies use CRLF; nothing was changed.)
create or replace function pg_temp.planner_patch(
  p_name text,
  p_args text,
  p_marker text,
  p_anchors text[],
  p_replacements text[]
) returns void
language plpgsql
as $$
declare
  definition text;
  i integer;
  occurrences integer;
begin
  select pg_get_functiondef(p.oid)
  into definition
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.proname = p_name
    and pg_get_function_identity_arguments(p.oid) = p_args;

  if definition is null then
    raise exception 'public.%(%) was not found', p_name, p_args;
  end if;

  if position(p_marker in definition) > 0 then
    return;
  end if;

  -- Live bodies created from Windows files have CRLF line ends; the anchors
  -- use LF. The function is recreated with LF line ends (same code).
  definition := replace(definition, E'\r\n', E'\n');

  for i in 1 .. array_length(p_anchors, 1) loop
    occurrences := (length(definition) - length(replace(definition, p_anchors[i], ''))) / length(p_anchors[i]);
    if occurrences <> 1 then
      raise exception '%: anchor % found % times', p_name, i, occurrences;
    end if;
    definition := replace(definition, p_anchors[i], p_replacements[i]);
  end loop;

  execute definition;
end;
$$;

-- 3a. Row state knows the planner tables.
select pg_temp.planner_patch(
  'sync_phase6_row_state',
  'table_name text, owner_user_id uuid, record_id uuid',
  'block_day_statuses',
  array[E'    ''dua_user_states''\n  ) then'],
  array[E'    ''dua_user_states'',\n    ''life_categories'',\n    ''plan_blocks'',\n    ''block_day_statuses''\n  ) then']
);

-- 3b. The push wrapper sends planner operations to sync_push_planner_v1.
select pg_temp.planner_patch(
  'sync_push_v1',
  'jsonb',
  'sync_push_planner_v1',
  array[
    E'  delegated_operations jsonb := ''[]''::jsonb;\n',
    E'    table_name := operation->>''tableName'';\n    if table_name not in (''reminder_categories'', ''reminder_rules'') then',
    E'  if jsonb_array_length(delegated_operations) > 0 then'
  ],
  array[
    E'  delegated_operations jsonb := ''[]''::jsonb;\n  planner_operations jsonb := ''[]''::jsonb;\n  planner_response jsonb;\n',
    E'    table_name := operation->>''tableName'';\n    if table_name in (''life_categories'', ''plan_blocks'', ''block_day_statuses'') then\n      planner_operations := planner_operations || jsonb_build_array(operation);\n      continue;\n    end if;\n    if table_name not in (''reminder_categories'', ''reminder_rules'') then',
    E'  if jsonb_array_length(planner_operations) > 0 then\n    planner_response := public.sync_push_planner_v1(request_body || jsonb_build_object(''operations'', planner_operations));\n    accepted := accepted || coalesce(planner_response->''accepted'', ''[]''::jsonb);\n    conflicts := conflicts || coalesce(planner_response->''conflicts'', ''[]''::jsonb);\n    rejected := rejected || coalesce(planner_response->''rejected'', ''[]''::jsonb);\n  end if;\n\n  if jsonb_array_length(delegated_operations) > 0 then'
  ]
);

-- 4a. Pull: schemaVersion 2 also returns the planner tables.
select pg_temp.planner_patch(
  'sync_pull_v1',
  'request jsonb',
  'plan_blocks',
  array[
    E'  has_more boolean;\n',
    E'  if request ? ''schemaVersion'' and (request->>''schemaVersion'')::integer <> 1 then',
    E'    from public.reminder_rules row where row.user_id = owner_user_id and row.server_version > since_cursor\n  ),'
  ],
  array[
    E'  has_more boolean;\n  include_planner boolean;\n',
    E'  include_planner := case when request->>''schemaVersion'' ~ ''^[0-9]+$'' then (request->>''schemaVersion'')::integer >= 2 else false end;\n\n  if request ? ''schemaVersion'' and (request->>''schemaVersion'')::integer not in (1, 2) then',
    E'    from public.reminder_rules row where row.user_id = owner_user_id and row.server_version > since_cursor\n'
    || E'    union all select ''life_categories''::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)\n'
    || E'    from public.life_categories row where include_planner and row.user_id = owner_user_id and row.server_version > since_cursor\n'
    || E'    union all select ''plan_blocks''::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)\n'
    || E'    from public.plan_blocks row where include_planner and row.user_id = owner_user_id and row.server_version > since_cursor\n'
    || E'    union all select ''block_day_statuses''::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)\n'
    || E'    from public.block_day_statuses row where include_planner and row.user_id = owner_user_id and row.server_version > since_cursor\n  ),'
  ]
);

-- 4b. Bootstrap restore: schemaVersion 2 also returns the planner tables.
select pg_temp.planner_patch(
  'sync_bootstrap_restore_v2',
  'request jsonb',
  'plan_blocks',
  array[
    E'  if schema_version is null or schema_version <> 1 then',
    E'      union all select max(r.server_version) from public.reminder_rules r where r.user_id = owner_user_id\n',
    E'    from public.reminder_rules r\n    where r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n  )',
    E'      ''reminder_rules'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''reminder_rules''), ''[]''::jsonb)\n    )\n  );'
  ],
  array[
    E'  if schema_version is null or schema_version not in (1, 2) then',
    E'      union all select max(r.server_version) from public.reminder_rules r where r.user_id = owner_user_id\n'
    || E'      union all select max(r.server_version) from public.life_categories r where schema_version >= 2 and r.user_id = owner_user_id\n'
    || E'      union all select max(r.server_version) from public.plan_blocks r where schema_version >= 2 and r.user_id = owner_user_id\n'
    || E'      union all select max(r.server_version) from public.block_day_statuses r where schema_version >= 2 and r.user_id = owner_user_id\n',
    E'    from public.reminder_rules r\n    where r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n'
    || E'\n    union all\n    select ''life_categories''::text, r.server_version, to_jsonb(r)\n    from public.life_categories r\n    where schema_version >= 2\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n'
    || E'\n    union all\n    select ''plan_blocks''::text, r.server_version, to_jsonb(r)\n    from public.plan_blocks r\n    where schema_version >= 2\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n'
    || E'\n    union all\n    select ''block_day_statuses''::text, r.server_version, to_jsonb(r)\n    from public.block_day_statuses r\n    where schema_version >= 2\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n  )',
    E'      ''reminder_rules'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''reminder_rules''), ''[]''::jsonb)\n    )\n'
    || E'    || case when schema_version >= 2 then jsonb_build_object(\n'
    || E'      ''life_categories'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''life_categories''), ''[]''::jsonb),\n'
    || E'      ''plan_blocks'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''plan_blocks''), ''[]''::jsonb),\n'
    || E'      ''block_day_statuses'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''block_day_statuses''), ''[]''::jsonb)\n'
    || E'    ) else ''{}''::jsonb end\n  );'
  ]
);

commit;

-- Check afterwards (all should be true):
--   select position('sync_push_planner_v1' in pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure)) > 0;
--   select position('plan_blocks' in pg_get_functiondef('public.sync_pull_v1(jsonb)'::regprocedure)) > 0;
--   select position('plan_blocks' in pg_get_functiondef('public.sync_bootstrap_restore_v2(jsonb)'::regprocedure)) > 0;
--   select position('block_day_statuses' in pg_get_functiondef('public.sync_phase6_row_state(text, uuid, uuid)'::regprocedure)) > 0;
