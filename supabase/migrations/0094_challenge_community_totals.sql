-- Migration 0094: Amal Challenge 2's "সম্মিলিত অর্জন" card (the owner,
-- 2026-12-25): everyone's totals in one read.
--
-- challenge_community_totals(challenge_id) returns one row: the number of
-- participants and, over the counted days, the sum of Durood, Istighfar,
-- Quran minutes read, Quran minutes listened and full (100/100) days. It
-- reads challenge_days.counts, which report_challenge_day already cut to
-- the rules (0092), so a typing mistake never counts past a day's max.
-- Both groups together; no row, name, group or day of any one person is
-- returned, and a sister's prayer-or-dua count ('waqt') is not read at all,
-- so nobody's personal exemption shows.
--
-- Cheap on the free plan: one aggregate over one challenge's day rows
-- (participants x 7), no new table, nothing written. The app asks once
-- when the card opens and keeps the answer for a few minutes.
--
-- Signed-in users only, like the board. Participants the owner excluded
-- (0082 excluded_at) are left out. Needs 0076, 0081, 0082, 0092. Nothing is
-- deleted; safe to run again.

begin;

do $$
begin
  if to_regprocedure('public.challenge_first_day(public.challenges)') is null then
    raise exception '0094 needs 0081 first';
  end if;
end;
$$;

create or replace function public.challenge_community_totals(p_challenge_id text)
returns table (
  participants bigint,
  durood bigint,
  istighfar bigint,
  quran_read_minutes bigint,
  quran_listen_minutes bigint,
  complete_days bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  with c as (
    select
      ch.id,
      public.challenge_first_day(ch) as first_day,
      ch.starts_on + ch.days as end_day
    from public.challenges ch
    where ch.id = p_challenge_id
      and (select auth.uid()) is not null
  ),
  p as (
    select pp.user_id
    from c
    join public.challenge_participants pp on pp.challenge_id = c.id
    where pp.excluded_at is null
  ),
  d as (
    select dd.counts, dd.complete
    from c
    join public.challenge_days dd on dd.challenge_id = c.id
    join p on p.user_id = dd.user_id
    where dd.day >= c.first_day and dd.day < c.end_day
  )
  select
    (select count(*) from p)::bigint,
    coalesce(sum(case when jsonb_typeof(d.counts -> 'durood_shareef') = 'number'
      then (d.counts ->> 'durood_shareef')::numeric end), 0)::bigint,
    coalesce(sum(case when jsonb_typeof(d.counts -> 'astaghfirullah') = 'number'
      then (d.counts ->> 'astaghfirullah')::numeric end), 0)::bigint,
    coalesce(sum(case when jsonb_typeof(d.counts -> 'quran') = 'number'
      then (d.counts ->> 'quran')::numeric end), 0)::bigint,
    coalesce(sum(case when jsonb_typeof(d.counts -> 'quran_listen') = 'number'
      then (d.counts ->> 'quran_listen')::numeric end), 0)::bigint,
    count(*) filter (where d.complete)::bigint
  from d
  where exists (select 1 from c);
$$;

revoke all on function public.challenge_community_totals(text) from public, anon;
grant execute on function public.challenge_community_totals(text) to authenticated;

commit;
