-- Migration 0016: Backend Phase 8 Bootstrap Restore
--
-- Adds a full-restore RPC for fresh local databases after login.
--
-- Bootstrap restore is intentionally not incremental pull sync. It returns the
-- full cloud copy for the authenticated user for the initial Phase 8 table set:
-- app_settings, tracker_categories, and tracker_items. The Flutter app must
-- apply these rows into local Drift first; screens continue reading from Drift.

create or replace function public.sync_bootstrap_restore_v1(jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  request alias for $1;
  owner_user_id uuid;
  device_id uuid;
  schema_version numeric;
  supported_schema_version constant integer := 1;
  server_cursor bigint;
  app_settings_rows jsonb;
  tracker_category_rows jsonb;
  tracker_item_rows jsonb;
begin
  owner_user_id := auth.uid();
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_bootstrap_restore_v1.'
      using errcode = '28000';
  end if;

  if request is null or jsonb_typeof(request) <> 'object' then
    raise exception 'sync_bootstrap_restore_v1 request must be a JSON object'
      using errcode = '22023';
  end if;

  if nullif(request->>'deviceId', '') is null then
    raise exception 'sync_bootstrap_restore_v1 requires deviceId'
      using errcode = '22023';
  end if;

  device_id := public.sync_phase6_try_uuid(request->>'deviceId');
  if device_id is null then
    raise exception 'sync_bootstrap_restore_v1 requires a valid deviceId UUID'
      using errcode = '22023';
  end if;

  if not request ? 'schemaVersion'
    or request->'schemaVersion' is null
    or jsonb_typeof(request->'schemaVersion') <> 'number' then
    raise exception 'sync_bootstrap_restore_v1 requires numeric schemaVersion'
      using errcode = '22023';
  end if;

  schema_version := (request->>'schemaVersion')::numeric;
  if schema_version <> trunc(schema_version) then
    raise exception 'sync_bootstrap_restore_v1 requires integer schemaVersion'
      using errcode = '22023';
  end if;

  if schema_version::integer <> supported_schema_version then
    raise exception 'unsupported_bootstrap_schema_version'
      using
        errcode = '22023',
        detail = jsonb_build_object(
          'reason', 'unsupported_schema_version',
          'schemaVersion', schema_version::integer,
          'supportedSchemaVersion', supported_schema_version
        )::text;
  end if;

  -- Register or touch the authenticated device without trusting any client
  -- supplied user_id. If a UUID collision belongs to another user, the WHERE
  -- clause prevents reassignment.
  insert into public.user_devices (
    id,
    user_id,
    platform,
    last_seen_at
  )
  values (
    device_id,
    owner_user_id,
    'unknown',
    now()
  )
  on conflict (id) do update
  set last_seen_at = excluded.last_seen_at,
      updated_at = now()
  where public.user_devices.user_id = owner_user_id;

  -- Capture the restore cursor and rows in one statement snapshot. Future
  -- Phase 7 pull sync can continue from this cursor without re-downloading the
  -- full restored dataset, while changes after this snapshot remain pullable.
  with restore_cursor as (
    select greatest(
      coalesce((select max(row.server_version) from public.app_settings row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.tracker_categories row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.tracker_items row where row.user_id = owner_user_id), 0)
    ) as cursor_value
  ),
  app_settings_restore as (
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', row.id::text,
          'remote_id', row.id::text,
          'remoteId', row.id::text,
          'user_id', row.user_id::text,
          'created_at', row.created_at,
          'updated_at', row.updated_at,
          'deleted_at', row.deleted_at,
          'version', row.version,
          'source_device_id', row.source_device_id::text,
          'server_version', row.server_version,
          'serverVersion', row.server_version,
          'key', row.key,
          'value', row.value,
          'metadata_json', row.metadata_json
        )
        order by row.server_version asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.app_settings row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  tracker_categories_restore as (
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', row.id::text,
          'remote_id', row.id::text,
          'remoteId', row.id::text,
          'user_id', row.user_id::text,
          'created_at', row.created_at,
          'updated_at', row.updated_at,
          'deleted_at', row.deleted_at,
          'version', row.version,
          'source_device_id', row.source_device_id::text,
          'server_version', row.server_version,
          'serverVersion', row.server_version,
          'section', row.section,
          'name', row.name,
          'description', row.description,
          'icon_key', row.icon_key,
          'color_key', row.color_key,
          'color_token', row.color_token,
          'sort_order', row.sort_order,
          'is_default', row.is_default,
          'is_archived', row.is_archived,
          'metadata_json', row.metadata_json
        )
        order by row.server_version asc, row.sort_order asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.tracker_categories row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  tracker_items_restore as (
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', row.id::text,
          'remote_id', row.id::text,
          'remoteId', row.id::text,
          'user_id', row.user_id::text,
          'created_at', row.created_at,
          'updated_at', row.updated_at,
          'deleted_at', row.deleted_at,
          'version', row.version,
          'source_device_id', row.source_device_id::text,
          'server_version', row.server_version,
          'serverVersion', row.server_version,
          'section', row.section,
          'category_id', row.category_id::text,
          'category_local_id', row.category_local_id,
          'category_remote_id', row.category_remote_id::text,
          'title', row.title,
          'description', row.description,
          'tracking_type', row.tracking_type,
          'tracker_type', row.tracker_type,
          'target_count', row.target_count,
          'target_value', row.target_value,
          'unit', row.unit,
          'schedule_json', row.schedule_json,
          'sort_order', row.sort_order,
          'is_active', row.is_active,
          'is_default', row.is_default,
          'is_favorite', row.is_favorite,
          'is_archived', row.is_archived,
          'reminder_enabled', row.reminder_enabled,
          'routine_slot', row.routine_slot,
          'icon_key', row.icon_key,
          'color_token', row.color_token,
          'metadata_json', row.metadata_json
        )
        order by row.server_version asc, row.sort_order asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.tracker_items row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  )
  select
    restore_cursor.cursor_value,
    app_settings_restore.rows,
    tracker_categories_restore.rows,
    tracker_items_restore.rows
  into
    server_cursor,
    app_settings_rows,
    tracker_category_rows,
    tracker_item_rows
  from restore_cursor
  cross join app_settings_restore
  cross join tracker_categories_restore
  cross join tracker_items_restore;

  return jsonb_build_object(
    'serverCursor', server_cursor::text,
    'tables', jsonb_build_object(
      'app_settings', app_settings_rows,
      'tracker_categories', tracker_category_rows,
      'tracker_items', tracker_item_rows
    )
  );
end;
$$;

comment on function public.sync_bootstrap_restore_v1(jsonb) is
  'Backend Phase 8 full bootstrap restore RPC. Authenticated full restore only for app_settings, tracker_categories, and tracker_items; not incremental pull sync.';

revoke all on function public.sync_bootstrap_restore_v1(jsonb) from public;
grant execute on function public.sync_bootstrap_restore_v1(jsonb) to authenticated;
