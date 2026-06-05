-- Migration 0033: Phase 13 Performance and Scalability
-- Adds paginated bootstrap restore and required database indexes.

-- 1. Database Indexes for Performance
create index if not exists app_settings_user_id_updated_at_idx on public.app_settings(user_id, updated_at);
create index if not exists prayer_time_settings_user_id_updated_at_idx on public.prayer_time_settings(user_id, updated_at);
create index if not exists notification_settings_user_id_updated_at_idx on public.notification_settings(user_id, updated_at);
create index if not exists tracker_categories_user_id_updated_at_idx on public.tracker_categories(user_id, updated_at);
create index if not exists tracker_items_user_id_updated_at_idx on public.tracker_items(user_id, updated_at);
create index if not exists daily_amal_logs_user_id_updated_at_idx on public.daily_amal_logs(user_id, updated_at);
create index if not exists dhikr_items_user_id_updated_at_idx on public.dhikr_items(user_id, updated_at);
create index if not exists dhikr_logs_user_id_updated_at_idx on public.dhikr_logs(user_id, updated_at);
create index if not exists reading_items_user_id_updated_at_idx on public.reading_items(user_id, updated_at);
create index if not exists reading_logs_user_id_updated_at_idx on public.reading_logs(user_id, updated_at);
create index if not exists reflection_logs_user_id_updated_at_idx on public.reflection_logs(user_id, updated_at);
create index if not exists prayer_logs_user_id_updated_at_idx on public.prayer_logs(user_id, updated_at);
create index if not exists kaza_trackers_user_id_updated_at_idx on public.kaza_trackers(user_id, updated_at);
create index if not exists kaza_logs_user_id_updated_at_idx on public.kaza_logs(user_id, updated_at);
create index if not exists dua_user_states_user_id_updated_at_idx on public.dua_user_states(user_id, updated_at);
create index if not exists reminder_categories_user_id_updated_at_idx on public.reminder_categories(user_id, updated_at);
create index if not exists reminder_rules_user_id_updated_at_idx on public.reminder_rules(user_id, updated_at);

create index if not exists daily_amal_logs_user_id_local_date_idx on public.daily_amal_logs(user_id, local_date);
create index if not exists dhikr_logs_user_id_log_date_idx on public.dhikr_logs(user_id, log_date);
create index if not exists reading_logs_user_id_log_date_idx on public.reading_logs(user_id, log_date);
create index if not exists reflection_logs_user_id_log_date_idx on public.reflection_logs(user_id, log_date);
create index if not exists prayer_logs_user_id_local_date_idx on public.prayer_logs(user_id, local_date);
create index if not exists kaza_logs_user_id_local_date_idx on public.kaza_logs(user_id, local_date);

create index if not exists tracker_categories_user_id_deleted_at_idx on public.tracker_categories(user_id, deleted_at);
create index if not exists tracker_items_user_id_deleted_at_idx on public.tracker_items(user_id, deleted_at);
create index if not exists daily_amal_logs_user_id_deleted_at_idx on public.daily_amal_logs(user_id, deleted_at);
create index if not exists dhikr_items_user_id_deleted_at_idx on public.dhikr_items(user_id, deleted_at);
create index if not exists dhikr_logs_user_id_deleted_at_idx on public.dhikr_logs(user_id, deleted_at);
create index if not exists reading_items_user_id_deleted_at_idx on public.reading_items(user_id, deleted_at);
create index if not exists reading_logs_user_id_deleted_at_idx on public.reading_logs(user_id, deleted_at);
create index if not exists reflection_logs_user_id_deleted_at_idx on public.reflection_logs(user_id, deleted_at);
create index if not exists prayer_logs_user_id_deleted_at_idx on public.prayer_logs(user_id, deleted_at);
create index if not exists kaza_trackers_user_id_deleted_at_idx on public.kaza_trackers(user_id, deleted_at);
create index if not exists kaza_logs_user_id_deleted_at_idx on public.kaza_logs(user_id, deleted_at);
create index if not exists dua_user_states_user_id_deleted_at_idx on public.dua_user_states(user_id, deleted_at);
create index if not exists reminder_categories_user_id_deleted_at_idx on public.reminder_categories(user_id, deleted_at);
create index if not exists reminder_rules_user_id_deleted_at_idx on public.reminder_rules(user_id, deleted_at);


-- 2. Paginated Bootstrap Restore RPC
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
      union all select max(server_version) from public.prayer_time_settings where user_id = owner_user_id
      union all select max(server_version) from public.notification_settings where user_id = owner_user_id
      union all select max(server_version) from public.tracker_categories where user_id = owner_user_id
      union all select max(server_version) from public.tracker_items where user_id = owner_user_id
      union all select max(server_version) from public.daily_amal_logs where user_id = owner_user_id
      union all select max(server_version) from public.dhikr_items where user_id = owner_user_id
      union all select max(server_version) from public.dhikr_logs where user_id = owner_user_id
      union all select max(server_version) from public.reading_items where user_id = owner_user_id
      union all select max(server_version) from public.reading_logs where user_id = owner_user_id
      union all select max(server_version) from public.reflection_logs where user_id = owner_user_id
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
    union all select 'prayer_time_settings', row.server_version, to_jsonb(row) from public.prayer_time_settings row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'notification_settings', row.server_version, to_jsonb(row) from public.notification_settings row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'tracker_categories', row.server_version, to_jsonb(row) from public.tracker_categories row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'tracker_items', row.server_version, to_jsonb(row) from public.tracker_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'daily_amal_logs', row.server_version, to_jsonb(row) from public.daily_amal_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'dhikr_items', row.server_version, to_jsonb(row) from public.dhikr_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'dhikr_logs', row.server_version, to_jsonb(row) from public.dhikr_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reading_items', row.server_version, to_jsonb(row) from public.reading_items row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reading_logs', row.server_version, to_jsonb(row) from public.reading_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
    union all select 'reflection_logs', row.server_version, to_jsonb(row) from public.reflection_logs row where row.user_id = owner_user_id and row.deleted_at is null and row.server_version > since_cursor and row.server_version <= snapshot_cursor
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
      'prayer_time_settings', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'prayer_time_settings'), '[]'::jsonb),
      'notification_settings', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'notification_settings'), '[]'::jsonb),
      'tracker_categories', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'tracker_categories'), '[]'::jsonb),
      'tracker_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'tracker_items'), '[]'::jsonb),
      'daily_amal_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'daily_amal_logs'), '[]'::jsonb),
      'dhikr_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'dhikr_items'), '[]'::jsonb),
      'dhikr_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'dhikr_logs'), '[]'::jsonb),
      'reading_items', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reading_items'), '[]'::jsonb),
      'reading_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reading_logs'), '[]'::jsonb),
      'reflection_logs', coalesce((select jsonb_agg(payload) from temp_bootstrap_page where table_name = 'reflection_logs'), '[]'::jsonb),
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
