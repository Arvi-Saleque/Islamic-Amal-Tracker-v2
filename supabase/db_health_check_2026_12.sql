-- Database health check before Amal Challenge 2 (27 Dec 2026). READ ONLY:
-- nothing here changes data. Run each query on its own in the Supabase SQL
-- editor and read the rows.
--
-- What to look for (free plan: the database should stay well under 500 MB):
--   database_size        under about 300 MB is comfortable.
--   sync_log_rows        after 0089's hourly trim, roughly 3 days of rows.
--   sync_log_oldest      should be no older than about 3 days.
--   sync_log_size        was 407 MB before 0089; after the trim and one
--                        VACUUM FULL it should be a small part of that.
--   pg_cron_on           1 means the hourly trim can run (0 = it can't).
--   report_log_rows      challenge 1's rows were archived and deleted by
--                        0090; challenge 2's start counting on 27 Dec.
-- If sync_log_oldest is weeks old, the trim is not running: see query 2.

-- Query 1: the numbers, one row each.
select 'database_size' as check_name,
       pg_size_pretty(pg_database_size(current_database())) as value
union all
select 'sync_log_size',
       pg_size_pretty(pg_total_relation_size('public.sync_operation_log'))
union all
select 'sync_log_rows', count(*)::text from public.sync_operation_log
union all
select 'sync_log_oldest', coalesce(min(processed_at)::text, 'none')
from public.sync_operation_log
union all
select 'sync_log_older_than_3_days', count(*)::text
from public.sync_operation_log
where processed_at < now() - interval '3 days'
union all
select 'pg_cron_on', count(*)::text from pg_extension where extname = 'pg_cron'
union all
select 'trim_function_there',
       (to_regprocedure('public.trim_sync_operation_log(integer,integer)')
         is not null)::text
union all
select 'report_log_size',
       pg_size_pretty(pg_total_relation_size('public.challenge_report_log'))
union all
select 'report_log_rows', count(*)::text from public.challenge_report_log
union all
select 'challenge_1_archived',
       (exists (select 1 from public.challenge_archives
                where challenge_id = 'niyamah_2026_12'))::text;

-- Query 2 (only when pg_cron_on is 1): is the hourly trim scheduled, and
-- did its last runs succeed?
-- select jobname, schedule, command, active from cron.job
-- where jobname = 'trim-sync-operation-log';
-- select status, return_message, start_time from cron.job_run_details
-- where jobid = (select jobid from cron.job
--                where jobname = 'trim-sync-operation-log')
-- order by start_time desc limit 5;

-- Query 3: the ten biggest tables.
select c.relname as table_name,
       pg_size_pretty(pg_total_relation_size(c.oid)) as total_size
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relkind = 'r'
order by pg_total_relation_size(c.oid) desc
limit 10;
