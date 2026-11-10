# Release 2.1.0+64 (production)

Last build on Play: 2.0.5+55. Everything merged since then ships, except
mentor sharing (`FeatureFlags.mentor = false`, next release).

## Checklist
1. W2 PR merged; branch `release/2.1.0` from origin/main.
2. `flutter test`, `flutter analyze`, Kotlin `testDebugUnitTest` green.
3. AAB: `flutter build appbundle --release --dart-define-from-file=.env.release`;
   upload certificate SHA-256 must be
   `8E:93:3C:F3:46:96:1D:B9:7C:AB:60:8F:F9:DA:C7:B5:8E:80:53:C4:7C:E3:68:8F:E3:EC:F2:E5:A4:84:8A:69`.
4. Quick phone check (release APK): no মেন্টর in Settings or on the Time
   tab; locks show only সহজ / মাঝারি.
5. Play Console, internal testing first; update the phone that runs the
   Play build (2.0.5+55) from Play: the upgrade test (data, prayer logs,
   reminders, widgets, sign-in and sync).
6. Play Console declarations for permissions new since +55:
   `FOREGROUND_SERVICE_SPECIAL_USE` (strict lock service; foreground
   service declaration with a short video), `PACKAGE_USAGE_STATS` (screen
   time), `SYSTEM_ALERT_WINDOW` (lock screen over apps),
   `ACCESS_NOTIFICATION_POLICY` (sleep lock Do Not Disturb). Review the
   Data safety form for the new synced data (day planner, goals, weekly
   reviews, focus sessions).
   (2026-11-10: the user skipped the Play upgrade test and went straight
   to production; schema migration tests cover the upgrade.)
7. Production with a staged rollout (e.g. 20%, then 100%).
   (Sent on 2026-11-10 as a full 100% rollout, the user's choice.)
8. Supabase: nothing to apply; 0058-0068 are live. Old builds keep working.

## Release notes (Play, under 500 characters each)

<bn-BD>
নতুন:
• রুটিন: সারাদিনের সময়, নামাজ, আমল আর যিকির এক জায়গায়
• লক্ষ্য ও কাজ, সাপ্তাহিক রিভিউ
• ফোকাস টাইমার আর সময়ের হিসাব
• স্ক্রিন টাইম, নামাজ, ফোকাস ও ঘুমের লক, দৈনিক সীমা
• নতুন "আজকের রুটিন" আর নামাজের widget
• নামাজে "ছাড়" (মাসিক বা অসুস্থতা)
• কুরআনের দোয়ায় নির্ভুল আরবি লেখা
রিমাইন্ডার, সিঙ্ক আর widget-এর অনেক ভুল ঠিক করা হয়েছে।
</bn-BD>

<en-US>
New:
• Routine: your day's times, prayers, amal and dhikr in one place
• Goals and tasks, weekly review
• Focus timer and time tracking
• Screen time, salah, focus and sleep locks, daily limits
• New "Today's routine" and prayer widgets
• Excused prayers (menses or illness)
• Authentic Arabic text for Quranic duas
Many fixes to reminders, sync and widgets.
</en-US>
