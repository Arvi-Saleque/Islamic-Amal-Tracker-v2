-- Migration 0019: Phase 9F Reading Logs Sync

--------------------------------------------------------------------------------
-- 1. Add server_version, stable relationships, and unique constraints
--------------------------------------------------------------------------------
do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'reading_logs'
      and column_name = 'tracker_item_remote_id'
      and data_type <> 'uuid'
  ) then
    alter table public.reading_logs
      alter column tracker_item_remote_id type uuid
      using public.sync_phase6_try_uuid(tracker_item_remote_id);
  end if;
end $$;

alter table public.reading_logs add column if not exists tracker_item_remote_id uuid;
alter table public.reading_logs add column if not exists tracker_item_local_id text;
alter table public.reading_logs add column if not exists log_date date;
alter table public.reading_logs add column if not exists completed_at timestamptz;
alter table public.reading_logs add column if not exists reading_type text not null default 'custom';
alter table public.reading_logs add column if not exists target_value double precision;
alter table public.reading_logs add column if not exists completed_value double precision not null default 0;
alter table public.reading_logs add column if not exists unit text not null default 'custom';
alter table public.reading_logs add column if not exists source_name text;
alter table public.reading_logs add column if not exists start_reference text;
alter table public.reading_logs add column if not exists end_reference text;
alter table public.reading_logs add column if not exists duration_minutes integer;
alter table public.reading_logs add column if not exists note text;

update public.reading_logs
set tracker_item_remote_id = coalesce(tracker_item_remote_id, tracker_item_id),
    log_date = coalesce(log_date, local_date),
    completed_value = greatest(coalesce(completed_value, 0), 0)
where tracker_item_remote_id is null
   or log_date is null;

with duplicates as (
  select id,
         row_number() over (
           partition by user_id, coalesce(tracker_item_remote_id, tracker_item_id), coalesce(log_date, local_date)
           order by updated_at desc
         ) as rn
  from public.reading_logs
)
delete from public.reading_logs
where id in (select id from duplicates where rn > 1);

delete from public.reading_logs row
where row.tracker_item_remote_id is null
   or row.log_date is null
   or not exists (
     select 1
     from public.tracker_items item
     where item.id = row.tracker_item_remote_id
   );

alter table public.reading_logs alter column tracker_item_remote_id set not null;
alter table public.reading_logs alter column log_date set not null;
alter table public.reading_logs drop constraint if exists reading_logs_user_item_date_key;
alter table public.reading_logs drop constraint if exists reading_logs_user_tracker_item_remote_log_date_key;
alter table public.reading_logs add constraint reading_logs_user_tracker_item_remote_log_date_key
  unique (user_id, tracker_item_remote_id, log_date);

alter table public.reading_logs drop constraint if exists reading_logs_tracker_item_remote_id_fkey;
alter table public.reading_logs add constraint reading_logs_tracker_item_remote_id_fkey
  foreign key (tracker_item_remote_id) references public.tracker_items(id) on delete cascade;

create index if not exists reading_logs_user_id_tracker_item_remote_log_date_idx
  on public.reading_logs(user_id, tracker_item_remote_id, log_date);

alter table public.reading_logs add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists reading_logs_user_id_server_version_idx on public.reading_logs(user_id, server_version);
drop trigger if exists set_reading_logs_server_version on public.reading_logs;
create trigger set_reading_logs_server_version
  before insert or update on public.reading_logs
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
      'prayer_logs', coalesce(prayer_log_rows, '[]'::json),
      'kaza_trackers', coalesce(kaza_tracker_rows, '[]'::json),
      'kaza_logs', coalesce(kaza_log_rows, '[]'::json)
    )
  );
end;
$$ language plpgsql security definer set search_path = public;
