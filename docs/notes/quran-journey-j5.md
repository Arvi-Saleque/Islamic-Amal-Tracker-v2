# Daily Quran Journey, J5: the real screens

Branch `feat/quran-journey-j5-ui`, on top of J4 (`feat/quran-journey-j4-reminders`).
Plan: `docs/notes/quran-daily-journey.md` section 11 (screens প১-প৯).
Not tried on a phone yet. Build for testing: 2.3.23+**4121** with
`QURAN_DEV_TOOLS=true` (the reminders still run only in such builds, like J4).

## What is built

- **Quran page card** (`journey_home_card.dart`, প১), at the top of the Quran
  tab. Its look follows the day: no journey ("A few minutes a day" + Start),
  today not started, half way (ring + minutes left), done (green ring,
  "Alhamdulillah", "tomorrow from …"), on a break, and an interrupted session
  (keep the time / go on). Buttons: read (or continue) and listen. A tap
  opens the journey page. The streak shows as a small pill.
- **Setup** (`journey_setup_screen.dart`, প২), four steps with dots and Skip:
  what (whole Quran from the last read place or from Al-Fatihah, a surah, a
  juz), minutes (2/3/5/10 or 1-30 on a slider, with "≈ ayahs" and the finish
  estimate), how (four modes, listen-along marked "Suggested"), and when to
  remind (after Fajr +15, after Maghrib, after Isha, a set time, none; the
  second reminder after Isha) with a one-line summary. "Start today" opens
  the session; "Later" only saves. Skip lands on: whole Quran from the last
  read place, 3 minutes, listen-along, after Fajr.
- **Session** (`journey_session_screen.dart`, প৩): one ayah at a time in the
  reader's own font, size and spacing, with the ayah star; swipe up (or the
  button) for the next ayah, down for the previous; the minutes ring and a
  running clock at the top; the meaning on or off; "Still reading?" and the
  "time's up, finish this ayah" banners; listen modes follow the recitation
  on the shared player with a play/pause button. Wrapped in
  `JourneyActivityObserver` (app in the background or the screen off stops
  the clock). Back or X ends the session and keeps the time.
- **Session end** (প৪): ring, "Alhamdulillah", today's minutes, the ayahs of
  this session, the streak, this week's seven squares, where tomorrow starts,
  "+2 more minutes" and Done.
- **Journey page** (`journey_screen.dart`, প৮ + প৯): the card, streak / total
  time / ayahs, the path (scope, % done, where now, finish estimate), the last
  30 days (done, some, break, nothing), and settings: minutes, mode, the
  reminder (when, which days, silent / gentle / strong, the second one after
  Isha), take a break, delete the journey (asks first).
- A reminder tap now opens today's session (the listen button starts it
  listening) instead of the developer page.
- `journey_stats.dart`: `journeyStreak` (break days don't break or add; open
  today doesn't break), `journeyRecentDays`, `journeyTotalSeconds`,
  `journeyRangeProgress`.
- `JourneyAudio` gained `playing` and `togglePlay()` for the session's button.
- Texts live in `journey_texts.dart` (Bangla and English) until the owner has
  seen them; then they move to the ARB files.
- Theme tokens only (`quranAccent`, `quranSoft`, `quranInk`, card, border,
  success). The developer page stays behind `QURAN_DEV_TOOLS`.

## Decisions taken as the recommended defaults (owner can change any)

1. Sign-out keeps the journey (it is local and tied to the account id; a
   different account on the phone doesn't see it).
2. The lock-screen reader stays native (J0, tested on the OnePlus).
3. A "strong" reminder is a loud alarm-sound notification, not a full screen.
   The full-screen reader from J0 stays a separate switch.
4. No cloud sync yet; it comes after the screens settle (needs a table and a
   migration, owner's consent).

## Phone test (4121)

1. Quran tab: the journey card is on top. Tap "Start", Skip, "Later": the
   card now says "Today's 3 min" and where it starts.
2. Set up again from the card's page (delete first) without Skip: pick a
   surah, 5 minutes, "Read", a set time. The summary line matches.
3. Card "Start": one ayah big; swipe up and down; the clock runs; turn the
   screen off for 30 s and back: the clock didn't count it.
4. Read until the time is up: the banner shows; "Stop here" shows the end
   screen with ayahs, streak and "tomorrow from …". The card turns green.
5. Card "Listen": recitation starts, the text follows it, pause/play works;
   at the target the recitation stops at an ayah's end and the banner shows.
6. Journey page: streak, total, path %, 30 days, change minutes / mode /
   reminder, take a break (card shows the break), delete.
7. A reminder (set one 2 minutes ahead): tapping it opens today's session.
8. Light and dark theme, Bangla and English, large text: nothing cut off.
