-- Amal challenge: the server keeps the counting rules (the owner, 2026-12-11).
--
-- Found on 12-10/11: the phone counted every card whose NAME matched a
-- challenge dhikr, so an extra "তিন কুল" card gave 18 instead of 6, and a
-- raised card count or an extra time gave more than 20 + 20. Week 1 starts
-- again on 12 Dec for 5 days (12-16 Dec); 10-11 Dec are kept in the
-- database but no longer shown or counted anywhere.
--
-- What changes:
--   challenges.counts_from: the first day that counts (12 Dec). starts_on
--     stays 10 Dec and days stays 7, so builds up to 4110 (which think the
--     week is 10-16 Dec) still send their days and see their day bars in
--     the right place; days before counts_from show '0'.
--   challenges.rules: per dhikr key {"target": day target, "max": most a
--     day counts}. Keys not in rules are dropped; counts above max are cut;
--     "complete" is worked out here (every key at its target), not taken
--     from the phone.
--       three_quls 6, allahumma_ajirni 14, bismillahilladhi 6,
--       hasbiyallahu 14 (target = max: 20 morning + 20 evening = 40)
--       astaghfirullah, durood_shareef: target 100, max 10,000 a day
--   report_challenge_day: drops days before counts_from without an error
--     (old builds send 10-11 Dec), applies the rules.
--   Leaderboard (pages, around me, summary, and 0076's old one): only days
--     counts_from .. starts_on + days - 1 (also fixes the 7-8 Dec tester
--     rows). "No day missed" counts from counts_from.
--   Saved days from counts_from on are re-cut with the rules once (none
--   yet when this runs before 12 Dec; safe to run again).
-- Nothing is deleted.

begin;

alter table public.challenges
  add column if not exists counts_from date,
  add column if not exists rules jsonb;

update public.challenges
set counts_from = date '2026-12-12',
    rules = jsonb_build_object(
      'astaghfirullah',   jsonb_build_object('target', 100, 'max', 10000),
      'durood_shareef',   jsonb_build_object('target', 100, 'max', 10000),
      'three_quls',       jsonb_build_object('target', 6,   'max', 6),
      'allahumma_ajirni', jsonb_build_object('target', 14,  'max', 14),
      'bismillahilladhi', jsonb_build_object('target', 6,   'max', 6),
      'hasbiyallahu',     jsonb_build_object('target', 14,  'max', 14)
    )
where id = 'niyamah_2026_12';

-- The first day that counts.
create or replace function public.challenge_first_day(c public.challenges)
returns date
language sql
immutable
as $$
  select greatest(c.starts_on, coalesce(c.counts_from, c.starts_on));
$$;

-- {key: count} cut to [p_rules] (unknown keys dropped, 0..max), the total,
-- and whether every rule key reached its target. With no rules: the counts
-- as sent (0..100000 each), complete = null (caller decides).
create or replace function public.challenge_apply_rules(p_rules jsonb, p_counts jsonb)
returns table (counts jsonb, total bigint, complete boolean)
language plpgsql
immutable
as $$
declare
  v_counts jsonb := '{}'::jsonb;
  v_total bigint := 0;
  v_complete boolean := true;
  v_key text;
  v_value jsonb;
  v_count int;
  v_rule jsonb;
begin
  if p_rules is null then
    for v_key, v_value in select key, value from jsonb_each(coalesce(p_counts, '{}'::jsonb)) loop
      if jsonb_typeof(v_value) = 'number' then
        v_count := greatest(0, least(100000, (v_value #>> '{}')::numeric::int));
        v_counts := v_counts || jsonb_build_object(v_key, v_count);
        v_total := v_total + v_count;
      end if;
    end loop;
    return query select v_counts, v_total, null::boolean;
    return;
  end if;
  for v_key, v_rule in select key, value from jsonb_each(p_rules) loop
    v_value := p_counts -> v_key;
    v_count := case
      when v_value is not null and jsonb_typeof(v_value) = 'number'
        then greatest(0, least((v_rule ->> 'max')::int, (v_value #>> '{}')::numeric::int))
      else 0
    end;
    v_counts := v_counts || jsonb_build_object(v_key, v_count);
    v_total := v_total + v_count;
    if v_count < (v_rule ->> 'target')::int then
      v_complete := false;
    end if;
  end loop;
  return query select v_counts, v_total, v_complete;
end;
$$;

create or replace function public.report_challenge_day(
  p_challenge_id text,
  p_day date,
  p_counts jsonb,
  p_complete boolean
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
  v_challenge public.challenges%rowtype;
  v_key text;
  v_value jsonb;
  v_ruled record;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.challenge_participants
    where challenge_id = p_challenge_id and user_id = v_user
  ) then
    raise exception 'not joined' using errcode = '22023';
  end if;
  if p_day is null
     or p_day < v_challenge.starts_on
     or p_day > v_challenge.starts_on + v_challenge.days - 1
     or p_day > current_date + 1 then
    raise exception 'day out of range' using errcode = '22023';
  end if;
  -- A day before the counted days (old builds send 10-11 Dec): ignored.
  if p_day < public.challenge_first_day(v_challenge) then
    return;
  end if;
  if p_counts is null or jsonb_typeof(p_counts) <> 'object' then
    raise exception 'counts must be an object' using errcode = '22023';
  end if;
  if (select count(*) from jsonb_object_keys(p_counts)) > 20 then
    raise exception 'too many counts' using errcode = '22023';
  end if;
  for v_key, v_value in select key, value from jsonb_each(p_counts) loop
    if jsonb_typeof(v_value) <> 'number' or char_length(v_key) > 40 then
      raise exception 'bad count' using errcode = '22023';
    end if;
  end loop;

  select * into v_ruled from public.challenge_apply_rules(v_challenge.rules, p_counts);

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
set search_path to 'public'
as $$
  with c as (
    select
      ch.id,
      ch.starts_on,
      ch.days,
      public.challenge_first_day(ch) as first_day,
      -- Counted days before today (Asia/Dhaka).
      greatest(0, least(
        ch.starts_on + ch.days,
        (now() at time zone 'Asia/Dhaka')::date
      ) - public.challenge_first_day(ch))::int as past_days
    from public.challenges ch
    where ch.id = p_challenge_id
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
      -- One character per day from starts_on (old builds expect 7); days
      -- before first_day are '0'.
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
    where auth.uid() is not null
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
    user_id = auth.uid() as is_me
  from board;
$$;

-- 0076's top-50 board (builds before 4105): same days.
create or replace function public.challenge_leaderboard(
  p_challenge_id text,
  p_limit int default 50
)
returns table (
  rank bigint,
  handle text,
  days_complete bigint,
  total bigint,
  is_me boolean
)
language sql
stable
security definer
set search_path to 'public'
as $$
  select b.rank, b.handle, b.days_complete, b.total, b.is_me
  from public.challenge_board_rows(p_challenge_id) b
  where b.place <= least(greatest(coalesce(p_limit, 50), 1), 200) or b.is_me
  order by b.place;
$$;

revoke all on function public.challenge_first_day(public.challenges) from public, anon, authenticated;
revoke all on function public.challenge_apply_rules(jsonb, jsonb) from public, anon, authenticated;
revoke all on function public.challenge_board_rows(text) from public, anon, authenticated;

-- Re-cut saved counted days with the rules (none before 12 Dec).
update public.challenge_days d
set (counts, total, complete) = (
  select r.counts, r.total, coalesce(r.complete, d.complete)
  from public.challenges ch
  cross join lateral public.challenge_apply_rules(ch.rules, d.counts) r
  where ch.id = d.challenge_id
)
where exists (
  select 1 from public.challenges ch
  where ch.id = d.challenge_id
    and ch.rules is not null
    and d.day >= public.challenge_first_day(ch)
);

commit;

select id, starts_on, days, counts_from, rules from public.challenges
where id = 'niyamah_2026_12';
