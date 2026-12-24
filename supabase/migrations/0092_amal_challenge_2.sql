-- Migration 0092: Amal Challenge 2 (27 Dec 2026 - 2 Jan 2027), brothers'
-- and sisters' rules with points (the owner, 2026-12-24).
--
-- Challenge 2 counts prayers, Quran minutes and miswak beside the dhikr of
-- challenge 1, with different amal for brothers and sisters and 100 points
-- a day. Everything else stays as 0076-0084 built it: the phone sends one
-- day's counts with report_challenge_day, the server cuts them to the
-- rules, keeps one row per person and day in challenge_days (upserted, so
-- sending the same day again never adds anything), and the board reads
-- those rows. No new table.
--
-- What changes:
--   challenge_participants.grp: 'brother' or 'sister', set when the person
--     joins a challenge that has groups. Only the person can read it (the
--     table's own policy). Can change until the challenge's first day.
--   challenges row 'amal2_2026_12': starts 27 Dec, 7 days. rules =
--     {"groups": {"brother": {...}, "sister": {...}}}; each key
--     {"target", "max", "points"} and optionally {"alt_key", "alt_target",
--     "alt_max"} (sisters' Quran: 5 minutes read OR 10 minutes listened).
--     A key's points are points * min(count, target) / target (partial
--     points, capped at the target; with an alt key the better of the
--     two). challenge_days.total holds the day's points (whole points,
--     rounded down) and complete = every key at its target, i.e. 100.
--   challenge_points(rules, counts): the points version of 0081's
--     challenge_apply_rules (which stays for challenge 1).
--   join_challenge(challenge_id, group): the old one-argument function
--     stays for challenge 1 and old builds; a challenge with groups needs
--     this one.
--   report_challenge_day: 0082's body; for a challenge with groups it uses
--     the person's group's rules and challenge_points. Challenge 1 is
--     handled exactly as before.
--   challenge_board_rows: 0082's body; for a challenge with groups only the
--     caller's own group is listed (a brother never sees the sisters'
--     board and the other way round). Order stays complete days, then
--     total (= points). The page / around-me / summary functions of 0078
--     read it, so they need no change.
--
-- New functions use set search_path = '' and name every object in full
-- (the Supabase guidance); the replaced ones do too now.
-- Privacy: a sister's report holds one 'waqt' count (prayed OR the dua and
-- dhikr of that prayer time), never which of the two.
-- Needs 0076, 0078, 0081, 0082. Nothing is deleted; safe to run again.

begin;

do $$
begin
  if to_regprocedure('public.challenge_apply_rules(jsonb,jsonb)') is null
     or to_regprocedure('public.challenge_request_client()') is null then
    raise exception '0092 needs 0081 and 0082 first';
  end if;
end;
$$;

alter table public.challenge_participants
  add column if not exists grp text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'challenge_participants_grp_check'
      and conrelid = 'public.challenge_participants'::regclass
  ) then
    alter table public.challenge_participants
      add constraint challenge_participants_grp_check
      check (grp is null or grp in ('brother', 'sister'));
  end if;
end;
$$;

-- The rules. Common to both (60): Istighfar 500 and Durood 500 (15 each,
-- counting on past the target up to 10,000 against typing mistakes), the
-- four morning and evening dhikr (5 each), miswak at the five prayers (10).
-- Brothers (40): the five fard prayers (15), in jamaat in at least three
-- (15), five minutes of Quran (10). Sisters (40): each prayer time prayed
-- or spent in ten minutes of her own dua and dhikr (25), Quran five
-- minutes read or ten minutes listened (15).
insert into public.challenges (id, starts_on, days, counts_from, rules)
values (
  'amal2_2026_12',
  date '2026-12-27',
  7,
  date '2026-12-27',
  jsonb_build_object('groups', jsonb_build_object(
    'brother', jsonb_build_object(
      'astaghfirullah',   jsonb_build_object('target', 500, 'max', 10000, 'points', 15),
      'durood_shareef',   jsonb_build_object('target', 500, 'max', 10000, 'points', 15),
      'three_quls',       jsonb_build_object('target', 6,   'max', 6,     'points', 5),
      'allahumma_ajirni', jsonb_build_object('target', 14,  'max', 14,    'points', 5),
      'bismillahilladhi', jsonb_build_object('target', 6,   'max', 6,     'points', 5),
      'hasbiyallahu',     jsonb_build_object('target', 14,  'max', 14,    'points', 5),
      'miswak',           jsonb_build_object('target', 5,   'max', 5,     'points', 10),
      'fard',             jsonb_build_object('target', 5,   'max', 5,     'points', 15),
      'jamaat',           jsonb_build_object('target', 3,   'max', 5,     'points', 15),
      'quran',            jsonb_build_object('target', 5,   'max', 600,   'points', 10)
    ),
    'sister', jsonb_build_object(
      'astaghfirullah',   jsonb_build_object('target', 500, 'max', 10000, 'points', 15),
      'durood_shareef',   jsonb_build_object('target', 500, 'max', 10000, 'points', 15),
      'three_quls',       jsonb_build_object('target', 6,   'max', 6,     'points', 5),
      'allahumma_ajirni', jsonb_build_object('target', 14,  'max', 14,    'points', 5),
      'bismillahilladhi', jsonb_build_object('target', 6,   'max', 6,     'points', 5),
      'hasbiyallahu',     jsonb_build_object('target', 14,  'max', 14,    'points', 5),
      'miswak',           jsonb_build_object('target', 5,   'max', 5,     'points', 10),
      'waqt',             jsonb_build_object('target', 5,   'max', 5,     'points', 25),
      'quran',            jsonb_build_object('target', 5,   'max', 600,   'points', 15,
                                             'alt_key', 'quran_listen',
                                             'alt_target', 10, 'alt_max', 600)
    )
  ))
)
on conflict (id) do update set
  starts_on = excluded.starts_on,
  days = excluded.days,
  counts_from = excluded.counts_from,
  rules = excluded.rules;

-- {key: count} cut to [p_rules] (unknown keys dropped, 0..max), the day's
-- points (whole points, rounded down) and whether every key reached its
-- target.
create or replace function public.challenge_points(p_rules jsonb, p_counts jsonb)
returns table (counts jsonb, total bigint, complete boolean)
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_counts jsonb := '{}'::jsonb;
  v_points numeric := 0;
  v_complete boolean := true;
  v_key text;
  v_rule jsonb;
  v_count int;
  v_alt int;
  v_ratio numeric;
  v_alt_ratio numeric;
  v_alt_key text;
begin
  for v_key, v_rule in select e.key, e.value from jsonb_each(coalesce(p_rules, '{}'::jsonb)) e loop
    v_count := case
      when jsonb_typeof(p_counts -> v_key) = 'number'
        then greatest(0, least((v_rule ->> 'max')::int, (p_counts ->> v_key)::numeric::int))
      else 0
    end;
    v_counts := v_counts || jsonb_build_object(v_key, v_count);
    v_ratio := least(v_count, (v_rule ->> 'target')::int)::numeric
      / greatest((v_rule ->> 'target')::int, 1);
    v_alt_key := v_rule ->> 'alt_key';
    if v_alt_key is not null then
      v_alt := case
        when jsonb_typeof(p_counts -> v_alt_key) = 'number'
          then greatest(0, least((v_rule ->> 'alt_max')::int, (p_counts ->> v_alt_key)::numeric::int))
        else 0
      end;
      v_counts := v_counts || jsonb_build_object(v_alt_key, v_alt);
      v_alt_ratio := least(v_alt, (v_rule ->> 'alt_target')::int)::numeric
        / greatest((v_rule ->> 'alt_target')::int, 1);
      v_ratio := greatest(v_ratio, v_alt_ratio);
    end if;
    v_points := v_points + coalesce((v_rule ->> 'points')::numeric, 0) * v_ratio;
    if v_ratio < 1 then
      v_complete := false;
    end if;
  end loop;
  return query select v_counts, floor(v_points + 0.000001)::bigint, v_complete;
end;
$$;

-- Joins the caller to a challenge with groups, in [p_group] ('brother' or
-- 'sister'). Joining again is fine; the group can change until the
-- challenge's first day (Asia/Dhaka), after that it stays.
create or replace function public.join_challenge(p_challenge_id text, p_group text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_challenge public.challenges%rowtype;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  if p_group is null or p_group not in ('brother', 'sister') then
    raise exception 'bad group' using errcode = '22023';
  end if;
  if not exists (select 1 from public.challenge_handles where user_id = v_user) then
    raise exception 'choose a name first' using errcode = '22023';
  end if;
  insert into public.challenge_participants (challenge_id, user_id, grp)
  values (p_challenge_id, v_user, p_group)
  on conflict (challenge_id, user_id) do update set
    grp = case
      when public.challenge_participants.grp is null
        or (now() at time zone 'Asia/Dhaka')::date < public.challenge_first_day(v_challenge)
        then excluded.grp
      else public.challenge_participants.grp
    end;
end;
$$;

-- 0082's body, plus groups (see the top of this file).
create or replace function public.report_challenge_day(
  p_challenge_id text,
  p_day date,
  p_counts jsonb,
  p_complete boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_challenge public.challenges%rowtype;
  v_grp text;
  v_rules jsonb;
  v_known jsonb;
  v_key text;
  v_value jsonb;
  v_ruled record;
  v_cut jsonb;
  v_dropped jsonb;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  select p.grp into v_grp
  from public.challenge_participants p
  where p.challenge_id = p_challenge_id and p.user_id = v_user;
  if not found then
    raise exception 'not joined' using errcode = '22023';
  end if;
  if p_day is null
     or p_day < v_challenge.starts_on
     or p_day > v_challenge.starts_on + v_challenge.days - 1
     or p_day > current_date + 1 then
    raise exception 'day out of range' using errcode = '22023';
  end if;
  -- A day before the counted days: ignored.
  if p_day < public.challenge_first_day(v_challenge) then
    insert into public.challenge_report_log (
      challenge_id, user_id, day, sent, sent_complete, ignored, client
    ) values (
      p_challenge_id, v_user, p_day,
      case when jsonb_typeof(p_counts) = 'object'
           and (select count(*) from jsonb_object_keys(p_counts)) <= 20
        then p_counts else '{}'::jsonb end,
      p_complete, true, public.challenge_request_client()
    );
    return;
  end if;
  if p_counts is null or jsonb_typeof(p_counts) <> 'object' then
    raise exception 'counts must be an object' using errcode = '22023';
  end if;
  if (select count(*) from jsonb_object_keys(p_counts)) > 20 then
    raise exception 'too many counts' using errcode = '22023';
  end if;
  for v_key, v_value in select e.key, e.value from jsonb_each(p_counts) e loop
    if jsonb_typeof(v_value) <> 'number' or char_length(v_key) > 40 then
      raise exception 'bad count' using errcode = '22023';
    end if;
  end loop;

  if v_challenge.rules ? 'groups' then
    if v_grp is null then
      raise exception 'no group' using errcode = '22023';
    end if;
    v_rules := v_challenge.rules -> 'groups' -> v_grp;
    select * into v_ruled from public.challenge_points(v_rules, p_counts);
    -- Keys a rule reads: its own and its alt key.
    select coalesce(jsonb_object_agg(k.key, true), '{}'::jsonb) into v_known
    from (
      select e.key from jsonb_each(v_rules) e
      union
      select e.value ->> 'alt_key' from jsonb_each(v_rules) e
      where e.value ? 'alt_key'
    ) k;
    select
      coalesce(jsonb_object_agg(e.key, e.value) filter (
        where v_rules ? e.key
          and (e.value #>> '{}')::numeric > (v_rules -> e.key ->> 'max')::numeric
      ), '{}'::jsonb),
      coalesce(jsonb_object_agg(e.key, e.value) filter (
        where not v_known ? e.key
      ), '{}'::jsonb)
    into v_cut, v_dropped
    from jsonb_each(p_counts) e;
  else
    v_rules := v_challenge.rules;
    select * into v_ruled from public.challenge_apply_rules(v_rules, p_counts);
    select
      coalesce(jsonb_object_agg(e.key, e.value) filter (
        where v_rules ? e.key
          and (e.value #>> '{}')::numeric > (v_rules -> e.key ->> 'max')::numeric
      ), '{}'::jsonb),
      coalesce(jsonb_object_agg(e.key, e.value) filter (
        where v_rules is not null and not v_rules ? e.key
      ), '{}'::jsonb)
    into v_cut, v_dropped
    from jsonb_each(p_counts) e;
  end if;

  insert into public.challenge_report_log (
    challenge_id, user_id, day, sent, sent_complete, counted, total,
    complete, cut, dropped, client
  ) values (
    p_challenge_id, v_user, p_day, p_counts, p_complete, v_ruled.counts,
    v_ruled.total, coalesce(v_ruled.complete, p_complete, false), v_cut,
    v_dropped, public.challenge_request_client()
  );

  insert into public.challenge_days as target (
    challenge_id, user_id, day, counts, total, complete, updated_at
  ) values (
    p_challenge_id, v_user, p_day, v_ruled.counts, v_ruled.total,
    coalesce(v_ruled.complete, p_complete, false), now()
  )
  on conflict (challenge_id, user_id, day) do update set
    counts = excluded.counts,
    total = excluded.total,
    complete = excluded.complete,
    updated_at = now();
end;
$$;

-- 0082's body; for a challenge with groups only the caller's group.
create or replace function public.challenge_board_rows(p_challenge_id text)
returns table (
  place bigint,
  rank bigint,
  handle text,
  days_complete bigint,
  total bigint,
  day_flags text,
  no_miss boolean,
  is_me boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  with c as (
    select
      ch.id,
      ch.starts_on,
      ch.days,
      coalesce(ch.rules ? 'groups', false) as grouped,
      public.challenge_first_day(ch) as first_day,
      -- Counted days before today (Asia/Dhaka).
      greatest(0, least(
        ch.starts_on + ch.days,
        (now() at time zone 'Asia/Dhaka')::date
      ) - public.challenge_first_day(ch))::int as past_days
    from public.challenges ch
    where ch.id = p_challenge_id
  ),
  me as (
    select p.grp
    from public.challenge_participants p
    where p.challenge_id = p_challenge_id and p.user_id = (select auth.uid())
  ),
  board as (
    select
      p.user_id,
      h.handle,
      count(d.day) filter (where d.complete) as days_complete,
      count(d.day) filter (
        where d.complete and d.day < c.first_day + c.past_days
      ) as past_complete,
      coalesce(sum(d.total), 0)::bigint as total,
      (
        select string_agg(
          case when c.starts_on + g.i >= c.first_day and exists (
            select 1 from public.challenge_days x
            where x.challenge_id = p.challenge_id
              and x.user_id = p.user_id
              and x.day = c.starts_on + g.i
              and x.complete
          ) then '1' else '0' end,
          '' order by g.i
        )
        from generate_series(0, c.days - 1) as g(i)
      ) as day_flags,
      c.past_days
    from c
    join public.challenge_participants p on p.challenge_id = c.id
    join public.challenge_handles h on h.user_id = p.user_id
    left join public.challenge_days d
      on d.challenge_id = p.challenge_id and d.user_id = p.user_id
     and d.day >= c.first_day
     and d.day < c.starts_on + c.days
    where (select auth.uid()) is not null
      and (p.excluded_at is null or p.user_id = (select auth.uid()))
      and (
        not c.grouped
        or p.grp is not distinct from (select me.grp from me)
      )
    group by p.challenge_id, p.user_id, h.handle, c.starts_on, c.days,
      c.first_day, c.past_days
  )
  select
    row_number() over (order by days_complete desc, total desc, lower(handle)) as place,
    rank() over (order by days_complete desc, total desc) as rank,
    handle,
    days_complete,
    total,
    day_flags,
    past_complete >= past_days as no_miss,
    user_id = (select auth.uid()) as is_me
  from board;
$$;

revoke all on function public.challenge_points(jsonb, jsonb) from public, anon, authenticated;
revoke all on function public.join_challenge(text, text) from public, anon;
grant execute on function public.join_challenge(text, text) to authenticated;
revoke all on function public.report_challenge_day(text, date, jsonb, boolean) from public, anon;
grant execute on function public.report_challenge_day(text, date, jsonb, boolean) to authenticated;
revoke all on function public.challenge_board_rows(text) from public, anon, authenticated;

commit;
