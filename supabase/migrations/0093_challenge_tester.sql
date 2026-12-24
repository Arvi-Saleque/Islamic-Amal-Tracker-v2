-- 0093_challenge_tester.sql
--
-- One tester account (the owner's own, by email) for Amal Challenge 2.
-- Everyone else is unchanged: the board (brother / sister) can change only
-- until the challenge's first day, then it stays (0092).
--
-- What changes:
--   challenge_is_tester(user): true only for the owner's account. Not
--     callable by app users; only the two functions below use it.
--   join_challenge(challenge_id, group): 0092's body; the tester can change
--     the group at any time, also after the start.
--   reset_my_challenge(challenge_id): the tester only. Removes the caller's
--     join of that challenge (challenge_participants; its challenge_days go
--     with it, on delete cascade), the caller's report log rows and admin
--     review of that challenge. The leaderboard name (challenge_handles)
--     stays. Anyone else gets 'not allowed'.
--
-- No new table, no new column, nothing read on hot paths: the email check
-- runs only on join and reset (a primary key lookup in auth.users).
-- Needs 0092. Safe to run again.

begin;

do $$
begin
  if to_regprocedure('public.join_challenge(text,text)') is null then
    raise exception '0093 needs 0092 first';
  end if;
end;
$$;

create or replace function public.challenge_is_tester(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.users u
    where u.id = p_user
      and lower(u.email) = 'alifsalek.as@gmail.com'
  );
$$;

-- Joins the caller to a challenge with groups, in [p_group] ('brother' or
-- 'sister'). Joining again is fine; the group can change until the
-- challenge's first day (Asia/Dhaka), after that it stays. The tester
-- account can change it at any time.
create or replace function public.join_challenge(p_challenge_id text, p_group text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
  v_challenge public.challenges%rowtype;
  v_tester boolean;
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
  v_tester := public.challenge_is_tester(v_user);
  insert into public.challenge_participants (challenge_id, user_id, grp)
  values (p_challenge_id, v_user, p_group)
  on conflict (challenge_id, user_id) do update set
    grp = case
      when v_tester
        or public.challenge_participants.grp is null
        or (now() at time zone 'Asia/Dhaka')::date < public.challenge_first_day(v_challenge)
        then excluded.grp
      else public.challenge_participants.grp
    end;
end;
$$;

-- The tester's fresh start: the caller's join, days, report log and admin
-- review of [p_challenge_id] go; the leaderboard name stays.
create or replace function public.reset_my_challenge(p_challenge_id text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := (select auth.uid());
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if not public.challenge_is_tester(v_user) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  delete from public.challenge_report_log
    where challenge_id = p_challenge_id and user_id = v_user;
  delete from public.challenge_admin_reviews
    where challenge_id = p_challenge_id and user_id = v_user;
  -- challenge_days go with the participant row (on delete cascade).
  delete from public.challenge_participants
    where challenge_id = p_challenge_id and user_id = v_user;
end;
$$;

revoke all on function public.challenge_is_tester(uuid) from public, anon, authenticated;
revoke all on function public.join_challenge(text, text) from public, anon;
grant execute on function public.join_challenge(text, text) to authenticated;
revoke all on function public.reset_my_challenge(text) from public, anon;
grant execute on function public.reset_my_challenge(text) to authenticated;

commit;
