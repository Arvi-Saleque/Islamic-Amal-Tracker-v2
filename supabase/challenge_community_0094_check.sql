-- Check after running migration 0094 (SQL editor, as the project owner).
-- 1. The function exists and only signed-in users may call it: expect one
--    row, "authenticated", and no "anon".
select grantee, privilege_type
from information_schema.routine_privileges
where routine_schema = 'public'
  and routine_name = 'challenge_community_totals'
order by grantee;

-- 2. The totals the function adds up, read straight from the tables (the
--    app shows the same numbers). Expect one row.
select
  (select count(*) from public.challenge_participants
    where challenge_id = 'amal2_2026_12' and excluded_at is null) as participants,
  coalesce(sum((d.counts ->> 'durood_shareef')::numeric), 0) as durood,
  coalesce(sum((d.counts ->> 'astaghfirullah')::numeric), 0) as istighfar,
  coalesce(sum((d.counts ->> 'quran')::numeric), 0) as quran_read,
  coalesce(sum((d.counts ->> 'quran_listen')::numeric), 0) as quran_listen,
  count(*) filter (where d.complete) as complete_days
from public.challenge_days d
join public.challenge_participants p
  on p.challenge_id = d.challenge_id and p.user_id = d.user_id
 and p.excluded_at is null
where d.challenge_id = 'amal2_2026_12'
  and d.day >= date '2026-12-27' and d.day < date '2027-01-03';
