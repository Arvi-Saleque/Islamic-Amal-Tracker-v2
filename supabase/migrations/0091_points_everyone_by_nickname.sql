-- 0091: everyone on the leaderboard is shown by their nickname
-- (the owner, 2026-12-20): no "only me" / "without a name" choice any more.
-- Every member who has a nickname (challenge_handles) is moved to mode
-- 'handle', and a new join defaults to 'handle'. A member without a
-- nickname yet stays as they are until the app asks for one (it then sets
-- 'handle' itself). Nothing else changes: the boards still show only the
-- nickname, the score and the place.
--
-- Safe to run twice.

begin;

update public.points_participants p
set mode = 'handle'
where p.mode <> 'handle'
  and exists (
    select 1 from public.challenge_handles h where h.user_id = p.user_id
  );

update public.points_config
set rules = jsonb_set(rules, '{default_mode}', '"handle"'::jsonb)
where id = 1;

commit;

-- Check (every line should be true):
-- select
--   (select rules ->> 'default_mode' from public.points_config where id = 1) = 'handle'
--     as default_is_handle,
--   not exists (
--     select 1 from public.points_participants p
--     join public.challenge_handles h on h.user_id = p.user_id
--     where p.mode <> 'handle'
--   ) as everyone_with_a_nickname_shown;
