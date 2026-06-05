-- Migration 0038: Phase 13 Payload Allowlists Validation for Section
-- Rejects unknown fields in sync_push_v1 to meet strict security requirements.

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
  
  k text;
begin
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_push_v1.' using errcode = '28000';
  end if;

  if request_body is null or jsonb_typeof(request_body) <> 'object' then
    raise exception 'sync_push_v1 request must be a JSON object' using errcode = '22023';
  end if;

  for k in select jsonb_object_keys(request_body) loop
    if k not in ('deviceId', 'operations', 'schemaVersion') then
      raise exception 'sync_push_v1 request contains unknown field: %', k using errcode = '22023';
    end if;
  end loop;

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
    if operation is null or jsonb_typeof(operation) <> 'object' then
      rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(null, null, null, 'invalid_operation', 'Operation must be a JSON object.'));
      continue;
    end if;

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
      for k in select jsonb_object_keys(operation) loop
        if k not in ('operationId', 'tableName', 'recordRemoteId', 'operationType', 'baseVersion', 'payload', 'payloadJson', 'createdAt') then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'unknown_field', 'Operation contains unknown fields.'));
          -- Using an exception here to simulate a break out of the inner logic block, but we can't easily break the loop block without a label or flag.
          -- We will just raise and catch it below to mark rejection and continue to next operation.
          raise exception 'unknown_field';
        end if;
      end loop;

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
        if payload ? 'local_date' and payload->>'local_date' is not null and payload->>'local_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_local_date', 'local_date must be YYYY-MM-DD.'));
          raise exception 'invalid_local_date';
        end if;
        if payload ? 'log_date' and payload->>'log_date' is not null and payload->>'log_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_date_format', 'log_date must be YYYY-MM-DD.'));
          raise exception 'invalid_date_format';
        end if;
        if payload ? 'start_date' and payload->>'start_date' is not null and payload->>'start_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_date_format', 'start_date must be YYYY-MM-DD.'));
          raise exception 'invalid_date_format';
        end if;
      end if;


      if payload is not null then
        for k in select jsonb_object_keys(payload) loop
          if not (
            k in ('remote_id', 'remoteId', 'created_at', 'createdAt', 'updated_at', 'updatedAt', 'deleted_at', 'deletedAt', 'version')
            or (table_name = 'reminder_categories' and k in ('name', 'icon_key', 'color_token', 'is_default', 'sort_order', 'metadata_json'))
            or (table_name = 'reminder_rules' and k in ('target_type', 'target_id', 'title', 'category_remote_id', 'categoryRemoteId', 'reminder_category_remote_id', 'category_id', 'category_local_id', 'categoryLocalId', 'reminder_type', 'title_key', 'description_key', 'is_core', 'can_disable', 'delivery_mode', 'prayer_name', 'fixed_time_minutes', 'offset_minutes', 'repeat_days', 'snooze_policy', 'vibration_enabled', 'sound_key', 'schedule_type', 'hour', 'minute', 'days_of_week', 'anchor_prayer', 'anchor_offset', 'tone', 'is_enabled', 'enabled', 'note', 'metadata_json'))
            or (table_name = 'app_settings' and k in ('key', 'value', 'metadata_json'))
            or (table_name = 'tracker_categories' and k in ('section', 'name', 'description', 'icon_key', 'color_key', 'color_token', 'sort_order', 'is_default', 'is_archived', 'metadata_json'))
            or (table_name = 'tracker_items' and k in ('title', 'description', 'icon_key', 'color_key', 'color_token', 'tracking_type', 'tracker_type', 'target_count', 'is_core', 'target_value', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'is_archived', 'sort_order', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'daily_amal_logs' and k in ('local_date', 'is_completed', 'logged_value', 'completed_value', 'logged_at', 'completed_at', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId'))
            or (table_name = 'dhikr_items' and k in ('title', 'description', 'arabic_text', 'translation', 'transliteration', 'icon_key', 'color_key', 'color_token', 'tracking_type', 'tracker_type', 'target_value', 'target_count', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'sort_order', 'is_core', 'is_archived', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'dhikr_logs' and k in ('local_date', 'log_date', 'count', 'target_count', 'logged_at', 'completed_at', 'completed_count', 'current_count', 'session_count', 'is_completed', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId', 'dhikr_item_remote_id', 'dhikrItemRemoteId', 'dhikr_item_id', 'dhikr_item_local_id', 'dhikrItemLocalId'))
            or (table_name = 'prayer_logs' and k in ('local_date', 'prayer_key', 'fard_rakat', 'fard_status', 'punctuality_status', 'jamaat_status', 'sunnah_before_rakat', 'sunnah_before_status', 'sunnah_after_rakat', 'sunnah_after_status', 'witr_rakat', 'witr_status', 'is_jumuah', 'jumuah_status', 'status', 'logged_at', 'is_jamaah', 'note', 'completed_at', 'is_archived', 'metadata_json'))
            or (table_name = 'reading_items' and k in ('title', 'author', 'total_pages', 'cover_image_path', 'is_completed', 'icon_key', 'color_token', 'tracking_type', 'tracker_type', 'target_value', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'is_archived', 'sort_order', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'reading_logs' and k in ('local_date', 'log_date', 'pages_read', 'duration_seconds', 'notes', 'logged_at', 'completed_at', 'reading_type', 'target_value', 'completed_value', 'unit', 'source_name', 'start_reference', 'end_reference', 'duration_minutes', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId', 'reading_item_remote_id', 'readingItemRemoteId', 'reading_item_id', 'reading_item_local_id', 'readingItemLocalId'))
            or (table_name = 'kaza_trackers' and k in ('prayer_name', 'total_kaza_count', 'start_date', 'notes', 'is_archived', 'metadata_json'))
            or (table_name = 'kaza_logs' and k in ('log_date', 'count', 'notes', 'metadata_json', 'kaza_tracker_remote_id', 'kazaTrackerRemoteId', 'kaza_tracker_id', 'kaza_tracker_local_id', 'kazaTrackerLocalId'))
            or (table_name = 'dua_user_states' and k in ('dua_id', 'is_bookmarked', 'last_read_at', 'read_count', 'metadata_json'))
            or (table_name = 'prayer_time_settings' and k in ('key', 'value', 'metadata_json'))
            or (table_name = 'notification_settings' and k in ('key', 'value', 'is_enabled', 'quiet_hours_start', 'quiet_hours_end', 'metadata_json'))
            or (table_name = 'reflection_logs' and k in ('local_date', 'content', 'is_private', 'metadata_json'))
          ) then
            rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'unknown_payload_field', 'Payload contains unknown field: ' || k));
            raise exception 'unknown_payload_field';
          end if;
        end loop;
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

      when sqlstate 'P0001' then
        if sqlerrm in ('unknown_field', 'unknown_payload_field', 'invalid_local_date', 'invalid_date_format') then
          -- exception already added to rejected array
        else
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'database_error', sqlerrm));
        end if;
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
  
  k text;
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

      for k in select jsonb_object_keys(operation) loop
        if k not in ('operationId', 'tableName', 'recordRemoteId', 'operationType', 'baseVersion', 'payload', 'payloadJson', 'createdAt') then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation->>'operationId', operation->>'tableName', operation->>'recordRemoteId', 'unknown_field', 'Operation contains unknown fields.'));
          raise exception 'unknown_field';
        end if;
      end loop;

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

      if payload is not null then
        if payload ? 'local_date' and payload->>'local_date' is not null and payload->>'local_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_local_date', 'local_date must be YYYY-MM-DD.'));
          raise exception 'invalid_local_date';
        end if;
        if payload ? 'log_date' and payload->>'log_date' is not null and payload->>'log_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_date_format', 'log_date must be YYYY-MM-DD.'));
          raise exception 'invalid_date_format';
        end if;
        if payload ? 'start_date' and payload->>'start_date' is not null and payload->>'start_date' !~ '^\d{4}-\d{2}-\d{2}$' then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_date_format', 'start_date must be YYYY-MM-DD.'));
          raise exception 'invalid_date_format';
        end if;
      end if;


      if payload is not null then
        for k in select jsonb_object_keys(payload) loop
          if not (
            k in ('remote_id', 'remoteId', 'created_at', 'createdAt', 'updated_at', 'updatedAt', 'deleted_at', 'deletedAt', 'version')
            or (table_name = 'reminder_categories' and k in ('name', 'icon_key', 'color_token', 'is_default', 'sort_order', 'metadata_json'))
            or (table_name = 'reminder_rules' and k in ('target_type', 'target_id', 'title', 'category_remote_id', 'categoryRemoteId', 'reminder_category_remote_id', 'category_id', 'category_local_id', 'categoryLocalId', 'reminder_type', 'title_key', 'description_key', 'is_core', 'can_disable', 'delivery_mode', 'prayer_name', 'fixed_time_minutes', 'offset_minutes', 'repeat_days', 'snooze_policy', 'vibration_enabled', 'sound_key', 'schedule_type', 'hour', 'minute', 'days_of_week', 'anchor_prayer', 'anchor_offset', 'tone', 'is_enabled', 'enabled', 'note', 'metadata_json'))
            or (table_name = 'app_settings' and k in ('key', 'value', 'metadata_json'))
            or (table_name = 'tracker_categories' and k in ('section', 'name', 'description', 'icon_key', 'color_key', 'color_token', 'sort_order', 'is_default', 'is_archived', 'metadata_json'))
            or (table_name = 'tracker_items' and k in ('title', 'description', 'icon_key', 'color_key', 'color_token', 'tracking_type', 'tracker_type', 'target_count', 'is_core', 'target_value', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'is_archived', 'sort_order', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'daily_amal_logs' and k in ('local_date', 'is_completed', 'logged_value', 'completed_value', 'logged_at', 'completed_at', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId'))
            or (table_name = 'dhikr_items' and k in ('title', 'description', 'arabic_text', 'translation', 'transliteration', 'icon_key', 'color_key', 'color_token', 'tracking_type', 'tracker_type', 'target_value', 'target_count', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'sort_order', 'is_core', 'is_archived', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'dhikr_logs' and k in ('local_date', 'log_date', 'count', 'target_count', 'logged_at', 'completed_at', 'completed_count', 'current_count', 'session_count', 'is_completed', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId', 'dhikr_item_remote_id', 'dhikrItemRemoteId', 'dhikr_item_id', 'dhikr_item_local_id', 'dhikrItemLocalId'))
            or (table_name = 'prayer_logs' and k in ('local_date', 'prayer_key', 'fard_rakat', 'fard_status', 'punctuality_status', 'jamaat_status', 'sunnah_before_rakat', 'sunnah_before_status', 'sunnah_after_rakat', 'sunnah_after_status', 'witr_rakat', 'witr_status', 'is_jumuah', 'jumuah_status', 'status', 'logged_at', 'is_jamaah', 'note', 'completed_at', 'is_archived', 'metadata_json'))
            or (table_name = 'reading_items' and k in ('title', 'author', 'total_pages', 'cover_image_path', 'is_completed', 'icon_key', 'color_token', 'tracking_type', 'tracker_type', 'target_value', 'unit', 'section', 'schedule_json', 'is_active', 'is_default', 'is_favorite', 'reminder_enabled', 'is_archived', 'sort_order', 'metadata_json', 'routine_slot', 'category_remote_id', 'categoryRemoteId', 'category_id', 'category_local_id', 'categoryLocalId'))
            or (table_name = 'reading_logs' and k in ('local_date', 'log_date', 'pages_read', 'duration_seconds', 'notes', 'logged_at', 'completed_at', 'reading_type', 'target_value', 'completed_value', 'unit', 'source_name', 'start_reference', 'end_reference', 'duration_minutes', 'note', 'metadata_json', 'tracker_item_remote_id', 'trackerItemRemoteId', 'tracker_item_id', 'tracker_item_local_id', 'trackerItemLocalId', 'reading_item_remote_id', 'readingItemRemoteId', 'reading_item_id', 'reading_item_local_id', 'readingItemLocalId'))
            or (table_name = 'kaza_trackers' and k in ('prayer_name', 'total_kaza_count', 'start_date', 'notes', 'is_archived', 'metadata_json'))
            or (table_name = 'kaza_logs' and k in ('log_date', 'count', 'notes', 'metadata_json', 'kaza_tracker_remote_id', 'kazaTrackerRemoteId', 'kaza_tracker_id', 'kaza_tracker_local_id', 'kazaTrackerLocalId'))
            or (table_name = 'dua_user_states' and k in ('dua_id', 'is_bookmarked', 'last_read_at', 'read_count', 'metadata_json'))
            or (table_name = 'prayer_time_settings' and k in ('key', 'value', 'metadata_json'))
            or (table_name = 'notification_settings' and k in ('key', 'value', 'is_enabled', 'quiet_hours_start', 'quiet_hours_end', 'metadata_json'))
            or (table_name = 'reflection_logs' and k in ('local_date', 'content', 'is_private', 'metadata_json'))
          ) then
            rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'unknown_payload_field', 'Payload contains unknown field: ' || k));
            raise exception 'unknown_payload_field';
          end if;
        end loop;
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
          category_id,
          category_local_id,
          category_remote_id,
          title,
          description,
          icon_key,
          color_key,
          color_token,
          tracker_type,
          is_core,
          target_value,
          is_archived,
          sort_order,
          metadata_json,
          routine_slot
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          category_remote_id,
          category_local_id,
          category_remote_id,
          payload->>'title',
          payload->>'description',
          payload->>'icon_key',
          coalesce(payload->>'color_key', payload->>'color_token'),
          payload->>'color_token',
          coalesce(payload->>'tracker_type', 'boolean'),
          case when jsonb_typeof(payload->'is_core') = 'boolean' then (payload->>'is_core')::boolean else false end,
          case when jsonb_typeof(payload->'target_value') = 'number' then (payload->>'target_value')::integer else null end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end,
          payload->>'routine_slot'
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = case
              when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at
              else tracker_items.deleted_at
            end,
            version = tracker_items.version + 1,
            source_device_id = excluded.source_device_id,
            category_id = excluded.category_id,
            category_local_id = excluded.category_local_id,
            category_remote_id = excluded.category_remote_id,
            title = excluded.title,
            description = excluded.description,
            icon_key = excluded.icon_key,
            color_key = excluded.color_key,
            color_token = excluded.color_token,
            tracker_type = excluded.tracker_type,
            is_core = excluded.is_core,
            target_value = excluded.target_value,
            is_archived = excluded.is_archived,
            sort_order = excluded.sort_order,
            metadata_json = excluded.metadata_json,
            routine_slot = excluded.routine_slot where tracker_items.user_id = excluded.user_id;
      elsif table_name = 'daily_amal_logs' then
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

        tracker_item_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'tracker_item_remote_id', payload->>'trackerItemRemoteId', payload->>'tracker_item_id')
        );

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
          logged_value,
          logged_at,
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
          coalesce(payload->>'tracker_item_local_id', payload->>'trackerItemLocalId'),
          tracker_item_remote_id,
          (payload->>'local_date')::date,
          case when jsonb_typeof(payload->'is_completed') = 'boolean' then (payload->>'is_completed')::boolean else false end,
          case when jsonb_typeof(payload->'logged_value') = 'number' then (payload->>'logged_value')::integer else null end,
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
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
            logged_value = excluded.logged_value,
            logged_at = excluded.logged_at,
            metadata_json = excluded.metadata_json where daily_amal_logs.user_id = excluded.user_id;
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
          coalesce(payload->>'category_remote_id', payload->>'categoryRemoteId', payload->>'category_id')
        );
        category_local_id := coalesce(payload->>'category_local_id', payload->>'categoryLocalId');

        insert into public.dhikr_items (
          id, user_id, created_at, updated_at, deleted_at, version, source_device_id,
          category_id, category_local_id, category_remote_id,
          title, description, arabic_text, translation, transliteration,
          icon_key, color_key, target_count, sort_order, is_core, is_archived,
          metadata_json, routine_slot
        )
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          category_remote_id, category_local_id, category_remote_id,
          payload->>'title', payload->>'description', payload->>'arabic_text', payload->>'translation', payload->>'transliteration',
          payload->>'icon_key', coalesce(payload->>'color_key', payload->>'color_token'),
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end,
          case when jsonb_typeof(payload->'is_core') = 'boolean' then (payload->>'is_core')::boolean else false end,
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end,
          payload->>'routine_slot'
        )
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = case when payload ? 'deleted_at' or payload ? 'deletedAt' then excluded.deleted_at else dhikr_items.deleted_at end, version = dhikr_items.version + 1, source_device_id = excluded.source_device_id, category_id = excluded.category_id, category_local_id = excluded.category_local_id, category_remote_id = excluded.category_remote_id, title = excluded.title, description = excluded.description, arabic_text = excluded.arabic_text, translation = excluded.translation, transliteration = excluded.transliteration, icon_key = excluded.icon_key, color_key = excluded.color_key, target_count = excluded.target_count, sort_order = excluded.sort_order, is_core = excluded.is_core, is_archived = excluded.is_archived, metadata_json = excluded.metadata_json, routine_slot = excluded.routine_slot where dhikr_items.user_id = excluded.user_id;
      elsif table_name = 'dhikr_logs' then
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

        dhikr_item_remote_id := public.sync_phase6_try_uuid(
          coalesce(payload->>'dhikr_item_remote_id', payload->>'dhikrItemRemoteId', payload->>'dhikr_item_id')
        );

        insert into public.dhikr_logs (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          dhikr_item_id,
          dhikr_item_local_id,
          dhikr_item_remote_id,
          local_date,
          log_date,
          count,
          target_count,
          logged_at,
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
          coalesce(payload->>'dhikr_item_local_id', payload->>'dhikrItemLocalId'),
          dhikr_item_remote_id,
          (coalesce(payload->>'local_date', payload->>'log_date'))::date,
          (coalesce(payload->>'log_date', payload->>'local_date'))::date,
          case when jsonb_typeof(payload->'count') = 'number' then (payload->>'count')::integer else 0 end,
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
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
            dhikr_item_local_id = excluded.dhikr_item_local_id,
            dhikr_item_remote_id = excluded.dhikr_item_remote_id,
            local_date = excluded.local_date,
            log_date = excluded.log_date,
            count = excluded.count,
            target_count = excluded.target_count,
            logged_at = excluded.logged_at,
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
          status,
          logged_at,
          is_jamaah,
          note,
          completed_at,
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
          (payload->>'local_date')::date,
          payload->>'prayer_key',
          case when jsonb_typeof(payload->'fard_rakat') = 'number' then (payload->>'fard_rakat')::integer else null end,
          payload->>'fard_status',
          payload->>'punctuality_status',
          payload->>'jamaat_status',
          case when jsonb_typeof(payload->'sunnah_before_rakat') = 'number' then (payload->>'sunnah_before_rakat')::integer else null end,
          payload->>'sunnah_before_status',
          case when jsonb_typeof(payload->'sunnah_after_rakat') = 'number' then (payload->>'sunnah_after_rakat')::integer else null end,
          payload->>'sunnah_after_status',
          case when jsonb_typeof(payload->'witr_rakat') = 'number' then (payload->>'witr_rakat')::integer else null end,
          payload->>'witr_status',
          case when jsonb_typeof(payload->'is_jumuah') = 'boolean' then (payload->>'is_jumuah')::boolean else false end,
          payload->>'jumuah_status',
          payload->>'status',
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
          case when jsonb_typeof(payload->'is_jamaah') = 'boolean' then (payload->>'is_jamaah')::boolean else false end,
          payload->>'note',
          public.sync_phase6_try_timestamptz(payload->>'completed_at'),
          case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end,
          case
            when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json'
            else '{}'::jsonb
          end
        )
        on conflict on constraint prayer_logs_user_date_prayer_key do update
        set id = excluded.id,
            updated_at = excluded.updated_at,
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
            status = excluded.status,
            logged_at = excluded.logged_at,
            is_jamaah = excluded.is_jamaah,
            note = excluded.note,
            completed_at = excluded.completed_at,
            metadata_json = excluded.metadata_json,
            is_archived = excluded.is_archived where prayer_logs.user_id = excluded.user_id;
      elsif table_name = 'reading_items' then
        if nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'reading_items payload requires title.'));
          continue;
        end if;
        insert into public.reading_items (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, title, author, total_pages, cover_image_path, is_completed, sort_order, metadata_json, routine_slot)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, payload->>'title', payload->>'author', case when jsonb_typeof(payload->'total_pages') = 'number' then (payload->>'total_pages')::integer else null end, payload->>'cover_image_path', case when jsonb_typeof(payload->'is_completed') = 'boolean' then (payload->>'is_completed')::boolean else false end, case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end, case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end, payload->>'routine_slot')
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = reading_items.version + 1, source_device_id = excluded.source_device_id, title = excluded.title, author = excluded.author, total_pages = excluded.total_pages, cover_image_path = excluded.cover_image_path, is_completed = excluded.is_completed, sort_order = excluded.sort_order, metadata_json = excluded.metadata_json, routine_slot = excluded.routine_slot where reading_items.user_id = excluded.user_id;
      elsif table_name = 'reading_logs' then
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
          id, user_id, created_at, updated_at, deleted_at, version, source_device_id,
          reading_item_id, reading_item_local_id, reading_item_remote_id,
          local_date, log_date, pages_read, duration_seconds, notes, metadata_json
        )
        values (
          record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          public.sync_phase6_try_uuid(coalesce(payload->>'reading_item_remote_id', payload->>'reading_item_id')),
          coalesce(payload->>'reading_item_local_id', payload->>'readingItemLocalId'),
          public.sync_phase6_try_uuid(coalesce(payload->>'reading_item_remote_id', payload->>'reading_item_id')),
          (coalesce(payload->>'local_date', payload->>'log_date'))::date,
          (coalesce(payload->>'log_date', payload->>'local_date'))::date,
          case when jsonb_typeof(payload->'pages_read') = 'number' then (payload->>'pages_read')::integer else 0 end,
          case when jsonb_typeof(payload->'duration_seconds') = 'number' then (payload->>'duration_seconds')::integer else null end,
          payload->>'notes',
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end
        )
        on conflict on constraint reading_logs_user_reading_item_remote_local_date_key do update
        set id = excluded.id,
            updated_at = excluded.updated_at,
            deleted_at = excluded.deleted_at,
            version = reading_logs.version + 1,
            source_device_id = excluded.source_device_id,
            reading_item_id = excluded.reading_item_id,
            reading_item_local_id = excluded.reading_item_local_id,
            reading_item_remote_id = excluded.reading_item_remote_id,
            local_date = excluded.local_date,
            log_date = excluded.log_date,
            pages_read = excluded.pages_read,
            duration_seconds = excluded.duration_seconds,
            notes = excluded.notes,
            metadata_json = excluded.metadata_json where reading_logs.user_id = excluded.user_id;
      elsif table_name = 'kaza_trackers' then
        insert into public.kaza_trackers (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, prayer_name, total_kaza_count, start_date, notes, is_archived, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, payload->>'prayer_name', case when jsonb_typeof(payload->'total_kaza_count') = 'number' then (payload->>'total_kaza_count')::integer else 0 end, (payload->>'start_date')::date, payload->>'notes', case when jsonb_typeof(payload->'is_archived') = 'boolean' then (payload->>'is_archived')::boolean else false end, case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = kaza_trackers.version + 1, source_device_id = excluded.source_device_id, prayer_name = excluded.prayer_name, total_kaza_count = excluded.total_kaza_count, start_date = excluded.start_date, notes = excluded.notes, is_archived = excluded.is_archived, metadata_json = excluded.metadata_json where kaza_trackers.user_id = excluded.user_id;
      elsif table_name = 'kaza_logs' then
        insert into public.kaza_logs (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, kaza_tracker_id, kaza_tracker_local_id, kaza_tracker_remote_id, log_date, count, notes, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, public.sync_phase6_try_uuid(coalesce(payload->>'kaza_tracker_remote_id', payload->>'kaza_tracker_id')), coalesce(payload->>'kaza_tracker_local_id', payload->>'kazaTrackerLocalId'), public.sync_phase6_try_uuid(coalesce(payload->>'kaza_tracker_remote_id', payload->>'kaza_tracker_id')), (payload->>'log_date')::date, case when jsonb_typeof(payload->'count') = 'number' then (payload->>'count')::integer else 0 end, payload->>'notes', case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict on constraint kaza_logs_user_tracker_remote_log_date_key do update set id = excluded.id, updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = kaza_logs.version + 1, source_device_id = excluded.source_device_id, kaza_tracker_id = excluded.kaza_tracker_id, kaza_tracker_local_id = excluded.kaza_tracker_local_id, kaza_tracker_remote_id = excluded.kaza_tracker_remote_id, log_date = excluded.log_date, count = excluded.count, notes = excluded.notes, metadata_json = excluded.metadata_json where kaza_logs.user_id = excluded.user_id;
      elsif table_name = 'dua_user_states' then
        if nullif(payload->>'dua_id', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'dua_user_states requires dua_id.'));
          continue;
        end if;
        insert into public.dua_user_states (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, dua_id, is_bookmarked, last_read_at, read_count, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, payload->>'dua_id', case when jsonb_typeof(payload->'is_bookmarked') = 'boolean' then (payload->>'is_bookmarked')::boolean else false end, public.sync_phase6_try_timestamptz(payload->>'last_read_at'), case when jsonb_typeof(payload->'read_count') = 'number' then (payload->>'read_count')::integer else 0 end, case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict on constraint dua_user_states_user_dua_id_key do update set id = excluded.id, updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = dua_user_states.version + 1, source_device_id = excluded.source_device_id, is_bookmarked = excluded.is_bookmarked, last_read_at = excluded.last_read_at, read_count = excluded.read_count, metadata_json = excluded.metadata_json where dua_user_states.user_id = excluded.user_id;
      elsif table_name = 'prayer_time_settings' then
        if nullif(payload->>'key', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'prayer_time_settings requires key.'));
          continue;
        end if;
        insert into public.prayer_time_settings (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, key, value, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, payload->>'key', coalesce(payload->>'value', ''), case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = prayer_time_settings.version + 1, source_device_id = excluded.source_device_id, key = excluded.key, value = excluded.value, metadata_json = excluded.metadata_json where prayer_time_settings.user_id = excluded.user_id;
      elsif table_name = 'notification_settings' then
        if nullif(payload->>'key', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'notification_settings requires key.'));
          continue;
        end if;
        insert into public.notification_settings (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, key, value, is_enabled, quiet_hours_start, quiet_hours_end, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id, payload->>'key', coalesce(payload->>'value', ''), case when jsonb_typeof(payload->'is_enabled') = 'boolean' then (payload->>'is_enabled')::boolean else true end, payload->>'quiet_hours_start', payload->>'quiet_hours_end', case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = notification_settings.version + 1, source_device_id = excluded.source_device_id, key = excluded.key, value = excluded.value, is_enabled = excluded.is_enabled, quiet_hours_start = excluded.quiet_hours_start, quiet_hours_end = excluded.quiet_hours_end, metadata_json = excluded.metadata_json where notification_settings.user_id = excluded.user_id;
      elsif table_name = 'reflection_logs' then
        if nullif(payload->>'content', '') is null or nullif(payload->>'local_date', '') is null then
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'invalid_payload', 'reflection_logs requires content and local_date.'));
          continue;
        end if;
        insert into public.reflection_logs (id, user_id, created_at, updated_at, deleted_at, version, source_device_id, local_date, content, is_private, metadata_json)
        values (record_remote_uuid, owner_user_id, created_at_value, updated_at_value, deleted_at_value, payload_version, device_id,
          (payload->>'local_date')::date, payload->>'content',
          case when jsonb_typeof(payload->'is_private') = 'boolean' then (payload->>'is_private')::boolean else true end,
          case when jsonb_typeof(payload->'metadata_json') = 'object' then payload->'metadata_json' else '{}'::jsonb end)
        on conflict (id) do update set updated_at = excluded.updated_at, deleted_at = excluded.deleted_at, version = reflection_logs.version + 1, source_device_id = excluded.source_device_id, local_date = excluded.local_date, content = excluded.content, is_private = excluded.is_private, metadata_json = excluded.metadata_json where reflection_logs.user_id = excluded.user_id;
      end if;

      server_state := public.sync_phase6_row_state(
        table_name,
        owner_user_id,
        record_remote_uuid
      );

      if server_state is null then
        if operation_type = 'delete' then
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
        operation_id, user_id, device_id, table_name, record_id, operation_type, metadata_json
      ) values (
        operation_uuid, owner_user_id, device_id, table_name, record_remote_uuid, operation_type,
        jsonb_build_object(
          'phase', 'backend_phase_9',
          'serverVersion', server_state->'serverVersion',
          'serverUpdatedAt', server_state->>'serverUpdatedAt'
        )
      ) on conflict (operation_id) do nothing;

      accepted := accepted || jsonb_build_array(
        public.sync_phase6_accepted_operation(
          operation_uuid,
          table_name,
          record_remote_uuid,
          server_state
        )
      );

    exception

      when sqlstate 'P0001' then
        if sqlerrm in ('unknown_field', 'unknown_payload_field', 'invalid_local_date', 'invalid_date_format') then
          -- exception already added to rejected array
        else
          rejected := rejected || jsonb_build_array(public.sync_phase6_rejected_operation(operation_id_text, table_name, record_remote_id_text, 'database_error', sqlerrm));
        end if;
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
