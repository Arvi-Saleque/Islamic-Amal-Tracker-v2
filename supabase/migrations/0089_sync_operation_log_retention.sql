-- Migration 0089: keep only the last 3 days of sync_operation_log.
--
-- Why: the log is an idempotency ledger. Each pushed operation leaves its
-- operation_id here, so a phone that sends the same operation again (the
-- answer was lost) is told "accepted" instead of having it applied twice.
-- 0035 wrote a 90-day cleanup function, but nothing ever ran it, and every
-- dhikr tap of older app builds is its own operation (about 60,000 rows a
-- day in December 2026), so the table became 407 MB of the 549 MB database.
--
-- Safe window: a phone resends an operation within minutes or hours. An
-- operation resent after its row is gone is checked by version like any
-- other: it becomes a normal conflict that the app already resolves. The
-- only data that loses history: the challenge admin pages read device ids
-- from this log (0082-0084); after this they see the last 3 days only. Run
-- 0090 (Amal Challenge 1 archive) before the first trim, so that week's
-- device and push details are saved first.
--
-- What changes:
--   trim_sync_operation_log(keep_days, batch): deletes at most `batch` rows
--     older than `keep_days` days, oldest first, and returns how many. A
--     small batch keeps each delete short beside the live pushes (they only
--     insert new rows and read by operation_id, so they never wait on it).
--   An hourly pg_cron job (minute 17) that calls it, when pg_cron is on.
--     With pg_cron off nothing is scheduled; turn it on (Dashboard ->
--     Integrations -> Cron) and run this file again.
--
-- Not changed: the table, its columns and indexes, sync_push_v1 and every
-- other sync function. Deleting rows does not shrink the disk by itself:
-- run VACUUM FULL public.sync_operation_log once afterwards, on its own.
-- Safe to run again.

begin;

create or replace function public.trim_sync_operation_log(
  p_keep_days integer default 3,
  p_batch integer default 20000
)
returns integer
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_deleted integer;
begin
  if p_keep_days is null or p_keep_days < 2 then
    raise exception 'keep at least 2 days' using errcode = '22023';
  end if;
  if p_batch is null or p_batch < 1 or p_batch > 100000 then
    raise exception 'batch must be between 1 and 100000' using errcode = '22023';
  end if;

  delete from public.sync_operation_log s
  where s.operation_id in (
    select l.operation_id
    from public.sync_operation_log l
    where l.processed_at < now() - make_interval(days => p_keep_days)
    order by l.processed_at
    limit p_batch
  );

  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;

comment on function public.trim_sync_operation_log(integer, integer) is
  'Deletes up to p_batch sync_operation_log rows older than p_keep_days days (oldest first). Returns the count.';

revoke all on function public.trim_sync_operation_log(integer, integer)
  from public, anon, authenticated;

commit;

-- Hourly trim when pg_cron is on. Re-running replaces the job.
do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule(j.jobid)
    from cron.job j
    where j.jobname = 'trim-sync-operation-log';
    perform cron.schedule('trim-sync-operation-log', '17 * * * *',
      'select public.trim_sync_operation_log(3, 20000)');
  else
    raise notice 'pg_cron is off: trim_sync_operation_log() is not scheduled';
  end if;
end $$;

-- Check (read only):
-- select to_regprocedure('public.trim_sync_operation_log(integer,integer)') is not null as fn_ok,
--   not has_function_privilege('authenticated', 'public.trim_sync_operation_log(integer,integer)', 'execute') as not_for_users,
--   (select count(*) from pg_extension where extname = 'pg_cron') as pg_cron_on;
-- With pg_cron on: select jobname, schedule, command from cron.job;
