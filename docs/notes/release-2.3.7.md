# Release 2.3.7+4098 (production)

Last production build: 2.3.6+4097. From one customer report (Galaxy A30,
Android 11, 3-button navigation, dark theme, jamaat split on).

Ships (branch `fix/customer-feedback-2.3.7`, CLAUDE.md section 113):
- Widget takbir-e-ula / masbuq taps reached the app's queue but were dropped
  without a word: `WidgetActionSyncService` knew only `fard_jamaah`,
  `fard_awal`, `fard_late`. Every brother with the jamaat split on lost his
  widget fard marks since the split came (section 78).
- Widget chips (routine widget, prayer widget buttons and day row) were
  white with white text in the dark theme before Android 12 (no tint
  there): a dark chip drawable for the dark theme.
- Bottom sheets: the app draws edge to edge, so with the 3-button
  navigation bar a sheet's last rows and its save/start button sat behind
  the bar (focus start, focus log, new goal, new task, ...). Every sheet now
  opens through `showAppBottomSheet`, which keeps the content above the bar.
- Full-screen reminders (gentle/silent full screen, Durood/Istighfar): the
  big time is the time now and keeps ticking; the reminder's own time shows
  under it once they differ.

## Checklist
1. `flutter analyze`, `flutter test`,
   `android: gradlew :app:testDebugUnitTest` green.
2. Phone check (a phone with 3-button navigation if possible): focus start
   sheet shows its start button; new goal shows save; routine widget in the
   dark theme; a widget takbir-e-ula tap shows on the prayer page; a
   full-screen reminder preview shows the time now.
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest, Supabase or Play declaration change.

## Release notes
<bn-BD>
• উইজেট থেকে তাকবীরে উলা / মাসবুক চিহ্ন এখন অ্যাপে ঠিকমতো যায়
• ডার্ক মোডে উইজেটের বোতামের লেখা এখন দেখা যায়
• নিচের বোতামসহ সব শিট এখন পুরো দেখা যায়, নেভিগেশন বারের পেছনে কাটা পড়ে না
• ফুল-স্ক্রিন রিমাইন্ডারে এখন বর্তমান সময় দেখায়
</bn-BD>
<en-US>
• Takbir-e-ula / masbuq marks from the widgets now reach the app
• Widget buttons are readable in the dark theme
• Sheets show in full, their buttons no longer hide behind the navigation bar
• Full-screen reminders now show the current time
</en-US>
