-- Migration 0020: Phase 9G Dua User States Sync

--------------------------------------------------------------------------------
-- 1. Add server_version
--------------------------------------------------------------------------------
alter table public.dua_user_states add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists dua_user_states_user_id_server_version_idx on public.dua_user_states(user_id, server_version);
drop trigger if exists set_dua_user_states_server_version on public.dua_user_states;
create trigger set_dua_user_states_server_version
  before insert or update on public.dua_user_states
  for each row execute function public.sync_set_server_version();

--------------------------------------------------------------------------------
-- 2. Update Bootstrap Restore
--------------------------------------------------------------------------------
create or replace function public.sync_bootstrap_restore_v1(
  p_user_id uuid,
  p_device_id uuid,
  p_schema_version integer
) returns json as $$
declare
  app_setting_rows json;
  tracker_category_rows json;
  tracker_item_rows json;
  daily_amal_log_rows json;
  dhikr_item_rows json;
  dhikr_log_rows json;
  reading_item_rows json;
  reading_log_rows json;
  dua_user_state_rows json;
  prayer_log_rows json;
  kaza_tracker_rows json;
  kaza_log_rows json;
  server_cursor text;
begin
  if p_schema_version < 1 then
    raise exception 'Unsupported schema version: %', p_schema_version;
  end if;

  select json_agg(row_to_json(t)) into app_setting_rows
  from (select * from public.app_settings where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into tracker_category_rows
  from (select * from public.tracker_categories where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into tracker_item_rows
  from (select * from public.tracker_items where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into daily_amal_log_rows
  from (select * from public.daily_amal_logs where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into dhikr_item_rows
  from (select * from public.dhikr_items where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into dhikr_log_rows
  from (select * from public.dhikr_logs where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into reading_item_rows
  from (select * from public.reading_items where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into reading_log_rows
  from (select * from public.reading_logs where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into dua_user_state_rows
  from (select * from public.dua_user_states where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into prayer_log_rows
  from (select * from public.prayer_logs where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into kaza_tracker_rows
  from (select * from public.kaza_trackers where user_id = p_user_id and deleted_at is null) t;

  select json_agg(row_to_json(t)) into kaza_log_rows
  from (select * from public.kaza_logs where user_id = p_user_id and deleted_at is null) t;

  server_cursor := (extract(epoch from now()) * 1000)::bigint::text;

  return json_build_object(
    'serverCursor', server_cursor,
    'tables', json_build_object(
      'app_settings', coalesce(app_setting_rows, '[]'::json),
      'tracker_categories', coalesce(tracker_category_rows, '[]'::json),
      'tracker_items', coalesce(tracker_item_rows, '[]'::json),
      'daily_amal_logs', coalesce(daily_amal_log_rows, '[]'::json),
      'dhikr_items', coalesce(dhikr_item_rows, '[]'::json),
      'dhikr_logs', coalesce(dhikr_log_rows, '[]'::json),
      'reading_items', coalesce(reading_item_rows, '[]'::json),
      'reading_logs', coalesce(reading_log_rows, '[]'::json),
      'dua_user_states', coalesce(dua_user_state_rows, '[]'::json),
      'prayer_logs', coalesce(prayer_log_rows, '[]'::json),
      'kaza_trackers', coalesce(kaza_tracker_rows, '[]'::json),
      'kaza_logs', coalesce(kaza_log_rows, '[]'::json)
    )
  );
end;
$$ language plpgsql security definer set search_path = public;
