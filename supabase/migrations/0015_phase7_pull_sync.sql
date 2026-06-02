-- Migration 0015: Backend Phase 7 Pull Sync
--
-- Adds a monotonic server cursor and a pull-only RPC for the Phase 7 tables:
-- app_settings, tracker_categories, and tracker_items.

create sequence if not exists public.sync_server_version_seq as bigint;

alter table public.app_settings
  add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
alter table public.tracker_categories
  add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
alter table public.tracker_items
  add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);

create index if not exists app_settings_user_id_server_version_idx
  on public.app_settings(user_id, server_version);
create index if not exists tracker_categories_user_id_server_version_idx
  on public.tracker_categories(user_id, server_version);
create index if not exists tracker_items_user_id_server_version_idx
  on public.tracker_items(user_id, server_version);

create or replace function public.sync_set_server_version()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  if tg_op = 'UPDATE' or new.server_version is null then
    new.server_version := nextval('public.sync_server_version_seq'::regclass);
  end if;

  return new;
end;
$$;

drop trigger if exists set_app_settings_server_version on public.app_settings;
create trigger set_app_settings_server_version
  before insert or update on public.app_settings
  for each row execute function public.sync_set_server_version();

drop trigger if exists set_tracker_categories_server_version on public.tracker_categories;
create trigger set_tracker_categories_server_version
  before insert or update on public.tracker_categories
  for each row execute function public.sync_set_server_version();

drop trigger if exists set_tracker_items_server_version on public.tracker_items;
create trigger set_tracker_items_server_version
  before insert or update on public.tracker_items
  for each row execute function public.sync_set_server_version();

create or replace function public.sync_phase7_try_bigint(value text)
returns bigint
language plpgsql
immutable
as $$
begin
  if value is null or btrim(value) = '' then
    return null;
  end if;

  return value::bigint;
exception
  when others then
    return null;
end;
$$;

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
    raise exception 'Authentication is required for sync_pull_v1.';
  end if;

  if request is null or jsonb_typeof(request) <> 'object' then
    raise exception 'sync_pull_v1 request must be a JSON object';
  end if;

  device_id := public.sync_phase6_try_uuid(request->>'deviceId');
  if device_id is null then
    raise exception 'sync_pull_v1 requires a valid deviceId UUID';
  end if;

  since_cursor_text := request->>'sinceCursor';
  if since_cursor_text is null or btrim(since_cursor_text) = '' then
    since_cursor := 0;
  else
    since_cursor := public.sync_phase7_try_bigint(since_cursor_text);
    if since_cursor is null then
      raise exception 'sync_pull_v1 sinceCursor must be a non-negative bigint string';
    end if;
  end if;

  if since_cursor < 0 then
    raise exception 'sync_pull_v1 sinceCursor must be non-negative';
  end if;

  with combined_changes as (
    select
      'app_settings'::text as table_name,
      row.id as remote_id,
      row.server_version,
      row.version,
      row.deleted_at,
      jsonb_build_object(
        'remote_id', row.id::text,
        'user_id', row.user_id::text,
        'created_at', row.created_at,
        'updated_at', row.updated_at,
        'deleted_at', row.deleted_at,
        'version', row.version,
        'source_device_id', row.source_device_id::text,
        'server_version', row.server_version,
        'key', row.key,
        'value', row.value,
        'metadata_json', row.metadata_json
      ) as payload
    from public.app_settings row
    where row.user_id = owner_user_id
      and row.server_version > since_cursor

    union all

    select
      'tracker_categories'::text as table_name,
      row.id as remote_id,
      row.server_version,
      row.version,
      row.deleted_at,
      jsonb_build_object(
        'remote_id', row.id::text,
        'user_id', row.user_id::text,
        'created_at', row.created_at,
        'updated_at', row.updated_at,
        'deleted_at', row.deleted_at,
        'version', row.version,
        'source_device_id', row.source_device_id::text,
        'server_version', row.server_version,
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
      ) as payload
    from public.tracker_categories row
    where row.user_id = owner_user_id
      and row.server_version > since_cursor

    union all

    select
      'tracker_items'::text as table_name,
      row.id as remote_id,
      row.server_version,
      row.version,
      row.deleted_at,
      jsonb_build_object(
        'remote_id', row.id::text,
        'user_id', row.user_id::text,
        'created_at', row.created_at,
        'updated_at', row.updated_at,
        'deleted_at', row.deleted_at,
        'version', row.version,
        'source_device_id', row.source_device_id::text,
        'server_version', row.server_version,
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
      ) as payload
    from public.tracker_items row
    where row.user_id = owner_user_id
      and row.server_version > since_cursor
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

comment on function public.sync_pull_v1(jsonb) is
  'Backend Phase 7 cloud-to-local pull RPC for app_settings, tracker_categories, and tracker_items. Returns changes ordered by monotonic server_version ascending.';

revoke all on function public.sync_set_server_version() from public;
revoke all on function public.sync_phase7_try_bigint(text) from public;
revoke all on function public.sync_pull_v1(jsonb) from public;
grant execute on function public.sync_pull_v1(jsonb) to authenticated;
