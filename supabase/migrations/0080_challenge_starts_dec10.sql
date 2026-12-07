-- Niyamah amal challenge week 1: 10-16 Dec 2026 (1 Rajab). The testers'
-- 7 Dec start (0079, build 4106) is over (the owner, 2026-12-07); the app's
-- niyamahChallenge.start is 10 Dec from build 4107.
-- report_challenge_day accepts days from starts_on, and the leaderboard
-- counts days from it, so only this row changes.
update public.challenges
set starts_on = date '2026-12-10'
where id = 'niyamah_2026_12';

select id, starts_on, days from public.challenges where id = 'niyamah_2026_12';
