# Release 2.2.2+2083 (production)

Last production build: 2.2.1+2082 (2026-11-17). Ships #172-#175:
- #172 item metadata kept across sync (dua links, per-time dhikr targets,
  routine order) + one-time repair from the server.
- #173 routine review fixes #1-#11, several routine times per dua, routine
  day starts at Fajr, no undo bar on the widgets.
- #174 routine habits (অভ্যাস) and the self-review filter.
- #175 Dhikr page counter in a routine time: that time's own count and
  target, reset takes only that time.

## Checklist
1. Branch `release/2.2.2` from origin/main, version `2.2.2+2083`.
2. `flutter analyze`, `flutter test --concurrency=2` and
   `android/gradlew :app:testDebugUnitTest` green (Kotlin widget files
   changed in #173).
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`
   (needs `facebook.clientToken` in `android/local.properties`); upload
   certificate SHA-256 must be
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest or Gradle change since 2.2.1: no new Play
   declarations. Supabase: nothing to apply (the push function already
   stores `metadata_json`, checked 2026-11-18).
5. Play Console: production, release notes below.
6. After the rollout, answer the Play reviews about lost custom amals and
   wrong targets: fixed in this update; per-time dhikr targets lost on
   older builds must be set once more (they never reached the server).

## Release notes (Play, under 500 characters each)

<bn-BD>
নতুন:
• রুটিনে "অভ্যাস": হাঁটা, ব্যায়ামের মতো দৈনন্দিন কাজ, শুধু রুটিনে দেখাবে
• একটা দোয়া রুটিনের একাধিক সময়ে রাখা যায়
• রুটিনের দিন ফজর থেকে শুরু: গভীর রাতের টিক আগের দিনের হিসাবে
• যিকির পাতায় প্রতি সময়ের আলাদা গণনা ও লক্ষ্য
ঠিক করা হয়েছে:
• Sync-এর পর যিকিরের সময়ভিত্তিক লক্ষ্য, দোয়ার তথ্য ও রুটিনের ক্রম আর হারাবে না
• উইজেটের + বাটন সাথে সাথে কাজ করে
</bn-BD>

<en-US>
New:
• Routine habits: everyday things like a walk or exercise, shown only in the routine
• A dua can sit in several routine times
• The routine day starts at Fajr: late-night ticks count for the day before
• Dhikr page: each routine time has its own count and target
Fixed:
• Per-time dhikr targets, dua details and routine order no longer get lost after a sync
• The widget's + button works right away
</en-US>
