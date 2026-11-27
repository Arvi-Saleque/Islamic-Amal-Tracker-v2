-- Dhikr and reading logs stopped syncing (2026-11-27).
--
-- Since the app started sending the counts of each session (2026-06-17),
-- every dhikr log carries `session_counts_json` and every reading log
-- `session_values_json`. The live push function did not know these fields
-- and refused the whole operation ("unknown_payload_field"), so no dhikr log
-- reached the server after 2026-06-15 and no reading log after 2026-06-08,
-- while the other tables kept syncing.
--
-- This migration:
--   1. adds the two columns (text, as the app sends them);
--   2. patches the live public.sync_push_v1_phase9h_base: accepts the two
--      fields and stores them on insert and update.
-- Pull and restore send whole rows (to_jsonb), so the columns go back to the
-- phones without a change there.
--
-- Phones retry refused operations once a day, so the dhikr and reading logs
-- waiting on them reach the server within a day of this, with no app update.
--
-- The function is patched by text replacement of its live definition, like
-- 0058 and 0059, because the live definition differs from the older
-- migration files. If any expected text is not found exactly once, the whole
-- script stops before changing anything. Re-running it is a no-op.

begin;

-- 1. Columns.
alter table public.dhikr_logs add column if not exists session_counts_json text;
alter table public.reading_logs add column if not exists session_values_json text;

-- 2. Base push function.
do $$
declare
  function_definition text;
  marker constant text := 'session_counts_json';
  nl constant text := chr(10);

  dhikr_allow_old constant text :=
    '''dhikr_item_local_id'', ''dhikrItemLocalId'', ''is_completed''))';
  dhikr_allow_new constant text :=
    '''dhikr_item_local_id'', ''dhikrItemLocalId'', ''is_completed'', ''session_counts_json''))';

  reading_allow_old constant text :=
    '''trackerItemLocalId'', ''reading_item_id''))';
  reading_allow_new constant text :=
    '''trackerItemLocalId'', ''reading_item_id'', ''session_values_json''))';

  dhikr_columns_old constant text :=
    'completed_count, session_count, logged_at, completed_at, note, metadata_json';
  dhikr_columns_new constant text :=
    'completed_count, session_count, logged_at, completed_at, note, metadata_json, session_counts_json';

  dhikr_upsert_old constant text :=
    nl || '        )' || nl ||
    '        on conflict on constraint dhikr_logs_user_dhikr_item_remote_local_date_key do update set ';
  dhikr_upsert_new constant text :=
    ',' || nl || '          payload->>''session_counts_json''' ||
    nl || '        )' || nl ||
    '        on conflict on constraint dhikr_logs_user_dhikr_item_remote_local_date_key do update set session_counts_json = excluded.session_counts_json, ';

  reading_columns_old constant text :=
    'logged_at, completed_at, reading_type, source_name, start_reference, end_reference';
  reading_columns_new constant text :=
    'logged_at, completed_at, reading_type, source_name, start_reference, end_reference, session_values_json';

  reading_upsert_old constant text :=
    nl || '        )' || nl ||
    '        on conflict on constraint reading_logs_user_tracker_item_remote_log_date_key do update set ';
  reading_upsert_new constant text :=
    ',' || nl || '          payload->>''session_values_json''' ||
    nl || '        )' || nl ||
    '        on conflict on constraint reading_logs_user_tracker_item_remote_log_date_key do update set session_values_json = excluded.session_values_json, ';

  anchors text[] := array[
    dhikr_allow_old, reading_allow_old,
    dhikr_columns_old, dhikr_upsert_old,
    reading_columns_old, reading_upsert_old
  ];
  anchor text;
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

  -- Already patched.
  if position(marker in function_definition) > 0 then
    return;
  end if;

  -- Every piece of text replaced below must be there exactly once.
  foreach anchor in array anchors loop
    if (length(function_definition)
        - length(replace(function_definition, anchor, '')))
        / length(anchor) <> 1 then
      raise exception 'sync_push_v1_phase9h_base changed; text not found once: %', anchor;
    end if;
  end loop;

  function_definition := replace(function_definition, dhikr_allow_old, dhikr_allow_new);
  function_definition := replace(function_definition, reading_allow_old, reading_allow_new);
  function_definition := replace(function_definition, dhikr_columns_old, dhikr_columns_new);
  function_definition := replace(function_definition, dhikr_upsert_old, dhikr_upsert_new);
  function_definition := replace(function_definition, reading_columns_old, reading_columns_new);
  function_definition := replace(function_definition, reading_upsert_old, reading_upsert_new);

  execute function_definition;
end;
$$;

commit;

-- Check afterwards (should be true):
--   select position('session_counts_json' in pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure)) > 0
--      and position('session_values_json' in pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure)) > 0;
--
-- A day later, dhikr and reading logs should be arriving again:
--   select 'dhikr_logs' t, count(distinct user_id) users_1d, max(updated_at) from public.dhikr_logs where updated_at > now() - interval '1 day'
--   union all
--   select 'reading_logs', count(distinct user_id), max(updated_at) from public.reading_logs where updated_at > now() - interval '1 day';
