-- Migration 0014: Backend Phase 6 push-only sync RPC.
--
-- Phase 6 intentionally supports only low-risk definition/settings data:
--   - app_settings
--   - tracker_categories
--   - tracker_items
--
-- This migration does NOT add pull sync, bootstrap restore, prayer/dhikr/
-- reading/reflection/kaza/reminder/family sync, or direct client table writes.
--
-- Existing Phase 4 convention: cloud table `id` is the mobile-generated
-- remoteId. The mobile payload still sends `remote_id`; this RPC validates that
-- payload remote_id/remoteId matches operation recordRemoteId and writes it to
-- the cloud primary key `id`.

--------------------------------------------------------------------------------
-- Preserve explicit updated_at values supplied by the sync RPC.
--------------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  if new.updated_at is not distinct from old.updated_at then
    new.updated_at = now();
  end if;

  return new;
end;
$$;

--------------------------------------------------------------------------------
-- Phase 6 helper functions.
--------------------------------------------------------------------------------
create or replace function public.sync_phase6_try_uuid(value text)
returns uuid
language plpgsql
immutable
as $$
begin
  if value is null or btrim(value) = '' then
    return null;
  end if;

  return value::uuid;
exception
  when invalid_text_representation then
    return null;
end;
$$;

create or replace function public.sync_phase6_try_timestamptz(value text)
returns timestamptz
language plpgsql
immutable
as $$
begin
  if value is null or btrim(value) = '' then
    return null;
  end if;

  return value::timestamptz;
exception
  when datetime_field_overflow or invalid_datetime_format or invalid_text_representation then
    return null;
end;
$$;

create or replace function public.sync_phase6_rejected_operation(
  operation_id text,
  table_name text,
  record_remote_id text,
  reason text,
  message text
)
returns jsonb
language sql
immutable
as $$
  select jsonb_build_object(
    'operationId', coalesce(operation_id, ''),
    'tableName', coalesce(table_name, ''),
    'recordRemoteId', coalesce(record_remote_id, ''),
    'reason', reason,
    'message', message
  );
$$;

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

create or replace function public.sync_phase6_accepted_operation(
  operation_id uuid,
  table_name text,
  record_remote_id uuid,
  row_state jsonb
)
returns jsonb
language sql
immutable
as $$
  select jsonb_build_object(
    'operationId', operation_id::text,
    'tableName', table_name,
    'recordRemoteId', record_remote_id::text,
    'serverVersion', row_state->'serverVersion',
    'serverUpdatedAt', row_state->>'serverUpdatedAt'
  );
$$;

--------------------------------------------------------------------------------
-- public.sync_push_v1(jsonb)
--------------------------------------------------------------------------------
-- Single unnamed jsonb argument is intentional: Supabase/PostgREST can pass the
-- direct Phase 6 request body as:
--   {"deviceId":"...","operations":[...]}
--
-- This is a SECURITY DEFINER function because sync_operation_log is backend
-- internal and has no authenticated insert policy. The function still derives
-- ownership from auth.uid(), forces user_id, and never trusts client user_id.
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

      if table_name not in ('app_settings', 'tracker_categories', 'tracker_items') then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'table_not_allowed',
            'Backend Phase 6 only accepts app_settings, tracker_categories, and tracker_items.'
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
