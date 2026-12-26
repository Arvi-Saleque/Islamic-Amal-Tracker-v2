# Islamic Amal Tracker v2: context for Claude

Read this first in every new session. It sums up the work done so far, how the
user likes to work, and what is still open. Last updated: 2026-12-11
(Amal Challenge running, 2.3.18+4110 built; see "Where things stand
(2026-12-11)" below and `docs/notes/amal-challenge.md`). Sections are numbered in order; the newest is the
last one before "Open items".

The full work log (research, every issue found, test history, decisions) is in
`docs/notes/claude-work-log-2026-10.md` (Bangla), and a copy is in the claude.ai
project docs as `claude/claude-work-log-2026-10.md`. The reminder audit
(12 findings, file:line, fixes) is in the project docs as
`claude/reminder-audit-2026-10.md`.

## Start here: handoff of 2026-10-29

The repo is the only thing every machine and every Claude account shares.
A Claude account's memory and claude.ai project docs are NOT visible from
another account, so everything needed to continue is in this file and in
`docs/notes/`. Where this file says "project doc `claude/X.md`", use
`docs/notes/X.md` if it exists. The reminder audit, the app audit and the
notification texts exist only as project docs of the user's own account, but
all their items are done and summed up below (sections 8-25).

Marketing (posts, videos, images, ads, scheduling): read
`docs/notes/marketing-playbook.md` first. It holds the owner's working
rules ("show before you publish", trust his numbers, flag flaws first),
the channels, the approved video and image styles, and the scheduling
gotchas.

### Where things stand (2026-12-26, 4133)
- **2.3.24+4133** (the owner, 2026-12-26): challenge 2's board follows the
  profile's ভাই / বোন (`profile.gender`). When it is set, join step 2
  offers only that board, with a line to change it in Settings → নামাজ →
  নামাজের হিসাব. When it is empty, the person picks, and the pick is saved
  to the profile too (`PrayerGenderService.save`), so the prayer page and a
  sister's excused-days switch follow it. A board already joined stays as
  it is; no server change. The tester's board switch in the tester sheet
  is unchanged. Next Play upload: **4133**.

### Where things stand (2026-12-26, 4131)
- **2.3.24+4131**, UI only (the owner, 2026-12-26): the challenge 2
  tester tools moved off the Home card into Settings ("আমল চ্যালেঞ্জ ২
  টেস্টার", the tester account only). The tester sheet has a switch
  "ইউজারের মতো দেখুন" (`challengeLiveViewProvider`, in memory, off on
  restart): before the start it shows challenge 2 as if it started today
  (day 1) on the Home card, the day sheet, the record and the board, with
  today's real ticks (`challengeShownProvider`, `challengeShownDaysProvider`,
  `challengeShiftedStart`), and a made-up
  day-1 board around the tester's own row (`challengeLiveViewBoard`, no
  server), for the owner's promo video. No banner (4132, the owner: the
  screens must look exactly as users see them for a video); it is turned
  off from the Settings switch or by restarting the app. The day reporter still reads
  `challengeDaysProvider` only, so nothing is sent. In this mode the join page's last step lists the parts as for someone new
  (`challengeJoinStatesAsNew`: all "যোগ হবে" but the prayers; 4133),
  display only. Next Play upload: **4133**.

### Where things stand (2026-12-25, 4130)
- **2.3.24+4130** (on top of 4129): challenge 2's own items are locked
  like its dhikr cards while it runs or is about to run (the owner,
  2026-12-25). `isProtectedChallengeCard` / `isLockedChallengeCard` now
  cover every item tagged with the running challenge
  (`challengeTagOf`), so the miswak x5, Quran, Quran listen and waqt dua
  x5 can't be archived, deleted, have their category removed, be moved to
  another time or have their target edited on the amal page, the reading
  page, the routine menu or the amal category list. The messages no
  longer name 16 December.

### Where things stand (2026-12-25, 4129)
- **2.3.24+4129**, the owner's fixes after the 4128 phone test:
  - The i sheet shows only the user's own group's rules (no brother/sister
    tabs; `showChallengeTwoRules` with the group, detailed list).
  - "সম্মিলিত অর্জন" moved from the bottom of the day sheet to the top of
    challenge 2's leaderboard (`challenge-board-community`). Its listening
    row shows only while some old build still reports listening.
  - A sister's Quran goes to the server as one count (`p_counts.quran` =
    `challengeCombinedCount`: the better of read minutes and listen
    minutes / 2, rounded down); `quran_listen` is no longer sent, so the
    admin pages cannot tell who listened. The phone still keeps both.
  - Tester only: "আগেভাগে দেখুন" in the tester sheet opens
    `ChallengeTesterPreviewScreen`: the Home remaining card and the sheet
    top with today's real counts as if today were day 3
    (`challengeTwoPreviewDayProvider`, today's logs only, never reported),
    sample board rows with % (`ChallengeBoardPreview`), and the end screen
    with saving off (`ChallengeHabitsScreen(preview: true)`).
  No server change.

### Where things stand (2026-12-25, 4128)
- **2.3.24+4128**, Amal Challenge 2's remaining plan items (the owner's
  plan audit, items 1-17), one PR per group, merged in order after #341,
  one build for all of them:
  - **A, the day sheet** (`challenge_two_sheet.dart`): the top is a ring
    with today's points ("৬৫", "১০০-এর মধ্যে") and "আর মাত্র Nটি লক্ষ্য
    বাকি", or at 100 "আলহামদুলিল্লাহ, আজকের দিন পূর্ণ"; the board and rules
    are icon buttons in the header (same keys as before). The prayer time
    running now (last started, `challengeWaqtPhases` in
    `challenge_waqt_now.dart`, from `prayerTimesProvider`) is open with
    "এখন"; a done time that is not now folds to one line "ফজর · হয়ে গেছে
    ✓" (`challengeWaqtFolded`), the same for brothers and sisters (no
    prayer or dua shown); times still to come are dimmed but can be
    marked. Without prayer times nothing folds. Every prayer, miswak, dua
    and Quran-minute tap shows "ফেরত নিন" for 5 seconds
    (`showChallengeUndo`, puts back exactly what was there). A line under
    the any-time heading: "প্রতি ওয়াক্তে ১০০ করে পড়লে সহজে ৫০০ হয়".
  - **B, the counter**: a tap on a challenge dhikr card in the day sheet
    (`DhikrCardList.onOpen`) opens `showChallengeCounter`, which hosts
    `DhikrFocusCounter` (in `dhikr_dashboard.dart`, so it counts exactly
    like the Dhikr page: the clock's time, lock, "করেছিলাম"; the running
    routine time's own count for morning/evening). "−১" always; Istighfar
    and Durood get +১০/+৩৩/+১০০, "আলহামদুলিল্লাহ, আজকের লক্ষ্য হয়ে গেছে"
    at 500 and "লক্ষ্যের পরে: N বেশি" past it (counting never stops,
    points stay at 15). The four morning or evening dhikr move on to the
    next one not yet full by themselves (`advanceOnTarget`), with
    previous/next arrows and "এখনকার সবগুলো হয়ে গেছে".
  - **C, a sister's dua**: tapping her dua and dhikr button opens
    `showChallengeDuaSuggestion`: one suggested line for that prayer time
    (`challengeDuaSuggestion`, e.g. Asr: parents and family), "যেকোনো দোয়া
    বা জিকির ১০ মিনিট করলেই হবে", and "করেছি" (ticks, with undo) or "এখন
    না" (nothing). Taking a tick off needs no sheet. While her "ছাড়"
    switch is on (`prayerExcusedPeriodStartProvider`) the dua button sits
    above the prayer buttons; nothing on screen says why.
  - **D, join, rules, intro**: challenge 2's join sheet is a 4-step page
    (`_groupedBody`, step 1 = sign in on the Home card): 2 brother/sister
    as two big cards (keys `challenge-two-group-brother/sister`), "পরের
    ধাপ" asks the "can't change later" confirm; 3 the leaderboard name
    (checked on the phone; a taken name at join brings this step back); 4
    the group's amal with "আগে থেকেই আছে"/"যোগ হবে" per part
    (`AmalChallengeGroups.joinStates`) and "যোগ দিন"
    (`challenge-two-join-final`). After joining, the day sheet opens. The
    i sheet has ভাই/বোন tabs (opens on the user's group) with detailed
    rules (jamaat 3 of 5, masbuq counts, sister prayer OR dua, Quran read
    OR listen, partial points, morning/evening times, counting past 500).
    The day sheet shows a 3-line intro until "বুঝেছি" (setting
    `challenge.<id>.intro`, cleared by the tester's reset).
  - **E, Home card**: the joined card's remaining-amal block opens with a
    small ring of today's points and "দিন ৩/৭"
    (`challenge-two-home-ring`, `challenge-two-day-of`). Before joining,
    while the challenge runs, the card says "আজ দিন N চলছে, এখনো যোগ
    দেওয়া যায়" (`challenge-two-still-open`).
  - **F, the board**: challenge 2's rows show the share instead of the
    total: `challengeBoardPercent(total, challengeDaysSoFar(...))` (the
    points of the days so far, today included; 700 at the end; rounded
    down). Rows are simpler (rank, name, full days, %), larger text, no
    day bars; a tap opens the person's days (`_showRowDays`). The podium
    and the own bar show % too. Challenge 1's board is unchanged. No
    server change: the rank order is still full days, then points.
  - **G, after the end and the database**: plan item 16 (put back the
    one-a-day miswak, put away what the challenge made) is #341's end
    screen (`keepHabits`); nothing more here. Plan item 17 is a read-only
    check, `supabase/db_health_check_2026_12.sql` (database and log sizes,
    oldest sync log row, whether 0089's hourly trim can run, challenge 1
    archived), for the owner to run in the SQL editor before 27 Dec.

### Where things stand (2026-12-25, 4127)
- **2.3.24+4127**, Amal Challenge 2's three extra features (the owner's
  plan, part 10), on top of the challenge 1 results link (#340):
  1. **আজকের বাকি আমল**: the joined Home card shows "আজকের আমল ৮২% সম্পন্ন",
     "আর মাত্র ৩টি লক্ষ্য বাকি", up to four lines of what is left
     ("ইস্তিগফার — ৭৫ বার", a sister's Quran "২ মিনিট পড়া, অথবা ৪ মিনিট
     শোনা") and "বাকি আমল সম্পন্ন করুন" (opens the day sheet). Pure part:
     `challengeLeftToday`; widget `challenge_remaining_card.dart`.
  2. **সম্মিলিত অর্জন**: a card at the bottom of the day sheet with
     everyone's totals (participants, Durood, Istighfar, Quran minutes
     read and listened, full days), both groups together, nothing of any
     one person. One RPC `challenge_community_totals` (migration **0094**,
     check file `supabase/challenge_community_0094_check.sql`), asked when
     the card shows and kept 5 minutes (`challenge_community.dart`).
  3. **চ্যালেঞ্জ শেষে অভ্যাস ধরে রাখা**: from the day after the last day
     (3 Jan) while the Home card shows, the end screen
     (`challenge_habits_screen.dart`) opens once at app start
     (`maybeShowChallengeHabits`, after the update prompt) and from a Home
     card button until answered. "আমার দৈনিক রুটিনে রাখুন" keeps the ticked
     amal as they are; of the rest, an item the challenge made
     (`challenge_made`) is put away, an item the user had before gets its
     target, times and metadata from before back (`challenge_before`,
     kept on join from this build on), and the one-a-day miswak is made
     again if the challenge had put it away. The answer goes in setting
     `challenge.<id>.habits` ("saved" / "later") first; after "saved" the
     day reporter sends nothing more (a put-away item would count zero on
     past days).
  Next migration: **0095**. Next Play upload after 4127: **4128**.

### Where things stand (2026-12-25, 4126)
- **2.3.24+4126**: the leaderboard tab read challenge 1's board on
  challenge 2's page (`challengeLeaderboardSourceProvider` ignored its id
  and always used `niyamahChallenge`), so brothers and sisters saw the same
  old board. It now uses `amalChallengeById(id)`; the board's title says
  "আমল চ্যালেঞ্জ ২" for a challenge with groups. No server change (0092's
  `challenge_board_rows` already lists only the caller's group). Next Play
  upload after it: **4127**.

### Where things stand (2026-12-25, later)
- **2.3.24+4125**, the owner's fixes after the 4124 phone test:
  a sister's prayer time is prayed OR its dua and dhikr, never both (the
  sheet shows "অথবা" and greys out the other until the first is undone;
  points already counted once). The sister's dua is now five amal on the
  amal page (`challengeWaqtDuaKeys`, `waqt_dua_fajr` ...), a tick each,
  not one dhikr card; the old card (`waqt_dua`, 4123-4124) is untagged and
  archived by `ensureChallengeTwoItems`. All six challenge dhikr cards are
  locked while it runs (`isLockedChallengeCard`), Istighfar and Durood
  too. Join asks once more: "আপনি ভাই/বোন হিসেবে যোগ দিচ্ছেন। পরে আর
  বদলানো যাবে না।" No server change. Next Play upload after it: **4126**.

### Where things stand (2026-12-25)
- **2.3.24+4124**: tester account for Amal Challenge 2. Only the owner's
  own account (`challengeTesterEmail` in
  `lib/src/features/challenge/data/challenge_tester.dart`, same email in
  migration 0093) sees a "টেস্টার" button on the joined Home card. Its sheet
  (`challenge_tester_sheet.dart`) changes the board (brother / sister) at
  any time (server join first, then `changeGroup`) and resets the
  challenge (`ChallengeServer.resetMine` -> `reset_my_challenge`, then
  `resetJoin` clears the join and group settings). Reset keeps the
  leaderboard name, the items and all ticks/prayer marks. Everyone else's
  board is unchanged (changeable only before the first day).
- Server: migration **0093** (`challenge_is_tester`, `join_challenge(text,
  text)` with the tester exception, `reset_my_challenge(text)`); check file
  `supabase/challenge_tester_0093_check.sql`. Next migration: **0094**.
  Next Play upload after 4124: **4125**.

### Where things stand (2026-12-24)
- **2.3.24+4123** (branch `feat/amal-challenge-2`): Amal Challenge 2 in
  the app. `amalChallenge2` (`amal2_2026_12`, 27 Dec, 7 days) with
  `groupParts` (brother / sister, `ChallengePart` with points,
  `scoreChallengeDay`, same numbers as 0092). Join asks the board
  (`joinWithGroup`, setting `challenge.<id>.group`) and makes tagged items
  (`ensureChallengeTwoItems`): miswak per prayer (`miswak_fajr` ...; the
  one-a-day "মিসওয়াক ব্যবহার" amal is archived with metadata
  `challenge_set_aside` so it can come back), a Quran minutes reading item,
  and for sisters a listening item and the "ওয়াক্তের দোয়া-জিকির" dhikr card
  (5 times, 1 each). `challengeTwoDays` counts prayers, jamaat, a sister's
  waqt (prayed or dua), miswak and minutes; the server gets counts only.
  `ChallengeTwoSheet` ticks the whole day through the app's own write paths.
  Needs migration 0092 on the server first. Next upload after it: **4124**.
- Amal Challenge 2 moved to **27 Dec 2026 from Fajr** (18 Rajab, 7 days,
  to 2 Jan). Small release **2.3.23+4122** (branch
  `feat/challenge-2-countdown`): the Home card between challenges says
  "আমল চ্যালেঞ্জ ২ শুরু ১৮ রজব, ২৭ ডিসেম্বর ফজর থেকে" and counts down
  (days, hours, minutes, seconds) to Fajr on 27 Dec from the app's own
  prayer times (`nextChallengeFajrProvider`; no countdown without a prayer
  location). After that Fajr it asks to update the app. 4122 because Quran
  journey test builds already used 4120 and 4121; the next upload needs
  **4123**.
- Server for challenge 2: migration **0092** (branch
  `feat/amal-challenge-2-server`): challenge `amal2_2026_12`, brother and
  sister rules with points, `challenge_participants.grp`,
  `join_challenge(text, text)`, a board per group. Not run on the live
  database yet; next migration number is **0093**.

### Where things stand (2026-12-23)
- Play rejected 4113 on 2026-12-23: "Accessibility API policy: Missing
  description in Play Listing". The owner asked to hold strict alarm back
  for now and ship the rest (leaderboard and all). **2.3.22+4114** (branch
  `claude/strict-alarm-off-play`): `FeatureFlags.strictAlarm` and
  `NativeFeatureFlags.STRICT_ALARM` are false, and the manifest's
  `AlarmGuardAccessibilityService` and `AlarmGuardDeviceAdminReceiver` are
  commented out, so the bundle declares no AccessibilityService. Normal
  and mission alarms are unchanged; only the guard is off. `whatsNewRelease`
  stays 2.3.21 (its strict alarm card hides with the flag). Every Play track
  that still holds 4112 or 4113 has to get 4114, because Play reviews every
  active bundle. To ship strict alarm later: undo these four changes, then
  put the Accessibility use in the long description and give Play a video
  of the feature with the declaration. Next upload needs **4115**.

### Where things stand (2026-12-20)
- "What's new" popup on Home and the next challenge's start (section
  139, branch `claude/project-thread-k1m4x8`): shown once per release
  (`whatsNewRelease`, now 2.3.21) after an update or a fresh install.
- **2.3.21+4113** (branch `claude/project-thread-k1m4x8`): 4112 went to
  Play review without the big strict alarm card (#286), so the next upload
  is 4113 with it; `whatsNewRelease` 2.3.21 shows the popup again to
  phones that saw 4112's. Next upload needs **4114**.
- Leaderboard pages redone from the owner's design (branch
  `claude/project-thread-51tyfp`): the leaderboard opens on one page
  (pseudonym with a pencil for who sees the member, this week's place on the
  main board and on Rijalul Fajr, a "পয়েন্টের হিসাব" row); each board card
  opens the full list; the old "My progress" tab is gone, replaced by the
  Points Breakdown page (today / week / month / all time, each part opens in
  place). Totals are the server's (`points_my_days`); the lines inside a
  part are this phone's, scored with the same rules, and show their points
  only when they add up to the server's number. No server change. Details:
  `docs/notes/points-leaderboard.md`, "Points Breakdown page".
- Strict alarm turned back on for 4112 (section 138, branch
  `claude/strict-alarm-on`); content filter still held back.
- Nickname for every account and the More page's progress card (section
  137, branch `claude/nickname-flow`). Everyone on the leaderboard is
  shown by nickname; migration **0091** is for the owner to run, the next
  new one is **0092**.
- Quran feature: code lives on branch `feat/quran-reader` (not released;
  step PRs go into that branch, never main). What is built and every plan
  still left: `docs/notes/quran-backlog.md` (read it first for any Quran
  work). Game mode (daily level, quiz, XP, streak, khatam plan) and
  lock-screen reading: `docs/notes/quran-quiz-mode.md`, plan only, 7
  decisions open. Add every new Quran plan to the backlog.

### Where things stand (2026-12-18)
- Trusted Circle full access (section 131, `docs/notes/trusted-circle-full-access.md`)
  is a PR from branch `feat/trusted-circle-full-access`, behind
  `FeatureFlags.partnerFullAccess`. Migration **0086** was applied live and
  checked by the owner on 2026-12-18 (`supabase/partner_full_access_0086_check.sql`);
  the next new migration is **0087**. **2.3.20+4112** turns the flag on
  (branch `release/2.3.20-trusted-circle`), first for testers through Play
  internal app sharing; two-phone test pending.

### Where things stand (2026-12-17)
- `main` = **2.3.19+4111**: #235 (UX audit P2/P3, section 127) and #237
  (strict alarm bypasses from testers, section 128). The owner built the
  4111 release AAB on 2026-12-17 with the pinned Flutter 3.41.1 (build OK,
  72.2 MB) for testers through Play internal app sharing. If 4111 goes to
  Play, the next upload needs **4112**.
- **Open: strict alarm phone test (section 128).** The Kotlin part was
  never compiled before the build and is untested on a phone. Check on
  real phones: restart while a mission alarm rings (A51 Android 13: the
  alarm comes back), Samsung running-apps "Stop" while it rings (S23
  Android 14: rings again within 30 s), forgot password before setup
  (stays on the new-password screen until saved or signed out), and the
  Android 15+ boot start. Still asked of the owner: was the A30 tester's
  mission alarm ringing when they uninstalled from App info?
- Migrations in the repo go up to 0085; the next one is **0086**.
- The owner's PC checkout keeps unpushed work of branch `ux-audit-test` in
  a git stash ("ux-audit-test before strict alarm build"); return with
  `git checkout ux-audit-test` then `git stash pop`.
- Quran feature: plan only, no code (`docs/notes/quran.md`); the owner's
  answers to its questions Q1-Q16 (part 3.2) are pending. (Old: see
  `docs/notes/quran-backlog.md` for the state since 2026-12-18.)

### Where things stood (2026-12-11)
- **Niyamah Amal Challenge week 1 runs 10-16 Dec 2026** (id
  `niyamah_2026_12`). Everything about it (rules, code map, join flow,
  counting rules, Supabase tables/RPCs 0076-0080, leaderboard, preview
  builds, join video, builds 4103-4109, open items) is in
  **`docs/notes/amal-challenge.md`**: read it before any challenge work.
  History in date order: sections 118, 120, 121 below.
- `main` = 2.3.17+4109 (PR #226). Play production: 4108 at 100 % since
  12-08; 4109 uploaded 12-09. **2.3.18+4110** (section 122: Jumu'ah for
  brothers, one waqt everywhere, dhikr open through the waqt) is a PR
  from branch `claude/project-thread-nt3cz2`; AAB in
  `D:\work\Products\Amal Tracker\releases\amal-tracker-2.3.18-4110.aab`,
  the owner uploads it. Next upload needs **4111**. Next migration
  **0083** (0082 = challenge admin view and report log for the Effy
  panel, `docs/notes/amal-challenge.md` section 14). Build with the pinned Flutter 3.41.1
  (`D:\tools\flutter-3.41.1-pinned\bin\flutter`).
- Work happens in the worktree `.worktrees\challenge-v2` (branch
  `feat/challenge-v2`); the main checkout is on an older branch.
- Day 1 (12-10): 75 joined. Found: the leaderboard also sums days before
  the start (one user, fix 0081 prepared, not run); taps stop at a card's
  target, so extra reading counts only after raising it (expected). Details
  in the doc, sections 5 and 6.
- Open: check Play Console Crashes and ANRs for 4108/4109 (the Android 15+
  `SystemBars` NullPointerException of 4104 should be gone); after 16 Dec,
  results for the FB group and the week 2 plan with the owner.
- PRs are squash-merged, so a new PR branch from `.worktrees\challenge-v2`
  is rebased with `git rebase --onto FETCH_HEAD <last merged commit>` on the
  fetched `main`.

### Where things stood (2026-12-05)
- `main` holds everything up to 2.3.11+4103: #216 (section 117), #217 +
  #218 (challenge, section 118) and routine support (section 119; its PR
  #219 was merged into `feat/challenge-detail`, but the #218 squash on
  `main` already has the same code, checked 2026-12-05). Branch
  `release/2.3.12-hide-challenge` (section 120) hides the challenge card;
  merge it after the owner says ok.
- Play: 2.3.11+4103 is uploaded (challenge 6-12 Dec + routine support).
  2.3.12+4104 is built (AAB 2026-12-05 18:55, copy in
  `D:\work\Products\Amal Tracker\releases\amal-tracker-2.3.12-4104.aab`,
  checked: versionName 2.3.12, code 4104, no CHALLENGE_PREVIEW); the
  owner uploads it. The next upload needs 4105.
- **Flutter SDK:** every release is built with **Flutter 3.41.1**. On
  2026-12-05 13:02 the SDK in `D:\tools\flutter-3.41.1\flutter` was reset to
  3.50.2 on purpose, for another project (the owner). With 3.50.2 two help-page tests in
  `settings_expansion_smoke_test.dart` fail, and `flutter pub get` rewrites
  `pubspec.lock` (+ an `analysis_options.yaml` exclude list appears):
  never commit those. Build Amal Tracker releases with the
  pinned copy `D:\tools\flutter-3.41.1-pinned\bin\flutter` (a local clone
  at tag 3.41.1): `pub get --enforce-lockfile`, `analyze lib` clean,
  `flutter test` 1973/1973 on 2026-12-05.
- **Niyamah amal challenge:** the owner, 2026-12-05: it starts on **8 Dec**
  (not 6 Dec); rules and the exact week are decided "tomorrow" (12-06).
  Then: set the dates in `niyamahWeek1` (`amal_challenge.dart`), un-comment
  the two lines in `home_screen.dart` (section 120), check the rules with
  the owner, build 4105 before the start.
- Marketing 2026-12-05: the "10 lakh dhikr, Amal Challenge coming" video
  (`D:\amal challenges\week 1\videos\premium\out\amal-challenge-full-v3.mp4`)
  went out at 18:00 on the Page (reel 2961053990924715, link comment),
  the owner's profile (reel 1558818716267836, link comment), Instagram
  (bio comment), YouTube Shorts `FkPFo0tj0C0`; the share into the Niyamah FB
  group waits for admin approval. A scheduled FB reel opens by its link for
  admins before it is public (that caused a false alarm at 16:04).
- **Easier sign-in, proposed 2026-12-06 (not approved, not started):**
  - The owner's problem: turning off email confirmation invites fake
    sign-ups, but the confirmation link is hard for older users.
  - Also worth knowing: confirmation alone does not stop abuse. The SMTP
    allows 60 emails/h, so a flood of fake sign-ups can use them up, and
    then real users get no confirmation email.
  - Proposal, keeping confirmation on:
    (1) "Sign in with Google" as the main button (`google_sign_in` + Supabase
    `signInWithIdToken`, provider google). The email is verified by Google,
    there is no email to open, and fake accounts are costly. Owner setup:
    Google Cloud OAuth consent screen, a Web client ID (goes into
    `serverClientId` and Supabase's Google provider) and Android client IDs
    with the SHA-1 of the upload key AND of the Play app signing key (Play
    Console → App integrity). Then turn on the Google provider in Supabase.
    Check how Supabase links an existing email + password account with the
    same email.
    (2) Email sign-up sends a 6-digit code instead of a link. The
    "Confirm signup" email template gets `{{ .Token }}`, and the app calls
    `verifyOTP` with the code (check the current supabase_flutter API with
    Context7). The resend button of section 101 stays.
    (3) Guest mode stays as it is; sign-in is needed only for backup and
    the challenge.
  - Left out on purpose: CAPTCHA (clumsy on mobile, hard for older users).
    Add it only if abuse shows up.
  - Order the owner wants: challenge dates first (4105 before 8 Dec), then
    this; both can ship in 4105 if ready. Show the plan, wait for "হ্যাঁ".

### Where things stood (2026-12-04)
- Branch `fix/widget-no-location` holds 2.3.9 (section 115) and 2.3.10
  (section 116). `main` ended at 2.3.8 (#214) until that PR is merged:
  check with `git log --oneline -5 origin/main`. Commit message and PR body
  were in `Claude outputs\commit-2310.txt` / `pr-2310.md`.
- Play: 2.3.8+4099 and 2.3.9+4100 went out as 20 % staged rollouts
  (2026-12-01 / 12-02). 2.3.10+4101 is built (AAB of 2026-12-04 12:22,
  checked: versionName 2.3.10, no demo code) and waits for: 2.3.9 at
  100 %, the smoke test (`docs/notes/release-smoke-test.md`) plus the
  Bangla checks in `docs/notes/release-2.3.10.md`, then a 20 % rollout.
  The next upload needs 2.3.11+4102.
- Tests on 2026-12-04: flutter test 1953/1953, gradle unit tests green,
  `flutter analyze lib` clean, `untranslated.txt` empty.
- Decided 2026-12-04: city / district names (and GPS names) stay English;
  in-app account deletion later (plan first); the two customers of 2.3.6
  (reading sync, wrong password) confirmed fixed.
- Waiting: customer Kafi to confirm 2.3.10 (Bangla titles, countdown, other
  English spots); the user's sister's phone (squished UI on a OnePlus:
  probably large font/display size, no screenshots yet, phone not at hand).
- Full guide video (YouTube `17fNcKXDwL4`) project, recordings and reels:
  `D:\work\Products\Amal Tracker\videos\full-guide` (README.md there).
  Antigravity / Codex can make more with `.agents/skills/amal-guide-video`
  (tested 2026-12-04: good result, but it claimed a restore it had not
  done; check its claims). On Windows use `py -3.12`.
- Backlog, all in one place (2026-12-04; ask the user which to take up):
  - Features: in-app account deletion (Play asks; plan first); turn on
    mentor (`FeatureFlags.mentor`, server side live since 0068); app-wide
    undo (only the dhikr reset has one); teal + gold theme; full Quran
    (`docs/notes/claude_quran.md`, needs answers Q1-Q9); iOS steps 3-5
    (WidgetKit, AlarmKit, Screen Time) after the partner's first iPhone run,
    App Store needs account deletion and an Apple developer account.
  - Phone checks never done: 24-48 h with the app closed (window
    boundaries, widget marks, strong alarm rollover, open item 1); snooze
    survives reopening and a gentle reminder wakes after reboot (open item
    0); reliability page on a Xiaomi / realme phone and with a lock on;
    dua card "রুটিনে আছে" chip; sign-out still blocked after a good sync
    (capture `[sign-out] blocked:` with `Claude outputs\signout-log.ps1`).
  - Content: Bangla dua meanings are not scholar-reviewed.
  - Code to look at in its own PR: pulled daily amal / dhikr / reflection
    log updates set the local id to the server id (section 112); old
    branches `wip/full-screen-reminder-20260920` and the Hafs font branch.
  - Data: owner dashboard hour charts before 2.3.5 are 6 h late; the Play
    listing user count updates by itself.
  - `claude_security.md` (repo root, untracked): lock-strength notes from
    2026-11-28; move to `docs/notes/` or leave out.

### Where things stood (2026-11-30)
- `main` ends at #211 (this file). #210 is 2.3.6+4097. Check with
  `git log --oneline -12 origin/main`. Website `Arvi-Saleque/Effy-Tech`
  main ends at #97 (all Amal dashboard PRs merged).
- Play production: **2.3.7+4098** (2026-11-30); 2.3.8+4099 is the keyboard/screen-time hotfix (section 114, 20% staged rollout from 2026-12-01); 2.3.9+4100 = widgets without a location (section 115). Earlier: **2.3.6+4097** (released 2026-11-30, the Release
  dashboard shows it as most recent). The next upload needs 2.3.7+4098 or
  higher.
- The user (2026-11-30): "don't fix anything more now, write it all down,
  we work in a new session later". Start the next session by reading this
  section, then ask the user what to take up; nothing is in progress.
- Versions since 2.3.0: 2.3.1+4091 (104), 2.3.2+4093 (105), 2.3.3+4094
  (107-108), 2.3.4+4095 (109), 2.3.5+4096 (110), 2.3.6+4097 (112). The
  version codes jumped to 409x because test builds used 4085-4090.
- Supabase live: migrations up to **0075** (0071 dhikr/reading columns,
  0072 usage_daily, 0073 admin stats, 0074 usage time, 0075 no future
  client times). The next one is 0076. Live push function
  `sync_push_v1_phase9h_base` differs from the repo files: patch it by
  text replacement on `pg_get_functiondef` with an anchor check (0059,
  0071, 0075 show how).
- Owner dashboard: effytechbd.com/admin/amal-tracker (website repo
  `Arvi-Saleque/Effy-Tech`, section 108). Only owner emails see it; people
  only by random id.
- **Before every Play upload: `docs/notes/release-smoke-test.md` on a real
  phone (typing in sheets, sheets above the bar, counting, widgets), then a
  20 % staged rollout for a day.** 2.3.7 broke typing in every sheet and
  all tests passed (section 114). A change to anything shared (sheets,
  scaffolds, MediaQuery, theme, text fields, router) also needs a widget
  test that types into a real text field.
- How the user works now (keep it):
  - Replies in Bangla script; code, commands and commit messages English.
  - Plan first, then build after the user says yes.
  - Claude edits files through the device bridge (CRLF kept); the user
    runs git, flutter, gradle, adb and gh in PowerShell with full `D:`
    paths and `*> $log`; Claude reads the log (UTF-16: `iconv -f UTF-16`).
  - PowerShell 5.1 breaks `"` inside native arguments: give `gh pr create`
    a `--body-file`, never a body with quotes.
  - `Claude outputs\aab-install.ps1 -KeepData` builds, installs over the
    phone's data and takes a screenshot; wireless debugging address goes
    in `Claude outputs\phone-address.txt` (the port changes often). It
    says "AAB build fail" when Gradle found nothing to rebuild: check the
    AAB's versionCode and time, then run it with `-NoBuild`.
- Open (see "Open items" 2 too):
  - Watch Play's Release dashboard for 4097 crashes / ANRs (first days).
  - Checked 2026-11-30 16:05: `usage_daily` rows of 2.3.6 have
    `signed_in = true` (4 phones), so section 111 works. Query: `select
    app_version, signed_in, count(distinct install_id) from usage_daily
    where day >= current_date - 1 group by 1, 2 order by 1 desc, 2`.
  - Customers of 2.3.6: abdullahkafichowdhury (reading sync error,
    section 112) and hammadatikhasan650 (no account, "wrong password"):
    both confirmed fixed (2026-12-04). Earlier customer (items vanishing, section 110) said it is
    fixed; they had 4 copies of an Ayatul Kursi amal to delete.
  - Not changed on purpose (112): pulled daily amal, dhikr and reflection
    log updates set the local id to the server id. No harm seen; look at it
    in its own PR, not before a release.
  - In-app account deletion (Play asks for it): plan first.
  - Dashboard hour charts: data before 2.3.5 is 6 hours late (sent as
    Dhaka time read as UTC); the "Not signed in" count is right only from
    2.3.6.
  - Play listing shows 1K+ while the console counts 5,051 users on
    2026-11-27; Play updates it on its own, check in a week.

### Where things stood (2026-11-22)
- `main` ends at #197 (release 2.3.0+2085). Check with
  `git log --oneline -12 origin/main`.
- Play production: **2.2.2+2083** (2026-11-18, section 86: metadata sync
  fix, routine review fixes, habits, Dhikr page per-time counter).
- Next upload: **2.3.0+2085** (sections 87-103). Checklist and Play notes:
  `docs/notes/release-2.3.0.md`. Ask the user whether it is on Play yet
  before building another one; bump the build number for every upload.
- Merged since 11-18, one PR each: preset quick fixes (87), reminders by
  brother / sister and a sister's excused days (88), own message on any
  reminder (89), Tahajjud in the night's last third, Duha, sleep time
  (90), presets from the authentic list (91), day templates bring the
  regular amal (92), one Bangla spelling (93), cleanup (94), phone-test
  fixes PR A-E (95-99), release fixes and default Bangla (100), auth
  emails and sign-out (101), IndoPak removed (102), Bangla mode polish
  (103).
- Supabase live: migrations up to **0070** (0069 Duha routine time, 0070
  reminder tone values). The next one is 0071, written from fresh live
  function definitions. CLI: `npx --yes supabase@2`; when it answers
  "login role 403", add the history row in the SQL Editor (section 101).
- Open, from sections 100-101:
  - Phone check of 2.3.0 in both languages (`aab-install.ps1 -KeepData`,
    `shots.ps1`), then the production upload.
  - Dua card "রুটিনে আছে" chip: not seen on the phone yet.
  - Sign-out stays blocked with "কিছু পরিবর্তন এখনো sync হয়নি" after a
    good sync: capture `[sign-out] blocked: ...` with
    `Claude outputs\signout-log.ps1`.
  - The unsyncable dialog's "11টি": check whether section 103's Bangla
    digits fixed it.
  - Update the plan doc "আমল ট্র্যাকার — টেস্টের পরের পরিকল্পনা".
- Next candidates (ask the user): mentor flag on, app-wide undo,
  teal+gold theme (64), iOS after the partner's first iPhone run (66),
  the Quran feature (`docs/notes/claude_quran.md`, needs answers Q1-Q9).
- Waiting on the user (don't remind unasked): phone tests, scholar review
  of the Bangla dua meanings.

### Where things stood (2026-11-14)
- `main` ends at #160 (dua reader). Check with
  `git log --oneline -12 origin/main`. Since 11-01 everything below was
  built and merged:
  - Routine phases 2-6, one PR each (sections 35-48): goals and tasks,
    their sync, weekly review, focus timer, time stats, screen time, the
    four locks (salah, focus, sleep + DND, daily limits), mentor link,
    dashboard, assignments, hard mode.
  - Phone test fixes (49-59), widgets W1/W4/W5/W2 (60-63).
  - Release **2.1.0+64** sent to Play production on 2026-11-10 as a full
    rollout (64). Mentor is hidden behind `FeatureFlags.mentor = false`.
  - Release **2.2.0+2078** built for production on 2026-11-15 (74):
    reading/fonts, settings redesign, routine one-time-at-a-time, dua
    reader, dhikr session. Bump the build number before the next upload.
  - iOS port steps 1-2 (66, #145-#154): nothing has run on an iPhone yet.
  - Jamaat times page and "jamaat first" core reminders (67, #155).
  - Sun path and by-time view on Dhikr and Reading, routine reorder fix,
    Arabic name popup (68, #156).
  - "লেখা ও পড়া": fonts, app text size, easy reading, settings redesign
    (69, #157/#158).
  - Routine redesign: one time at a time (70, #159), dua reader (71, #160).
- Merged since: dhikr session (section 72, #161).
- Merged: item metadata sync fix (section 82, #172).
- Merged: routine review fixes (section 83), routine habits (84, #174),
  Dhikr page per-time counter (85, #175).
- Now (2026-11-18): branch `release/2.2.2` (section 86): 2.2.2+2083 to
  production with #172-#175. Sections 73-81 were done on their own branches.
- Next candidates (ask the user): settings leftovers (open item 00), next
  release items (64: mentor flag on, app-wide undo, teal+gold theme), iOS
  after the partner's first iPhone run (66), the Quran feature
  (`docs/notes/claude_quran.md`, needs answers Q1-Q9).
- Supabase live: migrations up to 0068 (mentor server side is live). The
  next one is 0069, written from fresh live function definitions.
- Waiting on the user (don't remind unasked): phone tests, scholar review
  of the Bangla dua meanings. (The IndoPak font licence item ended with
  the IndoPak removal, 102.)

### Where things stood (2026-11-01)
- `main` has the app flow rework (sections 32-34): Amal back on the bottom
  bar with the sun path (#94, #95); routine time registry, schema 30 and
  migration 0061, applied live (#96); My Day merged into Routines (#97);
  built-in time editing (#98); items in own times (#99); every "when"
  picker with own times (#100); time reminders (#101); automatic routine
  reminders (#102); templates, Before sleep, Home matching, tour (#103).
  Check with `git log --oneline -12 origin/main`.
- Version still `2.0.5+60`; AABs of these steps were built for Play
  internal app sharing only. Ask before the next upload; bump the build
  number for every upload.
- The user postponed phone tests of all of this. Do not remind them
  unasked. When they test, the main things to look at: the routine page
  (times, items, own times, day switcher), New time sheet, editing a
  built-in time, reminders and automatic reminders (notifications, their
  buttons, tap opens Routines), the Amal page sun path with own times.
- Test suite on 2026-11-01: 1462 pass. `kaza_repository_test` "first Kaza
  bootstrap ..." used to fail on days 1-6 of a month: it used the last day
  of the previous month, which is still editable then, so the sweep rightly
  left it. The test now takes the day before `monthEndSweepCutoff` (branch
  `fix/kaza-bootstrap-test-date`).
- 2026-11-01: the user asked to finish every remaining routine phase
  (2b sync, 2c weekly review, 3a focus timer, 3b time stats, 4 screen time,
  5 strict mode, 6 mentor), one PR per phase. Phase 2a (goals and tasks on
  the phone, schema 31) is section 35. Phone tests go to the tester.

### Where things stood (2026-10-29)
- `main` has the whole day planner Phase 1 once PR #92
  (`feat/day-planner-reminders`, 1c-2) is merged. Check with
  `git log --oneline -6 origin/main`: the newest commits should be 1c-2
  (#92), 1c-1 (#91), 1b (#90), 1a (#89). If #92 is not there, the user
  merges it first.
- Version `2.0.5+60`. +60 was only built for Play internal app sharing,
  never uploaded to a Play track. Ask before the next upload; bump the build
  number for every upload.
- Supabase live project: migrations up to **0061** applied (0059 on
  2026-10-27, 0060 day planner sync on 2026-10-29, 0061 routine times on
  2026-10-31). The next migration is 0062 and must be written from fresh
  live function definitions (0061 changed `sync_push_planner_v1` and
  `sync_push_v1_phase9h_base`, and added `sync_routine_slot_valid`).
- Full Flutter test suite green on 2026-10-29: 1412/1412. `flutter analyze`
  on `lib/src/features/day_planner`: no issues. (A full-project analyze
  also reads the ignored folder `Amal_Reminder_Defaults_Update_Patch/` in
  the repo root and reports ~100 errors from it; that folder is not part
  of the app. The user may move it out.)

### What the session of 2026-10-29..11-01 did (friend's PC, friend's account)
1. Day planner Phase 1 finished and merged (1b #90, 1c-1 #91, 1c-2 #92),
   handoff #93.
2. The user found the routine page and "My Day" overlapping. Research and
   three plans in a claude.ai doc ("Amal Tracker: app-এর flow নতুন করে
   সাজানো", tab "সময় ব্যবস্থা"), a design canvas ("আমল ও রুটিন: নতুন
   খসড়া", approved). User decisions: Amal back on the bar, My Day merged
   into Routines keeping every routine control, sun path for the Amal page,
   times work like blocks (ready-made + own), one home for every fact,
   editable built-in windows, empty built-ins hidden, time + item
   reminders, deleting an own time moves its items to "any time", other
   days on the routine page view-only, automatic reminders off by default.
3. Built and merged, one PR per step (sections 32-34): #94 bar, #95 sun
   path, #96 registry + schema 30 + migration 0061 (applied live), #97
   merge, #98 built-in time editing, #99 items in own times, #100 pickers,
   #101 time reminders, #102 automatic reminders, #103 templates, Before
   sleep, Home matching, tour.
4. Tester guide: `docs/notes/test_plan_flow_rework.md` (also a claude.ai
   doc "Tester নির্দেশিকা: আমল পাতা, রুটিন আর রিমাইন্ডার" in the user's
   account). Sections A-M with steps and expected results, a bug report
   template and the known limits.
5. Known limits left on purpose (in section 34 too): automatic reminders
   have no native wake fallback; the Friday move of After Dhuhr is not
   applied to its reminders; Home smart rules do not know own times; "Back
   to default" of Before sleep uses the code default, not the sleep-based
   one; an old Play build that edits an item's times can drop a `time:` key.
6. Things learned on this PC: Claude's device shell sees CRLF files as
   modified unless `git -c core.autocrlf=true` is used (the user's Windows
   git does not); deleting a file is the user's `git rm` in the commit
   block; `kaza_repository_test` "first Kaza bootstrap" fails before 12:00
   Dhaka on the 1st of a month (open item 0b); the user works in the
   Claude desktop app on the PC (a PushNotification goes to the phone).

### What the session of 2026-10-28..29 did (friend's PC, friend's account)
1. Feature plans merged (#85): `docs/notes/dynamic_routine_claude.md` (day
   planner, focus, screen time, strict mode, mentor) and
   `docs/notes/claude_quran.md` (full Quran).
2. Quranic dua small tasks: partial-ayah label (section 26), Quranic
   references from one list and no transliteration on Quranic text anywhere
   (section 27, #87, #88).
3. Day planner, the new bottom tab "আমার দিন" (plan section 10 of
   `dynamic_routine_claude.md`):
   - 1a (#89, section 28): categories, time blocks fixed or tied to a
     prayer, repeat days, timeline with prayers and routine amal,
     done/partial/skipped, DB schema 29. Amal moved to "আরও".
   - 1b (#90, section 29): sync of the three planner tables, migration 0060
     (applied live), schemaVersion 2 for pull and bootstrap with fallback.
   - 1c-1 (#91, section 30): five day templates, Home "now running" card.
   - 1c-2 (#92, section 31): block reminders through the existing reminder
     system, following the block when it moves.
4. Rules learned in this session (also in "How the user works" below):
   never suggest `flutter run`; planner colours only from theme tokens; live
   Supabase function bodies have CRLF line ends.

### Waiting (the user decides when; don't remind unasked)
- Phone tests, all together later: the +56..+59 items, 1b two-phone sync,
  1c-1 and 1c-2 (checklists at the end of sections 29, 30, 31), and the
  whole flow rework (`docs/notes/test_plan_flow_rework.md`). Nothing goes
  to a Play production release before the two-phone tests.
- Bangla meanings of the duas are not scholar-reviewed (see the dua list
  below). Postponed.
- (Done since: Phases 2-6 are sections 35-48; this bullet and the next are
  kept as history.) Planner Phase 2 (goals, milestones, tasks, weekly
  review) starts only when the user says so. The flow rework before it is done (#94-#103). Since My
  Day merged into Routines, Phase 2 tasks attach to routine times (own
  times are `plan_blocks` rows; a task can reference the block id), goals
  likely get their own page or a section of the routine page (ask).
- Later phases (plan in `docs/notes/dynamic_routine_claude.md` section
  10): 3a focus timer, 3b time stats, 4 screen time (usage access), 5a-5c
  strict mode (needs a prototype, overlay/usage/DND permissions and a Play
  declaration), 6a-6c mentor mode (server tables, RPC, RLS).

### How to start planner Phase 2 (when the user asks)
(Done on 2026-11-01..02, sections 35-48. The sync recipe in step 4 is still
the way to add any new synced table.)
1. Read `docs/notes/dynamic_routine_claude.md`: 3.1 (goals and tasks), 5.1
   (tables `goals`, `goal_milestones`, `plan_tasks`), section 10 (Phase 2 =
   `feat/goals-tasks`, then 3a focus timer, 3b time stats, ...).
2. Ask the user's decisions first (one AskUserQuestion), for example: where
   goals live (a section of My Day or their own screen), whether a task
   belongs to one block, the weekly review day (Friday?), whether
   milestones are optional, due dates/estimates now or with the focus timer.
3. Split like Phase 1: 2a on the phone only (schema 31, domain, UI, tests),
   2b sync, 2c weekly review. Keep each PR small.
4. For 2b follow the 1b recipe in section 29: ask the user for a fresh CSV
   export of `pg_get_functiondef` for every `sync_%` function, write 0062
   from it (normalize CRLF before matching anchors), test on a local
   Postgres with those definitions, and the user runs it in the SQL Editor
   only with their consent. Register the new tables everywhere 1b lists
   (SyncTableNames, SyncableTable, registry, Phase6/Phase7, local mappings,
   conflict resolver, bootstrap models/mapper/applicator/coordinator,
   restore gate and audit, sign-out guard, adoption service) and update the
   table-list tests.

### Continuing on another machine or account
- Paths: the user's own laptop `D:\Amal-Tracker\Amal-Tracker` (toolchain on
  `D:\tools`); the friend's PC, since 2026-11-14
  `D:\work\app development\Amal-Tracker\Amal-Tracker` (earlier
  `D:\work\app development\Amal-Tracker-project\Amal-Tracker`). On any
  other machine ask for the path first.
- `flutter gen-l10n` formats its output with `dart format`, which reads
  `flutter_lints` from the pub cache. On a fresh copy it crashed
  ("PathNotFoundException ... flutter_lints-6.0.0\lib\flutter.yaml") and
  left the generated files unformatted (a huge diff). Run `flutter pub get`
  first, then `flutter gen-l10n` again.
- First steps of a new session: the user runs `git status` (local changes
  on that machine? ask before touching them), `git checkout main`,
  `git pull`, `flutter pub get`, then
  `flutter test 2>&1 | Out-File -Encoding utf8 "Claude outputs\start-test.log"`;
  Claude reads the log, then this file's "Where things stand" and sections
  32-34. Generated files (drift `*.g.dart`, l10n) are committed, so no
  build_runner run is needed after a pull unless a table changes.
- Another Claude account sees none of the friend's account's memory or
  claude.ai docs; everything needed is in this file and `docs/notes/`.
- Claude's shell on the user's machine has no Flutter and cannot delete
  files, so git checkout/pull/commit and every flutter/dart command are
  run by the user in PowerShell (Claude gives the block, reads the log).
  Claude edits the source files directly.
- Generated l10n files are committed. After adding ARB keys either run
  `flutter gen-l10n` or update the three generated files the same way
  (keys appended at the end, `String` placeholders).
- Release signing and `.env.release` are on the laptop (and were on the
  friend's PC for the +60 AAB). Never print or copy them.

**How the user works (their saved preferences)**
- Reply in Bangla (Bengali script). One step at a time.
- Every PowerShell block starts with `cd <full project path>` (laptop:
  `D:\Amal-Tracker\Amal-Tracker`; ask for the path on a new PC).
- Never suggest `flutter run`. For a phone test, give the release AAB
  build command; the user installs it through Play internal app sharing.
- UI must follow the app's theme: colours only from the theme tokens
  (`context.tokens`, section accents, `primaryAccent`/`secondaryAccent`/
  `textMuted`), default buttons; no hard-coded colours (the user rejected
  the first planner UI for this).
- Long outputs go to a log Claude reads itself:
  `... 2>&1 | Out-File -Encoding utf8 "Claude outputs\<name>.log"`.
- When a branch is ready, give the GitHub compare/PR link. The user squash
  merges and deletes the branch. Don't open the compare link again (that
  made the empty duplicate PRs).
- Never put PDFs, videos or `Claude outputs/` in the repo.
- Never print, copy or commit `android/key.properties`,
  `android/app/upload-keystore.jks`, `.env.release`, `local.properties` or
  any Supabase key; only compare hashes. Expected upload certificate
  SHA-256: `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
- Supabase: no migration on the live project without the user's consent.
  Write migrations from the live function definitions the user pastes
  (repo copies of `sync_push_v1` are stale).
- Claude's shell on the user's machine can't delete files; git can leave
  `.git/*.lock` files. Move them aside, don't delete without asking.

**Not in git** (the user carries them separately)
- Release signing (`upload-keystore.jks`, `key.properties`) and
  `.env.release`: only for release builds, ideally on the user's own
  machine.
- `Claude outputs/quran-uthmani.txt` (Tanzil Uthmani text; download again
  from tanzil.net when the Quran feature starts).

**Open small tasks from the Quranic dua audit**
- Partial-ayah label: done (section 26). "পুরো আয়াত দেখুন" was dropped
  for now (user's decision); the full ayah comes with the Quran feature.
- Bangla meanings are not scholar-reviewed (review_status: draft 198,
  needs_review 115, needs_scholar_review 203, pending_review 221). Only 63
  name a translation source. The user decides: an alem reviews them, or a
  licensed translation is used (QuranEnc Zakaria, see the Quran plan).
  Postponed by the user on 2026-10-28 (later).
- Decided 2026-10-28: Quranic text never shows a transliteration (section 27).
- Left as is on purpose: `is_featured` (491 entries) is read nowhere in the
  code; the three empty categories never show (books are built from the
  entries; `dua_category_quranic_message` is used by the Messages filter);
  the 4.2 MB seed as a JSON asset would mean async seeding, not worth it now.

## Working with the user

- **Language:** always reply in **Bangla, in Bengali script** (not Banglish).
  English technical terms are fine. Code, commits and code comments stay in English.
- The user is the app's owner and the only developer. They work on two machines
  (their PC and another laptop) from the same repo.
- **Git:** do **not** commit, push, open PRs or delete branches unless the user
  asks. Usually the user runs `git push` and merges PRs themselves on GitHub
  (squash merge). Make a branch off `main` per fix
  (`fix/...`, `feat/...`, `chore/...`), then give the user the exact commands to run.
- **Never** copy, print, commit or upload `android/key.properties`,
  `android/app/upload-keystore.jks`, `local.properties` or the Supabase keys.
- Do not delete files unless asked.
- If the user says "just review", only review. Change nothing.
- UX preference: as little nagging as possible (few prompts, sensible snoozes).
- `.agents/AGENTS.md` says "always make a zip at the end of a task". That rule
  comes from an older workflow and the user hasn't used it lately. Ask before
  following it.
- `CLAUDE.local.md` is an old, one-off audit prompt. It is not current
  instructions.

## The project

- Flutter **3.41.1**, Dart, Riverpod 3, Drift/SQLite (local DB is the source
  of truth, offline-first), Supabase for cloud backup/sync. Android-first app
  on Google Play. An iOS port is under way (section 66).
- Repo: `github.com/Arvi-Saleque/Islamic-Amal-Tracker-v2`. Branches: `main`
  (release), `wip/full-screen-reminder-20260920` and
  `feature/update-arabic-font-hafs` (old work, not in releases yet).
- Version in `pubspec.yaml`: **2.3.0+2085** (release 2.3.0, sections 100-103; +2084 was the first 2.3.0 build; +2083 = 2.2.2, production since 2026-11-18, section 86; +2082 = 2.2.1, Meta app events, section 81; +2078 = 2.2.0, section 74; the build number jumped from 64 because local test builds 2065-2077 were installed on the test phone, so Play's update installs over them; +64 = 2.1.0, section 64; Play had 2.0.5+55 before it; +63 = excused prayers and the strict-lock/widget fixes; +62 = password rule 12+/capital/digit and app icons, section 53; Supabase Auth set to "Letters and digits" on 2026-11-03; +61 = all routine phases 1a-6c-2 (planner, focus, screen time, strict locks, mentor) plus the first phone-test fixes, sections 49-52; +60 = Quranic dua label/cleanup and the day planner 1a-1c, internal sharing only; +59 = Quranic text from Tanzil, fonts, dua/message split; +58 = audit batch 6: sync Y2/Y3/Y8/Y9, A10, S8; needs Supabase migration 0059 for Y2; +57 = audit batch 5; +56 = audit batch 4 + default-on Durood/Istighfar; +54/+55 were local AABs built with CLI overrides; +53 = app audit batch 3, prayer/kaza; +52 = app audit batch 2, two-phone sync; +51 = app audit batch 1, DB schema 28; +50 = tapping a full-screen Durood/Istighfar notification opens the screen; +49 = "both together in 1 min" preview button for promo screenshots; +48 = Durood & Istighfar banner + full-screen option; +47 = Durood & Istighfar reminders; +46 = reminder audit #8–#12; +45 = new reminder texts; +44 same-minute reminders and went to internal testing) (+42 went to internal testing on
  2026-10-20; +43 adds the alarm-clock fix for full-screen reminders). Bump the build number (+43, …) for every Play upload.
- Features: `lib/src/features/` → app_guide, auth, day_planner, dua, home,
  onboarding, partner_sharing, prayer, profile, reminders, routines,
  settings, smart, stats, tracker, widgets.
- Android native code: `android/app/src/main/kotlin/com/amaltracker/app/`
  (alarms, reminders, home-screen widgets in `widgets/`).
- The Windows checkout has CRLF line endings. Use `git -c core.autocrlf=true …`
  when running git from a Linux shell over the same folder.
- Second machine (laptop, set up 2026-10-19): toolchain lives on `D:\tools`
  (Flutter 3.41.1 git clone, JDK 17 Temurin, Android cmdline-tools SDK, no
  Android Studio; `GRADLE_USER_HOME` and `PUB_CACHE` also on D:). Full suite
  there: Flutter 1199/1199, Android 319/319, debug APK builds. Claude's Linux
  shell on that machine has no Flutter, so the user runs flutter/gradle in
  PowerShell and Claude reads the log.

### Build, run, test

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # if DB/models changed
flutter gen-l10n                                           # if .arb files changed
flutter test                                               # full suite is green on main
flutter analyze
cd android && ./gradlew :app:testDebugUnitTest             # Android/Kotlin unit tests
```

Release (the Supabase values come from the user, never hard-code them):

```
flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Shortcut (laptop): the two values live in `.env.release` in the repo root
(ignored by `.env.*` in `.gitignore`, never commit or print it), so the build
is `flutter build appbundle --release --dart-define-from-file=.env.release`.

→ `build/app/outputs/bundle/release/app-release.aab` → Play Console internal
testing → production. Signing uses `android/key.properties` +
`android/app/upload-keystore.jks` (local only). The user's test phone has
several Google accounts. The tester account must be the one used in the Play
Store to get internal-test builds.

## What has been done (Oct 2026)

Full write-up (Bangla) lives in the claude.ai project docs
`prayer-time-fix-report.md` and `prayer-time-audit.md`. Short version:

### 1. Prayer times: one offline source (PR #40, v2.0.3+39)
- AlAdhan API and the 6-month cache are gone. Every screen, reminder, widget
  and auto-missed check uses `OfflinePrayerCalculator.forSettings`
  (`lib/src/features/prayer/data/offline_prayer_calculator.dart`, Dart `adhan`).
- Default: Karachi + Hanafi, with the **Bangladesh ihtiyat preset**: Fajr +2,
  Sunrise −1, Dhuhr +3, Asr 0, Maghrib +4, Isha +2. It matches the Islamic
  Foundation Dhaka timetable within +1 min (golden test in
  `test/features/prayer/offline_prayer_calculator_test.dart`). Users can
  change the offsets in settings.
- Window/fiqh rules (`prayer/domain/prayer_window_resolver.dart`):
  - Isha window ends at the Islamic midnight, then Tahajjud runs until Fajr.
  - Fard deadlines: Fajr→sunrise, Dhuhr→Asr, Asr→Maghrib, Maghrib→Isha,
    Isha/Witr→next Fajr.
  - Forbidden times are 15 min (the user's decision).
- `prayer_anchor_time.dart`: one helper for reminder anchors ("Isha end" =
  next date's Fajr).
- Timezone contract: `PrayerTimeSettings.timezone` /
  `DailyPrayerTimes.timezone` hold an IANA name. Empty means the device clock.
  Use `prayerWallClockDateTime` for conversions.
- Reminders: a 7-day window, refreshed on app start, day change and resume.
  On the last day at 9 pm a soft "open the app once" notification fires.
- Days the app wasn't opened are back-filled as missed (kaza), max 90 days
  (`prayer_missed_days_backfill.dart`).
- Bug fixed: Umm al-Qura/Qatar have no Isha angle, which crashed the calc
  (`ishaAngle ??= 0`).

### 2. Prayer widget calculates by itself (option B)
- Android uses `adhan-java 1.2.1`. The app writes an "engine config" JSON
  (`HomeWidgetDataContract.prayerEngineConfigKey`, a private key, cleared on
  sign-out). From then on the widget builds each day's snapshot natively,
  even if the app is never opened. Kotlin code is in `widgets/prayer/`
  (`PrayerTimeEngine`, `PrayerWindowResolver`, `NativePrayerSnapshotBuilder`,
  `PrayerEngineConfig`, `ClockFormat`).
- **Parity test:** after changing prayer calculation or window rules,
  regenerate the fixture and run both sides:
  `UPDATE_PRAYER_PARITY_FIXTURE=1 flutter test test/features/widgets/prayer_widget_parity_fixture_test.dart`,
  then the Kotlin `PrayerWidgetParityTest`.

### 3. Widget stays current while the app is closed (PR #41/#42, v2.0.4+40)
- The "remaining" countdown is a `Chronometer` (the launcher ticks it).
- Refresh alarms are re-armed on every render
  (`PrayerWidgetRefreshScheduler.ensureScheduled`).
- `updatePeriodMillis = 30 min` fallback.
- The receiver handles TIME_SET, TIMEZONE_CHANGED and
  SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED.
- **Reliability prompt** (`widgets/application/reliability_prompt.dart`,
  `presentation/reliability_prompt_sheet.dart`): asks for exact alarm,
  battery unrestricted, and auto-start on aggressive brands.
  - Shown only to users with the prayer widget or prayer reminders.
  - Shown once per installed build, and right when the widget is added.
  - "Later" snoozes for 7 days, at most 3 times. "Don't show again" is final.
  - Also reachable from Settings.

### 4. Repo cleanup (PR #43, 2.0.4+41)
- Old notes moved to `docs/notes/`, stale files removed, `.gitignore`
  tightened, and the old remote branches deleted.

### 5. 30-second refresh gap fixed (PR #45)
- Native and Dart used to drop refresh times less than 30 s away, right after
  cancelling all alarms. So a render just before a boundary left it with no
  refresh. Now every time `> now` is kept (`alarmTimes()` in Kotlin, plus
  `prayerWidgetTransitionTimesMillis` in Dart), with tests on both sides.
- Not released yet. It ships with the next build (+42).

### 6. Laptop fixes (PR #46, #47, #48; 2026-10-19)
- #46 `fix(widget)`: `_lastScheduleSignature` is set only after
  `invokeMethod` succeeds (and cleared before a cancel), so a failed native
  call is retried. `HomeWidgetUpdateService` takes an optional `isAndroid`
  for tests. Test: `test/features/widgets/home_widget_schedule_retry_test.dart`.
- #47 `fix(fonts)`: `pubspec.yaml` used `assets/fonts/arabic/...` for 4 fonts
  while git has `assets/fonts/Arabic/` (worked on Windows only).
- #48: this file and `docs/notes/claude-work-log-2026-10.md`.
- Verified on the laptop: `flutter test` 1202/1202, analyze clean on the
  changed files, debug APK builds. No Kotlin change.
- Not released yet; ships with +42 together with #45.

### 7. Night Isha in the app's widget snapshot (PR #51, 2026-10-19)
- `buildPrayerDaySnapshots` (`prayer_widget_snapshot_service.dart`) never
  recognised the early-morning night window (12:00 AM → Fajr): it compared the
  window start (a `TZDateTime`) to a plain `DateTime` with `==`, which is
  always false. So after midnight, whenever the app had written the snapshot,
  that window offered **today's** Isha/Witr instead of yesterday's, and a
  widget mark there landed on the wrong day. All users were affected; the
  native (Kotlin) snapshot was already right. Fix: compare instants with
  00:00 on the location's clock. Test:
  `test/features/widgets/prayer_widget_night_isha_test.dart` (empty zone and
  `Asia/Dhaka`). Laptop: `flutter test` 1204/1204.
- Lesson: never compare `TZDateTime` and `DateTime` with `==`; use
  `isAtSameMomentAs`.
- Widget timezone (device zone ≠ location zone), re-checked and closed: the
  window midnight is the location's 00:00 on both sides (Dart resolver and
  Kotlin `PrayerWindowResolver`), so they agree. The earlier idea of moving
  the native midnight to the device zone was wrong and is dropped. The only
  difference left is the cut-off of the refresh list (Dart: device midnight,
  native: location midnight); harmless, because `PrayerWidgetRefreshScheduler`
  always adds the device midnight too.
- #50 and #52 are empty duplicate merges of #49 and #51 (no file changes).

### 8. Reminder audit fixes (PR #54–#57, 2026-10-19)
Audit report: project doc `claude/reminder-audit-2026-10.md`. Fixed:
- #54 (audit #1): switching a disabled reminder back on scheduled nothing,
  because the list's old rule (`isEnabled == false`) was passed to the
  schedulers. `toggleReminderEnabled` now returns the stored rule and the
  controller schedules that. Test: `reminder_toggle_schedule_test.dart`.
- #55 (audit #3): Dismiss/Snooze on the strong alarm's notification buttons
  were stored as `com.amaltracker.app.ACTION_DISMISS/SNOOZE`, which Dart
  dropped, so they counted as "ignored". Kotlin now stores DISMISS/SNOOZE
  (`AlarmActionReceiver.eventNameFor`), and Dart also accepts the old names.
  Tests: `native_action_event_names_test.dart`,
  `AlarmActionReceiverEventNameTest`.
- #56 (audit #4): accepting a smart suggestion (late completion, bundling)
  reset tone, mission and title keys. New
  `ReminderRepository.updateFixedTimeReminderTime` changes only the time.
  Test: `reminder_update_time_test.dart`.
- #57 (audit #6): archiving a tracker item left its prayer-relative
  (gentle/silent) notifications for up to 7 days. The archive controller now
  also calls `cancelPrayerRelativeRuleForDays`.
- Laptop: Flutter 1214/1214, Kotlin 321/321, analyze 0 errors.
- #58–#65 are empty duplicate merges (the compare link was opened again after
  a squash merge). Harmless. After merging, delete the branch and don't
  reopen its compare link.
- Not released yet; ships with the next build.

### 9. Exact-alarm grant and missed alarms after boot (2026-10-19)
- Audit #5: `ExactAlarmGrantWatcher` + app-wide
  `exactAlarmGrantRescheduleProvider` (`reminders_providers.dart`, watched in
  `amal_tracker_app.dart`). On every resume it reads the exact-alarm
  permission; when it went from denied to allowed it reschedules all fixed
  reminders and forces the prayer window. The last value is kept in
  SharedPreferences (`reminders.exact_alarm_allowed_last_known`), so a grant
  made while the app was closed is noticed on the next start.
  `ExactAlarmPermissionNotifier.requestPermission` no longer reschedules (it
  ran before the user had decided). Test:
  `exact_alarm_grant_watcher_test.dart`.
- Audit #7 (user's decision): after boot, a missed strong alarm rings only if
  it is at most 60 minutes late, and only the latest one per rule. Older or
  later misses are marked STALE in the ledger and dropped
  (`MissedAlarmRecoveryPolicy`, used in
  `NativeAlarmScheduler.rescheduleAllActiveAlarms`). Test:
  `MissedAlarmRecoveryPolicyTest`. Dropped alarms are not recorded in the
  smart statistics (there is no "missed" lifecycle type yet).

- Merged as PR #66 (exact alarm) and #67 (boot limit); #68/#69 are empty
  duplicates.

### 10. Fixed-time strong alarms roll forward by themselves (2026-10-20)
- Audit #2, the user's idea. Before, Flutter scheduled 7 occurrences and only
  refilled them on a cold start or an in-app dismiss, so a daily strong alarm
  could stop after a week.
- Now every time a fixed-time strong alarm fires (`AlarmReceiver`), or is
  found missed after a reboot (`rescheduleAllActiveAlarms`), native code
  schedules the same wall-clock time one week later
  (`FixedStrongAlarmRollover` + `NativeAlarmScheduler.scheduleNextWeekOccurrence`),
  copying title, labels, tone and mission. Only payloads with
  `scheduleType == fixed_time` and ids `<ruleId>_<yyyy-MM-dd>_<HH-mm>` roll;
  prayer-relative, snoozed and test alarms don't. A cancelled rule can't come
  back: the receiver only fires for occurrences still scheduled, and
  `cancelStrongAlarm` removes every occurrence including the rolled ones.
- Flutter schedules strong alarms for the next 7 days
  (`fixedStrongAlarmScheduleWindowDays`,
  `nextFixedReminderOccurrencesWithinDays`) instead of 7 occurrences, so
  daily and weekly rules both keep exactly one week ahead.
- Tests: `FixedStrongAlarmRolloverTest`, `strong_alarm_window_test.dart`.
- Merged as PR #70. Laptop: Kotlin 333/333; Flutter 1222/1224 at 00:18 local
  (two time-of-day flaky tests, see Open items), all green when rerun by day.

### 11. Core reminder defaults and onboarding scheduling (2026-10-20)
- User's decisions: core Dhuhr is fixed **13:00** (was 14:00), core Maghrib is
  **+5 min** after start (was +10). The 8 core reminders stay always on and
  can't be disabled (intended). Spelling in Bangla: "ইশা", "আযকার".
- Constants in `reminder_repository_core_defaults.dart`. A one-time migration
  (`migrateLegacyCoreReminderDefaults`, flag
  `reminders.core_defaults_v2_migrated` in sync metadata) moves rules that
  still carry the exact old default; other values are untouched. Called from
  `reminderStartupProvider`, which also cancels the old 14:00 notifications.
- Onboarding (guided) now schedules the preset's fixed-time reminders right
  away (`OnboardingController._scheduleFixedTimeReminders`); before, they
  waited for the next cold start.
- Test: `core_reminder_defaults_migration_test.dart`.
- Next (planned): reminder titles/bodies in bn+en with the day's prayer
  times, snooze title, reschedule on language change; then same-minute
  collisions (Android notification group + a warning in the reminder sheet,
  strong alarm wins). Presets are reworked later, one by one, with the user.

### 12. Silent/Gentle full-screen reminders (2026-10-20, user feedback)
- New delivery modes `silent_full_screen` / `gentle_full_screen`
  (`DeliveryModeCapabilities`, `deliveryModeFromValue` in
  `database_enums.dart`). In the reminder sheet they are a "full-screen"
  switch on top of Silent/Gentle. Ported from the old
  `wip/full-screen-reminder-20260920` branch (native files almost as is, Dart
  rewritten on current main; that branch is otherwise not merged).
- Native: `NativeFullScreenReminderScheduler` (own AlarmManager alarms,
  persisted, restored on boot; past-due <= 60 min fires, older dropped;
  cancelled on sign-out), `FullScreenReminderReceiver` (posts a notification
  with a full-screen intent; fixed-time occurrences roll one week forward via
  `FixedStrongAlarmRollover`), `FullScreenReminderActivity` (over the lock
  screen; Back only closes it), `FullScreenReminderActionReceiver`
  (dismiss/snooze 10 min/open -> `NativeReminderEventStore`, Dart records
  lifecycle only). Flutter local notifications are only a fallback when
  native scheduling fails.
- User setting "screen turns on / stays off" (`FullScreenReminderSettings`,
  native prefs, method channel `get/setFullScreenWakeScreen`), card
  `FullScreenReminderSettingsCard` on the Reminders settings page with a
  instant preview (`previewFullScreenReminder`: opens the same screen right
  away, buttons only close it, Gentle plays the short sound) and a 20-second
  lock-screen test. Reached from Settings -> Ibadah & Device -> "রিমাইন্ডার
  সেটিংস" (that page was unreachable before). The reminder sheet's
  full-screen switch has the same instant preview. Reliability prompt asks for the Android 14+
  full-screen permission when a full-screen reminder is in use.
- New installs: the 5 core prayer reminders default to Gentle full-screen
  (seed + `verifyCoreReminders`); existing users keep their mode.
- **Server:** `supabase/migrations/0058_full_screen_reminder_delivery_modes.sql`
  adds the two values to `sync_push_v1`'s delivery_mode allowlist. Apply it on
  Supabase before releasing a build with this feature, otherwise pushes of
  these rules are rejected (`invalid_enum`).
  **Applied on 2026-10-20** to the "Amal Tracker" project (ref
  `xwrbmnsswxaytatzvhnh`) with `npx supabase db push --linked` from the
  laptop (Supabase CLI runs through `npx` there; remote history 0001-0058).
- Tests: `full_screen_delivery_mode_test.dart`, seed check in
  `core_reminder_defaults_migration_test.dart`, Kotlin
  `FullScreenReminderPayloadTest`.

### 13. Same-minute reminders (2026-10-20, branch feat/reminder-collisions)
- `reminder_same_minute_policy.dart`: fixed-time reminders at the same minute
  make one sound. Rank Strong > Gentle full-screen > Gentle (tie: older
  rule); the others are scheduled quietly (Gentle -> silent, Gentle
  full-screen -> silent full-screen), only when the louder rule covers all
  their days. Prayer-relative reminders are not part of this.
- `ReminderNotificationService.scheduleReminder` / `cancelReminder` re-check
  the other rules at that minute (`_refreshSameMinuteCompanions`, in-memory
  `_sameMinuteQuietedRuleIds`; startup reschedule rebuilds it).
- Reminder sheet warns when another fixed-time reminder rings at the chosen
  minute, with a "5 min later" button (never blocks saving).
- Full-screen screen queues reminders that fire while one is shown
  ("এরপর আরও Nটি রিমাইন্ডার আছে"); dismiss/snooze/back shows the next.
- Test: `reminder_same_minute_policy_test.dart`.
- Notification texts decided by the user: project doc
  `claude/notification-texts-decisions.md` (to implement next).

### 14. Reminder texts (2026-10-20, branch feat/reminder-messages)
- Texts decided by the user: project doc `claude/notification-texts-decisions.md`
  (Bangla; English written by Claude). Spelling: ইশা, আযকার, যিকির, জামাত,
  যোহর, জুমু'আ.
- `reminder_message_text.dart`: `coreReminderBody` (Fajr/Dhuhr/Asr/Maghrib
  bodies end with "ওয়াক্ত শেষ হতে বাকি {remaining}" when the window end is
  known, else a plain variant; Isha has none), `formatReminderRemaining`,
  `prayerWindowEndAt`, `jamaahReminderBodyText`, `countdownPrayerFor`.
- `resolveTitleAndBody(rule, notifyAt:, windowEnd:, jamaahAt:)`: body order =
  user note, preset text (descriptionKey), core text, jamaah time, default
  "সময় হয়েছে, সম্পন্ন হলে ট্র্যাকারে চিহ্ন দিন।" for the user's own reminders.
- Countdown: flutter notifications get a chronometer + `timeoutAfter`
  (`detailsForMode(countdownTo:, notifyAt:)`); native full-screen gets
  `windowEndMillis` (notification chronometer + timeout, big countdown on
  the screen; rolled weekly occurrences shift it by a week). Fixed-time Dhuhr
  reads prayer settings through `prayerSettingsReader` (provider-injected).
- Onboarding Balanced and Daily Amal pack reminders now store titleKey /
  descriptionKey so their texts follow the app language (new rules only).
- Snooze title "আবার মনে করিয়ে দিচ্ছি: {title}"; strong-alarm mission label
  localized.
- Test: `reminder_message_text_test.dart`.

### 15. Onboarding preset reworked (2026-10-20, same branch)
- Before: no preset choice on screen; every guided onboarding silently
  applied "Balanced" (14 English-named items, 7 fixed-time reminders, fake
  progress, Masnun duas in routines).
- User's decisions: ONE preset ("যিকির ও কুরআন": SubhanAllah 33,
  Alhamdulillah 33, Allahu Akbar 34, Astaghfirullah 100, Durood 100, Quran
  10 min, Hadith 1-2, Tafsir 10 min, Surah Yasin after Fajr, Waqiah after
  Maghrib, Mulk before sleep), **no reminders**, no pre-filled progress,
  names in the app language (`onboardingPresetItems(preset, l10n)`), nothing
  done for existing users. The 8 core reminders are the only defaults.
- Finish step: "কীভাবে শুরু করবেন?" with the preset card (full preview of
  what it adds) and "নিজে সাজাব" (manual, adds nothing). Preset is
  pre-selected.
- `OnboardingStarterPreset` has one value (`dhikrQuran`, setting value
  `dhikr_quran_surah`); `OnboardingPresetService` no longer needs the
  reminder repository. The Daily Amal surah pack in the tracker is unchanged.

### 16. Reminder audit #8–#12 (2026-10-20, branch fix/reminder-audit-low, 2.0.4+46)
All 12 audit findings are now fixed. Laptop: Flutter 1268/1268, Kotlin 345/345.
- #8 Standard snooze rings once (no `matchDateTimeComponents`). Rescheduling
  an enabled rule (`_scheduleReminderOnly` → `_cancelReminderOnly(keepSnooze:)`)
  keeps a pending snooze: plugin id baseId+999, its standard wake
  (`cancelStandardWakesForRule` `keepNotificationId`) and full-screen snoozes
  (`cancelFullScreenReminder` `keepSnoozed`; snooze occurrence ids are
  `<ruleId>:<millis>`, `NativeFullScreenReminderScheduler.isSnoozeOccurrence`).
  Disable, delete, archive and edit still drop it.
- #9 The strong-mode plugin fallback notification has no Dismiss/Snooze
  buttons (native has nothing to act on then); tapping opens the app. Button
  taps from old notifications are still handled.
- #10 Native events are one JSON per line (`NativeReminderEventStore.joinEvents`,
  `remainingAfterAcknowledged`). Dart `splitNativePendingEvents`
  (`native_pending_events.dart`) also reads old `;`-joined strings and glues
  back a `;` inside mission text.
- #11 Standard wakes store a `StandardWakeSpec` (JSON per notification id);
  `BootReceiver` calls `NativeAlarmScheduler.rescheduleStandardWakes`
  (future ones re-armed, past ones dropped). Device timezone change:
  `DeviceTimeZoneChangeWatcher` + `deviceTimeZoneRescheduleProvider` (watched
  in `amal_tracker_app.dart`, last zone in SharedPreferences
  `reminders.device_timezone_last_known`) sets `tz.local` and reschedules all
  reminders. A manual clock change needs nothing (alarms are absolute).
- #12 Daily/weekly plugin payloads carry `repeat` (`reminderRepeatDaily` /
  `reminderRepeatWeekly`); `_recordLifecycleForMetadata` files events under
  `forLatestRepeatAtOrBefore(eventAt)`.
- Tests: `reminder_audit_low_test.dart`, `native_pending_events_test.dart`,
  `reminder_repeat_occurrence_test.dart`,
  `device_timezone_change_watcher_test.dart`; Kotlin
  `NativeReminderEventStoreTest`, `StandardWakeSpecTest`.

### 17. Durood & Istighfar interval reminders (2026-10-20, branch feat/dhikr-interval-reminders)
User's design: per kind on/off, every N minutes (presets 30–180, custom
15–240), from Fajr start until bedtime (default 22:00), sound or silent,
up to 3 quiet slots, "Recited" adds 11 (editable) to the tracker, both at the
same minute = one notification, "Not today" button, nothing within 10 min of
a prayer start. Default off.
- Native (no 7-day window, one alarm at a time, re-armed on every fire):
  `DhikrIntervalPlanner` (pure, `DhikrIntervalPlannerTest`), `DhikrIntervalConfig`
  (JSON from Dart, labels pre-rendered), `DhikrIntervalScheduler` (prefs
  `iam_dhikr_interval`, `setExactAndAllowWhileIdle`, notification id 7301,
  channels `iam_dhikr_silent_v1` / `iam_dhikr_durood_v1` / `iam_dhikr_istighfar_v1`),
  `DhikrIntervalReceiver` (fire, DONE, NOT_TODAY, TIME_SET, TIMEZONE_CHANGED,
  exact-alarm permission). Fajr/prayer starts come from the prayer engine
  config (`PrayerTimeEngine`); no location → Fajr 05:00. Boot →
  `BootReceiver`; sign-out → `clearForSignOut`. MainActivity:
  `setDhikrIntervalConfig`, `getDhikrIntervalNextFire`,
  `previewDhikrIntervalReminder`.
- "Recited" appends an `increment_dhikir_count` event with `amount` to the
  Dhikir widget queue (`AmalWidgetActionEvent.amount`,
  `WidgetActionEvent.amount`); `WidgetActionSyncService` applies it on the
  next start/resume.
- Dart: `dhikr_interval_settings.dart` (model, synced app_settings keys
  `dhikr_interval.durood` / `dhikr_interval.istighfar`),
  `dhikr_interval_service.dart` (save, tracker item reuse/create, native push),
  `dhikr_interval_providers.dart` (`dhikrIntervalNativeSyncProvider`, watched
  in `amal_tracker_app.dart`: pushes on settings change, sync, locale,
  resume), UI `DhikrIntervalSettingsCard` in Settings → রিমাইন্ডার সেটিংস.
- Shown as a banner (high-importance channels `_v2`; the old `_v1` ones are
  deleted) while the phone is in use. Optional per kind "full screen on the
  lock screen" (`fullScreen`): `setFullScreenIntent` → `DhikrIntervalActivity`
  (buttons Recited / Not today / Close; wakes the screen per
  `FullScreenReminderSettings`). The preview opens the screen directly.
  Added in 2.0.4+48 after the user tested +47.
- Audio: both kinds use `gentle_beep_once` until the user's files arrive. To
  add them: put `durood_reminder.*` / `istighfar_reminder.*` in `res/raw`,
  change `DhikrIntervalScheduler.soundRes`, bump the two audio channel ids.
- Tests: Kotlin `DhikrIntervalPlannerTest`, `DhikrIntervalConfigTest`; Dart
  `dhikr_interval_settings_test.dart`, `dhikr_interval_service_test.dart`,
  `widget_action_event_amount_test.dart`.

### 18. Full app audit, batch 1 (2026-10-21, branch fix/app-audit-batch1, 2.0.4+51)
Audit report (Bangla, 48 findings, IDs A/D/S/P/Y/H/W): project doc
`claude/app-audit-2026-10.md`. Batch 1 fixed:
- A1: Home used the amal items of the date picked on the amal screen.
  `dailyAmalItemsForDateProvider(date)` now feeds `amalDailyProgressProvider`.
- A2: `updateTrackerItem` nulls what it is not given; the amal and reflection
  edit sheets now pass description/target/unit/metadata of the item.
- A3: multi-slot items (`after_fajr,after_isha`) lost every routine on edit.
  `RoutineSlot.listFromValue` / `firstFromValue` / `replaceInList` +
  `TrackerRepository.moveTrackerItemRoutineSlot`: a single-slot picker moves
  only the slot it showed; "none" removes all. Used by the amal sheet, amal
  dashboard, reading/reflection menus, reflection sheet and the dua bridge.
  Dua "completed" no longer clears routines (`addDuaToRoutine(updateSlot:)`).
- H2: daily reflection and self-correction were one row per item/day. Lookup
  is now by type, every self-correction is a new row, unspecified muhasabah
  fields are kept (`_keepUnlessPassed`), pull dedupe matches the type,
  day detail shows both. **DB schema 28**: `gunah_logs` rebuilt without
  UNIQUE(tracker_item_id, log_date); partial unique index
  `uq_gunah_logs_item_day_type` (not for self_correction). Test:
  `gunah_logs_schema28_migration_test.dart`.
- D2: the synced dhikr-interval setting stores the item's remoteId;
  `pushToNative` resolves it to this phone's local id (archived → none);
  pushes again when dhikr items change. Widget events resolve local or remote
  ids (`resolveTrackerItemLocalId`); unknown ids are dropped, not retried.
- D1: Kotlin `DhikirWidgetDataStore.appendOrMerge` merges taps on the same
  item/day/source into one entry (cap 500).
- W: `WidgetActionSyncService` re-reads each queue and removes only the
  amounts it handled (`pendingWidgetEventsAfterHandled`), so taps made during
  a sync stay.
- P1: auto-missed and the Jumu'ah switch on a synced prayer row keep it
  synced with its version (`_withDeviceChangeMetadata`), so the next user
  edit is not a base-version-0 conflict.
- Laptop: Flutter 1299/1299, Kotlin 364/364, analyze 0 errors.

### 19. Full app audit, batch 2: two-phone sync (2026-10-21, branch fix/app-audit-batch2, 2.0.4+52)
Client-only; no Supabase change.
- Y1: `Phase7SyncRemoteApplier._canApplyRemote` also accepts local_only rows.
  For a signed-in user those are only device placeholders (today's prayer
  rows, kaza trackers, auto-missed marks); guest data is adopted as pending
  before any pull. Pending rows stay protected.
- Y4: a setting created on two phones: the never-synced local copy
  (`lastSyncedAt == null`, other remote id) takes the server row's id and
  version, keeps its own value and re-pushes; the refused ops are replaced
  (`_adoptServerSettingIdentity`). app_settings primary key is `key`.
- Y5: after an accepted push, later ops of the record keep their order:
  `SyncOutboxDao.rebasePendingOperationsAfterAccepted` /
  `rebasedBaseVersion` (server version + distance between local bases).
- Y6: kaza tracker/log user edits store their counter change in the outbox
  payload under `_localDelta` (`SyncLocalDelta`; stripped in
  `PendingSyncOperation.toJson`). `SyncConflictResolver._resolveCounterRow`
  adds the change to the server values, folds later ops of the row into the
  retry and keeps the delta for further conflicts. Ops without a delta (the
  month-end move of missed prayers, deletes, older ops) stay server-wins.
- Test: `test/core/sync/audit_batch2_sync_test.dart`. Laptop: Flutter
  1308/1308, analyze 0 errors (no Kotlin change).
- Not done here: Y2 (server natural-key upsert without version check, needs a
  Supabase migration), Y3 (guest adoption duplicates defaults).

### 20. Full app audit, batch 3: prayer and kaza (2026-10-21, branch fix/app-audit-batch3, 2.0.4+53)
- P2: the missed-days back-fill also checks the last logged day (opened in
  the morning only, its later prayers stayed "not marked"). That day is not
  counted in the return value.
- P3: the month-end move into the kaza balance only takes days that can no
  longer be edited: cutoff = the earlier of the month start and the first
  editable day (`monthEndSweepCutoff`). 27–30 Sep wait until 4–7 Oct.
- P4: switching Jumu'ah tracking: a marked Dhuhr (prayed/kaza) becomes
  "Dhuhr prayed instead", not "missed"/"prayed Jumu'ah"; back to Dhuhr,
  Jumu'ah = prayed on time in congregation, Dhuhr instead = alone
  (`jumuahStatusForMarkedDhuhr`, `fardStatusForMarkedJumuah`).
- P5 (user's decision): a missed Jumu'ah is a Dhuhr kaza: swept into the
  dhuhr tracker and counted in the kaza dashboard (`isMissedForKaza`).
- P8: the kaza dashboard and the sweep skip soft-deleted prayer rows.
- Test: `test/features/prayer/jumuah_kaza_batch3_test.dart`, back-fill test
  updated. Laptop: Flutter 1314/1314, analyze 0 errors (no Kotlin change).

### 21. Full app audit, batch 4 + default-on Durood/Istighfar (2026-10-21..26, branch fix/app-audit-batch4, 2.0.5+56)
Prayer scoring is unchanged on purpose (user's rule): jamaat 1, alone 0.5,
kaza 0.3, excused as before. Home only reuses the stats calculation.
- S3: `homeDailyProgressProvider` = `homeDaySummaryProvider(date)` (stats
  `DayDetailRepository.watchDay(...).summary`); "steps" = its completedCount.
- D3: `addDhikrCount` without a target uses `defaultDhikrTargetCount`
  (today: the item's current target; earlier days: the log's).
- D4: adding never lowers a count above a lowered target.
- D5: Kotlin `DhikirWidgetDataStore.readCurrentSnapshot` rolls a stale
  snapshot to today with counts 0 (`rolledOverSnapshot`).
- D7: routine progress uses `dhikrTargetFor` like the dhikr screen.
- S2: `PeriodStatsRepository._withFullCurrentStreak` continues the current
  streak before the period (up to a year, frozen days cached). Best streak
  stays period-scoped.
- S4: stats `_loadActiveItems` uses the tracker rule (item archived during a
  day does not count that day).
- H3: reflection screen looks up active items too before creating one.
- H4: smart context pending count includes partial amal.
- H6: `AuthNotifier` invalidates `partnerSharingControllerProvider` on sign-out
  and login.
- H5: live DB already uses `p_connection_id` / `p_accept` (checked by the user
  on 2026-10-21); repo migration 0053 is stale, do not re-apply it.
- Default-on reminders (user request, first drafted with ChatGPT's patch, then
  reworked): `DhikrIntervalSettings` defaults enabled, every 30 min, until
  22:00, sound, full screen, 11/tap; decode keeps an explicit false and treats
  a missing field as the default. Nothing is written at startup (a persisted
  default would be pushed over a cloud setting by the Y4 adoption). With no
  Durood/Istighfar item native gets `dhikrIntervalPendingItemId(kind)` and
  `WidgetActionSyncService` makes the item when "Recited" is first applied
  (`resolvePendingTrackerItemId`). The native sync provider runs only after
  onboarding. The earlier `initializeMissingDefaults` was removed.
- Home error test: Riverpod 3 retries failed providers, so the test disables
  retry (`ProviderContainer(retry: ...)`).
- Tests: `test/features/audit_batch4_test.dart`, Kotlin
  `DhikirWidgetRolloverTest`, reminder service/settings tests. Laptop:
  Flutter 1325/1325, Kotlin 366/366, analyze 0 errors in app code.

### 22. Full app audit, batch 5: the low ones (2026-10-26, branch fix/app-audit-batch5, 2.0.5+57)
- D8: `DhikrTasbihCounter` callbacks may return a Future; on failure the shown
  count goes back and a snackbar says it was not saved
  (`dhikrCountSaveFailed`).
- D9/A8: writing to a soft-deleted dhikr/daily-amal/reading log clears
  `deletedAt`; reading no longer inserts a second row for the day.
- D10: "Recited" bumps the Dhikir widget count at once
  (`optimisticallyIncrementCount(amount)`).
- P7: an excused fard/Jumu'ah leaves its sunnah and witr unmarked (not missed).
- A6: presets' "already added" checks all active items, not the picked day.
- A9: new items get max sortOrder + 1.
- Y7: dua_user_states pull keeps unsent local rows (protected like others).
- H7: only the latest friend-stats request may show its result.
- H8: suggestions cover the Dhuhr and Tahajjud windows; keywords match whole
  words ("am" no longer matches "salam").
- H9: onboarding presets add their routines to an existing item instead of
  replacing them.
- S7: the partner snapshot's dhikr % is the average of each dhikr's progress,
  like the user's own stats (was a total completed/target ratio).
- S8: the unused streak providers now get the full streak through S2.
- Left on purpose: A10 (widget may lag a minute after very fast toggles),
  Y8 (permanently rejected ops retry forever; tied to the sign-out guard),
  Y9 (a failed post-pull reminder rebuild is not retried; the pull cursor
  has moved on). Y2 needs the live push function (repo copies may be
  stale, see H5) before a migration is written; Y3 needs pull-before-push
  matching of default rows after guest adoption.
- Test: `test/features/audit_batch5_test.dart`. Laptop: Flutter 1325 + 4
  new, Kotlin 366/366.

### 23. Full app audit, batch 6: the rest of sync (2026-10-26, branch fix/app-audit-sync-y2-y3, 2.0.5+58)
- Y2 (server): migration `0059_sync_natural_key_conflicts.sql`, written from
  the LIVE function definitions (repo copies are stale). It patches the live
  `sync_push_v1_phase9h_base` and `sync_push_v1` by text replacement (like
  0058) and adds `sync_natural_key_twin_id()` (execute revoked from
  anon/authenticated). For requests with `schemaVersion >= 2`, an upsert or
  delete whose natural key (item+day, prayer+day, prayer, dua) already
  belongs to a row with another id becomes a conflict with
  `resolutionHint: natural_key_conflict` and that row as serverPayload,
  instead of a silent `set id = excluded.id` takeover. Old app builds send no
  schemaVersion and keep the old behaviour. Applied to the live project on
  2026-10-27 and checked (base and wrapper patched, helper not executable by
  `authenticated`). Note: `dhikr_logs_user_dhikr_item_remote_local_date_key`
  is on `dhikr_item_id` despite its name (the migration's first check caught
  it; nothing changed on that failed run).
- Y2 (app): `SupabaseSyncPushClient` sends `schemaVersion: 2` and falls back
  to the old request for the rest of the run if the server answers
  "unsupported schemaVersion" (so rollout order does not matter).
  `SyncConflictResolver._adoptServerRecordId` gives the local row and its
  queued uploads the server row's id, then the normal per-table merge runs.
  A delete, or a write onto a row the other phone deleted, is re-sent as it
  is with the server's version.
- Y3: fresh guest adoption sets `SyncMetadataKeys.pullBeforePushPending`.
  The engine holds pushes (`SyncPushRunResult.heldForFirstPull`) until one
  full pull, then `AdoptedDefaultsMerger` keeps the account's default tracker
  categories, default reminder categories and core reminders, moves local
  references to them, deletes the guest categories, retires guest core rules
  (disabled, deleted, local_only, so the rebuild cancels their alarms), drops
  their queued uploads and rewrites remote ids in other queued payloads. The
  startup coordinator pushes right after that pull. Per-page reminder
  rebuilds wait for the merge (the duplicate repair would otherwise switch
  off the account's copy). `repairMissingDefaultCategories` skips deleted
  rows.
- Y8: server refusals are stored as `server_rejected:<code>: <msg>`. After 5
  they are "unsyncable" (`SyncRetryPolicy.isUnsyncable`): retried once a day.
  If only unsyncable work blocks sign-out, `signOut()` returns
  `SignOutResult.unsyncableChanges`; `runSignOutFlow` asks and signs out with
  `discardUnsyncableChanges: true`. Privacy-guard retry cleanups always
  discard them (already signed out remotely).
- Y9: `PostPullReminderRebuild` keeps `post_pull_reminder_rebuild_pending`
  until a rebuild reports success; the engine's new `postPullRunHandler`
  retries it after every finished pull.
- A10: `HomeWidgetUpdateService.syncAndRefresh` runs once more after the
  running refresh when asked again meanwhile.
- S8: Home streak and `currentStreakProvider` use the Stats rule
  (`PeriodStatsRepository.loadCurrentStreak` / `watchCurrentStreak`);
  `watchAmalStreak` removed.
- 0b: the two midnight-flaky tests now use the service's own clock / local
  calendar days.
- Tests: `test/features/audit_batch6_test.dart`, sign-out tests in
  `auth_notifier_test.dart`, schemaVersion fallback in
  `supabase_sync_push_client_test.dart`. Laptop: Flutter 1343/1343, analyze
  0 errors. No Kotlin change.

### 24. Quranic duas: authentic text, fonts, dua/message split (2026-10-27, branch fix/quran-text)
- Audit: project doc `claude/quran-dua-audit-2026-10.md`.
- Every Quranic entry's `arabic_uthmani` (and the literal entries'
  `arabicText`) now comes verbatim from the Tanzil Uthmani text
  (`Claude outputs/quran-uthmani.txt`, not committed; license: verbatim,
  credit tanzil.net), cut to the entry's span; excerpts that skip part of an
  ayah keep "…". This fixed 27 corrupted texts (Bangla/Latin letters inside
  ayahs, typos like المسول for الرسول, a repeated phrase in 59:18).
  `arabic_source` says Tanzil. Done with a one-off script (`~/qfix` on the
  laptop VM), not in the repo.
- IndoPak text is kept only where it matches the ayah word for word; 140
  entries have `arabic_indopak: ""` (their IndoPak toggle is hidden).
- Metadata keys from an old find/replace are back: `ayah_start`, `ayah_end`,
  `is_full_ayah`, `ayah_context_*`, `review_status`, `reviewed_by/at`;
  `surah_number` merged into `surah_no`; English fields say "Allah". Entry
  ids are unchanged on purpose (favourites reference them).
- 6 wrong `juz_no`/`index_id` fixed (25:23-24, 39:38, 51:50-56).
- New `kind` (`dua`/`message`) decides the book: 151 duas (was 99; Musa
  20:25-28, Adam 7:23, Zakariya, Ibrahim and other rabbana duas were in
  Messages). `_isQuranicDua` reads `kind`, falls back to dua_type.
- Fonts: `Hafs` is `hafs.18.ttf` (from the old Hafs branch; the woff2 file
  is no longer referenced). `QuranArabicText.fontFamilyFor`: Uthmani
  default Hafs, Amiri Quran, Scheherazade; IndoPak uses `QuranIndopak`
  (only that font has the IndoPak text's private-use marks; Noorehuda and
  Hafs show boxes). `DuaL10nHelper.entryArabicFontMode` uses the Uthmani
  font when an entry has no IndoPak text. Labels: "ইন্দোপাক লিপি",
  "মুসহাফ (হাফস)", "আমিরি কুরআন", "শাহারাজাদ".
- Topic filter matches whole words (prefix) with a new "Trust in Allah"
  topic; "General" went from 157 to about 45.
- Seed: `duaContentVersion` (2) in sync_metadata `dua_content_version`;
  existing dua rows are rewritten only when it changes, for every
  collection. Bump it whenever `dua_entry_seed.dart` changes.
- `DuaL10nHelper.metadataOf` caches per entry object.
- Arabic search also matches with the mushaf's missing alifs ignored
  (`العالمين` finds `ٱلْعَـٰلَمِينَ`).
- Sign-out keeps `dua_content_version` with the device id (installation
  data, not account data).
- Test: `test/features/dua/quran_text_test.dart`. Laptop: full suite green
  after the two fixes, analyze 0 errors.

### 25. Stats: excused prayers and Jumu'ah, routine totals (2026-10-27, branch fix/stats-excused-jumuah)
User's decisions S5 and A5 (this changes the prayer rule of section 21 only
for excused):
- S5: an excused fard or Jumu'ah scores 0 and is left out of the prayer
  total, so it does not lower the % and a fully excused day (e.g. menses)
  has no prayer part and keeps the streak. Jumu'ah is 2 fard rakats, Dhuhr
  instead of Jumu'ah 4. Jamaat 1, alone 0.5, kaza 0.3 unchanged. One place:
  `stats/data/prayer_stats_rules.dart` (`isPrayerExcused`,
  `countablePrayers`, `isPrayerCompletedForStats`, `prayerStatsScore`,
  `prayerFardRakats`), used by the day summary, calendar, period repo and
  the day detail card (new `DayRecordStatus.excused`, label "ছাড়"). The
  prayer screen and widgets still treat excused as handled (not stats).
- A5: a yes/no amal has one log per day, so ticking it in one routine marks
  it in every routine it is in (kept, user's choice). The overall routine
  total counts it once (`overallRoutineTotals` in `routine_helpers.dart`);
  a dhikr/reading with a per-routine target still counts per routine.
- Tests: `test/features/stats/prayer_stats_rules_test.dart`,
  `test/features/routines/routine_overall_totals_test.dart`. Laptop: full
  suite 1359/1359, analyze no new errors.

### 26. Partial-ayah label on Quranic dua cards (2026-10-28, branch feat/partial-ayah-label)
- The reference on the dua card, index row and detail sheet gets a label for
  the 187 entries with `is_full_ayah: false` (checked against the Tanzil
  text: the flag is right for all 737): "· অংশ ১/৩" / "Part 1 of 3" when the
  ayah is split into several entries, otherwise "· আয়াতের অংশ" / "Part of
  an ayah". `DuaL10nHelper.ayahPartLabel` / `withAyahPartLabel`.
- Seed: `ayah_part_no` / `ayah_part_count` on 28 entries of 13 split ayahs,
  numbered by where the excerpt sits in the ayah. 7:23, 7:151 and 9:4 are not
  numbered: one entry lies inside the other, so they show "আয়াতের অংশ".
  `duaContentVersion` = 3.
- No "পুরো আয়াত দেখুন" button (user's decision).
- Test: `test/features/dua/quran_text_test.dart` (group "ayah part label").
  Friend's PC: full suite 1362/1362, analyze no new issues.

### 27. Quranic references and no transliteration (2026-10-28, branch fix/quranic-dua-cleanup)
- `reference_text`, `reference_text_en`, `surah_name_bn`, `surah_name_en` of
  all 737 Quranic entries are rebuilt from `surah_no`/`ayah_start`/`ayah_end`
  and the one surah name list in `quranic_dua_filter_helper.dart`
  (`_surahNamesBn`/`_surahNamesEn`), ranges with "-". Fixed on the way:
  Persian digits in 4 references ("৩:۹২"), 57:28 said 28 instead of 28-29,
  2 Yusuf entries named "ইউনুস", 142 entries without an English reference,
  mixed spellings (আল-বাকারা/আল-বাকারাহ, আলে/আলী ইমরান, ...).
  `duaContentVersion` = 4.
- User's rule: Quranic text never shows a transliteration.
  `DuaL10nHelper.isQuranicText` (Quranic books by book_id or category, or an
  English source naming the Quran/a surah: the 6 ayahs in the Ahmadullah
  collection incl. Ayatul Kursi). `entryTransliteration` checks it before the
  Bangla overrides (`dua_rabbana_atina` used to leak through them). Search
  still matches the hidden transliteration (helps Banglish queries).
- Ayahs whose source names a hadith or book are listed by id in
  `DuaL10nHelper._ayahEntryIds` (user's yes, 2026-10-28, branch
  fix/masnun-ayah-transliteration): Masnun 29-31 (riding, boat, vehicle;
  43:13-14, 11:41), Ahmadullah #2 (the three Quls) and #3 (9:129). Hadith
  dhikr that only contain a Quranic phrase (e.g. "wa huwa 'ala kulli shay'in
  qadir") keep their transliteration. Found by matching every non-Quranic
  entry's Arabic against the Tanzil text.
- The `sourceReference` column of the 90 Quranic entries written out by
  hand in the seed now equals `reference_text_en` too.
- Test: `test/features/dua/quran_text_test.dart` (groups "references",
  "no transliteration for Quranic text").
  Friend's PC: full suite 1365/1365, analyze no new issues.

### 28. Day planner, phase 1a (2026-10-28, branch feat/day-planner-core)
Plan and phases: `docs/notes/dynamic_routine_claude.md` section 10.
- New bottom tab "আমার দিন" (`AppSection.myDay`, route `/my-day`, appended
  last in both enums: branch index = enum index). Bar: Today, Prayer,
  Dhikr, My Day, More; Amal moved to More.
- `lib/src/features/day_planner/`: `domain/plan_block_time.dart` (anchors,
  `resolvePlanBlockSpan`, `PlanRepeat`, prayer spots 20 min / Jumu'ah 60),
  `domain/day_plan.dart` (`buildDayPlan`, night blocks carried into the
  next morning), `domain/life_category.dart` (8 built-in categories in
  code), `data/day_planner_repository.dart`, `presentation/` (screen,
  block editor, category dialog).
- DB schema 29: `life_categories` (user categories only), `plan_blocks`,
  `block_day_statuses` (unique index `uq_block_day_statuses_block_day`).
  Rows are `local_only`, no sync yet (1b). Cleared on sign-out.
- Do not release 1a without 1b (sign-out would lose unsynced planner data).
  1b is section 29.
- Tests: `test/features/day_planner/`,
  `test/core/database/day_planner_schema29_migration_test.dart`, sign-out
  test; older migration tests now expect user_version 29.

### 29. Day planner sync, phase 1b (2026-10-28, branch feat/day-planner-sync)
- Server: `supabase/migrations/0060_day_planner_sync.sql`, written from the
  LIVE function definitions of 2026-10-28 (CSV export of `pg_get_functiondef`
  for every `sync_%` function). Creates `life_categories`, `plan_blocks`,
  `block_day_statuses` (RLS, server_version and updated_at triggers; unique
  (user_id, block_id, day); no FK from status to block). New
  `sync_push_planner_v1` (revoked from anon/authenticated) handles planner
  push ops: same checks and response as the reminder branch, payload key
  allowlist, enums (anchors, status), natural-key conflict for a second
  status of the same block and day. Text-patches `sync_phase6_row_state`
  (table list), `sync_push_v1` (routes planner ops), `sync_pull_v1` and
  `sync_bootstrap_restore_v2` (schemaVersion 2 also returns the planner
  tables; old builds send none / 1 and reject unknown tables, so they get
  exactly what they got before). Tested on a local Postgres 16 with the
  live definitions: create, replay, version conflict, natural-key conflict,
  validation, pull/bootstrap gating, delete, other user, grants; re-run is
  a no-op. Applied to the live project on 2026-10-29 (SQL Editor, user's
  consent); the check query was all true, helper not callable, 3 tables.
  Lesson: live function bodies have CRLF line ends (made from Windows
  files) and the CSV export drops the CR, so a first run stopped at anchor
  1 (nothing changed); the patch helper now normalizes CRLF first. Test
  text patches against CRLF bodies too.
- App: pull and bootstrap send schemaVersion 2 and fall back to the old
  request on "unsupported schemaVersion" (rollout order does not matter).
  `DayPlannerRepository` writes and queues each change in one transaction
  (`SyncWriteIdentity`; a guest stays local_only). New categories and
  blocks get id == remoteId; references are still mapped by
  `PlannerSyncRefs`. `planner_sync.dart`: payloads, `PlannerRemoteWriter`
  (pull, bootstrap and conflict writes; only synced local rows are
  overwritten, unlike other tables where local_only means placeholder),
  `adoptLocalPlannerRows` (fresh sign-in adoption, and on every already
  attached sign-in for rows made by 1a builds). Conflicts: local delete
  wins, otherwise server wins; `block_day_statuses` is a natural-key table.
  Registered in SyncTableNames, SyncableTable, registry, Phase6/Phase7
  lists, local mappings, bootstrap models/applicator/coordinator, restore
  gate/audit lists and the sign-out unsynced-work guard.
- Tests: `test/features/day_planner/planner_sync_test.dart`; table-list
  tests updated (sync_foundation, offline_first_architecture).

### 30. Day planner extras, phase 1c-1 (2026-10-29, branch feat/day-planner-extras)
1c is split (user's choice): 1c-1 templates + Home card (no server change),
1c-2 block reminders.
- Templates: `domain/plan_templates.dart` (school/college, university, office
  job, madrasa, freelancer; titles in bn and en in code, not ARB). Applying
  one saves ordinary blocks titled in the current language
  (`DayPlannerRepository.addTemplateBlocks`); nothing is replaced. The sheet
  (`sheets/template_sheet.dart`) lists the blocks with today's times; blocks
  whose title already exists start unticked. Opened from the empty state
  and from "Template" next to the timeline title. Every template block
  keeps clear of the prayer spots and of the other blocks on every weekday
  (test checks summer, winter and fallback times; lunch/qailulah skip
  Friday because of Jumu'ah).
- Home: `HomePlannerCard` (in the day_planner feature) after the prayer
  card: the running block with "then X at T", or the next block; no space
  at all when nothing is left today. Shares `PlannerNowCard` with My Day.
  `DayPlan.nextAfter` added.
- 1c-2 decision: block reminders go through the existing reminder system
  (alarm/full-screen options, listed with the other reminders): a
  `custom` reminder whose target id is the block id, so old builds still
  ring it. Limits to show in the block sheet: prayer-tied reminders ring
  every day (no weekday choice) and sunrise-tied blocks get no reminder.
- Phone checklist (later, with 1b): pick a template, untick one, add; apply
  it again (existing ones unticked); Home card while a block runs, between
  blocks, and after the last block (card gone); tap opens My Day.

### 31. Day planner block reminders, phase 1c-2 (2026-10-29, branch feat/day-planner-reminders)
- A block reminder is an ordinary `custom` reminder rule with target id =
  block id (`presentation/block_reminders.dart`); no new table, no
  migration, old builds ring it, it shows in the reminder list. The block
  sheet has a Reminder section: add (opens the usual `ReminderSheet` set to
  the block start), change, remove; a new block shows "Save and add a
  reminder"; one-off blocks get none.
- Follow rule (`followBlockReminder`, on block save): the reminder keeps its
  distance from the block start (`domain/block_reminder_time.dart`:
  `blockReminderLead` / `blockReminderAt`; fixed minutes wrap at midnight),
  takes the new title, and the new weekdays when its days still equalled
  the block's. A reminder the user tied to another anchor keeps its time.
  Prayer-relative reminders have no weekdays in the reminder system, so a
  prayer-tied block's reminder rings every day (noted in the sheet). A
  block that becomes one-off, or is deleted, loses its reminder. Reminder
  errors never fail the block save. Sunrise works as an anchor.
- Timeline cards show a bell when the block has a reminder that is on.
- Phone checklist (later): add a reminder 10 min before a prayer-tied block,
  it rings; move the block, the reminder moves; rename, title follows;
  delete the block, the reminder is gone from the list; second phone gets
  the reminder through sync.
- Phase 1 (1a-1c-2) is done. Phase 2 (goals, milestones, tasks, weekly
  review; new sync tables and a migration) waits until the user says to
  start; ask their decisions first. Phone tests of 1b-1c-2 are pending
  too (sections 29-31); don't remind them unasked.

### 32. App flow rework, step 1 (2026-10-31, branch feat/flow-amal-tab)
Plan: `docs/notes/app_flow_plan.md` (decisions, steps, open questions for
step 3). The user's decisions: bar = Today, Prayer, Amal, Dhikr, More (Amal
back on the bar, My Day moved to More next to Routines); Routines and My
Day merge into one page called "রুটিন" that keeps every routine control;
routine slots become "times" like planner blocks (the 9 built-in slots as
ready-made times plus the user's own, fixed or prayer-tied); the Amal page
gets a "sun path" header (prayer dots with progress rings, the sun's
position now) instead of tabs, switching between the list and a by-time
view. Mockups: claude.ai Design canvas "আমল ও রুটিন: নতুন খসড়া" on the
user's account (approved). Step 1 = the bar change in `app_shell.dart`
only.

### 33. Amal sun path, flow step 2 (2026-10-31, branch feat/amal-sun-path)
- `daily_amal/widgets/sun_path/amal_sun_path_card.dart` replaces the
  progress summary card at the top of the Amal page (same showcase
  target): the day as an arc, a dot per prayer with a ring of that time's
  done/total, the sun at the time it is now (today only, none at night),
  "All amal" and "Any time" pills. Colours: `tokens.amal` and neutral
  tokens only.
- `models/amal_time_group.dart`: an amal belongs to the prayer of its
  FIRST routine slot (tahajjud/after Fajr = Fajr, after Dhuhr/Friday =
  Dhuhr, after Isha/before sleep = Isha), no slot = any time;
  `amalTimeGroupAt` (before Fajr counts as Fajr) and `amalSunPosition`.
- `providers/amal_view_controller.dart`: the pick is per session; not
  picked = open at the current prayer when it has amal, else the list.
  The list view keeps the category chips and the old item list (showcase
  steps on items); the by-time view shows one section per routine slot
  then "any time", the picked prayer's sections open. Starting the Amal
  tour switches to the list.
- Add/edit sheet: "When" is now chips (any time + the 8 slots) instead of
  the slot picker dialog; same data (`moveTrackerItemRoutineSlot`).
- Prayer times come from `plannerPrayerDayProvider` (fallback times when
  no location). Tests: `test/features/tracker/daily_amal/amal_time_group_test.dart`.

### 34. Time system for flow step 3 (2026-10-31; 3a on branch feat/routine-times-core)
Read `docs/notes/time_system_design.md` before any work on step 3 (routine
+ My Day merge). Key points: one home per fact; "times" = the 8 built-in
routine slots (defaults in code, never seeded as rows) plus custom times
(`plan_blocks`); a built-in override/pin is a `plan_blocks` row with the
new `builtin_key` (unique per user, natural key); an item's times stay in
`tracker_items.routine_slot` as a comma list of keys (`after_fajr`,
`time:<plan_block remote id>`), and every writer must keep unknown keys;
progress of a time with items comes from its items, status chips only for
empty times; deleting a custom time moves its items to "any time". Found
bug: the live server accepts only 7 old slot names, so `tahajjud`,
`after_dhuhr` and multi-slot values have been rejected since June 2026
(they retry daily and will sync once migration 0061 relaxes the check).
Steps 3a-3d with branches are in the design file. User decisions (all
recommendations accepted): built-in windows editable; empty built-in
times hidden; time reminders plus item reminders; deleted custom time
moves items to any time.
- Migration `supabase/migrations/0061_routine_times.sql` (written from the
  live CSV export of 2026-10-31, tested on local Postgres 16 with those
  definitions: before it `tahajjud` is rejected, after it accepted; bad
  names still rejected; builtin_key twin = natural_key_conflict; an old
  build's edit keeps builtin_key; pull and bootstrap carry the column) was
  APPLIED to the live project on 2026-10-31 (user's consent; check query
  all true). The routine_slot bug is fixed server-side from that day.
- 3a, app side (branch `feat/routine-times-core`):
  - `lib/src/core/database/routine_time_key.dart`: `RoutineTimeKey`
    (parse keeps unknown keys, join, replaceInList).
  - `tracker_repository_routines.dart`: the key API (`setItemTimeKeys`,
    `moveItemTime`, `addItemToTime`, `removeItemFromTime`,
    `removeTimeKeyFromAllItems`, `watchItemsByTimeKey`, `reorderTimeItems`);
    the older `RoutineSlot` methods call it and keep custom keys.
    `updateRoutineSlot` (onboarding presets) still writes a whole value;
    only use it on new items.
  - Schema 30: `plan_blocks.builtin_key` + local unique index
    `uq_plan_blocks_builtin_key` (live rows). `PlanBlockRule` has
    `remoteId` and `builtinKey`. `watchRules` (My Day, Home card) leaves
    built-in rows out; `watchRoutineTimeRules` has both.
    `pinBuiltinTime` / `unpinBuiltinTime` reuse one row per key (unpin =
    archive).
  - Sync: payload and pull carry `builtin_key`; pull adopts a live local
    twin with the same key (like statuses); the conflict resolver treats
    `plan_blocks` as a natural-key table. Nothing refers to a built-in
    row by id (reminders use `routine:<key>`, statuses never exist), so
    changing its remote id is safe.
  - Registry `lib/src/features/routine_times/`: `domain/routine_time.dart`
    (`builtinRoutineTimeDefaults`, `RoutineTime`, `resolveRoutineTimes`,
    `visibleRoutineTimes`, `unknownRoutineTimeKeys`, `routineTimeAt`,
    `windowOn` with the Friday After-Dhuhr shift past Jumu'ah,
    `toPlanRules` with ids `builtin:<key>` / `builtin:after_dhuhr@friday`,
    `groupOn` for the sun path), `data/routine_times_repository.dart`
    (`pinBuiltin` with defaults, `unpinBuiltin`, `deleteCustomTime`: items
    leave the time and the block is deleted in one transaction; the caller
    removes the reminder), `routine_times_providers.dart`.
  - Not in 3a (by design): moving the five old rule places to the
    registry happens with the screens that use them (3b My Day/routine,
    3c pickers, 3d smart matcher).
- 3b (branch `feat/routine-merge`): My Day merged into Routines.
  - `AppSection.myDay` and `AppRoute.myDay` removed (it was the last enum
    value, so branch indexes did not shift); `/my-day` is a top-level
    redirect to `/routines` (`myDayLegacyPath`). `my_day_screen.dart` was
    removed (git rm by the user); its timeline widgets live in
    `day_planner/presentation/widgets/timeline_parts.dart`
    (`PlannerDaySwitcher`, `PlannerDimmed`, `PlannerNowLine`,
    `PlannerPrayerRow`, `PlannerBlockCard`, `PlannerStatusButton`).
    `PlannerDayView`/`plannerDayViewProvider` removed.
  - `routineDayViewProvider(day)` (`routine_times_providers.dart`): the
    visible times laid out with the prayers (`RoutineDayView`, `timeOf`).
    `routineBlockTitle` names built-in blocks from l10n. Home's card and
    `PlannerNowCard` use it; Home opens `/routines`.
  - Routine page (`routines_screen.dart` + `RoutineTimeline` in
    `routine_body.dart`): day switcher (other days view-only, user's
    choice), summary + "New time" button, now card, timeline of prayers,
    built-in times (items with today's controls, reorder, remove; pinned
    ones have a menu to remove the time) and own times (status chips,
    reminder bell, editor). Empty built-in times are hidden unless added.
    Slot filter chips removed; the tour step moved to the New time button
    (`RoutineShowcase.newTimeKey`).
  - `routine_times/presentation/new_time_sheet.dart`: tick/untick built-in
    times (a time with items cannot be removed), make an own time, or a
    full-day template. Editing a built-in window is 3c.
- 3c-1 (branch `feat/routine-time-editing`): editing and deleting times.
  - `showBlockEditorSheet(..., builtin: slot)` edits a built-in time's
    window and days (no title/category/note/reminder, no one-off days;
    "Back to default" = `pinBuiltin` without a window). Saving pins it.
    `routine_times/presentation/routine_time_editor.dart`
    (`showRoutineTimeEditor`) opens the right editor for a `RoutineTime`
    (`toEditableRule`: the time's own window, not the Friday move).
  - Built-in time cards have a menu: change time; remove (when added).
    The New time sheet lists the built-in times as rows (tick, current
    window, "changed" when not the default, pencil to edit).
  - Deleting an own time asks first and says how many items move to
    "any time"; then its reminder is removed and
    `RoutineTimesRepository.deleteCustomTime` runs.
- 3c-2a (branch `feat/routine-own-time-items`): items in own times.
  - Routine progress is keyed by `RoutineTimeKey`
    (`routineProgressProvider`: `Map<RoutineTimeKey, RoutineSlotSummary>`;
    `RoutineSlotSummary.time`, `slot` = `time.builtin`).
    `getSessionTargetForSlot` takes a key; `addDhikrCount`,
    `setDhikrCount`, reading logging and `showReadingLogSheet` take a
    `RoutineTimeKey?` (`routineSlot` name kept), so per-time counts work
    for own times (`time:<id>` in the counts JSON).
  - `showAddToRoutineSheet(context, key)` adds to any time
    (`addItemToTime`). An own time with items shows them like a built-in
    time (progress from items, no status chips); an empty own time keeps
    the done/partial/skipped chips. Today's summary counts only times on
    today's timeline.
  - Amal page: items group by `firstRoutineTimeOf` (first stored time that
    exists) and `RoutineTime.groupOn`; own times get their own sections.
  - `routineTimeName` / `routineTimeKeyName` name any time.
    `routine_items_provider.dart` removed (git rm by the user).
- 3c-2b (branch `feat/routine-time-pickers`): every "when" choice offers
  built-in and own times.
  - `routineTimeOptions(l10n, times)` + `routineTimesForPickersProvider`
    (built-ins at defaults until own times load) are the one option list.
    Users: `showRoutineSlotPickerDialog` (now `RoutineTimeKey`; result
    `RoutineSlotPickResult.slot` is a key), `DailyAmalRoutineSelector`,
    the reflection sheet's chips, `RoutineSlotChip(time:)` (hidden for an
    unknown key).
  - Dhikr and reading add/edit sheets use
    `routine_times/presentation/routine_time_targets.dart`
    (`RoutineTimeTargetsController` + `RoutineTimeTargetsField`): keys and
    per-time targets, keeping keys and targets of times no picker shows;
    saving calls `setItemTimeKeys`. This fixed editing a dhikr/reading
    dropping a custom time's target.
  - Item menus (amal, reading, reflection) and adding a dua move by key
    (`moveItemTime`; `addDuaToRoutine` takes a `RoutineTimeKey?`).
    `RoutineTimeKey.firstFromValue` added.
  - Left on `RoutineSlot` on purpose: onboarding/amal presets (built-in
    times only), the smart matcher and rules (3d), `routine_template_sheet`
    (3d template merge), `amal_time_group.dart` slot lists.
- 3d-1 (branch `feat/routine-time-reminders`): reminders.
  - A built-in time's reminder is a `custom` reminder rule with target id
    `routine:<key>` (`blockReminderTargetId`, `routineReminderPrefix`);
    own times keep the block id. Card menu "Reminder" on every time
    section; the bell shows on built-in sections too.
  - Editing or resetting a built-in window moves its reminder
    (`followBlockReminder(..., title:)`); removing a time with no items
    removes its reminder (card menu and New time sheet). The Friday move
    of After Dhuhr is not applied to its reminder.
  - `reminderStartAt` (block_reminders.dart) is the one "new reminder
    starts at" mapping. `showItemReminderSheet`
    (`routine_times/presentation/item_reminder_sheet.dart`) opens an item's
    reminder (amal, dhikr, reading, reflection) starting at its first
    routine time.
- Decided 2026-11-01 for the next step (3d-2, automatic routine
  reminders; user's choices): one switch for the whole routine, off by
  default with a one-tap "turn on" card on the routine page. When on,
  every listed time gets a gentle notification 10 minutes before it
  starts and another 10 minutes before it ends only while items are left;
  the text names what is in the time; nothing rings when all is done (the
  pending one is cancelled); actions "Open", "In 10 minutes", "Skip
  today"; a time with its own manual reminder gets no automatic one, and
  the time menu can turn the automatic one off for that time.
  Then 3d-3: template merge, before_sleep from a "sleep" own time, smart
  rules on the registry, tour.
- 3d-2 (branch `feat/routine-nudges`): automatic routine reminders, built
  as decided above.
  - Setting `routine_nudges` in app_settings (synced; JSON `on`, `off`
    keys): `routine_times/presentation/routine_nudge_sync.dart`
    (`routineNudgeSettingsProvider`, `setRoutineNudgesOn`,
    `toggleRoutineNudgeFor`, `routineNudgePlanProvider`,
    `routineNudgeSyncProvider` watched by the app root after onboarding).
  - Plan (pure, tested): `routine_times/data/routine_nudges.dart`
    `planRoutineNudges` for today + 2 days, redone whenever times, items,
    today's progress, statuses, manual reminders or the setting change.
  - Notifications (no DB, also from the background isolate):
    `reminders/data/routine_nudge_notifications.dart`. Plugin
    notifications on the gentle channel, ids 0x50000000+ (above every
    reminder id), payload `routine_nudge:{json}`, buttons "In 10 minutes"
    (`routine_nudge_snooze`) and "Skip today" (`routine_nudge_skip`, kept
    in SharedPreferences `routine_nudge_skips`); scheduled ids in
    `routine_nudge_ids`. Both response handlers of
    `ReminderNotificationService` try `handleRoutineNudgeResponse` first.
    A tap opens /routines (`RoutineNudgeOpenListener` in AppShell).
  - UI: `RoutineNudgeBanner` on the routine page (offer card with "Not
    now" kept per phone, else a switch row); time card menu turns one
    time's automatic reminder off/on.
  - Not done: no native wake fallback for nudges (plugin exact alarm
    only); logout's cancelAll clears them.
- 3d-3 (branch `feat/routine-time-extras`): the rest of step 3.
  - Templates: `PlanTemplateBlock.builtinKey` (Qur'an after Fajr ->
    `after_fajr`, Tahajjud -> `tahajjud`); `addTemplateBlocks` pins that
    built-in time with the template window (skips it when the user already
    has it) instead of an own block next to it; `planTemplateBlockExists`
    takes `builtinKeysInRoutine`. The dummy `routine_template_sheet.dart`
    was removed (git rm by the user): one template list now, opened from
    the New time sheet.
  - "Before sleep" left at its default follows the user's own repeating
    time in the sleep category: the 30 minutes before it
    (`RoutineTime.defaults` holds the default in use; `isChanged` compares
    with it; the New time sheet pins with it).
  - Home smart suggestions: `HomeAmalItem`/`HomeDhikrItem.routineSlots`
    (every built-in time of the item; before, an item in several times
    matched none). Smart rules still work on built-in slots and prayer
    windows; own times are covered by the automatic reminders.
  - Tour: a step on the reminder switch (`RoutineShowcase.nudgeKey`).
  - Flow step 3 is complete with this.

### 35. Planner phase 2a: goals and tasks on the phone (2026-11-01, branch feat/goals-tasks)
User's decisions (2026-11-01): goals live in a new tab of the routine page
("আজ" | "লক্ষ্য"); a task has an optional day and an optional routine time
(then it shows under that time on the timeline); weekly review on Friday
(2c); a goal can have steps, a target date, an estimate on its tasks and a
category, all optional: "some defaults, the user can remove anything, 100%
flexibility". So every field but the title is optional and clearable, and
ready-made goals only fill the editor (title, category, target date
today + N days, steps), nothing is saved until the user saves.
- Schema 31 (`tables/goal_tables.dart`): `goals` (title, note, category =
  life category key or id, target_date, completed_at, sort_order),
  `goal_milestones` (goal_id FK, title, target_date, done_at, sort_order),
  `plan_tasks` (title, note, goal_id and milestone_id without FK, day,
  time_key = a `RoutineTimeKey` value, estimate_minutes, category for tasks
  without a goal, done_at, sort_order). Sync columns as the planner tables;
  new rows get id == remoteId; removing = soft delete. Cleared on sign-out.
- 2a keeps every row `local_only` and queues nothing (`GoalsRepository`,
  `lib/src/features/goals/`). Do not release 2a without 2b (sign-out would
  lose the rows), exactly like 1a/1b. 2b = sync: register the three tables
  everywhere 1b lists, migration 0062 from a fresh live CSV export, adopt
  local rows on sign-in, add them to the architecture test's syncable
  write patterns.
- Rules (`domain/goal_rules.dart`, pure): progress by steps when a goal has
  any, else by tasks; `TaskBucket` (overdue / today / upcoming / noDate /
  done); calendar-day `goalDaysLeft`; `compareTasks`.
  `domain/goal_templates.dart`: 7 ready-made goals in bn and en (Qur'an
  khatm, memorise surahs, exam, new skill, a book, job, health).
- UI: `routinePageTabProvider` + `PremiumSegmentedControl` on the routine
  page (the tour runs only on the Today tab, a replay switches to it).
  Goals tab (`goals_tab.dart`): new goal / ready-made / new task, goal
  cards (progress, days left or late, next task), "Coming up" (14 days),
  "Other tasks" (no day, no goal), reached goals folded. Goal sheet
  (`goal_detail_sheet.dart`): steps with ticks and "add task to this
  step", tasks, done ones folded, reached / open again, delete (asks
  whether the tasks go too or stay without the goal). Editors:
  `goal_editor_sheet.dart`, `task_editor_sheet.dart` (day today /
  tomorrow / none / pick, routine time from `routineTimeOptions`, goal,
  step, category when no goal, length 15-120 min or none). Today tab:
  `DayTasksCard` above the timeline (the day's tasks with no time or a time
  not on that day, and on today the open tasks of earlier days with "আজকে
  আনুন"), `TimeTasksList` under each time on the timeline. Other days are
  view-only like the rest of the page.
- Tests: `test/features/goals/goal_rules_test.dart`,
  `test/features/goals/goals_repository_test.dart`,
  `test/core/database/goals_schema31_migration_test.dart`, sign-out test;
  older migration tests now expect user_version 31. Laptop: full suite
  1482/1482, analyze no new issues.
- Generated files (`app_database.g.dart`, l10n) must be rebuilt by the
  user: `dart run build_runner build --delete-conflicting-outputs` and
  `flutter gen-l10n`.

### 36. Planner phase 2b: goals and tasks sync (2026-11-01, branch feat/goals-sync)
- **Server:** `supabase/migrations/0062_goals_sync.sql`, written from the
  live function definitions (saved locally as `Claude outputs\live-sync-functions-2026-11-01.csv`,
  not committed). Tables `goals`, `goal_milestones`, `plan_tasks` (RLS,
  triggers, indexes); `sync_push_planner_v1` recreated with key allowlists
  and checks for the three tables (title, YYYY-MM-DD dates, UUIDs, one
  routine time key, estimate 1..1440); `sync_push_v1` routing, row state,
  `sync_pull_v1` and `sync_bootstrap_restore_v2` patched by text
  replacement (`pg_temp.goals_patch`, CRLF-safe, every anchor exactly
  once, re-run is a no-op). Tested on a local Postgres 16 first.
  **Applied to the live project on 2026-11-01** by the user; all 7 checks
  true.
- Gating: goal tables are returned only for **schemaVersion >= 3**,
  because older builds reject unknown table keys in pull/bootstrap.
  Pull and bootstrap accept 1/2/3. The app asks for 3 and steps down
  (pull 3 → 2 → none, bootstrap 3 → 2 → 1) on "unsupported schemaVersion".
  `SyncStartupCoordinator.handleSuccessfulLogin` defaults to 3. Push keeps
  `requestSchemaVersion = 2` (push table names are not gated).
- App: `goals/data/sync/goals_sync.dart` (`GoalsSyncTables`,
  `GoalsSyncMapper`, `GoalsSyncRefs`, `GoalsRemoteWriter`,
  `adoptLocalGoalRows`). `GoalsRepository` queues every change in the same
  transaction (day planner pattern: guest = local_only, id == remoteId,
  a delete of a row that never reached the cloud is not sent). Registered
  in table names, enums, registry, phase 6/7 tables, local mapping,
  local/remote applier, conflict resolver (local delete wins, else server
  wins), bootstrap models/applicator/gate/audit, sign-out cleanup,
  startup coordinator and guest adoption.
- Tests: `test/features/goals/goals_sync_test.dart`, pull/bootstrap
  client fallback tests, table lists in architecture/sync tests.

### 37. Planner phase 2c: weekly review (2026-11-01, branch feat/weekly-review)
User's decisions: week Saturday-Friday (the review day, Friday by default,
can be changed in the review settings; the week ends on it); a card on the
Goals tab plus one notification (on by default, time and on/off in the
settings); review = how it went, what is left, next week's focus (0-3
goals), two optional notes; every step can be skipped; synced.
- **Server:** `supabase/migrations/0063_weekly_reviews_sync.sql`: table
  `weekly_reviews` (unique user_id + week_start), `sync_push_planner_v1`
  recreated from its 0062 text (stops if 0062 is missing) with the table,
  a natural-key conflict when another phone already has that week's
  review, pull/bootstrap return it only for **schemaVersion >= 4**.
  Tested on local Postgres 16; **applied live on 2026-11-01**, all 7
  checks true.
- App: DB **schema 32** (`WeeklyReviews` in `goal_tables.dart`, focus goal
  remote ids as a JSON list). Registered like the goal tables everywhere
  (names, enums, registry, phase 6/7, mapping, appliers, conflict resolver
  with natural-key adoption, bootstrap, coordinator, gate, audit, sign-out,
  adoption). Pull asks 4 → 3 → 2 → none, bootstrap 4 → … → 1, startup
  default 4. A pulled review finds a local one of the same week: synced →
  takes the server row, unsent → kept (protected) until its push.
- Domain `goals/domain/weekly_review_rules.dart` (`ReviewWeek`,
  `reviewWeekContaining`, `reviewWeekFor` (the day after the review day
  looks back), `isReviewCardDay`, `weeklySummary`). Repository:
  `saveReview`, `dismissReviewWeek` ("not this week"), `deleteReview`,
  `rearrangeTasks` (leftover moves in one transaction),
  `blockStatusesBetween`.
- Settings (synced app setting `weekly_review`, defaults when missing,
  nothing written at startup): `goals/data/weekly_review_settings.dart`,
  `planWeeklyReviewNotices` (next 2 review days, only for users with any
  goal or task, not for weeks already reviewed or put away).
  Notifications: `reminders/data/weekly_review_notifications.dart` (ids
  0x5e000000+, payload `weekly_review:<week>`, gentle channel); synced by
  `weeklyReviewSyncProvider` (app root, after onboarding); a tap opens the
  Goals tab and the review (`WeeklyReviewOpenListener` in `AppShell`).
- UI: `WeeklyReviewCard` on the Goals tab, "সাপ্তাহিক হিসাব" button →
  hub sheet (this week, settings, earlier reviews with delete),
  `weekly_review_sheet.dart` (4 steps), focus goals listed first on the
  Goals tab ("এই সপ্তাহের ফোকাস", from the latest finished review of this
  or last week).
- Tests: `weekly_review_rules_test.dart`, `weekly_review_sync_test.dart`,
  `weekly_reviews_schema32_migration_test.dart`, sign-out test; migration
  tests expect user_version 32.

### 38. Phase 3a: focus timer and written time (2026-11-01, branch feat/focus-timer)
User's decisions: all four kinds (pomodoro 25/5/15 every 4, 4 rounds,
every value changeable; a set time; stopwatch; until the running routine
time ends), runs on the notification, starts from a task (▶), a goal
(timer icon in the goal sheet), a routine time (its ⋮ menu) and the
routine page's Focus row; written time for the last 7 days; synced.
- **Server:** `supabase/migrations/0064_focus_sessions_sync.sql`: table
  `focus_sessions` (day, mode, source timer/manual, started/ended, planned
  minutes, focus seconds 0..86400, category, goal/task ids, time key, note,
  interruptions), `sync_push_planner_v1` recreated from its 0063 text
  (stops if 0063 is missing), pull/bootstrap only for **schemaVersion >=
  5**. Tested on local Postgres 16; **applied live on 2026-11-01**, all 7
  checks true.
- App: **schema 33** (`FocusSessions` in `goal_tables.dart`), registered
  like the other goal tables everywhere; pull 5 → 4 → 3 → 2 → none,
  bootstrap 5 → … → 1, startup default 5. Repository `saveSession`,
  `deleteSession`, `watchSessions`.
- `features/focus/domain/focus_timer.dart`: pure timer (run segments, so
  closing the app or a restart loses nothing): phases, focus seconds
  (breaks and pauses left out), seconds left, boundaries (wall-clock phase
  ends), pause/resume/stop, JSON. Block mode ends at the block's end even
  when paused. `focusDayEditable` (7 days).
- `features/focus/data/focus_timer_notifications.dart` (no database): the
  state and the texts live in SharedPreferences; the notification shows a
  chronometer and Pause/Resume/Finish; every phase change is scheduled as
  its own notification (with a sound) that lasts until the next one; the
  buttons work from the background (`reminderNotificationBackgroundResponse`).
  Ids 0x5f000100 + 0..48.
- `focus_timer_controller.dart` (`focusTimerProvider`): start (a running
  one is saved first), pause, resume, stop (under 1 minute is not saved),
  `reconcile` saves a timer that ran out or was finished from the
  notification (when the app comes back; `FocusTimerListener` in
  `AppShell`, plus a 20 s check). Last choice remembered on the phone.
- UI: `FocusBar` on the routine page (start / running timer / today's
  total / log), `focus_start_sheet.dart`, `focus_timer_screen.dart`,
  `focus_log_sheet.dart` (last 7 days, written time add/edit/delete, timer
  sessions delete). Stats, planned vs actual and the day score are 3b.
- Tests: `test/features/focus/focus_timer_test.dart`,
  `focus_sessions_sync_test.dart`, `focus_sessions_schema33_migration_test.dart`,
  sign-out test; migration tests expect user_version 33.

### 39. Phase 3b: time stats (2026-11-01, branch feat/time-stats)
User's decisions: a third routine page tab "সময়"; planned = own "my day"
blocks + task estimates, plus optional daily targets per category; the
day score stays apart from the amal % (a separate "routine and time" %);
a one-line summary on the muhasabah page. No migration.
- `focus/domain/time_stats.dart` (pure): `plannedForDay` (own blocks as
  category/minutes + estimates of that day's tasks under the goal's
  category, else the task's), `timeStats` (per day and category, actual vs
  plan vs target × days; a target wins over the plan as the yardstick),
  `focusStreak` (today without focus does not break it), `bestFocusHour`
  (timer sessions by start hour), `routineTimeScore` (average of own
  blocks done (partial 0.5) and time over plan/targets, capped at 1).
- `focus/presentation/time_stats_providers.dart`: targets in the synced app
  setting `focus_targets` (category → minutes a day); `timeViewProvider`
  (day / week (the review week) / month, never past today);
  `ownBlocksOfDayProvider` leaves out built-in prayer routine times (they
  would inflate ibadah); a month shows actual time only.
- UI: `time_tab.dart` (period switcher, totals, streak, best hour, routine
  and time % for a day, stacked day bars for week/month, categories with
  progress, daily targets sheet); `RoutinePageTab.time`;
  `ReflectionTimeSummary` under the muhasabah date switcher.
- Test: `test/features/focus/time_stats_test.dart`.

### 40. Phase 4: screen time (2026-11-01, branch feat/screen-time)
User's decisions: a "ফোনে সময়" part on the Time tab (day view); usage
access only when the user asks (card with "Settings-এ চালু করুন" / "দরকার
নেই", no popups); app kinds start from Android's category (game, video,
social, news = time-wasting; productivity = work; the rest ordinary) and
the user can change any app; one line on the muhasabah page.
- **Privacy:** the per-app numbers stay on the phone: no table, no sync, no
  sharing. App kinds and "not needed" are SharedPreferences
  (`screen_time_app_kinds`, `screen_time_card_hidden`).
- **Play policy:** `PACKAGE_USAGE_STATS` (tools:ignore ProtectedPermissions)
  in the manifest; `<queries>` for MAIN/LAUNCHER and MAIN/HOME only, no
  QUERY_ALL_PACKAGES. The Play Console may ask for a usage-access
  declaration before release.
- Native: `ScreenTimeChannel` (channel `com.amaltracker.app/screen_time`,
  registered in `MainActivity`): `hasUsageAccess`, `openUsageAccessSettings`,
  `queryUsage(start, end, windows)` on a worker thread (events from 6 h
  before, launchers / this app / system UI left out, labels and
  `ApplicationInfo.category`, unlock count). `ScreenTimeUsage` (pure,
  `ScreenTimeUsageTest`): resumed/paused/stopped, screen off and shutdown
  close the open app; time clipped to each window.
- Dart `features/screen_time/`: rules (`defaultAppKind`, `summarizeScreenTime`:
  waste time and apps, unlocks, phone time without work apps during own
  study/work/skill blocks and prayer windows; `prayerScreenWindow`: prayer
  start until marked, at most 60 min, never past the next prayer or now),
  `MethodChannelScreenTimeApi`, providers, `ScreenTimeSection` (refreshes
  when the app comes back from Settings), `ReflectionScreenTimeLine`
  (today and yesterday only; Android keeps usage events for a few days).
- Tests: `test/features/screen_time/screen_time_rules_test.dart`, Kotlin
  `ScreenTimeUsageTest`.
- Fix after phone feedback (PR #114): `PremiumStatTile` (vertical tile for
  half-width columns), `knownAppKinds` (browsers/messengers ordinary,
  mail/office/meetings work), apps under 1 min left out of the list.

### 41. Phase 5a: salah lock (2026-11-02, branch feat/salah-lock)
User's decisions: per prayer a range tied to the waqt: from the prayer start
or from the jamaat time, start offset -60..+120 min, length 5..180 min
(default: start +10 for 30 min), each prayer on/off; master switch off by
default. Locked apps = time-wasting kinds (phase 4) plus apps the user adds,
minus apps the user takes out; phone, SMS, settings, system UI and this app
are never locked. Only the "medium" unlock: type a sentence exactly, wait
30 s, then the app is free for 10 min, at most 3 times a day. "নামাজ পড়েছি"
on the lock screen marks the fard and ends the lock. Mentor unlock code:
phase 6.
- **Sync:** the rules are a synced app setting `salah_lock` (no migration).
  The app list (`salah_lock_added` / `salah_lock_removed` SharedPreferences),
  unlocks and ended windows stay on the phone.
- Dart `features/strict/`: `domain/salah_lock.dart` (settings, rules,
  `salahLockWindows`, `salahLockBlocked`), `data/salah_lock_api.dart`
  (screen time channel), `presentation/salah_lock_providers.dart` (7 days of
  windows from `plannerPrayerDayProvider` and the jamaat settings, Friday
  Dhuhr uses the Jumu'ah jamaat; today's marked prayers drop out;
  `salahLockConfigProvider` builds the JSON with localized labels;
  `salahLockSyncProvider` pushes it, watched at the app root after
  onboarding), `presentation/salah_lock_screen.dart` (`SalahLockScreen`,
  app picker sheet, `SalahLockTimeCard`). Entry: Settings → ইবাদত ও ডিভাইস
  → সালাত লক, and a card under phone time on the Time tab (Android only).
- Native: `StrictLockPolicy` (pure: config parse, active/next window, block
  rule, unlocks, sentence match), `StrictLockScheduler` (prefs
  `iam_strict_lock`; exact alarm at the next start, request 7401;
  `StrictLockReceiver` for start, time and timezone changes),
  `StrictLockService` (foreground `specialUse`, notification 7402, checks
  the resumed app every second with usage events, shows
  `StrictLockActivity` over a locked app; stops when no window runs),
  `StrictLockActivity` (marking goes through the prayer widget action
  queue, source `salah_lock`). Channel methods: `setStrictLockConfig`,
  `endStrictLockPrayer`, `clearStrictLock`, `canDrawOverlays`,
  `openOverlaySettings`, `listLaunchableApps`. Boot re-arms it; sign-out
  clears it.
- Needs on the phone: usage access and "display over other apps" (both
  asked on the settings page, no popups).
- **Play policy:** `SYSTEM_ALERT_WINDOW` and
  `FOREGROUND_SERVICE_SPECIAL_USE` (subtype declared in the manifest). The
  Play Console will ask for a foreground-service declaration (with a short
  video) before release.
- Tests: `test/features/strict/salah_lock_test.dart`, Kotlin
  `StrictLockPolicyTest`.

### 42. Phase 5b: focus lock (2026-11-02, branch feat/focus-lock)
User's decisions: the focus lock runs while a focus timer runs (work rounds
only; breaks and a paused timer stay free) and, per routine time, for that
time's whole window (switch on the focus lock page and in the time
editor); its own app list (starts as the time-wasting apps); the user
picks the difficulty: soft (question, 10 s, 5 min, up to 20 a day) or
medium (sentence, 30 s, 10 min, 3 a day). Hard (mentor code) is phase 6.
Salah lock got "pause for a few days" (today, 3 or 7 days; e.g. menses);
a prayer marked excused already drops out like a marked one.
- **Sync:** synced app setting `focus_lock` (on, timer, times as
  `RoutineTimeKey.value`, difficulty); `salah_lock` gained `pausedUntil`.
  App lists stay on the phone (`focus_lock_added` / `focus_lock_removed`).
- Dart: `strict/domain/focus_lock.dart` (`FocusLockSettings`,
  `StrictDifficulty`, `StrictUnlockRule`, `focusTimerWindows`,
  `focusTimeWindows`), `presentation/focus_lock_providers.dart`
  (`focusLockTimeSpansProvider` from `routineDayViewProvider` for 7 days,
  windows from `focusTimerProvider`, `focusLockConfigProvider` kind
  `focus`, `focusLockSyncProvider` at the app root),
  `focus_lock_screen.dart` (`FocusLockScreen`, `FocusLockTimeCard`,
  `FocusLockTimeSwitch` in `block_editor_sheet.dart`),
  `strict_widgets.dart` (permission section, apps card and picker shared
  with the salah page; `LockApps(kind)` notifier).
- Native: one plan per kind (`config` = salah, `config_focus`;
  `setStrictLockConfig(config, kind)`), unlock counts per kind.
  `StrictLockPolicy.activeLocks` / `blockingLock` (salah first) /
  `nextStart(configs)`. Timer windows carry `source: timer:<session id>`;
  `StrictLockScheduler.effectiveEnded` reads the Flutter prefs key
  `flutter.focus_timer_state` and drops them once that timer is paused or
  stopped (also when done from the notification with the app closed). The
  lock screen has no "I have prayed" for focus; soft has no text field.
  One notification channel `iam_strict_lock_v1` named "অ্যাপ লক".
- Tests: `test/features/strict/focus_lock_test.dart`, Kotlin
  `StrictLockPolicyTest` (several kinds, timer state).

### 43. Phase 5c-1: sleep lock and Do Not Disturb (2026-11-02, branch feat/sleep-lock)
User's decisions: sleep lock from a set time (default 23:00) until the
Fajr start (follows the prayer times; a set morning time instead is
possible); its own app list and soft/medium difficulty like the focus lock.
DND during the salah, focus and sleep locks, on by default, a switch on
each page. 5c-2 (daily limits) comes next as its own PR.
- **Sync:** synced app setting `sleep_lock` (on, start, endAtFajr, end,
  difficulty, dnd); `salah_lock` and `focus_lock` gained `dnd` (missing =
  true). App list `sleep_lock_added` / `sleep_lock_removed` on the phone.
- Dart: `strict/domain/sleep_lock.dart` (`SleepLockSettings`,
  `sleepLockWindowOf`: a start before noon belongs to the night before;
  end = first Fajr after the start, or the set end; at most 16 h),
  `presentation/sleep_lock_providers.dart` (nights from yesterday, Fajr
  from `plannerPrayerDayProvider`, config kind `sleep`,
  `sleepLockSyncProvider` at the app root), `sleep_lock_screen.dart`
  (`SleepLockScreen`, `SleepLockTimeCard`). `StrictDndTile` and
  `dndAccessProvider` in `strict_widgets.dart`.
- Native: kind `sleep` (plan key `config_sleep`), `dnd` in every plan.
  `StrictDnd` (prefs `iam_strict_dnd`): while a running lock wants DND it
  sets INTERRUPTION_FILTER_PRIORITY (alarms ring) and keeps the earlier
  filter; when none does, it restores it only if the filter is still
  priority (the user's own change wins; DND already on is left alone).
  Called from the service tick, the service's onDestroy, `reschedule` when
  nothing runs, and sign-out. Pure rule `StrictDndPolicy.decide`. Channel
  methods `hasDndAccess`, `openDndSettings`; manifest
  `ACCESS_NOTIFICATION_POLICY`.
- Tests: `test/features/strict/sleep_lock_test.dart`, Kotlin
  `StrictDndPolicyTest`.
- Merged as #116 together with phase 5b (the focus-lock branch was not
  merged on its own; #116's title says "sleep lock" only).

### 44. Phase 5c-2: daily limits (2026-11-02, branch feat/daily-limits)
User's decisions: a limit per app and an optional total for all
time-wasting apps; a warning 5 minutes before the end, then a lock until
midnight; soft/medium unlock like the other locks.
- **Sync:** synced app setting `daily_limits` (on, apps {package:
  minutes, 5..600}, total, difficulty). Usage is counted on each phone.
- Dart: `strict/domain/daily_limits.dart`,
  `presentation/daily_limits_providers.dart` (total apps = launchable apps
  of kind waste; config "{}" when off; `dailyLimitSyncProvider` at the app
  root; today's use from `screenTimeSummaryProvider`),
  `daily_limits_screen.dart` (`DailyLimitsScreen` with add-app sheet,
  `DailyLimitsTimeCard`).
- Native: `DailyLimit.kt` (`DailyLimitConfig`, pure `DailyLimitPolicy`:
  relevant / hit (own limit before the total) / warning (once a day per
  limit) / lockFor / withLive). Prefs key `limits` in `iam_strict_lock`,
  warned keys per day. While limits are on the service runs all day
  (notification "আজকের সীমা খেয়াল রাখা হচ্ছে"); usage since midnight is
  re-read every 15 s (`ScreenTimeUsage.foregroundMs` over
  `ScreenTimeChannel.readEvents`) plus the live time of the app in front.
  A used-up limit opens `StrictLockActivity` with `EXTRA_LIMIT` (kind
  `limit`, window until midnight, unlock count of its own). Warning
  notification channel `iam_strict_limit_warn_v1`, id 7403. Channel
  method `setDailyLimits`.
- Tests: `test/features/strict/daily_limits_test.dart`, Kotlin
  `DailyLimitTest`.

### 45. Phase 6a: mentor links and daily summaries (2026-11-02, branch feat/mentor-link)
User's decisions: a student shares their own daily summary with a mentor
(teacher, ustadh, parent; a parent is a mentor too, no parental control);
all five parts start on (routine, time, waste, locks, ibadah), each can be
turned off per mentor; mentor alerts only in the app for now (no push);
everything free; hard-mode unlock codes (6c) work offline (TOTP-like).
App age 13+ (plan's proposal, not objected to).
- **Server:** migration `0065_mentor_links.sql` (new objects only; tested
  on local PG16 with a stub auth schema): `mentor_codes` (8 characters
  from `A-HJ-NP-Z2-9`), `mentor_links` (mentor, student, status
  pending/accepted/declined/removed, scopes array), `mentor_snapshots`
  (student, day, payload keyed by scope, < 16 KB). RLS on, no table
  grants; only security-definer RPCs: `get_my_mentor_code`,
  `request_mentor_link(p_code, p_scopes)` (student), `respond_mentor_link`
  (mentor), `update_mentor_link_scopes` (student), `remove_mentor_link`
  (either; a student with no link left has their summaries deleted),
  `get_my_mentor_links`, `upsert_my_mentor_snapshot(p_date, p_payload)`
  (keeps only scopes some active link shares; nothing without a link;
  date within -3..+1 days; older than 35 days deleted),
  `get_mentor_student_snapshots(p_student_id, p_from, p_to)` (accepted
  link only, filtered to that link's scopes, at most 31 days).
  **Applied on 2026-11-02** to the live project (`npx --yes supabase db
  push --linked`) and checked: 8 RPCs, RLS on, no table access for
  `authenticated`, `mentor_clean_scopes` not executable by it.
- Dart `features/mentor/`: `domain/mentor.dart` (`MentorScope`,
  `MentorLink`, `mentorSnapshotPayload`, `MentorDaySummary`),
  `data/mentor_repository.dart` (online only, `MentorException`),
  `presentation/mentor_providers.dart` (`mentorLinksProvider`,
  `mentorDayPartsProvider`: routine blocks/score, focus minutes by default
  category, waste minutes (needs usage access), locks on and today's
  "open anyway" count, ibadah % and fard prayers; `mentorSnapshotSyncProvider`
  at the app root uploads today and yesterday, again 20 s after a change),
  `mentor_screen.dart` (`MentorScreen`: my mentors with scope chips and
  stop sharing, add by code; my code, requests, students with a 7-day
  sheet; `MentorTimeCard` on the Time tab). Entry: Settings → অ্যাকাউন্ট
  → মেন্টর.
- Native: channel method `strictUnlockCounts` (today's per kind).
- Tests: `test/features/mentor/mentor_test.dart`.

### 46. Phase 6b: mentor dashboard (2026-11-02, branch feat/mentor-dashboard)
User's decisions: alerts in the app (no push): no summary for 2 days,
routine under 50% or no study time 3 days in a row (the streak may end
yesterday, today is still open), fewer locks on than the day before,
locks on without permission, "open anyway" more than 5 times, time-wasting
over 2 hours. Mentors make their own groups (students never see them).
- **Server:** migration `0066_mentor_dashboard.sql` (tested locally,
  applied twice clean): `mentor_groups` (mentor, name 1..40, at most 50),
  `mentor_links.group_id` (on delete set null), `get_my_mentor_links`
  dropped and recreated with `group_id` (mentor side only),
  `get_my_mentor_groups`, `save_mentor_group(p_group_id, p_name)`
  (create or rename), `delete_mentor_group`, `set_mentor_link_group`,
  `get_mentor_dashboard(p_from, p_to)` (all accepted students, each
  filtered to its link's scopes, at most 14 days).
- Dart: `mentorAlerts` + `MentorGroup` in `domain/mentor.dart`;
  repository `dashboard`, `groups`, `saveGroup`, `deleteGroup`,
  `setLinkGroup`; providers `mentorGroupsProvider`,
  `mentorDashboardProvider` (7 days), `mentorStudentRowsProvider`,
  `refreshMentor`; `mentor_dashboard_screen.dart`
  (`MentorDashboardScreen`: counts, group filter, sort, rows with the
  latest line, a 7-day routine trend and alerts; group picker, groups
  sheet; `MentorDashboardCard` on the mentor page, where only pending
  requests stay).
- Tests: `test/features/mentor/mentor_alerts_test.dart`.
- Migration 0066 **applied on 2026-11-02** and checked (6 RPCs, RLS on,
  `group_id` column, no table access for `authenticated`).

### 47. Phase 6c-1: mentor assignments and comments (2026-11-02, branch feat/mentor-assignments)
User's decisions: a mentor sends a task (title, note, due day), a daily
time target (default category, minutes) or a routine time (fixed start
and end, weekdays); it joins the student's plan only when accepted.
Comments both ways, short (300 characters, kept 30 days), shown when the
app is open. 6c-2 (hard mode with offline mentor codes) comes next.
- **Server:** migration `0067_mentor_assignments.sql` (tested locally,
  applied twice clean): `mentor_assignments` (link, kind task /
  daily_target / block, payload < 4 KB, status sent / accepted / declined /
  done / cancelled; at most 20 open per link), `mentor_comments`. RPCs:
  `send_mentor_assignment` (mentor, accepted link),
  `update_mentor_assignment(p_id, p_status)` (mentor: cancelled; student:
  accepted / declined from sent, done from accepted),
  `get_my_mentor_assignments` (open ones and the last 60 days),
  `add_mentor_comment`, `get_mentor_comments` (last 30 days, `mine`).
  Removing a link hides both (accepted links only).
- Dart: `domain/mentor_assignment.dart` (kinds, statuses, payload
  builders, `MentorComment`), repository `sendAssignment`,
  `updateAssignment`, `assignments`, `addComment`, `comments`;
  `presentation/mentor_assignments.dart` (`acceptMentorAssignment`: the
  server first, then a task via `GoalsRepository.saveTask`, a daily
  target into `focus_targets`, a routine time via
  `DayPlannerRepository.saveBlock` with fixed anchors;
  `MentorLinkAssignments`, send sheet, comments sheet). Student side: under
  each accepted mentor card; mentor side: in the student's week sheet.
- Tests: `test/features/mentor/mentor_assignment_test.dart`.
- Migration 0067 **applied on 2026-11-02** and checked (5 RPCs, RLS on,
  no table access for `authenticated`).

### 48. Phase 6c-2: hard mode with mentor unlock codes (2026-11-02, branch feat/mentor-hard-mode)
User's decisions: a "hard" level on all four locks (salah, focus, sleep,
daily limits) only for a student with an accepted mentor; only the
mentor's 6-digit code opens an app (10 minutes), offline; leaving hard
mode (a lower level or the lock off) waits 5 minutes first and the mentor
sees an alert; the phone stays the student's (no force).
- **Server:** migration `0068_mentor_unlock_codes.sql` (tested locally):
  `mentor_links.unlock_seed` (64 hex, made on first read),
  `get_mentor_unlock_seeds()` (both sides of accepted links), trigger
  `mentor_links_clear_seed` (a link that is no longer accepted loses
  its seed, so old codes stop working).
- Code: HMAC-SHA256(seed, 5-minute step as 8-byte big-endian),
  dynamic truncation, 6 digits; the step before and after also match.
  Dart `domain/mentor_unlock_code.dart` (package `crypto` added to
  pubspec), Kotlin `MentorUnlockCode`; both tests share the same vectors.
- Dart: `StrictDifficulty.hard` + `effective(hasMentorCode:)` (hard acts
  as medium without a code on the phone, so a removed mentor never locks
  anyone out); `StrictUnlockRule.mentorCode`; salah lock got `difficulty`
  (medium or hard); every config sends `hard` and the code labels.
  `presentation/mentor_unlock.dart`: `mentorUnlockSeedsProvider`,
  `studentMentorSeedsProvider` (SharedPreferences
  `mentor_unlock_seeds`, works offline), `hardModeAvailableProvider`,
  `mentorSeedSyncProvider` (app root; also hands them to native),
  `confirmLeaveHardMode` (5-minute dialog), `MentorUnlockCodeCard` in the
  student's week sheet. `StrictDifficultyPicker` in `strict_widgets.dart`
  replaces the pills on the four lock pages; master switches ask before
  turning off a hard lock. Snapshot `locks.hard`; alert
  `MentorAlertKind.hardOff`.
- Native: `StrictLockConfig.hard`, labels enterCode / wrongCode / noCode,
  `StrictLockScheduler.mentorSeeds` (prefs key `mentor_seeds`, cleared
  on sign-out with the rest), channel `setMentorUnlockSeeds`; the lock
  screen's "Open anyway" asks for the code in hard mode.
- Migration 0068 **applied on 2026-11-02** and checked (column, trigger,
  RPC open to `authenticated`, trigger function not).
- Named "seed", not "secret": the architecture test blocks the word
  `secret` in Flutter code (it looks for Supabase secret keys).
- Tests: `test/features/mentor/mentor_unlock_code_test.dart`, Kotlin
  `MentorUnlockCodeTest`.

### 49. Phone test fix: Durood/Istighfar full screen after an unhandled one (2026-11-02, branch fix/dhikr-fullscreen-repost)
- Tester (Kafi, Galaxy A30s, Android 11): a Durood reminder left in the panel
  without "Recited"/"Not today" kept the next one (25 min later) off the lock
  screen; it came only as a notification. All dhikr reminders share
  notification id 7301, so the next post was an update, and Android starts
  no full-screen intent for an update.
- `DhikrIntervalScheduler.postNotification` now cancels 7301 before posting
  when `alert` is true. The silent refresh after one kind is marked done
  (`alert = false`) stays an update.
- Other findings from the same test, not fixed yet ("Not today" was fixed
  in 50): a deleted full-screen reminder ("testing reminder") still fired
  (cause not found, needs the phone's reminder diagnostics); the promo preview
  button is visible to users (kept, user's choice). Same-minute order and the
  localized screen texts were fixed in 51, the reminder count and the
  Home routine card in 52.

### 50. Phone test fix: "Not today" and previews (2026-11-02, branch fix/dhikr-not-today)
- Tester saw "next reminder 5:48 AM" at 10:13 and no reminder all day:
  "Not today" (most likely tapped on a preview) had paused both kinds, and
  nothing said so. User's decisions: keep the preview button, fix all three.
- Previews ("Try it", "Show both together") post with
  `postNotification(preview = true)`: own notification id 7302, own state
  (`preview_kinds`), screen intent and button intents carry `EXTRA_PREVIEW`;
  their "Recited"/"Not today" only call `cancelPreview` (no pause, nothing
  added to the tracker, the real reminder in 7301 is untouched).
- A change in Settings drops that kind's pause: `save` sends
  `resumeKinds` with `setDhikrIntervalConfig`; pushes on start, resume, sync
  and language changes send none, so the pause stays for those.
- Settings card: `getDhikrIntervalStatus` (next fire + kinds paused now,
  `DhikrIntervalPlanner.isPausedNow`: until the paused day's window end)
  shows "... আজকের জন্য বন্ধ" with "আজ আবার চালু করুন"
  (`resumeDhikrIntervalToday`), and the next time says "আগামীকাল" or the date
  (`dhikrIntervalNextText`). `dhikrIntervalNextFireProvider` is now
  `dhikrIntervalStatusProvider`.
- Tests: Kotlin `DhikrIntervalPlannerTest` (pause window), Dart
  `dhikr_interval_service_test.dart`, `dhikr_interval_next_text_test.dart`.

### 51. Phone test fix: same-minute full-screen order, app language on the screen (2026-11-02, branch fix/fullscreen-order-locale)
- Two full-screen reminders at the same minute (Gentle and Silent) showed in
  random order (two alarms, no fixed delivery order). `FullScreenReminderOrder`:
  a louder reminder of the same minute that arrives while a quieter one is on
  screen takes the screen and the other waits first in line; the waiting
  queue is sorted by minute, then loudest first, then arrival.
- The screen's own texts (badge, "Gentle · one short sound", countdown label,
  "N more after this", fallback buttons) used the phone's language, so an
  English phone showed English in a Bangla app. The payload now carries
  `localeCode` (Dart `l10n.localeName`, stored with the occurrence, copied by
  rollover and snooze), and the activity and the notification read those
  strings through `FullScreenReminderOrder.localized`. Old stored
  occurrences have no code and keep the phone's language until rescheduled.
- Tests: Kotlin `FullScreenReminderOrderTest`; Dart
  `full_screen_delivery_mode_test.dart` (localeCode in the arguments).

### 52. Phone test fix: reminder count, Home routine card (2026-11-02, branch fix/home-routine-card)
User's decisions after the tester's notes:
- Reminders page "upcoming today" counts only the list under it (the next
  reminder has its own card above; it was counted twice).
- Home's routine card read like the prayer's time left. Labels:
  `plannerNowRunning` "এখনকার রুটিন" / "Routine now", `plannerNextBlock`
  "পরের রুটিন" / "Next routine"; a running time with items shows
  "{n}টি কাজ বাকি" or "এই রুটিনের সব কাজ শেষ" (`PlannerNowCard.tasksDone` /
  `tasksTotal`, from `routineProgressProvider`; also on the routine page).
- Tapping it opens today's routine page on the Today tab scrolled to that
  time: `routineFocusRequestProvider` (rule id) +
  `RoutineFocusTarget` in `RoutineTimeline` (`Scrollable.ensureVisible`,
  then the request is cleared).
- Test: `test/features/day_planner/planner_now_card_tasks_test.dart`.

### 53. Password rule and app icons (2026-11-03, branch fix/password-rule-app-icons)
- User's decision: a new password (sign up, reset) needs 12+ characters,
  one capital letter and one digit; no lowercase or symbol rule.
  `AuthValidator.minSignUpPasswordLength` (12) and
  `validateSignUpPassword`; both screens show three rule rows. Supabase Auth
  (Dashboard -> Authentication -> Email) must not ask for more: minimum length
  12, password requirements "Letters and digits" (Supabase has no
  "capital + digit" option; the capital is checked in the app). Change it
  before this build ships, or passwords without a symbol are refused.
- App icons in the lock app picker, the daily limits picker and the screen
  time list: `ScreenTimeChannel` `appIcon` (launcher icon drawn to a 96 px
  PNG on the background executor), `SalahLockApi.appIcon`,
  `appIconProvider` (family, cached), widget `AppIconImage`
  (`strict_widgets.dart`; an Android glyph until it loads).
- Test: `test/core/auth/auth_notifier_test.dart` (password rules).

### 54. Phone test fix: every Durood/Istighfar reminder wakes the lock screen (2026-11-06, branch fix/dhikr-fullscreen-wake)
- Tester (X1 on +61): with section 49 the next reminder after an unhandled
  one came full screen, but the one after that did not. The first full
  screen stayed open behind the dark screen, so the next full-screen intent
  only reached that activity (`onNewIntent`) and Android did not turn the
  screen on.
- `DhikrIntervalScheduler.postNotification`: when it posts an alerting
  full-screen reminder while the screen is off (`PowerManager.isInteractive`
  false), it first calls `DhikrIntervalActivity.closeForNewReminder()`, so
  the intent starts a fresh activity that wakes the phone. While the phone
  is in use the open screen is redrawn as before. `onNewIntent` also resets
  `setTurnScreenOn` before applying it again.
- No unit test (Android activity/notification code); check on the phone:
  leave two reminders in a row unhandled with the screen off.
- G1 (user's decision): planning a later day's routine (times, items) is
  intended; the tester checklist's expectation was changed.

### 55. Durood/Istighfar alarm as an alarm clock (2026-11-07, branch fix/dhikr-alarm-clock)
- Found with adb (`dumpsys alarm`) on the user's OnePlus 9RT (Android 14,
  ColorOS): every other reminder is an alarm clock (window 0), but the
  Durood/Istighfar alarm (`setExactAndAllowWhileIdle`) got a window of about
  75% of the wait (20 min for a 30 min interval), with the exact-alarm
  permission and battery "unrestricted" both granted. Likely also the
  tester's "a minute early or late".
- `DhikrIntervalScheduler.reschedule` now uses `setAlarmClock` (show intent:
  the app), falling back to `setExactAndAllowWhileIdle`, and to
  `setAndAllowWhileIdle` without exact-alarm access. Side effect: on phones
  that show the system's "next alarm", it can be the next Durood time; the
  OnePlus shows nothing (user checked).
- Same adb session: restart test passed (72 app alarms before and after a
  reboot, app not opened); deleting a reminder, also after it rang and was
  snoozed, removes all its alarms (snooze and next week's included), so #3
  was not reproduced on +62. Startup logs a "Null check operator" from
  `context.tokens` in `_StartupLoading` (minor, not fixed yet).
- adb helper scripts live in `Claude outputs/` (not in git):
  `adb-a-health.ps1`, `adb-b-reboot.ps1`; results in `Claude outputs/adb/`.

### 56. Phone test round 2: widget labels, live missed list, startup, full-screen queue (2026-11-07, branch fix/test-round2)
From the adb test day (user's decisions: do all; order chosen by Claude).
- Startup: `_StartupLoading` / `_StartupError` read `context.tokens` before
  the theme extension was always there (logcat "Null check operator").
  `_startupTokens` falls back to the iamLight preset's tokens.
- Prayer widget labels: the layout had fixed English "FARD:", "EXTRA:",
  "MISSED:" and buttons "J A L". The snapshot now carries `rowFardLabel`,
  `rowExtraLabel`, `rowMissedLabel`, `fardJamaahShort`, `fardAwalShort`,
  `fardLateShort` (bn: ফরজ:, সুন্নাহ:, বাদ:, জা, আ, দে); the renderer sets
  them (fallback MISSED label got the id `tv_missed_label_fallback`).
  Native snapshots inherit them from the engine config's snapshot template.
- Missed list: app snapshots only listed prayers explicitly marked missed,
  while widget-calculated days list any fard past its deadline without a
  mark. App snapshots now also carry `missedTracking` (today's
  `resolveFardDeadlines`, labels, none), so the renderer uses the same live
  rule either way. (The "MISSED: none" seen at 00:05 was correct: it is the
  new day's list.)
- Full-screen queue (Android 14): a second full-screen intent while one of
  our screens covers the lock screen only becomes a notification, so it
  never reached the queue. `FullScreenReminderReceiver` now also calls
  `FullScreenReminderActivity.offerIfShowing(reminder)`.
- Regenerate the parity fixture after this change (the snapshot JSON grew):
  `UPDATE_PRAYER_PARITY_FIXTURE=1 flutter test test/features/widgets/prayer_widget_parity_fixture_test.dart`.
- Tests: `prayer_widget_snapshot_labels_test.dart`; Kotlin
  `NativePrayerSnapshotBuilderTest` (labels default to English).
- Same test day (adb): C1, C2, C3, C4, C5, C6, P2, P3, P4 (alarms), D1, D2,
  D4, D5, E1-E5, F1-F4, X5, X6, X10, B2, B8 passed on the user's OnePlus
  (Android 14); marked in the tester checklist. D3 blocked: there is no
  "excused" choice in the prayer UI (next: user chose both a per-prayer
  choice and a whole-day switch).

### 57. Excused ("ছাড়") prayers on the prayer page (2026-11-07, branch feat/prayer-excused)
User's decision: option গ (a pill per prayer plus a whole-day switch). Stats
already handled excused (section 25); only the UI was missing.
- Fard card: new "ছাড়" pill after মিসড (`expanded_prayer_controls.dart`);
  Jumu'ah card: same pill (`jumuah_controls.dart`).
- `prayer_day_excused.dart`: `isPrayerExcusedLog`, `isDayExcused`,
  `dayExcusedTargets`, card `PrayerDayExcusedCard` (under the checklist
  title). On: every prayer that is not prayed/kaza becomes excused (missed
  ones too). It never touches a prayed or kaza mark. Off: the excused ones go
  back to not marked. Same edit window as the page
  (`enforcePrayerPageEditWindow`).
- The switch state is remembered, not guessed (phone test of +63: guessing
  from the marks lit it after one pill tap and made it look dead on a day
  with nothing open). Synced app setting `prayer.day_excused.<yyyy-MM-dd>`
  = "1" (`prayerDayExcusedSettingKey`, `prayerDayExcusedFlagProvider`),
  cleared on off. A single pill never changes it. No Supabase change.
- Found by that test: `SettingsRepository` upserts wrote the data class,
  whose insert skips null columns, so `deletedAt` was never cleared and a
  setting cleared once could not be set again (switch stuck off). Now
  `insertOnConflictUpdate(row.toCompanion(false))` in both upsert and soft
  delete. Test in `settings_sync_test.dart`. Affects every app setting.
- Prayer page progress card counts only non-excused prayers.
- l10n: `prayerDayExcusedTitle`, `prayerDayExcusedHint`.
- Test: `test/features/prayer/prayer_day_excused_test.dart`. No Kotlin change.
  Flag fix: branch fix/prayer-excused-flag.

### 58. Strict locks never showed on ColorOS: overlay lock screen (2026-11-08, branch fix/strict-lock-overlay)
Found with adb on the OnePlus 9RT (Android 14, ColorOS). Salah, focus, sleep
lock and daily limits all failed the same way.
- The service saw the blocked app (`front=youtube blocked=true`) but
  `startActivity(StrictLockActivity)` from the foreground service was
  refused by ColorOS (`BackgroundActivityStartControllerExtImpl ...
  checkBackgroundActivityPermission deny!`, `BAL_BLOCK`), although stock
  Android allowed it for SYSTEM_ALERT_WINDOW.
- Now the lock is a window (`StrictLockOverlay`, TYPE_APPLICATION_OVERLAY,
  focusable for typing, Back = home, asks for transient audio focus so the
  app under it stops playing). The service hides it when the front app is
  not blocked any more, on unlock and in `onDestroy`. The content moved to
  `StrictLockScreen` (host interface); `StrictLockActivity` is only a
  fallback when the window can't be added.
- Logs (tag `IamStrict`): plan received, reschedule (active windows,
  next start), service start, front app changes, overlay shown/hidden.
  Dart logs "<kind> lock plan sent/failed".
- Unlock sentences are English in Bangla too (user: Bangla typing does not
  match reliably), and `sentenceMatches` ignores case, punctuation and
  zero-width joiners and NFC-normalizes.
- Test trap: a salah lock never covers a prayer that is already marked
  (also "missed"). The D1 date-forward test had marked 7-8 Nov missed, so
  those Isha locks were (correctly) skipped.
- adb N1 after the fix: K2, K5, K7, K8, L1-L4 all as expected.
- Small leftovers: the counts on the lock screen use Latin digits; the
  status bar of the app underneath shows through.

### 59. Routine / focus fixes from the adb test (2026-11-09, branch fix/routine-focus-test)
- G4: an own time with no items showed only the block card, so testers
  found no way to add items (only from the amal/dhikr sheets). Today's
  empty own times now also show "আমল, যিকির, পাঠ… থেকে আইটেম যুক্ত করুন"
  (`routine_body.dart`, `showAddToRoutineSheet(context, time.key)`).
- I1: after Pause/Resume from the timer notification, the background
  handler re-planned the phase changes with `exactAllowed: false`
  (inexact), so the break notice and its sound came late. It now asks the
  plugin (`_canScheduleExact`), and exact phase changes use
  `AndroidScheduleMode.alarmClock` (ColorOS stretches exactAllowWhileIdle).
- I1 (user): no button on the focus timer notification did anything.
  The manifest lacked flutter_local_notifications'
  `ActionBroadcastReceiver`, so every plugin notification action was
  dropped (focus timer Pause/Resume/Stop, routine nudge buttons). Added.
  Native notifications (alarms, full screen, Durood) have their own
  receivers and were not affected.
- Board results of 2026-11-09: J1-J4, K1-K8 (not K6), L1-L4, M1-M3, N1-N4,
  G1, G2, G5, G7, H1, H4, I3-I7 pass. Not tested yet: G3 (default), G6, G8,
  G9, G10, H2 (task under a routine time), H3, H5, I2, K6, O.

### 60. Widgets W1: shared look, Bangla digits (2026-11-09, branch feat/widgets-w1)
Plan and the user's decisions: `docs/notes/widget_plan_claude.md` (project
doc `claude/widget_plan_claude.md`). Widgets keep following the app theme
(user's decision); order W1 -> W4/W5 ("আজকের রুটিন") -> W2/W3. Later: the
mock's dark teal + gold look becomes a full app theme; app-wide undo
(dhikr reset first).
- Corner radius 22dp; Android 12+ uses the launcher's
  `system_app_widget_background_radius` (`values-v31/dimens.xml`).
- Amal: header "৩/৭ · ৪ বাকি" + progress bar (snapshot `doneCount`,
  `totalCount`, `progressLabel`; Bangla digits in `remainingLabel`); rows
  are 40dp cards (`widget_row_background`, tinted from the accent) with an
  empty tick circle (`widget_check_circle`, a vector: a colour filter on a
  stroke-only shape fills it). The circle (36dp tap area) marks done; the
  rest of the row opens the Amal page (`EXTRA_OPEN_AMAL`, user's request).
  Header meta 12sp, item text 13sp.
- Dhikir: one-line rows (name, 20sp count / target, 36dp "+" with
  `widget_tap_button`, accent tint) so a x1 widget shows a whole row; Bangla
  digits (`WidgetThemeUtils.localizeDigits`, snapshot `localeCode`).
- Prayer: sunnah/witr pills show just the name until done ("আগে",
  "আগে ✓"); the old "○" wrapped onto a second line. Regenerate the parity
  fixture after this change.
- Widget picker descriptions for all three (`android:description`).
- Not done yet: `previewLayout` previews, responsive size layouts (W2/W3).
  The prayer countdown is a Chronometer drawn by the launcher, so it uses
  the phone's digits, not the app's (Android limit).

### 61. Widgets W4: "আজকের রুটিন" snapshot (2026-11-09, branch feat/widgets-w4)
Data for the coming routine widget (W5); nothing visible yet.
- `models/routine_widget_snapshot.dart`, `services/routine_widget_snapshot_service.dart`
  (`buildRoutineWidgetSnapshot`, pure). Key `routine_widget_snapshot_json`
  (private, cleared on sign-out), provider name
  `com.amaltracker.app.widgets.RoutineWidgetProvider` (W5 adds it; the
  update call is wrapped until then). Refreshed in `refreshOnly()` with the
  other widgets.
- Rows: prayers and routine times by start (prayer first at the same
  minute), each time followed by its amal and dhikr items (reading and
  reflection left out, user's choice). Times in minutes from 00:00 so the
  native side can place the "now" line; labels in the app's clock format
  and digits. Prayer state from today's logs (excused/done with jamaat
  label/kaza/missed/open); own times without items carry their
  done/partial/skipped mark, times with items "done/total"; dhikr
  "count/target" with the dhikr screen's target. Progress = done (prayed or
  kaza, items complete) / countable (non-excused prayers + unique items).
- Hijri date is not in the snapshot: the native widget will compute it
  (rolls over without the app).
- l10n: `routineWidgetTitle`, `routineWidgetNow`, `routineWidgetEmpty`.
- Test: `test/features/widgets/routine_widget_snapshot_test.dart`.

### 62. Widgets W5: the "আজকের রুটিন" widget (2026-11-09, branch feat/widgets-w5)
Native widget over the W4 snapshot (4x3, min 250x180dp).
- Kotlin in `widgets/`: `RoutineWidgetProvider` (update, options change,
  `updateAll`), `RoutineWidgetRenderer` (header, list, undo bar, stale
  "open the app" state, next refresh alarm), `RoutineWidgetRemoteViewsService`
  (row factory, one layout `widget_routine_row`), `RoutineWidgetActionReceiver`
  (ops amal/dhikr/undo/open/refresh), `RoutineWidgetDataStore`,
  `RoutineWidgetRows` (pure), `RoutineHijri`.
- Header: Gregorian + Hijri date (native `HijrahDate`, Bangla month names,
  rolls over without the app); the prayer window now from the prayer
  widget's data (`PrayerWidgetDataStore.resolveSnapshot`, works without the
  app) with a bar of how much has passed and a "বাকি" countdown; between
  windows "পরবর্তী <prayer>" with a countdown to its start. Jamaat / awal /
  late buttons for the fard and up to two sunnah/witr parts, marked through
  `PrayerWidgetActionReceiver.markPart` (shared with the prayer widget; undo
  via `undoLast`). Prayer rows and the progress ring take widget marks at
  once (`RoutineWidgetRows.withPrayerMarks`, `progressPercent`, same rule as
  the app). Tap opens Routines (activity PendingIntent, `homeWidget://routines`).
  The launcher re-applies RemoteViews onto existing views, so the normal
  render must show again whatever the stale state hid.
- "Now" line: inserted natively before the first prayer/time whose start is
  after now (`displayRows`); the list scrolls to just above it. A refresh
  alarm (RTC, not exact) fires at the next row start, the undo expiry or
  midnight.
- Rows: amal circle marks done, dhikr "+" adds one, prayer rows open the
  prayer page, other rows open Routines. Marks go into the amal / dhikr
  widget queues (source `android_routine_widget`) and update the amal and
  dhikr widgets optimistically, so the app applies them like taps there.
- Undo ("ফিরিয়ে নিন"): the last mark can be taken back for 4 s (user: 8 s
  was too long) while it is
  still in its queue (`routine_widget_undo_json`); dhikr undo lowers the
  merged amount by one, amal undo puts the item back on the amal widget.
- Fix: `DailyAmalWidgetActionReceiver` opened the amal page with
  ACTION_VIEW, which only opens the app; it now uses the home_widget LAUNCH
  action so Dart navigates.
- W4 gap fixed: `WidgetActionSyncService` (the normal start/resume path)
  refreshed only the prayer/amal/dhikr snapshots, so the routine snapshot
  was written only via `refreshOnly()`; it now refreshes it too
  (`_refreshRoutineSnapshot`, errors ignored). The stale state uses the
  app's language from the last snapshot (`lastLocaleCode`).
- Short size (portrait height < 190dp, `isCompact`; min resize height
  100dp): `widget_routine_compact` keeps the header and shows one focus
  row instead of the list: the open amal/dhikr of the latest started time
  (circle / "+"), else "পরবর্তী" and the next prayer or time
  (`RoutineWidgetRows.focus`). Hidden while the undo bar shows.
- Note: Bangla ৩ and ০ look alike at widget size; check minutes in the
  data before calling a time wrong.
- Test: Kotlin `RoutineWidgetRowsTest`.

### 63. Widgets W2: the prayer widget's wide design (2026-11-09, branch feat/widgets-w2-prayer)
User's decisions: the amal and dhikr widgets stay as they are (the routine
widget covers them; removing them would break placed widgets), no more work
on them (W3 dropped). The prayer widget gets the routine widget's header.
- `PrayerWidgetLargeRenderer` + `widget_current_prayer_large`, used when the
  portrait size is at least 250x140dp (`isLarge`; resize re-renders via
  `onAppWidgetOptionsChanged`). Narrower sizes keep the old layout. New
  placements default to 4x2.
- Shows: date with Hijri, the window now with bar and "বাকি" countdown
  (start-end line from 185dp), between windows "পরবর্তী <prayer>" with a
  countdown; জামাত/আউয়াল/দেরি and up to two parts with rakats
  ("সুন্নত ৪", "বিতর ৩"); today's five fard prayers (the one now tinted;
  জুমু'আ on Friday; "জামাত ✓", "✓", "দেরি ✓", কাজা, বাদ, ছাড়, ○); the
  missed line from 165dp. Forbidden window: red title, no buttons.
- Undo: a mark from this widget stores `prayer_widget_undo_json` (4 s,
  `EXTRA_UNDO_TITLE`); the bar replaces the day row; undo runs
  `PrayerWidgetActionReceiver.undoLast`. A 5-minute tick inside a window
  (and at undo expiry) redraws via `PrayerWidgetRefreshReceiver` with a
  distinct data URI, so the refresh scheduler's cancels don't touch it.
- Language: Bangla when the snapshot's own labels are Bangla.
- Timing (both widgets): the undo bar is hidden by `runAfter` (goAsync +
  Handler) in the receiver, not an alarm; redraw alarms use
  `setWidgetRefreshAlarm` (exact when allowed). Inexact `setWindow` can be
  stretched by minutes on Android 12+, which kept the bar up too long.

### 64. Release 2.1.0+64 to production (2026-11-10, branch release/2.1.0)
- Last build on Play was 2.0.5+55 (user). Version 2.1.0+64.
- Mentor sharing is held back (user's decision): `lib/src/core/feature_flags.dart`
  `FeatureFlags.mentor = false` hides the Settings tile and the Time tab
  card, skips the summary upload and seed sync at the app root, and makes
  `hardModeAvailableProvider` false (a saved "hard" acts as medium). Code,
  tests and the live server side (0065-0068) stay. Flip it to ship.
- Checklist, Play declarations and release notes: `docs/notes/release-2.1.0.md`.
- 2026-11-10: AAB built (cert SHA-256 matches), all tests green, sent for
  review as a **full (100%) rollout** (user's choice) with the foreground
  service declaration: MEDIA_PLAYBACK (strong alarm; the promo video) and
  SPECIAL_USE (locks; a real focus-lock recording). The Play upgrade test
  from 2.0.5+55 was skipped (user). Watch Android vitals after it goes live.
- Next release: turn `FeatureFlags.mentor` on after testing; app-wide undo;
  teal+gold theme. (Sunna..., W2 step খ and the Amal block toggle: done in 65.)
- Found 2026-11-12: there is no place to set jamaat times. `JamaahSettingsPanel`
  (`prayer/presentation/jamaah_settings_panel.dart`: regular jamaat time per
  prayer, today-only override, jamaat reminders) left the reminders screen in
  commit 687a6d61 (2026-05-29, "Refine reminder scheduling UI") and was never
  placed again. Still offered and dead-ending without it: reminder modes
  "জামাতের আগে/পরে" (warning `jamaahTimeNotConfigured`), salah lock start
  "জামাত" (falls back to the prayer start), jamaat time in reminder texts.
  Users who set it before May keep it (synced setting). Fixed in 67.
- Bug (user, 2026-11-10): an open time block on the Amal page did not
  close on tap. Fixed in 65 (`amalSectionToggleProvider`).

### 65. After 2.1.0: small fixes (2026-11-10, branch fix/after-2.1.0)
- Amal page by-time view: each time block opens and closes on its own
  (`amalSectionToggleProvider` in `amal_view_controller.dart`, key = the
  routine time's key value or `anytime`; `amalSectionOpen`: a tap wins,
  else open when in the picked prayer). Picking on the sun path clears the
  toggles. Test: `test/features/tracker/daily_amal/amal_section_toggle_test.dart`.
- Mark buttons in the prayer and routine widgets autosize 12 -> 9sp
  (API 26+), so English "Sunnah 2" no longer becomes "Sunna...".
- W2 step 2: every prayer widget with a snapshot is drawn by
  `PrayerWidgetLargeRenderer`; narrow sizes (under 250x140dp) use
  `widget_current_prayer_small` (same ids): title and time left, bar,
  fard buttons (জা / আ / দে under 170dp wide), a sunnah/witr row from
  130dp high, the date from 165dp; undo bar replaces the parts row. The old
  `widget_current_prayer` layout is only the no-snapshot fallback; its
  old render code was removed.

### 66. iOS port, steps 1 and 2 (2026-11-11, PRs #145-#152)
Plan, audit, decisions and what is left: `docs/notes/ios_port_plan.md`
(Bangla; read it before any iOS work). The partner's test steps:
`docs/notes/ios_test_guide.md`. **Nothing has run on an iPhone yet**; only
the unsigned CI build and the Dart tests prove it.
- `ios/` exists (bundle id `com.amaltracker.app`, minimum iOS 15,
  `Podfile` and `Podfile.lock` committed). The first `pod install` on a Mac
  changes `project.pbxproj`; that change still has to be committed from
  the Mac (without the personal Team / bundle id edits).
- No Mac at hand: `.github/workflows/ios-build.yml` ("iOS build check",
  started by hand in Actions) builds without code signing and keeps the
  log as an artifact. Run it after Swift changes or before handing over.
- `hasAndroidNativeFeatures` (`lib/src/core/platform/app_platform.dart`)
  hides what has no iOS side yet: widgets, Device Permissions, full-screen
  reminder settings, the Android checks in the reminder sheet, and guards
  the native calls of sign-in and sign-out (`logout_reminder_cleanup.dart`;
  unguarded they broke both on iOS).
- Notifications on iOS (`reminders/data/notification_platform_settings.dart`):
  one init for every isolate, button categories in the app's language,
  sounds copied to Library/Sounds. Strong = a notification with a 28 s
  alarm sound, full-screen = a normal notification; alarm screen, missions
  and snooze need the native side (plan step 4, AlarmKit).
- 64 pending notifications on iOS (`notification_budget.dart`): Durood and
  Istighfar 14, focus timer 8, routine reminders 8, spare 4, fixed-time
  reminders always, the rest for prayer-linked reminders (3 days ahead in
  the usual case; Android keeps 7).
- Durood/Istighfar on iOS (`dhikr_interval_ios*.dart`): daily repeating
  notifications planned in Dart, a "Recited" button whose count is added
  when the app next runs; no "Not today", no full screen.
- Both platforms (user's decision): the app no longer opens with the
  sign-in screen. A new install starts with onboarding as a guest; the
  first step has a small "Already have an account? Sign in" link; signing
  in is otherwise in Settings. `splash_auth_screen.dart` is unused.
- Next: the partner's first iPhone run and fixes from it; then plan step 3
  (WidgetKit widgets), 4 (AlarmKit), 5 (Screen Time, needs Apple's Family
  Controls approval). Before the App Store: in-app account deletion (none
  exists), an Apple Developer account, a longer alarm sound if wanted.
- Working rule learned here: after a squash merge, sync `main` and make
  the new branch BEFORE editing files (a dirty tree made `git checkout
  main` fail unseen and stacked branches); send every git command's
  output to a log.

### 67. Jamaat times page is back (2026-11-12, branch fix/jamaat-times)
- `prayer/presentation/jamaah_times_screen.dart`: `JamaahTimesScreen`
  ("জামাতের সময়", `SettingsDetailScaffold`: what jamaat times are used
  for, then `JamaahSettingsPanel(showHeader: false)`), `openJamaahTimes`,
  `JamaahTimesLink` (a "জামাতের সময় সেট করুন" button).
- Entry: Settings → ইবাদত ও ডিভাইস, right under the prayer time settings;
  and the link under the two dead ends: the reminder sheet's
  `jamaahTimeNotConfigured` note and the salah lock's `salahLockNoJamaah`.
- Panel: `showHeader`, and "সময় মুছুন" clears a regular time (and today's
  change for that prayer).
- l10n `jamaahTimes*`, `jamaahClearTime` (run `flutter gen-l10n`).
- Test: `test/features/prayer/presentation/jamaah_times_screen_test.dart`.
- Same branch, user's decision: every "which routine time" choice is called
  "রুটিনে যোগ করুন" (`assignToRoutine`). The amal sheet's chips
  (`DailyAmalRoutineSelector`, was "কখন করবেন", one time) now pick several
  times like dhikr/reading and save with `setItemTimeKeys` (unknown keys
  kept; "যেকোনো সময়" clears the shown ones). The reflection sheet keeps one
  time but uses the same label. Test: `amal_routine_selector_test.dart`.
- "Jamaat first" (user's decision, option 3): a prayer with a regular
  jamaat time has its CORE reminder moved to `before_jamaah` (default 10
  min, lead chosen in the jamaat panel), so there is no second jamaat
  reminder and still 8 core reminders. `reminders/data/jamaah_core_reminders.dart`
  (`JamaahCoreReminders.follow/followAll/setLead`, provider
  `jamaahCoreRemindersProvider`). The old schedule is put aside in the
  synced setting `reminders.core_before_jamaah.<prayer>` and restored when
  the time is cleared (none saved: Dhuhr 13:00 fixed, others +30, Maghrib
  +5). That key also means "already moved": app starts (`followAll` in
  `reminderStartupProvider`) don't move it again if the user changed it by
  hand; only setting the jamaat time again does (`userSetJamaah`). An old
  separate `<prayer>_jamaah` (and `jumuah_jamaah` for Dhuhr) before-jamaat
  reminder hands over its minutes and is turned off. Friday: Dhuhr's core
  reminder follows the Jumu'ah time (resolver already does that); the
  Jumu'ah row in the panel then only shows a note. The schedule is
  replaced by id (`replaceReminderSchedule`, `ReminderScheduleSnapshot`),
  not `savePrayerRelativeReminder` (that dedupes by target). Body: the
  jamaat time text when the core rule is jamaah-type. Test:
  `test/features/reminders/jamaah_core_reminders_test.dart`.


### 68. Sun path and by-time view on the Dhikr and Reading pages (2026-11-13, branch feat/time-groups-dhikr-reading)
User's request (from a reviewer): the Amal page's split by prayer time on
the Dhikr and Reading pages too. User's decision: a dhikr/reading in
several routine times is listed under EACH of them (the Amal page keeps
"first time only").
- Shared: `AmalSunPathCard` takes `accent`, `headline`, `allLabel`,
  `dotSemantics`; `AmalGroupProgress(fraction:)` (Dhikr/Reading rings =
  average progress); `TimeSectionCard` (`tracker/presentation/widgets/`,
  was the Amal dashboard's private section); `watchSunPathDay`
  (`widgets/sun_path_day.dart`); `widgets/time_entries.dart`
  (`itemsByEveryTime`, `timeGroupProgress`, `ownTimeTarget`,
  `sessionAmount`, `dhikrTimeProgress`, `readingTimeProgress`);
  `routineTimesOf` / `routineTimesInDayOrder` in `routine_time.dart`.
  View state per page: `dhikrViewChoiceProvider` /
  `readingViewChoiceProvider` and their section toggles in
  `amal_view_controller.dart`.
- "All" = the old page unchanged (Dhikr: summary card, carousel, counter,
  list). A prayer picked: Dhikr shows the carousel of that prayer's dhikr,
  the counter (the picked dhikr, else the first unfinished) and one
  `TimeSectionCard` per routine time; counting there passes
  `routineSlot`, so it fills that time's session count like the routine
  page. A time with its own target (`slot_targets` / `sessionTarget`)
  counts that time's amount and the card shows "এই সময়ে x/y". Reading:
  sections; the log sheet gets the time (`ReadingItemCard.routineTime`).
- Not picked yet: opens at the current prayer when it has items. The
  tours switch to "all" first.
- Test: `test/features/tracker/time_entries_test.dart`.
- Same branch, the reviewer's other two points:
  - Routine reorder jumped and the page scrolled to the top: any item
    change reloads `routineDayViewProvider` (it watches
    `visibleRoutineTimesProvider` -> `routineItemsByTimeProvider`), and the
    page showed a loading card meanwhile. Now `skipLoadingOnReload: true`
    in `routines_screen.dart`, plus `_routineOrderOverrideProvider` in
    `routine_body.dart`: the dragged order shows at once (for 5 s, the
    saved order is the same by then), a failed save drops it and shows
    `routineOrderNotSaved`. The save itself was right. Test:
    `test/features/routines/routine_reorder_test.dart`.
  - Arabic names (user's decision: no setting, a popup): 
    `tracker/presentation/widgets/arabic_name.dart`. `ArabicAwareName`
    shows a name with Arabic letters in Noto Naskh (x1.1; at most 3 lines
    on cards) with a zoom icon; a tap opens `showArabicTextPopup` (the
    whole text big, A-/A+ 20..60 saved as the app's one Arabic size
    `ArabicFontSettings.fontSize`, the description under it). Used on
    routine cards (a card tap opens it too; dua-linked items keep the dua
    sheet), dhikr cards, tasbih counter, carousel (font only), amal and
    reading cards. Names never use the mushaf fonts. Test:
    `test/features/tracker/arabic_name_test.dart`.
  - Found on the phone: the Hafs font draws the Arabic comma "،" and
    semicolon "؛" as a dotted circle. 10 dua-book entries have the comma in
    `arabicText`; `QuranArabicText` now takes those two characters from
    Noto Naskh when the font is Hafs (not in the search-highlight path).


### 69. "লেখা ও পড়া": fonts, app text size, easy reading (2026-11-13, branch feat/reading-text)
User's decisions after a font study (fonts inside Muslim Bangla, GTAF
Hisnul Muslim and Muslim Pro on the user's phone; previews rendered with
the real files): Noorehuda is the default font, IndoPak the default script
(both only when nothing is saved); settings is step 1 of a settings
redesign (steps 2-3 below in Open items).
- Fonts: `assets/fonts/Arabic/noorehuda_Regular.ttf` is now Noorehuda
  v1.001 (the version GTAF and Muslim Bangla ship; noorehidayat.org was
  down; its licence in the font allows free distribution with any app).
  New: `ScheherazadeNew-Bold.ttf` (4.500, weight 700), Noto Naskh Bold
  (weight 700, existing file), family `AmiriQuranColored` (Amiri 1.003,
  COLR marks). OFL texts beside them. PDMS Saleem, Al Qalam, Al Mushaf,
  Me Quran were not taken (licence forbids or unknown).
- `ArabicFontMode` (stored by name, names never change): `noorehuda` is the
  legacy name of the IndoPak mushaf font (`QuranIndopak`), now used only
  for Quranic IndoPak text (it is in a private-use encoding only that font
  has); a saved `noorehuda` reads as `noorehudaText`. `notoNaskh` = Hafs
  (legacy name). New `noorehudaText`, `notoNaskhPlain`, `amiriColored`;
  picker order `arabicFontChoices`. Noorehuda has no alef wasla: 
  `QuranArabicText.displayTextFor` shows a plain alef there (display only).
- `ArabicFontSettings` gained `bold`, `lineSpacing` (`ReadingLineSpacing`),
  `banglaSize`, `easyMode`; `effective` applies easy mode (Arabic >= 40,
  Bangla >= 20, bold, wide lines; the chosen font stays, synthetic bold
  where a font has none). Parsing in `arabicFontSettingsFromMap`. Keys
  `arabic_font.bold`, `reading.line_spacing`, `reading.bangla_size`,
  `reading.easy_mode` (synced app settings).
- App text size: `AppTextScale` (0.9/1/1.15/1.3, key `app.text_scale`),
  `appTextScaleProvider`, applied in the root builder with
  `withAppTextScale` (`core/theme/app_text_scaler.dart`): normal keeps the
  phone's scaler, others multiply it, capped at 2.4. Never disables the
  phone's text size. Home screen widgets are native and not affected.
- UI: Settings → "লেখা ও পড়া" = `EasyReadingCard`, `AppTextSizeCard`,
  `ArabicFontSettingsCard` (script, font tiles with samples, size, bold,
  line spacing, live preview), `BanglaReadingCard`
  (`widgets/reading_settings_cards.dart`, `readingBanglaStyle`). Its tile
  subtitle shows the current choice. Dua sheet: effective size/bold/line
  height, easy-mode eye button, the new font menu; meaning and
  pronunciation follow the Bangla size (pronunciation upright in easy
  mode). The Arabic popup uses the chosen font and easy mode.
- Same branch, settings redesign steps 2-3 (user: "setting e kisui update
  hoy nai"): `settings_screen.dart` rebuilt from a list of `_SettingsEntry`
  (group, icon, title, current-state subtitle, keywords): a search bar
  (filters title/subtitle/keywords, results show the group), an account
  card with a sync chip, groups প্রদর্শন / নামাজ / রিমাইন্ডার / মনোযোগ /
  অ্যাকাউন্ট (mentor, flag) / সাহায্য, a sign-out button with a confirm,
  the version. Subtitles: theme · language, text size · Arabic font,
  location, jamaat count, "N টি বাকি" chip from `strongAlarmReadinessProvider`
  (notifications, exact alarm, full screen, alarm channel, battery). New
  `locks_hub_page.dart` (`LocksHubPage`: the four locks with on/off chips,
  then device permissions; `SettingsStatusChip`, `locksOnCount`). Lock
  switches stay on each lock's page (they ask for permissions). The
  reliability row opens `DevicePermissionsPage` (merging it with the
  strong-alarm readiness page is still open). No hard-coded strings left
  on the Settings home; the sub-pages still have some.
- Then made exactly like the approved mock (user: "erokom vabe full ta"):
  new list look `widgets/settings_list.dart` (`SettingsPlainScaffold`,
  `SettingsGroupLabel`, `SettingsGroup`, `SettingsRow`, `SettingsSwitchRow`,
  `SettingsValueLine`, `SettingsSwitchLine`). Home: plain title, search,
  avatar account row with sync chip, groups, sign-out row, version line;
  subtitles: widgets installed count, place · madhab, "দরূদ: প্রতি N মিনিট
  · পূর্ণ স্ক্রিন চালু", locks on by name, version on About. Help: one row
  to `HelpContactPage` (FAQ, contact, support the app). "লেখা ও পড়া": app
  text size with "ফোনের সেটিং মেনে চলুন" (`AppTextSettings`, keys
  `app.text_scale` + `app.text_follow_phone`, default follow; provider
  `appTextSettingsProvider`), Arabic card with লিপি / ফন্ট / লাইনের ফাঁক
  pickers (bottom sheets), size, bold, preview; Bangla size + "উচ্চারণ
  দেখান" (`showTransliteration`, key `reading.show_transliteration`, the
  dua sheet hides the section); easy mode card last. Locks: switches
  (hard mode asks via `confirmLeaveHardMode`), daily limits row, usage
  access and overlay rows with ✓ or "দিন" (re-read on resume).
- Bottom bar rule (checked 2026-11-14): sub-pages are pushed inside the
  tab, so the bar stays on screen everywhere (no hide rule). Lists must end
  with room for it: `PremiumPageScaffold` reserves 192, `SettingsPlainScaffold`
  uses `settingsBottomBarReserve` (bar + gap + 24). Bottom sheets that
  should cover the bar use `useRootNavigator: true` (the font/লিপি pickers).
- IndoPak font (user: "most user friendly", 2026-11-14): IndoPak Quran text
  always uses the IndoPak font (its PUA marks). The dua sheet's font button
  then reads "ইন্দোপাক ফন্ট" (i) and opens a dialog explaining it, with
  "উসমানী পাঠে দেখুন" (switches the script). Settings: an info line under
  the font row and in the font picker while লিপি = ইন্দোপাক (the picked
  font still applies to the other duas). l10n keys `indopakFont*`.
- Font research (2026-11-14): fonts of 10 Quran apps on the user's phone
  identified (files outside the repo in `D:\claude resources\font ss\`).
  Added the official KFGQPC Hafs Bold v0.13 (`UthmanicHafs1B-Ver13.ttf`,
  Hafs weight 700, from github.com/nuqayah/qpc-fonts; licence
  `KFGQPC-EULA.txt`). Test `test/core/font_assets_test.dart` (every font
  asset exists with exact case). Licence finding: our IndoPak font is
  QuranWBW's ("not for distribution without written notice"), so the user
  should get written permission from quranwbw@gmail.com (also for AlQuran
  Neo, the "Neo IndoPak" font). All findings for the Quran feature (image
  mushafs, QCF page fonts, tajweed COLR fonts, licence table, the U+06DF
  mark issue in every Hafs version) are in `docs/notes/claude_quran.md` 4.8.
- Tests: `test/features/settings/reading_settings_test.dart` (parsing,
  easy mode, text scaler, tap-target guidelines, no overflow at 2x),
  `quran_text_test.dart` updated.

### 70. Routine: one time at a time (2026-11-14, PR #159)
User's idea (the routine page was "one huge page"), mock approved.
- Today tab: a row of time chips (`widgets/routine_time_chips.dart`) right
  under the day switcher: every routine time of the day with done/total or
  its start, a dot and "এখন" on the running one, last night's carried-over
  block as "(গত রাত)", and "পুরো দিন" (the old whole-day timeline). Then the
  day total + "নতুন সময়", the picked time, untimed tasks, and the nudge
  switch at the end.
- Picked chip: `routineSelectedChipProvider` (null = follow the clock:
  running, else next, else last; `routineAutoBlock`, `routineShownBlock`,
  `routineChipId` in `routine_helpers.dart`). A sideways swipe moves to the
  time before/after. Home's "routine now" card selects its time.
- One time shown alone (`_RoutineSlotSection.focused`): full width, a
  progress bar, kind filter (সব/আমল/যিকির/পড়া/দোয়া with counts,
  `routineCategoryFilterProvider`, `routineItemCategory`), items grouped by
  kind, done ones folded under "সম্পন্ন Nটি · দেখুন"
  (`routineShowDoneProvider`, `routineFocusedItems`), "মাশাআল্লাহ" when all
  done. Dragging inside a part of a time keeps the rest in place
  (`reorderWithinSubset`). The tour follows the shown time.
- Tests: `test/features/routines/routine_focus_view_test.dart`.

### 71. Routine: dua reader (2026-11-14, branch feat/routine-dua-reader)
- `dua_reader/routine_dua_reader.dart`: full screen (root navigator) pager
  over the duas of one routine time in routine order. Opens at the tapped
  dua, or from "সব দোয়া পড়ুন" / "বাকি Nটি দোয়া পড়ুন" (dua filter) and
  "পড়ুন ▶" (dua group header) at the first unread one
  (`routineDuaRefs`, `routineDuaReaderStart`, `routineDuaId`).
- Swipe or ‹ ›; "পড়েছি, পরেরটা" marks the dua done for today
  (`setDailyAmalCompletion`) and moves on; "বাতিল" unmarks; dots (read =
  green) and "পরের: …"; a last page "মাশাআল্লাহ" / "বাকিগুলো পড়ুন".
- Each page is `DuaDetailSheet(embedded: true)` (no sheet corners or height
  cap, no action dock), so fonts, size, easy mode and IndoPak notes are the
  same as in the dua book.
- Tapping any dua item of a routine time now opens the reader (before: one
  dua sheet).
- Test: `test/features/routines/routine_dua_reader_test.dart`.
- Next (planned, user agreed): the same session mode for dhikr (tap
  anywhere to count, auto next at the target). Done in 72.

- Dua names in the app's language (2026-11-15, branch
  fix/routine-dua-names): a dua item keeps the title of the language it was
  added in. When that title is in the other app language (English letters
  only in a Bangla app, Bangla letters in an English one), the routine card,
  the other-day list and the reader's "পরের: …" show the dua's name in the
  app's language (`routine_dua_title.dart`: `routineItemTitle`,
  `routineTitleInOtherLanguage`, `routineDuaEntryProvider`). A title in the
  app's language or in Arabic is the user's and stays. Stored titles are not
  changed (sync). The Amal page and the widgets followed in 75. Test:
  `routine_dua_title_test.dart`.

### 72. Routine: dhikr session (2026-11-14, branch feat/routine-dhikr-session)
Routine redesign step 3.
- `dhikr_session/routine_dhikr_session.dart`: full screen (root navigator)
  pager over the dhikr of one routine time in routine order
  (`routineDhikrIds`), each page the big `DhikrTasbihCounter`. Opens at the
  tapped dhikr, else at the first unfinished one
  (`routineDhikrSessionStart`).
- Counting goes through `addDhikrCount(routineSlot:)` like the routine
  page, clamped to 0..target. The count and target are the time's own
  (`slot_targets`) when it has one, else the day's (`routineDhikrCount`,
  `routineDhikrOverallTarget` in `routine_helpers.dart`).
- Reaching the target buzzes (heavy haptic) and moves to the next page
  after 0.9 s, once per dhikr, and not for a dhikr that was already done
  when its page opened (`_doneOnArrival`, `_advanced`).
- Header "{time} · যিকির" with n/total, dots (done = green, up to 15),
  bottom bar ‹ "পরেরটা" › with "পরের: …"; a last page "মাশাআল্লাহ" or
  "কিছু যিকির বাকি আছে" with "বাকিগুলো শেষ করুন" and "রুটিনে ফিরে যান".
- Entry points (`routine_body.dart`): tapping a dhikr item of a routine
  time opens the session at it; the dhikr filter shows "যিকির শুরু করুন" /
  "চালিয়ে যান: বাকি Nটি" / "যিকির আবার করুন"; the dhikr group header has
  "শুরু".
- l10n: `routineStartDhikr`, `routineDhikrRest`, `routineDhikrAgain`,
  `routineDhikrShort`, `dhikrSession*` (reuses the `duaReader*` texts for
  next/finish/back).
- Test: `test/features/routines/routine_dhikr_session_test.dart`.

### 73. Settings sub-pages: texts to l10n (2026-11-14, branch fix/settings-l10n)
Open item 00, first part (user's request).
- `settings_expansion_pages.dart` (Home screen widgets, Device
  Permissions, FAQ, Contact & feedback, Report an issue, Send feedback,
  Support the app, About & policies): every `isBn ? '...' : '...'` and the
  English-only titles now come from l10n (about 120 keys, prefixes
  `widgetsPage*`, `permissionsPage*`, `faq*` (`faqQ1..7`, `faqA1..7`),
  `contact*`, `support*`, `about*`, plus `settingsCheckingStatus`,
  `settingsDeviceFallback`). Page titles reuse the Settings home keys
  (`settingsWidgetsTitle`, `settingsTileDevicePermissions`,
  `settingsFaqTitle`, `settingsContactTitle`, `settingsSupportAppTitle`,
  `settingsAboutTitle`, `settingsAboutSubtitle`, `settingsVersion`,
  `close`), so a page title matches its row.
- English texts are unchanged (tests look for them). Bangla texts were
  rewritten in plain Bangla (they were half English: "Widget status
  পরীক্ষা করা যায়নি। Manual setup ..."). `_HomeWidgetPinRow` lost its
  `isBangla` parameter, `_faqItems` takes `AppLocalizations`.
  `_NumberedInstruction` still picks Bangla or English digits.
- `settings_showcase.dart`: the two tour steps with inline texts use
  `settingsShowcaseAppearance*` / `settingsShowcaseWidgets*`.
- About page fallback version (before `PackageInfo` loads) was a stale
  "2.0.1 (35)"; now "…".
- Left in English on purpose: support email subjects and the diagnostics
  block (they go to the developer), the app name, `StateError` texts, the
  bilingual search keywords in `settings_screen.dart`, and the debug
  cards (`debug_data_card.dart`, `force_repair_sync_card.dart`) that only
  the unreachable `CloudBackupSyncPage` shows.
- Test: `settings_expansion_smoke_test.dart` (Bangla FAQ question
  updated).
- Found, not changed (ask first): the widgets page lists only the prayer,
  daily amal and dhikr widgets; the routine widget (`RoutineWidgetProvider`,
  W4/W5, section 62) has no row there.

### 74. Release 2.2.0+2078 to production (2026-11-15)
- Ships everything since 2.1.0+64 (#145-#163): iOS port steps 1-2 (no
  effect on Android), jamaat times page, sun path on Dhikr/Reading, fonts
  and "লেখা ও পড়া", settings redesign and texts, routine time chips, dua
  reader, dhikr session, dua names in the app's language.
- No AndroidManifest, Gradle or Supabase change since 2.1.0: no new Play
  declarations, nothing to apply on the server.
- Checklist and Play release notes: `docs/notes/release-2.2.0.md`.

### 75. Small fixes after 2.2.0 (2026-11-16, branch fix/small-after-2.2.0)
- Dua names in the app's language everywhere: the rules moved to
  `dua/utils/dua_item_title.dart` (`duaIdOfItem`, `titleInOtherLanguage`,
  `duaEntryByIdProvider`, `duaAwareItemTitle` for screens,
  `duaAwareItemTitles` for code without a context);
  `DuaL10nHelper.entryTitleFor(entry, bangla:)` is `entryTitle` without a
  context. Used by the routine (wrapper `routine_dua_title.dart`), the
  Amal page card (`TimelineAmalContent`, now a ConsumerStatefulWidget),
  and the Amal and routine home widgets (`buildAmalWidgetSnapshot` /
  `buildRoutineWidgetSnapshot` take `titleOverrides`).
  The note under the name too (`duaAwareItemDescription`: a dua item's
  description is the meaning in the language it was added in; the Amal
  card and the routine card show the meaning in the app's language,
  `DuaL10nHelper.entryMeaningFor`).
- Settings → widgets page lists "আজকের রুটিনের উইজেট" too (keyName
  `routine`, pins `RoutineWidgetProvider`); l10n `widgetsPageRoutine*`.
- Hafs: KFGQPC fonts (v0.18, Bold, v2.2) draw U+06DF as a base glyph, a
  ring after words like قَالُوٓا۟; `QuranArabicText.displayTextFor` shows it
  as U+06E0 (the mark KFGQPC's own text uses) in Hafs only.
- Tests: `test/features/dua/dua_item_title_test.dart`,
  `widget_pin_request_test.dart` (routine row, 4 manual-setup buttons).

### 76. One phone-settings page; sync page linked and pull fix (2026-11-16, branch fix/phone-reliability-page)
- "ফোন যেন রিমাইন্ডার না আটকায়" is one page now
  (`settings/presentation/phone_reliability_page.dart`), built from one
  list (`settings/application/phone_reliability.dart`: `PhoneCheck`,
  `PhoneCheckFacts`, `phoneCheckRows`, `phoneChecksMissing`,
  `phoneCheckPromptRows`). Rows: notifications, exact alarm, full screen,
  alarm channel (group "রিমাইন্ডার ও অ্যালার্ম"); battery, auto-start only
  on aggressive brands (group "অ্যাপ বন্ধ থাকলেও") with the brand guide
  (`DeviceAlarmSettingsCard`) folded under it; usage access and overlay
  only while a lock is on; location (shown, not counted: a city picked by
  hand needs none); then the guidance switches and the screen-on note.
  Each row has ✓ or a "দিন" button (`PhoneCheckTile`, `runPhoneCheck`).
  Auto-start can't be read from Android: the button opens the brand page
  and stores the user's word (`autoStartAcknowledgedProvider`, the
  prompt's `reliability_prompt.auto_start_ack`). Notifications: the first
  tap asks, later taps open the app's notification settings.
- One source: `reminderReliabilityStatusProvider` (its `refresh` no longer
  sets loading, so rows and the chip don't flicker on resume). The
  Settings row's "N টি বাকি" is `watchPhoneChecksMissing` (same rows as
  the page). Opened from the Settings row, the Reminders page tile
  (`NotificationSettingsCard`), the widgets page status tile and the
  compact strong-alarm card's "এখন ঠিক করুন" (it had no action before).
- The reliability prompt uses the same tiles and shows only the missing
  on-time rows (notifications, exact, full screen, battery, auto-start),
  plus "সব সেটিং দেখুন" (opens the page; counts as done, no snooze).
  Its rule for when to show is unchanged.
- Removed: `DevicePermissionsPage`, `_PermissionStatusRow`,
  `strong_alarm_readiness_screen.dart` (the user's `git rm`), and the
  unreachable `PrivacyDataPage` and old `AboutPage`.
- Sync: the profile page has "সিঙ্ক ও ব্যাকআপ" → `CloudBackupSyncPage`
  with an "এখনই সিঙ্ক করুন" button (`_SyncNowButton`, snackbar
  done/failed); its repair and developer cards still show only in debug
  builds. The card's "Error:" is l10n `cloudSyncErrorLabel`.
- Sync card (`CloudSyncAuthCard`): text on full-width lines, retry and
  sign-out below (a trailing button row squeezed it into a one-letter
  column); the error is cut at 4 lines.
- Sync bug seen on the user's phone (2026-11-16): "Remote tracker log
  references a tracker item that is not in local Drift" failed every
  pull and kept the cursor, so sync stayed broken. Cause: a delete of an
  item the phone never had is skipped, so its logs have no parent. Now
  `Phase7SyncRemoteApplier.applyChanges` keeps rows whose parent is
  missing (`SyncMissingParentException`) in sync metadata
  `phase7_pull_deferred_changes`, retries them with every later page
  (table order, a newer copy replaces the old), and drops them after 60
  days; at most 1000 kept. The same holds for a bootstrap restore (it
  no longer fails whole on one orphan row). Tests in
  `phase7_pull_sync_test.dart` and `bootstrap_restore_applicator_test.dart`.
- Reminder hub "পরিচালনা" group cards: name and count on one line, then
  the subtitle and the default delivery (the floating count and a second
  delivery chip squeezed the name into "ন...").
- Tests: `test/features/settings/phone_reliability_test.dart`,
  `reliability_prompt_test.dart` updated.

### 77. Brother / sister on the prayer page (2026-11-17, branch feat/prayer-gender)
Plan and the user's decisions: `docs/notes/gender_jamaat_plan.md` (project
doc `claude/gender_jamaat_plan.md`). Step 1 of 2 (step 2: takbir-e-ula /
masbuq split, optional switch).
- Login was already not the first screen (since #152 / 2.2.0); only the
  small "already have an account?" link on the first onboarding step
  stays (L1).
- `prayer/domain/prayer_gender.dart`: `PrayerGender`, synced settings
  `profile.gender` (male/female/none) and `profile.gender_asked`;
  `FardMark` (jamaah, awal, late; `widgetType` fard_*), `fardMarksFor`,
  `excusedAllowedFor`, `jumuahAllowedFor`, `fardMarkStatuses`,
  `fardMarkOf`. None set = everything offered, as before.
- A man: no "ছাড়" (fard, Jumu'ah, whole-day switch); an old excused mark
  still shows. A woman: no jamaat button, no Jumu'ah mode; awal/late are
  stored with jamaat `not_applicable`, so the record scores itself
  (`prayedFardScore` in `prayer_stats_rules.dart`, also used by the prayer
  page's progress): congregation 1, late 0.5, alone 0.5, on time with
  not_applicable 1, kaza 0.3. Changing gender later leaves past days.
  Dashboard's jamaat tile shows awal count for a woman; calendar counts
  not_applicable prayers as alone.
- `prayer/data/prayer_gender_service.dart`: `prayerGenderProvider`,
  `prayerGenderAskedProvider`, `PrayerGenderService.save` (a woman:
  Jumu'ah tracking off, separate jamaat reminders turned off but kept,
  G3; core reminders follow the jamaat only for a man via
  `JamaahCoreReminders.jamaatApplies`; widgets redrawn), `markAsked`.
- Asked in onboarding (new step `gender` after language; "পরবর্তী" needs an
  answer, saved at once), once on the prayer page for existing users
  (`maybeAskPrayerGender`, "পরে" = never again), and changeable on the
  profile page (`PrayerGenderCard`, signed in or not) and found from
  Settings → নামাজ.
- Widgets: the snapshot's `fardButtons` (Dart model and Kotlin
  `FardButtons`) list the buttons; the large prayer widget and the
  routine widget show only those (a woman: আউয়াল, দেরি). Native days
  keep them through the engine template. Widget taps use
  `fardMarkStatuses` too.
- Tests: `test/features/prayer/prayer_gender_test.dart`,
  `jamaah_core_reminders_test.dart` (2 new), Kotlin `FardButtonsTest`.
- Lesson (first phone build never asked): `ref.read(streamProvider.future)`
  with no listener stays paused in Riverpod 3 and never completes. Read
  the repository directly (or watch the provider) instead.

### 78. Jamaat split: takbir-e-ula / masbuq (2026-11-17, branch feat/jamaat-split)
Step 2 of `docs/notes/gender_jamaat_plan.md` (decisions J1-J3).
- Synced setting `prayer.jamaat_split` ("1" = on, off by default), a man
  only (`jamaatSplitApplies`); switch on the profile's prayer card
  (`PrayerGenderService.setJamaatSplit`, widgets redrawn).
- New `JamaatStatus.congregationMasbuq` (`congregation_masbuq`), score 0.8
  (`prayedFardScore`). `congregation` is takbir-e-ula when the split is on
  (old "jamaat" marks keep 1 point). Mudrik (first takbir missed, no rakat
  missed) = takbir-e-ula (J1). `isCongregationStatus` counts both kinds
  (dashboard, calendar, routine widget). Stats label "মাসবুক".
- `FardMark.takbirUla` / `masbuq` (`fard_takbir_ula` / `fard_masbuq`);
  page: তাকবীরে উলা, মাসবুক, আউয়াল, বাকি, দেরি, ... plus a one-line hint;
  widgets (`widgetFardMarksFor`): তাকবীরে উলা, মাসবুক, আউয়াল ("late" only
  in the app, J3). Kotlin `FardButtons` knows the two types
  (`typeForStatus(status, types)`, `labelRes`, short labels T/M from the
  snapshot), native mark status `masbuq`.
- Scoring sheet shows তাকবীরে উলা +1.0 / মাসবুক +0.8 when on.
- Supabase: the live `sync_push_v1` / `_phase9h_base` only list
  `jamaat_status` as an allowed key (checked 2026-11-17); no value check
  in the functions. A table CHECK constraint was still to be checked.
- Tests: `prayer_gender_test.dart` (split group), Kotlin `FardButtonsTest`.

### 79. Takbir-e-ula 40 days (2026-11-17, branch feat/takbir-ula-40)
Decision J4 of `docs/notes/gender_jamaat_plan.md`.
- `prayer/domain/takbir_ula_streak.dart`: `isTakbirUlaLog` (prayed,
  congregation, not late; a Jumu'ah prayed counts), `takbirUlaProgress`
  (full days in a row, all five; today in progress does not break it; a
  day without marks breaks it), goal 40.
- `PrayerRepository.watchPrayerLogsBetween`; `takbirUlaProgressProvider`
  (family by today, looks back 120 days).
- `TakbirUlaCard` on the prayer page (today only) for a man with the
  jamaat split on: "তাকবীরে উলা: N/40 দিন", progress bar, today's N/5, the
  rule and Tirmidhi 241; from 40 on "আলহামদুলিল্লাহ! টানা N দিন".
- Test: `test/features/prayer/takbir_ula_streak_test.dart`.

### 80. Dhikr reset can be undone (2026-11-17, branch feat/dhikr-reset-undo)
- `DhikrTasbihCounter.onRestore(count)`: "রিসেট" (count > 0) shows a 6 s
  snackbar "গোনা ০ করা হয়েছে" with "ফিরিয়ে নিন", which puts the old count
  back (dhikr page: `setDhikrCount`; routine session: adds it back). No
  confirm dialog. At 0 nothing happens. The alarm screen's counter has no
  undo (its reset does nothing).
- Test: `test/features/tracker/dhikr_reset_undo_test.dart`.

### 81. Meta app events for install ads (2026-11-17, branch feat/meta-app-events)
Full report and the owner texts (privacy policy, Data safety, AD_ID):
`docs/notes/meta-app-events.md`. Version 2.2.1+2082.
- `facebook_app_events` ^0.34.0 (Meta SDK 19, Install Referrer 2.2).
  Android only; iOS Info.plist has the App ID with the SDK off.
- Client token: `android/local.properties` `facebook.clientToken=...`
  (git-ignored), into `resValue` in `android/app/build.gradle.kts`; a
  release build without it stops. App ID 1598320554918228 hardcoded.
- Sent: the SDK's install / app open (with the advertising ID) and
  `first_prayer_logged` once per new install (`FirstPrayerEvent`,
  `PrayerRepository.onPrayedMark`, start-up baseline check). Nothing
  personal. SDK 19 metadata extras off; ADSERVICES audience/topics removed.
- Test: `test/core/analytics/first_prayer_event_test.dart`.

### 82. Item metadata sync fix (2026-11-17, branch fix/item-metadata-sync)
Bug: after a sync, routine duas showed as plain amal, per-time targets and
order were gone, and adding a dua again made a copy. `tracker_items.metadata_json`
on the phone (dua link `source`/`duaId`/`sourceReference`, `slot_targets`,
`slot_sort_orders`, preset `key`/`preset`) never reached the server's
`metadata_json`: daily amal items sent it only as `schedule_json`, dhikr and
reading items only as `arabic_text`/`translation`/`transliteration` /
`source_type`. Pull, restore and conflicts read only `metadata_json` and
wrote `{}` over the phone's (pull applies this phone's own rows too).
Confirmed on the live DB: three "নিদ্রা যাইবার সময়ের দু'আ" rows, all
`metadata_json = {}`, the dua data in `schedule_json`. The live push
function (`sync_push_v1_phase9h_base`) already allows and updates
`metadata_json` for all three tables (checked 2026-11-17), so no migration.
- `lib/core/sync/domain/item_metadata_sync.dart`: one place for it.
  `forPush` (whole metadata), `fromRemote` (`metadata_json`, else
  `schedule_json` for tracker_items = complete, else the copied columns for
  dhikr/reading = partial), `merge` (no remote metadata: keep the phone's;
  complete: remote wins but identity keys the remote lacks are kept;
  partial: laid over), `fill` (repair: phone keys win), `sameMetadata`.
- Push: the three item mappers send `metadata_json`;
  `PendingSyncOperation.toJson` makes it an object, and for old queued
  tracker_items ops without it sends their `schedule_json` as it.
- Pull (`Phase7SyncRemoteApplier._applyTrackerItem`), restore
  (`BootstrapRestoreTableMapper.trackerItemChange` passes the row's
  `metadata_json`/`schedule_json`/copied columns as they are) and
  conflicts (`SyncConflictResolver._applyServerPayload`; it also cast a
  Map to String before) all store `ItemMetadataSync.merge`.
- Self-heal: a pulled row with empty `metadata_json` while the phone has
  metadata is pushed back (`_pushMetadataTheServerLacks`, base = pulled
  version). An older build (another phone, the PC) that pushes `{}` gets
  it back on its next pull; it stops because the pushed row has metadata.
- `addDuaToRoutine` links a "Dua"-category item with the same title and no
  `source` again instead of making a copy.
- One-time repair per account (`lib/core/sync/application/item_metadata_repair.dart`,
  repository part `tracker_repository_metadata_repair.dart`), run by
  `AppSyncService.requestSync` after a successful pull (through
  `syncRunItemMetadataRepairProvider`; `app_sync_service_test` overrides it):
  1. reads all item rows with the bootstrap restore RPC (read only),
     `fill`s each local item, pushes items whose row has no
     `metadata_json`;
  2. relinks "Dua"-category items without `source` by title (stored,
     Bangla or English title of exactly one dua);
  3. merges copies of the same `duaId`: keeps the one with a reminder,
     else the oldest; takes all their routine times; archives the others
     (their history stays). Two or more copies with reminders: left alone.
  Flag `item_metadata_repair_v1:<userId>` in sync_metadata: `done`, or the
  attempt count (at most 3).
- Tests: `test/core/sync/item_metadata_sync_test.dart`,
  `test/features/tracker/item_metadata_repair_test.dart`.

### 83. Routine review fixes #1-#11 (2026-11-18, branch fix/routine-review)
The 11 findings of the routine code review (2026-11-17). The user decided
#7: the day starts at Fajr.
- #1, #2, #11 (`tracker_repository_dhikr.dart`, `addDhikrCount`): in a
  routine time with its own target (`slot_targets`, `dhikrRoutineSlotTarget`)
  the time's count is capped at that target and the day's count is not
  capped (times' targets may add up to more than the day's); otherwise the
  day target caps as before. The cap is applied to the saved counts inside
  the write, so fast taps never pass it. New `limitToSlot` (default true):
  false takes "−" from the day's count (the counter shows the day's count),
  the time's count losing only what it has. `setDhikrSlotCount` (a time's
  count absolute, the day's changes by as much) and `restoreDhikrLog`
  (`DhikrLogCounts`: the day's count and every time's) write through
  `_writeDhikrCounts` with no cap.
- Session (`routine_dhikr_session.dart`): "−" uses `limitToSlot` = time has
  its own target; reset = `setDhikrSlotCount(0)` with an own target, else
  `setDhikrCount(0)` like the dhikr page.
- #3, #4 (`DhikrTasbihCounter.captureRestore`, replaces `onRestore`): called
  at the reset, before it is saved; returns what puts the counts back. The
  dhikr page and the session capture `DhikrLogCounts` and the repository
  then, so undo restores the times' counts too and works after the counter
  shows another dhikr or the session is closed.
- #5: `routineFocusBlock` (running block of the rule, else its own block of
  the day) for both the chips and the timeline; `select` clears Home's
  request.
- #6: `routineSelectedChipProvider` is autoDispose, rebuilds (no pick) on a
  new `todayDateProvider` day, and `followClock` drops a pick once the clock
  moves to another time than when it was picked.
- #7: `routineProgressForDayProvider(day)` (family; `routineProgressProvider`
  = today). A carried-over block ("(গত রাত)") uses the day before's
  progress (`previousSummaryMap` in chips and timeline) and writes on
  `block.statusDay` (`logDay` through the time section, item card, dhikr
  input, reading/reflection sheets, dua reader and dhikr session). Home's
  card uses the block's day too. The widget: carried rows get `dateIso`
  (the day before) and the day before's logs, are left out of today's
  progress, and their taps are queued on that day.
- #8: `routineDoneText`: "all done" only when every item of the time is;
  a picked kind that is done says `routineKindAllDone(kind)`.
- #9: widget dhikr rows carry `slot`/`slotOwn`; with an own target they show
  the time's count and target. "+" sends `routineSlot` in the queue entry
  (`AmalWidgetActionEvent.routineSlot`, `WidgetActionEvent.routineSlot`,
  merged only with the same slot) and the app adds it with that slot; "+"
  stops at the row's target. Kotlin: `findRow(kind, id, slot, dateIso)`,
  `addDhikrCount` (day rows and the slot's own row), amal done per day,
  undo matches slot and day.
- #10 (`arabic_name.dart`): with easy reading on, A− stops at the easy size
  (40) and says so (`arabicEasyModeMinNote`); it no longer saves a size
  that changes nothing on screen.
- Several routine times (user, 2026-11-18): the "when" dialog
  (`showRoutineSlotPickerDialog`) picks any number of times, the item's
  times picked to start with (unlisted keys kept). The dua book
  (`setDuaRoutineTimes`), the amal list and the reading/reflection menus
  save them with `setItemTimeKeys`; before, a second time moved the item
  out of the first (`moveItemTime`).
- No undo bar on the widgets (user, 2026-11-18): the routine widget's
  and the wide prayer widget's 4 s "ফিরিয়ে নিন" bar hid the rows, so the
  next "+" did nothing. Marks no longer save an undo record
  (`RoutineWidgetDataStore`, `PrayerWidgetActionReceiver`); the undo code
  paths stay but are never reached. Undo is only in the app, for the
  dhikr reset.
- New l10n: `routineKindAllDone`, `arabicEasyModeMinNote`,
  `routinePickTimesHint` (generated files updated by hand).
- Tests: `test/features/tracker/dhikr_routine_counts_test.dart`,
  `dhikr_reset_undo_test.dart`, `test/features/routines/routine_focus_view_test.dart`,
  `routine_chip_pick_test.dart`, `routine_progress_day_test.dart`,
  `test/features/tracker/dua_routine_times_test.dart`,
  `test/features/widgets/routine_widget_snapshot_test.dart`, Kotlin
  `RoutineWidgetDataStoreRowsTest`.

### 84. Routine habits (2026-11-18, branch feat/routine-habits)
Everyday things that are not ibadah (walk, exercise, eating eggs) live
only in the routine (user, 2026-11-18): no page of their own, not in the
amal list or widget, not in the amal stats, calendar, day detail, Home
progress, partner stats or smart reminders. They show in the routine's
time pages, slot counts, "পুরো দিন" and the routine widget.
- Data: `TrackerSection.habit` ('habit'), ticked yes/no in
  `daily_amal_logs`. No migration: the server's push function does not
  check `tracker_items.section` (checked with SQL on 2026-11-18). It does
  check category sections, so habits belong to one hidden daily-amal
  category (`iconKey` `routine_habit`, `routineHabitCategoryIconKey` in
  `core/database/routine_habit_filter.dart`), made on first use and left
  out of `watchCategories`/`getCategories`.
- `notRoutineHabitItem(db, logItemIdColumn)` keeps habit logs out:
  `watchDailyAmalLogsForDate`, day detail (`day_amal_loader.dart`), the
  calendar's first-amal date, the smart engine's low-progress count.
  `watchRoutineTickLogsForDate` returns amal and habit ticks (routine
  progress, routine widget). `loadTrackerLogSnapshot` lets a habit take an
  amal log (`isHabit`); habit ticks write no smart completion event.
- `tracker_repository_habits.dart`: `createRoutineHabit`,
  `setRoutineHabit(id, habit:)` (an amal item moves to habits and back with
  its ticks, times and reminder; its old category is kept in metadata
  `habitFromCategoryId` and restored), `renameTrackerItem`.
  `createTrackerItem` takes a habit in a daily-amal category.
- Routine UI: kinds are amal · dhikr · reading · dua · habit · self-review
  (`RoutineItemCategory`; reflection/gunah items are their own
  "আত্মপর্যালোচনা" kind now). "+ যুক্ত করুন" has "নতুন অভ্যাস" (name, then
  in that time). The ⋮ menu (`routine_item_menu.dart`): habits get rename,
  change times, reminder, back to amal, delete; an amal gets "অভ্যাসে
  সরান". The user moves items by hand; nothing is moved automatically.
- Old builds (partner, PC) show habits as amal until they update.
- New l10n: `routineKindHabit`, `routineKindReflection`, `routineNewHabit`,
  `routineNewHabitHint`, `routineHabitName`, `routineRenameItem`,
  `routineChangeTimes`, `routineMoveToHabit`, `routineMoveToAmal`,
  `routineMovedToHabit`, `routineMovedToAmal`, `routineDeleteHabit`,
  `routineDeleteHabitBody` (generated files updated by hand).
- Tests: `test/features/routines/routine_habits_test.dart`.

### 85. Dhikr page counter in a routine time (2026-11-18, branch fix/dhikr-page-time-counter)
Left over from the routine review: on the Dhikr page with a prayer picked
on the sun path, the big counter showed the day's count against the day's
target but counted into the routine time. When that time had its own
target and was full (after Fajr 33/33, day 33/100), a tap showed 34 and
saved nothing. User's rule: "সব যিকির" shows the day, a picked time shows
that time.
- `dhikrCounterIn(item, log, time)` (`tracker/presentation/widgets/time_entries.dart`):
  the time's count and own target when it has one (like
  `routineDhikrCount` in the session), else the day's.
- `dhikr_dashboard.dart` by-time view: the counter and milestone row use
  it; "−" passes `limitToSlot: own`; reset with an own target is
  `setDhikrSlotCount(0)` (only that time; the day goes down by as much),
  else `setDhikrCount(0)`; undo (`captureRestore`) as before. Under the
  counter, when it shows a time, a line with the day's count
  (`dhikrDayTotal` / `dhikrDayTotalNoTarget`, "আজ মোট: 53/100"). The
  "সব যিকির" view is unchanged.
- Tests: `test/features/tracker/time_entries_test.dart` (group "Dhikr page
  counter in a routine time").

### 86. Release 2.2.2+2083 to production (2026-11-18)
- Ships #172-#175: item metadata sync fix, routine review fixes, routine
  habits, Dhikr page per-time counter. Most urgent: older builds lose
  per-time dhikr targets and other item metadata on every sync (a user's
  report on 2026-11-18 was this bug on 2.2.1).
- No AndroidManifest, Gradle or Supabase change since 2.2.1+2082.
- Checklist and Play release notes: `docs/notes/release-2.2.2.md`.

### 87. Preset quick fixes (2026-11-18, branch feat/preset-quick-fixes)
Step 1 of the preset plan in the Claude Doc "আমল ট্র্যাকার — প্রিসেট ও
ডিফল্ট তালিকা" (section "প্রস্তাব", part 1; the user approved the plan
2026-11-18). Presets only: items users already have are not changed.
- Amal page: "মিসওয়াক স্টার্টার" and "আয়াতুল কুরসি স্টার্টার" now add ONE
  item each (`use_miswak` = "মিসওয়াক ব্যবহার", new `ayatul_kursi` =
  `presetAyatulKursi`) in all five "after the prayer" times instead of five
  items. `DailyAmalPresetItem.routineSlots` (list) and `legacyKeys` (an old
  per-prayer item counts as already added). Surah Mulk preset: before sleep
  (Tirmidhi 2892, as in onboarding).
- Dhikr page: categories are the built-in Tasbih / Istighfar / Durood (no
  more new "প্রশংসা" / "ক্ষমা প্রার্থনা" categories); SubhanAllah,
  Alhamdulillah, Allahu Akbar after every prayer (Muslim 597).
  `DhikrPresetItem.routineSlots`.
- Reading page and onboarding: Quran after Fajr, tafsir after Maghrib,
  hadith after Isha; onboarding tasbih after every prayer. The finish step
  shows "৩৩ বার · প্রতি নামাজের পর" (`onboardingPresetAfterEveryPrayer`).
- Fixed on the way: the amal preset's dedupe never matched the Bangla
  titles "সূরা ইয়াসিন", "সূরা ওয়াকিয়াহ", "সূরা মুলক" (adding the pack twice
  made copies); `DailyAmalL10nHelper` knows them now.
- Spelling: "মিসওয়াক স্টার্টার" (was মেসওয়াক). Other spellings (দরুদ/দরূদ,
  যিকির/জিকির) left for later: they are in many strings.
- Packs are public for tests: `dailyAmalPresetPacks`, `dhikrPresetPacks`,
  `readingPresetPacks`. Test: `test/features/tracker/preset_quick_fixes_test.dart`.
- Next steps of the plan: see 88, then own message on any reminder, new
  routine times (Duha, last third), new presets, templates.

### 88. Reminder defaults by brother / sister (2026-11-18, branch feat/reminder-gender-defaults)
Step 2 of the preset plan (doc section 6; the user's decisions 2026-11-18:
brothers follow the jamaat, sisters get awal, messages to match).
- `JamaahCoreReminders.defaultScheduleFor(prayer, gender:)`: Maghrib 5
  minutes after the start for everyone; a woman's other core prayer
  reminders 10 after (`awalOffsetMinutes`, awal), the rest 30 after. Dhuhr is no longer a fixed 1 pm.
  `isAppDefault` (an app time now or before: +30, +10, Maghrib +5/+10, Dhuhr
  13:00/14:00) and `followGenderDefaults()` (only those move; before-jamaat
  and the user's own times stay). Called after `followAll()` when ভাই/বোন
  is saved (`PrayerGenderService.save`). A man with a jamaat time keeps the
  "before the jamaat" reminder (already there since 2026-11-13).
- `applyDefaultsV3Once()` on app start (synced setting
  `reminders.core_defaults_v3`): `followGenderDefaults()` plus the evening
  azkar from 30 to 25 minutes after Maghrib, 20 after the Maghrib reminder
  (`eveningAzkarDefault`; the user's choice, not "before Maghrib"), only if
  it still has the old time. The seed and
  `verifyCoreReminders` still say Dhuhr 13:00 / evening +30; this one-time
  step moves them on the first start.
- Texts (`coreReminderBody(..., gender:)`, read from the synced setting in
  `ReminderNotificationService._readPrayerGender`): a woman "আউয়াল ওয়াক্তেই
  সালাত আদায় করে নিন…", a man "মসজিদে জামাতের সাথে…", a man's Dhuhr on a
  Friday "আজ জুমুআ…"; not answered: the old per-prayer texts. The user's
  own note still wins.
- "ফজরের জন্য ঘুম" preset: 9:30 pm (was 10 pm, the same minute as the core
  "before sleep"). Amal presets: an item in a routine time whose automatic
  routine reminders are on gets no reminder of its own.
- Test: `test/features/reminders/reminder_gender_defaults_test.dart`.
- A sister's excused days (user's decisions 2026-11-18: the prayers are
  marked excused every day, the switch turns itself off after 10 days):
  switch "নামাজে ছাড়ের দিন চলছে" on the profile's prayer card for "বোন"
  only (`_ExcusedPeriodSwitch` in `settings_detail_pages.dart`), synced
  setting `prayer.excused_period_start` (yyyy-MM-dd).
  `prayer/domain/excused_period.dart` (10 days, `excusedPeriodCovers`,
  `excusedPeriodDaysLeft`), `prayer/data/excused_period_store.dart`
  (`isExcusedPeriodDay`, read straight from the database),
  `prayer/data/excused_period_service.dart` (`turnOn`, `turnOff`,
  `syncDays`). The prayer scheduler's `_scheduleDayRule` skips the five
  core prayer reminders on those days (the azkar and her own reminders
  still ring); on/off reschedules the coming days. `syncDays()` on app
  start marks every covered day up to today with the prayer page's
  whole-day switch (`prayer.day_excused.<date>`, open prayers to excused),
  and clears the switch when the 10 days are over or she is no longer
  "বোন" (`PrayerGenderService.save` turns it off too). Off by hand: today's
  switch-excused prayers go back to "not marked"; earlier days stay.
  A prayer reminder's type cannot be changed in the editor, so a clock-time
  Dhuhr can only come from the old 1 pm default: `isAppDefault` counts any
  clock-time Dhuhr, and `applyDefaultsV3Once` moves it after the start
  (user's decision 2026-11-18), so the switch reaches all five. New
  installs: the seed and `verifyCoreReminders` now give Dhuhr +30 after
  its start and the evening azkar +25, the same as an updated phone.
  Test: `test/features/prayer/excused_period_test.dart`.

### 89. Own message on reminders (2026-11-19, branch feat/reminder-own-message)

Plan step 3: the user can write their own text for any reminder.
- Reminder sheet: every non-custom reminder (core prayer/azkar/night amal,
  presets, amal, dua, day plan) has "নিজের মেসেজ (ঐচ্ছিক)" before the
  preview. It is the rule's `note`, which `resolveTitleAndBody` already
  puts before the app's text, so the notification and full screen use it.
  Empty saves null (back to the app's text); "অ্যাপের মেসেজে ফিরুন"
  clears it. When editing, the hint is the app's own text
  (`resolveTitleAndBody` with the note removed). The save no longer takes
  `widget.note` first for non-custom reminders: the field starts with
  `reminder.note ?? widget.note`, so an untouched field saves the same.
  `ensureCoreReminderRules` and `replaceReminderSchedule` keep the note.
- Durood/Istighfar: `DhikrIntervalSettings.message` (JSON `message`,
  trimmed, max 200, `copyWith(clearMessage: true)`), a "নিজের মেসেজ" row
  with a dialog in the settings card. `dhikrIntervalNativeLabels` uses it
  for the body; when both are due together and either has its own text,
  both texts are shown, one per line. Synced with the other app settings.
- Test: `test/features/reminders/reminder_own_message_test.dart`.

### 90. Routine times: Tahajjud, Duha, sleep time (2026-11-19, branch feat/routine-times)

Plan step 4 (user's choices 2026-11-19).
- Tahajjud starts at the night's last third: `PlanTimePoint.nightLastThird`
  (Fajr -1440, a value no real time uses; the server accepts -1440..2880,
  so a stored one follows the season). `PrayerMinutes.minuteOf` resolves
  it: Fajr minus (Maghrib to Fajr)/3, rounded to 5 minutes (about 4 h in
  a Dhaka winter, 3 h in summer). Every place that turned a point into a
  minute goes through `minuteOf`. A stored Tahajjud row still at the old
  default (Fajr -60 to -10, every day) reads as the new default
  (`_atOldTahajjudDefault`); a moved one stays. The editor offers "রাতের
  শেষ তৃতীয়াংশ" for Tahajjud's start (the offset buttons are off while
  it is chosen). A reminder can't follow it: `blockReminderStartPoint`
  rings it at the fallback third (Fajr -220). Known and accepted: an app
  older than this on a second phone shows a stored marker as Fajr -24 h.
- New built-in time `RoutineSlot.duha` ('duha', after "After Fajr"):
  sunrise +20 to Dhuhr -15, sun path group Fajr. **Needs
  `supabase/migrations/0069_routine_time_duha.sql` on the live project
  before a release** (sync_routine_slot_valid, the builtin_key check, the
  builtin_keys list in sync_push_planner_v1); the user runs it.
- Sleep time: "সাধারণত কখন ঘুমান?" in onboarding's finish step and as a
  routine page card (`SleepTimeCard`, under the nudge banner) while
  "Before sleep" is at 10 pm and `routine.sleep_time_asked` (synced) is
  not set. Choices 10 pm to midnight or any time; "Before sleep" becomes
  the 30 minutes before it (`saveSleepTime` pins it with clock times).
  Code: `routine_times/presentation/sleep_time.dart`.
- Test: `test/features/routine_times/routine_times_plan_test.dart`.

### 91. Presets from the authentic list (2026-11-19, branch feat/authentic-presets)

Plan step 5 (from the preset doc's list; Yasin/Waqiah stay as they are).
- Dhikr pack "সকাল-সন্ধ্যার সুন্নাহ যিকির" (the user's list): after Fajr
  and after Maghrib "Allahumma ajirni minan-nar" 7 (Abu Dawud 5079,
  Al-Albani: weak), Sayyidul Istighfar 1 (Bukhari 6306), La ilaha
  illallahu wahdahu 10; after Fajr SubhanAllahi wa bihamdihi 100 (Bukhari
  6405). Built-in Istighfar/Tasbih categories. Each name is "Bangla name ·
  Arabic" (the user wants the Arabic readable; `ArabicAwareName` shows it
  in the Arabic font, a tap opens it big) and the item description is the
  Bangla pronunciation, meaning and when (shown under it, big). Arabic
  from sunnah.com.
- Durood/Istighfar reminders: "Recited" never falls back to Sayyidul
  Istighfar or "Allahumma ajirni" (`_otherPresetKeys`), and
  `_withLocalTrackerItemId` now keeps the own message (§89's message was
  dropped before it reached native).
- Amal pack "দিন-রাতের সুন্নাহ আমল": Duha prayer (`duha` time, Nafl
  Prayer category, Muslim 720), last 2 ayat of Al-Baqarah (After Isha,
  Bukhari 5009), Surah As-Sajdah (Before sleep, Tirmidhi 2892). No
  reminders of their own (the routine's nudges cover them).
- Both helpers map the titles in both languages (and both spellings of
  য়) to keys `sayyidul_istighfar`, `subhanallahi_wa_bihamdihi`,
  `la_ilaha_wahdahu`, `allahumma_ajirni`, `duha_prayer`,
  `baqarah_last_two`, `surah_sajdah`.
- Test: `test/features/tracker/authentic_presets_test.dart`.

### 92. Day templates bring the regular amal (2026-11-19, branch feat/routine-templates)

Plan step 6 (the user's decisions 2026-11-19).
- Day templates (`plan_templates.dart`): school/college and madrasa are
  gone; university, job, freelancer stay; new `sister` ("বোনদের জন্য":
  Qur'an and dhikr after Fajr, housework, Duha 10:00-10:30 as the
  built-in `duha` time, study or skill, lunch and rest, family after Asr,
  Islamic study after Maghrib, sleep 22:30).
- Every template brings one "regular" amal set
  (`routine_times/data/routine_amal_set.dart`, 16 items over the Amal,
  Dhikr and Reading pages, each in its routine time): morning/evening
  azkar, tasbih 33/33/34 and Ayatul Kursi after every prayer, the four
  morning-evening dhikr of §91, Quran 10 minutes, Duha, end of
  Al-Baqarah, Mulk, As-Sajdah, Tahajjud 2 rakah.
- Never a second copy (the user's rule: nothing redundant on any page):
  an item is found by its page's canonical title key (both languages) or
  an onboarding metadata key (`aliases`) and only gets its missing times;
  the old five "Ayatul Kursi (Fajr)..." items count as having it
  (`legacyKeys`, nothing added). A second template adds no amal.
- The template sheet lists the set under the blocks with ticks ("আগে
  থেকেই আছে" / "সময় যোগ হবে"); "{count}টা যোগ করুন" counts both.
- Test: `test/features/routine_times/routine_amal_set_test.dart`,
  `plan_templates_test.dart` updated.

### 93. One spelling in the Bangla texts (2026-11-19, branch fix/spelling)

The user asked for the correct spelling; the Bangla Academy standard (as
Prothom Alo writes it, and like the app's own নামাজ): দরুদ, জিকির,
মিসওয়াক, আজকার, ইস্তিগফার, তাসবিহ, তাফসির, দোয়া, শরিফ. Changed in
`app_bn.arb` (+ the generated bn file), the bn widget strings, the app
guide, the template block titles and the Dhikr widget. Not changed: the
dua book seed (`dua_entry_seed.dart`), book names ("তাফসীর ইবনে কাসীর"),
and users' own item titles. The title helpers keep every old spelling and
also know the new one (মিসওয়াক (ফজর)..., দরুদ শরিফ, তাফসির ১০ মিনিট), so
dedupe and translation work for items made before and after. Test:
`test/features/l10n_spelling_test.dart`.

### 94. Small mismatches after the plan, and a cleanup (2026-11-19, branch chore/fixes-cleanup)

- Reminder page Tahajjud preset (`tahajjud_wakeup`): rings 220 min before
  Fajr (`tahajjudReminderMinutesBeforeFajr`, a usual night's last third),
  the same time as the routine's Tahajjud block reminder
  (`blockReminderStartPoint`). It used to ring 45 min before Fajr. The
  offset slider (`reminderOffsetSliderMax` in `reminder_mode.dart`) now
  goes to 240 min for "before Fajr" (60 elsewhere, never below a saved
  offset); changing the prayer or mode cuts the offset to the new range.
- The "For sisters" template is not offered to a brother
  (`planTemplatesFor(gender)`; not answered = everything, as elsewhere).
- Onboarding's preset is now the templates' 16 regular amal plus Surah
  Yasin and Waqiah (`onboardingAmalSet`, the user's choice). It goes
  through `RoutineAmalSetService`, so onboarding and a template never
  make two copies. Hadith, tafsir and the 100 istighfar/durood are no
  longer part of it (they stay in the page presets).
- The Amal page tour text no longer says "6 amal / miswak".
- Not changed: a deleted (archived) tracker item is soft-deleted, so a
  template adding a fresh one is right, not a copy.
- Known limit (documented only): a second phone on an older version shows
  the Tahajjud marker time wrong until it updates.
- Cleanup: `dart fix --apply` and `dart format lib test` over the whole
  code, the remaining analyze issues fixed by hand.

### 95. Phone-test fixes, PR A (2026-11-20, branch fix/after-phone-test)

From the user's phone-test video; plan in the Claude Doc "আমল ট্র্যাকার —
টেস্টের পরের পরিকল্পনা" (step 1). Rule behind it, the user's words: one amal
is one item, in as many routine times as wanted.
- Reminder hub "প্রস্তাবিত প্রিসেট" (`reminders_screen.dart`, own code, not
  `reminder_presets.dart`): Tahajjud rings `tahajjudReminderMinutesBeforeFajr`
  (220) before Fajr, Bangla notes from l10n. Yasin / Waqiah / Mulk go through
  `_openAmalPresetReminder`: when the user has that amal, its own reminder
  opens (`showItemReminderSheet`, the one it has or a new one at its routine
  time), else a new reminder; Mulk's starts at the "before sleep" time.
- Big Arabic view (`showArabicTextPopup`): `splitArabicName` shows a
  "name · Arabic" title as the name on its own line and the Arabic alone
  (mixed in one RTL paragraph the words interleaved).
- Dua book ↔ dhikr/amal: `routineAmalDuaIds` (Ajirni, Ayatul Kursi). Adding
  such a dua to the routine puts the picked times on the user's dhikr/amal
  (`amalItemForDua`, `_addDuaToItsAmal`, toast `duaIsDhikrTimesSet` /
  `duaIsAmalTimesSet`; "mark done" on a dhikr says to count it there). The
  set counts a dua item of it as itself (`routineAmalKeyOfDuaItem`), so
  templates / onboarding add no copy. An older user may still have both.
- Templates: sleep block starts at the user's bedtime
  (`PlanTemplate.withSleepAt(chosenSleepMinute)`); Bangla names without
  English words (দক্ষতা শেখা, পড়া ও অ্যাসাইনমেন্ট, ক্লায়েন্টের কাজ,
  ফ্রিল্যান্সার); `formerTitles` + both languages keep old blocks recognised.
- Dua book names: `DuaL10nHelper.standardSpelling` (দু'আ / দু‘আ / দুআ →
  দোয়া) in `entryTitleFor`, the collection names and dua items' titles
  (`duaAwareItemTitle(s)`); dua text untouched, stored titles untouched.
- Tests: routine_amal_set_test (dua group), arabic_name_test,
  plan_templates_test, dua_item_title_test.

### 96. Preset picks everywhere, settings, own times folded, PR B (2026-11-20, branch feat/preset-picker)

Plan doc step 2 (ক, খ, ঙ).
- One preset pick sheet (`widgets/preset_pick_sheet.dart`,
  `showPresetPickSheet`) for the Amal, Dhikr and Reading presets: each row
  says "আগে থেকেই আছে" (present, not picked), "সময় যোগ হবে" (missing times)
  or its own subtitle; the missing ones are picked. Built on
  `RoutineAmalSetService.states/apply`, so a picked item that exists only
  gets its times, never a copy. Amal keeps `_applyPreset` for new items
  (their reminders). `daily_amal_preset_selection_sheet.dart` removed.
- Settings: the ভাই/বোন row left the list (it is on the profile); still
  found by search (`_SettingsEntry.searchOnly`).
- Time pickers (amal, dhikr, dua, reflection): worship times first, the
  user's own / template times under "আরও সময় (N)"
  (`MoreRoutineTimes`, `RoutineTimeOption.own` = not built-in), open from
  the start when one of them is picked.
- Tests: amal_routine_selector_test (own times group).

### 97. Arabic samples, one time at a time, PR C (2026-11-20, branch feat/time-view)

Plan doc step 2 (গ, ঘ). The user kept the sun path as it is (5 prayers);
the 8-dot design was dropped.
- Arabic settings: the preview (Quran 1:2) and the font picker's samples
  (1:1) are the dua book's own text (`arabicSample*`, copied from the seed
  with the IndoPak font's U+F5xx/U+F6xx signs), in the text and font the
  dua pages use (`arabicPreviewFor`, as `entryArabicFontMode`;
  `arabicFontSample`: IndoPak text only for the IndoPak font). Hand-typed
  Unicode put the standing fatha and inverted damma in the wrong place.
  Sunnah dhikr names have neither mark, left as they are.
- By-time view (Amal, Dhikr, Reading): a picked prayer shows only its own
  routine times, other times are not shown at all (`sectionsForChoice`).
  Under the sun path, `TimeSectionChips`: "সব" + one chip per time of that
  prayer with items, with done/total; a chip shows that time only
  (`AmalViewChoice.timeKey`). No chips with fewer than two times.
- Amal page: an amal is listed under every routine time it is in
  (`itemsByEveryTime`, like Dhikr/Reading and the routine page); one tick,
  done in all of them. The headline counts each amal once; the dots count
  per time.
- Tests: reading_settings_test (Arabic samples), time_entries_test
  (picked prayer / time, chips).

### 98. Dhikr count per time, "প্রতিবার", PR D (2026-11-20, branch feat/dhikr-per-time)

Plan doc step 3; the user's decision: existing dhikr become per time
(Subhanallah 33 in five times = 33 each, 165 a day).
- One rule, `dhikrPerTimeTargets` (tracker/data/dhikr_per_time.dart): a
  dhikr in routine times has a per-time count (`metadata.per_time_target`,
  synced; for an item without it the old `target_value`, or the number
  all its times had of their own), every time has its count in
  `slot_targets` (or its own number), and `target_value` = their sum. Out
  of every time the per-time count becomes the day target. Idempotent.
  `session_target` is set too but is not synced, so nothing relies on it.
- Applied in `setItemTimeKeys` (every times write: forms, presets, dua
  sheet, routine), in the dhikr form, and by `normalizeDhikrPerTimeTargets`
  (`dhikrPerTimeStartupProvider`, app start and day change) for existing
  items and ones another device or an older build wrote.
- Form: with times the number is "প্রতিবার কতবার" with "দিনে মোট N বার"
  under it; a time's field only holds a different number. Without times
  "দিনে কতবার". Reading items are not changed.
- Everything that reads `slot_targets` / `target_value` (routine session,
  by-time view, caps, home) needed no change. An older app version on a
  second device reads the same `slot_targets`, so its sessions count right.
- Amal card (`timeline_amal_content.dart`): a chip for every time the amal
  is in, not only the first (it is listed under each since section 97).
- Phone check 2026-11-21 (update install, data kept): Subhanallah 33/165,
  after Fajr 33/33, Alhamdulillah 0/165; Amal page at Dhuhr shows only
  "জোহরের পর".

### 99. Onboarding finish step, dua card "রুটিনে আছে", PR E (2026-11-21, branch feat/onboarding-finish)

- Onboarding's last step (`finish_step.dart`, the user approved the mock):
  how to start (preset / empty, two small cards side by side), then
  "আপনার দিনটা এমন হবে" (the preset by time like the routine page: "প্রতি
  নামাজের পর" first, then each time in day order, chips with the count per
  time; names without their Arabic), then the sleep time (with the preset:
  "ঘুমানোর আগে (মুলক, সাজদাহ) বসবে ১০:৩০ থেকে ১১:০০"), then the settings
  in one small two-column card. Before, five big settings cards came first
  and the preset and sleep time needed scrolling.
- Dua card: "রুটিনে আছে: এশার পর" (`duaRoutineTimesProvider` /
  `duaRoutineTimes`: a dua book item's times, and the times of the amal of
  the set a dua is, Ajirni / Ayatul Kursi).
- "অ্যাপের পরিচিতি আবার দেখুন" (App guide → ফিচার গাইড; was "Replay App
  Introduction" and a half-English dialog) in Bangla.
- Phone check 2026-11-21: finish step as designed; sleep note "ঘুমানোর আগে
  (সূরা মুলক, সূরা সাজদা) বসবে ১১:৩০ PM থেকে ১২:০০ AM".
- Tests: routine_amal_set_test (dua routine times).
- Before a release: `RoutineSlot.duha` needs supabase/migrations 0069 on
  the live project (see database_enums.dart); ask the user first. Done:
  see 100.

### 100. Release 2.3.0+2084 (2026-11-21, branch release/2.3.0)
- Ships #183-#190 (sections 88-99). Checklist and Play notes:
  `docs/notes/release-2.3.0.md`.
- Phone check 2026-11-21 before the release: dhikr form (প্রতিবার ৩৩,
  দিনে মোট ১৬৫), Arabic preview and font samples, preset pick sheet ("সব
  আগে থেকেই আছে"), "আরও সময় (৭)", Ajirni's routine picker.
- Fixed on the release branch from that check: own times from older
  templates showed "Skill শেখা" / "পড়া ও assignment" (stored titles):
  `planBlockTitleFor(title, locale)` shows a template block's name (either
  language or a former one) in the app language in routine time names,
  the planner timeline and the routine widget (stored titles unchanged).
  The IndoPak preview showed the ayah-end sign alone on a second line:
  `arabicSampleWithoutAyahEnd` drops the end signs from the samples.
- Supabase: 0069 is live (all three parts accept "duha", checked in the
  SQL Editor 2026-11-21). Its history row was missing; after a fresh
  `npx --yes supabase@2 login` (the CLI had answered "login role status
  403") `migration repair --status applied 0069 --linked` added it, and
  `migration list --linked` shows 0001-0069 on both sides. Use
  `npx --yes supabase@2` (3.x still says 403).
- Language (the user's English-mode screenshots, saved in
  `screenshots/english-mode-2026-11-21/`, gitignored):
  - Default Bangla: no chosen language = `defaultAppLocale` (bn), not the
    phone's; the "phone's language" option is gone (Settings and
    onboarding show Bangla first). Someone who finished onboarding on an
    older build keeps what they saw: on first start the phone's language
    (en if the phone is English, else bn) is saved once.
  - Names the app made follow the language, the user's do not:
    `appItemTitle(l10n, item)` (dua_item_title.dart: the section helpers'
    `localizeItemTitleWithL10n`), used by `duaAwareItemTitle` (routine
    cards, Amal page) and `duaAwareItemTitles` (widgets); also the reading
    card and "Next Reading", the routine dhikr session ("Next: …"), the add
    to routine sheet, routine nudges (reading, habit).
  - Home header in English: the Bangla date in English letters ("6
    Agrahayan", `computeBanglaDateEnglish`).
  - Stats day detail: the amal / dhikr / reading cards show a past day's
    saved name (log snapshot) through the section helpers, so a preset's
    name follows the language (a typed name stays). A Bangla-mode pass for
    English words is next.
- **Pending (the user, 2026-11-21: "pore korbo"), in this order:**
  1. Phone check of this branch in both languages: `aab-install.ps1
     -KeepData`, then `shots.ps1` in English (home, prayer, amal, dhikr,
     reading, dua, stats, routine + a dhikr session, home widget, a
     reminder), then in Bangla (the same + settings sub-pages, onboarding
     steps). Save them as `screenshots/english-mode-<date>/` and
     `screenshots/bangla-mode-<date>/` with English names; fix every word
     in the other language.
  2. Then open the PR of `release/2.3.0`, merge, build the AAB
     (`docs/notes/release-2.3.0.md` step 3) and upload to production.
  3. Dua card "রুটিনে আছে" chip: not seen on the phone yet.
  4. (done on this branch: stats day detail names.)
  5. (done 2026-11-21: Supabase CLI login, 0069 history row.)
  6. Update the plan doc "আমল ট্র্যাকার — টেস্টের পরের পরিকল্পনা".
- Tests: dhikr_per_time_test; time_entries_test updated (every time counts
  its own).

### 101. Auth emails: resend and password reset, PR F (2026-11-22, branch fix/auth-email-resend)
- The user's report: a sign-up confirmation email went once and could not
  be sent again; password reset did not work properly.
- Supabase settings (the user's screenshots 2026-11-22): custom SMTP on,
  60 emails/h for the project, "Minimum interval per user" 60 s, Site URL
  `https://www.effytechbd.com/projects/IAM/confirmed` (the sign-up
  confirmation lands there; kept so a link opened on a computer works),
  Redirect URLs have `io.supabase.amaltracker://login-callback(/)`, the
  Reset Password template uses `{{ .ConfirmationURL }}`. Nothing to change
  there.
- Causes in the app: no way to send the confirmation again (only "Sign up"
  again, refused inside the 60 s); sign-in's "email not confirmed" had no
  way out; the reset link's `passwordRecovery` event could be missed when
  the link started the app (the router's own listener was added late, and
  a later auth event replaces it in the BehaviorSubject).
- Fix: `AuthRepository.resendSignUpConfirmation` (`auth.resend(type:
  OtpType.signup)`), `AuthNotifier.resendSignUpConfirmation`.
  `ResendEmailButton` (auth/presentation/widgets) waits out
  `authEmailResendCooldown` (60 s, keep equal to the dashboard) with a
  countdown, and waits again on a rate-limit refusal. Used on sign-up's
  "check your email" card (with "কনফার্ম করেছি, লগইন করুন", which opens
  sign-in with the email filled in via `extra`), under sign-in's "email
  not confirmed" error, and on the reset sheet's "check your inbox" view
  (with the note: open the link on this phone; only the latest link works,
  PKCE keeps one code verifier).
  `PasswordRecoveryTracker` (core/auth/application) attaches in `main`
  right after `Supabase.initialize`, keeps the flag until the router
  `take()`s it and opens `updatePasswordPath`. After a new password the
  dialog says you're signed in and "সম্পন্ন" goes to Today (it went to
  sign-in while already signed in). Sign-in/up prompts now use l10n.
- Tests: resend_email_button_test, password_recovery_tracker_test,
  auth_notifier_test (resend). Four test fakes got the new method.
- Phone check 2026-11-22: resend countdown and the reset link (app closed)
  to the new-password screen work. Follow-up on the same branch: sign up
  got "Confirm password" (own eye button); the confirmation card and
  errors show only for the email submitted on that screen
  (`_submittedEmail`, cleared when the email changes; the notifier state
  kept an old attempt); a confirmed account's email (user with no
  identities, no email sent) now says "already registered".
- Open: after sign-out, then sign-in through the reset link, Cloud backup
  said "Push/Pull: authentication unavailable" (skippedNoAuth = engine
  paused or no Supabase user). A manual sync then succeeded ("সংযুক্ত"),
  so it was recorded while sign-out had paused sync. Sign-out itself
  stays blocked with "কিছু পরিবর্তন এখনো sync হয়নি" even after a good
  sync: something never clears (an outbox row in conflict, an open
  sync_conflicts row, or a table row marked unsynced with no outbox row).
  `describeUnsyncedAccountWork` now logs `[sign-out] blocked: ...`;
  capture with `Claude outputs\signout-log.ps1`.
- Found (log 2026-11-22 11:24): `outbox reminder_rules/failed=8 tries=2
  err=server_rejected:invalid_enum: Invalid tone.; reminder_rules/pending=8`.
  The app's tone is 'default'/'beep'/'azan' (ReminderTone, since June
  2026, commit 4028b6ab) but the live `sync_push_v1` (0040 version)
  allows only 'gentle'/'normal'/'strong', so reminder rules with a new
  tone never synced, for every user. Fix: migration
  `0070_reminder_tone_values.sql` adds the three values (text patch like
  0069; delivery_mode's full-screen values came in 0058, schedule_type and
  snooze_policy match the app). The failed rows retry by themselves
  (backoff, then daily).
- Small, not fixed yet: the unsyncable dialog shows "11টি" (plural count
  in English digits).
- 0070 applied in the SQL Editor 2026-11-22 (check: tone_ok, delivery_ok
  true). The CLI kept saying "login role 403", so the history row was
  added in the SQL Editor (insert into supabase_migrations.schema_migrations
  ('0070', 'reminder_tone_values')); the list shows 0068, 0069, 0070.
- Phone check 2026-11-22 12:28 (video): confirm dialog on Profile and
  Cloud backup, "Signing out…" cover, no old recovery page, no onboarding
  after sign-out (theme, language, Khulna/Hanafi kept), sign-out right
  after a restore worked; no errors in the log.
- Sign-out, from the user's video 2026-11-22 (English mode):
  - Every sign-out flashed the cut-off-sign-out screen ("Finishing sign out
    to protect your data", an old unstyled English page with email and
    password, the user called it the first-days login page): the privacy
    guard is set during every sign-out and the app swapped in that screen
    whenever it was set. Now `signOutInProgressProvider` (auth_notifier)
    is true while `_signOutOnce` runs; then the app stays, covered by
    `_SigningOutOverlay` ("সাইন আউট হচ্ছে…"), and the background jobs in
    `amal_tracker_app` are not watched (as before, so none writes account
    data mid-cleanup). The recovery screen shows only for a guard left set
    with no sign-out running; it is themed and in l10n (signOutRecovery*).
  - The MaterialApp builder's `extension<AppThemeTokens>()!` threw "Null
    check" at that moment; it uses `_startupTokens` now.
  - After sign-out the app went to onboarding: `clearForSignOut` deleted
    all app_settings. Now `isPhoneSettingKeptOnSignOut` keys
    (onboarding.completed/setup_mode, time_picker_style, app.*,
    arabic_font.*, reading.*, prayer.time.*) are put back after the reseed
    as local_only, no user, new remote id. profile.gender and the rest go.
  - `runSignOutFlow` asks "সাইন আউট করবেন?" itself (the Profile and Cloud
    backup buttons did not ask; Settings' own confirm removed). If only
    pending changes block (right after a sign-in the dhikr per-time
    normalization writes 2 items), it syncs ("সাইন আউটের আগে বাকি
    পরিবর্তন সিঙ্ক হচ্ছে…", up to 30 s) and tries once more.
  - Sign-out messages in Bangla without English words.
- `Claude outputs\log.ps1`: like shots.ps1, every Enter saves the log
  since the last Enter + a screenshot (`adb\log-HHMMSS`), q stops. Release
  builds do print `debugPrint` to logcat (I/flutter).

### 102. IndoPak script removed (2026-11-22, branch feat/remove-indopak)
- The user: "indopak to emnitei vlo lagtese na, bad i diye deo". Its font
  (`QuranIndopak`, QuranWBW's, "not for distribution without written
  notice") could not be shipped without permission anyway.
- Gone: `ArabicScriptMode` and `ArabicFontSettings.scriptMode` (the key
  `arabic_font.script_mode` is no longer read or written), the script row
  in Settings and the dua sheet's IndoPak/Uthmani switch, the IndoPak font
  chip and dialog, `hasIndoPakText`, the IndoPak samples, the
  `QuranIndopak` font (pubspec; the user deletes
  `assets/fonts/indopak_nastaleeq.ttf` and the unused
  `assets/fonts/Arabic/indopak-nastaleeq.json/`), `arabic_indopak` from all
  737 dua seed entries. Quranic duas always show `arabic_uthmani` in the
  chosen font; `ArabicFontMode.noorehuda` (stored name) reads as Noorehuda.
  Search matches the stored Arabic (`arabicStored`) and the Uthmani text.
- Existing installs keep `arabic_indopak` in their dua rows' metadata until
  the dua content is reseeded; nothing reads it. The IndoPak l10n keys
  (indopakFont*, arabicScript*, fontIndoPakMushaf) are unused, left in.
- The pending "IndoPak font licence" item is closed.
- Phone check: "la ilaha" (hadith dua, IndoPak-style text) showed the
  standing fatha well, Quran 1:2 (Tanzil Uthmani) did not: Tanzil writes
  it as fatha + tatweel + U+0670. `QuranArabicText.displayTextFor` now puts
  U+0670 on the letter for every font but Hafs (Hafs: fatha + U+0670, its
  own text, no tatweel). Noorehuda also shows Tanzil's damma + small waw
  as U+0657 (উল্টা পেশ) and kasra + small yeh as U+0656 (খাড়া জের), as
  South Asian print does; the other fonts keep the Madani small waw/yeh.
  Display only; stored text unchanged. All Quran text is drawn through
  `QuranArabicText` (dua card, dua sheet, settings preview), so this
  covers every place.
- Allah: `allahStandingFatha` turns the lam's shadda + fatha in "Allah"
  (lam before it, ha + vowel at word end or ـهُمَّ) into shadda + U+0670 in
  every font, Hafs included; the fonts' Allah ligature only fires on the
  bare word. لَعَلَّهُمْ, لَّهُۥ, ٱللَّهْوِ are left alone (checked on the seed).
- Size steppers (dua page bar, settings Arabic and Bangla) show and step
  `effective` size; − stops at `fontSizeFloor` / `banglaSizeFloor` (easy
  mode's own size while it is on), as the Arabic name popup already did.

### 103. Bangla mode polish, PR H (2026-11-22, branch fix/bangla-polish)
- Bangla digits: every int placeholder in app_en.arb has `"format":
  "decimalPattern"` (intl's bn symbols give ০-৯), so plural and count
  strings need no `localizeDigits` wrap any more (old wraps are harmless).
  app_bn.arb repeats most metadata, and its own metadata wins for bn,
  so the format is in both files. New int placeholders: add it in both.
  The home widget's Bangla labels ("আগের সুন্নাহ: ৪ রাকাত") got Bangla
  digits too; the parity fixture was regenerated
  (UPDATE_PRAYER_PARITY_FIXTURE=1), the Kotlin test only checks labels
  are present.
- Sign-out pause: `SyncEngine.runPush/PullOnce` return
  `SyncPush/PullRunResult.pausedForSignOut()` (status skippedNoAuth,
  `pausedForSignOut: true`); `SyncStartupCoordinator._runNormalPull`
  writes no error or status for them.
- Bangla UI says নামাজ, not সালাত (except the "সালাত লক" feature name).
  Dua seed text (meanings, tags) is left as written.
- English words in bn strings written in Bangla script. Kept on purpose:
  OEM phone menu names in device guides / strongAlarm_oem*, brand names,
  Android/iPhone/GPS/SMS, the typed lock sentences, the email hint.
- Settings Arabic card in easy mode: bold switch and line spacing show
  `effective` values and are disabled (`SettingsSwitchLine.onChanged` /
  `SettingsValueLine.onTap` may be null) with `easyReadingLocksNote`.
- AAB language splits are off (`bundle { language { enableSplit = false } }`
  in android/app/build.gradle.kts): the app picks its own language, and
  with splits a phone in English got no values-bn, so the Bangla-mode
  routine widget showed "Takbir, Masbuq, Awal, Sunnah ২" (phone check
  2026-11-22 20:16, release AAB via aab-install.ps1).
- The user (2026-11-22): AM/PM in Bangla mode stays (everyone knows it).

### 104. 2.3.1+4091: Hijri, dhikr by time, app links (2026-11-24/25, #199, #200)
- Release notes: `docs/notes/release-2.3.1.md`.
- Hijri: Umm al-Qura with a per-timezone offset (-1 day for South Asia),
  +/-2 days in Settings, new day at Maghrib, the same date on Home and
  every widget.
- Dhikr "+" without a picked time counts into the routine time running
  now; a full time stops with a message. After midnight, while last
  night's Tahajjud (or a late "Before sleep") runs, it counts on
  yesterday's log.
- All outside links in `lib/src/core/utils/app_links.dart`: web guide
  (effytechbd.com/projects/islamic-amal-tracker/guide, by app language),
  website, privacy policy, Facebook page and group, Instagram, WhatsApp,
  email. Web guide from Settings > Help and a one-time Home card.

### 105. 2.3.2+4093: phone settings stay on the phone, muhasabah edit (2026-11-27, #201-#204)
- `app.locale` is device-only (never pushed or adopted, server rows
  ignored); Bangla unless the user picks.
- Device-only too, kept on sign-out: `app.theme`, time picker style,
  salah/focus/sleep locks, daily limits, strong-alarm guidance flags. A
  lock is on only on the phone where it was turned on (user's decision).
- Muhasabah: entries can be edited and deleted (undo), chips for mood,
  intention, mistake and correction, one muhasabah a day, history by 5,
  self-corrections not scored.

### 106. Dhikr and reading logs refused since June (2026-11-27, #205)
- The app sent `session_counts_json` / `session_values_json`, the live
  push function did not know them and refused the whole operation: no
  dhikr log synced after 2026-06-15, no reading log after 2026-06-08.
- Migration 0071 adds the columns and patches the live function; applied
  2026-11-27. Phones retry refused operations, no app update needed.
- Contract test: every base-table mapper's payload fields must be ones
  the server accepts.

### 107. Daily usage report and guest sign-in card (2026-11-27, #206)
- Once a day each install (signed in or not) sends past days' counts:
  prayer marks, amal done, dhikr counts, reading, app version, language, a
  random install id (`usage.install_id`). No name, email or device id
  (user's decision). Up to 7 days back, never today, retried on failure.
  `lib/src/core/analytics/usage_report.dart`,
  `lib/src/app/usage_report_startup.dart`.
- Migration 0072: `usage_daily` (install_id, day), `report_usage_daily()`
  callable without sign-in, no read access through the API.
- Home card for guests: back up your record ("later" hides it 14 days).

### 108. Owner stats dashboard on effytechbd.com (2026-11-27/29, #207; website #92-#96)
- Migration 0073: `admin_stats(from, to, bucket)` and
  `admin_stats_person(pid, from, to)`, service_role only. People only as
  `A-` + md5 hash (`admin_stats_pid`) or an install uuid.
- Server schema facts it relies on: prayer_logs use `fard_status` /
  `jamaat_status` (`status` is null); reading uses `completed_value`;
  brother/sister is `app_settings` `profile.gender`, split jamaah
  `prayer.jamaat_split` = '1'; kaza in `kaza_trackers` / `kaza_logs`;
  Jumu'ah is the Friday dhuhr row with `is_jumuah` and
  `jumuah_status = 'prayed_jumuah'` (fard left `not_marked`).
- Jamaah % counts brothers only; takbir-e-ula only where the brother
  records split jamaah.
- Website: `/admin/amal-tracker` with tabs Overview (every tab in short),
  Salah, Kaza, Amal & Dhikr, Time, People, Installs; one period filter
  like Finance. Server-only env on Vercel: `AMAL_SUPABASE_URL`,
  `AMAL_SUPABASE_SERVICE_ROLE_KEY` (a `sb_secret_` key),
  `AMAL_STATS_OWNER_EMAILS`. Details in the website's CLAUDE.md.

### 109. 2.3.4+4095: time in the app, pages, duas read (2026-11-28, #208)
- `lib/src/core/analytics/usage_time_tracker.dart` keeps per day in
  SharedPreferences (`usage.time.<day>`): opens (back after 30 s = new
  open), seconds in front (3 h cap per slice), seconds per page (router
  listener, `usagePageName`), each dua read (2 s minimum, 30 min cap, 40
  duas, titles cut to 60). Sent with the daily report, then forgotten;
  kept 9 days.
- The report also sends brother/sister (`gender`).
- Migration 0074: `usage jsonb`, `gender` on usage_daily, 32 KB limit;
  admin stats get time, screens and duas_read.
- A day's time arrives after the day ends (next app open), so today is
  never in the dashboard.

### 110. 2.3.5+4096: every sync time sent in UTC (2026-11-28, #209)
- Drift returns local DateTimes; `toIso8601String()` on them has no
  offset, so the server read Dhaka time as UTC, 6 hours in the future.
  Items made in the evening fell after `utcNextDayStart` in
  `tracker_repository_items.dart` and vanished from the day's list
  (customer report with video).
- Every `*_sync_mapper.dart` sends `.toUtc().toIso8601String()` (57
  places); `test/core/sync/sync_payload_utc_test.dart` fails on any new
  one without `toUtc()`. Works in any time zone, nothing tied to Dhaka.
- Migration 0075 (live): the push function takes a future client
  created/updated time as now; future rows were moved back.

### 111. Usage report signed_in (2026-11-29, in #210)
- `signed_in` was always false: the report read `authNotifierProvider` at
  start, still `AuthInitial`. It now reads
  `client.auth.currentSession != null`.

### 112. 2.3.6+4097: reading sync and restore, sign-in help (2026-11-29, #210)
- Reading logs: the mapper made new rows with id `''` and pull updates
  wrote that id too, so the second one failed on `reading_logs.id`
  (UNIQUE): every pull stopped, and a restore on a new phone failed
  (customer: "Pull: Failed to apply pull changes locally ... UNIQUE
  constraint failed: reading_logs.id"). New rows take the server id,
  updates use `id: Value.absent()`, and `applyChanges` first runs
  `_repairBlankReadingLogIds` (empty id → its remote_id; nothing points
  at reading_logs.id, the outbox uses remote ids). Test:
  `test/core/sync/reading_log_pull_id_test.dart`.
- Checked the other tables: no empty ids anywhere else
  (`dua_user_states` gets a uuid in the applier).
- Sign-in: Supabase answers a wrong password and a missing account the
  same way (`invalid_credentials`) and never says whether an email has an
  account (privacy, kept that way on purpose). After that error the
  screen says the email and password match no account and offers "make an
  account with this email" and "forgot password"; the sign-up page and
  the reset sheet start with the email filled in.
- Phone check 2026-11-30: installed with `-NoBuild -KeepData`, opens fine.

### 113. 2.3.7+4098: customer fixes (2026-11-30, branch fix/customer-feedback-2.3.7)
From a customer (Galaxy A30, Android 11, 3-button navigation, dark theme,
jamaat split on). Release notes: `docs/notes/release-2.3.7.md`.
- Widget takbir-e-ula / masbuq taps were dropped: `_applyPrayerEvent` knew
  only `fard`, `fard_jamaah`, `fard_awal`, `fard_late`, so the two split
  types fell through and the event was removed as handled (sunnah parts
  worked). Now `isFardWidgetPartType` (every `FardMark.widgetType`). Test:
  `test/features/widgets/widget_fard_part_type_test.dart`.
- Dark theme widget chips before Android 12: `widget_chip_solid` is white
  and only Android 12+ tints it, so white text on white. New
  `widget_chip_solid_dark` and `WidgetThemeUtils.chipBackground(isDark)` for
  the routine widget's buttons and the prayer widget's buttons and day row.
- Bottom sheets behind the 3-button bar: the app is edge to edge
  (`main.dart`) and `useSafeArea` leaves the bottom out, so a sheet whose
  content fits had its last rows and save button under the bar, with
  nothing to scroll. `showAppBottomSheet`
  (`lib/src/shared/widgets/layout/app_bottom_sheet.dart`) wraps every sheet
  in `NavBarInset` (bottom padding = `MediaQuery.paddingOf.bottom`, 0 while
  the keyboard is up; removed from the child's MediaQuery so sheets that
  kept the room themselves don't get it twice). A sheet with a fully
  transparent background draws its own panel and is not wrapped:
  `PremiumBottomSheet` and the reliability sheet add `navBarBottomInset`
  themselves. All 63 calls moved; `test/architecture/app_bottom_sheet_guard_test.dart`
  fails on a direct `showModalBottomSheet`.
- Full-screen reminders: `NowClockText` (ticks each minute, app digits).
  The gentle/silent full screen shows the time now big and "রিমাইন্ডারের
  সময়: …" under it once they differ by a minute; the Durood/Istighfar
  screen's time ticks too. The strong alarm screen already had a clock.
- Sync question from the same customer (checked on the server
  2026-11-30): his prayers of 17 Jul-28 Nov and dhikr of 24 Aug-29 Nov were
  never on the server (other users' rows kept coming every week, so not an
  app-wide bug; 14 installs on his account). Nothing to restore. Since
  2.3.5/2.3.6 his phone pushes normally. The user: don't dig into what
  happened before November.

### 114. 2.3.8+4099: keyboard and screen time hotfix (2026-12-01, branch fix/keyboard-screen-time)
Release notes: `docs/notes/release-2.3.8.md`.
- Keyboard closed right after opening in every bottom sheet with a text
  field (2.3.7 regression, two users): `NavBarInset` swapped
  `Padding(MediaQuery(child))` for a bare child when the bottom padding went
  to 0, which happens when the keyboard opens; the content was rebuilt and
  lost focus. Rule: a wrapper must keep one tree shape whatever MediaQuery
  says. Test: `test/shared/widgets/app_bottom_sheet_keyboard_test.dart`.
- Screen time total too low (customer: 49 unlocks, "total 1 h 5 min",
  waste 0 with Facebook on top): `ScreenTimeUsage.foregroundMs` ended an
  app's time on any PAUSED/STOPPED of that package, but Android resumes a
  new activity before stopping the old one, so in multi-screen apps most
  time was lost. Now the open activities of the current app are tracked by
  class (`UsageEventLite.className`, from `UsageEvents.Event.getClassName`)
  and the time ends when the last one pauses, another app resumes, or the
  screen goes off. Daily limits (`StrictLockService`) use the same count.
  Tests in `ScreenTimeUsageTest`.

### 115. 2.3.9+4100: widgets without a location (2026-12-01, branch fix/widget-no-location)
Release notes: `docs/notes/release-2.3.9.md`.
- The user found the prayer and routine widgets looked broken with no
  location set: the app saved a fallback snapshot whose message went into
  `nextPrayerText`, which `PrayerWidgetLargeRenderer` never shows (it said
  "নামাজ খুলুন"), and the routine widget only showed its title.
- The snapshot now has `needsLocation` (Dart model and Kotlin data class,
  set by `PrayerWidgetSnapshotService` when there is no location). Then the
  prayer widget (both sizes) shows "📍 লোকেশন দিন" with the hint
  "নামাজের সময় দেখতে চাপুন" (wide size), the routine widget's header
  shows "📍 লোকেশন দিন" (Android strings `widget_set_location`,
  `widget_set_location_hint`), and a tap opens `homeWidget://prayer/location`:
  the prayer page, whose location card then opens the location setup once
  (`pendingLocationSetupProvider`; dropped when a location exists). The
  routine widget keeps the flag from an older day's snapshot (none comes
  until a location is set).
- Setting a location already redraws the widgets
  (`homeWidgetRefreshBindingsProvider` listens to `prayerTimeSettingsProvider`).
- English `prayerTimesNotConfiguredTitle` now asks for the location too.
- Customer Kafi (2.3.7): the full-screen clock lagged a minute after the
  screen was off (Handler delays stop in deep sleep; `NowClockText` now
  listens to TIME_TICK / SCREEN_ON / USER_PRESENT / clock changes), and a
  Maghrib full screen said "Maghrib Prayer" with no countdown: that rule had
  no `titleKey` (cause not found; maybe a pulled row before the startup
  repair). `reminderTitleKeyOf` (reminder_message_text.dart) falls back to
  the core key by rule id for the title, body and countdown.
- Saved duas: "Other" group in Bangla (`DuaHierarchyAdapter.otherGroupTitle`).
- The parity fixture must be regenerated (the snapshot JSON has a new key).
- Not a bug (checked 2026-12-01): Facebook in our screen time was 42 min
  under Digital Wellbeing because the user was chatting in Meta's support
  channel, which Digital Wellbeing counts as Facebook and usage events do
  not show us. Every other app matched within 3 minutes.
- Screen-recording build (2026-12-01, same branch): `Claude outputs\aab-install.ps1 -Demo`
  (full uninstall + install) sets `kDemoDataFlag` in
  `lib/src/features/demo/demo_flag.dart` to true for that build only (a
  `--dart-define` next to `--dart-define-from-file` never reached the app
  from this PowerShell) and checks libapp.so for the demo code both ways.
  `lib/src/features/demo/demo_recording_seed.dart` (`kDemoDataBuild`): once
  after onboarding, for a guest only, fills 30 days of prayers, amal,
  dhikr (per time), reading, muhasabah, three goals with tasks and a week of
  focus sessions on the items onboarding made (their `createdAt` is moved
  back, stats count an item only from that day). That build sends no Meta
  or usage report. Never upload an AAB built with `-Demo`; build again
  without it before a Play upload.
- App guide tutorials (2026-12-02): every card opens the new full guide
  video `17fNcKXDwL4` (YouTube, 37:37, recorded on 2.3.8 with the demo
  build) at its chapter (`getTutorials` in `app_guide_repository.dart`;
  times from the video's chapter list / captions). Locks, Durood reminders
  and routine goals/time cards got video links too; new cards: getting
  started (0:47) and settings (34:48). Video sources and scripts:
  `D:\work\Products\Amal Tracker\videos\full-guide`.

### 116. 2.3.10+4101: one language everywhere (2026-12-04, branch fix/widget-no-location)
Release notes: `docs/notes/release-2.3.10.md`. Customer Kafi (2.3.9): the
Dhuhr jamaat full screen said "Dhuhr Prayer" with no countdown, and "Bangla
and English mixed in many places".
- Core rows pulled from the account keep the server id: `reminderTitleKeyOf`
  also maps by target (`prayer:dhuhr` -> `core_reminder_dhuhr`).
- `reminderTitleText(l10n, key, storedTitle)` (reminder_message_text.dart)
  is the one title rule: key text, else the app reminder whose English or
  Bangla text (or old seed title "Evening Dhikr", "Night Amal Tracker") is
  the stored title, else an amal/dhikr/reading preset name, else "Daily
  Reflection", else the stored title. `getLocalizedReminderTitle`,
  `resolveTitleFromKey` and `resolveTitleAndBody` use it; the core group
  sheet and the reminder sheet header no longer show `rule.title` raw.
- `appItemTitle`: the muhasabah item "Daily Reflection" in the app language.
- Reading log sheet title, location snackbar "Settings", Dhikr widget empty
  title (`widget_dhikir_title`), the battery settings toast (Dart sends
  `hint`, l10n `batteryUnrestrictedHint`; native strings follow the phone's
  language, not the app's), carried-over own block chip name.
- Left: city/district names (`bangladesh_locations.dart`, GPS names) stay
  English.
- Test: `test/features/reminders/reminder_title_text_test.dart`.

### 117. Faster start, edge-to-edge, routine item reminders and running notification (2026-12-04, branch perf/startup, not released)
From Play vitals (2026-12-04): slow warm start on 3-4 GB phones (32.9 %,
24.7 % of installs) and Android 12 (39 %), slow cold start 15 % (13.6 %
worse than peers), 7 ANRs in 28 days (1 user each, 2.2.0-2.3.1 only,
"Input dispatching timed out (No focused window)", main thread waiting in
libflutter), deprecated `setStatusBarColor` / `setNavigationBarColor` in
our three native activities.
- `AmalTrackerApp` starts its background jobs in stages after the first
  frame of the real app (`_startupStage`): stage 1 after 1.5 s (reminder
  startup, prayer reminder window, missed-days back-fill, locale / exact
  alarm / time zone watchers, strong-alarm readiness, widget refresh
  bindings and the home widget sync that ran in `initState`, Durood and the
  four lock plans), stage 2 after 6 s (legacy cache cleanup, dhikr per-time
  normalization, stats back-fill, friend sharing, Meta, usage report,
  routine nudges, weekly review, mentor). Resume works as before. Timers
  are cancelled in `dispose`. Note: Home's streak card still triggers the
  stats back-fill itself (`homeStreakProvider`).
- `SystemBars.apply` (Kotlin) for DhikrIntervalActivity,
  FullScreenReminderActivity and StrictLockActivity: from SDK 35 a teal
  window background behind the bars, light bar icons and the content padded
  by the system-bar and cutout insets; older phones keep the colour calls.
  Flutter's own `PlatformPlugin.setSystemChromeSystemUIOverlayStyle` still
  calls the old API (Flutter engine, fixed only by a Flutter upgrade).
- Routine item ⋮ menu: "রিমাইন্ডার" for every item (was habits only), via
  `showItemReminderSheet`.
- Running notification per routine time (user's choices 2026-12-04: a
  switch in each time's ⋮ menu, off by default; a swipe brings it back):
  synced setting `routine_sticky` (`{"on": [time keys]}`),
  `routine_times/data/routine_sticky.dart` (`planRoutineSticky`, today and
  tomorrow, nothing for a time done today or an empty own time marked),
  `routine_times/presentation/routine_sticky_sync.dart`
  (`routineStickySyncProvider`, stage 1 after onboarding, method
  `setRoutineSticky` on `iam/native_alarm`). Native `RoutineSticky.kt`:
  `RoutineStickyPolicy` (pure, `RoutineStickyPolicyTest`),
  `RoutineStickyScheduler` (prefs `iam_routine_sticky`, ongoing silent
  notification per time key, id 75000 + key hash, countdown to the end,
  `setTimeoutAfter`, delete intent posts it again while the time runs, one
  exact alarm at the next start or end; boot, clock and zone changes
  re-plan; cleared on sign-out), `RoutineStickyReceiver`. Channel
  `iam_routine_sticky_v1` (low importance). Tap opens Routines.
  Test: `test/features/routine_times/routine_sticky_test.dart`.
- Measure before / after on the phone: `Claude outputs\startup-time.ps1
  before` (with the old build installed) and `after` (cold and warm
  TotalTime from `am start -W`, 10 runs each, medians in
  `Claude outputs\adb\startup-<label>.txt`).
- Branch: the files were edited on top of `fix/widget-no-location` (same
  tree as main after its squash merge); make the branch with
  `git fetch; git checkout -b perf/startup origin/main` (the changes come
  along).

### 118. Niyamah amal challenge, week 1 (2026-12-04, branch feat/amal-challenge, 2.3.11+4103)
The owner's request: the Niyamah FB group's paper tracker moves into the
app; prizes, the draw and everything else stay on Facebook.
- Definition in one place, `features/challenge/domain/amal_challenge.dart`
  (`niyamahWeek1`): 6-12 Dec 2026; the five fard prayers (prayed or kaza
  count; Jumu'ah or Dhuhr instead on Friday); Istighfar and Durood
  40 after each prayer (200 a day, more is fine); after Fajr and after
  Maghrib: three Quls 3, Allahumma ajirni 7, Bismillahilladhi 3,
  Hasbiyallahu 7. Excused prayers do NOT count (the owner, 2026-12-05:
  sisters with excused days sit week 1 out; later weeks may change it). A later week = a new `AmalChallenge` and a release.
- Home card `AmalChallengeCard` (after the sign-in card), 4 days before the
  start until a week after: signed out = "sign in to join"; signed in =
  "join" (sheet: which dhikr are added / already there, consent line); joined
  = account email (for screenshots), 7 day dots, "x of 7 days complete",
  what is left today.
- Join (`AmalChallengeService.join`): the dhikr go through
  `RoutineAmalSetService.apply(pageItemsOnly: true)` (no copies; a dua book
  item does not count, the challenge reads dhikr counts), then counts are
  raised, never lowered (`raiseDhikrPerTimeMinimum`, and for a dhikr that
  gets new times `challengeSlotTargets` + `setDhikrPerTime`: 100 a day with
  no times becomes 40 per time, not 100). Synced setting
  `challenge.niyamah_w1` = join day.
- Progress (`challengeDaysProvider`): prayer logs and dhikr logs of the
  week; a dhikr log counts by its item's canonical title key (snapshot title
  for a deleted item).
- New dhikr presets (l10n `presetThreeQuls`, `presetBismillahilladhi`,
  `presetHasbiyallahu` + notes, DhikrL10nHelper keys); Masnun
  `masnun_dua_03_morning_evening` maps to `bismillahilladhi`.
- 7-day record page (`challenge_detail_screen.dart`, "৭ দিনের হিসাব দেখুন"
  on the card; the owner, 2026-12-05: one screen, one screenshot): a column
  per day, rows for the five prayers (only ✓ or ✗; – = today, not marked yet)
  and the six dhikr (✓ or the count so far, 0 too), and a "day complete" row;
  no legend line (the owner, 2026-12-05: "simple tick / cross / count"). `ChallengeDay.prayerMarks`
  holds the marks. Build 4103 (4102 was never uploaded).
- Screenshot preview: `--dart-define=CHALLENGE_PREVIEW=true`
  (`challenge_preview.dart`) shows made-up days 1-6 (today = day 6) on the
  card and the page; nothing is written. Never upload such a build.
- Not done: onboarding preset for new users, an organiser view on the
  website (the data syncs, so it can be added later).
- Test: `test/features/challenge/amal_challenge_test.dart`.

### 119. Routine support (2026-12-05, branch feat/routine-support, ships in 2.3.11+4103)
The owner wants the routine to work like a routine app (e.g. 6:30-7:00
exercise, 7:00-7:30 snack, 6-7 PM assignment): a notification while a task
runs, a done button, and help when tasks are missed. Optional, off by
default. Android only, like the running notification of #117.
- One switch "রুটিন সাপোর্ট" on the routine page (`RoutineSupportPanel`,
  next to the nudge switch): every routine time gets the running
  notification; a time can still be turned off in its ⋮ menu. Without the
  switch the per-time "on" list of #117 still works. Same synced setting
  `routine_sticky`, now `RoutineSupportSettings` (`all`, `on`, `off`,
  `summary` = minute of the day or null, default 22:00, `movesDay` + `moves`
  = today's re-planned windows as epoch ms).
- At the start the notification alerts once (within 5 min of the start,
  `ALERT_GRACE_MILLIS`), title "এখন: ব্যায়াম (6:30 AM–7:00 AM)". New channel
  `iam_routine_support_v1` (default importance; every other post is
  `setSilent`), the old `iam_routine_sticky_v1` is deleted.
- "সম্পন্ন ✓" on the notification: Dart puts the events into the window
  (`RoutineDoneEvent`, `routineDoneEvents`): amal / habit = widget event
  `mark_daily_amal_done`, dhikr = `increment_dhikir_count` with the rest of
  the per-time count and `routineSlot`, an empty own time =
  `mark_routine_time_done` (day status done). A time with reading or
  reflection gets no button. Native queues them in the widget queues
  (`DailyAmalWidgetDataStore` / `DhikirWidgetDataStore`, source
  `android_routine_support`); `WidgetActionSyncService` applies them on the
  next start / resume. The phone keeps the done / skipped window ids
  (`done_ids`, `skipped_ids`, today and yesterday) so they do not come back
  before the app runs.
- Missed: today's windows stay in the plan after they end (later days' do
  not). Ended and not done = missed: one silent notification (id 76100)
  "৩টা কাজ বাকি রয়ে গেল" with the names, "সাজিয়ে দাও" (opens
  `homeWidget://routines/replan`) and "আজ সব বাদ" (`skip_routine_time`
  events: own time = day status skipped, built-in time = the nudge skip
  `routine_nudge_skips`). Nothing loud while asleep: it is there when the
  phone is picked up.
- Re-plan sheet (`showRoutineReplanSheet`, also from the card
  `RoutineMissedCard` at the top of the routine page): all now one after
  another (`planBackToBack`, each keeps its length), later today in free
  time (`planFreeSlots`: first fit between the windows still ahead, from the
  next 5-minute mark, until 23:59, preview first), all tomorrow; per task
  "করেছি ✓" / "এখন করব" / "আজ বাদ". "Tomorrow" = skip today: own times always
  repeat (the new-time sheet has no one-day time), so it comes back at its
  own time.
- Day summary at the chosen time (id 76101, alerts once): "আজ ৫টার মধ্যে ৩টা
  হয়েছে" (the app's count `doneToday` / `totalToday` plus what the phone
  marked and the app has not seen yet), the names left, "বাকিগুলো কাল"
  (skips today's rest). All done = "মাশাআল্লাহ! ..." without a button.
- Labels and digits go to the phone in `support` JSON (`setRoutineSticky`);
  `{n}`, `{d}`, `{t}` are filled natively with the app's digits.
- Tests: `test/features/routine_times/routine_sticky_test.dart`,
  `RoutineStickyPolicyTest.kt`.
- Not done: iOS; nudges (10 min before) do not follow a moved time.

### 120. 2.3.12+4104: challenge card hidden (2026-12-05, branch release/2.3.12-hide-challenge)
The owner, 2026-12-05: the challenge starts on 8 Dec, not 6 Dec, and the
rules are decided on 12-06; until then hide it and release.
- `home_screen.dart`: the `AmalChallengeCard()` line and its import are
  commented out (nothing else changes; joining, progress and the record
  page stay in the code, a joined user's setting stays synced).
- Version 2.3.12+4104, built with Flutter 3.41.1 (see "Where things stood
  (2026-12-05)" for the SDK note).
- To bring it back: un-comment both lines, set the new dates in
  `niyamahWeek1`, run `test/features/challenge/amal_challenge_test.dart`.

### 121. Niyamah challenge 8-14 Dec, leaderboard (2026-12-06, branch feat/challenge-v2, 2.3.13+4105)
The owner, 2026-12-06: the first version is basic, no prayers.
- `niyamahChallenge` (`amal_challenge.dart`, id `niyamah_2026_12`, **7-13 Dec**;
  moved from 8 Dec to start on 7 Dec by the owner 2026-12-07, migration
  **0079_challenge_starts_dec7.sql** moves the server row too). **TEMPORARY,
  only to show it (the owner): put it back to 8 Dec (app `start` +
  server row, `Claude outputs\revert-challenge-to-dec8.sql`) before any
  Play release; never upload a 7 Dec build**:
  Istighfar and Durood 100 a day at any time (`ChallengeDhikr.anyTime`, no
  slots); after Fajr and after Maghrib: three Quls 3, Allahumma ajirni 7,
  Bismillahilladhi 3, Hasbiyallahu 7. A day is complete when the six dhikr
  reach their day targets. Prayers are out everywhere (card, record page,
  texts, preview).
- Counting: every dhikr item whose canonical title key matches counts
  (several items add up); `challengeKeyAliases` maps the Durood reminder
  item ("Durood" / "দরুদ", `onboardingItemDurood`) to `durood_shareef`.
- Join: no copies; an any-time dhikr goes through
  `raiseDhikrDayTargetMinimum` (a day target of 100 or more stays, the owner:
  "if someone has more, leave it"; with times every time gets
  ceil(100 / times); without times `user_day_target` = 100, because the day
  count is capped at the day target). The old `challenge.niyamah_w1` setting
  is cleared on join (`oldChallengeIds`).
- Leaderboard name (`challenge_handle.dart`): 3-20 letters (Bangla too),
  digits, `_ .` and spaces; unique, case ignored; synced setting
  `challenge.handle`; the card and the record page show it instead of the
  email. Join sheet errors: empty = "নাম লিখুন", taken = "এই নামটা আগে
  থেকেই কেউ নিয়েছে...", offline.
- Server: migration **0076_amal_challenge.sql** (run live by the owner,
  2026-12-06): `challenges`, `challenge_handles`, `challenge_participants`,
  `challenge_days`; read-own RLS, writes only through
  `claim_challenge_handle` ('ok' / 'taken' / 'invalid'), `join_challenge`,
  `report_challenge_day` (days of the challenge up to tomorrow, counts
  capped at 100000) and `challenge_leaderboard` (rank, handle, complete
  days, total, is_me; top 50 + own row; authenticated only). Counts come
  from the phone (can be made up; prizes stay on FB). Next migration: 0080.
- `challengeDayReporterProvider` (watched in `amal_tracker_app.dart`) sends
  changed days 5 s after a count changes. Record page: tabs "আমার হিসাব" /
  "লিডারবোর্ড" (headline "আমল চ্যালেঞ্জ সপ্তাহ ১", rank, name, "x/7 দিন
  পূর্ণ · মোট n জিকির", own line marked, "আপনার অবস্থান").
- `CHALLENGE_PREVIEW=true` also shows a made-up leaderboard with the user's
  own name at #3 (for the video). Never upload such a build.
- Card back on Home (section 120 undone). Tests:
  `test/features/challenge/` (22). Full suite 1992/1992 (10 prayer-time
  tests need the Asia/Dhaka time zone).
- Video build join (2026-12-06): the join is real on the phone (name
  setting, dhikr items, join day; they sync) but nothing goes to the
  challenge server, so a demo account is never on the real board.
- Join also adds "Use miswak" after the five prayers (amal page,
  `challengeExtraAmalItems`), not counted by the challenge, so each prayer
  time has an amal chip next to the dhikr (the owner, 2026-12-06).
- Leaderboard for 100+ people (the owner picked the second design,
  2026-12-07): `challenge_leaderboard_view.dart` + `challenge_leaderboard.dart`
  (controller: **numbered pages of 20**, not a long scroll (the owner,
  2026-12-07): `goToPage`, fetches limit+1 to know a next page, page count
  from the summary (unknown while searching: back/forward only); search and
  the "no day missed" filter start at page 1; `showMe` clears them and opens
  the user's page). Pager under the list: ‹ 1 2 3 4 5 … 7 › and
  "১২৮ জনের মধ্যে ১–২০". Summary card (people, no day missed, total), podium
  for the top three (page 1 only), compact rows with 7 day bars (the Row
  must stretch: an empty DecoratedBox is 0 tall), the own bar floating above
  the app's bottom bar (`MediaQuery.paddingOf(context).bottom`, which the
  shell's `extendBody` nav sets; hidden while the keyboard is open) with
  "আমাকে দেখাও" and "আজ পূর্ণ করলে ~#n". **No hardcoded colours**
  (the owner): all from `AppThemeTokens` (summary card = textPrimary on
  pageBackground turned around; podium 1/2/3 = primaryAccent / textMuted /
  secondaryAccent; text on a colour picked by contrast). Server: migration
  **0078_challenge_leaderboard_pages.sql** (`challenge_leaderboard_page`,
  `challenge_leaderboard_around_me`, `challenge_leaderboard_summary`; rows
  carry `place` and `day_flags`; "no day missed" = every day before today,
  Asia/Dhaka, complete). 0077 is the reminder `prayer_offset` fix.
  The video build uses 128 made-up people, the user #73.
- **One dhikr rule everywhere** (the owner, 2026-12-07, replaces the
  "missed time is made up" part of section 104): a dhikr with its own count
  in a routine time is counted **only while that time runs**, on the Dhikr
  page (cards under a time, the big counter, the "সব" list), the routine
  row ("+#") and the routine's dhikr session, and the widget. Before its
  time the "+" is grey with "৫:৪১ PM থেকে গোনা যাবে"; after it "সময় শেষ ·
  ৪/৭" and **"করেছিলাম"** (`markDhikrTimesDone`: the whole count at once,
  using a day count no time holds first) until the midnight after the time
  ended; later days are closed. "Anytime" dhikr (no own count in a time)
  stay open all day. Without the routine's day view the time stays open (a
  count is never lost). Code: `dhikrTimeGate`, `dhikrMarkableTimes`,
  `dhikrGateNote` in `dhikr_tap_target.dart` (`DhikrTapBlock.timeOver`).
  Cards under a time show only that time's count (7/7, a tick when full),
  not the day's. "i" next to the Dhikr page headline opens
  `dhikr_rules_sheet.dart`. Tests: `dhikr_time_gate_test.dart`.
- **One Durood/Istighfar card** (the owner, 2026-12-07, Play review
  "counts not done"): the reminder uses the app's own Durood/Istighfar
  card, whatever made it (preset "দরুদ শরিফ", challenge key, reminder
  "দরুদ"; `isDhikrIntervalItem`, by key or exact title), never a dhikr the
  user named ("দরুদে ইবরাহিম"). A card the reminder made beside the user's
  goes into it at every push (`mergeDuplicateItems` ->
  `mergeDhikrItemInto`: every day's counts move, the extra is archived
  with `merged_into`, not deleted). The card shows "🔔 ৩০ মিনিট পর পর ১১
  বার"; its menu's "রিমাইন্ডার" opens the reminder settings; the add-dhikr
  sheet and the Dhikr "i" say there is no need to add these two. Counters
  show the saved count ~1 s after a save (`dhikrCountSettleDelay`).
- "i" next to the challenge record's title ("চ্যালেঞ্জের হিসাব") opens
  `challenge_rules_sheet.dart` (dates and each day's dhikr from the
  challenge, a complete day, morning/evening times, leaderboard order, the
  name, honesty); both sheets use `shared/widgets/layout/info_rules_sheet.dart`.
- **Dates (the owner, 2026-12-07 17:00):** the 7 Dec start stays for the
  testers: **2.3.14+4106** (AAB + APK, `build-tester-4106.ps1`) is built
  with 7-13 Dec and may go to Play for them. The real challenge starts on
  **10 Dec (1 Rajab)**, 10-16 Dec: after the testers, set
  `DateTime(2026, 12, 10)` in `amal_challenge.dart`, a migration setting
  `starts_on = '2026-12-10'` (the owner runs it), and a new build (4107).
  Until then users get to know the app. **Done (2026-12-07):** 2.3.15+4107
  has `DateTime(2026, 12, 10)`, migration `0080_challenge_starts_dec10.sql`
  (the owner runs it), the SystemBars crash fix (4104, Android 15+), one
  Durood/Istighfar card, and the settings rename (`build-4107.ps1`).
  **2.3.16+4108** (2026-12-08): the joined card's "see details" shows
  before the start too. **2.3.17+4109** (2026-12-08): a user whose own
  dhikr/amal had no time joined, the pages then opened at a prayer showing
  only the challenge's timed items and she thought hers were deleted (the
  server had them all). A prayer's by-time view now ends with
  `AnytimeMoreHint` ("যেকোনো সময়ের আরও ১৪টি আছে · দেখুন", opens the "any
  time" tab) on the Amal, Dhikr and Reading pages; the prayers stay apart
  (the owner chose a line, not mixing any-time items into each prayer).

### 122. 2.3.18+4110: Jumu'ah for brothers, one waqt everywhere (2026-12-11)
The owner's report (a Friday, 500+ daily users): the Dhuhr reminder said
"যোহর", the Tahajjud time differed between the prayer card and the full
list, and an "After Dhuhr" dhikr said "সময় শেষ" at 1:42 PM while Dhuhr ran.
- Jumu'ah: `jumuahActiveFor(gender, trackingSetting:)`
  (`prayer_gender.dart`): a brother always, a sister never, not answered =
  the "Jumu'ah on Friday" switch (`jumuahSwitchProvider`, shown only then).
  `jumuahTrackingEnabledProvider` / `jumuahOnDateProvider` (Home, reminders,
  Dhuhr names on every page) follow it; a brother's Friday Dhuhr log is
  always Jumu'ah.
- One waqt source: `PrayerWindow.waqtEnd` (fard: Fajr→sunrise, Dhuhr→Asr,
  Asr→Maghrib, Maghrib→Isha, Isha→next Fajr) and `shownEnd`; every screen
  and the widget snapshot show `shownEnd`. The early-morning night window
  starts at last night's Islamic midnight (never after 00:00;
  `resolveWindows(times, tomorrow, yesterday)`, `nightWindowFor`).
- Widget: Kotlin `PrayerWindowResolver` mirrors both (optional
  `yesterday`; the native builder computes it), snapshot JSON
  `waqtEndMillis` (Dart model and Kotlin; 0 in older snapshots = old
  behaviour); countdown and bar run to it, `endMillis` still decides the
  active window. Parity fixture regenerated.
- Dhikr: `dhikrCountSpan` keeps a routine time's own start and extends an
  "after a prayer" time's end to that waqt's end (Isha: midnight), so the
  challenge's After Fajr / After Maghrib count exactly as in 4109. The big
  counter on a prayer's view takes the item's time running now
  (`dhikrCounterTime`), not the first listed (Friday's "Friday" time).
  Known: a dhikr in both After Isha and Before sleep now fills After Isha
  first at night.
- Tests: `jumuah_and_waqt_sync_test.dart`, `dhikr_tap_target_test.dart`,
  Kotlin `NativePrayerSnapshotBuilderTest`, `PrayerWidgetParityTest`.

### 123. Strict alarm protection, Alarmy-style (2026-12-12, branch feat/strict-alarm-guard)
The owner asked for an alarm that can't be escaped while its mission runs
(no uninstall, no volume down, rings again after power off). Off by
default; Settings → Focus & locks → Strict alarm (`AlarmGuardScreen`).
This reverses the earlier "no AccessibilityService" rule for this one
feature (owner's decision 2026-12-12); the routine/strict locks still
don't use it.
- Acts only while a mission alarm rings, its service is alive, and at most
  `AlarmGuardPolicy.MAX_GUARD_MILLIS` (30 min) after it started
  (`AlarmGuardSettings.isGuardActiveNow`, prefs `iam_alarm_guard`).
- Reboot / app update: `NativeAlarmScheduler.rescheduleAllActiveAlarms`
  finds the unfinished session (`interruptedGuardedMission`), drops it
  instead of marking the occurrence STALE, and rings it again up to
  `MAX_BOOT_RESUME_MILLIS` (3 h) late
  (`AlarmGuardPolicy.occurrenceToRingAfterBoot`). Before this, a reboot
  mid-mission ended the alarm for good. Rings after the first unlock
  (BOOT_COMPLETED); no direct boot yet.
- Volume: `AlarmVolumeGuard` (from `AlarmForegroundService.playAudio`)
  keeps the media stream (the alarm's) at least 80 % and puts the user's
  volume back in `onDestroy`; `MainActivity.dispatchKeyEvent` and the
  accessibility service swallow the volume keys.
- `AlarmGuardAccessibilityService` (`res/xml/alarm_guard_accessibility.xml`,
  `isAccessibilityTool=false`): looks only at system UI / settings /
  package installer windows (`AlarmGuardPolicy.isWatchedPackage`); power
  menu → Back (+ close the shade), a settings page naming this app or an
  uninstall/device-admin page → Back + Home; then the alarm screen again.
  Fix after the first phone test (OnePlus 9RT, OxygenOS 14): App info
  wasn't caught, because our name sits deeper than the text walk reached,
  so Uninstall led to the device admin page and its lock prompt. Now the
  service also searches the whole window for our name
  (`findAccessibilityNodeInfosByText`), keeps the page's class for content
  changes, looks again 300/800 ms after a window opens, leaves every
  package installer window, leaves Settings windows whose class has
  `uninstall`, `deviceadmin`, `confirmlock`, `confirmdevicecredential`,
  `verifypassword` etc. (any app, mission only), and leaves a home
  screen's own uninstall dialog for this app (new window + our name + an
  "uninstall" word; launcher content changes are ignored).
- `AlarmGuardDeviceAdminReceiver`: no policies, only blocks uninstall;
  optional, removed when the switch goes off.
- Channel `iam/native_alarm`: `getAlarmGuardStatus`, `setAlarmGuardEnabled`,
  `openAlarmGuardAccessibilitySettings`, `requestAlarmGuardDeviceAdmin`,
  `removeAlarmGuardDeviceAdmin`. The in-app disclosure
  (`showAlarmGuardDisclosure`) comes before Android's accessibility page.
- **Play:** before release fill the Accessibility API declaration (with a
  video of the disclosure and turning it on) and add a privacy policy
  line; ship it in its own release so a rejection doesn't hold other work.
- Can't be done by any app: auto power-on, blocking a forced restart
  (power + volume) or safe mode.
- Tests: Kotlin `AlarmGuardPolicyTest`, Flutter `alarm_guard_test.dart`.
  Not yet tried on a phone (checklist in the PR).

### 124. Content filter: VPN DNS, SafeSearch, short videos, browser words (2026-12-13, branch feat/content-filter)
Plan (Bangla): project file `content-filter/PLAN-content-filter-mentor.md`.
The owner asked for a free adult-content / social-media filter that fits
mentor mode. Built on top of `feat/strict-alarm-guard` (PR #232: it shares
that accessibility service). Off until the user turns it on; Settings →
Focus & locks → Content filter (`ContentFilterScreen`, Android only).
Owner's defaults (2026-12-13): Cloudflare for Families first, CleanBrowsing
Family as fallback; YouTube Restricted Mode "moderate".
- **DNS filter** `FilterVpnService` (VpnService, FGS `specialUse`): the
  tunnel has one route, to its own DNS address 10.111.222.1, so only DNS
  goes through it (no slowdown). Each question: `DnsFilterPolicy.decide`
  (SafeSearch rewrite for Google's search domains, Bing, DuckDuckGo;
  YouTube to restrict/restrictmoderate.youtube.com; encrypted DNS hosts
  blocked except the family Private DNS hosts; Firefox canary NXDOMAIN),
  else forwarded to 1.1.1.3 / 1.0.0.3 / 185.228.168.168 / 185.228.169.168
  through `protect()`ed sockets, 2-minute LRU cache. Blocked = 0.0.0.0/::
  (ours or the resolver's), counted per day. **No ad blocking** (Play's
  VPN policy); never add AdGuard. `DnsMessage`, `IpPacket` are pure.
  `onRevoke` (another VPN, Settings) marks it stopped. Boot and the VPN
  dialog result restart it (`FilterVpnService.sync`). Always-on VPN is the
  user's tip on the page. TCP DNS is not handled (rare).
- **Accessibility** (same `AlarmGuardAccessibilityService`, never rename
  it: users' toggles would reset): `ContentGuard` closes short videos
  (`ShortsPolicy`: whole TikTok-like apps → Home; YouTube Shorts /
  Instagram Reels by view id → Back) or counts their minutes for a daily
  limit, and closes browser pages whose address bar has a blocked word
  (`BrowserKeywordPolicy`, short hand-picked English/Banglish/Bangla list,
  whole words). Throttled per package, view-id lookups only.
  `FilterGuardPolicy` (hard mode with a mentor): leaves VPN dialogs and
  Settings pages that name this app and would stop it (danger words,
  App info class), installer windows naming us, launcher uninstall
  dialogs; lists and other apps stay usable. Alarm mode wins while a
  mission rings.
- Shorts screens can be added from the server: migration
  **0085_content_filter_selectors.sql** (table + `get_content_filter_selectors()`
  for anon/authenticated; tested on local PG16; **not applied live**).
  The app works without it (built-in list), reads it once a day
  (`shortsSelectorsProvider`).
- Dart `lib/src/features/content_filter/`: `ContentFilterSettings` (synced
  app setting `content_filter`; `isWeakenedBy` → hard mode waits 5 min via
  `confirmLeaveHardMode`), `ContentFilterApi` (channel `iam/content_filter`:
  getStatus, setConfig, prepareVpn, clear, open* settings),
  `contentFilterSyncProvider` at the app root. Disclosures before the VPN
  dialog and before Accessibility. Private DNS guide reads Android's mode
  (`privateDnsKind`). Sign-out clears the setting, so the filter stops.
- Mentor: `locks` part gains `filter`, `filterRunning`, `blocked` (count
  only) and the filter counts in `hard`; alert `filterOff`. Dormant while
  `FeatureFlags.mentor` is false.
- **Play** before release: VpnService declaration (parental control /
  content filtering), update the Accessibility declaration (new uses, new
  video), the FGS special-use declaration for the VPN, privacy policy.
  Ship in its own release.
- Tests: Kotlin `ContentFilterDnsTest`, `ContentGuardPolicyTest`; Flutter
  `test/features/content_filter/content_filter_test.dart`. Not tried on a
  phone yet: check view ids in current YouTube/Instagram, VPN with Private
  DNS automatic, a 2 GB phone's battery.

### 125. Settings regrouped after the UX audit (2026-12-14, branch settings-regroup-p1)
Audit (claude.ai doc "Amal Tracker UI/UX audit (Settings first)") found
new features buried two levels deep and reminder settings in three places.
The owner approved the P1 fixes with one rule: **no "ছাড়" on the
Settings home** (sisters' privacy), so the excused days appear only inside
the page.
- Group order: নামাজ, রিমাইন্ডার ও অ্যালার্ম, মনোযোগ ও সুরক্ষা, প্রদর্শন,
  (অ্যাকাউন্ট), সাহায্য. Labels: `settingsGroupReminders` "রিমাইন্ডার ও
  অ্যালার্ম", `settingsGroupFocus` "মনোযোগ ও সুরক্ষা", `settingsLocksTitle`
  "লক ও দৈনিক সীমা".
- Content filter and strict alarm left the locks page: content filter is a
  Settings home row in the focus group, strict alarm in the reminders
  group (Android only, as before).
- ভাই / বোন + a sister's excused days left the profile page for
  `PrayerTrackingPage` (row "নামাজের হিসাব (ভাই / বোন)", subtitle only ভাই /
  বোন).
- Search-only rows (the 2026-11-20 rule: never list a setting twice):
  Hijri date, time picker style, full-screen reminders (its home stays the
  Reminders Setup tab, 2026-12-08). Keywords added for filter, strict
  alarm, excused days.
- Test: `test/features/settings/prayer_tracking_page_test.dart`.
- P2/P3 audit items (help rows, daily-limit switch, small Bangla fonts,
  dark-mode shadows, touch targets) are not done.

### 126. UX audit P2/P3 (2026-12-14, branch ux-audit-p2-p3)
The rest of the audit (section 125), all at once (the owner: "kore felo sob").
- Help: one row "কীভাবে ব্যবহার করবেন" (`HowToUsePage` in
  `help_contact_page.dart`: app guide + web guide; the App guide tour step
  wraps it). "অ্যাপকে সাহায্য করুন" is a Settings home row; FAQ & contact
  holds only FAQ and contact.
- Locks page: daily limit has a switch (no limits yet = opens its page);
  the permission rows fold into one "দুটো অনুমতিই দেওয়া আছে" line once both
  are given (the tour target stays); `locksHubHint` text gone (key unused).
- Today header: a Settings gear (top right, `context.go('/settings')`).
- Text: every `fontSize` under 12 became 12 (theme labelMedium/labelSmall
  too), except the stats chart strips and the hero card's tiny label.
- Dark mode: `context.lightShadows([...])` (app_theme_tokens.dart) returns
  null in a dark theme; used on every `boxShadow:` list except the alarm and
  mission screens and the showcase tooltip. New shadows: use it.
  App guide accents come from tokens (`getFeatureCategories(l10n,
  tokens)`); the email button and guide text use tokens; filled buttons'
  `Colors.white` text is `colorScheme.onPrimary`. Brand colours (WhatsApp,
  Facebook, Instagram, phone makers, Google button) stay.
- Touch targets: every `MaterialTapTargetSize.shrinkWrap` and
  `VisualDensity.compact` removed (48dp).
- Reflection is "মুহাসাবা" in every Bangla string, icon
  `psychology_alt` (it shared the shield with the content filter).
- Reminder sheet: type, time, alert style, preview first; snooze,
  ringtone, mission and own message fold under "আরও অপশন" (open from the
  start when the reminder has its own message).
- Test: `test/features/settings/ux_audit_p2_test.dart`. Not checked on a
  phone yet: look at tight rows (home prayer card, reminder chips, routine
  rows) for overflow at 12sp and 48dp targets.

### 127. Home quick actions as circles, More as a full page (2026-12-15, branch claude/quick-actions-more-page)
Round 2 of the UX audit (doc tab "পর্ব ২"). The owner: keep Home as it is,
redo only "দ্রুত প্রবেশ"; "আরও" becomes a full page with circles, not
Settings-style rows.
- `home/presentation/quick_actions/`: `AppShortcut` (dua, routine,
  reminders, reflection, stats, focus, kaza, jamaat, reading, friends,
  durood: icon, token colour, label), `watchShortcutStatus` (ring + line:
  routine left, reminders on, muhasabah written, today %, focus running /
  minutes, jamaat times set) and `openShortcut`; `RingCircle`;
  `DhikrReminderHomeCard` (today's Durood+Istighfar count against the
  reminders' target, one switch for both kinds, "দরুদ +11" /
  "ইস্তিগফার +11" via `addDhikrCount(fromReminder: true)` into the
  reminder's own item, settings button = `RemindersSettingsPage`).
- `HomeQuickActionsRow`: the card, then circles 4 a row; "সাজান" sheet
  turns circles on/off and reorders them. Layout is phone-only
  SharedPreferences `home.quick_actions.layout` (`HomeQuickLayout`, new
  choices come in hidden). Defaults: 8 circles, reading and friends hidden.
- `AppSection.more` / `AppRoute.more('/more')` appended last (branch index
  = enum index), `MoreScreen`: profile card, groups ইবাদত / দিন সাজানো /
  হিসাব ও সঙ্গী (`moreGroups`), pills Settings and "কীভাবে ব্যবহার করবেন".
  The bottom-bar sheet (`_MoreSheet`) is gone; Back from a section reached
  from More returns to More.
- In the light preset most section tokens are the same gold, so the
  circles differ mainly by icon there.
- Test: `test/features/home/quick_actions_more_test.dart`.

### 128. Strict alarm bypasses from testers (2026-12-17, branch fix/strict-alarm-bypasses)
Testers got past the strict alarm (123) five ways. Not built or tried on a
phone yet (no Android SDK where this was written); Dart tests pass.
- Restart (A51 Android 13, "alarm didn't come back"): the alarm screen opens
  MainActivity, and `reminderStartupProvider` reschedules every rule, which
  cancelled every occurrence of each rule, the ringing one too (marked
  CANCELLED, data dropped), so neither the reboot resume nor a restart found
  it. `cancelStrongAlarm` now keeps the occurrence whose mission session
  rings (`AlarmGuardPolicy.ringingOccurrenceToKeep`, mission + not terminal +
  at most `MAX_BOOT_RESUME_MILLIS` old).
- Android 15+ (target 36): a BOOT_COMPLETED receiver may not start a
  mediaPlayback foreground service, so boot recovery starts it 3 s later from
  an exact alarm (`AlarmRestartWatch.scheduleStart`, `AlarmRestartReceiver`).
- Samsung Recents > "active in background" > Stop (S23 Android 14): kills the
  app but keeps its alarms. While a guarded mission rings, an exact alarm
  every 30 s (`AlarmRestartWatch.watch`, `AlarmGuardPolicy.restartDecision`)
  starts the same occurrence again if the service is gone; the session
  restores it (RESTORED_SAME_OCCURRENCE). The accessibility guard also closes
  that running-apps sheet when it names the app (`looksLikeActiveAppsSheet`,
  systemui and Samsung launcher).
- Uninstall (A30 Android 11): the guard works only while a mission alarm
  rings (by design), so uninstall at other times is allowed. Not changed.
- Forgot password: a reset link signs the user in, and leaving the
  new-password screen gave full access. `PasswordRecoveryTracker.required`
  (kept in SharedPreferences `password_recovery_required`) keeps the router
  on `updatePasswordPath` until the password is saved (`complete()`) or the
  user signs out (Sign out button on that screen); back is blocked there.
  Test: `test/core/auth/password_recovery_tracker_test.dart`.
- Still impossible for any app: Force stop from App info (clears alarms),
  forced restart, safe mode, a fast tap on the power menu before the guard
  closes it (the alarm then comes back after the reboot).

### 129. Takbir-e-ula in Stats (2026-12-17, branch claude/project-thread-hgvpp6)
The owner: of the things Stats doesn't show, only takbir-e-ula is wanted
(habits, focus, goals, screen time, challenge, year view: not needed).
Before it, #239 (no section): Stats watches app_settings, averages leave
today out until it reaches the streak threshold, writes are folded into one
reload (`coalesced_reload.dart`), and a kaza balance card
(`StatsKazaBalanceCard`) sits under the period view.
- Shown only where the prayer page's `TakbirUlaCard` is: a man (or not
  answered) with the jamaat split on (`jamaatSplitApplies`), own stats only.
  Nothing new is stored: it reads `prayer_logs` with the prayer page's rule.
- `takbir_ula_streak.dart`: `isTakbirUlaMark` (the rule on the marks alone,
  `isTakbirUlaLog` calls it) and `takbirUlaPeriod` (prayers with it, days
  with all five, days up to today; later days left out). Provider
  `takbirUlaPeriodProvider((start:, end:))`.
- `StatsTakbirUlaCard` (`stats/presentation/widgets/stats_takbir_ula_card.dart`)
  under the kaza card on day, week and month: "টানা n/40 দিন" with a bar
  (the prayer page's streak as of today), "x/y ওয়াক্ত তাকবীরে উলা সহ" for
  the period, and on week/month "y দিনের মধ্যে x দিন পাঁচ ওয়াক্তই".
- Day detail: a prayer with takbir-e-ula gets a "তাকবীরে উলা" chip and its
  jamaat line says so (with the split on, "congregation" means it).
- Prayer % and the streak are not changed (takbir-e-ula 1, masbuq 0.8 as
  before).
- Test: `test/features/prayer/takbir_ula_streak_test.dart` (group "Stats
  period").

### 130. Strict alarm and content filter held back from 4112 (2026-12-18, branch claude/hide-strict-alarm-filter)
The owner's phase plan (claude.ai doc "আমল ট্র্যাকার: পরের কাজগুলোর ধাপে ধাপে
পরিকল্পনা"): 4112 = Trusted Circle full access (other branch), 4113 = points
leaderboard, strict alarm later in its own release, content filter later
still. 4111 went to testers only (Play internal app sharing), never to
production. Nothing is deleted; turning a feature back on is the list below
in reverse.
- Dart `FeatureFlags.strictAlarm` / `FeatureFlags.contentFilter` (false):
  Settings rows gone (search finds nothing either), `alarmGuardStatusProvider`
  not watched, `contentFilterSyncProvider` not watched at the app root, the
  dormant mentor `locks` part reports the filter off.
- Kotlin `NativeFeatureFlags.STRICT_ALARM` / `CONTENT_FILTER` (false):
  `AlarmGuardSettings.isEnabled` is always false (so no restart watch, boot
  resume, volume or key guard, even for a tester who turned it on in 4111),
  `ContentFilterStore.config` reads all off, `ContentGuard.onEvent` returns,
  `BootReceiver` skips `FilterVpnService.sync`.
- AndroidManifest: `FilterVpnService` (BIND_VPN_SERVICE),
  `AlarmGuardAccessibilityService` and `AlarmGuardDeviceAdminReceiver` are
  commented out, so Play asks for no VPN or Accessibility declaration.
  Android drops a tester's device admin when its receiver is gone.
  `AlarmRestartReceiver` stays (it also starts recovered alarms after boot).
- Accessibility service strings (`values/`, `values-bn/`) describe strict
  alarm only; the content filter wording waits in a comment beside them.
- Check on a phone after the build: Settings has no strict alarm or content
  filter row; a mission alarm still rings and stops as before; on a tester
  phone that had strict alarm on, the app updates, Settings → Accessibility
  no longer lists the service and Device admin apps no longer lists it.

### 131. Trusted Circle full access (2026-12-18, branch feat/trusted-circle-full-access)
The owner wants chosen friends to see the day in detail. Decisions, server
and app map: `docs/notes/trusted-circle-full-access.md` (read it first).
- Levels summary / full (picked parts) / none; picked when adding a friend
  and when accepting (accepting = consent); several friends may have full;
  each side grants only its own data. Mood + niyyah opt-in with a confirm;
  notes, gunah logs, location, settings, lock codes never.
- Migration 0086 (tables `partner_access_grants`, `partner_access_log`,
  RPCs `send_partner_request_v2`, `respond_partner_request_v2`,
  `set_partner_access`, `get_my_partner_access`,
  `get_partner_access_history`, `get_shared_days`; the summary snapshot RPC
  honours "none"). Tested on local PG16; **not applied live**. Check file:
  `supabase/partner_full_access_0086_check.sql`.
- App behind `FeatureFlags.partnerFullAccess` (off). A friend's day reuses
  the Stats day cards (`sharedDayReport`), theme tokens only.
- Tests: `test/features/partner_sharing/partner_access_test.dart`.

### 132. More page and Today quick access restyled (2026-12-19, branch claude/project-thread-51tyfp)
The owner: the UX is right but the UI looked cheap (every item the same
cream double ring, mustard on cream). Mockup approved with "শেডসহ":
https://claude.ai/artifact/4WfbmwS9SgnVS3kLgD5VMB (all 12 themes).
- **No theme changed** and the bottom navigation is untouched (owner's
  rule). Fix the same day (owner on the phone: IAM Light showed colours
  found nowhere else in the app): `lib/src/core/theme/app_tones.dart`
  (`tokens.tones`) invents no colour any more. Every tone value is an
  exact theme colour other screens already use: solid = primaryAccent
  (worship), secondaryAccent (day), reportsAccent (progress); onSolid =
  textInverse (onPrimary); tint = selectedNavBackground
  (primaryContainer); ink = textPrimary; border = borderColor; bar track =
  progressTrack; status lines textSecondary; no gradients. Never derive
  (HSL, darken, lighten) a colour here again.
- `AppShortcut.toneGroup` decides each place's tone everywhere (More
  groups, Today cells, the arrange sheet's icon via `color()`).
- Widgets in `home/presentation/quick_actions/shortcut_tiles.dart`:
  `ToneIconBadge`, `ToneProgressBar`, `ToneSurfaceCard`,
  `ShortcutGridCell` (Today, 4 to a row on one card) and
  `ShortcutGroupTile` (More, 2 to a row; an odd group puts its first one
  across the card). `ring_circle.dart` is no longer used (kept).
- Durood & Istighfar card: big count over "/target" in the ring, status in
  textSecondary, flat accent pills, theme's own switch, tune button 48dp.
- More: own header (badge + title), profile card with a tone avatar,
  group title + count (`moreGroupCount`), Settings and How to use as rows.
- Tests: `test/features/home/premium_quick_actions_test.dart` (every tone
  colour is a theme colour in every theme, both screens in all 12 themes, 1.3x text).

### 133. Points leaderboard for brothers and sisters (2026-12-19, branch claude/project-thread-qrr5ro)
Behind `FeatureFlags.pointsLeaderboard` (off); for 4113 with a beta. Full
notes, the 10 default rules and limits: `docs/notes/points-leaderboard.md`.
- Server computes points from the synced rows (no sync table or
  sync_push_v1 change): migration **0087_points_leaderboard.sql**, not run
  live; check `supabase/points_leaderboard_0087_check.sql`. Next new
  migration: **0088**. Rules are one jsonb row (`points_config`).
- A brother reads only the brothers' and Rijalul Fajr boards, a sister only
  the sisters' (`points_board_rows` refuses the other gender). Others see
  place, name, score only; since 0091 everyone is shown by nickname
  (section 137).
- Stats card (`StatsLeaderboardCard`), ভাই/বোন asked with the existing sheet
  (`askPrayerGender`), `LeaderboardScreen` with (i) rules per board.
- Dart scoring (`points_rules.dart`) mirrors the SQL; parity cases in
  `test/features/leaderboard/points_parity_cases.json`. Item keys come from
  the l10n helpers (`scripts/gen_points_title_keys.py`, test checks both).

### 134. Database size: sync log retention, dhikr taps grouped, challenge 1 archive (2026-12-19, branch claude/project-thread-3du29i)
The live Amal Supabase (free plan) passed 0.5 GB: `sync_operation_log` was
407 MB of 549 MB (845k rows, ~60k a day in Dec, 625k of Dec's rows were
dhikr_logs upserts). Working notes: project file
`.task-notes/cmsg_011k5rEA7Tfe2hJfA17P51zE8xqhPFUBviQ9tP1zZbVSut/working-notes.md`.
- The log is the push RPC's idempotency ledger (a resent operation_id is
  answered "accepted"); nothing else in sync reads it. 0035's 90-day
  cleanup was never scheduled. The challenge admin functions read device
  ids and pushes from it.
- App: every dhikr tap queued its own upsert (3 s debounce sends a burst in
  one batch, still N ops). `SyncOutboxDao.coalescePendingUpserts` (run at
  the start of `SyncBatcher.buildNextPushRequest`, dhikr_logs only, rowid
  order) folds them into one: newest payload, oldest base version. Writers
  never edit queued ops, so a tap during it is kept (that is why
  `enqueueOrReplacePendingUpsert` is not used: it edits an op the batcher
  may have read already). Kaza ops carry deltas: never coalesce them.
  Test: `test/core/sync/dhikr_upsert_coalescing_test.dart`.
- 0089: `trim_sync_operation_log(keep_days 3, batch 20000)` + hourly pg_cron
  job `trim-sync-operation-log` (pg_cron was off on 2026-12-19; rerun the
  file after turning it on). After the first big trim run `VACUUM FULL
  public.sync_operation_log` alone to get the disk back.
- 0090: `challenge_archives` keeps challenge 1's admin overview and each
  person's summary, then deletes its `challenge_report_log` rows. Run it
  before the first trim. 0088 is taken by branch
  `claude/project-thread-krqht8` (shared days); the next new migration is
  **0091**.
- Not changed, noted: 9 indexes on the log; tracker_categories 16.7k rows for
  770 users (defaults likely duplicated); dhikr_logs index bloat.

### 135. More page: progress card, 3-tile groups (2026-12-20, branch claude/project-thread-51tyfp)
The owner's screenshots (2026-12-20) for the More page; theme rules of 132
still hold (exact tokens only, bottom navigation untouched).
- Header: badge, "আরও", Settings gear on the right (the Settings row is gone).
- "আমার অগ্রগতি" card (`_ProgressCard`): today's amal ring (tap opens
  Stats, so Stats is no longer a tile), a divider, `MoreLeaderboardPill`
  (`leaderboard/presentation/more_leaderboard_pill.dart`: sign in / ভাই-বোন
  / join / this week's score on the main board, the same taps as the Stats
  card; hidden while the leaderboard is off). The mosque art at the top
  right is the existing `assets/images/home/cover.webp`, faded.
- Groups ইবাদত (reading, dua, muhasabah) and দিন সাজানো (routine,
  reminders, focus) as three `ShortcutSquareTile`s a row; the progress group
  is gone. Then rows: দরুদ ও ইস্তিগফার (count/target + small ring) and
  বিশ্বস্ত বৃত্ত (friend count, `moreFriendsCount`), and "কীভাবে ব্যবহার
  করবেন" as a link.
- Tests: `quick_actions_more_test.dart`, `premium_quick_actions_test.dart`
  (they stub `leaderboardGenderProvider`; a test that builds MoreScreen with
  real drift providers must unmount and pump once at the end).

### 136. Stats shows only one's own; a friend's stats on the friends page (2026-12-20, branch claude/more-progress-own-only)
The owner: "আমার অগ্রগতি" (the More card's ring opens Stats) shows only
the member's own stats; a friend's stats stay on the friends page.
- Stats: the "আমার / বন্ধুর পরিসংখ্যান" switch, the friend picker and the
  friend branch are gone; the leaderboard card always shows. Stats still
  publishes the member's own summary for friends (`_publishMyStatsSnapshot`).
  The tour has no owner step. `StatsOwnerSwitcher` and
  `selectedStatsOwnerProvider` are left unused.
- `FriendStatsScreen` (`stats/presentation/friend_stats_screen.dart`, part of
  stats_screen.dart): today / week of one friend through
  `statsPartnerSnapshotProvider`, opened by "{name}-এর পরিসংখ্যান দেখুন" on
  each friend card (`friend_sharing_card.dart`). `StatsShowcaseOff` turns
  the tour's static GlobalKeys off below it, since Stats may stay mounted.
- Test: `test/features/stats/presentation/friend_stats_screen_test.dart`.

### 137. One nickname per account; "My progress" shows only one's own (2026-12-20, branch claude/nickname-flow)
The owner: the More page's "আমার অগ্রগতি" card keeps only the member's own
figures; every account has a nickname (ছদ্মনাম), asked in a popup.
- More page: the progress card is the today ring and a "পরিসংখ্যান" pill
  (`MoreProgressPill`, both open Stats); the leaderboard is a row of its
  own under it (`more-leaderboard-row`, `moreLeaderboardLine`: this week's
  score or the step left; a tap always opens the leaderboard). Stats still
  has its leaderboard card.
- The nickname is the challenge's name (`challenge_handles`, one per
  account, unique, case ignored; `claim_challenge_handle` also changes an
  existing one). No server change. `ChallengeServer.myHandle()` reads it
  from the server (own row, RLS) and keeps the synced `challenge.handle`
  setting in step.
- `leaderboard/presentation/nickname_dialog.dart`: `showNicknameDialog`
  (ask or change; "পরে" closes it), `myNicknameProvider`,
  `NicknamePromptListener` (in `AppShell`): a signed-in account with no
  nickname is asked once per app run, 2 s after start-up or after any
  sign-in; nothing when offline or the leaderboard is off.
- The leaderboard's first open asks what is missing: the nickname, then
  ভাই / বোন (`_askWhatIsMissing`).
- Everyone on the boards is shown by their nickname (the owner,
  2026-12-20: "no option, everyone sees everyone"). The "only me" /
  "without a name" picker and its page are gone: joining asks the
  nickname first if missing and joins with mode `handle`; the card's
  pencil changes the nickname; leaving is in the leaderboard's ⋮ menu.
  Saving a nickname (`showMemberByNickname`) and opening the board move
  an older member onto `handle`. Server: migration
  **0091_points_everyone_by_nickname.sql** (moves members with a
  nickname to `handle`, `default_mode` to `handle`); not run live, the
  owner runs it. The next new migration is **0092**.
- Profile page: a "ছদ্মনাম" row to change it.
- Test: `test/features/leaderboard/nickname_flow_test.dart`.

### 138. Strict alarm back on for 4112 (2026-12-20, branch claude/strict-alarm-on)
The owner asked to ship strict alarm (123, 128) with 4112. Section 130 in
reverse, for strict alarm only; the content filter stays held back.
- `FeatureFlags.strictAlarm` and `NativeFeatureFlags.STRICT_ALARM` are
  true; the manifest has `AlarmGuardAccessibilityService` and
  `AlarmGuardDeviceAdminReceiver` again. `FilterVpnService` stays
  commented out and `ContentGuard` / `ContentFilterStore` read all-off, so
  the shared accessibility service does only the alarm guard.
- Play: the Accessibility API declaration (isAccessibilityTool false: why,
  no data collected or shared, a video of the in-app disclosure and turning
  it on) and a privacy policy line. No new foreground service type
  (mediaPlayback was already declared for the strong alarm).
- Risk: Play's accessibility policy is strict about apps that stop users
  from uninstalling or turning off apps; a rejection holds the whole
  release. Phone tests of section 128 are still not reported.
- The strict alarm page asks to turn on "Amal Tracker strict alarm" /
  "আমল ট্র্যাকার কড়া অ্যালার্ম" under Accessibility
  (`alarmGuardAccessibilityNeed`), the service's label while the content
  filter is held back. When the filter comes back, change both together.

### 139. "What's new" popup, next challenge's start (2026-12-20, branch claude/project-thread-k1m4x8)
The owner: after an update or a fresh install, a Home popup lists what is
new, Trusted Circle and above all the leaderboard with Rijalul Fajr; the
challenge card says the next one starts 15 Rajab, 24 Dec.
- `lib/src/features/whats_new/`: `whatsNewRelease` ('2.3.21' since 4113; 4112 had '2.3.20') and the
  phone-only SharedPreferences key `whats_new.seen_release`; the popup
  shows once per release, on every phone (an update and a fresh install
  alike). For a later release: change the popup's content and
  `whatsNewRelease`; a fix-only build leaves both.
- Content (`WhatsNewDialog`, theme tones only): the leaderboard (tint card,
  "নতুন" badge) with Rijalul Fajr on the accent itself (hidden for a
  sister: it is the brothers' board) and "লিডারবোর্ড দেখুন" (signed out:
  sign in); Trusted Circle full access with "বিশ্বস্ত বৃত্ত খুলুন"; strict
  alarm as a card of its own (the owner asked for it bigger, Android,
  flag on) with "কড়া অ্যালার্ম চালু করুন" (opens `AlarmGuardScreen`); then
  quick access / More page, Stats kaza + takbir-e-ula and the next
  challenge's start. Each part shows only while its feature flag is on.
- Order at start (`HomeScreen._startUpPrompts`): the home tour first (a
  fresh install waits for it via `ShowcaseTourController.whenFinished`, at
  most 10 min), then Play's update question, then the popup; when the popup
  shows, the reliability prompt waits for the next start. `WhatsNewGate`
  keeps the nickname question back until the popup is closed.
- Challenge: `nextAmalChallengeStart` (24 Dec 2026), the announced Hijri
  day fixed at 15 Rajab (`nextAmalChallengeText`). The ended week 1 card
  shows it on top; after week 1's card hides (23 Dec) a small card shows
  only that line until 24 Dec. Challenge 2's rules come with its own build.
- Test: `test/features/whats_new/whats_new_test.dart` (all 12 themes, 1.3x
  text, bn and en).

### 140. Web version (2026-12-26, branch feat/web-version)
The owner: the whole app in the browser, looking exactly like the phone
app; reminders, alarms, locks, screen time and widgets are not needed
there. Everything, with the owner's steps: `docs/notes/web-version.md`
(read it before any web work).
- Switches: `isWebApp` / `hasDeviceReminders` (`app_platform.dart`), constant
  on the phone, so the Play app is unchanged.
- Database opener split by platform (`lib/src/core/database/connection/`),
  browser = SQLite WebAssembly (`web/sqlite3.wasm`, `web/drift_worker.js`
  from `tool/web/drift_worker.dart`); replace both after a drift/sqlite3
  upgrade.
- Google sign-in in the browser = Supabase OAuth redirect; the web address
  must be in Supabase's Redirect URLs (owner's step).
- After `flutter build web`, run `dart run tool/web/slim_web_build.dart`
  (fonts).
- Not run in a browser yet by Claude; no server change, no migration.

## Open items (in priority order)

00. **Settings redesign (user approved the mock, 2026-11-13):** done
   (69, 73, 76). Device check: the new reliability page on a Xiaomi/realme
   phone (auto-start row, brand guide) and with a lock on (usage, overlay).

0. **Reminder audit:** all 12 fixed (see 16). Device check after the next
   build: snooze a gentle/full-screen reminder, reopen the app, the snooze
   still rings; reboot and a gentle reminder still wakes the screen.

0a. **App audit** (`claude/app-audit-2026-10.md`): all fixed except the
   decisions S5 and A5 (done in 25; S3 decided: Home follows stats). Migration 0059 is on the live Supabase project
   (2026-10-27).
   Limitation of Y3: guest items made by onboarding presets are user items,
   not defaults, so a second copy of the same preset item can remain.

0b. **Flaky tests between local midnight and 06:00 (Dhaka):** the test and
   the code use different clocks (device-local `DateTime` vs `tz.local`,
   which is UTC in tests), so right after local midnight they disagree on
   "today". Seen 2026-10-20 00:18:
   - `reminder_reconciliation_service_test.dart` Test H
     (`verifyFixedTimeReminderScheduled`): builds expected ids from
     `DateTime.now()`.
   - `bootstrap_restore_audit_test.dart` (`todayCount`).
   Fixed in batch 6 (see 23); confirm once with a run after midnight.
   The kaza bootstrap test failing early in a month was a different cause
   (test date inside the edit window), fixed on 2026-11-01.

0c. **Strict alarm phone test (section 128, 2026-12-17):** restart while a
   mission rings, Samsung "Stop", forgot password before setup, Android 15+
   boot start. Kotlin untested on a phone until this is done.

1. **Device test (24–48 h, app closed):**
   - Check the boundaries Fajr→sunrise, Dhuhr→Asr, Maghrib→Isha and midnight.
   - Test once with battery unrestricted and exact alarm allowed, and once
     without.
   - Check widget marks while the app is closed, then open the app and check
     sync and kaza.
   - Strong alarm rollover: set a fixed-time strong alarm a few minutes ahead,
     let it ring, then check reminder diagnostics for next week's occurrence.
2. 2.3.12+4104 is built (2026-12-05). Next: the challenge dates (8 Dec)
   and the open list in "Where things stood (2026-12-05)". Bump the build
   number for every upload (next 4105).
2a. **Planned features (not started; read the plan before any work):**
   - Full Quran ("কুরআন ও দোয়া"): `docs/notes/claude_quran.md` (project
     doc `claude/claude_quran.md`). Reader, khatm planner, sunnah surahs,
     group khatm, translation/hifz. Needs the user's answers Q1-Q9 first.
   - Full daily routine + focus + screen time + strict mode + mentor
     sharing: `docs/notes/dynamic_routine_claude.md` (project doc
     `claude/dynamic_routine_claude.md`). Play policy: no
     AccessibilityService, no QUERY_ALL_PACKAGES, sharing is self-sharing
     only (stalkerware policy). Q1-Q3 answered; Phase 1 (1a-1c-2) done
     (sections 28-31); Phase 2 next when the user says (see "Start here").
3. Later: bring `wip/full-screen-reminder-20260920` and the Hafs font branch
   up to date with `main` (remove the demo duas first).
4. Known and accepted, don't "fix" without asking:
   - Kotlin `nextPrayerLabel()` picks any window type, while Dart picks fard
     only. Unreachable in practice.
   - A reminder that isn't opened for 8+ days stops (an Android limit; the
     day-7 warning is the chosen answer).
   - The unused `prayer_time_caches` table is kept to avoid a migration.
