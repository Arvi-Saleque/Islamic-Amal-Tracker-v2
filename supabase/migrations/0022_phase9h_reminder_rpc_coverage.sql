--------------------------------------------------------------------------------
-- Backend Phase 9H follow-up: reminder RPC coverage
--------------------------------------------------------------------------------

-- Keep the large Phase 9 push RPC for previously supported tables and wrap it
-- with reminder_categories/reminder_rules handling.
drop function if exists public.sync_push_v1_phase9h_base(jsonb);
alter function public.sync_push_v1(jsonb) rename to sync_push_v1_phase9h_base;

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
    raise exception 'Authentication is required for sync_push_v1.'
      using errcode = '28000';
  end if;

  if request_body is null or jsonb_typeof(request_body) <> 'object' then
    raise exception 'sync_push_v1 request must be a JSON object'
      using errcode = '22023';
  end if;

  device_id := public.sync_phase6_try_uuid(request_body->>'deviceId');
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
        payload := (operation->>'payloadJson')::jsonb;
      else
        payload := null;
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
      payload_version := case
        when jsonb_typeof(payload->'version') = 'number'
          then greatest((payload->>'version')::integer, 1)
        else 1
      end;

      if operation_type = 'delete' then
        if table_name = 'reminder_categories' then
          update public.reminder_categories as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        else
          update public.reminder_rules as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id,
              enabled = false,
              is_enabled = false
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        end if;
      elsif table_name = 'reminder_categories' then
        if nullif(payload->>'name', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'reminder_categories payload requires name.'
            )
          );
          continue;
        end if;

        insert into public.reminder_categories (
          id,
          user_id,
          created_at,
          updated_at,
          deleted_at,
          version,
          source_device_id,
          title,
          name,
          icon_key,
          color_token,
          is_default,
          sort_order
        )
        values (
          record_remote_uuid,
          owner_user_id,
          created_at_value,
          updated_at_value,
          deleted_at_value,
          payload_version,
          device_id,
          payload->>'name',
          payload->>'name',
          payload->>'icon_key',
          payload->>'color_token',
          case when jsonb_typeof(payload->'is_default') = 'boolean' then (payload->>'is_default')::boolean else false end,
          case when jsonb_typeof(payload->'sort_order') = 'number' then (payload->>'sort_order')::integer else 0 end
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = excluded.deleted_at,
            version = reminder_categories.version + 1,
            source_device_id = excluded.source_device_id,
            title = excluded.title,
            name = excluded.name,
            icon_key = excluded.icon_key,
            color_token = excluded.color_token,
            is_default = excluded.is_default,
            sort_order = excluded.sort_order;
      else
        if nullif(payload->>'target_type', '') is null
          or nullif(payload->>'target_id', '') is null
          or nullif(payload->>'title', '') is null then
          rejected := rejected || jsonb_build_array(
            public.sync_phase6_rejected_operation(
              operation_id_text,
              table_name,
              record_remote_id_text,
              'invalid_payload',
              'reminder_rules payload requires target_type, target_id, and title.'
            )
          );
          continue;
        end if;

        category_remote_id := public.sync_phase6_try_uuid(
          coalesce(
            payload->>'category_remote_id',
            payload->>'reminder_category_remote_id',
            payload->>'categoryRemoteId',
            payload->>'category_id'
          )
        );

        insert into public.reminder_rules (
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
          reminder_type,
          target_type,
          target_id,
          title_key,
          description_key,
          is_core,
          can_disable,
          delivery_mode,
          prayer_name,
          fixed_time_minutes,
          offset_minutes,
          repeat_days,
          snooze_policy,
          vibration_enabled,
          sound_key,
          schedule_type,
          hour,
          minute,
          days_of_week,
          anchor_prayer,
          anchor_offset,
          tone,
          enabled,
          is_enabled,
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
          category_remote_id,
          coalesce(payload->>'category_local_id', payload->>'categoryLocalId'),
          category_remote_id,
          payload->>'title',
          coalesce(payload->>'reminder_type', payload->>'target_type'),
          payload->>'target_type',
          payload->>'target_id',
          payload->>'title_key',
          payload->>'description_key',
          case when jsonb_typeof(payload->'is_core') = 'boolean' then (payload->>'is_core')::boolean else false end,
          case when jsonb_typeof(payload->'can_disable') = 'boolean' then (payload->>'can_disable')::boolean else true end,
          payload->>'delivery_mode',
          payload->>'prayer_name',
          case when jsonb_typeof(payload->'fixed_time_minutes') = 'number' then (payload->>'fixed_time_minutes')::integer else null end,
          case when jsonb_typeof(payload->'offset_minutes') = 'number' then (payload->>'offset_minutes')::integer else null end,
          payload->>'repeat_days',
          payload->>'snooze_policy',
          case when jsonb_typeof(payload->'vibration_enabled') = 'boolean' then (payload->>'vibration_enabled')::boolean else true end,
          payload->>'sound_key',
          payload->>'schedule_type',
          case when jsonb_typeof(payload->'hour') = 'number' then (payload->>'hour')::integer else null end,
          case when jsonb_typeof(payload->'minute') = 'number' then (payload->>'minute')::integer else null end,
          payload->>'days_of_week',
          payload->>'anchor_prayer',
          case when jsonb_typeof(payload->'anchor_offset') = 'number' then (payload->>'anchor_offset')::integer else null end,
          payload->>'tone',
          case when jsonb_typeof(payload->'is_enabled') = 'boolean' then (payload->>'is_enabled')::boolean else true end,
          case when jsonb_typeof(payload->'is_enabled') = 'boolean' then (payload->>'is_enabled')::boolean else true end,
          payload->>'note'
        )
        on conflict (id) do update
        set updated_at = excluded.updated_at,
            deleted_at = excluded.deleted_at,
            version = reminder_rules.version + 1,
            source_device_id = excluded.source_device_id,
            category_id = excluded.category_id,
            category_local_id = excluded.category_local_id,
            category_remote_id = excluded.category_remote_id,
            title = excluded.title,
            reminder_type = excluded.reminder_type,
            target_type = excluded.target_type,
            target_id = excluded.target_id,
            title_key = excluded.title_key,
            description_key = excluded.description_key,
            is_core = excluded.is_core,
            can_disable = excluded.can_disable,
            delivery_mode = excluded.delivery_mode,
            prayer_name = excluded.prayer_name,
            fixed_time_minutes = excluded.fixed_time_minutes,
            offset_minutes = excluded.offset_minutes,
            repeat_days = excluded.repeat_days,
            snooze_policy = excluded.snooze_policy,
            vibration_enabled = excluded.vibration_enabled,
            sound_key = excluded.sound_key,
            schedule_type = excluded.schedule_type,
            hour = excluded.hour,
            minute = excluded.minute,
            days_of_week = excluded.days_of_week,
            anchor_prayer = excluded.anchor_prayer,
            anchor_offset = excluded.anchor_offset,
            tone = excluded.tone,
            enabled = excluded.enabled,
            is_enabled = excluded.is_enabled,
            note = excluded.note;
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
          'phase', 'backend_phase_9h',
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

  if jsonb_array_length(delegated_operations) > 0 then
    delegated_response := public.sync_push_v1_phase9h_base(
      request_body || jsonb_build_object('operations', delegated_operations)
    );
    accepted := accepted || coalesce(delegated_response->'accepted', '[]'::jsonb);
    conflicts := conflicts || coalesce(delegated_response->'conflicts', '[]'::jsonb);
    rejected := rejected || coalesce(delegated_response->'rejected', '[]'::jsonb);
  end if;

  return jsonb_build_object(
    'accepted', accepted,
    'conflicts', conflicts,
    'rejected', rejected
  );
end;
$$;

drop function if exists public.sync_pull_v1_phase9h_base(jsonb);
alter function public.sync_pull_v1(jsonb) rename to sync_pull_v1_phase9h_base;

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
    select 'app_settings'::text table_name, row.id remote_id, row.server_version, row.version, row.deleted_at, to_jsonb(row) as payload
    from public.app_settings row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'tracker_categories'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.tracker_categories row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'tracker_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.tracker_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'daily_amal_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.daily_amal_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'dhikr_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dhikr_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'dhikr_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dhikr_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'reading_items'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reading_items row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'reading_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reading_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'prayer_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.prayer_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'kaza_trackers'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.kaza_trackers row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'kaza_logs'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.kaza_logs row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'dua_user_states'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.dua_user_states row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'reminder_categories'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
    from public.reminder_categories row where row.user_id = owner_user_id and row.server_version > since_cursor
    union all
    select 'reminder_rules'::text, row.id, row.server_version, row.version, row.deleted_at, to_jsonb(row)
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

  select coalesce(max(server_version), 0)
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

comment on function public.sync_push_v1(jsonb) is
  'Backend Phase 9H push sync RPC includes reminder_categories and reminder_rules, delegating older Phase 9 tables to sync_push_v1_phase9h_base.';

comment on function public.sync_pull_v1(jsonb) is
  'Backend Phase 9H pull sync RPC includes reminder_categories before reminder_rules with stable category_remote_id payloads.';

comment on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) is
  'Backend Phase 9H bootstrap restore RPC includes reminder_categories before reminder_rules for local alarm rescheduling.';

revoke all on function public.sync_push_v1(jsonb) from public;
grant execute on function public.sync_push_v1(jsonb) to authenticated;
revoke all on function public.sync_pull_v1(jsonb) from public;
grant execute on function public.sync_pull_v1(jsonb) to authenticated;
revoke all on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) from public;
grant execute on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) to authenticated;

