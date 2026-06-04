-- Migration 0029: Phase 12.2 RPC Validation Hardening
-- Implements robust request-level and operation-level validation rules for sync_push_v1

create or replace function public.sync_phase12_validate_enum(val text, allowed text[])
returns boolean
language sql
immutable parallel safe
as $$
  select val = any(allowed);
$$;

create or replace function public.sync_push_v1(jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  request_body jsonb := $1;
  owner_user_id uuid := auth.uid();
  device_id uuid;
  operations jsonb;
  operation jsonb;
  delegated_operations jsonb := '[]'::jsonb;
  delegated_response jsonb;

  operation_id_text text;
  operation_uuid uuid;
  table_name text;
  record_remote_id_text text;
  record_remote_uuid uuid;
  operation_type text;
  payload jsonb;
  payload_remote_id_text text;
  base_version integer;
  existing_version integer;
  payload_version integer;
  server_state jsonb;

  created_at_value timestamptz;
  updated_at_value timestamptz;
  deleted_at_value timestamptz;
  category_remote_id uuid;

  accepted jsonb := '[]'::jsonb;
  conflicts jsonb := '[]'::jsonb;
  rejected jsonb := '[]'::jsonb;
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_push_v1.' using errcode = '28000';
  end if;

  if request_body is null or jsonb_typeof(request_body) <> 'object' then
    raise exception 'sync_push_v1 request must be a JSON object' using errcode = '22023';
  end if;

  if request_body ? 'schemaVersion' and (request_body->>'schemaVersion')::integer <> 1 then
    raise exception 'sync_push_v1 unsupported schemaVersion' using errcode = '22023';
  end if;

  device_id := public.sync_phase6_try_uuid(request_body->>'deviceId');
  if device_id is null then
    raise exception 'sync_push_v1 requires a valid deviceId UUID' using errcode = '22023';
  end if;

  operations := request_body->'operations';
  if operations is null or jsonb_typeof(operations) <> 'array' then
    raise exception 'sync_push_v1 requires operations to be an array' using errcode = '22023';
  end if;

  if jsonb_array_length(operations) > 50 then
    raise exception 'sync_push_v1 operations batch exceeds limit of 50' using errcode = '22023';
  end if;

  if jsonb_array_length(operations) = 0 then
    return jsonb_build_object('accepted', accepted, 'conflicts', conflicts, 'rejected', rejected);
  end if;

  for operation in select value from jsonb_array_elements(operations)
  loop
    table_name := operation->>'tableName';
    if table_name not in ('reminder_categories', 'reminder_rules') then
      delegated_operations := delegated_operations || jsonb_build_array(operation);
      continue;
    end if;

    operation_id_text := operation->>'operationId';
    record_remote_id_text := operation->>'recordRemoteId';
    operation_type := operation->>'operationType';
    operation_uuid := public.sync_phase6_try_uuid(operation_id_text);
    record_remote_uuid := public.sync_phase6_try_uuid(record_remote_id_text);
    base_version := null;
    existing_version := null;
    server_state := null;
    category_remote_id := null;

    begin
      if operation_uuid is null then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_operation_id', 'operationId must be a UUID.'));
        continue;
      end if;

      if record_remote_uuid is null then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_record_remote_id', 'recordRemoteId must be a UUID.'));
        continue;
      end if;

      if operation_type not in ('upsert', 'delete') then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'operation_type_not_allowed', 'operationType must be upsert or delete.'));
        continue;
      end if;

      if exists (select 1 from public.sync_operation_log log where log.operation_id = operation_uuid and log.user_id = owner_user_id) then
        server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
        accepted := accepted || jsonb_build_array(public.sync_phase6_accepted_operation(operation_uuid, table_name, record_remote_uuid, coalesce(server_state, jsonb_build_object('serverVersion', 0, 'serverUpdatedAt', now(), 'serverPayloadJson', '{}'::jsonb))));
        continue;
      end if;

      if operation ? 'baseVersion' and operation->'baseVersion' <> 'null'::jsonb then
        if jsonb_typeof(operation->'baseVersion') <> 'number' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_base_version', 'baseVersion must be an integer when provided.'));
          continue;
        end if;
        base_version := (operation->>'baseVersion')::integer;
      end if;

      if operation ? 'payload' then
        payload := operation->'payload';
      elsif operation ? 'payloadJson' and jsonb_typeof(operation->'payloadJson') = 'string' then
        begin
          payload := (operation->>'payloadJson')::jsonb;
        exception when others then payload := null;
        end;
      else
        payload := null;
      end if;

      if operation_type = 'upsert' and (payload is null or jsonb_typeof(payload) <> 'object') then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'Payload must be a JSON object.'));
        continue;
      end if;

      if payload is not null and octet_length(payload::text) > 32768 then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'payload_too_large', 'Payload exceeds 32KB limit.'));
        continue;
      end if;

      if payload is not null then
        payload_remote_id_text := coalesce(payload->>'remote_id', payload->>'remoteId');
        if payload_remote_id_text is not null and payload_remote_id_text <> record_remote_uuid::text then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'remote_id_mismatch', 'Payload remote_id/remoteId must match recordRemoteId.'));
          continue;
        end if;
      end if;

      -- Check enums
      if table_name = 'reminder_rules' and payload is not null then
        if payload ? 'schedule_type' and not public.sync_phase12_validate_enum(payload->>'schedule_type', array['fixed_time', 'before_prayer_start', 'after_prayer_start', 'before_prayer_end', 'before_jamaah', 'after_jamaah', 'before_prayer', 'after_prayer']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid schedule_type.'));
          continue;
        end if;
        if payload ? 'delivery_mode' and not public.sync_phase12_validate_enum(payload->>'delivery_mode', array['silent_notification', 'gentle_beep', 'strong_alarm']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid delivery_mode.'));
          continue;
        end if;
        if payload ? 'snooze_policy' and not public.sync_phase12_validate_enum(payload->>'snooze_policy', array['disabled', 'five_minutes', 'ten_minutes']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid snooze_policy.'));
          continue;
        end if;
        if payload ? 'tone' and not public.sync_phase12_validate_enum(payload->>'tone', array['gentle', 'normal', 'strong']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid tone.'));
          continue;
        end if;
      end if;

      server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
      if server_state is not null then
        existing_version := (server_state->>'serverVersion')::integer;
      end if;
      if existing_version is not null and coalesce(base_version, 0) <> existing_version then
        conflicts := conflicts || jsonb_build_array(
          jsonb_build_object(
            'operationId', operation_uuid::text,
            'tableName', table_name,
            'recordRemoteId', record_remote_uuid::text,
            'operationType', operation_type,
            'baseVersion', base_version,
            'serverVersion', existing_version,
            'localPayload', payload,
            'serverPayload', server_state->'serverPayloadJson',
            'resolutionHint', 'version_mismatch'
          )
        );
        continue;
      end if;

      created_at_value := now();
      updated_at_value := now();
      deleted_at_value := null;
      payload_version := 1;
      
      if payload is not null then
        created_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'created_at'), public.sync_phase6_try_timestamptz(payload->>'createdAt'), now());
        updated_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'updated_at'), public.sync_phase6_try_timestamptz(payload->>'updatedAt'), now());
        deleted_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>'deleted_at'), public.sync_phase6_try_timestamptz(payload->>'deletedAt'));
        if payload ? 'version' and jsonb_typeof(payload->'version') = 'number' then
          payload_version := greatest((payload->>'version')::integer, 1);
        end if;
      end if;

      if operation_type = 'delete' then
        if table_name = 'reminder_categories' then
          update public.reminder_categories as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        else
          update public.reminder_rules as target
          set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id, enabled = false
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        end if;
      elsif table_name = 'reminder_categories' then
        if nullif(payload->>'name', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'reminder_categories payload requires name.'));
          continue;
        end if;

        insert into public.reminder_categories (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, name, icon_key, color_token, is_default, sort_order, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          payload->>'name', payload->>'name', payload->>'icon_key', payload->>'color_token',
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = reminder_categories.version + 1, source_device_id = excluded.source_device_id, title = excluded.title, name = excluded.name, icon_key = excluded.icon_key, color_token = excluded.color_token, is_default = excluded.is_default, sort_order = excluded.sort_order, metadata_json = excluded.metadata_json where reminder_categories.user_id = excluded.user_id;
      else
        if nullif(payload->>'target_type', '') is null or nullif(payload->>'target_id', '') is null or nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'reminder_rules payload requires target_type, target_id, and title.'));
          continue;
        end if;

        category_remote_id := public.sync_phase6_try_uuid(coalesce(payload->>'category_remote_id', payload->>'reminder_category_remote_id', payload->>'categoryRemoteId', payload->>'category_id'));

        insert into public.reminder_rules (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, category_id, category_local_id, category_remote_id, title, reminder_type, target_type, target_id, title_key, description_key, is_core, can_disable, delivery_mode, prayer_name, fixed_time_minutes, offset_minutes, repeat_days, snooze_policy, vibration_enabled, sound_key, schedule_type, hour, minute, days_of_week, anchor_prayer, anchor_offset, tone, enabled, note, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, category_remote_id, coalesce(payload->>'category_local_id', payload->>'categoryLocalId'), category_remote_id, payload->>'title', coalesce(payload->>'reminder_type', payload->>'target_type'), payload->>'target_type', payload->>'target_id', payload->>'title_key', payload->>'description_key',
          case when jsonb_typeof(payload->'is_core') = 'boolean' then (payload->>'is_core')::boolean else false end,
          case when jsonb_typeof(payload->'can_disable') = 'boolean' then (payload->>'can_disable')::boolean else true end,
          payload->>'delivery_mode', payload->>'prayer_name',
          case when jsonb_typeof(payload->'fixed_time_minutes') = 'number' then (payload->>'fixed_time_minutes')::integer else null end,
          case when jsonb_typeof(payload->'offset_minutes') = 'number' then (payload->>'offset_minutes')::integer else null end,
          payload->>'repeat_days', payload->>'snooze_policy',
          case when jsonb_typeof(payload->'vibration_enabled') = 'boolean' then (payload->>'vibration_enabled')::boolean else true end,
          payload->>'sound_key', payload->>'schedule_type',
          case when jsonb_typeof(payload->'hour') = 'number' then (payload->>'hour')::integer else null end,
          case when jsonb_typeof(payload->'minute') = 'number' then (payload->>'minute')::integer else null end,
          payload->>'days_of_week', payload->>'anchor_prayer',
          case when jsonb_typeof(payload->'anchor_offset') = 'number' then (payload->>'anchor_offset')::integer else null end,
          payload->>'tone',
          case when jsonb_typeof(payload->'is_enabled') = 'boolean' then (payload->>'is_enabled')::boolean when jsonb_typeof(payload->'enabled') = 'boolean' then (payload->>'enabled')::boolean else true end,
          payload->>'note',
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = reminder_rules.version + 1, source_device_id = excluded.source_device_id, category_id = excluded.category_id, category_local_id = excluded.category_local_id, category_remote_id = excluded.category_remote_id, title = excluded.title, reminder_type = excluded.reminder_type, target_type = excluded.target_type, target_id = excluded.target_id, title_key = excluded.title_key, description_key = excluded.description_key, is_core = excluded.is_core, can_disable = excluded.can_disable, delivery_mode = excluded.delivery_mode, prayer_name = excluded.prayer_name, fixed_time_minutes = excluded.fixed_time_minutes, offset_minutes = excluded.offset_minutes, repeat_days = excluded.repeat_days, snooze_policy = excluded.snooze_policy, vibration_enabled = excluded.vibration_enabled, sound_key = excluded.sound_key, schedule_type = excluded.schedule_type, hour = excluded.hour, minute = excluded.minute, days_of_week = excluded.days_of_week, anchor_prayer = excluded.anchor_prayer, anchor_offset = excluded.anchor_offset, tone = excluded.tone, enabled = excluded.enabled, note = excluded.note, metadata_json = excluded.metadata_json where reminder_rules.user_id = excluded.user_id;
      end if;

      server_state := public.sync_phase6_row_state(table_name, owner_user_id, record_remote_uuid);
      if server_state is null then
        if operation_type = 'delete' then
          server_state := jsonb_build_object('serverVersion', 0, 'serverUpdatedAt', coalesce(deleted_at_value, updated_at_value, now()), 'serverPayloadJson', '{}'::jsonb);
        else
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'record_not_found', 'Target row was not found for the authenticated user.'));
          continue;
        end if;
      end if;

      insert into public.sync_operation_log (operation_id, user_id, device_id, table_name, record_id, operation_type, metadata_json)
      values (operation_uuid, owner_user_id, device_id, table_name, record_remote_uuid, operation_type, jsonb_build_object('phase', 'backend_phase_12', 'serverVersion', server_state->'serverVersion', 'serverUpdatedAt', server_state->>'serverUpdatedAt'))
      on conflict (operation_id) do nothing;

      accepted := accepted || jsonb_build_array(public.sync_phase6_accepted_operation(operation_uuid, table_name, record_remote_uuid, server_state));
    exception
      when others then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'database_error', sqlerrm));
    end;
  end loop;

  if jsonb_array_length(delegated_operations) > 0 then
    delegated_response := public.sync_push_v1_phase9h_base(request_body || jsonb_build_object('operations', delegated_operations));
    accepted := accepted || coalesce(delegated_response->'accepted', '[]'::jsonb);
    conflicts := conflicts || coalesce(delegated_response->'conflicts', '[]'::jsonb);
    rejected := rejected || coalesce(delegated_response->'rejected', '[]'::jsonb);
  end if;

  return jsonb_build_object('accepted', accepted, 'conflicts', conflicts, 'rejected', rejected);
end;
$$;


create or replace function public.sync_push_v1_phase9h_base(jsonb)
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
  tracker_item_remote_id uuid;
  dhikr_item_remote_id uuid;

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
    tracker_item_remote_id := null;
    dhikr_item_remote_id := null;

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

      if table_name not in ('app_settings', 'tracker_categories', 'tracker_items', 'daily_amal_logs', 'dhikr_items', 'dhikr_logs', 'reading_items', 'reading_logs', 'prayer_logs', 'kaza_trackers', 'kaza_logs', 'dua_user_states', 'prayer_time_settings', 'notification_settings', 'reflection_logs') then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'table_not_allowed',
            'Backend Phase 9 base only accepts app_settings, tracker_categories, tracker_items, daily_amal_logs, dhikr_items, dhikr_logs, reading_items, reading_logs, prayer_logs, kaza_trackers, kaza_logs, dua_user_states.'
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

      if operation_type = 'upsert' and (payload is null or jsonb_typeof(payload) <> 'object') then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'Payload must be a JSON object.'));
        continue;
      end if;

      if payload is not null and octet_length(payload::text) > 32768 then
        rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'payload_too_large', 'Payload exceeds 32KB limit.'));
        continue;
      end if;

      -- Enum validations
      if payload is not null then
        if table_name = 'prayer_logs' and payload ? 'status' and not public.sync_phase12_validate_enum(payload->>'status', array['not_marked','prayed','kaza','missed','excused','on_time','late_within_time','not_applicable','congregation','alone','prayed_jumuah','prayed_dhuhr_instead']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid status.'));
          continue;
        end if;
        if table_name = 'tracker_categories' and payload ? 'section' and not public.sync_phase12_validate_enum(payload->>'section', array['daily_amal','dhikr','reading','gunah']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid section.'));
          continue;
        end if;
        if table_name = 'tracker_items' and payload ? 'tracker_type' and not public.sync_phase12_validate_enum(payload->>'tracker_type', array['boolean','counter','reading_progress','reflection']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid tracker_type.'));
          continue;
        end if;
        if table_name in ('tracker_items', 'dhikr_items', 'reading_items') and payload ? 'routine_slot' and payload->>'routine_slot' is not null and not public.sync_phase12_validate_enum(payload->>'routine_slot', array['after_fajr','morning','after_asr','after_maghrib','after_isha','before_sleep','friday']) then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_enum', 'Invalid routine_slot.'));
          continue;
        end if;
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

      if existing_version is not null and coalesce(base_version, 0) <> existing_version then
        conflicts := conflicts || jsonb_build_array(
          jsonb_build_object(
            'operationId', operation_uuid::text,
            'tableName', table_name,
            'recordRemoteId', record_remote_uuid::text,
            'operationType', operation_type,
            'baseVersion', base_version,
            'serverVersion', existing_version,
            'localPayload', payload,
            'serverPayload', server_state->'serverPayloadJson',
            'resolutionHint', 'version_mismatch'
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
          update public.app_settings as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'tracker_categories' then
          update public.tracker_categories as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'tracker_items' then
          update public.tracker_items as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'dhikr_items' then
          update public.dhikr_items as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'reading_items' then
          update public.reading_items as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'daily_amal_logs' then
          update public.daily_amal_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'dhikr_logs' then
          update public.dhikr_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'reading_logs' then
          update public.reading_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'prayer_logs' then
          update public.prayer_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'kaza_trackers' then
          update public.kaza_trackers as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'kaza_logs' then
          update public.kaza_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'dua_user_states' then
          update public.dua_user_states as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'prayer_time_settings' then
          update public.prayer_time_settings as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'notification_settings' then
          update public.notification_settings as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'reflection_logs' then
          update public.reflection_logs as target set deleted_at = coalesce(deleted_at_value, now()), updated_at = updated_at_value, version = target.version + 1, source_device_id = device_id where target.id = record_remote_uuid and target.user_id = owner_user_id;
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
            metadata_json = excluded.metadata_json where app_settings.user_id = excluded.user_id;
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
            metadata_json = excluded.metadata_json where tracker_categories.user_id = excluded.user_id;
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
            metadata_json = excluded.metadata_json where tracker_items.user_id = excluded.user_id;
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
            metadata_json = excluded.metadata_json where dhikr_items.user_id = excluded.user_id;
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
            metadata_json = excluded.metadata_json where reading_items.user_id = excluded.user_id;
      elsif table_name = 'daily_amal_logs' then
        tracker_item_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'tracker_item_remote_id', payload->>'trackerItemRemoteId')
        );
        if tracker_item_remote_id is null then
          tracker_item_remote_id := public.sync_phase6_try_uuid(payload->>'tracker_item_id');
        end if;

        if tracker_item_remote_id is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'daily_amal_logs payload requires tracker_item_remote_id.'
            )
          );
          continue;
        end if;

        if not exists (
          select 1
          from public.tracker_items parent
          where parent.id = tracker_item_remote_id
            and parent.user_id = owner_user_id
        ) then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'missing_parent',
              'daily_amal_logs tracker_item_remote_id must reference an existing tracker_items row for the user.'
            )
          );
          continue;
        end if;

        if nullif(payload->>'local_date', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'daily_amal_logs payload requires local_date.'
            )
          );
          continue;
        end if;

        insert into public.daily_amal_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          tracker_item_id,
          tracker_item_local_id,
          tracker_item_remote_id,
          local_date,
          is_completed,
          completed_value,
          completed_at,
          note,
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
          tracker_item_remote_id,
          payload->>'tracker_item_local_id',
          tracker_item_remote_id,
          (payload->>'local_date')::date,
          case when jsonb_typeof(payload->'is_completed') = 'boolean' then (payload->>'is_completed')::boolean else false end,
          case when jsonb_typeof(payload->'completed_value') = 'number' then (payload->>'completed_value')::double precision else null end,
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          payload->>'note',
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict on constraint daily_amal_logs_user_tracker_item_remote_local_date_key do update
        set id = excluded.id,
            updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else daily_amal_logs.deleted_at
            end,
            version = daily_amal_logs.version + 1,
            source_device_id = excluded.source_device_id,
            tracker_item_id = excluded.tracker_item_id,
            tracker_item_local_id = excluded.tracker_item_local_id,
            tracker_item_remote_id = excluded.tracker_item_remote_id,
            local_date = excluded.local_date,
            is_completed = excluded.is_completed,
            completed_value = excluded.completed_value,
            completed_at = excluded.completed_at,
            note = excluded.note,
            metadata_json = excluded.metadata_json where daily_amal_logs.user_id = excluded.user_id;

      elsif table_name = 'dhikr_logs' then
        dhikr_item_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'dhikr_item_remote_id', payload->>'dhikrItemRemoteId')
        );
        if dhikr_item_remote_id is null then
          dhikr_item_remote_id := public.sync_phase6_try_uuid(payload->>'dhikr_item_id');
        end if;
        if dhikr_item_remote_id is null then
          dhikr_item_remote_id := public.sync_phase6_try_uuid(
            coalesce(payload->>'tracker_item_remote_id', payload->>'trackerItemRemoteId', payload->>'tracker_item_id')
          );
        end if;
        tracker_item_remote_id := coalesce(
          public.sync_phase6_try_uuid(coalesce(payload->>'tracker_item_remote_id', payload->>'trackerItemRemoteId')),
          public.sync_phase6_try_uuid(payload->>'tracker_item_id'),
          dhikr_item_remote_id
        );

        if dhikr_item_remote_id is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'dhikr_logs payload requires dhikr_item_remote_id.'
            )
          );
          continue;
        end if;

        if not exists (
          select 1
          from public.dhikr_items parent
          where parent.id = dhikr_item_remote_id
            and parent.user_id = owner_user_id
        ) then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'missing_parent',
              'dhikr_logs dhikr_item_remote_id must reference an existing dhikr_items row for the user.'
            )
          );
          continue;
        end if;

        if nullif(coalesce(payload->>'local_date', payload->>'log_date'), '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'dhikr_logs payload requires local_date.'
            )
          );
          continue;
        end if;

        insert into public.dhikr_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          dhikr_item_id,
          tracker_item_id,
          tracker_item_local_id,
          tracker_item_remote_id,
          local_date,
          log_date,
          count,
          target_count,
          completed_count,
          session_count,
          completed_at,
          note,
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
          dhikr_item_remote_id,
          tracker_item_remote_id,
          coalesce(payload->>'dhikr_item_local_id', payload->>'dhikrItemLocalId', payload->>'tracker_item_local_id'),
          tracker_item_remote_id,
          (coalesce(payload->>'local_date', payload->>'log_date'))::date,
          (coalesce(payload->>'log_date', payload->>'local_date'))::date,
          greatest(coalesce((payload->>'completed_count')::integer, (payload->>'current_count')::integer, 0), 0),
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          greatest(coalesce((payload->>'completed_count')::integer, (payload->>'current_count')::integer, 0), 0),
          case when jsonb_typeof(payload->'session_count') = 'number' then greatest((payload->>'session_count')::integer, 0) else 0 end,
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          payload->>'note',
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict on constraint dhikr_logs_user_dhikr_item_remote_local_date_key do update
        set id = excluded.id,
            updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else dhikr_logs.deleted_at
            end,
            version = dhikr_logs.version + 1,
            source_device_id = excluded.source_device_id,
            dhikr_item_id = excluded.dhikr_item_id,
            tracker_item_id = excluded.tracker_item_id,
            tracker_item_local_id = excluded.tracker_item_local_id,
            tracker_item_remote_id = excluded.tracker_item_remote_id,
            local_date = excluded.local_date,
            log_date = excluded.log_date,
            count = excluded.count,
            target_count = excluded.target_count,
            completed_count = excluded.completed_count,
            session_count = excluded.session_count,
            completed_at = excluded.completed_at,
            note = excluded.note,
            metadata_json = excluded.metadata_json where dhikr_logs.user_id = excluded.user_id;

      elsif table_name = 'prayer_logs' then
        if nullif(payload->>'prayer_key', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'prayer_logs payload requires prayer_key.'
            )
          );
          continue;
        end if;

        insert into public.prayer_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          local_date,
          prayer_key,
          fard_rakat,
          fard_status,
          punctuality_status,
          jamaat_status,
          sunnah_before_rakat,
          sunnah_before_status,
          sunnah_after_rakat,
          sunnah_after_status,
          witr_rakat,
          witr_status,
          is_jumuah,
          jumuah_status,
          note,
          logged_at,
          completed_at,
          is_archived
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          (payload->>'local_date')::date,
          payload->>'prayer_key',
          (payload->>'fard_rakat')::integer,
          payload->>'fard_status',
          payload->>'punctuality_status',
          payload->>'jamaat_status',
          (payload->>'sunnah_before_rakat')::integer,
          payload->>'sunnah_before_status',
          (payload->>'sunnah_after_rakat')::integer,
          payload->>'sunnah_after_status',
          (payload->>'witr_rakat')::integer,
          payload->>'witr_status',
          coalesce((payload->>'is_jumuah')::boolean, false),
          payload->>'jumuah_status',
          payload->>'note',
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          coalesce((payload->>'is_archived')::boolean, false)
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else prayer_logs.deleted_at
            end,
            version = prayer_logs.version + 1,
            source_device_id = excluded.source_device_id,
            local_date = excluded.local_date,
            prayer_key = excluded.prayer_key,
            fard_rakat = excluded.fard_rakat,
            fard_status = excluded.fard_status,
            punctuality_status = excluded.punctuality_status,
            jamaat_status = excluded.jamaat_status,
            sunnah_before_rakat = excluded.sunnah_before_rakat,
            sunnah_before_status = excluded.sunnah_before_status,
            sunnah_after_rakat = excluded.sunnah_after_rakat,
            sunnah_after_status = excluded.sunnah_after_status,
            witr_rakat = excluded.witr_rakat,
            witr_status = excluded.witr_status,
            is_jumuah = excluded.is_jumuah,
            jumuah_status = excluded.jumuah_status,
            note = excluded.note,
            logged_at = excluded.logged_at,
            completed_at = excluded.completed_at,
            is_archived = excluded.is_archived where prayer_logs.user_id = excluded.user_id;

      elsif table_name = 'kaza_trackers' then
        if nullif(payload->>'prayer_name', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'kaza_trackers payload requires prayer_name.'
            )
          );
          continue;
        end if;

        insert into public.kaza_trackers (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          prayer_name,
          pending_count,
          completed_count,
          daily_target
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          payload->>'prayer_name',
          coalesce((payload->>'pending_count')::integer, 0),
          coalesce((payload->>'completed_count')::integer, 0),
          (payload->>'daily_target')::integer
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else kaza_trackers.deleted_at
            end,
            version = kaza_trackers.version + 1,
            source_device_id = excluded.source_device_id,
            prayer_name = excluded.prayer_name,
            pending_count = excluded.pending_count,
            completed_count = excluded.completed_count,
            daily_target = excluded.daily_target where kaza_trackers.user_id = excluded.user_id;

      elsif table_name = 'kaza_logs' then
        if nullif(payload->>'prayer_name', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'kaza_logs payload requires prayer_name.'
            )
          );
          continue;
        end if;

        insert into public.kaza_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          prayer_name,
          log_date,
          count,
          logged_at,
          note
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          payload->>'prayer_name',
          (payload->>'log_date')::date,
          coalesce((payload->>'count')::integer, 1),
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
          payload->>'note'
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else kaza_logs.deleted_at
            end,
            version = kaza_logs.version + 1,
            source_device_id = excluded.source_device_id,
            prayer_name = excluded.prayer_name,
            log_date = excluded.log_date,
            count = excluded.count,
            logged_at = excluded.logged_at,
            note = excluded.note where kaza_logs.user_id = excluded.user_id;

      elsif table_name = 'reading_logs' then
        tracker_item_remote_id := coalesce(
          public.sync_phase6_try_uuid(coalesce(payload->>'tracker_item_remote_id', payload->>'trackerItemRemoteId', payload->>'readingItemRemoteId', payload->>'reading_item_remote_id')),
          public.sync_phase6_try_uuid(payload->>'tracker_item_id')
        );

        if tracker_item_remote_id is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text, table_name, record_remote_id_text,
              'invalid_payload', 'reading_logs payload requires tracker_item_remote_id.'
            )
          );
          continue;
        end if;

        if not exists (
          select 1 from public.reading_items parent
          where parent.id = tracker_item_remote_id and parent.user_id = owner_user_id
        ) then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text, table_name, record_remote_id_text,
              'missing_parent', 'reading_logs tracker_item_remote_id must reference an existing reading_items row.'
            )
          );
          continue;
        end if;

        if nullif(coalesce(payload->>'local_date', payload->>'log_date'), '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text, table_name, record_remote_id_text,
              'invalid_payload', 'reading_logs payload requires log_date or local_date.'
            )
          );
          continue;
        end if;

        insert into public.reading_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          reading_item_id,
          tracker_item_id,
          tracker_item_local_id,
          tracker_item_remote_id,
          local_date,
          log_date,
          amount,
          reading_type,
          unit,
          completed_value,
          target_value,
          source_name,
          start_reference,
          end_reference,
          duration_minutes,
          note,
          completed_at,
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
          tracker_item_remote_id,
          tracker_item_remote_id,
          payload->>'tracker_item_local_id',
          tracker_item_remote_id,
          (coalesce(payload->>'local_date', payload->>'log_date'))::date,
          (coalesce(payload->>'log_date', payload->>'local_date'))::date,
          greatest(coalesce((payload->>'completed_value')::double precision, (payload->>'amount')::double precision, 0.0), 0.0),
          coalesce(payload->>'reading_type', 'custom'),
          coalesce(payload->>'unit', 'custom'),
          greatest(coalesce((payload->>'completed_value')::double precision, 0.0), 0.0),
          case when jsonb_typeof(payload->'target_value') = 'number' then (payload->>'target_value')::double precision else null end,
          payload->>'source_name',
          payload->>'start_reference',
          payload->>'end_reference',
          case when jsonb_typeof(payload->'duration_minutes') = 'number' then (payload->>'duration_minutes')::integer else null end,
          payload->>'note',
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict on constraint reading_logs_user_tracker_item_remote_log_date_key do update
        set id = excluded.id,
            updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else reading_logs.deleted_at
            end,
            version = reading_logs.version + 1,
            source_device_id = excluded.source_device_id,
            reading_item_id = excluded.reading_item_id,
            tracker_item_id = excluded.tracker_item_id,
            tracker_item_local_id = excluded.tracker_item_local_id,
            tracker_item_remote_id = excluded.tracker_item_remote_id,
            local_date = excluded.local_date,
            log_date = excluded.log_date,
            amount = excluded.amount,
            reading_type = excluded.reading_type,
            unit = excluded.unit,
            completed_value = excluded.completed_value,
            target_value = excluded.target_value,
            source_name = excluded.source_name,
            start_reference = excluded.start_reference,
            end_reference = excluded.end_reference,
            duration_minutes = excluded.duration_minutes,
            note = excluded.note,
            completed_at = excluded.completed_at,
            metadata_json = excluded.metadata_json where reading_logs.user_id = excluded.user_id;

      elsif table_name = 'prayer_time_settings' then
        insert into public.prayer_time_settings (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, calculation_method, madhab, high_latitude_rule, timezone, location_name, latitude, longitude, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          payload->>'calculation_method', payload->>'madhab', payload->>'high_latitude_rule', payload->>'timezone', payload->>'location_name',
          case when jsonb_typeof(payload->'latitude') = 'number' then (payload->>'latitude')::double precision else null end,
          case when jsonb_typeof(payload->'longitude') = 'number' then (payload->>'longitude')::double precision else null end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (user_id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = prayer_time_settings.version + 1, source_device_id = excluded.source_device_id, calculation_method = excluded.calculation_method, madhab = excluded.madhab, high_latitude_rule = excluded.high_latitude_rule, timezone = excluded.timezone, location_name = excluded.location_name, latitude = excluded.latitude, longitude = excluded.longitude, metadata_json = excluded.metadata_json;
      elsif table_name = 'notification_settings' then
        insert into public.notification_settings (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, notifications_enabled, exact_alarm_preferred, full_screen_alarm_enabled, strong_alarm_enabled, beep_enabled, vibration_enabled, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          case when jsonb_typeof(payload->'notifications_enabled') = 'boolean' then (payload->>'notifications_enabled')::boolean else true end,
          case when jsonb_typeof(payload->'exact_alarm_preferred') = 'boolean' then (payload->>'exact_alarm_preferred')::boolean else false end,
          case when jsonb_typeof(payload->'full_screen_alarm_enabled') = 'boolean' then (payload->>'full_screen_alarm_enabled')::boolean else false end,
          case when jsonb_typeof(payload->'strong_alarm_enabled') = 'boolean' then (payload->>'strong_alarm_enabled')::boolean else false end,
          case when jsonb_typeof(payload->'beep_enabled') = 'boolean' then (payload->>'beep_enabled')::boolean else true end,
          case when jsonb_typeof(payload->'vibration_enabled') = 'boolean' then (payload->>'vibration_enabled')::boolean else true end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (user_id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = notification_settings.version + 1, source_device_id = excluded.source_device_id, notifications_enabled = excluded.notifications_enabled, exact_alarm_preferred = excluded.exact_alarm_preferred, full_screen_alarm_enabled = excluded.full_screen_alarm_enabled, strong_alarm_enabled = excluded.strong_alarm_enabled, beep_enabled = excluded.beep_enabled, vibration_enabled = excluded.vibration_enabled, metadata_json = excluded.metadata_json;
      elsif table_name = 'reflection_logs' then
        if nullif(payload->>'content', '') is null or nullif(payload->>'local_date', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'reflection_logs requires content and local_date.'));
          continue;
        end if;
        insert into public.reflection_logs (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, local_date, content, is_private, metadata_json)
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          (payload->>'local_date')::date, payload->>'content',
          case when jsonb_typeof(payload->'is_private') = 'boolean' then (payload->>'is_private')::boolean else true end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = reflection_logs.version + 1, source_device_id = excluded.source_device_id, local_date = excluded.local_date, content = excluded.content, is_private = excluded.is_private, metadata_json = excluded.metadata_json where reflection_logs.user_id = excluded.user_id;
      elsif table_name = 'dua_user_states' then
        if nullif(payload->>'dua_id', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text, table_name, record_remote_id_text,
              'invalid_payload', 'dua_user_states payload requires dua_id.'
            )
          );
          continue;
        end if;

        insert into public.dua_user_states (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          dua_id,
          is_favorite,
          personal_note,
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
          payload->>'dua_id',
          coalesce((payload->>'is_favorite')::boolean, false),
          coalesce(payload->>'personal_note', payload->>'personalNote'),
          coalesce(payload->'metadata_json', '{}'::jsonb) ||
          jsonb_strip_nulls(jsonb_build_object(
            'read_count', payload->'read_count',
            'last_read_at', payload->'last_read_at',
            'note', payload->'note'
          ))
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else dua_user_states.deleted_at
            end,
            version = dua_user_states.version + 1,
            source_device_id = excluded.source_device_id,
            dua_id = excluded.dua_id,
            is_favorite = excluded.is_favorite,
            personal_note = excluded.personal_note,
            metadata_json = excluded.metadata_json where dua_user_states.user_id = excluded.user_id;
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