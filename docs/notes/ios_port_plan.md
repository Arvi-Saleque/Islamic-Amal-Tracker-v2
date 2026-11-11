# iOS port: পরিকল্পনা ও অগ্রগতি

শুরু: 2026-11-11। এই ফাইলটা iOS-এর কাজের একমাত্র হিসাব। প্রতিটা ধাপ শেষে এখানে অবস্থা লেখা হবে।

## যা ঠিক করা আছে

- Mac আর iPhone partner-এর কাছে। iOS build, Xcode-এর কাজ আর ফোনে test সেখানেই হবে; Dart code laptop থেকেই লেখা যায়।
- Bundle ID: `com.amaltracker.app` (Android-এর মতোই)।
- এক repo, এক Dart codebase। iOS-এর জন্য আলাদা branch-এ কাজ, ছোট ছোট PR।
- Android-এর আচরণ কোনো ধাপে বদলাবে না। প্রতিটা PR-এর পরে পুরো test suite সবুজ থাকতে হবে।
- Server (Supabase) অপরিবর্তিত, শুধু account মুছে ফেলার RPC নতুন লাগবে (নিচে "App Store-এর শর্ত")।

## Code audit-এর ফল (2026-11-11)

- repo-তে `ios/` ফোল্ডার নেই। `.gitignore`-এ iOS-এর লাইনগুলো আগে থেকেই আছে।
- Kotlin native code: ৯৪টা ফাইল, প্রায় ১৭,০০০ লাইন। iOS-এ এর কিছুই চলে না।
- Dart থেকে native-এ যাওয়ার channel তিনটা: `iam/native_alarm` (alarm, full-screen, standard wake, দরুদ/ইস্তিগফার, reliability), `iam/prayer_widget` (widget refresh), `com.amaltracker.app/screen_time` (screen time, লক, দৈনিক সীমা, DND)।
- আগে থেকেই Android-only হিসেবে guard করা: widget snapshot ও refresh, screen time, সব লক, reliability prompt, দরুদ/ইস্তিগফারের native push।
- **iOS-এ app চালু হতেই যা ভাঙবে:** `ReminderNotificationService.initialize()` শুধু Android settings দিয়ে `flutter_local_notifications` চালু করে; iOS settings না দিলে plugin error ছোড়ে। এটা ধাপ ১-এর প্রথম fix।
- ভালো খবর: fixed-time রিমাইন্ডারের code-এ native schedule ব্যর্থ হলে plugin notification-এ ফিরে যাওয়ার পথ আগে থেকেই আছে (`_scheduleReminderOnly`)। iOS-এ channel নেই বলে Strong ও full-screen রিমাইন্ডার নিজে থেকেই সাধারণ notification হয়ে যাবে। daily/weekly repeat একটা করে pending notification নেয়, তাই ৬৪-র সীমায় সস্তা।
- ৬৪-র সীমায় যা চাপ দেবে: নামাজ-সংক্রান্ত রিমাইন্ডারের ৭ দিনের window, রুটিনের automatic রিমাইন্ডার (৩ দিন), focus timer-এর phase notification (৪৯টা পর্যন্ত), সাপ্তাহিক হিসাব।
- iOS-এ যা নেই: notification-এ chronometer ও `timeoutAfter`, Android channel, exact-alarm অনুমতি, battery/auto-start settings। notification-এর button-এর জন্য iOS-এ আগে থেকে category ঘোষণা করতে হয়।
- Sound: `assets/sounds`-এ `alarm.wav`, `azan.wav`, `beep.wav` আছে; `gentle_beep_once.wav` শুধু Android `res/raw`-এ। iOS notification-এর sound app bundle-এ থাকতে হয়, সর্বোচ্চ ৩০ সেকেন্ড।
- Supabase login-এর deep link `io.supabase.amaltracker://login-callback`: iOS-এর `Info.plist`-এ URL scheme দিতে হবে।
- Location-এর দুইটা plugin আছে (`geolocator`, `location`): `Info.plist`-এ ব্যবহারের কারণ লিখতে হবে।
- app-এর ভেতর থেকে account মুছে ফেলার ব্যবস্থা খুঁজে পাইনি (lib ও supabase-এ grep করে)।

## ধাপ ১: iOS-এ মূল app চালু

লক্ষ্য: partner-এর iPhone-এ app খোলে, onboarding, login, sync, নামাজ, আমল, যিকির, দোয়া, রুটিন, লক্ষ্য, focus timer (app খোলা অবস্থায়), stats কাজ করে। রিমাইন্ডার এই ধাপে ভাঙে না, কিন্তু পুরো ঠিকও হয় না।

- [x] 1a. branch `feat/ios-base`, `flutter create --platforms=ios` দিয়ে `ios/` ফোল্ডার (laptop-এ)। 2026-11-11। `flutter create` বাড়তি `test/widget_test.dart` বানায় আর `.metadata` বদলায়: দুটোই ফেরত নেওয়া হয়েছে।
- [ ] 1b. `ios/` সাজানো। হয়েছে (2026-11-11): bundle ID `com.amaltracker.app`, নাম "Amal Tracker", `Info.plist`-এ location-এর কারণ, login-এর URL scheme `io.supabase.amaltracker`, `FlutterDeepLinkingEnabled` false (Android-এর মতো), en ও bn locale; `AppDelegate`-এ notification delegate। ন্যূনতম iOS 15.0 (`ios/Podfile` আর pbxproj; `home_widget` 14 চায়, প্রথম CI build এখানেই থেমেছিল, 2026-11-11)। বাকি: app icon, launch screen।
- [ ] 1c. Dart। হয়েছে (2026-11-11): তিন জায়গার plugin init এক settings থেকে (`notification_platform_settings.dart`, iOS সহ); iOS-এ notification-এর অনুমতি চাওয়া ও দেখা; `hasAndroidNativeFeatures` (`core/platform/app_platform.dart`) দিয়ে iOS-এ লুকানো: Home Screen Widgets tile ও তার tour ধাপ, Device Permissions tile, রিমাইন্ডার settings-এর full-screen card ও দরুদ/ইস্তিগফার card। native channel-এর সব call আগে থেকেই try/catch-এ, তাই আর কিছু ভাঙার কথা নয়। বাকি: iPhone-এ চালিয়ে যা চোখে পড়ে।
- [ ] 1d. প্রথম build। user-এর সিদ্ধান্ত (2026-11-11): Mac হাতের কাছে নেই, তাই আগে যতটা সম্ভব Mac ছাড়া করা হবে, তারপর একবারে partner-এর iPhone-এ test। compile যাচাইয়ের জন্য GitHub Actions: `.github/workflows/ios-build.yml` ("iOS build check", হাতে চালাতে হয়, signing ছাড়া build, log আর `Podfile` artifact হিসেবে থাকে)। workflow `main`-এ না থাকলে Actions পাতায় দেখা যায় না। CI build #2 সফল (2026-11-11, `Runner.app` 43.3MB, Xcode build 80 সেকেন্ড); `Podfile` ও `Podfile.lock` repo-তে আছে। Mac-এ প্রথম `pod install` `project.pbxproj` বদলাবে (Pods যুক্ত হয়): সেই পরিবর্তন Mac থেকে commit করতে হবে।
- [ ] 1e. iPhone-এ smoke test-এর তালিকা (onboarding থেকে sync পর্যন্ত) আর যা পাওয়া যায় তার fix।

## ধাপ ২: রিমাইন্ডার

লক্ষ্য: iOS-এ প্রতিটা রিমাইন্ডার সময়মতো notification হিসেবে আসে, button কাজ করে, ৬৪-র সীমা কখনো পার হয় না।

- [ ] 2a. লেখা হয়েছে (2026-11-11), iPhone-এ যাচাই বাকি। `notification_platform_settings.dart`: iOS-এর button category (রুটিনের "১০ মিনিট পরে"/"আজ থাক", focus timer-এর Pause/Resume/Finish; লেখা app-এর ভাষায়, background isolate-এর জন্য SharedPreferences `notification_action_labels`-এ রাখা, ভাষা বদলালে `refreshNotificationButtonTexts`), mode অনুযায়ী sound (`darwinDetailsForMode`: silent = শব্দ নেই, Strong = `alarm.wav`, Gentle full-screen = `gentle_beep_once.wav`, বাকি = ফোনের default), sound ফাইল asset থেকে `Library/Sounds`-এ copy (`ensureDarwinNotificationSounds`; তাই Xcode project-এ ফাইল যোগ করতে হয়নি)। focus timer-এর status notification iOS-এ banner ও শব্দ ছাড়া, phase বদল শব্দ সহ। `AppDelegate`-এ `setPluginRegistrantCallback` (app বন্ধ থাকলেও button কাজ করার জন্য)। রিমাইন্ডারের notification-এ Android-এর মতোই কোনো button নেই। জানা সীমা: `azan.wav` আর `beep.wav` আসল WAV নয় (iOS notification-এ চলবে না, এখন ব্যবহারও হচ্ছে না); `alarm.wav` মাত্র ১ সেকেন্ড, 2c-তে লম্বা sound লাগবে; Time Sensitive notification-এর জন্য entitlement লাগে (signing-এর সময়)।
- [ ] 2b. লেখা হয়েছে (2026-11-11), iPhone-এ যাচাই বাকি। `reminders/data/notification_budget.dart` (pure, test `notification_budget_test.dart`)। ৬৪টা জায়গার ভাগ: fixed-time রিমাইন্ডার সবসময় জায়গা পায় (daily = ১, weekly = প্রতি বারে ১); focus timer ৮, রুটিনের automatic রিমাইন্ডার ৮ (কাছেরগুলো আগে), দরুদ/ইস্তিগফার ১৪ (2d-তে যোগ), বাকি খুচরা ৪ (সাপ্তাহিক হিসাব, "app খুলুন" notice, স্নুজ, test); যা থাকে তা নামাজ-সংক্রান্ত রিমাইন্ডারের, যত পুরো দিন ধরে (কমপক্ষে ১, সর্বোচ্চ ৭)। সাধারণ হিসাবে (দিনে ৭টা নিয়ম, ৩টা fixed) iOS-এ window ৩ দিন (2d-র আগে ৪ ছিল)। `PrayerNotificationScheduler._windowDays()` Android-এ সবসময় ৭ ফেরত দেয়। "app একবার খুলুন" notice iOS-এ ছোট window-র শেষ সন্ধ্যায় আসে। জানা সীমা: নতুন একটা নামাজ-সংক্রান্ত নিয়ম save করার পর থেকে পরের পূর্ণ reschedule (app চালু/resume) পর্যন্ত মোট সংখ্যা সামান্য বেশি হতে পারে; খুচরা ৬টা জায়গা সেটা সামলায়।
- [ ] 2c. লেখা হয়েছে (2026-11-11), iPhone-এ যাচাই বাকি। পরিধি ছোট করা হয়েছে: app-এর alarm screen আর mission পুরোটাই Android-এর native alarm session-এর উপর দাঁড়ানো, তাই iOS-এ সেগুলো ধাপ ৪ (AlarmKit)-এ আসবে। এখন iOS-এ Strong = ২৮ সেকেন্ডের alarm শব্দসহ notification (`assets/sounds/alarm_long.wav`, ছোট `alarm.wav` ২৮ বার জুড়ে বানানো; user-এর সম্মতি), full-screen = সাধারণ notification। রিমাইন্ডারের sheet iOS-এ Android-এর অনুমতির সতর্কতা, full-screen preview বোতাম আর save-এর আগের readiness যাচাই বাদ দিয়ে একটা ব্যাখ্যা দেখায় (`reminderIosStrongNote`, `reminderIosFullScreenNote`)। জানা সীমা: ফোন silent থাকলে iOS notification-এর শব্দ বাজে না (Critical Alert-এর জন্য Apple-এর আলাদা অনুমোদন লাগে); sheet-এ Strong-এর স্নুজ/tone/mission ধাপগুলো iOS-এও দেখা যায় কিন্তু কাজ করে না (note-এ বলা আছে)।
- [ ] 2d. লেখা হয়েছে (2026-11-11), iPhone-এ যাচাই বাকি। iOS-এ notification বাজার সময় code চালানো যায় না, তাই Android-এর "একটা বাজলে পরেরটা বসাও" পদ্ধতির বদলে দিনের প্রতিটা সময় একটা **daily repeating notification** (app না খুললেও চলতে থাকে; app চালু/resume/settings বদলে নতুন ফজর ধরে আবার সাজে)। `dhikr_interval_ios_plan.dart` (pure; Kotlin `DhikrIntervalPlanner.occurrences`-এর নিয়ম: ফজর থেকে, বিরতি অনুযায়ী, ঘুমের সময় পর্যন্ত, quiet slot বাদ, নামাজ শুরুর ১০ মিনিটের মধ্যে নয়, দুই ধরন এক মিনিটে হলে এক notification), `dhikr_interval_ios_notifications.dart` (id `0x5d000000` + দিনের মিনিট, payload `dhikr_ios:`, "পড়েছি" button → SharedPreferences `dhikr_ios_pending`), `dhikr_interval_ios.dart` (নামাজের সময় নিয়ে সাজানো), `DhikrIntervalService._pushToIos` / `applyIosPendingTaps`। ৬৪-র ভাগ বদলেছে: দরুদ/ইস্তিগফার ১৪, focus ৮, রুটিন ৮, খুচরা ৪; তাই সাধারণ হিসাবে নামাজের window এখন ৩ দিন। দিনে ১৪টার বেশি সময় হলে সমানভাবে পাতলা করা হয় (default ৩০ মিনিটে ৩৪টা → ১৪টা, প্রায় ৭৫ মিনিট পরপর)। Android থেকে পার্থক্য: "আজ আর না" নেই; full screen নেই; "পড়েছি"-র গণনা app পরেরবার চালু হলে যোগ হয়; preview বোতাম নেই; settings card-এ একটা ব্যাখ্যা (`dhikrIntervalIosNote`)। test: `dhikr_interval_ios_plan_test.dart`।
- [ ] 2e. লেখা হয়েছে (2026-11-11), iPhone-এ যাচাই বাকি। **বড় bug ধরা পড়েছে:** `PlatformLogoutReminderCleanup` native channel-কে try/catch ছাড়া ডাকত, আর `resumeForAuthenticatedUser` login-এর প্রতিটা পথে ডাকা হয়, তাই iOS-এ login আর sign-out দুটোই error দিত। এখন native call শুধু Android-এ (`hasAndroidNativeFeatures`)। sign-out-এ iOS-এর জমে থাকা "পড়েছি" tap-ও মোছা হয় (`clearDhikrIosPendingTaps`)। timezone বদল: `DeviceTimeZoneChangeWatcher` plugin দিয়ে কাজ করে, iOS-এ আলাদা কিছু লাগেনি (iPhone-এ যাচাই বাকি)। partner-এর জন্য test-এর তালিকা: `docs/notes/ios_test_guide.md` (project doc `claude/ios_test_guide.md`)।

## Mac ছাড়া iPhone-এ বসানো (2026-11-11)

user-এর সিদ্ধান্ত: প্রথম test Mac ছাড়া, বিনামূল্যের পথে। "iOS build check" workflow-তে এখন একটা option আছে ("Make an installable .ipa", default চালু): repository secret `SUPABASE_URL` ও `SUPABASE_ANON_KEY` দিয়ে build করে সই-ছাড়া `AmalTracker-unsigned.ipa` artifact (`ios-app`, ১৪ দিন থাকে) দেয়। Windows-এ Sideloadly সেটা একটা Apple ID দিয়ে সই করে cable-এ iPhone-এ বসায় (৭ দিন চলে)। ধাপগুলো `ios_test_guide.md`-এর ধাপ ০-তে। এই পথ এই app-এ এখনো চালিয়ে দেখা হয়নি। পরে Apple Developer account নিলে একই workflow থেকে TestFlight-এ পাঠানো যাবে (signing certificate লাগবে)।

## দুই platform-এর পরিবর্তন (iOS-এর কাজের সময় নেওয়া সিদ্ধান্ত)

- 2026-11-11, user-এর সিদ্ধান্ত: app খুলতেই login-এর পর্দা (`SplashAuthScreen`) আর আসবে না। নতুন install সরাসরি onboarding-এ যায় (guest হিসেবে); login শুধু Settings থেকে (Profile, Cloud sync)। `app_router.dart`: `/splash_auth` এখন onboarding-এ redirect। `splash_auth_screen.dart` আর তার test রয়ে গেছে, কোথাও ব্যবহার হয় না (user চাইলে `git rm`)। পুরনো ব্যবহারকারীর জন্য onboarding-এর প্রথম ধাপে একটা ছোট link আছে ("ইতিমধ্যে অ্যাকাউন্ট আছে? সাইন ইন", `_ExistingAccountLink`; replay-তে আর login থাকলে দেখায় না)। জানা প্রভাব: সেই link না চেপে পুরনো ব্যবহারকারী আগে onboarding করে পরে login করলে guest adoption চলে; onboarding preset বেছে থাকলে সেই আইটেমগুলোর দ্বিতীয় কপি থাকতে পারে (CLAUDE.md, open item 0a-র সীমা)।

## পরে (এই দুই ধাপের বাইরে)

- ধাপ ৩: widget (WidgetKit, SwiftUI, App Group, Swift-এ নামাজের হিসাব)।
- ধাপ ৪: Strong alarm (AlarmKit, নতুন iOS-এ)।
- ধাপ ৫: screen time ও লক (Apple-এর Family Controls অনুমোদন লাগবে)।

## App Store-এর শর্ত (জমা দেওয়ার আগে)

- app-এর ভেতর থেকে account মুছে ফেলা: Supabase-এ একটা RPC বা edge function আর settings-এ একটা পাতা। Android-এও কাজে লাগবে।
- privacy-র ঘোষণা (location, email, sync করা ডেটা), screenshot, app-এর বিবরণ।
- Apple Developer Program-এর সদস্যপদ (TestFlight ও App Store-এর জন্য লাগবে; নিজের iPhone-এ চালানো ছাড়াও পারা যায়, তবে ৭ দিন পরপর আবার install করতে হয়)।

## খোলা প্রশ্ন

- partner-এর Mac-এ Xcode আর Flutter আছে কি না নিশ্চিত নয় (2026-11-11)। iPhone-এ test-এর আগে দুটোই বসাতে হবে।
- Apple Developer account এখনো নেই (2026-11-11)। partner-এর নিজের iPhone-এ Xcode দিয়ে চালাতে এটা লাগে না; TestFlight আর App Store-এর জন্য লাগবে।
