-- Niyamah amal challenge week 1 starts a day earlier: 7-13 Dec 2026
-- (the owner, 2026-12-07; the app's niyamahChallenge.start is 7 Dec too).
-- TEMPORARY, only to show it: it goes back to 8 Dec (app and server) before
-- the release.
-- report_challenge_day accepts days from starts_on, and the leaderboard
-- counts days from it, so only this row changes.
update public.challenges
set starts_on = date '2026-12-07'
where id = 'niyamah_2026_12';

select id, starts_on, days from public.challenges where id = 'niyamah_2026_12';
