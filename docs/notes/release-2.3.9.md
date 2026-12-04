# Release 2.3.9+4100 (production)

Last production build: 2.3.8+4099 (keyboard and screen time hotfix, 20%
staged rollout from 2026-12-01). Wait until 2.3.8 is at 100% before this
upload.

Ships (branch `fix/widget-no-location`, CLAUDE.md section 115):
- Prayer and routine widgets without a location: they now say "লোকেশন
  দিন" and a tap opens the prayer page's location setup, instead of an
  empty widget that only said "নামাজ খুলুন".
- Full-screen reminder clock: after the screen was off it showed the old
  minute until the next tick (customer Kafi, 2.3.7). `NowClockText` now also
  redraws on the minute tick, screen-on, unlock and clock changes.
- A core reminder row without its title key showed an English title ("Maghrib
  Prayer") and no countdown (Kafi). `reminderTitleKeyOf` falls back to the
  core reminder's own key by id. Test: `reminder_core_title_key_test.dart`.
- Saved duas: the group without a category says "অন্যান্য" in Bangla
  (was "Other").

## Checklist
1. Regenerate the parity fixture:
   `UPDATE_PRAYER_PARITY_FIXTURE=1 flutter test test/features/widgets/prayer_widget_parity_fixture_test.dart`.
2. `flutter analyze`, `flutter test`,
   `android: gradlew :app:testDebugUnitTest` green.
3. `docs/notes/release-smoke-test.md` (all of it), and: on a phone with no
   location (Settings, clear the app's data or a fresh install), the prayer
   widget (wide and narrow) and the routine widget say "লোকেশন দিন";
   tapping opens the prayer page with the location choice; after setting a
   city the widgets show prayer times within a few seconds.
4. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
5. Play: 20% staged rollout, 100% after a day without new crashes.
6. No AndroidManifest, Supabase or Play declaration change.

## Release notes
<bn-BD>
• লোকেশন দেওয়া না থাকলে নামাজ আর রুটিনের উইজেট এখন লোকেশন দিতে বলে
• ফুল স্ক্রিন রিমাইন্ডারের ঘড়ি স্ক্রিন জ্বললেই ঠিক সময় দেখায়
• মাগরিবসহ সব নামাজের ফুল স্ক্রিনে ওয়াক্ত শেষ হতে বাকি সময় দেখায়
• অ্যাপ গাইডে নতুন ডিজাইনের পুরো ভিডিও গাইড, প্রতিটা অংশ ঠিক জায়গা থেকে শুরু হয়
</bn-BD>
<en-US>
• Prayer and routine widgets now ask for your location when none is set
• The full-screen reminder clock shows the right time as soon as the screen turns on
• Every prayer's full screen shows the time left in the prayer
• The app guide links the new full video guide, each part starting at its own chapter
</en-US>
