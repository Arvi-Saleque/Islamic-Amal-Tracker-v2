# Islamic Amal Tracker v2: পুরো কাজের লগ (Claude, অক্টোবর ২০২৬)

শেষ হালনাগাদ: ১৯ অক্টোবর ২০২৬ (গভীর রাত, laptop) · `main` = `1cff1df` (PR #65) · version `2.0.4+42` (AAB এখনো build হয়নি)

এই file-এ একসাথে আছে: কী research করা হয়েছে, কোথায় কোন সমস্যা পাওয়া গেছে, কোন test fail করছিল, কী fix হয়েছে আর কী বাকি। ছোট সারাংশ আর কাজের নিয়ম আছে root-এর `CLAUDE.md`-এ। প্রথম audit আর fix-এর বিস্তারিত (line number সহ) আছে claude.ai project-এর `prayer-time-audit.md` আর `prayer-time-fix-report.md`-এ।

---

## ১. সময়রেখা

| তারিখ | কাজ | কোথায় |
|---|---|---|
| ১৪ অক্টো | নামাজের সময়ের পুরো audit (online source সহ) | `wip` branch (`edafd57`) |
| ১৪ অক্টো | Fix ১ম দফা: offline engine, ইহতিয়াত, ফিকহের সীমা, ইশা-শেষ reminder, অনেক দিন না খোলা | `wip` |
| ১৪ অক্টো | Fix ২য় দফা: ৬টা ছোট fix আর dead code সরানো | `wip` |
| ১৪ অক্টো | Fix ৩য় দফা: না-খোলা দিনের কাযা backfill | `wip` |
| ১৪ অক্টো | Fix ৪র্থ দফা: widget নিজেই হিসাব করে (option B, adhan-java) | `wip` (PR #38) |
| ১৪–১৫ অক্টো | Prayer-এর কাজ `main`-এ port করে v2.0.3+39 release | PR #40 |
| ১৫ অক্টো | App বন্ধ থাকলে widget আপডেট হতো না, সেটা fix + অনুমতির sheet (v2.0.4+40) | PR #41, #42 |
| ১৮ অক্টো | Repo cleanup, version 2.0.4+41, GitHub-এর পুরোনো ১৭টা branch মোছা | PR #43 |
| ১৮ অক্টো | অন্য AI-এর review যাচাই, ৩০ সেকেন্ডের gap fix | PR #45 |
| ১৯ অক্টো | Laptop-এ নেওয়ার জন্য `CLAUDE.md` আর এই log | `chore/claude-context` |
| ১৯ অক্টো | Laptop setup ও পুরো যাচাই, Dart retry fix, font path fix, timezone-এর বিশ্লেষণ | PR #46, #47, #48 |

---

## ২. কী research করা হয়েছে (source আর ফল)

**হিসাব-পদ্ধতি আর library**
- **AlAdhan calculation methods আর `/v1/methods` API:** Karachi 18°/18°, MWL 18°/17°, Gulf Fajr 19.5° ও ইশা মাগরিবের ৯০ মিনিট পরে, Dubai 18.2°/18.2°। এখান থেকেই ধরা পড়ে যে app-এ Gulf ভুল করে Dubai-তে map করা ছিল।
- **adhan-dart source** (`calculation_method.dart`, `prayer_times.dart`):
  - Karachi-তে যোহরে +১ মিনিট method adjustment আছে।
  - Library নিজেই কাছের মিনিটে round করে।
  - উম্মুল কুরা আর কাতারে Isha angle `null`। এটা থেকেই crash bug ধরা পড়ে।
- **নিজে চালিয়ে যাচাই:**
  - `adhan` JS 4.4.3 (একই algorithm) দিয়ে ঢাকার কয়েকটা তারিখ হিসাব।
  - aladhan `/v1/timings` (method=1, school=1) tune সহ আর tune ছাড়া call করা।

**বাংলাদেশে প্রকাশিত সময়ের সাথে মেলানো**
- **যুগান্তর (১১ অক্টো ২০২৬), ঢাকা:** তখনকার app সব ওয়াক্তে ১–৫ মিনিট আগে দেখাত, সবচেয়ে বেশি মাগরিবে (৫ মিনিট)।
- **জাগোনিউজ (১৮ মার্চ ২০২৬):** sunset ৬:১০ কিন্তু মাগরিব ৬:১৩। অর্থাৎ সতর্কতামূলক মিনিট যোগ করা হয়।
- **aladhan `tune=0,1,0,3,2,5,0,3,0`:** এটা দিলে ফজর, আসর, মাগরিব আর ইশা যুগান্তরের সাথে হুবহু মেলে।
- **kivabe.com (ইফার স্থায়ী সময়সূচি, ঢাকা):**
  - এখানে লেখা আছে ফজর, যোহর আর মাগরিবে ৩ মিনিট সতর্কতা যোগ করা থাকে।
  - অক্টোবরের ৭টা তারিখ মিলিয়ে বাংলাদেশ preset ঠিক হয়েছে: ফজর +২, সূর্যোদয় −১, যোহর +৩, আসর ০, মাগরিব +৪, ইশা +২।
- **যা নিশ্চিত করা যায়নি:** ইফার অফিসিয়াল হিসাব-পদ্ধতি online-এ পাওয়া যায়নি, আর পত্রিকাভেদে মান সামান্য আলাদা।

**ফিকহ**
- **PrayTimes docs:** মাগরিবে sunset-এর পরে ১–৩ মিনিট সতর্কতা ধরা হয়। আর legal midnight কীভাবে নির্ধারণ হয়, সেটার সংজ্ঞাও এখান থেকে।
- **SeekersGuidance / IslamQA (হানাফি):**
  - ইশার বৈধ সময় ফজর পর্যন্ত, তবে অর্ধরাতের পরে দেরি করা মাকরূহ।
  - বিতরের সময় ফজর পর্যন্ত।
  - আসর সূর্যাস্ত পর্যন্ত বৈধ, শুধু শেষ অংশ মাকরূহ।

**Android**
- **developer.android.com, Schedule alarms:**
  - Android 14+-এ নতুন install-এ `SCHEDULE_EXACT_ALARM` আগে থেকে দেওয়া থাকে না।
  - Exact alarm-এর অনুমতি না থাকলে alarm পিছিয়ে যায়।
  - অনুমতি তুলে নিলে exact alarm বাতিল হয়ে যায়।
- **Widget-এর বৈশিষ্ট্য (RemoteViews):** widget নিজে কোনো code চালায় না। Launcher নিজে থেকে চালায় শুধু `TextClock` আর `Chronometer`। এই বোঝা থেকেই countdown-কে Chronometer বানানো হয়েছে।

---

## ৩. পাওয়া সব সমস্যা আর তাদের অবস্থা

✅ = fix হয়ে `main`-এ আছে · 🟡 = বাকি · ⚪ = জেনেশুনে রাখা বা সিদ্ধান্ত নেওয়া

### ৩.১ নামাজের সময় (প্রথম audit, `edafd57`)

| # | সমস্যা | কোথায় ছিল | অবস্থা |
|---|---|---|---|
| C1 | Notification সবসময় online API দিয়ে schedule হতো, তাই offline-এ reminder আসত না | `prayer_notification_window.dart`, `prayer_notification_reschedule_service.dart` | ✅ একক offline engine |
| C2 | ৭ দিনের বেশি app না খুললে reminder বন্ধ হয়ে যায় | `prayer_notification_window.dart` (৭ দিনের window) | ⚪ দিন বদলালে আর resume-এ নবায়ন হয়, ৭ম দিনে সতর্কবার্তা আসে। ৮ দিন বা তার বেশি না খুললে বন্ধ থাকে (Android-এর সীমা, user-এর সিদ্ধান্ত) |
| C3 | Offline অবস্থায় cache শেষ হলে সময় দেখাত না | `prayer_time_service.dart` | ✅ |
| C4 | "ইশা শেষের আগে" reminder কখনো বাজত না: পরদিনের ফজরকে আজকের তারিখে বসানো হতো (৪টা জায়গায় একই bug) | `prayer_notification_time_resolver.dart` সহ | ✅ `prayer_anchor_time.dart` |
| C5 | বাংলাদেশে প্রকাশিত সময়ের চেয়ে ১–৫ মিনিট আগে দেখাত (ইহতিয়াত ছিল না) | — | ✅ BD preset, settings-এ −/+ |
| C6 | Default পদ্ধতি MWL ছিল (ইশা ৫ মিনিট আগে) | `prayer_time_models.dart` | ✅ Karachi + Hanafi |
| L1 | ইশা আর বিতর রাত ১২টায় নিজে থেকে "missed" হয়ে যেত | `prayer_window_resolver.dart` | ✅ deadline পরদিন ফজর, উত্তম সময় শরয়ী অর্ধরাত পর্যন্ত |
| L2 | আসর মাগরিবের ১৫ মিনিট আগে missed হয়ে যেত | `prayer_window_resolver.dart` | ✅ এখন সূর্যাস্তে missed হয় |
| L3 | না-খোলা দিনের log তৈরি হতো না, ফলে কাযার হিসাব এলোমেলো | `prayer_elapsed_sync_provider.dart` | ✅ backfill, সর্বোচ্চ ৯০ দিন (`prayer_missed_days_backfill.dart`) |
| M1 | API আর adhan-এর মধ্যে ±১ মিনিট পার্থক্য, cache-এ দুটো মিশে যেত | — | ✅ API বাদ |
| M2 | Gulf পদ্ধতি Dubai-তে map করা ছিল | `offline_prayer_calculator.dart` | ✅ |
| M3 | Timezone label hardcode করা `Asia/Dhaka`, হিসাব হতো device-এর zone দিয়ে | `offline_prayer_calculator.dart` | ✅ `PrayerTimeSettings.timezone` (IANA) |
| M4 | DST-এ তারিখ duplicate হতো বা বাদ পড়ত | ১৮০ দিনের loop | ✅ ক্যালেন্ডার-গণিত |
| P1 | Cache থাকলেও প্রতিবার timeout ছাড়া DNS lookup | `prayer_time_service.dart` | ✅ বাদ |
| P2 | Home-এ প্রতি মিনিটে DNS আর DB query, build-এর ভেতরে side-effect | `home_dashboard_provider.dart` | ✅ বাদ |
| P3 | WiFi আছে কিন্তু internet নেই, তখন setup fail করত | `location_step.dart` | ✅ |
| P4 | HTTP-তে timeout ছিল না, ৬ মাস × ৩ বার retry | `prayer_settings_saver.dart` | ✅ বাদ |
| P5 | যেকোনো setting (যেমন theme) বদলালে সব prayer provider আবার চলত | `prayer_settings_repository.dart` | ✅ `.distinct()` |
| P6 | মধ্যরাতের পর app না খুললে widget-এ সময় দেখাত না | native widget | ✅ widget নিজেই হিসাব করে (option B) |
| P7 | Exact-alarm অনুমতি বদলালে কোনো receiver ছিল না | manifest/receiver | ✅ v2.0.4-এ widget receiver যোগ হয়েছে |
| P8 | Test দুর্বল ছিল | — | ✅ ইফা golden test, parity test আর অন্যান্য |

### ৩.২ কাজ করতে গিয়ে পরে পাওয়া

| সমস্যা | কোথায় | অবস্থা |
|---|---|---|
| উম্মুল কুরা আর কাতার পদ্ধতিতে Isha angle `null`, default high-latitude rule-এ calc crash করত, তাই ওই user-রা কোনো সময়ই পেত না | `offline_prayer_calculator.dart` | ✅ `ishaAngle ??= 0` |
| Home থেকে GPS-এ location বদলালে সেদিনের reminder পুরোনো জায়গার সময়ে বাজত | `home_dashboard_provider.dart` | ✅ `scheduleIfNeeded(force: true)` |
| GPS timeout হলে "internet নেই" message দেখাত | `prayer_helpers.dart` | ✅ |
| Reminder preview এক ঝলক ভুল দিনের ফজর দেখাত | `reminder_time_preview.dart` | ✅ |
| API সরানোর পর অনেক dead code আর ভুল-অর্থের string রয়ে গিয়েছিল | একাধিক file | ✅ সরানো হয়েছে |
| পুরোনো AlAdhan cache-এর row DB-তে থেকে যেত | `prayer_time_caches` | ✅ app চালু হলে মোছে, table রেখে দেওয়া (migration এড়াতে) |
| **App বন্ধ থাকলে widget ওয়াক্ত বদলের সময় আপডেট হতো না** (screenshot: ৫:৪৬-এ তখনো "নিষিদ্ধ সূর্যাস্ত") | `PrayerWidgetRefreshScheduler.kt`, `CurrentPrayerWidgetProvider` | ✅ v2.0.4 |
| **৩০ সেকেন্ডের gap:** সব alarm বাতিলের পর ৩০ সেকেন্ডের কম দূরের boundary বাদ পড়ত | `PrayerWidgetRefreshScheduler.kt`, `home_widget_update_service.dart` | ✅ PR #45 |
| **Dart scheduling retry:** native call fail করলেও signature আগেই save হয়ে যেত, তাই আর retry হতো না | `home_widget_update_service.dart` → `schedulePrayerWidgetRefreshes` | ✅ PR #46 |
| **Widget-এ timezone মেলে না:** location-এর zone আর device-এর zone আলাদা হলে "আজ", "snapshot আজকের কিনা" আর রাত ১২টা ধরা হয় device-এর zone দিয়ে | `PrayerWidgetDataStore.resolveSnapshotJson`, `PrayerWidgetRenderer` (`isSnapshotFromToday`), `WidgetSnapshotDate.nextMidnightMillis` | ⚪ বন্ধ: দুই দিকের midnight একই, কিছু করার নেই (দেখুন ৯) |
| Kotlin `nextPrayerLabel()` যেকোনো window নেয়, Dart শুধু ফরজ | `PrayerWidgetRenderer.kt` | ⚪ বাস্তবে এই অবস্থা আসে না |
| Font path-এ বড়-ছোট হাতের অক্ষরের অমিল: `pubspec.yaml`-এ `assets/fonts/arabic/...`, git-এ folder `assets/fonts/Arabic` | `pubspec.yaml` | ✅ PR #47 |
| হিজরি তারিখ হিসাব দিয়ে বের হয়, কিন্তু বাংলাদেশে মাস শুরু হয় চাঁদ দেখে, তাই ±১–২ দিন সরে যেতে পারে | home, smart reminder | 🟡 audit করা হয়নি |
| ইহতিয়াতের মিনিট শুধু অক্টোবরের data দিয়ে মাপা | BD preset | 🟡 জুন আর ডিসেম্বরের ইফা সময়সূচি দিয়ে মিলিয়ে দেখা দরকার |
| নিষিদ্ধ সময়: app ধরে ১৫ মিনিট, ইফার সূত্রে প্রায় ২৩–২৪ মিনিট | `prayer_window_resolver.dart` | ⚪ user-এর সিদ্ধান্ত ১৫ মিনিট |
| পুরোনো user-দের সময় ২–৪ মিনিট সরে গেছে, কোনো জানান ছাড়া | — | 🟡 পরামর্শ: "কী নতুন" notice |

**Widget আপডেট না হওয়ার মূল কারণ আর সমাধান (v2.0.4):**
- **কারণ:**
  - Exact-alarm অনুমতি না থাকলে Android refresh alarm অনেক পিছিয়ে দেয়।
  - কোনো fallback refresh ছিল না (`updatePeriodMillis=0`)।
  - "বাকি" সময়ের লেখাটা ছিল স্থির।
- **সমাধান:**
  - "বাকি" এখন `Chronometer`, launcher নিজেই চালায়।
  - Widget যতবার আঁকা হয় ততবার alarm আবার সেট হয়।
  - ৩০ মিনিটের fallback refresh।
  - সময়, timezone বা অনুমতি বদলালে receiver widget নতুন করে আঁকে।
  - অনুমতি চাওয়ার sheet: exact alarm, battery unrestricted আর অটো-স্টার্ট।

### ৩.৩ Repo / git

| সমস্যা | অবস্থা |
|---|---|
| `.claude/`, `screenshots/`, `docs/*.pdf` git-এ untracked দেখাত (`main`-এর `.gitignore`-এ ছিল না) | ✅ #43 |
| `main`-এ পুরোনো অপ্রয়োজনীয় file: `new_duas_18–28.json`, খালি `implementation_plan.md`, `untranslated.txt`, পুরোনো script | ✅ #43-এ মোছা |
| Root-এ ১৯টা পুরোনো note | ✅ `docs/notes/`-এ সরানো |
| GitHub-এ প্রায় ২০টা merge হয়ে যাওয়া branch | ✅ ১৭টা মোছা হয়েছে |
| `feature/update-arabic-font-hafs`-এর ১১টা commit কোথাও push হয়নি | ✅ push হয়েছে |
| `wip` branch-এ `main`-এর বাইরের কাজ: full-screen reminder, Hafs font, demo dua | 🟡 পরে `main`-এর সাথে মেলাতে হবে, demo dua সরাতে হবে |

---

## ৪. Test: কী fail করছিল, এখন কী অবস্থা

### ৪.১ `wip` branch (`edafd57`, আমার কাজের আগে): ৫৭টা test fail করত
এগুলো আমার কাজের আগে থেকেই fail করছিল, আর শুধু `wip` branch-এ। `main`-এ এগুলো pass করে। কোন এলাকার:

| এলাকা | Test file (fail করা test-এর সংখ্যা) |
|---|---|
| Architecture | `offline_first_architecture_test` (২) |
| Database migration / seed | `app_database_test` (৪), `sync_foundation_test` (১) |
| Sync SQL contract | `backend_phase6/7/8/9d/9e/9h_sql_contract_test` (৬), `sync/sql_contract_test` (১) |
| Sync adoption / outbox | `local_data_adoption_service_test` (১), `pre_auth_outbox_pollution_test` (১) |
| Showcase / tour | `iam_showcase_target_test`, `app_guide_showcase_test`, `dua_book_index_showcase_test`, `sharing_showcase_test` (৪), `reminders_showcase_test`, `routine_showcase_test` (২) |
| Dua / Dhikr | `dua_repository_test` (২), `dhikr_sync_test` (features/dhikr আর tracker, ১+১), `dhikr_daily_progress_provider_test` (compile error) |
| Home | `home_prayer_summary_provider_test` (১, **আমার কাজে ঠিক হয়েছে**), `prayer_window_routine_rule_test`, `routine_slot_intelligence_rule_test`, `home_hero_progress_card_test` (৬) |
| Prayer | `prayer_repository_test`: "keeps normal Dhuhr when Jumuah tracking is enabled but log is touched" |
| Reminders | `alarm_ring_screen_countdown_test` (৪), `custom_reminders_test` (২), `demo_mission_flow_test` (১), `reminder_reconciliation_service_test` (২) |
| Settings / widget pin | `widget_pin_request_test` (৩) |
| Partner / stats | `partner_stats_snapshot_sync_service_test`, `stats_partner_prayer_payload_test`, `stats_partner_reflection_privacy_test` (load/compile error) |
| Smart | `smart_event_types_test` (১) |

- **`flutter analyze` (`wip`):** ১৩২টা issue। এর মধ্যে ১০টা error, সবগুলোই `dhikr_daily_progress_provider_test.dart`-এ (provider-এর signature বদলেছে, test আপডেট হয়নি)। বাকিগুলো warning বা info।
- **আমার কাজের পরে `wip`:** ৫৬টা fail, আগেরগুলোই। নতুন কোনো fail নেই। মাঝে একবার `home_widget_sign_out_cleanup_service_test` fail করেছিল, পরে ঠিক করা হয়েছে (১৯ অক্টোবর আবার চালিয়ে দেখা হয়েছে, pass করে)।

### ৪.২ `main`
- **শুরুতে (port-এর আগে):** ১১৪৭/১১৪৭ pass।
- **Port করার সময় ৩টা fail, সব ঠিক করা হয়েছে:**
  - `prayer_missed_days_backfill_test`: calendar-day query-তে type ভুল ছিল → `isSmallerThanCalendarDayValue` আর `converter.fromSql`।
  - `prayer_settings_repository_test` (outbox): নতুন timezone key-এর কারণে → test আপডেট করা হয়েছে।
  - `prayer_widget_parity_fixture_test`: fixture UTC-তে সরে যাচ্ছিল → প্রতিটা case নিজের IANA zone-এ হিসাব হয়। সাথে পুরোনো `'UTC+06:00'`-এর জায়গায় `''`।
- **v2.0.3 (#40):** Flutter ১১৮২/১১৮২, Android ৩১৬/৩১৬।
- **v2.0.4 (#41/#42):** Flutter ১১৯৬/১১৯৬, Android ৩১৭/৩১৭।
- **#45:** নতুন ৩টা Dart আর ২টা Kotlin test যোগ হয়েছে। প্রত্যাশিত মোট Flutter ১১৯৯, Android ৩১৯। Widget আর prayer-এর অংশ চালিয়ে দেখা হয়েছে, পুরো suite আবার চালাইনি।
- **`flutter analyze` (`main`):** প্রতিবার আগের তুলনায় নতুন কোনো issue নেই।
- **১৯ অক্টোবর, laptop-এ পুরো suite (`main` = `62adeeb`):** Flutter ১১৯৯/১১৯৯, Android ৩১৯/৩১৯, debug APK সফল। `flutter analyze`: ০ error, ৯৭ warning, ৯২ info।

---

## ৫. Build আর setup-এর ঝামেলা (আর সমাধান)

| সমস্যা | সমাধান |
|---|---|
| Release build fail: Supabase-এর dart-define ছিল না | `flutter build appbundle --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`। Key আসে Supabase dashboard → Project Settings → API থেকে, কখনো commit করা যাবে না |
| PowerShell-এ `flutter` চেনে না | Flutter-এর `bin` folder PATH-এ যোগ করা বা নতুন terminal খোলা |
| Play internal testing: phone-এ একাধিক Google account থাকলে অন্য account দিয়ে install হয় না | যে account tester হিসেবে যোগ করা, Play Store-এ সেটাই সক্রিয় রাখতে হবে |
| Git-এ CRLF line ending | Windows-এ `core.autocrlf=true`। Linux shell থেকে `git -c core.autocrlf=true …` |
| Workspace-এ Gradle OOM, `gradlew` executable না (শুধু cloud workspace-এ) | heap কমানো, `bash gradlew` |

---

## ৬. User-এর নেওয়া সিদ্ধান্ত

- নিষিদ্ধ সময় ১৫ মিনিটই থাকবে।
- ৮ দিন বা তার বেশি app না খুললে ৭ম দিনের সতর্কবার্তাই যথেষ্ট, WorkManager লাগবে না।
- না-খোলা দিনগুলোও কাযা হিসেবে গোনা হবে (backfill)।
- Widget নিজেই সময় হিসাব করবে (option B), যত library লাগে যোগ করা যাবে।
- অনুমতির sheet-এ তিনটাই চাওয়া হবে (exact alarm, battery, অটো-স্টার্ট), আর শুধু widget বা prayer reminder আছে এমন user-দের। যতটা সম্ভব কম বিরক্ত করা।
- Release-এ শুধু prayer-এর কাজ `main`-এ যাবে, `wip`-এর বাকি কাজ পরে।
- পুরোনো note `docs/notes/`-এ।

---

## ৭. বাকি কাজ (অগ্রাধিকার অনুযায়ী)

1. **Dart retry fix:** ✅ PR #46 (release +42-এ যাবে)।
2. **Widget timezone:** ⚪ বন্ধ। আগের প্রস্তাব ভুল ছিল (৯ দেখুন)। এর বদলে পাওয়া "রাতের ইশা" bug ✅ PR #51।
3. **Font path:** ✅ PR #47 (release +42-এ যাবে)।
4. **Device test (২৪–৪৮ ঘণ্টা, app বন্ধ রেখে):**
   - ফজর→সূর্যোদয়, যোহর→আসর, মাগরিব→ইশা আর রাত ১২টার সময় widget ঠিকমতো বদলায় কিনা।
   - অনুমতি দিয়ে আর না দিয়ে দুইভাবেই।
   - Widget থেকে mark করে পরে app খুলে sync আর কাযা দেখা।
   - "ইশা শেষের আগে" reminder।
   - ৭ম দিনের notification।
   - Settings-এর ইহতিয়াত অংশ।
5. **পরের release:** version 2.0.4+42 করা হয়েছে (এতে যাবে #45, #46, #47, #51)। বাকি: AAB → internal testing → production।
6. **ইহতিয়াত যাচাই:** জুন আর ডিসেম্বরের ইফা সময়সূচি দিয়ে, আর অন্তত একটা অন্য জেলা দিয়ে।
7. **হিজরি তারিখের audit**, চাঁদ দেখার সাথে মিলিয়ে।
8. **`wip` আর Hafs branch `main`-এর সাথে মেলানো:** demo dua সরানো। `wip`-এর ৫৬টা fail করা test হয় ঠিক করা, নয়তো ওই branch বাদ দেওয়া।
9. **ঐচ্ছিক:** update-এর সাথে "সময় কয়েক মিনিট বদলেছে" জানানো, আর অব্যবহৃত `prayer_time_caches` table পরে migration দিয়ে সরানো।
10. **বাকি feature-এর audit:** এখন পর্যন্ত শুধু নামাজের সময় আর widget audit হয়েছে। Amal tracker, dua, dhikr, reminders, sync, stats এখনো বাকি।

---

## ৮. ১৯ অক্টোবর সন্ধ্যা: laptop আর নতুন কাজ

**Laptop setup** (জায়গা বাঁচাতে Android Studio ছাড়া, সব `D:\tools`-এ):
- Flutter 3.41.1 (git clone, tag), JDK 17 (Temurin), Android cmdline-tools। `JAVA_HOME`, `ANDROID_HOME`, `GRADLE_USER_HOME`, `PUB_CACHE` সব D:-এ।
- Zip থেকে আনা repo পুরো মিলেছে: commit `62adeeb`, ৮৮৩ commit, ১২৭২ file, `git fsck` পরিষ্কার, keystore আর key.properties-এর hash মিলেছে।
- `flutter doctor`-এ `[user-branch]` সতর্কতা আসে tag দিয়ে clone করায়। ক্ষতিকর না।

**Dart retry fix** (`fix/widget-schedule-retry`):
- `_lastScheduleSignature` এখন set হয় শুধু native call সফল হলে। Cancel-এর আগেই সেটা মুছে দেওয়া হয়।
- Test-এর জন্য `HomeWidgetUpdateService`-এ ঐচ্ছিক `isAndroid` যোগ হয়েছে।
- নতুন test: `test/features/widgets/home_widget_schedule_retry_test.dart`। এতে তিনটা জিনিস দেখা হয়: fail হলে আবার পাঠায়, সফল হলে একই সময় আবার পাঠায় না, আর Android ছাড়া অন্য platform-এ কিছু করে না।

**Font path** (`fix/font-path-case`): `pubspec.yaml`-এর ৪টা লাইনে `arabic` → `Arabic`।

**যাচাই (laptop, দুই fix একসাথে):** বদলানো file-গুলোতে `flutter analyze`-এ কোনো issue নেই। `flutter test` ১২০২/১২০২ (আগের ১১৯৯ + নতুন ৩)। Debug APK সফল। Kotlin বদলায়নি, তাই Android suite আবার চালানো হয়নি।

**Widget timezone: কেন আগের প্রস্তাব মতো fix করা হয়নি**
- পুরো Dart app "আজ" ধরে device-এর তারিখ দিয়ে: `AppDateUtils.dateOnly(DateTime.now())`, widget-এর `snapshotDateIso`, `prayerWidgetTransitionTimesMillis`-এর midnight। শুধু সময়গুলো হিসাব হয় location-এর zone-এ।
- Kotlin-এর তিন জায়গাও (`resolveSnapshotJson`, `isSnapshotFromToday`, `nextMidnightMillis`) device-এর তারিখ নেয়। মানে ওগুলো Dart-এর সাথেই মেলে। শুধু Kotlin-কে location-এর zone-এ নিলে widget আর app তারিখ নিয়ে একমত হবে না।
- আসল অমিল `NativePrayerSnapshotBuilder`-এ: তারিখ নেয় device-এর, কিন্তু midnight (`date.atStartOfDay(zone)` আর `nextMidnight`) নেয় location-এর zone-এ।
- দুই পথ:
  - (ক) ছোট: native-এর midnight device-এর zone-এ আনা, Dart-এর মতো।
  - (খ) বড়: পুরো app location-এর তারিখ ধরে চলবে।
- প্রস্তাব: (ক)। বাংলাদেশের user-দের device আর location দুটোই Asia/Dhaka, তাই তাদের ওপর এর প্রভাব নেই।

---

## ৯. ১৯ অক্টোবর গভীর রাত: "রাতের ইশা" bug (PR #51) আর timezone-এর সংশোধন

**পাওয়া bug (সব user-এর জন্য):**
- App নিজে widget-এর যে snapshot লেখে (`buildPrayerDaySnapshots`), সেখানে রাত ১২টা থেকে ফজর পর্যন্ত window চেনা হতো `window.startTime == midnight` দিয়ে।
- `startTime` আসলে `TZDateTime`, আর `midnight` সাধারণ `DateTime`। `timezone` package-এ `TZDateTime`-এর `==` শুধু আরেকটা `TZDateTime`-এর সাথে মেলে, তাই এই তুলনা সবসময় false হতো।
- ফল: রাত ১২টার পরে app খোলা হলে widget-এর ওই window-এ গতকালের বদলে **আজকের** ইশা/বিতর দেখাত। Widget থেকে mark করলে সেটা ভুল দিনে বসত। Native (Kotlin) snapshot আগে থেকেই ঠিক ছিল।
- Fix: location-এর ঘড়ির রাত ১২টা `prayerWallClockDateTime` দিয়ে বানিয়ে `isAtSameMomentAs` দিয়ে তুলনা।
- নতুন test: `test/features/widgets/prayer_widget_night_isha_test.dart` (timezone ফাঁকা আর `Asia/Dhaka`)। প্রথমবার test নিজেই fail করেছিল, কারণ `initializeDateFormatting('en')` দেওয়া ছিল না। ঠিক করার পর laptop-এ ১২০৪/১২০৪ pass।
- #50 আর #52 হলো #49 আর #51-এর খালি duplicate merge, এগুলোতে কোনো file বদলায়নি।

**Timezone নিয়ে আগের বিশ্লেষণ সংশোধন (৮ নম্বরের প্রস্তাব বাতিল):**
- আগে লিখেছিলাম native-এর midnight device-এর zone-এ আনতে হবে। এটা ভুল ছিল।
- Dart resolver আর Kotlin `PrayerWindowResolver` দুটোই window-এর midnight ধরে location-এর রাত ১২টায়, তাই কোনো অমিল নেই। ওই পরিবর্তন করলে উল্টো native-এর "গতকালের ইশা" চেনা ভেঙে যেত।
- একমাত্র পার্থক্য refresh তালিকার শেষ সীমায় (Dart ধরে device-এর midnight, native ধরে location-এর)। এতে ক্ষতি নেই, কারণ scheduler সবসময় device-এর midnight-ও যোগ করে।

---

## ১০. ১৯ অক্টোবর রাত: reminder audit আর প্রথম চারটা fix

**Audit:**
- পুরো reminder-এর logic পড়ে দেখা হয়েছে, Dart আর Kotlin দুই দিকেই। মোট ১২টা সমস্যা পাওয়া গেছে।
- রিপোর্ট আছে claude.ai project docs-এ: `claude/reminder-audit-2026-10.md`।

**ঠিক করা হয়েছে (PR #54–#57):**
- **#54 (audit #১):** বন্ধ reminder আবার switch দিয়ে চালু করলে কিছুই schedule হতো না, কারণ list-এর পুরোনো (বন্ধ) rule পাঠানো হতো। এখন DB-তে সেভ হওয়া নতুন rule দিয়ে schedule হয়।
- **#55 (audit #৩):** strong alarm-এর notification বোতামের dismiss/snooze Dart বাদ দিয়ে দিত, তাই ওগুলো "ignored" গোনা হতো। এখন Kotlin `DISMISS`/`SNOOZE` লেখে, আর Dart পুরোনো নামও মানে।
- **#56 (audit #৪):** smart suggestion accept করলে tone, mission আর অনুবাদ-key মুছে যেত। এখন শুধু সময় বদলায় (`updateFixedTimeReminderTime`)।
- **#57 (audit #৬):** tracker item archive করলে তার prayer-relative notification ৭ দিন পর্যন্ত থেকে যেত। এখন সেগুলোও বাতিল হয়।

**যাচাই (laptop):** Flutter ১২১৪/১২১৪, Kotlin ৩২১/৩২১, analyze-এ ০ error।

**খালি duplicate merge:** #৫৮–#৬৫-এ কোনো file বদলায়নি। Squash merge-এর পরে একই compare link আবার খোলায় এগুলো তৈরি হয়েছে। কোনো ক্ষতি নেই।

**বাকি:**
- audit #৫: exact permission দেওয়ার পরে reschedule হয় না।
- audit #২: strong alarm-এর ৭টা occurrence-এর window আবার ভরা হয় না।
- audit #৭: boot-এর পরে কত দেরি পর্যন্ত alarm বাজবে, সেটা user-এর সিদ্ধান্ত।
- ছোট সমস্যা: audit #৮–#১২।

---

## ১১. ১৯ অক্টোবর রাত: exact alarm-এর permission আর boot-এর পরে মিস হওয়া alarm

**Exact alarm (audit #৫):**
- App-এ ফিরলে প্রতিবার দেখা হয় "Alarms & reminders" permission বন্ধ থেকে চালু হয়েছে কিনা। হয়ে থাকলে সব fixed reminder আর নামাজের window নতুন করে বসানো হয়।
- শেষ মানটা SharedPreferences-এ রাখা হয়, তাই app বন্ধ থাকার সময় permission দিলেও পরের বার app খোলার সময় ধরা পড়ে।
- আগে settings খোলার সাথে সাথেই reschedule হতো, user permission দেওয়ার আগেই। সেটা সরানো হয়েছে।

**Boot-এর পরে মিস হওয়া alarm (audit #৭, user-এর সিদ্ধান্ত):**
- নির্ধারিত সময়ের পর ৬০ মিনিটের বেশি পেরিয়ে গেলে alarm আর বাজে না।
- কয়েকটা জমে থাকলে প্রতিটা rule-এর শুধু শেষেরটা বিবেচনা করা হয়।
- বাদ পড়াগুলো ledger-এ STALE হিসেবে লেখা হয়। Smart পরিসংখ্যানে "মিস" হিসেবে ওঠে না, কারণ এর জন্য এখনো কোনো আলাদা ধরন নেই।

**Strong alarm-এর ৭ দিনের সীমা (audit #২), user-এর প্রস্তাবে ঠিক করা নকশা:**
- Fixed-time strong alarm বাজলে native code নিজেই ঠিক ৭ দিন পরের একই সময়ে পরের alarm বসাবে। তাই app না খুললেও alarm চলতে থাকবে।
- Dart-এর window হবে "সামনের ৭ দিন", এখনকার মতো "৭টা occurrence" না।
- Daily আর weekly দুই ধরনই চিরকাল সামনে এগোবে।
- নামাজ-ভিত্তিক আর snooze করা alarm এর বাইরে থাকবে।

---

## ১২. ২০ অক্টোবর: strong alarm নিজে থেকে সামনে এগোয় (audit #২)

- **আইডিয়া user-এর:** fixed-time strong alarm বাজলেই phone নিজে (app ছাড়াই) ঠিক ৭ দিন পরের একই সময়ের alarm বসিয়ে দেয়।
- **boot-এর পরেও:** phone বন্ধ থাকায় যে alarm মিস হয়েছে, সেটারও পরের সপ্তাহেরটা বসানো হয়।
- **কোন alarm এগোয়:** শুধু `scheduleType == fixed_time`। নামাজ-ভিত্তিক, snooze আর test alarm এগোয় না।
- **Dart-এর দিকে:** এখন "৭টা alarm"-এর বদলে "সামনের ৭ দিনের alarm" বসানো হয়। ফলে daily আর weekly দুই ধরনেই সবসময় এক সপ্তাহ সামনে পর্যন্ত alarm বসানো থাকে।
- **বন্ধ করা reminder ফিরে আসে না:** receiver শুধু তখনই চলে যখন occurrence-টা এখনো বসানো আছে। আর `cancelStrongAlarm` নতুন বসানো occurrence-সহ সবগুলো মুছে দেয়।
- **Test:** Kotlin `FixedStrongAlarmRolloverTest`, Dart `strong_alarm_window_test.dart`।

**PR #70-এর যাচাই:**
- রাত ০০:১৮-তে চালানো run-এ ২টা test fail করেছিল:
  - `reminder_reconciliation_service_test`-এর Test H
  - `bootstrap_restore_audit_test`
- কারণ: test আর code দুই রকম ঘড়ি দিয়ে "আজ" হিসাব করে। Test ধরে device-এর ঘড়ি, আর test-এর ভেতরে code চলে UTC-তে। মাঝরাতের পরে ঢাকায় তারিখ বদলে যায়, কিন্তু UTC-তে তখনো আগের দিন থাকে, তাই দুই দিকের তারিখ মেলেনি।
- দিনের বেলায় আবার চালালে সব pass করেছে (১৬/১৬)। Code-এ কোনো সমস্যা নেই। Test দুটোর ঘড়ি নির্দিষ্ট করে দেওয়া বাকি।
- Kotlin ৩৩৩/৩৩৩ pass।
