-- Migration 0036: Phase 13 Correctness Fixes
-- 1. sync_pull_v1 pagination & reflection_logs removal
-- 2. sync_bootstrap_restore_v2 unsupported keys removal (prayer_time_settings, notification_settings, reflection_logs)
-- 3. cleanup_sync_operation_log revoke public execution

create or replace function public.sync_pull_v1(request jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  owner_user_id uuid;
  device_id uuid;
  since_cursor_text text;
  since_cursor bigint;
  server_cursor bigint;
  page_limit integer;
  changes jsonb;
  has_more boolean;
begin
  owner_user_id := auth.uid();
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_pull_v1.' using errcode = '28000';
  end if;

  if request is null or jsonb_typeof(request) <> 'object' then
    raise exception 'sync_pull_v1 request must be a JSON object' using errcode = '22023';
  end if;

  if request ? 'schemaVersion' and (request->>'schemaVersion')::integer <> 1 then
    raise exception 'sync_pull_v1 unsupported schemaVersion' using errcode = '22023';
  end if;

  device_id := public.sync_phase6_try_uuid(request->>'deviceId');
  if device_id is null then
    raise exception 'sync_pull_v1 requires a valid deviceId UUID' using errcode = '22023';
  end if;

  since_cursor_text := request->>'sinceCursor';
  if since_cursor_text is null or btrim(since_cursor_text) = '' then
    since_cursor := 0;
  else
    since_cursor := public.sync_phase7_try_bigint(since_cursor_text);
    if since_cursor is null then
      raise exception 'sync_pull_v1 sinceCursor must be a non-negative bigint string' using errcode = '22023';
    end if;
  end if;

  if since_cursor < 0 then
    raise exception 'sync_pull_v1 sinceCursor must be non-negative' using errcode = '22023';
  end if;

  if request ? 'limit' then
    page_limit := (request->>'limit')::integer;
    if page_limit <= 0 then
      raise exception 'sync_pull_v1 limit must be positive' using errcode = '22023';
    end if;
  else
    page_limit := 500;
  end if;

  with combined_changes(change_table_name, remote_id, server_version, version, deleted_at, payload) as (
    select 'app_settings'::text table_name, row.id remote_id, row.server_version, row.version, row.deleted_at, to_jsonb(row) as payload
    from public.app_settings row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'prayer_time_settings'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.prayer_time_settings row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'notification_settings'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.notification_settings row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'tracker_categories'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.tracker_categories row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'tracker_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.tracker_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'daily_amal_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.daily_amal_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'dhikr_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dhikr_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'dhikr_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dhikr_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'reading_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reading_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'reading_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reading_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'prayer_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.prayer_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'kaza_trackers'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.kaza_trackers row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'kaza_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.kaza_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'dua_user_states'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dua_user_states row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'reminder_categories'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reminder_categories row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all select 'reminder_rules'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reminder_rules row where row.user_id = owner_user_id and row.server_version > since_cursor
  ),
  page as (
    select *
    from combined_changes
    order by server_version asc
    limit page_limit + 1
  ),
  actual_page as (
    select *
    from page
    limit page_limit
  )
  select
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'table', ap.change_table_name,
          'remoteId', ap.remote_id::text,
          'operation', case when ap.deleted_at is null then 'upsert' else 'delete' end,
          'serverVersion', ap.server_version,
          'version', ap.version,
          'deletedAt', ap.deleted_at,
          'payload', ap.payload || jsonb_build_object('remote_id', ap.remote_id::text)
        )
        order by ap.server_version asc
      ),
      '[]'::jsonb
    ),
    coalesce(max(ap.server_version), since_cursor),
    (select count(*) > page_limit from page)
  into changes, server_cursor, has_more
  from actual_page ap;

  -- has_more is computed inside the CTE query above because page CTE is scoped to that statement.

  return jsonb_build_object(
    'serverCursor', server_cursor::text,
    'hasMore', has_more,
    'changes', changes
  );
end;
$$;

revoke all on function public.sync_pull_v1(jsonb) from public;
grant execute on function public.sync_pull_v1(jsonb) to authenticated;

-- 2. sync_bootstrap_restore_v2 without prayer_time_settings, notification_settings, and reflection_logs
create or replace function public.sync_bootstrap_restore_v2(request jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  owner_user_id uuid := auth.uid();
  device_uuid uuid;
  schema_version integer;
  snapshot_cursor_text text;
  snapshot_cursor bigint;
  since_cursor_text text;
  since_cursor bigint;
  next_cursor bigint;
  has_more boolean;
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_bootstrap_restore_v2.' using errcode = '28000';
  end if;

  if request is null or jsonb_typeof(request) <> 'object' then
    raise exception 'sync_bootstrap_restore_v2 request must be a JSON object' using errcode = '22023';
  end if;

  schema_version := (request->>'schemaVersion')::integer;
  if schema_version is null or schema_version <> 1 then
    raise exception 'sync_bootstrap_restore_v2 unsupported schemaVersion' using errcode = '22023';
  end if;

  device_uuid := public.sync_phase6_try_uuid(request->>'deviceId');
  if device_uuid is null then
    raise exception 'sync_bootstrap_restore_v2 requires a valid deviceId UUID' using errcode = '22023';
  end if;

  since_cursor_text := request->>'sinceCursor';
  if since_cursor_text is null or btrim(since_cursor_text) = '' then
    since_cursor := 0;
  else
    since_cursor := public.sync_phase7_try_bigint(since_cursor_text);
    if since_cursor is null then
      raise exception 'sync_bootstrap_restore_v2 sinceCursor must be a non-negative bigint string' using errcode = '22023';
    end if;
  end if;

  snapshot_cursor_text := request->>'snapshotCursor';
  if snapshot_cursor_text is null or btrim(snapshot_cursor_text) = '' then
    -- Generate the snapshot cursor on the first page request
    select coalesce(max(server_version), 0)
    into snapshot_cursor
    from (
      select max(server_version) as server_version from public.app_settings where user_id = owner_user_id
      union all select max(server_version) from public.tracker_categories where user_id = owner_user_id
      union all select max(server_version) from public.tracker_items where user_id = owner_user_id
      union all select max(server_version) from public.daily_amal_logs where user_id = owner_user_id
      union all select max(server_version) from public.dhikr_items where user_id = owner_user_id
      union all select max(server_version) from public.dhikr_logs where user_id = owner_user_id
      union all select max(server_version) from public.reading_items where user_id = owner_user_id
      union all select max(server_version) from public.reading_logs where user_id = owner_user_id
      union all select max(server_version) from public.prayer_logs where user_id = owner_user_id
      union all select max(server_version) from public.kaza_trackers where user_id = owner_user_id
      union all select max(server_version) from public.kaza_logs where user_id = owner_user_id
      union all select max(server_version) from public.dua_user_states where user_id = owner_user_id
      union all select max(server_version) from public.reminder_categories where user_id = owner_user_id
      union all select max(server_version) from public.reminder_rules where user_id = owner_user_id
    ) max_versions;
  else
    snapshot_cursor := public.sync_phase7_try_bigint(snapshot_cursor_text);
    if snapshot_cursor is null then
      raise exception 'sync_bootstrap_restore_v2 snapshotCursor must be a non-negative bigint string' using errcode = '22023';
    end if;
  end if;

  -- Create page data
  create temp table temp_bootstrap_page on commit drop as
  with combined as (
    select 'app_settings'::text as table_name, row.server_version, to_jsonb(row) as payload from public.app_settings row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'tracker_categories', row.server_version, to_jsonb(row) from public.tracker_categories row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'tracker_items', row.server_version, to_jsonb(row) from public.tracker_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'daily_amal_logs', row.server_version, to_jsonb(row) from public.daily_amal_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'dhikr_items', row.server_version, to_jsonb(row) from public.dhikr_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'dhikr_logs', row.server_version, to_jsonb(row) from public.dhikr_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reading_items', row.server_version, to_jsonb(row) from public.reading_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reading_logs', row.server_version, to_jsonb(row) from public.reading_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'prayer_logs', row.server_version, to_jsonb(row) from public.prayer_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'kaza_trackers', row.server_version, to_jsonb(row) from public.kaza_trackers row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'kaza_logs', row.server_version, to_jsonb(row) from public.kaza_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'dua_user_states', row.server_version, to_jsonb(row) from public.dua_user_states row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reminder_categories', row.server_version, to_jsonb(row) from public.reminder_categories row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reminder_rules', row.server_version, to_jsonb(row) from public.reminder_rules row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
  )
  select * from combined
  order by server_version asc
  limit 1000;

  select coalesce(max(server_version), since_cursor) into next_cursor from temp_bootstrap_page;
  select count(*) = 1000 into has_more from temp_bootstrap_page;

  return jsonb_build_object(
    'snapshotCursor', snapshot_cursor::text,
    'nextSinceCursor', next_cursor::text,
    'hasMore', has_more,
    'tables', jsonb_build_object(
      'app_settings', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'app_settings'), '[]'::jsonb),
      'tracker_categories', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'tracker_categories'), '[]'::jsonb),
      'tracker_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'tracker_items'), '[]'::jsonb),
      'daily_amal_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'daily_amal_logs'), '[]'::jsonb),
      'dhikr_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'dhikr_items'), '[]'::jsonb),
      'dhikr_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'dhikr_logs'), '[]'::jsonb),
      'reading_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reading_items'), '[]'::jsonb),
      'reading_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reading_logs'), '[]'::jsonb),
      'prayer_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'prayer_logs'), '[]'::jsonb),
      'kaza_trackers', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'kaza_trackers'), '[]'::jsonb),
      'kaza_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'kaza_logs'), '[]'::jsonb),
      'dua_user_states', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'dua_user_states'), '[]'::jsonb),
      'reminder_categories', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reminder_categories'), '[]'::jsonb),
      'reminder_rules', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reminder_rules'), '[]'::jsonb)
    )
  );
end;
$$;

revoke all on function public.sync_bootstrap_restore_v2(jsonb) from public;
grant execute on function public.sync_bootstrap_restore_v2(jsonb) to authenticated;

-- 3. revoke public access to cleanup_sync_operation_log
revoke all on function public.cleanup_sync_operation_log(integer) from public;
revoke all on function public.cleanup_sync_operation_log(integer) from authenticated;
