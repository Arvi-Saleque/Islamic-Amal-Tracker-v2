-- Routine times (flow step 3a, 2026-10-31). Design: docs/notes/time_system_design.md.
--
-- 1. Fixes routine_slot validation in the live push (sync_push_v1_phase9h_base).
--    It accepted only seven old names, so since June 2026 items in
--    "tahajjud", "after_dhuhr" or in several routine times were rejected
--    (invalid_enum). Now a comma list is accepted where every part is a
--    built-in time (the 7 old names + tahajjud + after_dhuhr) or
--    "time:<uuid>" (a custom time, i.e. a plan_blocks row). Clients retry
--    rejected operations once a day, so those items sync on their own.
-- 2. plan_blocks.builtin_key: a row that moves or adds a built-in routine time
--    for one user. One live row per (user, builtin_key).
-- 3. Recreates public.sync_push_planner_v1 (our own function from 0060, same
--    code plus builtin_key: allowlist, enum check, natural-key conflict).
--
-- Written from the live function definitions of 2026-10-31 (CSV export after
-- 0060): sync_push_v1_phase9h_base is patched by text replacement like
-- 0060 (CRLF normalized first, anchor checked, marker makes a re-run a
-- no-op). Pull and bootstrap return plan_blocks as to_jsonb(row), so the new
-- column needs no change there; planner tables stay behind schemaVersion 2.

--------------------------------------------------------------------------------
-- 1. routine_slot validation
--------------------------------------------------------------------------------

create or replace function public.sync_routine_slot_valid(val text)
returns boolean
language sql
immutable parallel safe
as $$
  select val is null
    or btrim(val) = ''
    or (
      char_length(val) <= 2000
      and not exists (
        select 1
        from unnest(string_to_array(val, ',')) as part(p)
        where not (
          btrim(p) = any (array['tahajjud', 'after_fajr', 'morning', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha', 'before_sleep', 'friday'])
          or btrim(p) ~ '^time:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        )
      )
    );
$$;

-- Replaces each anchor once in the live definition of one function and
-- executes the result. Stops if an anchor is not found exactly once. Does
-- nothing if [marker] is already in the definition. (A first run on
-- 2026-10-29 stopped at anchor 1 of sync_phase6_row_state because the live
-- bodies use CRLF; nothing was changed.)
create or replace function pg_temp.routine_patch(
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

select pg_temp.routine_patch(
  'sync_push_v1_phase9h_base',
  'request jsonb',
  'sync_routine_slot_valid',
  array[E'not public.sync_phase12_validate_enum(payload->>''routine_slot'', array[''after_fajr'',''morning'',''after_asr'',''after_maghrib'',''after_isha'',''before_sleep'',''friday''])'],
  array[E'not public.sync_routine_slot_valid(payload->>''routine_slot'')']
);

--------------------------------------------------------------------------------
-- 2. plan_blocks.builtin_key
--------------------------------------------------------------------------------

alter table public.plan_blocks add column if not exists builtin_key text;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'plan_blocks_builtin_key_check') then
    alter table public.plan_blocks add constraint plan_blocks_builtin_key_check check (
      builtin_key is null
      or builtin_key in ('tahajjud', 'after_fajr', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha', 'before_sleep', 'friday')
    );
  end if;
end;
$$;

create unique index if not exists plan_blocks_user_builtin_key_live
  on public.plan_blocks (user_id, builtin_key)
  where builtin_key is not null and deleted_at is null;

--------------------------------------------------------------------------------
-- 3. Planner push with builtin_key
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
  builtin_key_value text;

  reject_code text;
  reject_message text;

  accepted jsonb := '[]'::jsonb;
  conflicts jsonb := '[]'::jsonb;
  rejected jsonb := '[]'::jsonb;

  k text;
  common_keys constant text[] := array['remote_id', 'remoteId', 'created_at', 'createdAt', 'updated_at', 'updatedAt', 'deleted_at', 'deletedAt', 'version'];
  category_keys constant text[] := array['name', 'icon_key', 'color_key', 'sort_order', 'is_archived', 'metadata_json'];
  block_keys constant text[] := array['title', 'note', 'category', 'start_anchor', 'start_minutes', 'end_anchor', 'end_minutes', 'weekdays_mask', 'on_date', 'reminder_offset_minutes', 'sort_order', 'is_archived', 'metadata_json', 'builtin_key'];
  builtin_keys constant text[] := array['tahajjud', 'after_fajr', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha', 'before_sleep', 'friday'];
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
    builtin_key_value := null;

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
          -- A built-in routine time the user moved or added (0061).
          builtin_key_value := nullif(payload->>'builtin_key', '');
          if builtin_key_value is not null and not (builtin_key_value = any (builtin_keys)) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid builtin_key.';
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

      -- One row per user and built-in routine time (0061): a second one made
      -- on another phone is a conflict naming the existing row.
      if table_name = 'plan_blocks' and operation_type = 'upsert' and builtin_key_value is not null then
        select r.id into twin_id
        from public.plan_blocks r
        where r.user_id = owner_user_id
          and r.builtin_key = builtin_key_value
          and r.deleted_at is null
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
        insert into public.plan_blocks (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, note, category, start_anchor, start_minutes, end_anchor, end_minutes, weekdays_mask, on_date, reminder_offset_minutes, sort_order, is_archived, metadata_json, builtin_key)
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
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end,
          builtin_key_value
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = plan_blocks.version + 1, source_device_id = excluded.source_device_id,
          -- A build without built-in times (2.0.5+60) sends no builtin_key; keep it.
          builtin_key = case when payload ? 'builtin_key' then excluded.builtin_key else plan_blocks.builtin_key end,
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

-- Check afterwards (all should be true):
--   select position('sync_routine_slot_valid' in pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure)) > 0;
--   select position('builtin_key' in pg_get_functiondef('public.sync_push_planner_v1(jsonb)'::regprocedure)) > 0;
--   select exists (select 1 from information_schema.columns where table_name = 'plan_blocks' and column_name = 'builtin_key');
--   select public.sync_routine_slot_valid('tahajjud,after_dhuhr') and not public.sync_routine_slot_valid('noon');
