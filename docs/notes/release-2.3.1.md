# Release 2.3.1+4091 (production)

Last production build: 2.3.0+2085. Versioncode jumps to 4091: test builds
on the phone used 4085-4090 (4090 was a draft AAB, never sent for review).

Ships:
- #199 Hijri by location (Umm al-Qura, -1 day for South Asia, ±2 days in
  Settings, new day at Maghrib, widgets in sync); dhikr "+" counts into the
  routine time running now and stops with a message when the time is full;
  Durood/Istighfar reminder targets = reminders × count, only for reminders
  that could ring since install or turn-on; reminders and native screens in
  the app language; new dhikr form order ("3 times × 20 = 60 a day").
- App links (this PR): the web guide
  (effytechbd.com/projects/islamic-amal-tracker/guide, Bangla or English by
  the app language) in Settings → Help, on top of the App guide and FAQ
  pages, and a one-time Home card (new key `home_web_guide_card_dismissed`);
  Contact page lists WhatsApp, Facebook page (new:
  facebook.com/islamicamaltracker), Instagram (new), Facebook group, email;
  About has the website and the full privacy policy. All links live in
  `lib/src/core/utils/app_links.dart`.
- Night times: a "+" without a picked time after midnight, while last
  night's Tahajjud (or a late "Before sleep") runs, counts on yesterday's
  log like the routine does, with "গতরাতের তাহাজ্জুদ-এ গোনা হলো".
- Showcase tours: texts and steps brought up to date (see the tour review).

## Checklist
1. `flutter gen-l10n`, `flutter analyze`, `flutter test`,
   `android: gradlew :app:testDebugUnitTest` green.
2. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
3. No AndroidManifest, Supabase or Play declaration change.
4. Play Console: discard the 4090 draft, upload 4091, release notes below.

## Release notes
<bn-BD>
• হিজরি তারিখ এখন আপনার এলাকা অনুযায়ী, মাগরিব থেকে নতুন দিন; সেটিংসে ±২ দিন ঠিক করা যায়
• জিকির এখন রুটিনের চলতি সময়ে গোনা হয়; সময়ের সংখ্যা পূর্ণ হলে জানিয়ে দেয়
• দরুদ/ইস্তিগফার রিমাইন্ডারের লক্ষ্য এখন যতবার রিমাইন্ডার আসবে সেই অনুযায়ী
• রিমাইন্ডার ও নোটিফিকেশন পুরো বাংলায়, বাংলা সংখ্যা ও সময়সহ
• ছবিসহ পুরো ব্যবহারের নিয়ম এখন অ্যাপ থেকেই খোলা যায়; নতুন ফেসবুক পেজ ও ইনস্টাগ্রাম
</bn-BD>
<en-US>
• Hijri date now follows your location and starts at Maghrib; adjust it by ±2 days in Settings
• Dhikr now counts into the routine time running now and tells you when a time is full
• Durood/Istighfar reminder targets now match the reminders you actually get
• Reminders and notifications fully in Bangla, with Bangla digits and times
• The full illustrated guide now opens from the app; new Facebook page and Instagram
</en-US>
