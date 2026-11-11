# iPhone-এ প্রথম test: নির্দেশিকা

এই নির্দেশিকা partner-এর জন্য, যার কাছে Mac আর iPhone আছে। লক্ষ্য: app-টা প্রথমবার আসল iPhone-এ চালানো আর নিচের তালিকা ধরে দেখা কী কাজ করছে, কী করছে না। iOS-এর অংশ এখনো কোনো iPhone-এ চলেনি, তাই সমস্যা পাওয়া স্বাভাবিক; যা পাবেন লিখে রাখুন।

পরিকল্পনা আর কী কী বানানো হয়েছে: `docs/notes/ios_port_plan.md`।

## ০. Mac ছাড়া বসানো (Windows PC থেকে)

Mac না থাকলে এই পথ; থাকলে ধাপ ১ থেকে ৪ ধরুন। দুই পথেই ধাপ ৫ থেকে পরেরটা একই।

যা লাগবে: একটা Windows PC, iPhone, cable, আর একটা Apple ID। **নিজের মূল Apple ID না দিয়ে শুধু এই কাজের জন্য একটা আলাদা Apple ID খুলে নিন**, কারণ নিচের tool-টা Apple-এর নয় আর এতে password দিতে হয়।

1. **app-এর ফাইল নামানো:** GitHub-এ repo-র Actions → "iOS build check" → সবচেয়ে নতুন সবুজ run → নিচে Artifacts-এ **ios-app** download করুন। zip খুললে `AmalTracker-unsigned.ipa` পাবেন। (run না থাকলে আলিফ "Run workflow" চাপবে।)
2. **PC প্রস্তুত:** Apple-এর সাইট থেকে iTunes বসান (Microsoft Store-এর সংস্করণ নয়), তারপর https://sideloadly.io থেকে Sideloadly বসান।
3. **iPhone:** cable দিয়ে PC-তে লাগান, "Trust This Computer" চাপুন।
4. **বসানো:** Sideloadly খুলুন, `.ipa` ফাইলটা টেনে আনুন, Apple ID দিন, Start চাপুন।
5. **iPhone-এ:** Settings → General → VPN & Device Management → নিজের Apple ID → Trust। iOS 16 বা পরের হলে Settings → Privacy & Security → Developer Mode চালু করুন (ফোন restart চাইবে)।

মনে রাখুন: এভাবে বসানো app ৭ দিন পরে আর খোলে না; তখন Sideloadly দিয়ে আবার বসাতে হয় (ডেটা থাকে)। একটা বিনামূল্যের Apple ID-তে একসাথে তিনটার বেশি app বসানো যায় না।

Sideloadly কোনো error দিলে তার পুরো লেখাটা আলিফকে পাঠান।

## ১. Mac-এ যা লাগবে (একবারই)

1. **Xcode**: App Store থেকে। বসানোর পরে একবার খুলে license মেনে নিন, আর iOS platform নামাতে দিন।
2. **Flutter 3.41.1**: https://docs.flutter.dev/get-started/install/macos । version মিলিয়ে নিন: `flutter --version`।
3. **CocoaPods**: Terminal-এ `sudo gem install cocoapods` (অথবা `brew install cocoapods`)।
4. Terminal-এ `flutter doctor` চালান। "Xcode" আর "Flutter" লাইনে সবুজ টিক থাকতে হবে। Android-এর লাইনে লাল থাকলে সমস্যা নেই।
5. **Apple ID**: সাধারণ Apple ID-তেই চলবে, টাকা দিয়ে Developer account লাগবে না। Xcode → Settings → Accounts-এ Apple ID যোগ করুন।

## ২. Code আর গোপন ফাইল

1. repo clone করুন: `git clone https://github.com/Arvi-Saleque/Islamic-Amal-Tracker-v2.git`
2. `.env.release` ফাইলটা repo-তে নেই (ইচ্ছা করেই)। এটা আলিফের কাছ থেকে ব্যক্তিগতভাবে নিন আর repo-র মূল ফোল্ডারে রাখুন। **এটা কখনো commit করবেন না, কাউকে পাঠাবেন না।**

## ৩. iPhone প্রস্তুত করা

1. iPhone-টা cable দিয়ে Mac-এ লাগান, "Trust This Computer" চাপুন।
2. iPhone-এ Settings → Privacy & Security → **Developer Mode** চালু করুন (ফোন restart চাইবে)। এই option না দেখালে Xcode একবার খুলে ফোনটা চিনতে দিন, তারপর আবার দেখুন।

## ৪. Build আর install

repo-র ফোল্ডারে Terminal খুলে:

```
flutter pub get
flutter build ios --release --dart-define-from-file=.env.release 2>&1 | tee ios-build-mac.log
```

প্রথমবার signing-এর error দিয়ে থামবে, এটা প্রত্যাশিত। তখন:

1. `open ios/Runner.xcworkspace` (Xcode খুলবে)।
2. বাঁ পাশে **Runner** → মাঝখানে **Runner** target → **Signing & Capabilities**।
3. "Automatically manage signing" টিক দিন, **Team**-এ নিজের Apple ID (Personal Team) বাছুন।
4. Bundle Identifier নিয়ে আপত্তি করলে (যেমন "cannot be registered") সেটা সাময়িকভাবে `com.amaltracker.app.test` করে দিন। **এই পরিবর্তন commit করবেন না।**
5. উপরে device-এর তালিকা থেকে নিজের iPhone বাছুন, তারপর ▶ (Run) চাপুন।
6. iPhone-এ প্রথমবার app খুলতে চাইলে "Untrusted Developer" বলবে: Settings → General → VPN & Device Management → নিজের Apple ID → Trust।

মনে রাখুন: বিনামূল্যের Apple ID দিয়ে বসানো app ৭ দিন পরে আর খোলে না; তখন আবার Run চাপতে হয়।

Build-এ এমন error এলে যা উপরের ধাপে মেটে না, `ios-build-mac.log` ফাইলটা আলিফকে পাঠান।

**Build সফল হওয়ার পরে একটা কাজ:** `git status` চালান। `ios/Runner.xcodeproj/project.pbxproj` বদলে থাকবে (CocoaPods যোগ হওয়ায়)। Team আর Bundle Identifier-এর পরিবর্তন বাদে বাকিটা repo-তে যাওয়া দরকার, তাই আলিফকে জানান; নিজে commit করবেন না।

## ৫. যা iPhone-এ এখনো নেই (bug নয়)

এগুলো পরের ধাপে আসবে, তাই না পেলে লেখার দরকার নেই:

- Home screen widget
- পুরো পর্দার alarm, mission, alarm-এর স্নুজ (Strong রিমাইন্ডার iPhone-এ লম্বা শব্দের notification হিসেবে আসে)
- Full-screen রিমাইন্ডার (সাধারণ notification হিসেবে আসে)
- সালাত লক, ফোকাস লক, ঘুমের লক, দৈনিক সীমা, "ফোনে সময়"
- Settings-এ "Home Screen Widgets" আর "Device Permissions" (ইচ্ছা করে লুকানো)
- দরুদ/ইস্তিগফারে "আজ আর না" আর preview বোতাম
- ফোন silent থাকলে কোনো notification-এর শব্দ হবে না (iOS-এর নিয়ম)

## ৬. Test-এর তালিকা

প্রতিটার পাশে ✅ (ঠিক), ❌ (সমস্যা) বা ➖ (দেখা হয়নি) লিখুন। ❌ হলে নিচের "সমস্যা লেখার ছক" অনুযায়ী লিখুন।

### ক. চালু হওয়া আর onboarding

- ক১. app খোলে, সাদা বা কালো পর্দায় আটকে থাকে না।
- ক২. onboarding-এর সব ধাপ পার হওয়া যায়; বাংলা লেখা ঠিকমতো দেখায় (ভাঙা অক্ষর নেই)।
- ক৩. location-এর অনুমতি চায়, আর দিলে নামাজের সময় আসে।
- ক৪. notch বা Dynamic Island-এর নিচে কোনো লেখা বা বোতাম ঢাকা পড়ে না; নিচের home bar-এর সাথে bottom bar ধাক্কা খায় না।
- ক৫. বাঁ কিনারা থেকে ডানে swipe করলে আগের পাতায় ফেরে।

### খ. Login আর sync

- খ১. email আর password দিয়ে login হয়।
- খ২. login-এর পরে Android-এর ডেটা (আমল, যিকির, রিমাইন্ডার, রুটিন) iPhone-এ আসে।
- খ৩. iPhone-এ একটা আমল টিক দিলে কিছুক্ষণ পরে Android ফোনে দেখা যায়, আর উল্টোটাও।
- খ৪. "password ভুলে গেছি"-র email-এর link iPhone-এ চাপলে app খোলে আর নতুন password দেওয়া যায়।
- খ৫. Sign out হয়, কোনো error দেখায় না; আবার login করা যায়।

### গ. নামাজ

- গ১. আজকের নামাজের সময় Android ফোনের সাথে মেলে (একই location-এ)।
- গ২. ফরজ, সুন্নত, বিতর চিহ্ন দেওয়া যায়; "ছাড়" আর "মিসড" কাজ করে।
- গ৩. কাজা-র পাতা খোলে আর সংখ্যা ঠিক দেখায়।

### ঘ. আমল, যিকির, দোয়া

- ঘ১. আমল যোগ, টিক, সম্পাদনা, মুছে ফেলা।
- ঘ২. যিকিরের counter চাপলে গোনে; দ্রুত চাপলে আটকায় না।
- ঘ৩. দোয়ার বই খোলে; আরবি লেখা ঠিক font-এ, ভাঙা চিহ্ন ছাড়া দেখায়।
- ঘ৪. দোয়ায় search কাজ করে।

### ঙ. রুটিন, লক্ষ্য, focus, stats

- ঙ১. রুটিনের পাতা: সময়, আইটেম, নতুন সময় যোগ।
- ঙ২. লক্ষ্য আর কাজ যোগ করা যায়।
- ঙ৩. focus timer শুরু, pause, resume, শেষ; শেষ হলে সময় লেখা হয়।
- ঙ৪. Stats আর calendar খোলে, সংখ্যা যুক্তিসঙ্গত।

### চ. Notification-এর অনুমতি

- চ১. প্রথম রিমাইন্ডার save করার সময় (বা onboarding-এ) iPhone notification-এর অনুমতি চায়।
- চ২. অনুমতি না দিলে app ভাঙে না।

### ছ. রিমাইন্ডার

প্রতিটার জন্য ২-৩ মিনিট পরের একটা fixed-time রিমাইন্ডার বানিয়ে ফোন lock করে অপেক্ষা করুন।

- ছ১. **Gentle**: সময়মতো আসে, ফোনের সাধারণ notification শব্দ হয়।
- ছ২. **Silent**: সময়মতো আসে, শব্দ হয় না।
- ছ৩. **Strong**: সময়মতো আসে, লম্বা alarm শব্দ বাজে (প্রায় ২৮ সেকেন্ড, বা notification সরানো পর্যন্ত)। রিমাইন্ডারের sheet-এ iPhone-এর ব্যাখ্যাটা দেখা যায়।
- ছ৪. notification-এ চাপলে app খোলে।
- ছ৫. রিমাইন্ডার বন্ধ করলে বা মুছলে আর আসে না।
- ছ৬. নামাজের রিমাইন্ডার (যেমন আসরের) সঠিক সময়ে আসে। পরের ওয়াক্ত পর্যন্ত অপেক্ষা করে দেখুন।
- ছ৭. app পুরো বন্ধ (app switcher থেকে সরানো) থাকলেও রিমাইন্ডার আসে।
- ছ৮. ফোন restart করার পরে app না খুলেও রিমাইন্ডার আসে।

### জ. রুটিনের automatic রিমাইন্ডার

রুটিনের পাতায় automatic রিমাইন্ডার চালু করে, ১৫ মিনিট পরে শুরু হয় এমন একটা সময় বানান।

- জ১. শুরুর ১০ মিনিট আগে notification আসে।
- জ২. notification চেপে ধরলে (বা নিচে টানলে) "১০ মিনিট পরে" আর "আজ থাক" বোতাম দেখায়, app-এর ভাষায়।
- জ৩. "১০ মিনিট পরে" চাপলে ১০ মিনিট পরে আবার আসে।
- জ৪. "আজ থাক" চাপলে সেদিন ওই সময়ের জন্য আর আসে না।

### ঝ. Focus timer-এর notification

২ মিনিট কাজ, ১ মিনিট বিরতির একটা pomodoro শুরু করে app থেকে বেরিয়ে যান।

- ঝ১. timer চলার সময় notification center-এ একটা notification থাকে।
- ঝ২. কাজ শেষ হয়ে বিরতি শুরু হলে শব্দসহ notification আসে।
- ঝ৩. notification চেপে ধরলে Pause আর Finish বোতাম দেখায়; Pause চাপলে timer থামে (app খুলে মিলিয়ে দেখুন)।
- ঝ৪. থামানো অবস্থায় Resume বোতাম দেখায় আর কাজ করে।

### ঞ. দরুদ ও ইস্তিগফার

Settings → রিমাইন্ডার সেটিংস। বিরতি ১৫ মিনিট করে দিন যাতে তাড়াতাড়ি আসে।

- ঞ১. card-টা দেখা যায়, iPhone-এর ব্যাখ্যা সহ; চালু/বন্ধ, বিরতি, শেষ সময়, শব্দ বদলানো যায়।
- ঞ২. notification আসে (১৫ মিনিট বিরতিতেও iPhone-এ প্রায় এক ঘণ্টা পরপর আসবে, দিনে ১৪টার সীমার কারণে)।
- ঞ৩. notification চেপে ধরলে "দরুদ পড়েছি (+১১)" বোতাম দেখায়।
- ঞ৪. বোতাম চাপার পরে app খুললে যিকিরের পাতায় দরুদের গণনা ১১ বাড়ে।
- ঞ৫. বন্ধ করে দিলে আর আসে না।
- ঞ৬. পরদিন app না খুলেও রিমাইন্ডার আসে।

### ট. ভাষা

- ট১. Settings থেকে ভাষা ইংরেজি করলে পুরো app ইংরেজি হয়।
- ট২. ভাষা বদলের পরে আসা notification আর তার বোতাম নতুন ভাষায় থাকে।

### ঠ. চেহারা আর অনুভূতি (মতামত)

এগুলো ঠিক-ভুল নয়, আপনার অনুভূতি লিখুন:

- scroll কি মসৃণ? কোন পাতায় আটকে আটকে চলে?
- কোন পর্দা iPhone-এ "অন্যরকম" বা বেমানান লাগে?
- app খুলতে কত সেকেন্ড লাগে?
- বোতাম, switch বা তারিখ বাছার অংশে কিছু অস্বাভাবিক লাগে?

## ৭. সমস্যা লেখার ছক

প্রতিটা সমস্যার জন্য:

```
তালিকার নম্বর: (যেমন ছ৩)
iPhone-এর model আর iOS version:
কী করেছিলাম (ধাপে ধাপে):
কী হওয়ার কথা ছিল:
কী হয়েছে:
প্রতিবার হয়, নাকি মাঝে মাঝে:
screenshot বা screen recording: (থাকলে)
```

app crash করলে: Xcode-এ ফোন লাগানো অবস্থায় Window → Devices and Simulators → নিজের ফোন → Open Console থেকে, অথবা Run চাপা অবস্থায় Xcode-এর নিচের console-এ যা লেখা আসে তার শেষ ৫০ লাইন কপি করে দিন।
