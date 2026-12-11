# Niyamah Amal Challenge: everything in one place

Last updated 2026-12-11 (challenge day 2; restart and counting fix, build
4111 + migration 0081, see section 13). Read this before any challenge
work. CLAUDE.md sections 118, 120 and 121 hold the same history in date
order; this file is the summary by topic, plus what is still open.

## 1. What it is

- The Niyamah Facebook group ran its amal challenge on a paper sheet. The
  owner moved the tracking into the app (2026-12-04). Prizes, the draw and
  the announcements stay on Facebook; the app only tracks and ranks.
- **Week 1 runs 10-16 Dec 2026 (1 Rajab).** Challenge id `niyamah_2026_12`.
- Users must be signed in to join (the leaderboard needs an account).
  Guests see "sign in to join".

## 2. Rules (week 1)

Defined in one place: `lib/src/features/challenge/domain/amal_challenge.dart`
(`niyamahChallenge`).

| Dhikr (canonical key) | Target |
|---|---|
| Istighfar `astaghfirullah` | 100 a day, any time |
| Durood `durood_shareef` | 100 a day, any time |
| Three Quls `three_quls` | 3 after Fajr + 3 after Maghrib |
| Allahumma ajirni `allahumma_ajirni` | 7 + 7 |
| Bismillahilladhi `bismillahilladhi` | 3 + 3 |
| Hasbiyallahu `hasbiyallahu` | 7 + 7 |

- A day is **complete** when all six reach their day target.
- **No prayers** in week 1 (the owner, 2026-12-06: "basic first version").
  The first design (6-12 Dec, `niyamahWeek1`, section 118) had the five
  prayers and 40 after each prayer; it never ran.
- Join also adds the amal "Use miswak" (মিসওয়াক ব্যবহার) after the five
  prayers (`challengeExtraAmalItems`). It is **not counted**; it is there so
  each prayer time has an amal chip.
- Leaderboard order: complete days, then total count (tie-break). Rank is
  shared on ties.
- A later week = a new `AmalChallenge` (new id), a server row in
  `challenges`, and a release. `oldChallengeIds` lists setting keys of old
  challenges that are cleared on join.

## 3. Code map (`lib/src/features/challenge/`)

| File | What |
|---|---|
| `domain/amal_challenge.dart` | `AmalChallenge`, `ChallengeDhikr`, `ChallengeDay`, `niyamahChallenge`, `currentAmalChallenge`, `challengeKeyAliases`, `oldChallengeIds` |
| `data/amal_challenge_service.dart` | `AmalChallengeService.join`, `challengeJoinedProvider`, `challengeDaysProvider` (progress from local dhikr logs) |
| `data/challenge_handle.dart` | leaderboard name rules + synced setting `challenge.handle` |
| `data/challenge_server.dart` | `ChallengeServer` (all RPCs), `challengeDayReporterProvider` |
| `data/challenge_leaderboard.dart` | paged leaderboard controller, server / in-memory sources |
| `data/challenge_preview.dart` | `CHALLENGE_PREVIEW` screenshot/video build data |
| `presentation/amal_challenge_card.dart` | Home card (sign in / join sheet / joined state) |
| `presentation/challenge_detail_screen.dart` | record page, tabs "আমার হিসাব" / "লিডারবোর্ড" |
| `presentation/challenge_leaderboard_view.dart` | leaderboard UI |
| `presentation/challenge_rules_sheet.dart` | "i" rules sheet (uses `shared/widgets/layout/info_rules_sheet.dart`) |

Tests: `test/features/challenge/` (`amal_challenge_test.dart`,
`challenge_preview_test.dart`, `challenge_screens_test.dart`), plus the dhikr
rule tests in `test/features/tracker/` (`dhikr_time_gate_test.dart`,
`dhikr_tap_target_test.dart`, `time_entries_test.dart`).
l10n keys all start with `challenge…` in `lib/l10n/app_bn.arb` / `app_en.arb`.

## 4. Home card and join flow

- `AmalChallengeCard` shows from 4 days before the start to 7 days after the
  end (`showsOn`). States: signed out → "যোগ দিতে সাইন ইন করুন"; signed
  in → "join"; joined → handle, 7 day dots, "x of 7 days complete", what is
  left today, and "বিস্তারিত দেখুন" (from 4108 also **before** the start).
- Join sheet: the leaderboard name (handle), the list of dhikr (each marked
  "আগে থেকেই আছে" or "যোগ হবে"), the miswak line, and the consent line
  (name + counts are public, email never shown).
- `AmalChallengeService.join`:
  1. `claim_challenge_handle` on the server ('ok' / 'taken' / 'invalid';
     errors "নাম লিখুন", "এই নামটা আগে থেকেই কেউ নিয়েছে...", offline).
  2. Dhikr through `RoutineAmalSetService.apply(pageItemsOnly: true)`: **no
     copies**; an existing item is reused by canonical title key.
  3. Counts are only raised, never lowered. Any-time dhikr:
     `raiseDhikrDayTargetMinimum` (a target ≥100 stays; with times each time
     gets ceil(100 / times); without times `user_day_target` = 100).
     Timed dhikr: `raiseDhikrPerTimeMinimum`, or `challengeSlotTargets` +
     `setDhikrPerTime` for new times.
  4. Miswak amal is added after the five prayers.
  5. `join_challenge` on the server; synced setting
     `challenge.niyamah_2026_12` = join day; old `challenge.niyamah_w1`
     cleared.
- Handle (`challenge_handle.dart`): 3-20 chars, Bangla or English letters,
  digits, `_`, `.`, spaces; unique ignoring case; not an email.

## 5. Counting progress

- `challengeDaysProvider` reads the local dhikr logs of the 7 days. A log
  counts by its item's **canonical title key**
  (`DhikrL10nHelper.canonicalItemTitleKey`; snapshot title for a deleted
  item). Several items with the same key add up.
- `challengeKeyAliases`: the item the Durood reminder makes ("Durood" /
  "দরুদ", `onboardingItemDurood`) counts as `durood_shareef`. A user-named
  spelling such as "দুরুদ" (with ু) is **not** recognised and gets a second
  "দরুদ শরিফ" card on join (seen 2026-12-08; adding the spelling was
  suggested but the owner said users manage their own items).
- **One Durood/Istighfar card** (4107): the interval reminder always uses
  the app's own Durood/Istighfar card (`isDhikrIntervalItem`), and a
  duplicate the reminder made is merged into it (`mergeDhikrItemInto`,
  archived with `merged_into`, never deleted).
- **One dhikr time rule everywhere** (2026-12-07, replaces section 104's
  "missed time is made up"): a dhikr with its own count in a routine time is
  counted **only while that time runs** (Dhikr page, big counter, routine
  row, routine dhikr session, widget). Before: grey "+" with "৫:৪১ PM থেকে
  গোনা যাবে". After: "সময় শেষ · ৪/৭" and **"করেছিলাম"**
  (`markDhikrTimesDone`) until midnight after the time; later days closed.
  Any-time dhikr stay open all day. Code: `dhikrTimeGate`,
  `dhikrMarkableTimes`, `dhikrGateNote` in
  `tracker/presentation/dhikr/utils/dhikr_tap_target.dart`. Rules sheet:
  `dhikr_rules_sheet.dart` ("i" on the Dhikr page).
- **Taps stop at the target** (`tracker_repository_dhikr.dart`, the cap of
  routine review #2): a tap or a typed number never takes an item past its
  day target (a timed dhikr: past each time's own target). Reminder counts
  are not capped. So a user whose Istighfar/Durood target is 100 shows
  exactly 240 on a complete day (100 + 100 + 4 × 2 × (3/7)), and extra
  reading only counts after raising the card's target. Leaders on day 1 had
  1,000-2,100 Istighfar/Durood (higher own targets, kept on join, or
  reminders). A participant asked about this on 12-10; it is expected, not a
  bug. Possible change for a later build: no cap for the challenge dhikr.
- Several items with the same key add up, so a user with her own extra
  "three Quls" card can show more than 6 (seen 12-10: 18).
- **Any-time hint** (4109): after join, pages open at the current prayer
  and show only that time's items, so a user whose own items had no time
  thought they were deleted (they were all on the server). Each prayer's
  view now ends with `AnytimeMoreHint` ("যেকোনো সময়ের আরও ১৪টি আছে ·
  দেখুন", opens the "any time" tab) on Amal, Dhikr and Reading. The owner
  chose this over mixing any-time items into each prayer.

## 6. Server (Supabase)

| Migration | What | Live? |
|---|---|---|
| `0076_amal_challenge.sql` | tables `challenges`, `challenge_handles`, `challenge_participants`, `challenge_days`; RPCs `claim_challenge_handle`, `join_challenge`, `report_challenge_day`, `challenge_leaderboard` (top 50 + own row, kept for old builds) | yes (2026-12-06) |
| `0077_reminder_prayer_offset_fix.sql` | not challenge: reminder `prayer_offset` fix | yes |
| `0078_challenge_leaderboard_pages.sql` | `challenge_board_rows`, `challenge_leaderboard_page(id, offset, limit, search, no_miss)`, `challenge_leaderboard_around_me(id, radius)`, `challenge_leaderboard_summary(id)`; rows carry `place`, `day_flags` ('1'/'0' per day), `no_miss` | yes |
| `0079_challenge_starts_dec7.sql` | testers' start 7 Dec (build 4106) | superseded |
| `0080_challenge_starts_dec10.sql` | `starts_on = 2026-12-10` | yes (owner ran it) |
| `0081_challenge_counting_rules.sql` | `counts_from`, `rules`, rules applied on the server (section 13) | check |
| `0082_challenge_admin.sql` | `challenge_report_log` (every report), `excluded_at` (take off the board), admin RPCs for the Effy panel (section 14) | not yet |

- RLS: read own rows only; all writes go through the security-definer RPCs.
- `report_challenge_day(challenge_id, day, counts jsonb, complete)`: days of
  the challenge up to tomorrow (time-zone slack), ≤20 keys, each count
  0-100000; the total is summed on the server.
- "No day missed" = every day before today (Asia/Dhaka) complete.
- Counts come from the phone and **can be faked**; accepted for week 1
  (prizes are decided on Facebook).
- `challengeDayReporterProvider` (watched in `app/amal_tracker_app.dart`)
  reports changed days ~5 s after a count changes.
- **Leaderboard bug found 12-10:** `challenge_board_rows` (0078) and
  `challenge_leaderboard` (0076) sum **every** saved `challenge_days` row of
  a user, not only `starts_on .. starts_on + days - 1`. Rows from the
  testers' 7 Dec start (0079) stayed: on 12-10 one user had 7-8 Dec rows
  (456 dhikr, none complete); everyone else only 10 Dec. `day_flags` are
  fine. Fix prepared, **not in the repo and not run yet** (the owner
  decides): `/mnt/project-files/challenge-docs/leaderboard-fix/0081_challenge_board_days_in_range.sql`
  (filters the days, deletes nothing). Copy it to `supabase/migrations/`
  if it is run.
- **No input history on the server:** `challenge_days` keeps only the
  latest counts and `updated_at`. For a fraud check use the synced
  `dhikr_logs` (one row per card per day: `completed_count`,
  `session_counts_json` with the reminder bucket, `version` = number of
  saves) and `sync_operation_log`. Read-only SQL for this in
  `/mnt/project-files/challenge-docs/leaderboard-fix/` (`top3-dec10.sql`,
  `fariya-timeline.sql`, …; they name a user's handle, change it before
  reuse). A per-input log would need a new table + build.
- **Next migration number: 0083** (0082 = admin view and report log, section 14).
- Handy read-only SQL for support cases:
  `/mnt/project-files/investigations/challenge-join-data-loss.sql` and
  `challenge-join-items.sql` (project shared folder; take the email out
  before reuse).

## 7. Record page and leaderboard

- Record page "চ্যালেঞ্জের হিসাব": one column per day; rows = the six dhikr
  (✓ or the count so far) and "day complete". One screen, one screenshot,
  no legend (the owner).
- Leaderboard (the owner picked design 2, 2026-12-07): summary card
  (people, no day missed, total), podium for the top 3 (page 1 only),
  compact rows with 7 day bars, **numbered pages of 20** (not endless
  scroll), search, "no day missed" filter, own bar floating above the bottom
  nav with "আমাকে দেখাও" and "আজ পূর্ণ করলে ~#n".
- **No hard-coded colours**: everything from `AppThemeTokens`.
- Screenshots: `/mnt/project-files/challenge-v2/step13/leaderboard-*.png`.

## 8. Preview / video builds

- `--dart-define=CHALLENGE_PREVIEW=true` (`challenge_preview.dart`): today =
  day 6, made-up days 1-6, made-up board of 128 people with the user #73.
  The join is real on the phone but nothing goes to the challenge server.
  **Never upload a preview build.**

## 9. Join guide video (marketing)

- Project folder: `D:\amal challenges\week 1\videos\join-guide\`
  (recordings in `rec\`, output in `final-videos\`).
- Final: `join-guide-YT-v3b-720p.mp4` (3:02, 16:9, Bangla TTS voice). Copies
  and Remotion source in `/mnt/project-files/amal-challenge-join-video/`
  (`SCRIPT-v3.md`, `RECORDING-CHECKLIST.md`, `remotion-src/JoinGuideYT-v3b.tsx`,
  `timing-v3.json`, `tts_join.py`).
- A text or single scene change only needs that part re-rendered and spliced;
  a changed voice line shifts everything after it.
- Teaser video "10 lakh dhikr, Amal Challenge coming" went out 2026-12-05
  (see CLAUDE.md "Where things stood (2026-12-05)").

## 10. Builds and releases (all built with Flutter 3.41.1, pinned copy `D:\tools\flutter-3.41.1-pinned`)

| Build | Date | What |
|---|---|---|
| 2.3.11+4103 | 12-04 | first challenge (6-12 Dec, prayers) + routine support |
| 2.3.12+4104 | 12-05 | challenge card hidden. **Crashes on Android 15+** (SystemBars NPE) |
| 2.3.13+4105 | 12-06 | challenge v2 (no prayers), handles, server, leaderboard |
| 2.3.14+4106 | 12-07 | testers only, 7-13 Dec |
| 2.3.15+4107 | 12-07 | real dates 10-16 Dec, SystemBars crash fix, one Durood/Istighfar card, settings rename "দরুদ ও ইস্তিগফার রিমাইন্ডার" — PR #224 |
| 2.3.16+4108 | 12-08 | "বিস্তারিত দেখুন" before the start — PR #225; production 100 % on 12-08 |
| 2.3.17+4109 | 12-09 | any-time hint — PR #226 merged; AAB `D:\work\Products\Amal Tracker\releases\amal-tracker-2.3.17-4109.aab` |
| 2.3.18+4110 | 12-11 | Jumu'ah for brothers, one waqt everywhere, "after a prayer" dhikr open until the waqt ends (start unchanged, challenge counting as 4109); CLAUDE.md section 122; AAB `D:\work\Products\Amal Tracker\releases\amal-tracker-2.3.18-4110.aab` |

- Build scripts: `Claude outputs\build-4107.ps1` … `build-4109.ps1`.
  Next upload needs **4111**.
- Git: work happens in the worktree `.worktrees\challenge-v2` (branch
  `feat/challenge-v2`); the main checkout is on an older branch. The owner
  **squash-merges** PRs, so each new PR branch is made with
  `git rebase --onto FETCH_HEAD <last-merged-commit>` on top of the fetched
  `main` (suggested: merge with a merge commit instead to avoid this).
- SystemBars fix: `android/app/src/main/kotlin/com/amaltracker/app/SystemBars.kt`
  never throws and makes the decor view before reading `insetsController`
  (Android 15 edge-to-edge). Copy in `/mnt/project-files/challenge-v2/step22/`.

## 11. Open items (2026-12-11)

1. **Crash check:** Play Console → Monitor and improve → Crashes and ANRs,
   filter app version 4108 / 4109; the `SystemBars` NullPointerException
   should be gone. Data was not in yet on 12-09. A friend's Android 15+
   phone test result is also still unknown.
2. Confirm 4109 is live in production (it was uploaded on 12-09).
3. Leaderboard date-range fix (0081 above): run or not, the owner decides.
4. Optional: no tap cap for the challenge dhikr, and a per-input log for
   fraud checks (both need a build).
5. Watch for more "my items disappeared after join" reports; 4109's hint is
   the answer. Tell users: top sun card → "সব জিকির" / "সব আমল".
6. After 16 Dec: results for the Facebook group (leaderboard
   `challenge_leaderboard_summary` / page RPCs), then plan week 2 with the
   owner (prayers back? excused days for sisters? new dhikr?). The card
   hides itself 7 days after the end.
7. Not done: an organiser view on the website, an onboarding preset for new
   users, server-side check of counts (anti-cheat).
8. Related, not challenge: Google sign-in / email OTP proposal (CLAUDE.md
   "Where things stood (2026-12-05)").

## 12. Where the step-by-step changes are

The project shared folder `/mnt/project-files/challenge-v2/stepN/` holds the
files changed in each step (only visible from Claude project sessions, the
repo has the merged code):
step4-8b first card/join/server, step9 0077, step10 video join, step11
miswak, step12 leaderboard pages (0078), step13 leaderboard design, step14
7 Dec start (0079), step15-16 dhikr time rule, step17-18 challenge rules
sheet, step19-21 Durood/Istighfar one card, step22 SystemBars crash, step23
settings rename, step24 10 Dec start (0080), step25 4108 card button,
step26 4109 any-time hint.

## 13. Restart on 12 Dec and the counting fix (2026-12-11, build 4111)

Found on 12-11 (tests in `test/features/challenge/challenge_counting_rules_test.dart`):
the phone counted every dhikr card whose **name** matched a challenge dhikr,
so a user's own extra "তিন কুল" card added up (Fariya's 18), a raised card
count or an extra time gave more than 20 + 20, a card spelled "দুরুদ" did
not count, and Istighfar/Durood taps stopped at 100. The owner's rules:

- Only the six dhikr, only the challenge's own cards.
- Morning/evening: fixed, 3/7 at Fajr + 3/7 at Maghrib = 20 + 20, never more.
- Istighfar/Durood: 100 completes the day, then as many as one reads
  (10,000 a day max against typing mistakes); taps, typed numbers and the
  reminders' "Recited" all count on the same card.
- Week 1 started again: **12-16 Dec, 5 days**; 10-11 Dec are kept in the
  database but not shown or counted. Day starts at midnight. Ties share a
  rank (1, 1, 3). Joining stays open.

What changed:
- **Tags** (`data/challenge_cards.dart`): join puts `challenge` /
  `challenge_key` in the metadata of one card per dhikr
  (`challengeCardChoice`: an already tagged card, else for Istighfar/Durood
  the reminders' card, else the card join used). Users who joined on
  4105-4110 get the tags when 4111 starts (`challengeCardTaggerProvider`,
  watched by the day reporter). Only tagged cards count (`challengeDays`,
  `challengeLogCount`: morning/evening by each time's own count, at most
  `perTime` each). Reminders count into the tagged card
  (`dhikrIntervalItemsOf` puts it first; a renamed card still works).
- **No cap** for Istighfar/Durood cards: metadata `no_cap` (`dhikrHasNoCap`)
  in `addDhikrCount`, `setDhikrCount`, the card and the big counter.
- **Lock**: the four morning/evening cards are set to exactly 3/7 at join
  and their edit / time menus say "চ্যালেঞ্জ শেষ না হওয়া পর্যন্ত..."
  (`isLockedChallengeCard`) until the last day.
- **Can't be removed** (the owner, 2026-12-11: a removed card stopped
  counting): until the last day none of the six cards can be removed from
  the dhikr menu, the routine menu ("delete"), or with its category
  (`isProtectedChallengeCard`, message `challengeCardNoRemove`); the four
  morning/evening cards can't leave their Fajr/Maghrib time either. A card
  removed anyway (an older build, another phone) comes back on the next
  start: `tagCards` makes it again the way join does and moves the removed
  card's counts into it (`challengeRemovedCards`, `mergeDhikrItemInto`).
- **"আজকের জিকির"** on the Home card (joined, up to the last day): a
  bottom sheet with only the six cards (`challenge_dhikr_sheet.dart`). They
  are the Dhikr page's own cards (`DhikrCardList` in `dhikr_dashboard.dart`,
  same `_clockOf` / `_addTapped` / `_markDone`), so the Fajr/Maghrib times
  and "করেছিলাম" work exactly as there; the sheet has its own
  ScaffoldMessenger so "not counted" messages show on it.
- **Reminders' plan on the challenge's Istighfar/Durood cards at once**:
  after join (and the start-up tagging) the Durood/Istighfar reminders are
  pushed again (`pushToNative` → `refreshReminderTargets`), so the card's
  target is the rest of today's reminders × count right away, not only
  after the first "পড়েছি". `findTrackerItem` takes the tagged card first,
  and `raiseDhikrDayTargetMinimum` keeps 100 as the user's minimum even on
  a card already at 100, so a small plan (a 5 PM install) never shows less
  than 100.
- **Badge** "আমল চ্যালেঞ্জ" on the six cards (`ChallengeCardBadge`); rules
  sheet has "কোন কার্ড গোনা হয়".
- `niyamahChallenge`: start 12 Dec, 5 days, `boardStart` 10 Dec (the
  server's `starts_on`; the board's day flags skip `boardDaysBefore` = 2).
- In-app update prompt (`features/app_update/app_update_prompt.dart`,
  package `in_app_update`): once per app run on Home after the tour, when
  Google Play has a newer version.
- **Server, `0081_challenge_counting_rules.sql`** (must run before 12 Dec
  00:00 Dhaka): `challenges.counts_from = 12 Dec` and `challenges.rules`;
  `report_challenge_day` keeps only the six keys, cuts them to the rules,
  works out "complete" itself and ignores days before `counts_from` (old
  builds send 10-11 Dec); every board function counts only
  `counts_from .. starts_on + days - 1` (replaces the unrun
  `0081_challenge_board_days_in_range.sql` draft); `starts_on` stays 10 Dec
  and `days` 7 so builds up to 4110 still report and draw their 7 day bars
  in place. Old builds stay on the board with the server's cuts; their only
  differences are the 100 tap stop and a same-named own Istighfar card.
  Tested on a local Postgres 16 with the 0076/0078/0080 schema.
- **Next migration number: 0082.**

## 14. Owner's admin view and fraud checks (2026-12-11, migration 0082)

The owner asked to see every detail of the challenge, fraud checks
included, in the Effy admin panel: effytechbd.com/admin/amal-tracker/challenge
(website repo `Arvi-Saleque/Effy-Tech`, tab "Challenge").

- **`0082_challenge_admin.sql`** (needs 0073 and 0081; run before 12 Dec
  00:00 Dhaka so the whole counted week is logged; safe to run again):
  - `challenge_report_log`: one row per `report_challenge_day` call, kept
    for good: `sent` (what the phone sent), `counted` / `total` /
    `complete` (after the rules), `cut` ({key: sent} above max), `dropped`
    (keys not in the rules), `ignored` (day before `counts_from`),
    `client` (x-client-info header), `received_at`. No API access (RLS on,
    no policies).
  - `challenge_participants.excluded_at` / `excluded_reason`:
    `challenge_board_rows` leaves taken-off people out for everyone but
    themselves (all board functions read it). They keep reporting.
  - Service-role-only RPCs: `admin_challenge_overview(id)` (challenge,
    counted days with per-key sums, every participant with raw signals:
    totals per key, days, report counts, cut/dropped maxima, biggest jump
    and fastest growth between two reports of a day, reports that raised a
    day after it ended, phones from `sync_operation_log.device_id` and
    other accounts on them), `admin_challenge_person(id, pid)` (saved days,
    every report, tagged and logged dhikr cards, `dhikr_logs` of the
    challenge days, sync pushes of logs and cards, phones),
    `admin_challenge_set_excluded(id, pid, excluded, reason)`. People are
    named by handle and 0073's `A-` account id; no email.
  - Tested on a local Postgres 16 with 0076/0078/0080/0081 and a stub
    auth schema: reports logged (cut 18 -> 6, dropped extra key, ignored
    10 Dec), overview and person output, shared phone found, take off /
    put back, board without the person for others and with them for
    themselves, no access for `authenticated`, re-run clean.
- The panel turns the signals into flags (thresholds in
  `src/lib/admin/amal-challenge-flags.js` of the website repo): above max,
  shared phone, too fast (150+/min), big jump (1,000+ in one report), near
  the 10,000 cap, late raise, outlier (5x the median and 2,000+), same or
  round open counts on several days, non-challenge keys. A flag is a
  reason to look, not proof (a typed number is allowed).
- Check after running it: `select count(*) from challenge_report_log;`
  grows as phones report.

