-- Migration 0090: archive Amal Challenge 1 and drop its raw report log.
--
-- The owner, 2026-12-19: challenge 1 (niyamah_2026_12) is over; data that
-- only exists for its admin stats can go, keeping a summary.
--
-- What changes:
--   challenge_archives: one row per archived challenge, read by nobody but
--     the service role:
--       overview     the full admin_challenge_overview() result as it is
--                    now (every person's totals, days, report counts, late
--                    raises, cuts, devices, reviews, the day table);
--       people       pid -> admin_challenge_person() result without its
--                    raw lists ('reports', 'logs', 'pushes'), plus
--                    report_count and push_count;
--       report_rows  how many challenge_report_log rows were deleted;
--       report_log_since / report_log_until  their time span.
--   challenge_report_log: the rows of niyamah_2026_12 are deleted (about
--     12 MB). New reports, if any, are still logged.
--
-- Kept, because users see them: challenges, challenge_participants,
-- challenge_handles, challenge_days (leaderboard, own record page), and
-- challenge_admin_reviews. dhikr_logs and tracker_items are untouched.
--
-- Run this BEFORE the first trim of 0089: the overview and person
-- results read device ids and pushes from sync_operation_log.
-- After it, the live admin page shows challenge 1 without report and push
-- details; the archive row keeps them.
-- One transaction: if anything fails, nothing is saved or deleted.
-- Safe to run again (an existing archive row is kept, nothing more is
-- deleted unless new reports came in after it).

begin;

set local statement_timeout = '15min';

do $$
declare
  v_ch public.challenges%rowtype;
begin
  select * into v_ch from public.challenges where id = 'niyamah_2026_12';
  if not found then
    raise exception '0090: challenge niyamah_2026_12 not found';
  end if;
  if v_ch.starts_on + v_ch.days - 1 >= (now() at time zone 'Asia/Dhaka')::date then
    raise exception '0090: challenge niyamah_2026_12 has not ended yet';
  end if;
  if to_regprocedure('public.admin_challenge_overview(text)') is null
     or to_regprocedure('public.admin_challenge_person(text,text)') is null
     or to_regprocedure('public.admin_stats_pid(uuid)') is null then
    raise exception '0090 needs 0082 (admin challenge functions) first';
  end if;
end;
$$;

create table if not exists public.challenge_archives (
  challenge_id text primary key references public.challenges(id),
  saved_at timestamptz not null default now(),
  overview jsonb not null,
  people jsonb not null,
  report_rows integer not null,
  report_log_since timestamptz,
  report_log_until timestamptz
);

alter table public.challenge_archives enable row level security;
-- No policies: no direct access through the API.
revoke all on table public.challenge_archives from public, anon, authenticated;
grant select on table public.challenge_archives to service_role;

insert into public.challenge_archives (
  challenge_id, overview, people, report_rows, report_log_since, report_log_until
)
select
  'niyamah_2026_12',
  public.admin_challenge_overview('niyamah_2026_12'),
  coalesce((
    select jsonb_object_agg(x.pid,
      (x.person - 'reports' - 'logs' - 'pushes')
      || jsonb_build_object(
        'report_count', coalesce(jsonb_array_length(x.person -> 'reports'), 0),
        'push_count', coalesce(jsonb_array_length(x.person -> 'pushes'), 0)))
    from (
      select pp.pid, public.admin_challenge_person('niyamah_2026_12', pp.pid) as person
      from (
        select public.admin_stats_pid(p.user_id) as pid
        from public.challenge_participants p
        where p.challenge_id = 'niyamah_2026_12'
      ) pp
    ) x
  ), '{}'::jsonb),
  (select count(*) from public.challenge_report_log where challenge_id = 'niyamah_2026_12'),
  (select min(received_at) from public.challenge_report_log where challenge_id = 'niyamah_2026_12'),
  (select max(received_at) from public.challenge_report_log where challenge_id = 'niyamah_2026_12')
on conflict (challenge_id) do nothing;

-- Delete only what the archive covers.
delete from public.challenge_report_log r
using public.challenge_archives a
where a.challenge_id = 'niyamah_2026_12'
  and r.challenge_id = a.challenge_id
  and r.received_at <= a.report_log_until;

commit;

-- Check (read only):
-- select challenge_id, saved_at, report_rows,
--   jsonb_array_length(overview -> 'people') as people_in_overview,
--   (select count(*) from jsonb_object_keys(people)) as people_saved,
--   pg_size_pretty(pg_column_size(overview)::bigint + pg_column_size(people)) as archive_size,
--   (select count(*) from public.challenge_report_log where challenge_id = 'niyamah_2026_12') as report_rows_left
-- from public.challenge_archives;
