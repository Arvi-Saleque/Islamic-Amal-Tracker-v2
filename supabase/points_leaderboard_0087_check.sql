-- points_leaderboard_0087_check.sql
--
-- Read-only check after migration 0087 (brothers' and sisters' points
-- leaderboard). Run it in the SQL Editor; every column should be true.
-- Changes nothing.

select
  to_regclass('public.points_config') is not null as config_table,
  to_regclass('public.points_title_keys') is not null as title_keys_table,
  to_regclass('public.points_participants') is not null as participants_table,
  to_regclass('public.points_days') is not null as days_table,
  (select count(*) = 1 from public.points_config) as one_config_row,
  (select count(*) >= 199 from public.points_title_keys) as title_keys_loaded,
  (select relrowsecurity from pg_class where oid = 'public.points_participants'::regclass) as participants_rls_on,
  (select relrowsecurity from pg_class where oid = 'public.points_days'::regclass) as days_rls_on,
  not has_table_privilege('authenticated', 'public.points_participants', 'insert') as participants_no_insert,
  not has_table_privilege('authenticated', 'public.points_days', 'update') as days_no_update,
  not has_table_privilege('anon', 'public.points_days', 'select') as days_not_anon,
  has_function_privilege('authenticated', 'public.points_status(text)', 'execute') as status_ok,
  has_function_privilege('authenticated', 'public.points_join(text, text)', 'execute') as join_ok,
  has_function_privilege('authenticated', 'public.points_set_mode(text)', 'execute') as set_mode_ok,
  has_function_privilege('authenticated', 'public.points_leave()', 'execute') as leave_ok,
  has_function_privilege('authenticated', 'public.points_refresh_me()', 'execute') as refresh_me_ok,
  has_function_privilege('authenticated', 'public.points_board_page(text, date, date, int, int)', 'execute') as board_page_ok,
  has_function_privilege('authenticated', 'public.points_board_summary(text, date, date)', 'execute') as board_summary_ok,
  has_function_privilege('authenticated', 'public.points_my_days(date, date)', 'execute') as my_days_ok,
  not has_function_privilege('anon', 'public.points_board_page(text, date, date, int, int)', 'execute') as board_not_anon,
  not has_function_privilege('authenticated', 'public.points_refresh_user(uuid, date, date)', 'execute') as refresh_user_locked,
  not has_function_privilege('authenticated', 'public.points_board_rows(uuid, text, date, date)', 'execute') as board_rows_locked,
  not has_function_privilege('authenticated', 'public.points_collect_day(uuid, date, text, timestamptz, timestamptz)', 'execute') as collect_locked,
  not has_function_privilege('authenticated', 'public.points_refresh_recent()', 'execute') as refresh_recent_locked;

-- Optional: is the 15-minute refresh scheduled? (needs the pg_cron
-- extension; without it others' totals update only when each person opens
-- the app.)
-- select jobname, schedule from cron.job where jobname = 'points-refresh';
