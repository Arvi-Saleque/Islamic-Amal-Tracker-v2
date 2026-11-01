-- Focus sessions sync (phase 3a): focus_sessions.
--
-- 1. Creates the table (RLS, server_version and updated_at triggers,
--    indexes). A session is a timer run or a time the user wrote down; it
--    may point at a goal, a task, a routine time and a category.
-- 2. Recreates public.sync_push_planner_v1 (our function from 0063, live
--    since 2026-11-01) with the new table: payload key allowlist, day/mode/
--    source/seconds/UUID/time_key checks and the upsert. Stops first if the
--    live function is not the 0063 one.
-- 3. Patches the live public.sync_phase6_row_state (table list) and
--    public.sync_push_v1 (routes the new table to sync_push_planner_v1).
-- 4. Patches the live public.sync_pull_v1 and
--    public.sync_bootstrap_restore_v2: they accept schemaVersion 5 and only
--    then return focus_sessions. Builds that send 4 or less reject unknown
--    tables, so they keep getting exactly what they get today.
--
-- Live functions are patched by text replacement like 0060-0063: CRLF is
-- normalized first, every anchor must be found exactly once (else the
-- script stops and nothing changes), and a marker makes a re-run a no-op.

begin;

-- Stop unless 0063 is applied (sync_push_planner_v1 is recreated below from
-- its 0063 text).
do $$
begin
  if position('weekly_review_2c' in pg_get_functiondef('public.sync_push_planner_v1(jsonb)'::regprocedure)) = 0 then
    raise exception 'sync_push_planner_v1 is not the 0063 version; apply 0063 first';
  end if;
end;
$$;

--------------------------------------------------------------------------------
-- 1. Table
--------------------------------------------------------------------------------

create table if not exists public.focus_sessions (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  server_version bigint not null default nextval('public.sync_server_version_seq'::regclass),

  -- The local day the time counts for.
  day date not null,
  mode text not null check (mode in ('pomodoro', 'countdown', 'stopwatch', 'block', 'manual')),
  source text not null check (source in ('timer', 'manual')),
  started_at timestamptz,
  ended_at timestamptz,
  planned_minutes integer check (planned_minutes is null or planned_minutes between 1 and 1440),
  -- Focused time (pauses and breaks left out).
  focus_seconds integer not null check (focus_seconds between 0 and 86400),
  -- A built-in life category key or a life_categories id.
  category text check (category is null or char_length(category) between 1 and 100),
  goal_id uuid,
  task_id uuid,
  -- One routine time: a built-in key or time:<plan block id>.
  time_key text check (time_key is null or char_length(time_key) <= 100),
  note text check (note is null or char_length(note) <= 2000),
  interruptions integer not null default 0 check (interruptions >= 0),
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists focus_sessions_user_id_server_version_idx on public.focus_sessions (user_id, server_version);
create index if not exists focus_sessions_user_id_deleted_at_idx on public.focus_sessions (user_id, deleted_at);
create index if not exists focus_sessions_user_id_day_idx on public.focus_sessions (user_id, day);

alter table public.focus_sessions enable row level security;
drop policy if exists "Users can select own focus_sessions" on public.focus_sessions;
create policy "Users can select own focus_sessions" on public.focus_sessions for select using (user_id = auth.uid());
drop policy if exists "Users can insert own focus_sessions" on public.focus_sessions;
create policy "Users can insert own focus_sessions" on public.focus_sessions for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own focus_sessions" on public.focus_sessions;
create policy "Users can update own focus_sessions" on public.focus_sessions for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own focus_sessions" on public.focus_sessions;
create policy "Users can delete own focus_sessions" on public.focus_sessions for delete using (user_id = auth.uid());

drop trigger if exists set_focus_sessions_updated_at on public.focus_sessions;
create trigger set_focus_sessions_updated_at before update on public.focus_sessions for each row execute function public.set_updated_at();
drop trigger if exists set_focus_sessions_server_version on public.focus_sessions;
create trigger set_focus_sessions_server_version before insert or update on public.focus_sessions for each row execute function public.sync_set_server_version();

--------------------------------------------------------------------------------
-- 2. Planner push with focus_sessions (0063 text + 0064)
--------------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.sync_push_planner_v1(request_body jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth'
AS $function$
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
  target_date_value date;
  task_day_value date;
  goal_uuid uuid;
  milestone_uuid uuid;
  time_key_value text;
  week_start_value date;
  focus_value jsonb;
  focus_item jsonb;
  session_day_value date;
  session_seconds integer;
  session_planned integer;
  session_task_uuid uuid;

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
  goal_keys constant text[] := array['title', 'note', 'category', 'target_date', 'completed_at', 'sort_order', 'is_archived', 'metadata_json'];
  milestone_keys constant text[] := array['goal_id', 'title', 'target_date', 'done_at', 'sort_order', 'metadata_json'];
  task_keys constant text[] := array['title', 'note', 'goal_id', 'milestone_id', 'day', 'time_key', 'estimate_minutes', 'category', 'done_at', 'sort_order', 'metadata_json'];
  review_keys constant text[] := array['week_start', 'focus_goal_ids', 'went_well', 'to_change', 'completed_at', 'dismissed_at', 'metadata_json'];
  session_keys constant text[] := array['day', 'mode', 'source', 'started_at', 'ended_at', 'planned_minutes', 'focus_seconds', 'category', 'goal_id', 'task_id', 'time_key', 'note', 'interruptions', 'metadata_json'];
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
    target_date_value := null;
    task_day_value := null;
    goal_uuid := null;
    milestone_uuid := null;
    time_key_value := null;
    week_start_value := null;
    focus_value := null;
    session_day_value := null;
    session_seconds := null;
    session_planned := null;
    session_task_uuid := null;

    begin
      if table_name is null or table_name not in ('life_categories', 'plan_blocks', 'block_day_statuses', 'goals', 'goal_milestones', 'plan_tasks', 'weekly_reviews', 'focus_sessions') then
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
            or (table_name = 'goals' and k = any (goal_keys))
            or (table_name = 'goal_milestones' and k = any (milestone_keys))
            or (table_name = 'plan_tasks' and k = any (task_keys))
            or (table_name = 'weekly_reviews' and k = any (review_keys))
            or (table_name = 'focus_sessions' and k = any (session_keys))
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
        elsif table_name = 'block_day_statuses' then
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
        elsif table_name = 'goals' then
          -- Planner phase 2b (0062).
          if nullif(btrim(coalesce(payload->>'title', '')), '') is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'goals payload requires title.';
          end if;
          if payload ? 'target_date' and jsonb_typeof(payload->'target_date') <> 'null' then
            if coalesce(payload->>'target_date', '') !~ '^\d{4}-\d{2}-\d{2}$' then
              raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'target_date must be YYYY-MM-DD.';
            end if;
            target_date_value := (payload->>'target_date')::date;
          end if;
        elsif table_name = 'goal_milestones' then
          if nullif(btrim(coalesce(payload->>'title', '')), '') is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'goal_milestones payload requires title.';
          end if;
          goal_uuid := public.sync_phase6_try_uuid(payload->>'goal_id');
          if goal_uuid is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'goal_milestones payload requires a goal_id UUID.';
          end if;
          if payload ? 'target_date' and jsonb_typeof(payload->'target_date') <> 'null' then
            if coalesce(payload->>'target_date', '') !~ '^\d{4}-\d{2}-\d{2}$' then
              raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'target_date must be YYYY-MM-DD.';
            end if;
            target_date_value := (payload->>'target_date')::date;
          end if;
        elsif table_name = 'plan_tasks' then
          if nullif(btrim(coalesce(payload->>'title', '')), '') is null then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'plan_tasks payload requires title.';
          end if;
          if payload ? 'goal_id' and jsonb_typeof(payload->'goal_id') <> 'null' then
            goal_uuid := public.sync_phase6_try_uuid(payload->>'goal_id');
            if goal_uuid is null then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'plan_tasks goal_id must be a UUID.';
            end if;
          end if;
          if payload ? 'milestone_id' and jsonb_typeof(payload->'milestone_id') <> 'null' then
            milestone_uuid := public.sync_phase6_try_uuid(payload->>'milestone_id');
            if milestone_uuid is null then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'plan_tasks milestone_id must be a UUID.';
            end if;
          end if;
          if payload ? 'day' and jsonb_typeof(payload->'day') <> 'null' then
            if coalesce(payload->>'day', '') !~ '^\d{4}-\d{2}-\d{2}$' then
              raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'day must be YYYY-MM-DD.';
            end if;
            task_day_value := (payload->>'day')::date;
          end if;
          -- One routine time: a built-in key or time:<uuid> (no list).
          time_key_value := nullif(btrim(coalesce(payload->>'time_key', '')), '');
          if time_key_value is not null and (position(',' in time_key_value) > 0 or not public.sync_routine_slot_valid(time_key_value)) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid time_key.';
          end if;
          if payload ? 'estimate_minutes' and jsonb_typeof(payload->'estimate_minutes') <> 'null' then
            if jsonb_typeof(payload->'estimate_minutes') <> 'number' or (payload->>'estimate_minutes')::numeric not between 1 and 1440 then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'estimate_minutes must be 1 to 1440.';
            end if;
          end if;
        elsif table_name = 'weekly_reviews' then
          -- Weekly review, planner phase 2c (0063).
          if coalesce(payload->>'week_start', '') !~ '^\d{4}-\d{2}-\d{2}$' then
            raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'week_start must be YYYY-MM-DD.';
          end if;
          week_start_value := (payload->>'week_start')::date;
          focus_value := coalesce(payload->'focus_goal_ids', '[]'::jsonb);
          if jsonb_typeof(focus_value) = 'null' then
            focus_value := '[]'::jsonb;
          end if;
          if jsonb_typeof(focus_value) <> 'array' or jsonb_array_length(focus_value) > 10 then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'focus_goal_ids must be a list of at most 10 UUIDs.';
          end if;
          for focus_item in select value from jsonb_array_elements(focus_value) loop
            if jsonb_typeof(focus_item) <> 'string' or public.sync_phase6_try_uuid(focus_item #>> '{}') is null then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'focus_goal_ids must be a list of at most 10 UUIDs.';
            end if;
          end loop;
        else
          -- Focus session, phase 3a (0064).
          if coalesce(payload->>'day', '') !~ '^\d{4}-\d{2}-\d{2}$' then
            raise exception using errcode = 'PL600', message = 'invalid_date_format', detail = 'day must be YYYY-MM-DD.';
          end if;
          session_day_value := (payload->>'day')::date;
          if not (coalesce(payload->>'mode', '') = any (array['pomodoro', 'countdown', 'stopwatch', 'block', 'manual'])) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid mode.';
          end if;
          if not (coalesce(payload->>'source', '') = any (array['timer', 'manual'])) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid source.';
          end if;
          if coalesce(jsonb_typeof(payload->'focus_seconds'), '') <> 'number' or (payload->>'focus_seconds')::numeric not between 0 and 86400 then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'focus_seconds must be 0 to 86400.';
          end if;
          session_seconds := (payload->>'focus_seconds')::numeric::integer;
          if payload ? 'planned_minutes' and jsonb_typeof(payload->'planned_minutes') <> 'null' then
            if jsonb_typeof(payload->'planned_minutes') <> 'number' or (payload->>'planned_minutes')::numeric not between 1 and 1440 then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'planned_minutes must be 1 to 1440.';
            end if;
            session_planned := (payload->>'planned_minutes')::numeric::integer;
          end if;
          if payload ? 'goal_id' and jsonb_typeof(payload->'goal_id') <> 'null' then
            goal_uuid := public.sync_phase6_try_uuid(payload->>'goal_id');
            if goal_uuid is null then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'focus_sessions goal_id must be a UUID.';
            end if;
          end if;
          if payload ? 'task_id' and jsonb_typeof(payload->'task_id') <> 'null' then
            session_task_uuid := public.sync_phase6_try_uuid(payload->>'task_id');
            if session_task_uuid is null then
              raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'focus_sessions task_id must be a UUID.';
            end if;
          end if;
          time_key_value := nullif(btrim(coalesce(payload->>'time_key', '')), '');
          if time_key_value is not null and (position(',' in time_key_value) > 0 or not public.sync_routine_slot_valid(time_key_value)) then
            raise exception using errcode = 'PL600', message = 'invalid_enum', detail = 'Invalid time_key.';
          end if;
          if payload ? 'interruptions' and jsonb_typeof(payload->'interruptions') <> 'null' and (jsonb_typeof(payload->'interruptions') <> 'number' or (payload->>'interruptions')::numeric < 0) then
            raise exception using errcode = 'PL600', message = 'invalid_payload', detail = 'interruptions must be a non-negative number.';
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

      -- One review per user and week (0063): a second one made on another
      -- phone is a conflict naming the existing row.
      if table_name = 'weekly_reviews' and operation_type = 'upsert' then
        select r.id into twin_id
        from public.weekly_reviews r
        where r.user_id = owner_user_id
          and r.week_start = week_start_value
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
        elsif table_name = 'block_day_statuses' then
          update public.block_day_statuses as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'goals' then
          update public.goals as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'goal_milestones' then
          update public.goal_milestones as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'plan_tasks' then
          update public.plan_tasks as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'weekly_reviews' then
          update public.weekly_reviews as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        else
          update public.focus_sessions as target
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
      elsif table_name = 'block_day_statuses' then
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
      elsif table_name = 'goals' then
        insert into public.goals (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, note, category, target_date, completed_at, sort_order, is_archived, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          btrim(payload->>'title'),
          nullif(payload->>'note', ''),
          nullif(payload->>'category', ''),
          target_date_value,
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = goals.version + 1, source_device_id = excluded.source_device_id,
          title = excluded.title, note = excluded.note, category = excluded.category, target_date = excluded.target_date,
          completed_at = excluded.completed_at, sort_order = excluded.sort_order, is_archived = excluded.is_archived, metadata_json = excluded.metadata_json
        where goals.user_id = excluded.user_id;
      elsif table_name = 'goal_milestones' then
        insert into public.goal_milestones (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, goal_id, title, target_date, done_at, sort_order, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          goal_uuid,
          btrim(payload->>'title'),
          target_date_value,
          public.sync_phase6_try_timestamptz(payload->>'done_at'),
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = goal_milestones.version + 1, source_device_id = excluded.source_device_id,
          goal_id = excluded.goal_id, title = excluded.title, target_date = excluded.target_date,
          done_at = excluded.done_at, sort_order = excluded.sort_order, metadata_json = excluded.metadata_json
        where goal_milestones.user_id = excluded.user_id;
      elsif table_name = 'plan_tasks' then
        insert into public.plan_tasks (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, note, goal_id, milestone_id, day, time_key, estimate_minutes, category, done_at, sort_order, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          btrim(payload->>'title'),
          nullif(payload->>'note', ''),
          goal_uuid,
          milestone_uuid,
          task_day_value,
          time_key_value,
          case when jsonb_typeof(payload->'estimate_minutes') = 'number' then (payload->>'estimate_minutes')::integer else null end,
          nullif(payload->>'category', ''),
          public.sync_phase6_try_timestamptz(payload->>'done_at'),
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = plan_tasks.version + 1, source_device_id = excluded.source_device_id,
          title = excluded.title, note = excluded.note, goal_id = excluded.goal_id, milestone_id = excluded.milestone_id,
          day = excluded.day, time_key = excluded.time_key, estimate_minutes = excluded.estimate_minutes,
          category = excluded.category, done_at = excluded.done_at, sort_order = excluded.sort_order, metadata_json = excluded.metadata_json
        where plan_tasks.user_id = excluded.user_id;
      elsif table_name = 'weekly_reviews' then
        insert into public.weekly_reviews (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, week_start, focus_goal_ids, went_well, to_change, completed_at, dismissed_at, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          week_start_value,
          focus_value,
          nullif(payload->>'went_well', ''),
          nullif(payload->>'to_change', ''),
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          public.sync_phase6_try_timestamptz(payload->>'dismissed_at'),
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = weekly_reviews.version + 1, source_device_id = excluded.source_device_id,
          week_start = excluded.week_start, focus_goal_ids = excluded.focus_goal_ids, went_well = excluded.went_well, to_change = excluded.to_change,
          completed_at = excluded.completed_at, dismissed_at = excluded.dismissed_at, metadata_json = excluded.metadata_json
        where weekly_reviews.user_id = excluded.user_id;
      else
        insert into public.focus_sessions (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, day, mode, source, started_at, ended_at, planned_minutes, focus_seconds, category, goal_id, task_id, time_key, note, interruptions, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          session_day_value,
          payload->>'mode',
          payload->>'source',
          public.sync_phase6_try_timestamptz(payload->>'started_at'),
          public.sync_phase6_try_timestamptz(payload->>'ended_at'),
          session_planned,
          session_seconds,
          nullif(payload->>'category', ''),
          goal_uuid,
          session_task_uuid,
          time_key_value,
          nullif(payload->>'note', ''),
          case when jsonb_typeof(payload->'interruptions') = 'number' then (payload->>'interruptions')::numeric::integer else 0 end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set
          updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = focus_sessions.version + 1, source_device_id = excluded.source_device_id,
          day = excluded.day, mode = excluded.mode, source = excluded.source, started_at = excluded.started_at, ended_at = excluded.ended_at,
          planned_minutes = excluded.planned_minutes, focus_seconds = excluded.focus_seconds, category = excluded.category,
          goal_id = excluded.goal_id, task_id = excluded.task_id, time_key = excluded.time_key, note = excluded.note,
          interruptions = excluded.interruptions, metadata_json = excluded.metadata_json
        where focus_sessions.user_id = excluded.user_id;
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
      values (operation_uuid, owner_user_id, device_id, table_name, record_remote_uuid, operation_type, jsonb_build_object('phase', case when table_name = 'focus_sessions' then 'focus_3a' when table_name = 'weekly_reviews' then 'weekly_review_2c' when table_name in ('goals', 'goal_milestones', 'plan_tasks') then 'goals_2b' else 'day_planner_1b' end, 'serverVersion', server_state->'serverVersion', 'serverUpdatedAt', server_state->>'serverUpdatedAt'))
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
-- nothing if [marker] is already in the definition.
create or replace function pg_temp.focus_patch(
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

-- 3a. Row state knows focus_sessions.
select pg_temp.focus_patch(
  'sync_phase6_row_state',
  'table_name text, owner_user_id uuid, record_id uuid',
  'focus_sessions',
  array[E'    ''weekly_reviews''\n  ) then'],
  array[E'    ''weekly_reviews'',\n    ''focus_sessions''\n  ) then']
);

-- 3b. The push wrapper sends focus_sessions to sync_push_planner_v1.
select pg_temp.focus_patch(
  'sync_push_v1',
  'jsonb',
  'focus_sessions',
  array[E'''plan_tasks'', ''weekly_reviews'') then\n'],
  array[E'''plan_tasks'', ''weekly_reviews'', ''focus_sessions'') then\n']
);

-- 4a. Pull: schemaVersion 5 also returns focus_sessions.
select pg_temp.focus_patch(
  'sync_pull_v1',
  'request jsonb',
  'focus_sessions',
  array[
    E'  include_reviews boolean;\n',
    E'  if request ? ''schemaVersion'' and (request->>''schemaVersion'')::integer not in (1, 2, 3, 4) then',
    E'    from public.weekly_reviews row where include_reviews and row.user_id = owner_user_id and row.server_version > since_cursor\n  ),'
  ],
  array[
    E'  include_reviews boolean;\n  include_focus boolean;\n',
    E'  include_focus := case when request->>''schemaVersion'' ~ ''^[0-9]+$'' then (request->>''schemaVersion'')::integer >= 5 else false end;\n\n  if request ? ''schemaVersion'' and (request->>''schemaVersion'')::integer not in (1, 2, 3, 4, 5) then',
    E'    from public.weekly_reviews row where include_reviews and row.user_id = owner_user_id and row.server_version > since_cursor\n'
    || E'    union all select ''focus_sessions''::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)\n'
    || E'    from public.focus_sessions row where include_focus and row.user_id = owner_user_id and row.server_version > since_cursor\n  ),'
  ]
);

-- 4b. Bootstrap restore: schemaVersion 5 also returns focus_sessions.
select pg_temp.focus_patch(
  'sync_bootstrap_restore_v2',
  'request jsonb',
  'focus_sessions',
  array[
    E'  if schema_version is null or schema_version not in (1, 2, 3, 4) then',
    E'      union all select max(r.server_version) from public.weekly_reviews r where schema_version >= 4 and r.user_id = owner_user_id\n',
    E'    from public.weekly_reviews r\n    where schema_version >= 4\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n  )',
    E'      ''weekly_reviews'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''weekly_reviews''), ''[]''::jsonb)\n    ) else ''{}''::jsonb end\n  );'
  ],
  array[
    E'  if schema_version is null or schema_version not in (1, 2, 3, 4, 5) then',
    E'      union all select max(r.server_version) from public.weekly_reviews r where schema_version >= 4 and r.user_id = owner_user_id\n'
    || E'      union all select max(r.server_version) from public.focus_sessions r where schema_version >= 5 and r.user_id = owner_user_id\n',
    E'    from public.weekly_reviews r\n    where schema_version >= 4\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n'
    || E'\n    union all\n    select ''focus_sessions''::text, r.server_version, to_jsonb(r)\n    from public.focus_sessions r\n    where schema_version >= 5\n      and r.user_id = owner_user_id\n      and r.server_version > since_cursor\n      and r.server_version <= snapshot_cursor\n  )',
    E'      ''weekly_reviews'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''weekly_reviews''), ''[]''::jsonb)\n    ) else ''{}''::jsonb end\n'
    || E'    || case when schema_version >= 5 then jsonb_build_object(\n'
    || E'      ''focus_sessions'', coalesce((select jsonb_agg(t.payload order by t.page_server_version) from temp_bootstrap_page t where t.table_name = ''focus_sessions''), ''[]''::jsonb)\n'
    || E'    ) else ''{}''::jsonb end\n  );'
  ]
);

commit;

-- Check afterwards (all should be true):
--   select position('focus_3a' in pg_get_functiondef('public.sync_push_planner_v1(jsonb)'::regprocedure)) > 0;
--   select position('focus_sessions' in pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure)) > 0;
--   select position('focus_sessions' in pg_get_functiondef('public.sync_pull_v1(jsonb)'::regprocedure)) > 0;
--   select position('focus_sessions' in pg_get_functiondef('public.sync_bootstrap_restore_v2(jsonb)'::regprocedure)) > 0;
--   select position('focus_sessions' in pg_get_functiondef('public.sync_phase6_row_state(text, uuid, uuid)'::regprocedure)) > 0;
--   select count(*) = 1 from information_schema.tables where table_schema = 'public' and table_name = 'focus_sessions';
--   select not has_function_privilege('authenticated', 'public.sync_push_planner_v1(jsonb)', 'execute');
