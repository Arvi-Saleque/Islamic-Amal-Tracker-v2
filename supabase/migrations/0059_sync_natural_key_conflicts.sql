-- App audit 2026-10, Y2: natural-key upserts without a version check.
--
-- Seven tables are upserted on a natural key (same item and day, same prayer
-- and day, same dua, ...) with `on conflict on constraint ... do update set
-- id = excluded.id`. When two phones create "the same" row offline, each with
-- its own id, the second push takes over the first phone's row without any
-- version check (its values win blindly), and a later delete sent with the
-- old id finds nothing and is still reported as accepted.
--
-- This migration:
--   1. checks that the natural-key constraints have the columns assumed below
--      (the whole script stops before changing anything if not);
--   2. adds public.sync_natural_key_twin_id(), which finds an existing row
--      with the same natural key but another id;
--   3. patches the live public.sync_push_v1_phase9h_base: for requests with
--      schemaVersion >= 2 such an operation becomes a conflict with
--      resolutionHint 'natural_key_conflict' and the existing row as
--      serverPayload (its "id" tells the app which row to adopt);
--   4. patches the live public.sync_push_v1 wrapper to accept schemaVersion 2.
--
-- Requests without schemaVersion (all app builds up to 2.0.5+57) keep the old
-- behaviour, so this can run before the app update. App builds that send
-- schemaVersion 2 fall back to the old request if the server says the
-- schemaVersion is unsupported, so the order of rollout does not matter.
--
-- The functions are patched by text replacement of their live definitions,
-- like 0058, because the live definitions differ from older migration files.
-- Re-running the script is a no-op.

begin;

-- 1. Natural-key constraints.
do $$
declare
  expected constant jsonb := jsonb_build_object(
    'daily_amal_logs_user_tracker_item_remote_local_date_key',
      jsonb_build_array('local_date', 'tracker_item_remote_id', 'user_id'),
    -- Despite its name, this one is on dhikr_item_id; the insert stores the
    -- same uuid in dhikr_item_id and dhikr_item_remote_id.
    'dhikr_logs_user_dhikr_item_remote_local_date_key',
      jsonb_build_array('dhikr_item_id', 'local_date', 'user_id'),
    'reading_logs_user_tracker_item_remote_log_date_key',
      jsonb_build_array('log_date', 'tracker_item_remote_id', 'user_id'),
    'prayer_logs_user_date_prayer_key',
      jsonb_build_array('local_date', 'prayer_key', 'user_id'),
    'kaza_trackers_user_prayer_key',
      jsonb_build_array('prayer_name', 'user_id'),
    'kaza_logs_user_prayer_log_date',
      jsonb_build_array('log_date', 'prayer_name', 'user_id'),
    'dua_user_states_user_dua_key',
      jsonb_build_array('dua_id', 'user_id')
  );
  constraint_name text;
  actual jsonb;
begin
  for constraint_name in select jsonb_object_keys(expected) loop
    select to_jsonb(array_agg(a.attname::text order by a.attname::text))
    into actual
    from pg_constraint c
    join pg_namespace n on n.oid = c.connamespace
    join pg_attribute a
      on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
    where n.nspname = 'public'
      and c.conname = constraint_name;

    if actual is distinct from expected -> constraint_name then
      raise exception 'Constraint % has columns %, expected %',
        constraint_name, actual, expected -> constraint_name;
    end if;
  end loop;
end;
$$;

-- 2. Twin lookup. Same value rules as the inserts in the base function.
create or replace function public.sync_natural_key_twin_id(
  p_table_name text,
  p_owner_user_id uuid,
  p_record_id uuid,
  p_payload jsonb
)
returns uuid
language plpgsql
stable
set search_path to 'public'
as $function$
declare
  twin_id uuid;
  item_id uuid;
  day_value date;
  key_value text;
begin
  if p_owner_user_id is null
    or p_record_id is null
    or p_payload is null
    or jsonb_typeof(p_payload) <> 'object' then
    return null;
  end if;

  begin
    if p_table_name = 'daily_amal_logs' then
      item_id := public.sync_phase6_try_uuid(coalesce(
        p_payload->>'tracker_item_remote_id',
        p_payload->>'trackerItemRemoteId',
        p_payload->>'tracker_item_id'
      ));
      day_value := nullif(p_payload->>'local_date', '')::date;
      if item_id is null or day_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.daily_amal_logs r
      where r.user_id = p_owner_user_id
        and r.tracker_item_remote_id = item_id
        and r.local_date = day_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'dhikr_logs' then
      item_id := public.sync_phase6_try_uuid(coalesce(
        p_payload->>'dhikr_item_remote_id',
        p_payload->>'dhikrItemRemoteId',
        p_payload->>'dhikr_item_id'
      ));
      day_value := nullif(
        coalesce(p_payload->>'local_date', p_payload->>'log_date'), ''
      )::date;
      if item_id is null or day_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.dhikr_logs r
      where r.user_id = p_owner_user_id
        and r.dhikr_item_id = item_id
        and r.local_date = day_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'reading_logs' then
      item_id := public.sync_phase6_try_uuid(coalesce(
        p_payload->>'tracker_item_remote_id',
        p_payload->>'trackerItemRemoteId',
        p_payload->>'tracker_item_id'
      ));
      day_value := nullif(
        coalesce(p_payload->>'log_date', p_payload->>'local_date'), ''
      )::date;
      if item_id is null or day_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.reading_logs r
      where r.user_id = p_owner_user_id
        and r.tracker_item_remote_id = item_id
        and r.log_date = day_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'prayer_logs' then
      key_value := nullif(p_payload->>'prayer_key', '');
      day_value := nullif(p_payload->>'local_date', '')::date;
      if key_value is null or day_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.prayer_logs r
      where r.user_id = p_owner_user_id
        and r.prayer_key = key_value
        and r.local_date = day_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'kaza_trackers' then
      key_value := nullif(p_payload->>'prayer_name', '');
      if key_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.kaza_trackers r
      where r.user_id = p_owner_user_id
        and r.prayer_name = key_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'kaza_logs' then
      key_value := nullif(p_payload->>'prayer_name', '');
      day_value := nullif(
        coalesce(p_payload->>'log_date', p_payload->>'local_date'), ''
      )::date;
      if key_value is null or day_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.kaza_logs r
      where r.user_id = p_owner_user_id
        and r.prayer_name = key_value
        and r.log_date = day_value
        and r.id <> p_record_id
      limit 1;

    elsif p_table_name = 'dua_user_states' then
      key_value := nullif(p_payload->>'dua_id', '');
      if key_value is null then
        return null;
      end if;
      select r.id into twin_id
      from public.dua_user_states r
      where r.user_id = p_owner_user_id
        and r.dua_id = key_value
        and r.id <> p_record_id
      limit 1;
    end if;
  exception
    when invalid_datetime_format
      or datetime_field_overflow
      or invalid_text_representation then
      return null;
  end;

  return twin_id;
end;
$function$;

-- Only the push functions (security definer, run as the owner) may call it:
-- through the API it would reveal row ids of other users.
revoke all on function public.sync_natural_key_twin_id(text, uuid, uuid, jsonb)
  from public;
revoke all on function public.sync_natural_key_twin_id(text, uuid, uuid, jsonb)
  from anon, authenticated;

-- 3. Base push function.
do $$
declare
  function_definition text;
  marker constant text := 'natural_key_conflict';
  declare_anchor constant text := '  dhikr_item_remote_id uuid;';
  insert_anchor constant text :=
    '      created_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>''created_at''), public.sync_phase6_try_timestamptz(payload->>''createdAt''), now());';
  nl constant text := chr(10);
  twin_check text;
begin
  select pg_get_functiondef(p.oid)
  into function_definition
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.proname = 'sync_push_v1_phase9h_base'
    and pg_get_function_identity_arguments(p.oid) = 'request jsonb';

  if function_definition is null then
    raise exception 'public.sync_push_v1_phase9h_base(request jsonb) was not found';
  end if;

  if position(marker in function_definition) > 0 then
    return;
  end if;

  if (length(function_definition)
      - length(replace(function_definition, declare_anchor, '')))
      / length(declare_anchor) <> 1 then
    raise exception 'sync_push_v1_phase9h_base declare section changed';
  end if;
  if (length(function_definition)
      - length(replace(function_definition, insert_anchor, '')))
      / length(insert_anchor) <> 1 then
    raise exception 'sync_push_v1_phase9h_base created_at line changed';
  end if;

  twin_check :=
    '      -- A row with the same natural key but another id was made on another' || nl ||
    '      -- phone. Apps that understand it (schemaVersion 2) get a conflict' || nl ||
    '      -- naming that row instead of a silent takeover.' || nl ||
    '      if (case when request_body->>''schemaVersion'' ~ ''^[0-9]+$''' || nl ||
    '            then (request_body->>''schemaVersion'')::integer else 1 end) >= 2 then' || nl ||
    '        natural_key_twin_id := public.sync_natural_key_twin_id(table_name, owner_user_id, record_remote_uuid, payload);' || nl ||
    '        if natural_key_twin_id is not null then' || nl ||
    '          server_state := public.sync_phase6_row_state(table_name, owner_user_id, natural_key_twin_id);' || nl ||
    '          conflicts := conflicts || jsonb_build_array(' || nl ||
    '            jsonb_build_object(' || nl ||
    '              ''operationId'', operation_uuid::text,' || nl ||
    '              ''tableName'', table_name,' || nl ||
    '              ''recordRemoteId'', record_remote_uuid::text,' || nl ||
    '              ''operationType'', operation_type,' || nl ||
    '              ''baseVersion'', base_version,' || nl ||
    '              ''serverVersion'', coalesce((server_state->>''serverVersion'')::integer, 0),' || nl ||
    '              ''localPayload'', payload,' || nl ||
    '              ''serverPayload'', coalesce(server_state->''serverPayloadJson'', ''{}''::jsonb),' || nl ||
    '              ''resolutionHint'', ''natural_key_conflict''' || nl ||
    '            )' || nl ||
    '          );' || nl ||
    '          continue;' || nl ||
    '        end if;' || nl ||
    '      end if;' || nl || nl;

  function_definition := replace(
    function_definition,
    declare_anchor,
    declare_anchor || nl || '  natural_key_twin_id uuid;'
  );
  function_definition := replace(
    function_definition,
    insert_anchor,
    twin_check || insert_anchor
  );
  execute function_definition;
end;
$$;

-- 4. Wrapper: accept schemaVersion 1 and 2.
do $$
declare
  function_definition text;
  old_check constant text :=
    'if request_body ? ''schemaVersion'' and (request_body->>''schemaVersion'')::integer <> 1 then';
  new_check constant text :=
    'if request_body ? ''schemaVersion'' and (request_body->>''schemaVersion'')::integer not in (1, 2) then';
begin
  select pg_get_functiondef(p.oid)
  into function_definition
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.proname = 'sync_push_v1'
    and pg_get_function_identity_arguments(p.oid) = 'jsonb';

  if function_definition is null then
    raise exception 'public.sync_push_v1(jsonb) was not found';
  end if;

  if position(new_check in function_definition) > 0 then
    return;
  end if;

  if position(old_check in function_definition) = 0 then
    raise exception 'sync_push_v1 schemaVersion check changed';
  end if;

  function_definition := replace(function_definition, old_check, new_check);
  execute function_definition;
end;
$$;

commit;

-- Check afterwards (both should be true):
--   select position('natural_key_conflict' in pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure)) > 0;
--   select position('not in (1, 2)' in pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure)) > 0;
