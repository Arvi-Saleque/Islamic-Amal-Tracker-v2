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
7. Everyone is shown by their nickname (the challenge name); there is no
   "only me" or code choice (the owner, 2026-12-20; migration 0091). The
   first draft started new members as "only me".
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
  (the first page: pseudonym, the boards' cards, the Points Breakdown row;
  (i) rules), `LeaderboardBoardScreen` (one board's list), theme tokens
  only.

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

## Points Breakdown page (2026-12-20)
The owner's design (two screenshots): leaderboard → "পয়েন্টের হিসাব".
- Periods: today (‹ › for earlier days), week (Saturday to Friday), month,
  all time (from `leaderboardStartDate`); never past today.
- Totals, each part's points and the week's run bonus come from the server
  (`points_my_days`: `points_days.parts` holds `parts` and `counts`;
  `LeaderboardDay.counts` reads the second). Each part's maximum is split
  from the day's maximum (`pointsMaxIn`). The week's bonus is worked out
  from the days the same way the board query does (`pointsWeekBonuses`:
  runs of counted days inside the week, an excused day neither counts nor
  breaks a run), so a week's total = days + bonus = the brothers' board.
- The lines inside a part (each prayer's mark, the amal, dhikr tiers, Quran
  readings, Istighfar and Durood) come from the phone's day
  (`DayDetailRepository.watchDay` → `buildPointsLocalDay`, the same rules as
  `points_collect_day` + `points_score_day`, the 05:00 cutoff included).
  A line shows its points only when the phone's part equals the server's;
  otherwise the page says the marks will match after the next sync.
- Code: `domain/points_breakdown.dart`, `presentation/points_breakdown_*.dart`,
  tests `test/features/leaderboard/points_breakdown_test.dart` (the prayer
  lines add up to `scorePointsDay` on every parity case).
- Not done: an unmarked prayer whose time has not come yet still reads
  "চিহ্নিত হয়নি" (the page does not read prayer times); a sunnah part has no
  points of its own (the 10 are shared by share).
