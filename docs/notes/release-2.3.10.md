# Release 2.3.10+4101 (production)

Last production build: 2.3.9+4100 (20% staged rollout from 2026-12-02).
Wait until 2.3.9 is at 100% before this upload.

Ships (branch `fix/widget-no-location`, CLAUDE.md section 116):
- Core reminder pulled from the account kept the server id, so its full
  screen said "Dhuhr Prayer" with no countdown (customer Kafi on 2.3.9).
  `reminderTitleKeyOf` also finds the core key by target.
- Reminder titles follow the app language everywhere (list, sheets, full
  screen, notifications): `reminderTitleText` maps a stored English or
  Bangla app/preset name (and amal, dhikr, reading preset names) to the app
  language; a title the user typed stays.
- Muhasabah item ("Daily Reflection") named in Bangla on the routine page.
- Reading log sheet, location "Settings" button, battery settings note and
  the Dhikr widget's empty title in the app language.

## Checklist
1. `flutter analyze`, `flutter test`,
   `android: gradlew :app:testDebugUnitTest` green.
2. `docs/notes/release-smoke-test.md`, plus in Bangla mode: reminders page
   titles, a core prayer full screen (title + countdown), Settings -> phone
   settings -> battery button note.
3. AAB without `-Demo`: `flutter build appbundle --release --dart-define-from-file=.env.release`.
4. Play: 20% staged rollout, 100% after a day without new crashes.
5. No AndroidManifest, Supabase or Play declaration change.

## Release notes
<bn-BD>
• রিমাইন্ডার আর নোটিফিকেশনের নাম এখন সবখানে অ্যাপের ভাষায় দেখায়
• নতুন ফোনে অ্যাকাউন্ট থেকে আনা নামাজের রিমাইন্ডারেও ওয়াক্ত শেষ হতে বাকি সময় দেখায়
• আরও কয়েকটা জায়গায় ইংরেজি লেখা বাংলা করা হয়েছে
</bn-BD>
<en-US>
• Reminder and notification names now always follow the app language
• Prayer reminders restored from your account show the time left again
• A few more places now follow the app language
</en-US>
