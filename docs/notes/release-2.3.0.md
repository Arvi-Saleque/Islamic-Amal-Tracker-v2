# Release 2.3.0+2084 (production)

Last production build: 2.2.2+2083 (2026-11-18). Ships #183-#190 and the
release branch's own fixes:
- #183 authentic presets, reminders by brother / sister (sections 88-92),
  own message on reminders, Tahajjud in the last third, Duha, sleep time.
- #184 one Bangla spelling. #185 Tahajjud preset, sisters' template,
  onboarding = the template set, cleanup.
- #186 phone-test fixes (PR A): hub presets, one amal one item, big Arabic
  view, template sleep and Bangla names, "দোয়া" spelling.
- #187 preset picks on Amal / Dhikr / Reading, settings row, own times
  folded (PR B).
- #188 Arabic samples from the dua book, only the picked prayer's times,
  time chips, amal under every time (PR C).
- #189 dhikr count per time "প্রতিবার" (PR D); existing dhikr are moved to
  it on app start.
- #190 onboarding finish step by time, dua card "রুটিনে আছে" (PR E).
- Release branch: template names in the app language, no stray ayah-end
  sign in the Arabic preview, default Bangla, app-made names follow the
  language (English-mode screenshots).

## Checklist
1. Branch `release/2.3.0` from origin/main, version `2.3.0+2084`.
2. `flutter analyze`, `flutter test` green.
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`
   (needs `facebook.clientToken` in `android/local.properties`); upload
   certificate SHA-256 must be
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest or Gradle change since 2.2.2 (only
   `values-bn/strings.xml`): no new Play declarations.
5. Supabase: migration 0069 (Duha) is live: `sync_routine_slot_valid`,
   `plan_blocks_builtin_key_check` and `sync_push_planner_v1` accept "duha"
   (checked in the SQL Editor on 2026-11-21). Its row in
   `supabase_migrations.schema_migrations` is missing; a later
   `db push` would run 0069 again, which is a no-op.
6. Play Console: production, release notes below.
7. After the rollout: dhikr in routine times now show the day total of
   their times (33 in five times = 165); tell users who ask.

## Release notes (Play, under 500 characters each)

<bn-BD>
নতুন:
• জিকির "প্রতিবার": যেমন সুবহানাল্লাহ প্রতি নামাজের পর ৩৩, দিনের মোট নিজে হিসাব হয়
• নামাজ বাছলে শুধু সেই সময়ের আমল, নিচে প্রতিটা সময়ের চিপ
• এক আমল তার প্রতিটা সময়ে দেখায়, যেমন আয়াতুল কুরসি পাঁচ ওয়াক্তে
• নতুন সময় দুহা, নিজের ঘুমের সময়
• প্রিসেটে যা আছে তা দেখায়, শুধু বাকিগুলো যোগ হয়
• ভাই/বোন অনুযায়ী নামাজের রিমাইন্ডার, যেকোনো রিমাইন্ডারে নিজের বার্তা
ঠিক করা হয়েছে:
• আরবির খাড়া যবর ও উল্টা পেশ; ইংরেজিতে প্রিসেটের নাম ইংরেজি; অ্যাপ শুরুতে বাংলায়
</bn-BD>

<en-US>
New:
• Dhikr per time: e.g. SubhanAllah 33 after each prayer, the day total adds itself up
• Pick a prayer to see only its times, a chip for each time
• An amal shows in every time it is in, e.g. Ayatul Kursi after all five prayers
• New Duha time and your own sleep time
• Presets show what you already have and add only the rest
• Prayer reminders for brothers and sisters; your own reminder message
Fixed:
• Arabic marks; preset names follow the app language; Bangla by default
</en-US>
