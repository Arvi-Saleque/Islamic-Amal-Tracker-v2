# Meta app events (install-ad measurement) — report, 2026-11-17

Branch: `feat/meta-app-events` (stacked on `feat/dhikr-reset-undo`). Version 2.2.1+2082.
Status: code written and built (see "What was run"). Nothing is published; the owner uploads
to Play.

## Owner decisions (2026-11-17)
- One release with the dhikr-reset undo.
- `first_prayer_logged` only for new installs: an install that already had prayer marks when
  this version first ran never sends it.
- "A prayer marked" = any prayed mark: fard (prayed or kaza), Jumu'ah, sunnah, witr; from the
  app or a widget. Missed, excused and the app's own automatic marks don't count.
- iOS: not started (Info.plist has the App ID with auto-init, auto-log and advertiser-ID off;
  Dart never calls the SDK on iOS). The app is not on the App Store yet.

## Package and SDK
- `facebook_app_events: ^0.34.0` (latest stable on pub.dev, 2026-11-17; needs Flutter
  >= 3.41.0, the project uses 3.41.1). It depends on `com.facebook.android:facebook-android-sdk:[19.0,20.0)`;
  the latest 19.x is 19.0.1. `facebook-core` 19.0.1 depends on
  `com.android.installreferrer:installreferrer:2.2` (Play Install Referrer), so install
  attribution works without extra dependencies.
- iOS side of the plugin: FBSDKCoreKit ~> 19.0, iOS 15.0 (the project is already 15.0). The
  plugin's 0.34.0 notes say Xcode 26.4 or newer is needed for iOS builds (risk for the iPhone
  test build, see Risks).

## What is sent, and when
| Event | Sent by | When | Parameters |
|---|---|---|---|
| install / `fb_mobile_activate_app` | the SDK (automatic logging on) | app opens | none from us; the SDK adds the advertising ID and basic device info |
| `first_prayer_logged` | the app | once per install, first prayed mark | none |

Never sent: prayer details, dhikr counts, names, emails, phone numbers, Supabase ids, notes or
any free text. The SDK 19 extras are switched off in the manifest (screen titles / link URLs
with events, sampled screen layouts).

## Code
- `lib/src/core/analytics/meta_app_events.dart`: `AdEventsSink` (fakeable), `MetaAdEventsSink`
  (Android only, every call in try/catch, debug logging in debug builds), `FirstPrayerEvent`
  (SharedPreferences flags `meta.first_prayer_logged`, `meta.first_prayer_baseline_checked`).
- `lib/src/app/meta_app_events_startup.dart`: start-up check (watched in `amal_tracker_app.dart`).
- `PrayerRepository`: `onPrayedMark` callback (fard prayed/kaza, Jumu'ah prayed or Dhuhr
  instead, sunnah/witr prayed), `hasAnyPrayedMark()`; never fails a save.
- Test: `test/core/analytics/first_prayer_event_test.dart`.
- In-app privacy text (Settings → অ্যাপ পরিচিতি → privacy overview, `aboutPrivacyOverviewBody`,
  bn + en) has a Meta paragraph like the policy addition below.

## Android manifest and Gradle
- `<application>` meta-data: `com.facebook.sdk.ApplicationId` (@string/facebook_app_id),
  `com.facebook.sdk.ClientToken` (@string/facebook_client_token), `AutoInitEnabled` true,
  `AutoLogAppEventsEnabled` true, `AdvertiserIDCollectionEnabled` true,
  `AutoLogMetaDataEnabled` false, `LogProductImprovementEnabled` false (key name from the SDK
  19.0.0 changelog; not confirmed in source, harmless if unknown — also turn the matching
  Events Manager switches off, see owner steps).
- Permissions: `com.google.android.gms.permission.AD_ID` comes from the SDK's own manifest
  (since SDK 13.0.0) and is merged; the app does not add it. Removed with
  `tools:node="remove"`: `ACCESS_ADSERVICES_CUSTOM_AUDIENCE`, `ACCESS_ADSERVICES_TOPICS`
  (ad targeting, not needed for install measurement). `ACCESS_ADSERVICES_ATTRIBUTION` and
  `ACCESS_ADSERVICES_AD_ID` stay. INTERNET was already declared.
- `android/app/build.gradle.kts`: App ID hardcoded (public); client token read from
  `android/local.properties` (`facebook.clientToken=...`, git-ignored in both `.gitignore`
  files) into `resValue("string", "facebook_client_token", ...)`. A release build without it
  stops with a clear message. Debug builds without it build, and the SDK just doesn't start
  (all calls are guarded).

## What was run (owner's laptop, 2026-11-17)
- `flutter pub get`: facebook_app_events 0.34.0 resolved.
- `flutter analyze lib test`: no new errors or warnings in the changed files.
- `flutter test`: full suite 1707 run, 1 failure (the dhikr-undo widget test tapped the
  snackbar while it was still sliding in; fixed with a short pump); then the dhikr-undo and
  analytics tests: 9/9 pass. The full suite was not re-run after that one-line test fix.
- Release AAB without a token: the first try failed on a Gradle script error in the new check
  (`isEmpty` vs `isEmpty()`), fixed. The owner had already added the token by then, so **the
  clean "token missing" failure was not verified on a real build**.
- Release AAB with the token: built (`app-release.aab`, 70.7 MB); upload certificate
  SHA-256 matches `8E:93:...:8A:69`.
- Release APK installed on the owner's phone (an existing install, so `first_prayer_logged`
  is not expected there). logcat showed one SDK line,
  `com.facebook.appevents.gps.ara.GpsAraTriggersManager: OUTCOME_RECEIVER_TRIGGER_FAILURE`
  (Privacy Sandbox attribution not available on the phone; ordinary app events don't depend
  on it). The pid was not matched to the app, and release builds have SDK debug logging off,
  so **activate_app / first_prayer_logged were not seen in logcat**: check Events Manager.
- No emulator / fresh device used.

## Owner texts

### Privacy policy addition
**বাংলা:** আমাদের বিজ্ঞাপন দেখে কতজন অ্যাপ ইনস্টল করেছেন আর খুলেছেন, তা মাপতে অ্যাপে Meta
(Facebook)-এর SDK আছে। এর মাধ্যমে Meta পায়: আপনার ফোনের বিজ্ঞাপন ID (Advertising ID), অ্যাপ
ইনস্টল ও খোলার ঘটনা, প্রথমবার নামাজ চিহ্ন দেওয়ার একটা ঘটনা ("first prayer logged"), আর ফোনের
সাধারণ তথ্য (মডেল, Android সংস্করণ, ভাষা ইত্যাদি)। আপনার নামাজ, যিকির, নোট, নাম, ইমেইল বা অন্য
কোনো ব্যক্তিগত তথ্য পাঠানো হয় না। বিজ্ঞাপন ID মুছতে বা বন্ধ করতে: ফোনের Settings → Google →
Ads (বা Privacy → Ads) → "Delete advertising ID" / "Reset advertising ID"।

**English:** The app uses the Meta (Facebook) SDK to measure whether our ads led to installs
and app opens. Meta receives your device's advertising ID, app install and open events, one
"first prayer logged" event, and basic device information (such as model, Android version and
language). No prayer details, dhikr counts, notes, names, emails or other personal content are
shared. To reset or delete your advertising ID: phone Settings → Google → Ads (or Privacy →
Ads) → "Delete advertising ID" / "Reset advertising ID".

### Play Console Data safety (based on what the SDK collects per Meta's App Events and
Android SDK docs; Meta's own Play data-safety page could not be retrieved, so check it in the
Meta docs before submitting)
- **Device or other IDs** — collected and shared (with Meta). Purposes: Advertising or
  marketing, Analytics. Not optional (the SDK sends it when the user hasn't deleted their
  advertising ID).
- **App activity → App interactions** (install, app open, first prayer logged) — collected and
  shared. Purposes: Analytics, Advertising or marketing.
- **Diagnostics / App info and performance** — not collected by our setup (crash logging is
  not part of App Events).
- Data is encrypted in transit: Yes (HTTPS).
- Users can request deletion: Meta handles its data; users can delete/reset the advertising ID
  on the phone. Our own cloud data already has the existing deletion answer.
- Keep the existing answers for the app's own data (account email, synced records).

### Play Console Advertising ID declaration
"Does your app use advertising ID?" → **Yes**. Purposes: **Analytics** and
**Advertising or marketing** (ad attribution / measuring install campaigns).

### Meta App Dashboard / Events Manager
1. Events Manager → the app's data source → Settings: "Log in-app events automatically" ON.
   Turn OFF "Automatically include more app event details" and "Automatically send more app
   information" (the SDK 19 extras; the manifest also turns them off).
2. Check events: Events Manager → the app → Test events, or App Ads Helper → Test App Events;
   then Overview after a few hours. Debug builds also show the SDK's logs in logcat.

## Owner steps (in order)
1. Token: Meta App Dashboard → App settings → Advanced → Security → Client token. Put
   `facebook.clientToken=<token>` as a new line in `android/local.properties` (never in chat,
   never in git).
2. Build: run the test/build commands Claude gives (AAB 2.2.1+2082).
3. Play Console: Data safety + Advertising ID declaration (above); add the privacy-policy text.
4. Upload to **internal testing** first; install from Play; open the app; mark a prayer.
5. Events Manager: see the install/app open and `first_prayer_logged` (Test events / Overview).
6. Production release.

## Risks / open questions
- No consent screen or settings switch (by the brief). Possible follow-up: a "share ad
  measurement" switch in Settings → privacy that calls `setAutoLogAppEventsEnabled(false)` /
  `setAdvertiserIdCollectionEnabled(false)`.
- iOS: plugin needs Xcode 26.4+; the partner's iPhone build may need a newer Xcode. If iOS is
  ever turned on: client token in Info.plist, ATT prompt, App Store privacy labels.
- `LogProductImprovementEnabled` key name is from the changelog, not the source.
- Data safety answers should be checked against Meta's Play data-safety page.
