-- Amal challenge leaderboard for 100+ people (the owner, 2026-12-07): the
-- app loads it a page at a time, searches names, filters people who have
-- missed no day, shows the rows around the caller and a summary card.
--
--   challenge_leaderboard_page(challenge_id, offset, limit, search, no_miss)
--     -> rows in board order (rank stays the rank among everyone)
--   challenge_leaderboard_around_me(challenge_id, radius)
--     -> the caller's row and [radius] rows above and below
--   challenge_leaderboard_summary(challenge_id)
--     -> people, people who missed no day, everyone's total
--
-- Each row also has day_flags: one character per challenge day, '1' when
-- that day is complete, else '0'. Only names and numbers leave the server.
-- "Missed no day": every day before today (Asia/Dhaka) is complete.
-- 0076's challenge_leaderboard stays for older builds.

begin;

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
      id,
      starts_on,
      days,
      least(days, greatest(0, ((now() at time zone 'Asia/Dhaka')::date - starts_on)))::int as past_days
    from public.challenges
    where id = p_challenge_id
  ),
  board as (
    select
      p.user_id,
      h.handle,
      count(d.day) filter (where d.complete) as days_complete,
      count(d.day) filter (
        where d.complete and d.day < c.starts_on + c.past_days
      ) as past_complete,
      coalesce(sum(d.total), 0)::bigint as total,
      (
        select string_agg(
          case when exists (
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
    where auth.uid() is not null
    group by p.challenge_id, p.user_id, h.handle, c.starts_on, c.days, c.past_days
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

create or replace function public.challenge_leaderboard_page(
  p_challenge_id text,
  p_offset int default 0,
  p_limit int default 50,
  p_search text default null,
  p_no_miss boolean default false
)
returns table (
  place bigint,
  rank bigint,
  handle text,
  days_complete bigint,
  total bigint,
  day_flags text,
  is_me boolean
)
language sql
stable
security definer
set search_path to 'public'
as $$
  select b.place, b.rank, b.handle, b.days_complete, b.total, b.day_flags, b.is_me
  from public.challenge_board_rows(p_challenge_id) b
  where (not coalesce(p_no_miss, false) or b.no_miss)
    and (
      nullif(btrim(coalesce(p_search, '')), '') is null
      or strpos(lower(b.handle), lower(btrim(left(p_search, 40)))) > 0
    )
  order by b.place
  offset greatest(coalesce(p_offset, 0), 0)
  limit least(greatest(coalesce(p_limit, 50), 1), 100);
$$;

-- The caller's row and [p_radius] (0-5) rows on each side, with the rank the
-- caller would have if their next day were complete too (null when every
-- day is complete already).
create or replace function public.challenge_leaderboard_around_me(
  p_challenge_id text,
  p_radius int default 1
)
returns table (
  place bigint,
  rank bigint,
  handle text,
  days_complete bigint,
  total bigint,
  day_flags text,
  is_me boolean,
  rank_with_one_more_day bigint
)
language sql
stable
security definer
set search_path to 'public'
as $$
  with b as (
    select * from public.challenge_board_rows(p_challenge_id)
  ),
  me as (
    select * from b where is_me
  )
  select
    b.place, b.rank, b.handle, b.days_complete, b.total, b.day_flags, b.is_me,
    case
      when not b.is_me or strpos(b.day_flags, '0') = 0 then null
      else 1 + (
        select count(*) from b o
        where not o.is_me
          and (o.days_complete > b.days_complete + 1
            or (o.days_complete = b.days_complete + 1 and o.total > b.total))
      )
    end
  from b, me
  where b.place between me.place - least(greatest(coalesce(p_radius, 1), 0), 5)
                    and me.place + least(greatest(coalesce(p_radius, 1), 0), 5)
  order by b.place;
$$;

create or replace function public.challenge_leaderboard_summary(p_challenge_id text)
returns table (
  people bigint,
  no_miss_people bigint,
  total bigint
)
language sql
stable
security definer
set search_path to 'public'
as $$
  select
    count(*),
    count(*) filter (where no_miss),
    coalesce(sum(total), 0)::bigint
  from public.challenge_board_rows(p_challenge_id);
$$;

revoke all on function public.challenge_board_rows(text) from public, anon, authenticated;
revoke all on function public.challenge_leaderboard_page(text, int, int, text, boolean) from public, anon;
revoke all on function public.challenge_leaderboard_around_me(text, int) from public, anon;
revoke all on function public.challenge_leaderboard_summary(text) from public, anon;
grant execute on function public.challenge_leaderboard_page(text, int, int, text, boolean) to authenticated;
grant execute on function public.challenge_leaderboard_around_me(text, int) to authenticated;
grant execute on function public.challenge_leaderboard_summary(text) to authenticated;

commit;
