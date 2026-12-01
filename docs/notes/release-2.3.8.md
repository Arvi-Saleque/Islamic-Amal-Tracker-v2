# Release 2.3.8+4099 (production)

Last production build: 2.3.7+4098 (released 2026-11-30). Hotfix: two users
reported on 2026-12-01 that the keyboard does not open in the app (dhikr add
and other text boxes), and one that the phone's total screen time is wrong.

Ships (branch `fix/keyboard-screen-time`, CLAUDE.md section 114):
- Keyboard (broken in 2.3.7): `NavBarInset` returned a bare child when the
  bottom padding was 0 and `Padding(MediaQuery(child))` otherwise. Opening
  the keyboard sets that padding to 0, so the sheet's content was built
  again, the text field lost its focus and the keyboard closed at once, in
  every bottom sheet with a text field. The tree now keeps one shape.
  Test: `test/shared/widgets/app_bottom_sheet_keyboard_test.dart`.
- Screen time total (Time tab, "ফোনে সময়") and daily limits: inside apps
  with many screens (Facebook, YouTube) Android resumes the new activity
  before it stops the old one, and the old stop ended the app's time.
  `ScreenTimeUsage.foregroundMs` now keeps the app's open activities
  (`UsageEventLite.className`) and ends its time only when the last one
  pauses, another app comes up or the screen goes off. Daily limits use the
  same count, so they now lock on time. Tests: `ScreenTimeUsageTest`.

## Checklist
1. `flutter analyze`, `flutter test`,
   `android: gradlew :app:testDebugUnitTest` green.
2. `docs/notes/release-smoke-test.md` (all of it), and: add a dhikr, add an amal, new goal, muhasabah: the keyboard
   opens and stays; with the 3-button bar the save buttons still sit above
   it. Time tab "ফোনে সময়" total close to Digital Wellbeing's screen time
   (launchers and this app are left out on purpose).
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest, Supabase or Play declaration change.

## Release notes
<bn-BD>
• কিছু লেখার ঘরে কিবোর্ড খুলছিল না, ঠিক করা হয়েছে
• ফোনে মোট সময় আর দৈনিক সীমা এখন ঠিকমতো গোনে
</bn-BD>
<en-US>
• Fixed the keyboard not opening in some text boxes
• Phone screen time and daily limits now count correctly
</en-US>
