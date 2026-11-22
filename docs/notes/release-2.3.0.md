# Release 2.3.0+2085 (production)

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
- After #193 (the build number went up to 2085, so the upload works
  whether or not 2084 reached Play):
  - PR F: sign-up confirmation can be sent again, password reset link
    works when it starts the app, confirm password, sign-out with a
    confirmation and no stray screens; Supabase 0070 (reminder tones sync).
  - PR G (#194): IndoPak script removed; Uthmani marks (খাড়া যবর/জের,
    উল্টা পেশ, Allah's lam) and easy-mode size buttons fixed.
  - PR H: Bangla digits everywhere in Bangla mode, নামাজ instead of
    সালাত, Bangla words for English ones, easy-mode locks, AAB language
    splits off (Bangla widgets on English phones).

## Checklist
1. Branch `release/2.3.0-b` from origin/main, version `2.3.0+2085`.
2. `flutter analyze`, `flutter test` green.
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`
   (needs `facebook.clientToken` in `android/local.properties`); upload
   certificate SHA-256 must be
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. No AndroidManifest change since 2.2.2. Gradle: only
   `bundle { language { enableSplit = false } }` (every language in the
   base APK; slightly larger download). No new Play declarations.
5. Supabase: 0070 (reminder tones) is live with its history row
   (2026-11-22). Migration 0069 (Duha) is live: `sync_routine_slot_valid`,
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
• জিকির "প্রতিবার": প্রতি নামাজের পর ৩৩, দিনের মোট নিজে হিসাব হয়
• নামাজ বাছলে শুধু সেই সময়ের আমল; নতুন সময় দুহা ও ঘুম
• ভাই/বোন অনুযায়ী নামাজের রিমাইন্ডার, নিজের বার্তা
• আরবি লেখা আরও নির্ভুল: খাড়া যবর, খাড়া জের, উল্টা পেশ
ঠিক করা হয়েছে:
• সাইন আপের ইমেইল আবার পাঠানো, পাসওয়ার্ড রিসেট, পাসওয়ার্ড নিশ্চিত করা
• সাইন আউটের আগে নিশ্চিতকরণ, রিমাইন্ডার সিঙ্ক
• বাংলা মোডে সব সংখ্যা ও লেখা বাংলায়, উইজেটেও
</bn-BD>

<en-US>
New:
• Dhikr per time: 33 after each prayer, the day total adds itself up
• Pick a prayer to see only its times; new Duha and sleep times
• Prayer reminders for brothers and sisters; your own message
• More accurate Arabic marks
Fixed:
• Resend the sign-up email, password reset, confirm password
• Confirmation before sign-out, reminder sync
• Bangla mode shows Bangla numbers and words, widgets too
</en-US>
