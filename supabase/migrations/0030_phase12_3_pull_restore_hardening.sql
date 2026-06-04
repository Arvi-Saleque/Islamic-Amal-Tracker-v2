-- Migration 0030: Phase 12.3 RPC Validation Hardening for Pull and Restore
-- Enforces auth.uid() isolation across all 17 tables, validates inputs, and ensures schema version compatibility.

create or replace function public.sync_pull_v1(jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  request alias for $1;
  owner_user_id uuid;
  device_id uuid;
  since_cursor_text text;
  since_cursor bigint;
  server_cursor bigint;
  changes jsonb;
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

  with combined_changes as (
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
    union all select 'reflection_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reflection_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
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
    limit 500
  )
  select
    coalesce(
      jsonb_agg(
        jsonb_build_object(
          'table', table_name,
          'remoteId', remote_id::text,
          'operation', case when deleted_at is null then 'upsert' else 'delete' end,
          'serverVersion', server_version,
          'version', version,
          'deletedAt', deleted_at,
          'payload', payload
        )
        order by server_version asc
      ),
      '[]'::jsonb
    ),
    coalesce(max(server_version), since_cursor)
  into changes, server_cursor
  from page;

  return jsonb_build_object(
    'serverCursor', server_cursor::text,
    'changes', changes
  );
end;
$$;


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
    raise exception 'Authentication is required for sync_bootstrap_restore_v1.' using errcode = '28000';
  end if;

  device_uuid := public.sync_phase6_try_uuid("deviceId");
  if device_uuid is null then
    raise exception 'sync_bootstrap_restore_v1 requires a valid deviceId UUID' using errcode = '22023';
  end if;

  if "schemaVersion" is null or "schemaVersion" <> 1 then
    raise exception 'sync_bootstrap_restore_v1 unsupported schemaVersion' using errcode = '22023';
  end if;

  select coalesce(max(server_version), 0)
  into server_cursor
  from (
    select server_version from public.app_settings where user_id = owner_user_id
    union all select server_version from public.prayer_time_settings where user_id = owner_user_id
    union all select server_version from public.notification_settings where user_id = owner_user_id
    union all select server_version from public.tracker_categories where user_id = owner_user_id
    union all select server_version from public.tracker_items where user_id = owner_user_id
    union all select server_version from public.daily_amal_logs where user_id = owner_user_id
    union all select server_version from public.dhikr_items where user_id = owner_user_id
    union all select server_version from public.dhikr_logs where user_id = owner_user_id
    union all select server_version from public.reading_items where user_id = owner_user_id
    union all select server_version from public.reading_logs where user_id = owner_user_id
    union all select server_version from public.reflection_logs where user_id = owner_user_id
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
      'prayer_time_settings', coalesce((select jsonb_agg(to_jsonb(row)) from public.prayer_time_settings row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'notification_settings', coalesce((select jsonb_agg(to_jsonb(row)) from public.notification_settings row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'tracker_categories', coalesce((select jsonb_agg(to_jsonb(row)) from public.tracker_categories row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'tracker_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.tracker_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'daily_amal_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.daily_amal_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'dhikr_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.dhikr_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'dhikr_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.dhikr_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reading_items', coalesce((select jsonb_agg(to_jsonb(row)) from public.reading_items row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reading_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.reading_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
      'reflection_logs', coalesce((select jsonb_agg(to_jsonb(row)) from public.reflection_logs row where row.user_id = owner_user_id and row.deleted_at is null), '[]'::jsonb),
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
