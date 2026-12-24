-- amal_challenge_2_0092_check.sql
--
-- Read-only check after migration 0092 (Amal Challenge 2: brothers' and
-- sisters' rules with points). Run it in the SQL Editor; every column
-- should be true. Changes nothing.

select
  exists (select 1 from public.challenges where id = 'amal2_2026_12'
          and starts_on = date '2026-12-27' and days = 7) as challenge_row,
  (select rules -> 'groups' ? 'brother' and rules -> 'groups' ? 'sister'
     from public.challenges where id = 'amal2_2026_12') as both_groups,
  (select (select sum((e.value ->> 'points')::int) from jsonb_each(rules -> 'groups' -> 'brother') e) = 100
     from public.challenges where id = 'amal2_2026_12') as brother_100,
  (select (select sum((e.value ->> 'points')::int) from jsonb_each(rules -> 'groups' -> 'sister') e) = 100
     from public.challenges where id = 'amal2_2026_12') as sister_100,
  (select not rules ? 'groups' from public.challenges where id = 'niyamah_2026_12') as challenge_1_same,
  exists (select 1 from information_schema.columns where table_schema = 'public'
          and table_name = 'challenge_participants' and column_name = 'grp') as grp_column,
  has_function_privilege('authenticated', 'public.join_challenge(text, text)', 'execute') as join_ok,
  has_function_privilege('authenticated', 'public.join_challenge(text)', 'execute') as old_join_ok,
  has_function_privilege('authenticated', 'public.report_challenge_day(text, date, jsonb, boolean)', 'execute') as report_ok,
  not has_function_privilege('anon', 'public.join_challenge(text, text)', 'execute') as join_not_anon,
  not has_function_privilege('authenticated', 'public.challenge_points(jsonb, jsonb)', 'execute') as points_locked,
  not has_function_privilege('authenticated', 'public.challenge_board_rows(text)', 'execute') as board_rows_locked,
  (select total = 100 and complete from public.challenge_points(
     (select rules -> 'groups' -> 'sister' from public.challenges where id = 'amal2_2026_12'),
     '{"astaghfirullah":500,"durood_shareef":500,"three_quls":6,"allahumma_ajirni":14,"bismillahilladhi":6,"hasbiyallahu":14,"miswak":5,"waqt":5,"quran_listen":10}'::jsonb)) as sister_full_day_100;

-- Database health before the challenge (the free plan's 500 MB):
-- select pg_size_pretty(pg_database_size(current_database()));
-- select jobname, schedule, active from cron.job;  -- 0089's trim should be listed
