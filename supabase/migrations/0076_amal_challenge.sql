-- Amal challenge leaderboard (Niyamah, 8-14 Dec 2026; the owner,
-- 2026-12-06).
--
-- A user joins with a name of their own (not the email) that is unique,
-- case ignored, and kept for later weeks. The app sends each challenge
-- day's dhikr counts; the leaderboard shows rank, name, complete days and
-- the total, never an email or a user id.
--
-- Every write goes through the functions below (they check the caller and
-- the values); the tables only let a user read their own rows.
--   claim_challenge_handle(handle)            -> 'ok' | 'taken' | 'invalid'
--   join_challenge(challenge_id)              -> void
--   report_challenge_day(challenge_id, day, counts, complete) -> void
--   challenge_leaderboard(challenge_id, limit) -> rows
-- The counts come from the phone, so they can be made up; the prizes stay
-- on Facebook (week 1 accepts that).

begin;

create table if not exists public.challenges (
  id text primary key,
  starts_on date not null,
  days int not null check (days between 1 and 60),
  created_at timestamptz not null default now()
);

insert into public.challenges (id, starts_on, days)
values ('niyamah_2026_12', date '2026-12-08', 7)
on conflict (id) do update set starts_on = excluded.starts_on, days = excluded.days;

create table if not exists public.challenge_handles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  handle text not null check (char_length(handle) between 3 and 20),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists challenge_handles_handle_lower_key
  on public.challenge_handles (lower(handle));

create table if not exists public.challenge_participants (
  challenge_id text not null references public.challenges(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (challenge_id, user_id)
);

create table if not exists public.challenge_days (
  challenge_id text not null,
  user_id uuid not null,
  day date not null,
  counts jsonb not null default '{}'::jsonb,
  total int not null default 0 check (total >= 0),
  complete boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (challenge_id, user_id, day),
  foreign key (challenge_id, user_id)
    references public.challenge_participants(challenge_id, user_id)
    on delete cascade
);

alter table public.challenges enable row level security;
alter table public.challenge_handles enable row level security;
alter table public.challenge_participants enable row level security;
alter table public.challenge_days enable row level security;

drop policy if exists "Signed-in users can read challenges" on public.challenges;
create policy "Signed-in users can read challenges"
on public.challenges for select to authenticated using (true);

drop policy if exists "Users read their own challenge handle" on public.challenge_handles;
create policy "Users read their own challenge handle"
on public.challenge_handles for select to authenticated using (user_id = auth.uid());

drop policy if exists "Users read their own challenge joins" on public.challenge_participants;
create policy "Users read their own challenge joins"
on public.challenge_participants for select to authenticated using (user_id = auth.uid());

drop policy if exists "Users read their own challenge days" on public.challenge_days;
create policy "Users read their own challenge days"
on public.challenge_days for select to authenticated using (user_id = auth.uid());

revoke all on public.challenges, public.challenge_handles,
  public.challenge_participants, public.challenge_days from anon;
revoke insert, update, delete on public.challenges, public.challenge_handles,
  public.challenge_participants, public.challenge_days from authenticated;
grant select on public.challenges, public.challenge_handles,
  public.challenge_participants, public.challenge_days to authenticated;

drop trigger if exists set_challenge_handles_updated_at on public.challenge_handles;
create trigger set_challenge_handles_updated_at
before update on public.challenge_handles
for each row execute function public.set_updated_at();

-- The caller's leaderboard name. 'taken' when someone else has it (case
-- ignored); the app checks the letters too, the server only the length and
-- signs that make it look like an email or a link.
create or replace function public.claim_challenge_handle(p_handle text)
returns text
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
  v_handle text := regexp_replace(btrim(coalesce(p_handle, '')), '\s+', ' ', 'g');
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if char_length(v_handle) not between 3 and 20
     or v_handle ~ '[@/\\<>:]'
     or v_handle ~ '[[:cntrl:]]' then
    return 'invalid';
  end if;
  if exists (
    select 1 from public.challenge_handles
    where lower(handle) = lower(v_handle) and user_id <> v_user
  ) then
    return 'taken';
  end if;
  begin
    insert into public.challenge_handles as target (user_id, handle)
    values (v_user, v_handle)
    on conflict (user_id) do update set handle = excluded.handle;
  exception when unique_violation then
    return 'taken';
  end;
  return 'ok';
end;
$$;

-- Joins the caller (who has a name) to a challenge; joining again is fine.
create or replace function public.join_challenge(p_challenge_id text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if not exists (select 1 from public.challenges where id = p_challenge_id) then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  if not exists (select 1 from public.challenge_handles where user_id = v_user) then
    raise exception 'choose a name first' using errcode = '22023';
  end if;
  insert into public.challenge_participants (challenge_id, user_id)
  values (p_challenge_id, v_user)
  on conflict do nothing;
end;
$$;

-- One challenge day of the caller: {dhikr key: count} (at most 20 keys,
-- each 0-100000), whether the day is complete. Only days of the challenge
-- up to tomorrow (time zone slack); the total is summed here.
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
  v_counts jsonb := '{}'::jsonb;
  v_total bigint := 0;
  v_key text;
  v_value jsonb;
  v_count int;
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
    v_count := greatest(0, least(100000, (v_value #>> '{}')::numeric::int));
    v_counts := v_counts || jsonb_build_object(v_key, v_count);
    v_total := v_total + v_count;
  end loop;

  insert into public.challenge_days as target (
    challenge_id, user_id, day, counts, total, complete, updated_at
  ) values (
    p_challenge_id, v_user, p_day, v_counts, v_total, coalesce(p_complete, false), now()
  )
  on conflict (challenge_id, user_id, day) do update set
    counts = excluded.counts,
    total = excluded.total,
    complete = excluded.complete,
    updated_at = now();
end;
$$;

-- The leaderboard: the top [p_limit] (at most 200) by complete days, then
-- the total, plus the caller's own row when it is lower down. Only names
-- and numbers leave the server.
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
  with board as (
    select
      p.user_id,
      h.handle,
      count(d.day) filter (where d.complete) as days_complete,
      coalesce(sum(d.total), 0)::bigint as total
    from public.challenge_participants p
    join public.challenge_handles h on h.user_id = p.user_id
    left join public.challenge_days d
      on d.challenge_id = p.challenge_id and d.user_id = p.user_id
    where p.challenge_id = p_challenge_id
      and auth.uid() is not null
    group by p.user_id, h.handle
  ),
  ranked as (
    select
      rank() over (order by days_complete desc, total desc) as rank,
      row_number() over (order by days_complete desc, total desc, lower(handle)) as place,
      handle,
      days_complete,
      total,
      user_id = auth.uid() as is_me
    from board
  )
  select rank, handle, days_complete, total, is_me
  from ranked
  where place <= least(greatest(coalesce(p_limit, 50), 1), 200) or is_me
  order by place;
$$;

revoke all on function public.claim_challenge_handle(text) from public, anon;
revoke all on function public.join_challenge(text) from public, anon;
revoke all on function public.report_challenge_day(text, date, jsonb, boolean) from public, anon;
revoke all on function public.challenge_leaderboard(text, int) from public, anon;
grant execute on function public.claim_challenge_handle(text) to authenticated;
grant execute on function public.join_challenge(text) to authenticated;
grant execute on function public.report_challenge_day(text, date, jsonb, boolean) to authenticated;
grant execute on function public.challenge_leaderboard(text, int) to authenticated;

commit;
