# Points leaderboard (update 4113)

Behind `FeatureFlags.pointsLeaderboard` (off). Server: migration
`supabase/migrations/0087_points_leaderboard.sql` (not run on the live
project yet), check `supabase/points_leaderboard_0087_check.sql`.
Plans: Claude Docs "আমল ট্র্যাকার: পরের কাজগুলোর ধাপে ধাপে পরিকল্পনা"
(stage 2) and "আমল ট্র্যাকার: পয়েন্ট লিডারবোর্ডের পুরো প্ল্যান".

## What the owner asked (2026-12-19)
- A summary card on the Stats page in the page's own card style.
- A brother sees only the brothers' boards, a sister only the sisters'.
- No ভাই/বোন chosen: the app's own ভাই/বোন sheet asks first.
- A tap opens the full board; an (i) at the top right opens the rules.

## Rules (all in `points_config.rules`, changeable without a build)
The 10 recommended rules, kept as defaults until the owner decides:
1. 100 points a day at most, no public minus points.
2. A mark counts if the phone made it before 05:00 Asia/Dhaka the next
   morning (about the next Fajr) and it reached the server within 48 h.
3. A run of 5 full days (all fard + sunnah) inside a Sat-Fri week: +10;
   5 days with every fard at the top level: another +10.
4. Istighfar + Durood together 1000 in a day: +2.
5. Sisters rank by per cent of the points possible on counted days (a fully
   excused day is not counted); at least 3 counted days to rank as final.
6. Only the app's own (shared) amal, dhikr and Quran items score
   (`points_title_keys`, generated from the l10n helpers by
   `scripts/gen_points_title_keys.py`).
7. New members start as "only me" (ranked for themselves, shown to nobody);
   they can show a random code or their challenge name.
8. Streak badges at 3/7/10/20/40/100/365 days.
9. A scholar reviews the rules before release.
10. Beta for 30-50 people the owner names.

Earlier owner decisions: boards brothers, sisters, Rijalul Fajr (brothers,
Fajr in jamaat from the first takbir; needs the jamaat split on); periods
week / month / Hijri month / all time; equal scores share a place
(1, 2, 2, 4); ভাই/বোন for the board can change about 3 times; no prizes;
others see only place, name and score; old kaza never counts.

Per fard: brother takbir-e-ula 13, jamaat 11, masbuq 10, alone 8; sister
awal 13, on time (no punctuality) 11, late 8; kaza 3; missed 0; excused
left out. Sunnah/witr 10 by share, amal +1 up to 8, dhikr tiers up to 7,
Quran up to 8.

## Code
- Domain: `lib/src/features/leaderboard/domain/` (`points_rules.dart`
  mirrors the SQL scoring; `test/features/leaderboard/points_parity_cases.json`
  holds values computed by the SQL, so a change to one side fails the test).
- Data: `leaderboard_repository.dart` (RPCs only), providers in
  `application/leaderboard_providers.dart`.
- UI: `StatsLeaderboardCard` (Stats, own stats only), `LeaderboardScreen`
  (tabs per board + My progress, settings, (i) rules), theme tokens only.

## Known limits
- The cut-off is a fixed 05:00, not the day's real Fajr time.
- Edits inside the 48 h grace still count.
- A sister's per cent includes today's day in progress.
- The rules sheet's numbers are app strings: a config change needs matching
  strings in the arb files.
- Others' totals refresh every 15 min only if pg_cron is enabled; otherwise
  when each person opens the board.
- No admin view yet.

## Turn it on
1. Owner says yes, runs 0087 in the SQL Editor, then the check file (all
   true). Optionally enable pg_cron.
2. `FeatureFlags.pointsLeaderboard = true`, build 4113 for the beta.
