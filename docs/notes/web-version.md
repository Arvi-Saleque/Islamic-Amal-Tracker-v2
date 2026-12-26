# Amal Tracker in the browser (Flutter web)

The owner's request (2026-12-26): the whole app in the browser, "A to Z the
same" as on the phone (UI/UX, tracking, leaderboard, amal challenge, stats,
sync). Reminders, alarms, the locks (salah, focus, sleep, daily limits),
screen time and home screen widgets are left out on purpose. The Play app
must behave exactly as before. Research report (Bangla):
https://claude.ai/artifact/DurvMiMqzdTY8iBKbL7RnZ

## How it is built

- **One code base.** `isWebApp` / `hasDeviceReminders`
  (`lib/src/core/platform/app_platform.dart`) are the switches; both are
  constant on the phone (`kIsWeb` is false), so nothing changes there.
- **Database.** `lib/src/core/database/connection/` picks the opener by
  platform: the phone keeps its SQLite file (`connection_native.dart`, the
  old code), the browser runs SQLite as WebAssembly behind drift's worker
  (`connection_web.dart`): `web/sqlite3.wasm` (from the sqlite3.dart
  release `sqlite3-3.3.1`, the version in pubspec.lock) and
  `web/drift_worker.js` (compiled from `tool/web/drift_worker.dart`). After
  a drift or sqlite3 upgrade, replace both:
  `dart compile js -O4 -o web/drift_worker.js tool/web/drift_worker.dart`
  and the matching `sqlite3.wasm` release file. Data stays in the browser
  (OPFS or IndexedDB, drift chooses) and syncs with Supabase as on the phone.
- **dart:io.** dart2js compiles `dart:io`, but its calls throw in the
  browser, so every `Platform.isAndroid` / file use is behind `kIsWeb`. The
  sync device id is in local storage there
  (`sync_device_id_local_store.dart`).
- **Start-up.** `amal_tracker_app.dart` starts none of the reminder, alarm,
  widget, lock, Meta or notification jobs in the browser; the missed-days
  back-fill, stats, friends, usage report and the challenge reporter run as
  on the phone. `main.dart` sets the local time zone in the browser (the
  reminder service does it on the phone).
- **Hidden in the browser:** the Reminders page (`/reminders` redirects to
  Today), the reminders quick action and the Durood & Istighfar reminder
  card/row, Settings' reminder row (locks, widgets, phone settings and strict
  alarm were Android-only already), every "Reminder" menu entry and bell
  (amal, dhikr, reading, dua card and sheet, routine items and times, own
  time editor), the routine nudge switch and its tour step, the reminder
  steps of the amal/dhikr/reading tours, and the guide's reminder, lock and
  widget parts.
- **Google sign-in.** The google_sign_in plugin gives no ID token in the
  browser, so the web build uses Supabase's OAuth redirect
  (`signInWithOAuth`, `web_auth_redirect.dart`). The page leaves for Google
  and comes back with the session; a flag in local storage makes that start
  behave like a fresh sign-in (cloud backup restored first). Password reset
  links come back to the web page too. **Owner's step:** every web address
  the app is opened from must be in Supabase → Authentication → URL
  Configuration → Redirect URLs (e.g. `http://localhost:5000/**` for local
  tests, and the hosting address later); otherwise Supabase sends the user
  to the Site URL.
- **Location.** GPS works through the browser (geolocator_web). Reverse
  geocoding has no web side, so the name is the nearest town of the app's
  Bangladesh list (`nearestBangladeshCityName`, within 40 km); picking a
  district/town by hand works as on the phone.
- **Phone-sized on wide screens.** `WebPhoneFrame`
  (`lib/src/app/web_phone_frame.dart`) keeps the app 480 px wide in the
  middle of a computer screen, with that width in MediaQuery, so every page,
  sheet and dialog looks like the phone.
- **Fonts.** Flutter web downloads every manifest font before the first
  frame (5.8 MB here). `tool/web/slim_web_build.dart`, run after each web
  build, keeps Hind Siliguri, Mehdi Ekushey, Noorehuda, Noto Naskh Arabic
  and Hafs in the manifest (about 2.6 MB), moves Scheherazade and the two
  Amiri fonts out (loaded on first use by `web_lazy_fonts.dart`, from
  `QuranArabicText`), and deletes the old Bangla display fonts no code uses.
  The phone app's fonts are not touched.
- **PWA.** `web/manifest.json`, icons from the Android launcher artwork,
  a splash in `web/index.html` until Flutter's first frame. Chrome and Edge
  offer "Install app"; on iPhone, Share → Add to Home Screen.

## Build and run

```
flutter run -d chrome --web-port 5000 --dart-define-from-file=.env.release
flutter build web --release --dart-define-from-file=.env.release
dart run tool/web/slim_web_build.dart
```

`build/web` is the whole site (static files). Hosting is not decided yet
(the report suggests Cloudflare Pages, free). The app uses `#/` routes, so
the host needs no rewrite rule.

## Not in the browser (by the owner's choice)

Reminders and alarms, Durood/Istighfar reminders, routine nudges and the
running routine notification, the weekly review notification, salah / focus
/ sleep locks, daily limits, screen time, strict alarm, home screen widgets,
the phone reliability page, the in-app Play update, Meta install events.

## Known limits

- Not run in a browser by Claude (no browser in its sandbox): the first
  run on the owner's PC is the first real test.
- The browser keeps the data per browser and per site address; signing in
  brings the account's data back.
- The focus timer runs while the tab is open (no notification).
