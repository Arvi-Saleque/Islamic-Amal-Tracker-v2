-- Migration: 0023_phase9_server_version_backfill.sql
-- Idempotently ensure server_version columns exist on all 14 sync tables.
-- Redefine sync_bootstrap_restore_v1 using explicit versions.server_version qualification.

alter table public.app_settings add column if not exists server_version bigint not null default 1;
alter table public.tracker_categories add column if not exists server_version bigint not null default 1;
alter table public.tracker_items add column if not exists server_version bigint not null default 1;
alter table public.daily_amal_logs add column if not exists server_version bigint not null default 1;
alter table public.dhikr_items add column if not exists server_version bigint not null default 1;
alter table public.dhikr_logs add column if not exists server_version bigint not null default 1;
alter table public.reading_items add column if not exists server_version bigint not null default 1;
alter table public.reading_logs add column if not exists server_version bigint not null default 1;
alter table public.prayer_logs add column if not exists server_version bigint not null default 1;
alter table public.kaza_trackers add column if not exists server_version bigint not null default 1;
alter table public.kaza_logs add column if not exists server_version bigint not null default 1;
alter table public.reminder_categories add column if not exists server_version bigint not null default 1;
alter table public.reminder_rules add column if not exists server_version bigint not null default 1;
alter table public.dua_user_states add column if not exists server_version bigint not null default 1;

-- Redefine sync_bootstrap_restore_v1
create or replace function public.sync_bootstrap_restore_v1(
  "deviceId" text,
  "schemaVersion" integer
)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  owner_user_id uuid := auth.uid();
  device_uuid uuid;
  server_cursor bigint;
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_bootstrap_restore_v1.'
      using errcode = '28000';
  end if;

  device_uuid := public.sync_phase6_try_uuid("deviceId");
  if device_uuid is null then
    raise exception 'sync_bootstrap_restore_v1 requires a valid deviceId UUID'
      using errcode = '22023';
  end if;

  if "schemaVersion" is null or "schemaVersion" < 1 then
    raise exception 'sync_bootstrap_restore_v1 requires numeric schemaVersion'
      using errcode = '22023';
  end if;

  select coalesce(max(versions.server_version), 0)
  into server_cursor
  from (
    select server_version from public.app_settings where user_id = owner_user_id
    union all select server_version from public.tracker_categories where user_id = owner_user_id
    union all select server_version from public.tracker_items where user_id = owner_user_id
    union all select server_version from public.daily_amal_logs where user_id = owner_user_id
    union all select server_version from public.dhikr_items where user_id = owner_user_id
    union all select server_version from public.dhikr_logs where user_id = owner_user_id
    union all select server_version from public.reading_items where user_id = owner_user_id
    union all select server_version from public.reading_logs where user_id = owner_user_id
    union all select server_version from public.prayer_logs where user_id = owner_user_id
    union all select server_version from public.kaza_trackers where user_id = owner_user_id
    union all select server_version from public.kaza_logs where user_id = owner_user_id
    union all select server_version from public.dua_user_states where user_id = owner_user_id
    union all select server_version from public.reminder_categories where user_id = owner_user_id
    union all select server_version from public.reminder_rules where user_id = owner_user_id
  ) versions;

  return jsonb_build_object(
    'serverCursor', server_cursor::text,
    'tables', jsonb_build_object(
      'app_settings', coalesce((select jsonb_agg(to_jsonb(row)) from public.app_settings row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'tracker_categories', coalesce((select jsonb_agg(to_jsonb(row)) from public.tracker_categories row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'tracker_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.tracker_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'daily_amal_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.daily_amal_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'dhikr_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.dhikr_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'dhikr_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.dhikr_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reading_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.reading_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reading_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.reading_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'prayer_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.prayer_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'kaza_trackers', coalesce((select jsonb_agg(to_jsonb(row)) from public.kaza_trackers row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'kaza_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.kaza_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'dua_user_states', coalesce((select jsonb_agg(to_jsonb(row)) from public.dua_user_states row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reminder_categories', coalesce((select jsonb_agg(to_jsonb(row)) from public.reminder_categories row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reminder_rules', coalesce((select jsonb_agg(to_jsonb(row)) from public.reminder_rules row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb)
    )
  );
end;
$$;

comment on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) is
  'Backend Phase 9H bootstrap restore RPC includes reminder_categories before reminder_rules for local alarm rescheduling.';

revoke all on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) from public;
grant execute on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) to authenticated;
