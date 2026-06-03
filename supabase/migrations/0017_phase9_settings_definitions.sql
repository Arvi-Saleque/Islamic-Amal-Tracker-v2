-- Migration 0017: Phase 9 Settings & Definitions Expansion

--------------------------------------------------------------------------------
-- 1. Align dhikr_items and reading_items schema with tracker_items
--------------------------------------------------------------------------------
alter table public.dhikr_items add column if not exists category_id uuid references public.tracker_categories(id) on delete set null;
alter table public.dhikr_items add column if not exists category_local_id text;
alter table public.dhikr_items add column if not exists category_remote_id uuid;
alter table public.dhikr_items add column if not exists description text;
alter table public.dhikr_items add column if not exists tracking_type text;
alter table public.dhikr_items add column if not exists tracker_type text;
alter table public.dhikr_items add column if not exists target_value double precision;
alter table public.dhikr_items add column if not exists unit text;
alter table public.dhikr_items add column if not exists is_favorite boolean not null default false;
alter table public.dhikr_items add column if not exists is_archived boolean not null default false;
alter table public.dhikr_items add column if not exists reminder_enabled boolean not null default false;
alter table public.dhikr_items add column if not exists routine_slot text;
alter table public.dhikr_items add column if not exists icon_key text;
alter table public.dhikr_items add column if not exists color_token text;
alter table public.dhikr_items add column if not exists section text;
alter table public.dhikr_items add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists dhikr_items_user_id_server_version_idx on public.dhikr_items(user_id, server_version);
drop trigger if exists set_dhikr_items_server_version on public.dhikr_items;
create trigger set_dhikr_items_server_version
  before insert or update on public.dhikr_items
  for each row execute function public.sync_set_server_version();

alter table public.reading_items add column if not exists category_id uuid references public.tracker_categories(id) on delete set null;
alter table public.reading_items add column if not exists category_local_id text;
alter table public.reading_items add column if not exists category_remote_id uuid;
alter table public.reading_items add column if not exists description text;
alter table public.reading_items add column if not exists tracking_type text;
alter table public.reading_items add column if not exists tracker_type text;
alter table public.reading_items add column if not exists target_value double precision;
alter table public.reading_items add column if not exists unit text;
alter table public.reading_items add column if not exists is_favorite boolean not null default false;
alter table public.reading_items add column if not exists is_archived boolean not null default false;
alter table public.reading_items add column if not exists reminder_enabled boolean not null default false;
alter table public.reading_items add column if not exists routine_slot text;
alter table public.reading_items add column if not exists icon_key text;
alter table public.reading_items add column if not exists color_token text;
alter table public.reading_items add column if not exists section text;
alter table public.reading_items add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists reading_items_user_id_server_version_idx on public.reading_items(user_id, server_version);
drop trigger if exists set_reading_items_server_version on public.reading_items;
create trigger set_reading_items_server_version
  before insert or update on public.reading_items
  for each row execute function public.sync_set_server_version();

--------------------------------------------------------------------------------
-- 2. Replace sync_phase6_row_state
--------------------------------------------------------------------------------
create or replace function public.sync_phase6_row_state(
  table_name text,
  owner_user_id uuid,
  record_id uuid
)
returns jsonb
language plpgsql
volatile
as $$
declare
  state jsonb;
begin
  if table_name = 'app_settings' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.app_settings r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'tracker_categories' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.tracker_categories r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'tracker_items' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.tracker_items r
    where r.id = record_id and r.user_id = owner_user_id;
  end if;

  return state;
end;
$$;


--------------------------------------------------------------------------------
-- 3. Replace sync_push_v1
--------------------------------------------------------------------------------
create or replace function public.sync_push_v1(jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  request_body jsonb := $1;
  owner_user_id uuid := auth.uid();
  device_id_text text;
  device_id uuid;
  operations jsonb;
  operation jsonb;

  operation_id_text text;
  operation_uuid uuid;
  table_name text;
  record_remote_id_text text;
  record_remote_uuid uuid;
  operation_type text;
  base_version integer;
  payload jsonb;
  payload_remote_id_text text;

  created_at_value timestamptz;
  updated_at_value timestamptz;
  deleted_at_value timestamptz;
  payload_version integer;
  existing_version integer;
  server_state jsonb;

  category_remote_id uuid;
  category_local_id text;

  accepted jsonb := '[]'::jsonb;
  conflicts jsonb := '[]'::jsonb;
  rejected jsonb := '[]'::jsonb;
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_push_v1.'
      using errcode = '28000';
  end if;

  if request_body is null or jsonb_typeof(request_body) <> 'object' then
    raise exception 'sync_push_v1 request must be a JSON object'
      using errcode = '22023';
  end if;

  device_id_text := request_body->>'deviceId';
  device_id := public.sync_phase6_try_uuid(device_id_text);
  if device_id is null then
    raise exception 'sync_push_v1 requires a valid deviceId UUID'
      using errcode = '22023';
  end if;

  operations := request_body->'operations';
  if operations is null or jsonb_typeof(operations) <> 'array' then
    raise exception 'sync_push_v1 requires operations to be an array'
      using errcode = '22023';
  end if;

  for operation in select value from jsonb_array_elements(operations)
  loop
    operation_id_text := null;
    operation_uuid := null;
    table_name := null;
    record_remote_id_text := null;
    record_remote_uuid := null;
    operation_type := null;
    base_version := null;
    payload := null;
    payload_remote_id_text := null;
    payload_version := 1;
    existing_version := null;
    server_state := null;
    category_remote_id := null;
    category_local_id := null;

    begin
      if operation is null or jsonb_typeof(operation) <> 'object' then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            null,
            null,
            null,
            'invalid_operation',
            'Operation must be a JSON object.'
          )
        );
        continue;
      end if;

      operation_id_text := operation->>'operationId';
      table_name := operation->>'tableName';
      record_remote_id_text := operation->>'recordRemoteId';
      operation_type := operation->>'operationType';

      operation_uuid := public.sync_phase6_try_uuid(operation_id_text);
      record_remote_uuid := public.sync_phase6_try_uuid(record_remote_id_text);

      if operation_uuid is null then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'invalid_operation_id',
            'operationId must be a UUID.'
          )
        );
        continue;
      end if;

      if record_remote_uuid is null then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'invalid_record_remote_id',
            'recordRemoteId must be a UUID.'
          )
        );
        continue;
      end if;

      if table_name not in ('app_settings', 'tracker_categories', 'tracker_items', 'dhikr_items', 'reading_items') then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'table_not_allowed',
            'Backend Phase 9 only accepts app_settings, tracker_categories, tracker_items, dhikr_items, reading_items.'
          )
        );
        continue;
      end if;

      if operation_type not in ('upsert', 'delete') then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'operation_type_not_allowed',
            'operationType must be upsert or delete.'
          )
        );
        continue;
      end if;

      if exists (
        select 1
        from public.sync_operation_log log
        where log.operation_id = operation_uuid
          and log.user_id = owner_user_id
      ) then
        server_state := public.sync_phase6_row_state(
          table_name,
          owner_user_id,
          record_remote_uuid
        );
        accepted := accepted || jsonb_build_array(
          public.sync_phase6_accepted_operation(
            operation_uuid,
            table_name,
            record_remote_uuid,
            coalesce(
              server_state,
              jsonb_build_object(
                'serverVersion', 0,
                'serverUpdatedAt', now(),
                'serverPayloadJson', '{}'::jsonb
              )
            )
          )
        );
        continue;
      end if;

      if operation ? 'baseVersion' and operation->'baseVersion' <> 'null'::jsonb then
        if jsonb_typeof(operation->'baseVersion') <> 'number' then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_base_version',
              'baseVersion must be an integer when provided.'
            )
          );
          continue;
        end if;

        base_version := (operation->>'baseVersion')::integer;
      end if;

      if operation ? 'payload' then
        payload := operation->'payload';
      elsif operation ? 'payloadJson' and jsonb_typeof(operation->'payloadJson') = 'string' then
        begin
          payload := (operation->>'payloadJson')::jsonb;
        exception
          when others then
            payload := null;
        end;
      end if;

      if payload is null or jsonb_typeof(payload) <> 'object' then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'invalid_payload',
            'Payload must be a JSON object.'
          )
        );
        continue;
      end if;

      payload_remote_id_text := coalesce(payload->>'remote_id', payload->>'remoteId');
      if payload_remote_id_text is not null and payload_remote_id_text <> record_remote_uuid::text then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'remote_id_mismatch',
            'Payload remote_id/remoteId must match recordRemoteId.'
          )
        );
        continue;
      end if;

      server_state := public.sync_phase6_row_state(
        table_name,
        owner_user_id,
        record_remote_uuid
      );

      if server_state is not null then
        existing_version := (server_state->>'serverVersion')::integer;
      end if;

      if base_version is not null
        and existing_version is not null
        and existing_version <> base_version then
        conflicts := conflicts || jsonb_build_array(
          jsonb_build_object(
            'operationId', operation_uuid::text,
            'tableName', table_name,
            'recordRemoteId', record_remote_uuid::text,
            'serverVersion', existing_version,
            'serverUpdatedAt', server_state->>'serverUpdatedAt',
            'serverPayloadJson', server_state->'serverPayloadJson'
          )
        );
        continue;
      end if;

      created_at_value := coalesce(
        public.sync_phase6_try_timestamptz(payload->>'created_at'),
        public.sync_phase6_try_timestamptz(payload->>'createdAt'),
        now()
      );
      updated_at_value := coalesce(
        public.sync_phase6_try_timestamptz(payload->>'updated_at'),
        public.sync_phase6_try_timestamptz(payload->>'updatedAt'),
        now()
      );
      deleted_at_value := coalesce(
        public.sync_phase6_try_timestamptz(payload->>'deleted_at'),
        public.sync_phase6_try_timestamptz(payload->>'deletedAt')
      );

      if payload ? 'version' and jsonb_typeof(payload->'version') = 'number' then
        payload_version := greatest((payload->>'version')::integer, 1);
      else
        payload_version := 1;
      end if;

      if operation_type = 'delete' then
        if table_name = 'app_settings' then
          update public.app_settings as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'tracker_categories' then
          update public.tracker_categories as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'tracker_items' then
          update public.tracker_items as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        end if;
      elsif table_name = 'app_settings' then
        if nullif(payload->>'key', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'app_settings payload requires key.'
            )
          );
          continue;
        end if;

        insert into public.app_settings (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          key,
          value,
          metadata_json
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          payload->>'key',
          coalesce(payload->>'value', ''),
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else app_settings.deleted_at
            end,
            version = app_settings.version + 1,
            source_device_id = excluded.source_device_id,
            key = excluded.key,
            value = excluded.value,
            metadata_json = excluded.metadata_json;
      elsif table_name = 'tracker_categories' then
        if nullif(payload->>'name', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'tracker_categories payload requires name.'
            )
          );
          continue;
        end if;

        insert into public.tracker_categories (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          section,
          name,
          description,
          icon_key,
          color_key,
          color_token,
          sort_order,
          is_default,
          is_archived,
          metadata_json
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          coalesce(payload->>'section', 'daily_amal'),
          payload->>'name',
          payload->>'description',
          payload->>'icon_key',
          coalesce(payload->>'color_key', payload->>'color_token'),
          payload->>'color_token',
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else tracker_categories.deleted_at
            end,
            version = tracker_categories.version + 1,
            source_device_id = excluded.source_device_id,
            section = excluded.section,
            name = excluded.name,
            description = excluded.description,
            icon_key = excluded.icon_key,
            color_key = excluded.color_key,
            color_token = excluded.color_token,
            sort_order = excluded.sort_order,
            is_default = excluded.is_default,
            is_archived = excluded.is_archived,
            metadata_json = excluded.metadata_json;
      elsif table_name = 'tracker_items' then
        if nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'tracker_items payload requires title.'
            )
          );
          continue;
        end if;

        category_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'category_remote_id', payload->>'categoryRemoteId')
        );
        if category_remote_id is null then
          category_remote_id := public.sync_phase6_try_uuid(payload->>'category_id');
        end if;
        category_local_id := coalesce(
          payload->>'category_local_id',
          payload->>'categoryLocalId',
          case
            when public.sync_phase6_try_uuid(payload->>'category_id') is null then payload->>'category_id'
            else null
          end
        );

        insert into public.tracker_items (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          section,
          category_id,
          category_local_id,
          category_remote_id,
          title,
          description,
          tracking_type,
          tracker_type,
          target_count,
          target_value,
          unit,
          schedule_json,
          sort_order,
          is_active,
          is_default,
          is_favorite,
          is_archived,
          reminder_enabled,
          routine_slot,
          icon_key,
          color_token,
          metadata_json
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          coalesce(payload->>'section', 'daily_amal'),
          category_remote_id,
          category_local_id,
          category_remote_id,
          payload->>'title',
          payload->>'description',
          coalesce(payload->>'tracking_type', payload->>'tracker_type'),
          payload->>'tracker_type',
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          case when jsonb_typeof(payload->'target_value') = 'number' then (payload->>'target_value')::double precision else null end,
          payload->>'unit',
          case
            when jsonb_typeof(payload->'schedule_json') = 'object' then payload->'schedule_json'
            else '{}'::jsonb
          end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_active') = 'boolean' then (payload->>'is_active')::boolean else true end,
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'is_favorite') = 'boolean' then (payload->>'is_favorite')::boolean else false end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'reminder_enabled') = 'boolean' then (payload->>'reminder_enabled')::boolean else false end,
          payload->>'routine_slot',
          payload->>'icon_key',
          payload->>'color_token',
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else tracker_items.deleted_at
            end,
            version = tracker_items.version + 1,
            source_device_id = excluded.source_device_id,
            section = excluded.section,
            category_id = excluded.category_id,
            category_local_id = excluded.category_local_id,
            category_remote_id = excluded.category_remote_id,
            title = excluded.title,
            description = excluded.description,
            tracking_type = excluded.tracking_type,
            tracker_type = excluded.tracker_type,
            target_count = excluded.target_count,
            target_value = excluded.target_value,
            unit = excluded.unit,
            schedule_json = excluded.schedule_json,
            sort_order = excluded.sort_order,
            is_active = excluded.is_active,
            is_default = excluded.is_default,
            is_favorite = excluded.is_favorite,
            is_archived = excluded.is_archived,
            reminder_enabled = excluded.reminder_enabled,
            routine_slot = excluded.routine_slot,
            icon_key = excluded.icon_key,
            color_token = excluded.color_token,
            metadata_json = excluded.metadata_json;
      
      elsif table_name = 'dhikr_items' then
        if nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'dhikr_items payload requires title.'
            )
          );
          continue;
        end if;

        category_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'category_remote_id', payload->>'categoryRemoteId')
        );
        if category_remote_id is null then
          category_remote_id := public.sync_phase6_try_uuid(payload->>'category_id');
        end if;
        category_local_id := coalesce(
          payload->>'category_local_id',
          payload->>'categoryLocalId',
          case
            when public.sync_phase6_try_uuid(payload->>'category_id') is null then payload->>'category_id'
            else null
          end
        );

        insert into public.dhikr_items (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          section,
          category_id,
          category_local_id,
          category_remote_id,
          title,
          description,
          tracking_type,
          tracker_type,
          target_count,
          target_value,
          unit,
          schedule_json,
          sort_order,
          is_active,
          is_default,
          is_favorite,
          is_archived,
          reminder_enabled,
          routine_slot,
          icon_key,
          color_token,
          metadata_json
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          coalesce(payload->>'section', 'daily_amal'),
          category_remote_id,
          category_local_id,
          category_remote_id,
          payload->>'title',
          payload->>'description',
          coalesce(payload->>'tracking_type', payload->>'tracker_type'),
          payload->>'tracker_type',
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          case when jsonb_typeof(payload->'target_value') = 'number' then (payload->>'target_value')::double precision else null end,
          payload->>'unit',
          case
            when jsonb_typeof(payload->'schedule_json') = 'object' then payload->'schedule_json'
            else '{}'::jsonb
          end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_active') = 'boolean' then (payload->>'is_active')::boolean else true end,
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'is_favorite') = 'boolean' then (payload->>'is_favorite')::boolean else false end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'reminder_enabled') = 'boolean' then (payload->>'reminder_enabled')::boolean else false end,
          payload->>'routine_slot',
          payload->>'icon_key',
          payload->>'color_token',
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else dhikr_items.deleted_at
            end,
            version = dhikr_items.version + 1,
            source_device_id = excluded.source_device_id,
            section = excluded.section,
            category_id = excluded.category_id,
            category_local_id = excluded.category_local_id,
            category_remote_id = excluded.category_remote_id,
            title = excluded.title,
            description = excluded.description,
            tracking_type = excluded.tracking_type,
            tracker_type = excluded.tracker_type,
            target_count = excluded.target_count,
            target_value = excluded.target_value,
            unit = excluded.unit,
            schedule_json = excluded.schedule_json,
            sort_order = excluded.sort_order,
            is_active = excluded.is_active,
            is_default = excluded.is_default,
            is_favorite = excluded.is_favorite,
            is_archived = excluded.is_archived,
            reminder_enabled = excluded.reminder_enabled,
            routine_slot = excluded.routine_slot,
            icon_key = excluded.icon_key,
            color_token = excluded.color_token,
            metadata_json = excluded.metadata_json;
      
      elsif table_name = 'reading_items' then
        if nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'reading_items payload requires title.'
            )
          );
          continue;
        end if;

        category_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'category_remote_id', payload->>'categoryRemoteId')
        );
        if category_remote_id is null then
          category_remote_id := public.sync_phase6_try_uuid(payload->>'category_id');
        end if;
        category_local_id := coalesce(
          payload->>'category_local_id',
          payload->>'categoryLocalId',
          case
            when public.sync_phase6_try_uuid(payload->>'category_id') is null then payload->>'category_id'
            else null
          end
        );

        insert into public.reading_items (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          section,
          category_id,
          category_local_id,
          category_remote_id,
          title,
          description,
          tracking_type,
          tracker_type,
          target_count,
          target_value,
          unit,
          schedule_json,
          sort_order,
          is_active,
          is_default,
          is_favorite,
          is_archived,
          reminder_enabled,
          routine_slot,
          icon_key,
          color_token,
          metadata_json
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          coalesce(payload->>'section', 'daily_amal'),
          category_remote_id,
          category_local_id,
          category_remote_id,
          payload->>'title',
          payload->>'description',
          coalesce(payload->>'tracking_type', payload->>'tracker_type'),
          payload->>'tracker_type',
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          case when jsonb_typeof(payload->'target_value') = 'number' then (payload->>'target_value')::double precision else null end,
          payload->>'unit',
          case
            when jsonb_typeof(payload->'schedule_json') = 'object' then payload->'schedule_json'
            else '{}'::jsonb
          end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_active') = 'boolean' then (payload->>'is_active')::boolean else true end,
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'is_favorite') = 'boolean' then (payload->>'is_favorite')::boolean else false end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'reminder_enabled') = 'boolean' then (payload->>'reminder_enabled')::boolean else false end,
          payload->>'routine_slot',
          payload->>'icon_key',
          payload->>'color_token',
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else reading_items.deleted_at
            end,
            version = reading_items.version + 1,
            source_device_id = excluded.source_device_id,
            section = excluded.section,
            category_id = excluded.category_id,
            category_local_id = excluded.category_local_id,
            category_remote_id = excluded.category_remote_id,
            title = excluded.title,
            description = excluded.description,
            tracking_type = excluded.tracking_type,
            tracker_type = excluded.tracker_type,
            target_count = excluded.target_count,
            target_value = excluded.target_value,
            unit = excluded.unit,
            schedule_json = excluded.schedule_json,
            sort_order = excluded.sort_order,
            is_active = excluded.is_active,
            is_default = excluded.is_default,
            is_favorite = excluded.is_favorite,
            is_archived = excluded.is_archived,
            reminder_enabled = excluded.reminder_enabled,
            routine_slot = excluded.routine_slot,
            icon_key = excluded.icon_key,
            color_token = excluded.color_token,
            metadata_json = excluded.metadata_json;
      end if;

      server_state := public.sync_phase6_row_state(
        table_name,
        owner_user_id,
        record_remote_uuid
      );

      if server_state is null then
        if operation_type = 'delete' then
          -- Phase 6 treats delete of a missing owner row as an idempotent no-op.
          -- This lets retrying clients safely converge after a prior delete,
          -- cleanup, or concurrent device action already removed the row.
          server_state := jsonb_build_object(
            'serverVersion', 0,
            'serverUpdatedAt', coalesce(deleted_at_value, updated_at_value, now()),
            'serverPayloadJson', '{}'::jsonb
          );
        else
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'record_not_found',
              'Target row was not found for the authenticated user.'
            )
          );
          continue;
        end if;
      end if;

      insert into public.sync_operation_log (
        operation_id,
        user_id,
        device_id,
        table_name,
        record_id,
        operation_type,
        metadata_json
      )
      values (
        operation_uuid,
        owner_user_id,
        device_id,
        table_name,
        record_remote_uuid,
        operation_type,
        jsonb_build_object(
          'phase', 'backend_phase_6',
          'serverVersion', server_state->'serverVersion',
          'serverUpdatedAt', server_state->>'serverUpdatedAt'
        )
      )
      on conflict (operation_id) do nothing;

      accepted := accepted || jsonb_build_array(
        public.sync_phase6_accepted_operation(
          operation_uuid,
          table_name,
          record_remote_uuid,
          server_state
        )
      );
    exception
      when others then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'database_error',
            sqlerrm
          )
        );
    end;
  end loop;

  return jsonb_build_object(
    'accepted', accepted,
    'conflicts', conflicts,
    'rejected', rejected
  );
end;
$$;

comment on function public.sync_push_v1(jsonb) is
  'Backend Phase 6 push-only sync RPC. Accepts only app_settings, tracker_categories, and tracker_items operations. Missing delete targets are accepted as idempotent no-ops.';

revoke all on function public.sync_phase6_try_uuid(text) from public;
revoke all on function public.sync_phase6_try_timestamptz(text) from public;
revoke all on function public.sync_phase6_rejected_operation(text, text, text, text, text) from public;
revoke all on function public.sync_phase6_row_state(text, uuid, uuid) from public;
revoke all on function public.sync_phase6_accepted_operation(uuid, text, uuid, jsonb) from public;
revoke all on function public.sync_push_v1(jsonb) from public;
grant execute on function public.sync_push_v1(jsonb) to authenticated;

--------------------------------------------------------------------------------
-- 4. Replace sync_pull_v1
--------------------------------------------------------------------------------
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

--------------------------------------------------------------------------------
-- 5. Replace sync_bootstrap_restore_v1
--------------------------------------------------------------------------------
