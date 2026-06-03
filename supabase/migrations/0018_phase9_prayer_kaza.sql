-- Migration 0018: Phase 9C/9D/9E Prayer, Kaza, Daily Amal, and Dhikr Log Sync

--------------------------------------------------------------------------------
-- 1. Add server_version, stable relationships, and unique constraints
--------------------------------------------------------------------------------
do $$
begin
  if exists (
    select 1
    from information_schema.columns
    where table_schema = 'public'
      and table_name = 'daily_amal_logs'
      and column_name = 'tracker_item_remote_id'
      and data_type <> 'uuid'
  ) then
    alter table public.daily_amal_logs
      alter column tracker_item_remote_id type uuid
      using public.sync_phase6_try_uuid(tracker_item_remote_id);
  end if;
end $$;

alter table public.daily_amal_logs add column if not exists tracker_item_remote_id uuid;

update public.daily_amal_logs
set tracker_item_remote_id = coalesce(tracker_item_remote_id, tracker_item_id)
where tracker_item_remote_id is null;

with duplicates as (
  select id,
         row_number() over (
           partition by user_id, coalesce(tracker_item_remote_id, tracker_item_id), local_date
           order by updated_at desc
         ) as rn
  from public.daily_amal_logs
)
delete from public.daily_amal_logs
where id in (select id from duplicates where rn > 1);

alter table public.daily_amal_logs alter column tracker_item_remote_id set not null;
alter table public.daily_amal_logs drop constraint if exists daily_amal_logs_user_item_date_key;
alter table public.daily_amal_logs drop constraint if exists daily_amal_logs_user_tracker_item_remote_local_date_key;
alter table public.daily_amal_logs add constraint daily_amal_logs_user_tracker_item_remote_local_date_key
  unique (user_id, tracker_item_remote_id, local_date);

alter table public.daily_amal_logs drop constraint if exists daily_amal_logs_tracker_item_remote_id_fkey;
alter table public.daily_amal_logs add constraint daily_amal_logs_tracker_item_remote_id_fkey
  foreign key (tracker_item_remote_id) references public.tracker_items(id) on delete cascade;

create index if not exists daily_amal_logs_user_id_tracker_item_remote_local_date_idx
  on public.daily_amal_logs(user_id, tracker_item_remote_id, local_date);

alter table public.daily_amal_logs add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists daily_amal_logs_user_id_server_version_idx on public.daily_amal_logs(user_id, server_version);
drop trigger if exists set_daily_amal_logs_server_version on public.daily_amal_logs;
create trigger set_daily_amal_logs_server_version
  before insert or update on public.daily_amal_logs
  for each row execute function public.sync_set_server_version();

alter table public.dhikr_logs add column if not exists tracker_item_remote_id uuid;
alter table public.dhikr_logs add column if not exists tracker_item_local_id text;
alter table public.dhikr_logs add column if not exists dhikr_item_remote_id uuid;
alter table public.dhikr_logs add column if not exists dhikr_item_local_id text;
alter table public.dhikr_logs add column if not exists log_date date;
alter table public.dhikr_logs add column if not exists target_count integer;
alter table public.dhikr_logs add column if not exists completed_count integer not null default 0;
alter table public.dhikr_logs add column if not exists session_count integer not null default 0;
alter table public.dhikr_logs add column if not exists note text;
alter table public.dhikr_logs add column if not exists completed_at timestamptz;

update public.dhikr_logs
set dhikr_item_remote_id = coalesce(dhikr_item_remote_id, tracker_item_remote_id, tracker_item_id, dhikr_item_id),
    tracker_item_remote_id = coalesce(tracker_item_remote_id, dhikr_item_remote_id, tracker_item_id, dhikr_item_id),
    local_date = coalesce(local_date, log_date),
    log_date = coalesce(log_date, local_date),
    completed_count = greatest(coalesce(completed_count, count, 0), 0)
where dhikr_item_remote_id is null
   or tracker_item_remote_id is null
   or local_date is null
   or log_date is null
   or completed_count is null;

with duplicates as (
  select id,
         row_number() over (
           partition by user_id, coalesce(dhikr_item_remote_id, tracker_item_remote_id, tracker_item_id, dhikr_item_id), coalesce(local_date, log_date)
           order by updated_at desc
         ) as rn
  from public.dhikr_logs
)
delete from public.dhikr_logs
where id in (select id from duplicates where rn > 1);

delete from public.dhikr_logs row
where row.dhikr_item_remote_id is null
   or row.local_date is null
   or row.log_date is null
   or not exists (
     select 1
     from public.dhikr_items item
     where item.id = row.dhikr_item_remote_id
       and item.user_id = row.user_id
   );

alter table public.dhikr_logs alter column dhikr_item_remote_id set not null;
alter table public.dhikr_logs alter column tracker_item_remote_id set not null;
alter table public.dhikr_logs alter column local_date set not null;
alter table public.dhikr_logs alter column log_date set not null;
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_item_date_key;
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_item_log_date_key;
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_dhikr_item_remote_local_date_key;
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_tracker_item_remote_local_date_key;
drop index if exists public.dhikr_logs_user_item_log_date_key;
alter table public.dhikr_logs add constraint dhikr_logs_user_dhikr_item_remote_local_date_key
  unique (user_id, dhikr_item_remote_id, local_date);

alter table public.dhikr_logs drop constraint if exists dhikr_logs_dhikr_item_remote_id_fkey;
alter table public.dhikr_logs add constraint dhikr_logs_dhikr_item_remote_id_fkey
  foreign key (dhikr_item_remote_id) references public.dhikr_items(id) on delete cascade;

alter table public.dhikr_logs drop constraint if exists dhikr_logs_tracker_item_remote_id_fkey;

create index if not exists dhikr_logs_user_id_dhikr_item_remote_local_date_idx
  on public.dhikr_logs(user_id, dhikr_item_remote_id, local_date);
create index if not exists dhikr_logs_user_id_tracker_item_remote_local_date_idx
  on public.dhikr_logs(user_id, tracker_item_remote_id, local_date);

alter table public.dhikr_logs add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists dhikr_logs_user_id_server_version_idx on public.dhikr_logs(user_id, server_version);
drop trigger if exists set_dhikr_logs_server_version on public.dhikr_logs;
create trigger set_dhikr_logs_server_version
  before insert or update on public.dhikr_logs
  for each row execute function public.sync_set_server_version();

with duplicates as (
  select id,
         row_number() over (partition by user_id, prayer_name, log_date order by updated_at desc) as rn
  from public.kaza_logs
)
delete from public.kaza_logs
where id in (select id from duplicates where rn > 1);

alter table public.kaza_logs drop constraint if exists kaza_logs_user_prayer_log_date;
alter table public.kaza_logs add constraint kaza_logs_user_prayer_log_date unique (user_id, prayer_name, log_date);

alter table public.prayer_logs add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists prayer_logs_user_id_server_version_idx on public.prayer_logs(user_id, server_version);
drop trigger if exists set_prayer_logs_server_version on public.prayer_logs;
create trigger set_prayer_logs_server_version
  before insert or update on public.prayer_logs
  for each row execute function public.sync_set_server_version();

alter table public.kaza_trackers add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists kaza_trackers_user_id_server_version_idx on public.kaza_trackers(user_id, server_version);
drop trigger if exists set_kaza_trackers_server_version on public.kaza_trackers;
create trigger set_kaza_trackers_server_version
  before insert or update on public.kaza_trackers
  for each row execute function public.sync_set_server_version();

alter table public.kaza_logs add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq'::regclass);
create index if not exists kaza_logs_user_id_server_version_idx on public.kaza_logs(user_id, server_version);
drop trigger if exists set_kaza_logs_server_version on public.kaza_logs;
create trigger set_kaza_logs_server_version
  before insert or update on public.kaza_logs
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
  elsif table_name = 'dhikr_items' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.dhikr_items r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'reading_items' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.reading_items r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'daily_amal_logs' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.daily_amal_logs r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'dhikr_logs' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.dhikr_logs r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'prayer_logs' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.prayer_logs r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'kaza_trackers' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.kaza_trackers r
    where r.id = record_id and r.user_id = owner_user_id;
  elsif table_name = 'kaza_logs' then
    select jsonb_build_object(
      'serverVersion', r.version,
      'serverUpdatedAt', r.updated_at,
      'serverPayloadJson', to_jsonb(r) - 'user_id'
    )
    into state
    from public.kaza_logs r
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

      if table_name not in ('app_settings', 'tracker_categories', 'tracker_items', 'daily_amal_logs', 'dhikr_items', 'dhikr_logs', 'reading_items', 'prayer_logs', 'kaza_trackers', 'kaza_logs') then
        rejected := rejected || jsonb_build_array(
          public.sync_phase6_rejected_operation(
            operation_id_text,
            table_name,
            record_remote_id_text,
            'table_not_allowed',
            'Backend Phase 9 only accepts app_settings, tracker_categories, tracker_items, daily_amal_logs, dhikr_items, dhikr_logs, reading_items, prayer_logs, kaza_trackers, kaza_logs.'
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
        elsif table_name = 'daily_amal_logs' then
          update public.daily_amal_logs as target
          set deleted_at = coalesce(deleted_at_value, now()),
              updated_at = updated_at_value,
              version = target.version + 1,
              source_device_id = device_id
          where target.id = record_remote_uuid and target.user_id = owner_user_id;
        elsif table_name = 'dhikr_logs' then
          update public.dhikr_logs as target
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
          logged_at,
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
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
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
            is_completed = excluded.is_completed,
            completed_value = excluded.completed_value,
            logged_at = excluded.logged_at,
            completed_at = excluded.completed_at,
            note = excluded.note,
            metadata_json = excluded.metadata_json;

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
          dhikr_item_local_id,
          dhikr_item_remote_id,
          tracker_item_id,
          tracker_item_local_id,
          tracker_item_remote_id,
          local_date,
          log_date,
          count,
          target_count,
          completed_count,
          session_count,
          logged_at,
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
          coalesce(payload->>'dhikr_item_local_id', payload->>'tracker_item_local_id'),
          dhikr_item_remote_id,
          tracker_item_remote_id,
          payload->>'tracker_item_local_id',
          tracker_item_remote_id,
          (coalesce(payload->>'local_date', payload->>'log_date'))::date,
          (coalesce(payload->>'log_date', payload->>'local_date'))::date,
          greatest(coalesce((payload->>'completed_count')::integer, (payload->>'current_count')::integer, 0), 0),
          case when jsonb_typeof(payload->'target_count') = 'number' then (payload->>'target_count')::integer else null end,
          greatest(coalesce((payload->>'completed_count')::integer, (payload->>'current_count')::integer, 0), 0),
          case when jsonb_typeof(payload->'session_count') = 'number' then greatest((payload->>'session_count')::integer, 0) else 0 end,
          public.sync_phase6_try_timestamptz(payload->>'logged_at'),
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
            dhikr_item_local_id = excluded.dhikr_item_local_id,
            dhikr_item_remote_id = excluded.dhikr_item_remote_id,
            tracker_item_id = excluded.tracker_item_id,
            tracker_item_local_id = excluded.tracker_item_local_id,
            tracker_item_remote_id = excluded.tracker_item_remote_id,
            local_date = excluded.local_date,
            log_date = excluded.log_date,
            count = excluded.count,
            target_count = excluded.target_count,
            completed_count = excluded.completed_count,
            session_count = excluded.session_count,
            logged_at = excluded.logged_at,
            completed_at = excluded.completed_at,
            note = excluded.note,
            metadata_json = excluded.metadata_json;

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
            is_archived = excluded.is_archived;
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
            daily_target = excluded.daily_target;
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
            note = excluded.note;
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
  'Backend Phase 9 push sync RPC for app_settings, tracker definitions, daily_amal_logs, dhikr_logs, prayer_logs, and kaza tables. Missing delete targets are accepted as idempotent no-ops.';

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

    union all

    select
      'daily_amal_logs'::text as table_name,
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
        'dhikr_item_id', row.dhikr_item_remote_id::text,
        'dhikr_item_local_id', row.dhikr_item_local_id,
        'dhikr_item_remote_id', row.dhikr_item_remote_id::text,
        'tracker_item_id', row.tracker_item_remote_id::text,
        'tracker_item_local_id', row.tracker_item_local_id,
        'tracker_item_remote_id', row.tracker_item_remote_id::text,
        'local_date', row.local_date,
        'completed_value', row.completed_value,
        'logged_at', row.logged_at,
        'completed_at', row.completed_at,
        'is_completed', row.is_completed,
        'note', row.note,
        'metadata_json', row.metadata_json
      ) as payload
    from public.daily_amal_logs row
    where row.user_id = owner_user_id
      and row.server_version > since_cursor

    union all

    select
      'dhikr_logs'::text as table_name,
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
        'tracker_item_id', row.tracker_item_remote_id::text,
        'tracker_item_local_id', row.tracker_item_local_id,
        'tracker_item_remote_id', row.tracker_item_remote_id::text,
        'local_date', row.local_date,
        'log_date', row.log_date,
        'target_count', row.target_count,
        'completed_count', row.completed_count,
        'current_count', row.completed_count,
        'session_count', row.session_count,
        'logged_at', row.logged_at,
        'completed_at', row.completed_at,
        'is_completed', case
          when row.completed_at is not null then true
          when row.target_count is not null and row.target_count > 0 then row.completed_count >= row.target_count
          else false
        end,
        'note', row.note,
        'metadata_json', row.metadata_json
      ) as payload
    from public.dhikr_logs row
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
  'Backend Phase 9 cloud-to-local pull RPC for app_settings, tracker_categories, tracker_items, daily_amal_logs, and dhikr_logs. Returns changes ordered by monotonic server_version ascending.';

revoke all on function public.sync_set_server_version() from public;
revoke all on function public.sync_phase7_try_bigint(text) from public;
revoke all on function public.sync_pull_v1(jsonb) from public;
grant execute on function public.sync_pull_v1(jsonb) to authenticated;

--------------------------------------------------------------------------------
-- 5. Replace sync_bootstrap_restore_v1
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- 5. Replace sync_bootstrap_restore_v1
--------------------------------------------------------------------------------
create or replace function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer)
returns jsonb
language plpgsql
security invoker
set search_path = public, auth
as $$
declare
  owner_user_id uuid;
  device_id uuid;
  supported_schema_version constant integer := 1;
  server_cursor bigint;
  app_settings_rows jsonb;
  tracker_category_rows jsonb;
  tracker_item_rows jsonb;
  daily_amal_log_rows jsonb;
  dhikr_item_rows jsonb;
  dhikr_log_rows jsonb;
  reading_item_rows jsonb;
  prayer_logs_rows jsonb;
  kaza_trackers_rows jsonb;
  kaza_logs_rows jsonb;
begin
  owner_user_id := auth.uid();
  if owner_user_id is null then
    raise exception 'Authentication is required for sync_bootstrap_restore_v1.'
      using errcode = '28000';
  end if;

  if nullif("deviceId", '') is null then
    raise exception 'sync_bootstrap_restore_v1 requires deviceId'
      using errcode = '22023';
  end if;

  device_id := public.sync_phase6_try_uuid("deviceId");
  if device_id is null then
    raise exception 'sync_bootstrap_restore_v1 requires a valid deviceId UUID'
      using errcode = '22023';
  end if;

  if "schemaVersion" is null then
    raise exception 'sync_bootstrap_restore_v1 requires numeric schemaVersion'
      using errcode = '22023';
  end if;

  if "schemaVersion" <> supported_schema_version then
    raise exception 'unsupported_bootstrap_schema_version'
      using
        errcode = '22023',
        detail = jsonb_build_object(
          'reason', 'unsupported_schema_version',
          'schemaVersion', "schemaVersion",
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
      coalesce((select max(row.server_version) from public.tracker_items row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.daily_amal_logs row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.dhikr_items row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.dhikr_logs row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.reading_items row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.prayer_logs row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.kaza_trackers row where row.user_id = owner_user_id), 0),
      coalesce((select max(row.server_version) from public.kaza_logs row where row.user_id = owner_user_id), 0)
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
  ),
  daily_amal_logs_restore as (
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
          'dhikr_item_id', row.dhikr_item_remote_id::text,
          'dhikr_item_local_id', row.dhikr_item_local_id,
          'dhikr_item_remote_id', row.dhikr_item_remote_id::text,
          'tracker_item_id', row.tracker_item_remote_id::text,
          'tracker_item_local_id', row.tracker_item_local_id,
          'tracker_item_remote_id', row.tracker_item_remote_id::text,
          'local_date', row.local_date,
          'completed_value', row.completed_value,
          'logged_at', row.logged_at,
          'completed_at', row.completed_at,
          'is_completed', row.is_completed,
          'note', row.note,
          'metadata_json', row.metadata_json
        )
        order by row.server_version asc, row.local_date asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.daily_amal_logs row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  dhikr_items_restore as (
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
    from public.dhikr_items row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  dhikr_logs_restore as (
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
          'tracker_item_id', row.tracker_item_remote_id::text,
          'tracker_item_local_id', row.tracker_item_local_id,
          'tracker_item_remote_id', row.tracker_item_remote_id::text,
          'local_date', row.local_date,
          'log_date', row.log_date,
          'target_count', row.target_count,
          'completed_count', row.completed_count,
          'current_count', row.completed_count,
          'session_count', row.session_count,
          'logged_at', row.logged_at,
          'completed_at', row.completed_at,
          'is_completed', case
            when row.completed_at is not null then true
            when row.target_count is not null and row.target_count > 0 then row.completed_count >= row.target_count
            else false
          end,
          'note', row.note,
          'metadata_json', row.metadata_json
        )
        order by row.server_version asc, row.local_date asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.dhikr_logs row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  reading_items_restore as (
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
    from public.reading_items row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  )  , prayer_logs_restore as (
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
          'local_date', row.local_date,
          'prayer_key', row.prayer_key,
          'fard_rakat', row.fard_rakat,
          'fard_status', row.fard_status,
          'punctuality_status', row.punctuality_status,
          'jama_status', row.jamaat_status,
          'jamaat_status', row.jamaat_status,
          'sunnah_before_rakat', row.sunnah_before_rakat,
          'sunnah_before_status', row.sunnah_before_status,
          'sunnah_after_rakat', row.sunnah_after_rakat,
          'sunnah_after_status', row.sunnah_after_status,
          'witr_rakat', row.witr_rakat,
          'witr_status', row.witr_status,
          'is_jumuah', row.is_jumuah,
          'jumuah_status', row.jumuah_status,
          'note', row.note,
          'logged_at', row.logged_at,
          'completed_at', row.completed_at,
          'is_archived', row.is_archived
        )
        order by row.server_version asc, row.local_date asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.prayer_logs row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  kaza_trackers_restore as (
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
          'prayer_name', row.prayer_name,
          'pending_count', row.pending_count,
          'completed_count', row.completed_count,
          'daily_target', row.daily_target
        )
        order by row.server_version asc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.kaza_trackers row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  ),
  kaza_logs_restore as (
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
          'prayer_name', row.prayer_name,
          'log_date', row.log_date,
          'count', row.count,
          'logged_at', row.logged_at,
          'note', row.note
        )
        order by row.server_version asc, row.log_date desc, row.id asc
      ),
      '[]'::jsonb
    ) as rows
    from public.kaza_logs row, restore_cursor restore_limit
    where row.user_id = owner_user_id
      and row.server_version <= restore_limit.cursor_value
  )
  select
    restore_cursor.cursor_value,
    app_settings_restore.rows,
    tracker_categories_restore.rows,
    tracker_items_restore.rows,
    daily_amal_logs_restore.rows,
    dhikr_items_restore.rows,
    dhikr_logs_restore.rows,
    reading_items_restore.rows,
    prayer_logs_restore.rows,
    kaza_trackers_restore.rows,
    kaza_logs_restore.rows
  into
    server_cursor,
    app_settings_rows,
    tracker_category_rows,
    tracker_item_rows,
    daily_amal_log_rows,
    dhikr_item_rows,
    dhikr_log_rows,
    reading_item_rows,
    prayer_logs_rows,
    kaza_trackers_rows,
    kaza_logs_rows
  from restore_cursor
  cross join app_settings_restore
  cross join tracker_categories_restore
  cross join tracker_items_restore
  cross join daily_amal_logs_restore
  cross join dhikr_items_restore
  cross join dhikr_logs_restore
  cross join reading_items_restore
  cross join prayer_logs_restore
  cross join kaza_trackers_restore
  cross join kaza_logs_restore;

  return jsonb_build_object(
    'serverCursor', server_cursor::text,
    'tables', jsonb_build_object(
      'app_settings', app_settings_rows,
      'tracker_categories', tracker_category_rows,
      'tracker_items', tracker_item_rows,
      'daily_amal_logs', daily_amal_log_rows,
      'dhikr_items', dhikr_item_rows,
      'dhikr_logs', dhikr_log_rows,
      'reading_items', reading_item_rows,
      'prayer_logs', prayer_logs_rows,
      'kaza_trackers', kaza_trackers_rows,
      'kaza_logs', kaza_logs_rows
    )
  );
end;
$$;

comment on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) is
  'Backend Phase 9 full bootstrap restore RPC. Authenticated full restore for app_settings, tracker definitions, daily_amal_logs, dhikr_logs, prayer_logs, and kaza tables; not incremental pull sync.';

revoke all on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) from public;
grant execute on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) to authenticated;
