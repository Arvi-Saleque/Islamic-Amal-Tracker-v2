// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'আমল ট্র্যাকার';

  @override
  String get today => 'আজ';

  @override
  String get prayer => 'নামাজ';

  @override
  String get prayerHeaderSubtitle => 'প্রতিদিনের নামাজের হিসাব নিয়মিত রাখুন';

  @override
  String get activeNow => 'চলমান ওয়াক্ত';

  @override
  String get upcoming => 'আসন্ন ওয়াক্ত';

  @override
  String get amal => 'আমল';

  @override
  String get dhikr => 'জিকির';

  @override
  String get reading => 'পড়া';

  @override
  String get dua => 'দোয়া';

  @override
  String get reflection => 'মুহাসাবা';

  @override
  String get reports => 'রিপোর্ট';

  @override
  String get settings => 'সেটিংস';

  @override
  String get todaySubtitle => 'আজকের নামাজ, রুটিন এবং অগ্রগতি ট্র্যাক করুন।';

  @override
  String get localDatabaseError => 'লোকাল ডাটাবেস ত্রুটি';

  @override
  String get preparingOfflineData => 'অফলাইন ডাটা প্রস্তুত হচ্ছে';

  @override
  String get creatingTodayOfflineData =>
      'আজকের নামাজ লগ এবং ডিফল্ট ক্যাটাগরি তৈরি হচ্ছে';

  @override
  String get todayPrayerLogs => 'আজকের নামাজ লগ';

  @override
  String fixedPrayersReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি নির্ধারিত নামাজ প্রস্তুত';
  }

  @override
  String get dailyAmalCategories => 'দৈনিক আমল ক্যাটাগরি';

  @override
  String defaultCategoriesReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি ডিফল্ট ক্যাটাগরি';
  }

  @override
  String get dhikrCategories => 'জিকির ক্যাটাগরি';

  @override
  String counterGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি কাউন্টার গ্রুপ';
  }

  @override
  String get readingCategories => 'পড়ার ক্যাটাগরি';

  @override
  String progressGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি অগ্রগতি গ্রুপ';
  }

  @override
  String get privateReflectionCategories => 'ব্যক্তিগত মুহাসাবা ক্যাটাগরি';

  @override
  String positiveTrackingGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি ইতিবাচক ট্র্যাকিং গ্রুপ';
  }

  @override
  String get loadingFromLocalDatabase => 'লোকাল ডাটাবেস থেকে লোড হচ্ছে';

  @override
  String get prayerSetup => 'নামাজ সেটআপ';

  @override
  String todayPrayerSetupTitle(String prayerName, int rakat) {
    final intl.NumberFormat rakatNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String rakatString = rakatNumberFormat.format(rakat);

    return '$prayerName - $rakatString রাকাত ফরজ';
  }

  @override
  String todayPrayerSetupDetails(
    String fardStatus,
    int sunnahBefore,
    int sunnahAfter,
  ) {
    final intl.NumberFormat sunnahBeforeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String sunnahBeforeString = sunnahBeforeNumberFormat.format(
      sunnahBefore,
    );
    final intl.NumberFormat sunnahAfterNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String sunnahAfterString = sunnahAfterNumberFormat.format(
      sunnahAfter,
    );

    return 'ফরজ: $fardStatus | সুন্নাহ আগে: $sunnahBeforeString | সুন্নাহ পরে: $sunnahAfterString';
  }

  @override
  String get prayerSubtitle =>
      'ফরজ, সুন্নাহ, জামাত, দেরি, মিসড এবং কাজা অবস্থা সংরক্ষণ করুন।';

  @override
  String get amalSubtitle => 'নিজের মতো করে দৈনিক আমল এবং রুটিন তৈরি করুন।';

  @override
  String get dhikrSubtitle =>
      'জিকির, দরুদ, মিসওয়াক এবং অন্যান্য কাউন্টার লক্ষ্য রাখুন।';

  @override
  String get readingSubtitle =>
      'কুরআন, হাদিস, তাফসির এবং ইসলামিক বই পড়ার অগ্রগতি রাখুন।';

  @override
  String get duaSubtitle => 'নির্বাচিত দোয়া দেখুন এবং রুটিনে যুক্ত করুন।';

  @override
  String get reflectionSubtitle =>
      'ব্যক্তিগত আত্মশুদ্ধি এবং দৈনন্দিন মূল্যায়ন।';

  @override
  String get reportsSubtitle =>
      'নরম ভাষায় অগ্রগতি, ধারাবাহিকতা এবং কামব্যাক স্ট্রিক দেখুন।';

  @override
  String get settingsSubtitle =>
      'ভাষা, থিম, নামাজের সময় নির্ধারণ, রিমাইন্ডার এবং গোপনীয়তা পরিচালনা করুন।';

  @override
  String get onboardingWelcomeTitle => 'স্বচ্ছভাবে শুরু করুন';

  @override
  String get onboardingWelcomeDescription =>
      'নামাজ, দৈনিক আমল, জিকির, পাঠ, দোয়া ও প্রতিফলনের জন্য একটি শান্ত ও ব্যক্তিগত জায়গা তৈরি করুন।';

  @override
  String get onboardingWelcomeSubtitle =>
      'আপনার দৈনিক নামাজ, জিকির, পাঠ ও আমলের রুটিন স্বচ্ছভাবে গড়ে তুলুন।';

  @override
  String get onboardingPrivateTitle => 'আপনার ডেটা লোকাল থাকে';

  @override
  String get onboardingPrivateDescription =>
      'আপনার ট্র্যাকিং ও প্রতিফলনের নোট এই ডিভাইসেই থাকে, যদি না আপনি পরে অন্যভাবে বেছে নেন।';

  @override
  String get onboardingPrayerTimesTitle =>
      'নামাজের সময়ের জন্য আপনার লোকেশন দরকার';

  @override
  String get onboardingPrayerTimesDescription =>
      'বর্তমান লোকেশন ব্যবহার করুন বা ম্যানুয়ালি কোঅর্ডিনেট দিন। এটি এড়িয়ে গেলে কোনো লোকেশন সেভ হবে না এবং কনফিগার না করা পর্যন্ত নামাজের সময় লুকানো থাকবে।';

  @override
  String get onboardingReadyTitle => 'কোমলভাবে শুরু করুন';

  @override
  String get onboardingReadyDescription =>
      'আপনার শুরু করার ট্র্যাকারগুলো প্রস্তুত। একটি ছোট কাজ দিয়ে শুরু করুন এবং ধারাবাহিকতা ধীরে ধীরে বাড়তে দিন।';

  @override
  String get onboardingNext => 'পরবর্তী';

  @override
  String get onboardingBack => 'পেছনে';

  @override
  String get onboardingGetStarted => 'শুরু করুন';

  @override
  String get onboardingContinueManually => 'ম্যানুয়ালি চালিয়ে যান';

  @override
  String get onboardingSkipForNow => 'এখন এড়িয়ে যান';

  @override
  String get onboardingSetLocation => 'লোকেশন সেট করুন';

  @override
  String get onboardingStartTracking => 'ট্র্যাকিং শুরু করুন';

  @override
  String get onboardingStartUsingApp => 'আমল ট্র্যাকার ব্যবহার শুরু করুন';

  @override
  String get onboardingLocationSheetSubtitle =>
      'ঐচ্ছিক। এখন একটি বাস্তব লোকেশন সেভ করুন, অথবা খালি রেখে পরে কনফিগার করুন।';

  @override
  String get resetOnboardingTitle => 'অনবোর্ডিং রিসেট করুন';

  @override
  String get resetOnboardingDescription =>
      'পরেরবার অ্যাপ চালু হলে প্রথম সেটআপ ফ্লো আবার দেখান।';

  @override
  String get resetOnboardingDone => 'অনবোর্ডিং রিসেট করা হয়েছে।';

  @override
  String get onboardingStepWelcome => 'স্বাগতম';

  @override
  String get onboardingStepLanguage => 'ভাষা';

  @override
  String get onboardingStepTheme => 'থিম';

  @override
  String get onboardingStepLocation => 'লোকেশন';

  @override
  String get onboardingStepPrayerRules => 'নামাজের নিয়ম';

  @override
  String get onboardingStepNotifications => 'রিমাইন্ডার';

  @override
  String get onboardingStepFinish => 'শেষ';

  @override
  String get onboardingLanguageTitle => 'আপনার ভাষা বেছে নিন';

  @override
  String get onboardingLanguageSubtitle =>
      'পরে সেটিংস থেকে এটি পরিবর্তন করতে পারবেন।';

  @override
  String get onboardingUseSystemLanguage => 'সিস্টেম ভাষা ব্যবহার করুন';

  @override
  String get onboardingUseSystemLanguageDescription =>
      'অ্যাপ চালুর সময় ডিভাইসের ভাষা অনুসরণ করুন।';

  @override
  String get onboardingEnglish => 'ইংরেজি';

  @override
  String get onboardingEnglishDescription =>
      'অ্যাপ ইন্টারফেসে ইংরেজি ব্যবহার করুন।';

  @override
  String get onboardingBangla => 'বাংলা';

  @override
  String get onboardingBanglaDescription =>
      'অ্যাপ ইন্টারফেসে বাংলা ব্যবহার করুন।';

  @override
  String get onboardingThemeTitle => 'আপনার থিম বেছে নিন';

  @override
  String get onboardingThemeSubtitle =>
      'দৈনন্দিন ব্যবহারের জন্য যে রূপটি শান্ত ও আরামদায়ক লাগে সেটি বেছে নিন।';

  @override
  String get onboardingThemeChoiceDescription =>
      'এই শান্ত ভিজ্যুয়াল মুডে অ্যাপ প্রিভিউ করুন।';

  @override
  String get onboardingUseCurrentLocation => 'বর্তমান লোকেশন ব্যবহার করুন';

  @override
  String get onboardingUseCurrentLocationDescription =>
      'পারমিশন দিয়ে নামাজের সময়ের জন্য বাস্তব লোকেশন সেভ করুন।';

  @override
  String get onboardingManualLocation => 'ম্যানুয়ালি লোকেশন সেট করুন';

  @override
  String get onboardingManualLocationDescription =>
      'ডিভাইস লোকেশন ব্যবহার না করে নিজে কোঅর্ডিনেট দিন।';

  @override
  String get onboardingSkipLocation => 'লোকেশন এড়িয়ে যান';

  @override
  String get onboardingSkipLocationDescription =>
      'কোনো লোকেশন সেভ হবে না। পরে নামাজের সময় কনফিগার করা যাবে।';

  @override
  String get onboardingLocationTitle => 'নামাজের সময়ের লোকেশন সেট করুন';

  @override
  String get onboardingLocationBoldMessage =>
      'শুধু সঠিক স্থানীয় নামাজের সময় হিসাব করার জন্য আপনার লোকেশন প্রয়োজন।';

  @override
  String get onboardingLocationTrackingInfo =>
      'দৈনিক আমল, জিকির, পাঠ, দোয়া বা মুহাসাবা ট্র্যাক করার জন্য আমল ট্র্যাকার আপনার লোকেশন প্রয়োজন করে না। এই ফিচারগুলো লোকেশন ছাড়াই পুরোপুরি কাজ করে।';

  @override
  String get onboardingLocationDisabledWarning =>
      'লোকেশন চালু না থাকলে, আপনি লোকেশন সেট না করা পর্যন্ত নামাজের সময় এবং নামাজ-সময়ভিত্তিক রিমাইন্ডার বন্ধ থাকবে।';

  @override
  String get onboardingLocationSuccess => 'লোকেশন সফলভাবে সেট হয়েছে।';

  @override
  String get onboardingLocationDeniedManual =>
      'লোকেশন চালু করা হয়নি। তবুও আপনি অ্যাপটি ম্যানুয়ালি ব্যবহার করতে পারবেন।';

  @override
  String get onboardingLocationTryAgain => 'আবার চেষ্টা করুন';

  @override
  String get onboardingManualLocationHelper =>
      'লোকেশন পারমিশন না থাকলে আপনি ম্যানুয়ালি কোঅর্ডিনেট দিতে পারেন।';

  @override
  String get onboardingLocationNameLabel => 'শহর / এলাকার নাম';

  @override
  String get onboardingSaveManualLocation => 'লোকেশন সেভ করুন';

  @override
  String get onboardingPrayerRulesTitle => 'নামাজের সময়ের নিয়ম';

  @override
  String get onboardingPrayerRulesDescription =>
      'এই নিয়মগুলো আপনার লোকেশনের জন্য নামাজের সময় আরও সঠিকভাবে হিসাব করতে সাহায্য করে।';

  @override
  String get onboardingPrayerRulesNoLocationInfo =>
      'নামাজের সময়ের নিয়ম সেভ থাকবে, তবে লোকেশন সেট করার পর নামাজের সময় দেখা যাবে।';

  @override
  String get onboardingMadhhabSection => 'মাজহাব';

  @override
  String get onboardingMadhhabHanafiDescription =>
      'হানাফি আসর সময় ব্যবহার করুন।';

  @override
  String get onboardingMadhhabStandardDescription =>
      'শাফেয়ি, মালিকি এবং হাম্বলি আসর সময় ব্যবহার করুন।';

  @override
  String get onboardingAdjustPrayerRules => 'নামাজের নিয়ম ঠিক করুন';

  @override
  String get onboardingSetupModeTitle => 'আপনি কীভাবে শুরু করতে চান?';

  @override
  String get onboardingSetupModeSubtitle =>
      'সহজভাবে শুরু করে পরে সবকিছু নিজের মতো কাস্টমাইজ করতে পারবেন।';

  @override
  String get onboardingManualMode => 'পুরো ম্যানুয়াল মোড';

  @override
  String get onboardingManualModeDescription =>
      'একটি খালি ও নমনীয় সেটআপ দিয়ে শুরু করুন। দৈনিক আমল, জিকির, পাঠ এবং মুহাসাবা আইটেম আপনি নিজেই তৈরি করবেন।';

  @override
  String get onboardingPresetMode => 'প্রিসেট মোড';

  @override
  String get onboardingPresetModeDescription =>
      'একটি কোমল শুরু করার দিক বেছে নিন। পরে নিশ্চিত না করা পর্যন্ত প্রিসেট প্রয়োগ হবে না।';

  @override
  String get onboardingPresetGentle => 'কোমল';

  @override
  String get onboardingPresetGentleDescription =>
      'এক বা দুইটি দৈনিক অভ্যাসের হালকা শুরু।';

  @override
  String get onboardingPresetBalanced => 'ভারসাম্যপূর্ণ স্টার্টার প্রিসেট';

  @override
  String get onboardingPresetBalancedDescription =>
      'নামাজ, জিকির, পাঠ ও দৈনিক আমলের একটি ছোট ভারসাম্যপূর্ণ রুটিন দিয়ে শুরু করুন।';

  @override
  String get onboardingPresetFocused => 'ফোকাসড';

  @override
  String get onboardingPresetFocusedDescription =>
      'যাদের আগে থেকেই দৈনিক ছন্দ আছে তাদের জন্য শক্তিশালী সেটআপ।';

  @override
  String get onboardingPresetPrayerFocused => 'নামাজ-কেন্দ্রিক প্রিসেট';

  @override
  String get onboardingPresetPrayerFocusedDescription =>
      'প্রথমে নামাজের ধারাবাহিকতা, সুন্নাহ এবং কাজা ট্র্যাকিংয়ে ফোকাস করুন।';

  @override
  String get onboardingPresetDhikrQuran => 'নিয়মিত আমল';

  @override
  String get onboardingPresetDhikrQuranDescription =>
      'সকাল-সন্ধ্যার আজকার, নামাজের পরের তাসবিহ, সুন্নাহ জিকির, কুরআন, দুহা, তাহাজ্জুদ আর কয়েকটি সূরা — প্রতিটি নিজের সময়ে।';

  @override
  String get onboardingItemSubhanallah => 'সুবহানাল্লাহ';

  @override
  String get onboardingItemAlhamdulillah => 'আলহামদুলিল্লাহ';

  @override
  String get onboardingItemAllahuAkbar => 'আল্লাহু আকবার';

  @override
  String get onboardingItemAstaghfirullah => 'আস্তাগফিরুল্লাহ';

  @override
  String get onboardingItemDurood => 'দরুদ';

  @override
  String get onboardingItemQuran10 => 'কুরআন ১০ মিনিট';

  @override
  String get onboardingItemHadith => 'হাদিস ১–২টি';

  @override
  String get onboardingItemTafsir10 => 'তাফসির ১০ মিনিট';

  @override
  String get onboardingStarterChoiceTitle => 'কীভাবে শুরু করবেন?';

  @override
  String get onboardingStarterManualTitle => 'নিজে সাজাব';

  @override
  String get onboardingStarterManualDescription =>
      'খালি ট্র্যাকার দিয়ে শুরু করুন, পরে নিজের মতো আমল যোগ করবেন।';

  @override
  String get onboardingPresetPreviewTitle => 'এই প্রিসেট যা যোগ করবে';

  @override
  String get onboardingPresetGroupDhikr => 'জিকির';

  @override
  String get onboardingPresetGroupReading => 'কুরআন ও পড়া';

  @override
  String get onboardingPresetGroupSurah => 'আমল ও সূরা';

  @override
  String onboardingPresetTimes(String count) {
    return '$count বার';
  }

  @override
  String get onboardingPresetNoReminders =>
      'কোনো বাড়তি রিমাইন্ডার যোগ হবে না। দরকার হলে পরে যেকোনো আমলে নিজে রিমাইন্ডার চালু করতে পারবেন।';

  @override
  String get onboardingPresetStudentBusy => 'শিক্ষার্থী / ব্যস্ত রুটিন';

  @override
  String get onboardingPresetStudentBusyDescription =>
      'সহজে ধরে রাখা যায় এমন হালকা রুটিন দিয়ে শুরু করুন।';

  @override
  String get onboardingNotificationsTitle => 'রিমাইন্ডার আপনার নিয়ন্ত্রণে থাকে';

  @override
  String get onboardingNotificationsDescription =>
      'শুধু প্রয়োজন হলে রিমাইন্ডার চালু করুন। নামাজ-সম্পর্কিত রিমাইন্ডার নামাজ সেটিংস না থাকা পর্যন্ত অপেক্ষা করবে।';

  @override
  String get onboardingNotificationsSetupTitle => 'কেন রিমাইন্ডার চালু করবেন?';

  @override
  String get onboardingNotificationsSetupSubtitle =>
      'রিমাইন্ডার আপনাকে কোনো রকম চাপ ছাড়াই নিয়মিত আমল করতে সাহায্য করবে।';

  @override
  String get onboardingNotificationsOptionalInfo =>
      'নোটিফিকেশন ঐচ্ছিক। এগুলো ছাড়াও আমল ট্র্যাকার পুরোপুরি ব্যবহার করতে পারবেন।';

  @override
  String get onboardingEnableReminders => 'রিমাইন্ডার চালু করুন';

  @override
  String get onboardingEnableRemindersDescription =>
      'পারমিশন নিয়ে আপনার সেটআপ অনুযায়ী উপযুক্ত রিমাইন্ডার প্রস্তুত করুন।';

  @override
  String get onboardingNotNow => 'এখন নয়';

  @override
  String get onboardingNotNowDescription =>
      'কোনো পারমিশন চাওয়া হবে না। পরে রিমাইন্ডার চালু করতে পারবেন।';

  @override
  String get onboardingPrayerRemindersNeedLocation =>
      'লোকেশন সেট করার পর নামাজ-সময়ভিত্তিক রিমাইন্ডার পাওয়া যাবে।';

  @override
  String get onboardingNotificationPermissionDenied =>
      'নোটিফিকেশন চালু করা হয়নি। পরে সেটিংস থেকে চালু করতে পারবেন।';

  @override
  String get onboardingEnableNotifications => 'রিমাইন্ডার প্রস্তুত রাখুন';

  @override
  String get onboardingEnableNotificationsDescription =>
      'পরে তৈরি করা রিমাইন্ডারের জন্য নোটিফিকেশন সেটআপ মনে রাখুন।';

  @override
  String get onboardingSkipNotifications => 'রিমাইন্ডার এড়িয়ে যান';

  @override
  String get onboardingSkipNotificationsDescription =>
      'যেকোনো ট্র্যাকার থেকে প্রয়োজন হলে রিমাইন্ডার চালু করতে পারবেন।';

  @override
  String get onboardingFinishTitle => 'আপনার জায়গা প্রস্তুত';

  @override
  String get onboardingFinishDescription =>
      'একটি আন্তরিক কাজ দিয়ে শুরু করুন। অ্যাপ আপনার রুটিনের সাথে বাড়বে।';

  @override
  String get onboardingFinishReadyTitle => 'আপনি শুরু করার জন্য প্রস্তুত';

  @override
  String get onboardingFinishStartSmallMessage =>
      'ছোট করে শুরু করুন। নিখুঁত হওয়ার চেয়ে ধারাবাহিকতা বেশি গুরুত্বপূর্ণ।';

  @override
  String get onboardingSummaryLanguage => 'ভাষা';

  @override
  String get onboardingSummaryTheme => 'থিম';

  @override
  String get onboardingSummaryLocation => 'লোকেশন';

  @override
  String get onboardingSummaryPrayerRules => 'নামাজের নিয়ম';

  @override
  String get onboardingSummarySetupMode => 'সেটআপ মোড';

  @override
  String get onboardingSummaryNotifications => 'নোটিফিকেশন';

  @override
  String get onboardingSummaryNotificationsEnabled => 'চালু';

  @override
  String get onboardingSummaryManual => 'ম্যানুয়াল';

  @override
  String get onboardingSummarySystemDefault => 'সিস্টেম ডিফল্ট';

  @override
  String get onboardingNotSetYet => 'এখনো সেট করা হয়নি';

  @override
  String get onboardingFinishSummaryPrivacy =>
      'ব্যক্তিগত ট্র্যাকিং লোকাল থাকে।';

  @override
  String get onboardingFinishSummaryPrayerTimes =>
      'বাস্তব লোকেশন সেভ করার পরই নামাজের সময় দেখাবে।';

  @override
  String get onboardingFinishSummaryRoutine =>
      'স্টার্টার প্রিসেট ঐচ্ছিক এবং কখনো বাধ্যতামূলক নয়।';

  @override
  String get foundationStatus => 'ফাউন্ডেশন প্রস্তুত';

  @override
  String get foundationDescription =>
      'অ্যাপ শেল, রুট, থিম টোকেন এবং লোকালাইজেশন তৈরি হয়েছে। এখন এই কাঠামোর উপর ফিচার মডিউল যোগ করা যাবে।';

  @override
  String get offlineFirst => 'অফলাইন-ফার্স্ট';

  @override
  String get offlineFirstDescription =>
      'ইন্টারনেট ছাড়া ট্র্যাকিং করার জন্য লোকাল ডেটা প্রধান উৎস হবে।';

  @override
  String get dynamicEngine => 'ডাইনামিক ট্র্যাকার ইঞ্জিন';

  @override
  String get dynamicEngineDescription =>
      'নামাজ, আমল, জিকির, পড়া, দোয়া এবং মুহাসাবা একই নমনীয় ভিত্তি ব্যবহার করবে।';

  @override
  String get privacyFirst => 'প্রাইভেসি-ফার্স্ট';

  @override
  String get privacyFirstDescription =>
      'সংবেদনশীল মুহাসাবা ডেটা ব্যবহারকারী অনুমতি না দিলে লোকাল থাকবে।';

  @override
  String get themeSectionTitle => 'থিম';

  @override
  String get themeSectionDescription =>
      'অ্যাপের জন্য একটি শান্ত ইসলামিক ভিজ্যুয়াল মুড বেছে নিন।';

  @override
  String get themeMinimalWhite => 'মিনিমাল হোয়াইট';

  @override
  String get themeSoftGreen => 'সফট গ্রিন';

  @override
  String get themeIvoryGold => 'আইভরি গোল্ড';

  @override
  String get themeBlackGold => 'ব্ল্যাক গোল্ড';

  @override
  String get themeRamadanEmber => 'রামাদান এমবার';

  @override
  String get themeMosqueAqua => 'মসজিদ অ্যাকুয়া';

  @override
  String get themeEmeraldEmber => 'এমেরাল্ড এমবার';

  @override
  String get themeDeepTealNight => 'ডিপ টিল নাইট';

  @override
  String get themeManuscriptSepia => 'ম্যানুস্ক্রিপ্ট সেপিয়া';

  @override
  String get themeLanternGold => 'ল্যান্টার্ন গোল্ড';

  @override
  String get themeIamLight => 'আইএএম লাইট';

  @override
  String get themeIamDark => 'আইএএম ডার্ক';

  @override
  String get addDailyAmal => 'আমল যোগ করুন';

  @override
  String get editDailyAmal => 'আমল সম্পাদনা করুন';

  @override
  String get noDailyAmalItems => 'এখনো কোনো দৈনিক আমল নেই';

  @override
  String get addFirstAmal =>
      'আপনার প্রথম দৈনিক আমল তৈরি করুন, এটি আজকের চেকলিস্টে দেখা যাবে।';

  @override
  String get itemName => 'আইটেমের নাম';

  @override
  String get itemNameRequired => 'আইটেমের নাম লিখুন';

  @override
  String get category => 'ক্যাটাগরি';

  @override
  String get categoryMiswak => 'মিসওয়াক';

  @override
  String get categoryNaflPrayer => 'নফল নামাজ';

  @override
  String get categoryQuran => 'কুরআন';

  @override
  String get categoryDua => 'দোয়া';

  @override
  String get categoryMasnunAmal => 'মাসনুন আমল';

  @override
  String get categoryCharity => 'দান';

  @override
  String get categoryParents => 'মা-বাবা';

  @override
  String get categoryGoodCharacter => 'উত্তম চরিত্র';

  @override
  String get categoryCustom => 'কাস্টম';

  @override
  String get manageCategories => 'ক্যাটাগরি পরিচালনা';

  @override
  String get addCategory => 'নতুন ক্যাটাগরি';

  @override
  String get editCategory => 'ক্যাটাগরি সম্পাদনা করুন';

  @override
  String get categoryName => 'ক্যাটাগরির নাম';

  @override
  String get categoryNameRequired => 'ক্যাটাগরির নাম আবশ্যক';

  @override
  String get defaultCategory => 'ডিফল্ট ক্যাটাগরি';

  @override
  String get edit => 'সম্পাদনা';

  @override
  String get archive => 'রিমুভ';

  @override
  String get archiveItemTitle => 'আমল রিমুভ করবেন?';

  @override
  String archiveItemMessage(String itemName) {
    return '$itemName চেকলিস্ট থেকে রিমুভ করবেন? পুরোনো হিস্ট্রি নিরাপদ থাকবে।';
  }

  @override
  String get archiveCategoryTitle => 'ক্যাটাগরি রিমুভ করবেন?';

  @override
  String archiveCategoryMessage(String categoryName) {
    return '$categoryName রিমুভ করবেন? এই ক্যাটাগরির আইটেমগুলো লুকানো হবে, কিন্তু পুরোনো হিস্ট্রি নিরাপদ থাকবে।';
  }

  @override
  String get all => 'সব';

  @override
  String get todaysProgress => 'আজকের অগ্রগতি';

  @override
  String get completed => 'সম্পন্ন';

  @override
  String get categoryProgress => 'ক্যাটাগরি অগ্রগতি';

  @override
  String get dailyChecklist => 'দৈনিক চেকলিস্ট';

  @override
  String get noItemsInCategory => 'এই ক্যাটাগরিতে এখনো কোনো আইটেম নেই।';

  @override
  String get addFromPresets => 'প্রিসেট থেকে যোগ করুন';

  @override
  String get presets => 'প্রিসেট';

  @override
  String get presetAdded => 'প্রিসেট আপনার চেকলিস্টে যোগ হয়েছে';

  @override
  String get presetAddedWithReminderFailures =>
      'প্রিসেট যোগ করা হয়েছে, তবে কিছু রিমাইন্ডার তৈরি করা যায়নি।';

  @override
  String get presetBasicReading => 'বেসিক রিডিং রুটিন';

  @override
  String get presetBasicReadingDescription =>
      '১০ মিনিট কুরআন, ১-২টি হাদিস ও ১০ মিনিট তাফসিরের দৈনিক অভ্যাস গড়ে তুলুন।';

  @override
  String get presetDailyQuran10Min => '১০ মিনিট কুরআন';

  @override
  String get presetHadith1_2 => '১-২টি হাদিস';

  @override
  String get presetTafsir10Min => '১০ মিনিট তাফসির';

  @override
  String get selectItemsToAdd => 'রুটিনে যোগ করার জন্য আইটেমগুলো নির্বাচন করুন';

  @override
  String get alreadyAdded => 'ইতিমধ্যে যোগ করা হয়েছে';

  @override
  String get reflectionStatusRequired =>
      'একটি মুহাসাবা স্ট্যাটাস নির্বাচন করুন';

  @override
  String get privateNoteSaved => 'ব্যক্তিগত নোট সংরক্ষিত';

  @override
  String get presetMiswakStarter => 'মিসওয়াক স্টার্টার';

  @override
  String get presetMiswakStarterDescription =>
      'পাঁচ ওয়াক্তের সাথে মিসওয়াকের সুন্নাহ, একটা আমলে পাঁচ সময়ে।';

  @override
  String get presetAyatulKursiStarter => 'আয়াতুল কুরসি স্টার্টার';

  @override
  String get presetAyatulKursiStarterDescription =>
      'প্রতি ফরজ নামাজের পর আয়াতুল কুরসি, একটা আমলে পাঁচ সময়ে।';

  @override
  String get presetQuranStarter => 'কুরআন স্টার্টার';

  @override
  String get presetQuranStarterDescription =>
      'সূরা ইয়াসিন, ওয়াকিয়াহ এবং মুলক রিমাইন্ডার সহ।';

  @override
  String get presetBasicDailyStarter => 'বেসিক ডেইলি স্টার্টার';

  @override
  String get presetBasicDailyStarterDescription =>
      'দান-সদকা ও অন্যকে সাহায্য করার মতো প্রয়োজনীয় দৈনন্দিন অভ্যাস।';

  @override
  String get presetMiswakFajr => 'মিসওয়াক (ফজর)';

  @override
  String get presetMiswakDhuhr => 'মিসওয়াক (জোহর)';

  @override
  String get presetMiswakAsr => 'মিসওয়াক (আসর)';

  @override
  String get presetMiswakMaghrib => 'মিসওয়াক (মাগরিব)';

  @override
  String get presetMiswakIsha => 'মিসওয়াক (এশা)';

  @override
  String get presetAyatulKursiFajr => 'আয়াতুল কুরসি (ফজর)';

  @override
  String get presetAyatulKursiDhuhr => 'আয়াতুল কুরসি (যোহর)';

  @override
  String get presetAyatulKursiAsr => 'আয়াতুল কুরসি (আসর)';

  @override
  String get presetAyatulKursiMaghrib => 'আয়াতুল কুরসি (মাগরিব)';

  @override
  String get presetAyatulKursiIsha => 'আয়াতুল কুরসি (ইশা)';

  @override
  String get presetSurahYasin => 'সূরা ইয়াসিন';

  @override
  String get presetSurahWaqiah => 'সূরা ওয়াকিয়াহ';

  @override
  String get presetGiveCharity => 'দান-সদকা করা';

  @override
  String get presetHelpSomeone => 'কাউকে সাহায্য করা';

  @override
  String get presetUseMiswak => 'মিসওয়াক ব্যবহার';

  @override
  String get presetAyatulKursi => 'আয়াতুল কুরসি';

  @override
  String get onboardingPresetAfterEveryPrayer => 'প্রতি নামাজের পর';

  @override
  String get presetCategoryMiswak => 'মিসওয়াক';

  @override
  String get presetReadSurahMulk => 'সূরা মুলক';

  @override
  String get presetCategoryQuran => 'কুরআন';

  @override
  String get presetMakeDuaForParents => 'মা-বাবার জন্য দোয়া';

  @override
  String get presetCategoryDua => 'দোয়া';

  @override
  String get presetMorningAzkar => 'সকালের আজকার';

  @override
  String get presetEveningAzkar => 'সন্ধ্যার আজকার';

  @override
  String get presetCategoryMasnunAmal => 'মাসনুন আমল';

  @override
  String get presetTwoRakahNafl => 'দুই রাকাত নফল';

  @override
  String get presetCategoryNaflPrayer => 'নফল নামাজ';

  @override
  String get presetReadOnePageQuran => 'কুরআনের এক পৃষ্ঠা পড়া';

  @override
  String get presetReviewShortSurah => 'ছোট সূরা রিভিশন দেওয়া';

  @override
  String get presetListenQuranRecitation => 'কুরআন তিলাওয়াত শোনা';

  @override
  String get presetBeginnerDhikr => 'প্রাথমিক জিকির';

  @override
  String get presetBeginnerDhikrDescription =>
      'সুবহানাল্লাহ, আলহামদুলিল্লাহ, আল্লাহু আকবার এর জন্য সহজ একটি দৈনিক জিকির কাউন্টার।';

  @override
  String get presetSubhanAllah => 'সুবহানাল্লাহ';

  @override
  String get presetAlhamdulillah => 'আলহামদুলিল্লাহ';

  @override
  String get presetAllahuAkbar => 'আল্লাহু আকবার';

  @override
  String get presetCategoryPraise => 'প্রশংসা';

  @override
  String get presetDuroodShareef => 'দরুদ শরিফ';

  @override
  String get presetAstaghfirullah => 'আস্তাগফিরুল্লাহ';

  @override
  String get presetCategorySeekingForgiveness => 'ক্ষমা প্রার্থনা';

  @override
  String get presetMorningEveningDhikr => 'সকাল-সন্ধ্যার জিকির';

  @override
  String get presetMorningEveningDhikrDescription =>
      'অপরিহার্য দৈনিক জিকিরসমূহ।';

  @override
  String categoryProgressValue(int completed, int total, int percent) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$completedString এর $totalString সম্পন্ন • $percentString%';
  }

  @override
  String get addNewAmal => 'নতুন আমল যোগ করুন';

  @override
  String get addAmalTitle => 'আমল যুক্ত করুন';

  @override
  String get addAmalSubtitle =>
      'আপনি কীভাবে নতুন আমল যুক্ত করতে চান তা নির্বাচন করুন';

  @override
  String get createCustomAmal => 'কাস্টম আমল তৈরি করুন';

  @override
  String get createCustomAmalDesc =>
      'আপনার নিজের দৈনন্দিন আমল এবং সময়সূচী যোগ করুন';

  @override
  String get addFromPresetsDescAmal => 'তাহাজ্জুদ, ইয়াসিন, মুলক, ইস্তিগফার...';

  @override
  String get done => 'সম্পন্ন';

  @override
  String get pending => 'বাকি';

  @override
  String get onPathOfPleasure => 'আল্লাহর সন্তুষ্টির পথে';

  @override
  String amongTotalAmal(int total) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalString টি আমলের মধ্যে';
  }

  @override
  String get previousDay => 'আগের দিন';

  @override
  String get nextDay => 'পরের দিন';

  @override
  String get goToToday => 'আজকে যান';

  @override
  String get prayerProgress => 'নামাজের অগ্রগতি';

  @override
  String get fardComplete => 'ফরজ সম্পন্ন';

  @override
  String get prayerChecklist => 'নামাজ চেকলিস্ট';

  @override
  String get fard => 'ফরজ';

  @override
  String fardRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString রাকাত ফরজ';
  }

  @override
  String sunnahBeforeRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'আগের সুন্নাহ: $countString রাকাত';
  }

  @override
  String sunnahAfterRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'পরের সুন্নাহ: $countString রাকাত';
  }

  @override
  String witrRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'বিতর: $countString রাকাত';
  }

  @override
  String get onTime => 'সময়মতো';

  @override
  String get late => 'দেরি';

  @override
  String get kaza => 'কাজা';

  @override
  String get missed => 'মিসড';

  @override
  String get excused => 'ছাড়';

  @override
  String get prayerDayExcusedTitle => 'পুরো দিন ছাড়';

  @override
  String get prayerDayExcusedHint => 'পড়া হয়নি এমন সব ফরজ ছাড় হবে।';

  @override
  String get congregation => 'জামাত';

  @override
  String get alone => 'একা';

  @override
  String get prayed => 'পড়া হয়েছে';

  @override
  String get notApplicable => 'প্রযোজ্য নয়';

  @override
  String get jamaah => 'জামাত';

  @override
  String get fardPrayerTime => 'ফরজ নামাজের ওয়াক্ত';

  @override
  String get naflPrayerTime => 'নফল নামাজের ওয়াক্ত';

  @override
  String get forbiddenTime => 'নিষিদ্ধ সময়';

  @override
  String get tahajjudTime => 'তাহাজ্জুদ সময়';

  @override
  String get prayerSettingsTitle => 'নামাজ সেটিংস';

  @override
  String get jumuah => 'জুমুয়া';

  @override
  String get jumuahMode => 'শুক্রবার জুমুয়া মোড';

  @override
  String get jumuahTracking => 'শুক্রবার জুমুয়া ব্যবহার করুন';

  @override
  String get jumuahTrackingDescription =>
      'চালু থাকলে শুক্রবারের যোহর জুমুয়ায় বদলে যাবে এবং জুমুয়া, যোহর পড়েছি, মিসড ও ছাড় অপশন দেখাবে।';

  @override
  String get jumuahWithCongregation => 'জামাতে জুমুয়া';

  @override
  String get dhuhrPrayedInstead => 'যোহর পড়েছি';

  @override
  String get prayerTimes => 'নামাজের সময়';

  @override
  String get prayerTimesNotConfiguredTitle =>
      'নামাজের সময় এখনো সেট করা হয়নি। লোকেশন চালু করুন।';

  @override
  String get prayerTimesNotConfiguredSubtitle =>
      'সঠিক নামাজের সময় দেখতে লোকেশন চালু করুন বা ম্যানুয়ালি আপনার লোকেশন সেট করুন।';

  @override
  String get prayerTimesSetLocationButton => 'লোকেশন সেট করুন';

  @override
  String get prayerTimesUnavailable => 'নামাজের সময়ের জন্য লোকেশন দরকার';

  @override
  String get prayerTimesUnavailableDescription =>
      'নামাজের সময় দেখতে লোকেশন চালু করুন বা ম্যানুয়ালি আপনার লোকেশন সেট করুন।';

  @override
  String get prayerTimeSettingsTitle => 'নামাজের সময় সেটিংস';

  @override
  String get prayerTimeSettingsDescription =>
      'আপনার হিসাবের নিয়ম এবং আসরের নিয়ম বেছে নিন।';

  @override
  String get prayerTimeSettingsDefaultConcept =>
      'আপনি যদি এই হিসাবের পদ্ধতিগুলো সম্পর্কে নিশ্চিত না হন, তাহলে ডিফল্ট সেটিংস রাখাটাই সবচেয়ে ভালো।';

  @override
  String get prayerTimeSettingsAccuracyNote =>
      'আমরা নামাজের সময়কে আরও নির্ভুল এবং নির্ভরযোগ্য করার জন্য নিয়মিত কাজ করে যাচ্ছি।';

  @override
  String get prayerLocationLabel => 'লোকেশনের নাম';

  @override
  String get currentLocation => 'বর্তমান লোকেশন';

  @override
  String get latitude => 'অক্ষাংশ (Latitude)';

  @override
  String get longitude => 'দ্রাঘিমাংশ (Longitude)';

  @override
  String get latitudeInvalid => '-৯০ থেকে ৯০-এর মধ্যে অক্ষাংশ দিন';

  @override
  String get longitudeInvalid => '-১৮০ থেকে ১৮০-এর মধ্যে দ্রাঘিমাংশ দিন';

  @override
  String get calculationMethod => 'হিসাবের নিয়ম';

  @override
  String get asrRule => 'আসরের নিয়ম';

  @override
  String get highLatitudeRule => 'উচ্চ অক্ষাংশের নিয়ম';

  @override
  String get useCurrentLocation => 'বর্তমান লোকেশন ব্যবহার করুন';

  @override
  String get savePrayerTimeSettings => 'সময় সেভ করুন';

  @override
  String get prayerTimeSettingsSaved => 'নামাজের সময় সেটিংস সেভ হয়েছে';

  @override
  String get prayerSettingsSavedReminderUpdateFailed =>
      'সেটিংস সেভ হয়েছে, কিন্তু রিমাইন্ডার আপডেট করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get locationServicesDisabled => 'লোকেশন সার্ভিস বন্ধ আছে।';

  @override
  String get locationPermissionDenied => 'লোকেশন পারমিশন দেওয়া হয়নি।';

  @override
  String get locationPermissionDeniedForever =>
      'লোকেশন পারমিশন স্থায়ীভাবে বন্ধ। অ্যাপ সেটিংসে গিয়ে চালু করুন।';

  @override
  String get locationTimeout => 'লোকেশন আনতে সময় লেগে গেছে। আবার চেষ্টা করুন।';

  @override
  String get locationError => 'লোকেশন আনা যায়নি।';

  @override
  String get fetchingLocation => 'লোকেশন আনা হচ্ছে…';

  @override
  String get prayerTimeOffsetsTitle => 'সময় সমন্বয় (ইহতিয়াত)';

  @override
  String get prayerSettingsErrorInvalidLocation =>
      'এই লোকেশনের জন্য নামাজের সময় হিসাব করা যায়নি। সঠিক একটি লোকেশন বেছে নিন।';

  @override
  String get prayerTimeOffsetsDescription =>
      'হিসাব করা প্রতিটি সময়ের সাথে কত মিনিট যোগ হবে। বাংলাদেশ প্রিসেট ইসলামিক ফাউন্ডেশনের সময়সূচির সাথে মিলিয়ে ঠিক করা।';

  @override
  String get prayerOffsetPresetBangladesh => 'বাংলাদেশ (ইসলামিক ফাউন্ডেশন)';

  @override
  String get prayerOffsetPresetNone => 'কোনো সমন্বয় নয়';

  @override
  String prayerOffsetMinutes(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String get prayerOffsetSunriseHint =>
      'সূর্যোদয়ে ফজর শেষ হয়, তাই এটি আগে রাখাই নিরাপদ।';

  @override
  String get prayerOffsetDecrease => 'কমান';

  @override
  String get prayerOffsetIncrease => 'বাড়ান';

  @override
  String get prayerReminderWindowExpiringTitle =>
      'নামাজের রিমাইন্ডার চালু রাখুন';

  @override
  String get prayerReminderWindowExpiringBody =>
      'পরের দিনগুলোর নামাজের রিমাইন্ডার সেট করতে একবার অ্যাপটি খুলুন।';

  @override
  String get note => 'নোট';

  @override
  String prayerNoteTitle(String prayerName) {
    return '$prayerName নোট';
  }

  @override
  String get fajr => 'ফজর';

  @override
  String get dhuhr => 'যোহর';

  @override
  String get asr => 'আসর';

  @override
  String get maghrib => 'মাগরিব';

  @override
  String get isha => 'ইশা';

  @override
  String get addDhikr => 'জিকির যোগ করুন';

  @override
  String get editDhikr => 'জিকির সম্পাদনা করুন';

  @override
  String get dhikrName => 'জিকিরের নাম';

  @override
  String get dhikrNameRequired => 'জিকিরের নাম লিখুন';

  @override
  String get optionalTarget => 'টার্গেট সংখ্যা';

  @override
  String get dhikrSessionTargetOptional => 'সেশন টার্গেট (অপশনাল)';

  @override
  String get targetCount => 'টার্গেট';

  @override
  String get targetCountInvalid => 'পজিটিভ টার্গেট সংখ্যা লিখুন';

  @override
  String get dhikrProgress => 'জিকির অগ্রগতি';

  @override
  String get totalDhikrToday => 'আজকের মোট জিকির';

  @override
  String get dhikrList => 'জিকির তালিকা';

  @override
  String get dhikrCounter => 'জিকির কাউন্টার';

  @override
  String get addNewDhikr => 'নতুন জিকির যোগ করুন';

  @override
  String get addDhikrTitle => 'জিকির যুক্ত করুন';

  @override
  String get addDhikrSubtitle =>
      'আপনি কীভাবে নতুন জিকির যুক্ত করতে চান তা নির্বাচন করুন';

  @override
  String get createCustomDhikr => 'কাস্টম জিকির তৈরি করুন';

  @override
  String get createCustomDhikrDesc => 'প্রতিদিনের জন্য কাস্টম জিকির তৈরি করুন';

  @override
  String get addFromPresetsDescDhikr => 'সকাল, সন্ধ্যা, নামাজের পরের জিকির...';

  @override
  String get morning => 'সকাল';

  @override
  String get plusOne => '+১';

  @override
  String get reset => 'রিসেট';

  @override
  String get noTarget => 'টার্গেট নেই';

  @override
  String ofTarget(int target) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetString এর মধ্যে';
  }

  @override
  String ofTargetThisTime(String target) {
    return 'এই সময়ে $target এর মধ্যে';
  }

  @override
  String get noDhikrItems => 'এখনো কোনো জিকির নেই';

  @override
  String get addFirstDhikr =>
      'টার্গেট সংখ্যাসহ একটি জিকির যোগ করুন, তারপর প্রতিদিন এখান থেকে কাউন্ট করুন।';

  @override
  String get startFirstRemembrance => 'আপনার প্রথম জিকির শুরু করুন';

  @override
  String get addDhikrTargetBegin =>
      'একটি জিকির লক্ষ্য যুক্ত করুন এবং প্রশান্ত হৃদয়ে শুরু করুন।';

  @override
  String get addFirstDhikrButton => 'প্রথম জিকির যুক্ত করুন';

  @override
  String get progress => 'অগ্রগতি';

  @override
  String get dhikrCategoryTasbih => 'তাসবিহ';

  @override
  String get dhikrCategoryIstighfar => 'ইস্তিগফার';

  @override
  String get dhikrCategoryDurood => 'দরুদ';

  @override
  String get dhikrCategoryMorning => 'সকালের জিকির';

  @override
  String get dhikrCategoryEvening => 'সন্ধ্যার জিকির';

  @override
  String get removeDhikrTitle => 'জিকির রিমুভ করবেন?';

  @override
  String removeDhikrMessage(String dhikrName) {
    return '$dhikrName আপনার জিকির তালিকা থেকে রিমুভ করবেন? পুরোনো হিস্ট্রি নিরাপদ থাকবে।';
  }

  @override
  String get duaLibrary => 'দোয়া লাইব্রেরি';

  @override
  String get duaSearchHint => 'দোয়া, অর্থ বা সোর্স খুঁজুন...';

  @override
  String get allDuas => 'সব দোয়া';

  @override
  String get favoriteDuas => 'সেভ করা';

  @override
  String get duasAvailable => 'দোয়া';

  @override
  String get savedDuas => 'সেভ করা';

  @override
  String get source => 'সোর্স';

  @override
  String get transliteration => 'উচ্চারণ';

  @override
  String get meaning => 'অর্থ';

  @override
  String get banglaMeaning => 'বাংলা অর্থ';

  @override
  String get personalNote => 'ব্যক্তিগত নোট';

  @override
  String get addPersonalNote => 'আপনার নোট লিখুন';

  @override
  String get saveNote => 'নোট সেভ করুন';

  @override
  String get noDuasFound => 'কোনো দোয়া পাওয়া যায়নি';

  @override
  String get clearSearch => 'সার্চ মুছুন';

  @override
  String get favorite => 'দোয়া সেভ করুন';

  @override
  String get removeFavorite => 'সেভ থেকে সরান';

  @override
  String get addDuaToDailyAmal => 'দৈনিক আমলে যোগ করুন';

  @override
  String get duaAddedToDailyAmal => 'দৈনিক আমলে যোগ হয়েছে';

  @override
  String get duaMarkedCompletedToday =>
      'আজকের দৈনিক আমলে সম্পন্ন হিসেবে চিহ্নিত হলো';

  @override
  String get duaAlreadyInDailyAmal => 'আগেই দৈনিক আমলে আছে';

  @override
  String get addReading => 'পড়া যোগ করুন';

  @override
  String get editReading => 'পড়া সম্পাদনা করুন';

  @override
  String get readingPlanName => 'পড়ার পরিকল্পনার নাম';

  @override
  String get readingPlanNameRequired => 'একটি পাঠ্য পরিকল্পনার নাম লিখুন';

  @override
  String get readingProgress => 'পাঠের অগ্রগতি';

  @override
  String get readingHeaderSubtitle =>
      'আপনার কুরআন, হাদিস, তাফসির এবং ইসলামিক বই পড়ার অগ্রগতি ট্র্যাক করুন।';

  @override
  String get readingFocusSubtitle => 'জ্ঞানই আলো।';

  @override
  String get nextReading => 'পরবর্তী পড়া';

  @override
  String get plansCompleted => 'পরিকল্পনা সম্পন্ন';

  @override
  String get dailyReadingFocus => 'দৈনিক পাঠের ফোকাস';

  @override
  String get totalReadingToday => 'আজকের মোট পড়া';

  @override
  String get readingList => 'পড়ার তালিকা';

  @override
  String get addNewReading => 'নতুন পড়া যোগ করুন';

  @override
  String get addReadingTitle => 'পড়া যুক্ত করুন';

  @override
  String get addReadingSubtitle =>
      'আপনি কীভাবে আপনার পড়া ট্র্যাক করতে চান তা নির্বাচন করুন';

  @override
  String get createCustomReading => 'কাস্টম পড়া তৈরি করুন';

  @override
  String get createCustomReadingDesc =>
      'যেকোনো ইসলামিক বই বা পাঠ্য ট্র্যাক করুন';

  @override
  String get addFromPresetsDescReading => 'কুরআন, হাদিস, সিরাত, তাফসির...';

  @override
  String pagesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString পৃষ্ঠা',
      one: '১ পৃষ্ঠা',
    );
    return '$_temp0';
  }

  @override
  String get noReadingItems => 'এখনো কোনো পড়ার পরিকল্পনা নেই';

  @override
  String get addFirstReading =>
      'কুরআন, হাদিস, তাফসির বা বই পড়ার পরিকল্পনা যোগ করুন এবং এখানে প্রতিদিনের অগ্রগতি রাখুন।';

  @override
  String get completedValue => 'সম্পন্ন';

  @override
  String get completedValueRequired => 'সঠিক সম্পন্ন ভ্যালু লিখুন';

  @override
  String get targetValueInvalid => 'সঠিক টার্গেট ভ্যালু লিখুন';

  @override
  String get targetValue => 'টার্গেট';

  @override
  String get readingUnit => 'ইউনিট';

  @override
  String get readingType => 'পড়ার ধরন';

  @override
  String get sourceName => 'সোর্সের নাম';

  @override
  String get startReference => 'শুরুর রেফারেন্স';

  @override
  String get endReference => 'শেষ রেফারেন্স';

  @override
  String get durationMinutes => 'সময় মিনিটে';

  @override
  String get readingNote => 'পড়ার নোট';

  @override
  String get logReading => 'পড়া লগ করুন';

  @override
  String get updateProgress => 'আপডেট';

  @override
  String get removeReadingTitle => 'পড়ার পরিকল্পনা রিমুভ করবেন?';

  @override
  String removeReadingMessage(String readingName) {
    return '$readingName পড়ার তালিকা থেকে রিমুভ করবেন? পুরোনো হিস্ট্রি নিরাপদ থাকবে।';
  }

  @override
  String defaultTargetWithUnit(String value, String unit) {
    return 'ডিফল্ট টার্গেট: $value $unit';
  }

  @override
  String get optionalNote => 'নোট (ঐচ্ছিক)';

  @override
  String get sourceNameHint => 'যেমন: আল কুরআন, তাফসীর ইবনে কাসীর';

  @override
  String get startReferenceHint => 'যেমন: সূরা আল-বাকারাহ ১, পৃষ্ঠা ৩৫';

  @override
  String get pages => 'পৃষ্ঠা';

  @override
  String get minutes => 'মিনিট';

  @override
  String get ayah => 'আয়াত';

  @override
  String get surah => 'সুরা';

  @override
  String get juz => 'পারা';

  @override
  String get chapters => 'অধ্যায়';

  @override
  String get hadithCount => 'হাদিস';

  @override
  String get custom => 'কাস্টম';

  @override
  String get quran => 'কুরআন';

  @override
  String get hadith => 'হাদিস';

  @override
  String get tafsir => 'তাফসির';

  @override
  String get seerah => 'সিরাহ';

  @override
  String get islamicBook => 'ইসলামিক বই';

  @override
  String get addReflection => 'মুহাসাবা যোগ করুন';

  @override
  String get editReflection => 'মুহাসাবা সম্পাদনা করুন';

  @override
  String get reflectionName => 'মুহাসাবা আইটেমের নাম';

  @override
  String get reflectionNameRequired => 'মুহাসাবা আইটেমের নাম লিখুন';

  @override
  String get reflectionMode => 'মুহাসাবার ধরন';

  @override
  String get reflectionModeSelfControl => 'আত্মনিয়ন্ত্রণ';

  @override
  String get reflectionModeHabitResistance => 'অভ্যাস প্রতিরোধ';

  @override
  String get reflectionModeRepentance => 'তাওবা';

  @override
  String get reflectionModeGratitude => 'কৃতজ্ঞতা';

  @override
  String get reflectionModeDailyReview => 'দৈনন্দিন মূল্যায়ন';

  @override
  String get reflectionModeCustom => 'কাস্টম';

  @override
  String get reflectionIntention => 'নিয়ত';

  @override
  String get reflectionIntentionHint => 'যেমন: কথা বলার আগে রাগ নিয়ন্ত্রণ করা';

  @override
  String get defaultReflectionPrompt => 'ডিফল্ট মুহাসাবা প্রশ্ন';

  @override
  String get defaultReflectionPromptHint =>
      'যেমন: আজকে কী আমাকে উদ্বিগ্ন করেছে?';

  @override
  String get reflectionRoutineSlot => 'রুটিন স্লট';

  @override
  String get reflectionSetupHint =>
      'রিমাইন্ডার যোগ করতে আইটেম মেনু ব্যবহার করুন';

  @override
  String get privateByDefault => 'ডিফল্টরূপে ব্যক্তিগত';

  @override
  String get reflectionEmptySubtitle =>
      'আপনার আত্মশুদ্ধি এবং দৈনন্দিন মূল্যায়নের যাত্রা শুরু করুন।';

  @override
  String get reflectionTrigger => 'কী কারণে এমন হলো?';

  @override
  String get reflectionTriggerHint => 'যেমন: একঘেয়েমি, চাপ, রাগ';

  @override
  String get reflectionResponse => 'আপনি কীভাবে প্রতিক্রিয়া দেখিয়েছেন?';

  @override
  String get reflectionResponseHint =>
      'যেমন: খারাপ লাগছিল কিন্তু নিজেকে সামলে নিয়েছি';

  @override
  String get reflectionRepentance => 'তাওবা বা দোয়া';

  @override
  String get reflectionRepentanceHint =>
      'যেমন: আস্তাগফিরুল্লাহ, শক্তি প্রার্থনা';

  @override
  String get reflectionNextPlan => 'পরেরবারের পরিকল্পনা';

  @override
  String get reflectionNextPlanHint => 'যেমন: চাপের সময় ফোন দূরে রাখব';

  @override
  String get additionalPrivateNote => 'অতিরিক্ত ব্যক্তিগত নোট';

  @override
  String get statusRequired => 'স্ট্যাটাস দেওয়া আবশ্যক';

  @override
  String get reflectionProgress => 'মুহাসাবা অগ্রগতি';

  @override
  String get supportiveReflectionToday => 'আজকের সহায়ক মুহাসাবা';

  @override
  String supportiveReflectionCount(int value, int total) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'আজ $valueString/$totalStringটি সহায়ক মুহাসাবা';
  }

  @override
  String get reflectionList => 'মুহাসাবা তালিকা';

  @override
  String get noReflectionItems => 'এখনো কোনো মুহাসাবা আইটেম নেই';

  @override
  String get addFirstReflection =>
      'নিজের উন্নতির একটি ব্যক্তিগত ক্ষেত্র যোগ করুন এবং রহমত-কেন্দ্রিক নোট রাখুন।';

  @override
  String get moreOptions => 'আরও অপশন';

  @override
  String get logReflection => 'মুহাসাবা লগ করুন';

  @override
  String get privateReflectionHint =>
      'এটি ব্যক্তিগত লোকাল-ফার্স্ট মুহাসাবা ডেটা। নোটকে বাস্তবসম্মত এবং রহমত-কেন্দ্রিক রাখুন।';

  @override
  String get reflectionStatus => 'মুহাসাবা স্ট্যাটাস';

  @override
  String get resistanceCount => 'যতবার সংযম করেছেন';

  @override
  String get privateNote => 'ব্যক্তিগত নোট';

  @override
  String get removeReflectionTitle => 'মুহাসাবা আইটেম রিমুভ করবেন?';

  @override
  String removeReflectionMessage(String reflectionName) {
    return '$reflectionName মুহাসাবা তালিকা থেকে রিমুভ করবেন? পুরোনো হিস্ট্রি নিরাপদ থাকবে।';
  }

  @override
  String get muhasabahStrugglesTab => 'সংগ্রাম';

  @override
  String get muhasabahGratitudeTab => 'কৃতজ্ঞতা / নেয়ামত';

  @override
  String get muhasabahDailyReflectionTab => 'দৈনন্দিন মুহাসাবাহ';

  @override
  String get muhasabahSelfCorrectionTab => 'আত্মসংশোধন';

  @override
  String get muhasabahMood => 'মেজাজ / আধ্যাত্মিক অবস্থা';

  @override
  String get muhasabahShortNote => 'সংক্ষিপ্ত নোট';

  @override
  String get muhasabahSaveReflection => 'মুহাসাবাহ সংরক্ষণ করুন';

  @override
  String get muhasabahDeeperReflection => 'বিস্তারিত মুহাসাবাহ যুক্ত করুন';

  @override
  String get muhasabahLessonsLearned => 'শিক্ষণীয় বিষয়';

  @override
  String get muhasabahGoodDeeds => 'নেক আমল';

  @override
  String get muhasabahMistakesNoticed => 'ভুলত্রুটি';

  @override
  String get muhasabahPrivateNote => 'গোপন নোট';

  @override
  String get muhasabahMistakeOrSin => 'ভুল / গুনাহ';

  @override
  String get muhasabahCorrectionAction => 'সংশোধনের উপায়';

  @override
  String get muhasabahSavePrivately => 'গোপনে সংরক্ষণ করুন';

  @override
  String get muhasabahMoreDetails => 'আরও বিস্তারিত যুক্ত করুন';

  @override
  String get muhasabahWhatHappened => 'কী হয়েছিল?';

  @override
  String get muhasabahWhyHappened => 'কেন হয়েছিল?';

  @override
  String get muhasabahTargetAmount => 'লক্ষ্যমাত্রা';

  @override
  String get muhasabahCompletedAmount => 'সম্পন্ন পরিমাণ';

  @override
  String get muhasabahPreventionPlan => 'প্রতিরোধ পরিকল্পনা';

  @override
  String get muhasabahPendingCorrections => 'অপেক্ষমাণ সংশোধন';

  @override
  String get muhasabahRecentHistory => 'সাম্প্রতিক ইতিহাস';

  @override
  String get muhasabahMarkDone => 'সম্পন্ন হিসেবে চিহ্নিত করুন';

  @override
  String get muhasabahPlanned => 'পরিকল্পিত';

  @override
  String get muhasabahDone => 'সম্পন্ন';

  @override
  String get muhasabahSkipped => 'বাদ দেওয়া হয়েছে';

  @override
  String get logGratitude => 'কৃতজ্ঞতা লিখুন';

  @override
  String get gratitudeProgress => 'কৃতজ্ঞতার অগ্রগতি';

  @override
  String gratitudeLoggedCount(int value, int total) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'আজকে $valueString/$totalStringটি নেয়ামত লিখা হয়েছে';
  }

  @override
  String get logged => 'লিপিবদ্ধ';

  @override
  String get whatGratefulFor => 'আজকে আপনি কিসের জন্য কৃতজ্ঞ?';

  @override
  String get howExpressedGratitude => 'আপনি কীভাবে কৃতজ্ঞতা প্রকাশ করেছেন?';

  @override
  String get howExpressedHint =>
      'যেমন: আলহামদুলিল্লাহ বলেছেন, কোনো ভালো কাজ করেছেন';

  @override
  String get blessingsRealized => 'কী শিক্ষা পেলেন বা অনুধাবন করলেন';

  @override
  String get blessingsRealizedHint =>
      'যেমন: সন্তুষ্টি অনুভব করেছি, শান্তি লক্ষ্য করেছি';

  @override
  String get gratitudeNoteHint => 'একটি নিয়ামত বা কৃতজ্ঞতার কথা লিখুন...';

  @override
  String get notMarked => 'বাকি';

  @override
  String get cleanDay => 'পরিষ্কার দিন';

  @override
  String get resisted => 'সংযম করেছেন';

  @override
  String get struggled => 'কষ্ট হয়েছে';

  @override
  String get repented => 'তাওবা করেছেন';

  @override
  String get needsReflection => 'ভাবনার প্রয়োজন';

  @override
  String get reminder => 'রিমাইন্ডার';

  @override
  String get snoozeFiveMins => 'স্নুজ (৫ মিনিট)';

  @override
  String get snoozeTenMins => 'স্নুজ (১০ মিনিট)';

  @override
  String get dismissAlarm => 'অ্যালার্ম বন্ধ করুন';

  @override
  String get snoozeAction => 'স্নুজ';

  @override
  String get dismissAction => 'বন্ধ করুন';

  @override
  String get addReminder => 'রিমাইন্ডার যোগ করুন';

  @override
  String get editReminder => 'রিমাইন্ডার সম্পাদনা করুন';

  @override
  String get removeReminder => 'রিমাইন্ডার সরান';

  @override
  String get reminderTime => 'রিমাইন্ডারের সময়';

  @override
  String get repeatDays => 'কোন দিনগুলোতে';

  @override
  String get everyDay => 'প্রতিদিন';

  @override
  String get reminderSaved => 'রিমাইন্ডার সেভ হয়েছে';

  @override
  String get reminderRemoved => 'রিমাইন্ডার সরানো হয়েছে';

  @override
  String get reminderBlocked => 'নোটিফিকেশনের অনুমতি এখনো দেওয়া নেই।';

  @override
  String get reminderType => 'রিমাইন্ডার ধরন';

  @override
  String get fixedTime => 'নির্দিষ্ট সময়';

  @override
  String get beforePrayer => 'নামাযের আগে';

  @override
  String get afterPrayer => 'নামাযের পরে';

  @override
  String get prayerAnchor => 'নামায';

  @override
  String offsetMinutes(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString মিনিট';
  }

  @override
  String get prayerFajr => 'ফজর';

  @override
  String get prayerDhuhr => 'যোহর';

  @override
  String get prayerAsr => 'আসর';

  @override
  String get prayerMaghrib => 'মাগরিব';

  @override
  String get prayerIsha => 'ইশা';

  @override
  String get prayerNotAvailable =>
      'নামাযের সময় পাওয়া যাচ্ছে না। নামাযের সময় সেট হলে রিমাইন্ডার সক্রিয় হবে।';

  @override
  String reminderPreviewTime(String time) {
    return '~$time আজ';
  }

  @override
  String get reminderNoLocationPreview =>
      'সঠিক নামাজ-ভিত্তিক রিমাইন্ডার দেখতে লোকেশন চালু করুন বা ম্যানুয়ালি সেট করুন।';

  @override
  String get mercyProgress => 'রহমত-কেন্দ্রিক অগ্রগতি';

  @override
  String get reportsMercyNote =>
      'এই রিপোর্ট ব্যক্তিগত ধারাবাহিকতার জন্য, আধ্যাত্মিক বিচার নয়।';

  @override
  String get consistency => 'ধারাবাহিকতা';

  @override
  String get thisWeek => 'এই সপ্তাহ';

  @override
  String get thisMonth => 'এই মাস';

  @override
  String get activeDays => 'সক্রিয় দিন';

  @override
  String get bestStretch => 'সেরা ধারাবাহিকতা';

  @override
  String get comebackStreak => 'কামব্যাক স্ট্রিক';

  @override
  String get noReportTarget => 'এখনো কোনো সক্রিয় লক্ষ্য নেই';

  @override
  String reportMetricValue(String completed, String total) {
    return '$completed / $total';
  }

  @override
  String daysCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString দিন';
  }

  @override
  String bestStretchValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সেরা ধারাবাহিকতা: $countString দিন';
  }

  @override
  String get cancel => 'বাতিল';

  @override
  String get save => 'সেভ';

  @override
  String get failedToSavePrayer => 'নামাজের তথ্য সেভ করতে ব্যর্থ হয়েছে';

  @override
  String get dhikrCountSaveFailed =>
      'গণনা সেভ হয়নি। আগের দিনের হিসাব শুধু ৭ দিন পর্যন্ত বদলানো যায়।';

  @override
  String get typingMissionVerificationFailed => 'যাচাইকরণ ব্যর্থ হয়েছে।';

  @override
  String get typingMissionRetryVerification => 'আবার চেষ্টা করুন';

  @override
  String get typingMissionTitle => 'টাইপিং মিশন';

  @override
  String get typingMissionPrompt =>
      'অ্যালার্ম বন্ধ করতে নিচের লেখাটি ইংরেজি অক্ষরে হুবহু টাইপ করুন:';

  @override
  String get kazaManager => 'কাজা ম্যানেজার';

  @override
  String get kazaManagerSubtitle =>
      'ধাপে ধাপে মিস হওয়া নামাজের কাজা আদায় করুন।';

  @override
  String get kazaTotalPending => 'মোট বাকি';

  @override
  String kazaPendingPrayers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি নামাজ';
  }

  @override
  String get kazaAllClear => 'সব পরিষ্কার';

  @override
  String get kazaAllClearSubtitle => 'কোনো কাজা নামাজ বাকি নেই।';

  @override
  String get kazaTodayMakeup => 'আজকের কাজা';

  @override
  String get kazaDateMakeup => 'এই তারিখের কাজা';

  @override
  String get kazaPendingLabel => 'বাকি';

  @override
  String get kazaCompletedLabel => 'মোট আদায়';

  @override
  String get kazaTodayLabel => 'আজ';

  @override
  String get kazaDailyTarget => 'দৈনিক লক্ষ্য';

  @override
  String get kazaNoDailyTarget => 'কোনো লক্ষ্য নেই';

  @override
  String get kazaEditPending => 'বাকি সংখ্যা সম্পাদনা করুন';

  @override
  String get kazaEditTarget => 'দৈনিক লক্ষ্য সম্পাদনা করুন';

  @override
  String get kazaPendingCount => 'বাকি কাজা নামাজের সংখ্যা';

  @override
  String get kazaDailyTargetHint => 'প্রতিদিন কতটি কাজা (ঐচ্ছিক)';

  @override
  String get kazaEstimate => 'অগ্রগতির আনুমানিক হিসাব';

  @override
  String kazaEstimateDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    return 'লক্ষ্য অনুযায়ী ~$daysString দিন';
  }

  @override
  String get kazaEstimateNoTarget =>
      'আনুমানিক হিসাব দেখতে দৈনিক লক্ষ্য নির্ধারণ করুন';

  @override
  String get kazaEncouragement =>
      'প্রতিটি কাজা আদায় শান্তির দিকে একটি পদক্ষেপ। একটি করে এগিয়ে যান।';

  @override
  String get kazaCountInvalid => '০ বা ধনাত্মক সংখ্যা দিন';

  @override
  String get kazaTargetInvalid => 'ধনাত্মক সংখ্যা দিন বা খালি রাখুন';

  @override
  String get kazaNoPrayersTitle => 'এই তারিখে কোনো কাজা নেই';

  @override
  String get kazaNoPrayersSubtitle =>
      'আলহামদুলিল্লাহ। এই তারিখে কাজা আদায় করার মতো কোনো মিসড নামাজ নেই।';

  @override
  String get kazaSelectedDay => 'নির্বাচিত দিন';

  @override
  String get kazaLifetime => 'সর্বমোট';

  @override
  String get kazaRemaining => 'করতে হবে';

  @override
  String get kazaDone => 'আদায় হয়েছে';

  @override
  String get kazaMarkDone => 'কাজা আদায় হয়েছে';

  @override
  String get reminders => 'রিমাইন্ডার';

  @override
  String get remindersSubtitle => 'আপনার সব নোটিফিকেশন একজায়গায়।';

  @override
  String get noRemindersYet => 'কোনো রিমাইন্ডার নেই';

  @override
  String get noRemindersDescription =>
      'যেকোনো আমল, জিকির, পাঠ বা দোয়া থেকে রিমাইন্ডার যোগ করুন।';

  @override
  String get routines => 'রুটিন';

  @override
  String get routinesSubtitle =>
      'দিনের সময় অনুযায়ী আমল, জিকির, পাঠ ও আত্মপর্যালোচনা সাজান।';

  @override
  String get noRoutinesYet => 'কোনো রুটিনে আইটেম নেই';

  @override
  String get noRoutinesDescription =>
      'যেকোনো আমল, জিকির, পাঠ বা আত্মপর্যালোচনা আইটেম খুলে রুটিন স্লটে যুক্ত করুন।';

  @override
  String get routineSlotLabel => 'রুটিন স্লট';

  @override
  String get routineSlotNone => 'কোনোটি নয়';

  @override
  String get routineSlotAfterFajr => 'ফজরের পর';

  @override
  String get routineSlotMorning => 'সকাল';

  @override
  String get routineSlotAfterAsr => 'আসরের পর';

  @override
  String get routineSlotAfterMaghrib => 'মাগরিবের পর';

  @override
  String get routineSlotBeforeSleep => 'ঘুমানোর আগে';

  @override
  String get routineSlotFriday => 'শুক্রবার';

  @override
  String get routineSlotTahajjud => 'তাহাজ্জুদ';

  @override
  String get routineSlotAfterJumuah => 'জুমুআর পর';

  @override
  String get routineSlotAfterDhuhr => 'জোহরের পর';

  @override
  String get assignToRoutine => 'রুটিনে যোগ করুন';

  @override
  String routineCurrentlyIn(String slots) {
    return 'বর্তমানে $slots-এ রয়েছে';
  }

  @override
  String routineSlotAssigned(String slot) {
    return '$slot-এ যোগ করা হয়েছে';
  }

  @override
  String get routineSlotRemoved => 'রুটিন থেকে সরানো হয়েছে';

  @override
  String get removeFromRoutine => 'রুটিন থেকে সরান';

  @override
  String get removeFromRoutineConfirm =>
      'আপনি কি নিশ্চিতভাবে এই আইটেমটি রুটিন থেকে সরাতে চান?';

  @override
  String get noItemsInRoutineSlot => 'এই স্লটে এখনো কোনো আইটেম নেই';

  @override
  String get assignRoutineSlotHint =>
      'আমল, জিকির, পাঠ বা আত্মপর্যালোচনা থেকে আইটেম যুক্ত করুন';

  @override
  String get todaysRoutine => 'আজকের রুটিন';

  @override
  String get routineFocusSubtitle =>
      'ছোট কিন্তু ধারাবাহিক পদক্ষেপেই দিনটি সুন্দর গড়ে ওঠে।';

  @override
  String routineCompletedCount(String completed, String total) {
    return '$completed/$total সম্পন্ন';
  }

  @override
  String routineSlotDoneCount(String completed, String total) {
    return '$completed/$total সম্পন্ন';
  }

  @override
  String get routineTimeline => 'রুটিন টাইমলাইন';

  @override
  String get routineItemPending => 'বাকি';

  @override
  String get routineItemDone => 'সম্পন্ন';

  @override
  String routineSlotProgress(String percent) {
    return '$percent% সম্পন্ন';
  }

  @override
  String get routineProgress => 'রুটিন অগ্রগতি';

  @override
  String get undo => 'পূর্বাবস্থায় ফিরান';

  @override
  String get routineActionUpdate => 'আপডেট';

  @override
  String get routineActionLog => 'লগ';

  @override
  String get routineActionCount => '+১';

  @override
  String get settingsAppearanceTitle => 'চেহারা ও থিম';

  @override
  String get settingsAppearanceDescription =>
      'আপনার ভিজ্যুয়াল পছন্দ কাস্টমাইজ করুন।';

  @override
  String get settingsThemeLightTitle => 'আইএএম লাইট';

  @override
  String get settingsThemeLightDescription =>
      'উষ্ণ অ্যাকসেন্ট সহ পরিষ্কার, হালকা ডিজাইন।';

  @override
  String get settingsThemeDarkTitle => 'আইএএম ডার্ক';

  @override
  String get settingsThemeDarkDescription =>
      'প্রিমিয়াম, বিভ্রান্তিমুক্ত ডার্ক অভিজ্ঞতা।';

  @override
  String get settingsLanguageTitle => 'ভাষা';

  @override
  String get settingsLanguageDescription =>
      'আপনার পছন্দের অ্যাপ্লিকেশন ভাষা নির্বাচন করুন।';

  @override
  String get settingsLanguageSystem => 'সিস্টেম ডিফল্ট';

  @override
  String get settingsLanguageSystemDescription => 'ডিভাইসের ভাষা অনুসরণ করুন।';

  @override
  String get settingsLanguageEnglish => 'ইংরেজি';

  @override
  String get settingsLanguageEnglishDescription =>
      'স্ট্যান্ডার্ড ইংরেজি লেআউট।';

  @override
  String get settingsLanguageBangla => 'বাংলা';

  @override
  String get settingsLanguageBanglaDescription => 'বাংলা ভাষায় ট্র্যাক করুন।';

  @override
  String get settingsPrayerTitle => 'নামাজের সময় নির্ধারণ';

  @override
  String get settingsPrayerDescription =>
      'আপনার অবস্থান এবং সময় হিসাব পদ্ধতি পরিচালনা করুন।';

  @override
  String get settingsPrayerManage => 'পরিচালনা করুন';

  @override
  String get settingsPrayerLocationNotSet => 'অবস্থান নির্ধারিত নেই';

  @override
  String get hijriAdjustTitle => 'হিজরি তারিখ';

  @override
  String get hijriAdjustDescription =>
      'আপনার অবস্থানের চাঁদ দেখা অনুযায়ী নিজে থেকেই ঠিক হয়। আপনার এলাকায় ঘোষিত তারিখের সাথে না মিললে এক দিন আগে বা পরে সরিয়ে নিন।';

  @override
  String get hijriAdjustAuto => 'স্বয়ংক্রিয় (অবস্থান অনুযায়ী)';

  @override
  String get hijriAdjustPlus1 => '১ দিন এগিয়ে নেওয়া হয়েছে';

  @override
  String get hijriAdjustPlus2 => '২ দিন এগিয়ে নেওয়া হয়েছে';

  @override
  String get hijriAdjustMinus1 => '১ দিন পিছিয়ে নেওয়া হয়েছে';

  @override
  String get hijriAdjustMinus2 => '২ দিন পিছিয়ে নেওয়া হয়েছে';

  @override
  String get hijriAdjustEarlierTooltip => 'এক দিন পিছিয়ে নিন';

  @override
  String get hijriAdjustLaterTooltip => 'এক দিন এগিয়ে নিন';

  @override
  String get hijriAdjustReset => 'স্বয়ংক্রিয়তে ফিরিয়ে নিন';

  @override
  String get settingsRemindersTitle => 'রিমাইন্ডার সেটিংস';

  @override
  String get settingsDuroodIstighfarTitle => 'দরুদ ও ইস্তিগফার রিমাইন্ডার';

  @override
  String get settingsRemindersDescription =>
      'নামাজ, আমল, জিকির, দোয়া এবং কাস্টম রিমাইন্ডার পরিচালনা করুন।';

  @override
  String get settingsRemindersManageTitle => 'রিমাইন্ডার পরিচালনা করুন';

  @override
  String get settingsPrivacyDataTitle => 'গোপনীয়তা ও ডেটা';

  @override
  String get settingsPrivacyDataDescription =>
      'আপনার ব্যক্তিগত ডেটা কীভাবে সুরক্ষিত থাকে তা জানুন।';

  @override
  String get settingsLocalFirstTitle => 'লোকাল-ফার্স্ট ডেটা স্টোরেজ';

  @override
  String get settingsLocalFirstDescription =>
      'আপনাদের ব্যক্তিগত ট্র্যাকিং ডেটা এবং প্রতিফলন লগ এই ডিভাইসেই থাকবে। নামাজের সময় সেটআপ করার জন্য আপনাদের অবস্থান শুধুমাত্র গণনা এবং সময় নির্ধারণের ক্ষেত্রে ব্যবহার করা হতে পারে।';

  @override
  String get settingsDangerZoneTitle => 'ডেঞ্জার জোন';

  @override
  String get settingsResetOnboardingConfirmTitle => 'অনবোর্ডিং রিসেট করবেন?';

  @override
  String get settingsResetOnboardingConfirmMessage =>
      'এটি আপনাকে প্রথমবার সেটআপের প্রবাহ পুনরায় দেখাবে। আপনার বিদ্যমান লগ এবং ট্র্যাকার সংরক্ষিত থাকবে, তবে অনবোর্ডিং আবার সম্পন্ন করতে হবে।';

  @override
  String get settingsCancel => 'বাতিল';

  @override
  String get settingsReset => 'রিসেট';

  @override
  String get timePicker_selectTime => 'সময় নির্বাচন করুন';

  @override
  String get timePicker_cancel => 'বাতিল';

  @override
  String get timePicker_confirm => 'নিশ্চিত করুন';

  @override
  String get timePicker_analog => 'অ্যানালগ';

  @override
  String get timePicker_digital => 'ডিজিটাল';

  @override
  String get timePicker_analogTitle => 'অ্যানালগ ঘড়ি';

  @override
  String get timePicker_digitalTitle => 'ডিজিটাল ঘড়ি';

  @override
  String get timePicker_analogDescription =>
      'ক্লাসিক গোল ঘড়ির মতো সময় নির্বাচন পদ্ধতি।';

  @override
  String get timePicker_digitalDescription =>
      'আধুনিক চাকা-ভিত্তিক ডিজিটাল সময় নির্বাচন পদ্ধতি।';

  @override
  String get timePicker_chooseStyle => 'সময় নির্বাচনের ধরন';

  @override
  String get timePicker_chooseStyleDescription =>
      'অ্যাপজুড়ে কীভাবে সময় নির্বাচন করতে চান তা বেছে নিন।';

  @override
  String get timePicker_preview => 'প্রিভিউ';

  @override
  String get timePicker_demo => 'ডেমো';

  @override
  String get timePicker_selected => 'নির্বাচিত';

  @override
  String get timePicker_select => 'নির্বাচন করুন';

  @override
  String get timePicker_currentPreference => 'বর্তমান পছন্দ';

  @override
  String get more => 'আরও';

  @override
  String get moreSections => 'অন্যান্য সেকশন';

  @override
  String get moreSectionsSubtitle => 'ট্র্যাকারের অন্যান্য অংশে দ্রুত যান।';

  @override
  String get close => 'বন্ধ করুন';

  @override
  String get statsLabel => 'পরিসংখ্যান ও অগ্রগতি';

  @override
  String get statsSubtitle => 'দৈনিক, সাপ্তাহিক, মাসিক ও ক্যালেন্ডার বিশ্লেষণ';

  @override
  String get statsModeToday => 'আজ';

  @override
  String get statsModeWeek => 'সপ্তাহ';

  @override
  String get statsModeMonth => 'মাস';

  @override
  String get statsModeCalendar => 'ক্যালেন্ডার';

  @override
  String get statsCalendarProgress => 'ক্যালেন্ডার অগ্রগতি';

  @override
  String get statsCalendarSubtitle => 'একটি দিন ট্যাপ করুন প্রতিফলন দেখতে';

  @override
  String get statsMonthlySubtitle => 'মাসিক ধারাবাহিকতার একটি শান্ত দৃশ্য';

  @override
  String get statsOverallProgress => 'সার্বিক অগ্রগতি';

  @override
  String get statsCompleted => 'সম্পন্ন';

  @override
  String get statsPartial => 'আংশিক';

  @override
  String get statsMissed => 'মিস হয়েছে';

  @override
  String get statsNotMarked => 'চিহ্নিত নয়';

  @override
  String get statsLogged => 'নথিভুক্ত';

  @override
  String get statsEmpty => 'খালি';

  @override
  String get statsPerfectDay => 'নিখুঁত দিন';

  @override
  String get statsProductiveDay => 'উৎপাদনশীল দিন';

  @override
  String get statsPartialDay => 'আংশিক দিন';

  @override
  String get statsLoggedDay => 'নথিভুক্ত দিন';

  @override
  String get statsEmptyDay => 'খালি দিন';

  @override
  String get statsNoRecordsForDay => 'এই দিনের কোনো রেকর্ড নেই';

  @override
  String get statsCalendarGrowthHint =>
      'আপনার দৈনন্দিন আমল ট্র্যাক করার সাথে সাথে ক্যালেন্ডার বাড়তে থাকবে';

  @override
  String get statsEmptyStateMessage =>
      'আপনার অগ্রগতি এখানে প্রদর্শিত হবে যখন আপনি নামাজ, আমল, জিকির, রিডিং বা মুহাসাবা ট্র্যাক করা শুরু করবেন।';

  @override
  String statsHeaderSubtitle(String date) {
    return 'আপনার নামাজ, আমল, জিকির, পাঠ ও প্রতিফলনের যাত্রা ট্র্যাক করুন · $date';
  }

  @override
  String get statsHeroTodayTitle => 'আজকের আমল যাত্রা';

  @override
  String get statsHeroWeekTitle => 'এই সপ্তাহের ধারাবাহিকতা';

  @override
  String get statsHeroMonthTitle => 'মাসিক অগ্রগতি';

  @override
  String statsTargetsCompleted(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetStringটির মধ্যে $completedStringটি লক্ষ্য সম্পন্ন';
  }

  @override
  String statsActiveDaysOutOf(int active, int total) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalString দিনের মধ্যে $activeString দিন সক্রিয়';
  }

  @override
  String statsActiveDaysThisMonth(int active) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);

    return 'এই মাসে $activeString দিন সক্রিয়';
  }

  @override
  String statsProgressCompletedPercent(int percent, String message) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString% সম্পন্ন। $message';
  }

  @override
  String statsCurrentStreakDays(int count, String message) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'বর্তমান ধারাবাহিকতা: $countString দিন। $message';
  }

  @override
  String statsBestStreakDays(int count, String message) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সেরা ধারাবাহিকতা: $countString দিন। $message';
  }

  @override
  String statsDaysCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString দিন';
  }

  @override
  String statsStrongestSection(String period, String section) {
    return '$period আপনার সবচেয়ে শক্তিশালী সেকশন ছিল $section।';
  }

  @override
  String statsProgressDays(int activeDays, String period) {
    final intl.NumberFormat activeDaysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeDaysString = activeDaysNumberFormat.format(activeDays);

    String _temp0 = intl.Intl.pluralLogic(
      activeDays,
      locale: localeName,
      other: '$period আপনি $activeDaysString দিন অগ্রগতি করেছেন।',
      one: '$period আপনি ১ দিন অগ্রগতি করেছেন।',
    );
    return '$_temp0';
  }

  @override
  String get statsPeriodToday => 'আজ';

  @override
  String get statsPeriodThisWeek => 'এই সপ্তাহে';

  @override
  String get statsPeriodThisMonth => 'এই মাসে';

  @override
  String get statsPreviousDay => 'আগের দিন';

  @override
  String get statsPreviousWeek => 'আগের সপ্তাহ';

  @override
  String get statsPreviousMonth => 'আগের মাস';

  @override
  String get statsNextDay => 'পরের দিন';

  @override
  String get statsNextWeek => 'পরের সপ্তাহ';

  @override
  String get statsNextMonth => 'পরের মাস';

  @override
  String get statsGentleDayLook => 'এই দিনের একটি কোমল পর্যালোচনা';

  @override
  String get statsWeeklyRhythm => 'সপ্তাহজুড়ে আপনার ছন্দ';

  @override
  String get statsEncouragementPerfect =>
      'পুরো দিনটি যত্নে পূর্ণ ছিল। আল্লাহ ধারাবাহিক রাখুন।';

  @override
  String get statsEncouragementStrong =>
      'শক্ত ছন্দ তৈরি হচ্ছে। কোমলভাবে চালিয়ে যান।';

  @override
  String get statsEncouragementPartial =>
      'প্রতিটি চিহ্নিত পদক্ষেপ গুরুত্বপূর্ণ। স্বস্তিতে চালিয়ে যান।';

  @override
  String get statsEncouragementStartSmall =>
      'একটি ছোট আমল দিয়ে শুরু করুন। দিন এখনো খোলা আছে।';

  @override
  String get statsStartSmallToday => 'আজ একটি ছোট আমল দিয়ে শুরু করুন।';

  @override
  String get statsOpenTarget => 'খোলা লক্ষ্য';

  @override
  String get statsTarget => 'লক্ষ্য';

  @override
  String get statsSelectedDayDetail => 'নির্বাচিত দিনের বিস্তারিত';

  @override
  String get statsPrivateReflectionHidden =>
      'ব্যক্তিগত প্রতিফলনের নোট এখানে দেখানো হয় না।';

  @override
  String get statsNoKazaRecordForDay => 'এই দিনের কোনো কাজা রেকর্ড নেই।';

  @override
  String get statsNothingTargetedForDay => 'এই দিনের জন্য কোনো লক্ষ্য নেই।';

  @override
  String get statsLoadingYourData => 'আপনার ডেটা লোড হচ্ছে…';

  @override
  String get statsSomethingWentWrong => 'কিছু ভুল হয়েছে';

  @override
  String get statsCompletedLowercase => 'সম্পন্ন';

  @override
  String get statsCurrentStreak => 'বর্তমান ধারাবাহিকতা';

  @override
  String get statsBestStreak => 'সেরা ধারাবাহিকতা';

  @override
  String statsCompletedOfTarget(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$targetStringটির মধ্যে $completedStringটি সম্পন্ন';
  }

  @override
  String get statsSectionPrayer => 'নামাজ';

  @override
  String get statsSectionDailyAmal => 'দৈনিক আমল';

  @override
  String get statsSectionDhikr => 'জিকির';

  @override
  String get statsSectionReading => 'পাঠ';

  @override
  String get statsSectionReflection => 'প্রতিফলন';

  @override
  String get statsSectionKaza => 'কাজা';

  @override
  String get statsSeparate => 'আলাদা';

  @override
  String get statsDailyActivity => 'দৈনিক কার্যকলাপ';

  @override
  String get statsThisWeek => 'এই সপ্তাহ';

  @override
  String get statsNone => 'কোনোটি নয়';

  @override
  String get statsFull => 'পূর্ণ';

  @override
  String get statsFard => 'ফরজ';

  @override
  String get statsPunctuality => 'সময়নিষ্ঠতা';

  @override
  String get statsJamaat => 'জামাত';

  @override
  String get statsSunnah => 'সুন্নাহ';

  @override
  String get statsBefore => 'আগে';

  @override
  String get statsAfter => 'পরে';

  @override
  String get statsWitr => 'বিতর';

  @override
  String statsStatusWithLabel(String label, String status) {
    return '$label: $status';
  }

  @override
  String get statsPrivateReflection => 'ব্যক্তিগত প্রতিফলন';

  @override
  String get statsReflectionCheckIn => 'প্রতিফলন চেক-ইন';

  @override
  String statsIntensityOutOfFive(int intensity) {
    final intl.NumberFormat intensityNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String intensityString = intensityNumberFormat.format(intensity);

    return 'তীব্রতা: $intensityString/৫';
  }

  @override
  String statsResistanceCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString বার সংযম';
  }

  @override
  String get statsDetailsArePrivate => 'বিস্তারিত ব্যক্তিগত';

  @override
  String statsSessionsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString সেশন';
  }

  @override
  String statsPagesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString পৃষ্ঠা';
  }

  @override
  String statsMinutesShort(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString মিনিট';
  }

  @override
  String get statsGunahKaza => 'গুনাহ / কাজা';

  @override
  String statsPrayersCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString নামাজ';
  }

  @override
  String get statsTimesUnit => 'বার';

  @override
  String get statsOvercome => 'কাটিয়ে উঠেছেন';

  @override
  String get homeGreeting => 'আস-সালামু আলাইকুম';

  @override
  String get homeArabicGreeting => 'السَّلَامُ عَلَيْكُمْ';

  @override
  String get homeGreetingMorning => 'শুভ সকাল';

  @override
  String get homeGreetingAfternoon => 'শুভ দুপুর';

  @override
  String get homeGreetingEvening => 'শুভ সন্ধ্যা';

  @override
  String get homeGreetingNight => 'শুভ রাত্রি';

  @override
  String get homeSubtitleMorning => 'আজকের দিনটি আন্তরিকতা দিয়ে শুরু করুন।';

  @override
  String get homeSubtitleAfternoon => 'ধারাবাহিকতা বজায় রাখুন।';

  @override
  String get homeSubtitleEvening => 'প্রতিফলন করুন এবং কৃতজ্ঞ থাকুন।';

  @override
  String get homeSubtitleNight => 'স্মরণের মাধ্যমে দিন শেষ করুন।';

  @override
  String get homeTodayJourneyTitle => 'আজকের যাত্রা';

  @override
  String get homeTodayProgressTitle => 'আজকের অগ্রগতি';

  @override
  String homeProgressOverallPercent(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'মোট $percentString%';
  }

  @override
  String homeProgressStepsCompleted(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'আজ $countStringটি ধাপ সম্পন্ন',
      one: 'আজ ১টি ধাপ সম্পন্ন',
    );
    return '$_temp0';
  }

  @override
  String get homePrayerTitle => 'নামাজ';

  @override
  String get homeDailyAmalTitle => 'দৈনিক আমল';

  @override
  String get homeDhikrTitle => 'জিকির';

  @override
  String get homeReadingTitle => 'পাঠ';

  @override
  String get homeReflectionTitle => 'প্রতিফলন';

  @override
  String get homeDuaTitle => 'দোয়া';

  @override
  String get homeKazaTitle => 'কাজা';

  @override
  String get homeQuickActionsTitle => 'দ্রুত প্রবেশ';

  @override
  String get homeContinueTodayTitle => 'আজ চালিয়ে যান';

  @override
  String homeContinueCompletePrayer(String prayerName) {
    return '$prayerName নামাজ সম্পন্ন করুন';
  }

  @override
  String homeContinueCompleteItem(String itemTitle) {
    return '$itemTitle সম্পন্ন করুন';
  }

  @override
  String homeContinueItem(String itemTitle) {
    return '$itemTitle চালিয়ে যান';
  }

  @override
  String get homeContinuePrayerSubtitle =>
      'এখনও সময় আছে। আজকের সুযোগটি কাজে লাগান।';

  @override
  String get homeContinueAmalSubtitle =>
      'আপনার দৈনিক অভ্যাস ধীরে ধীরে গড়ে তুলুন।';

  @override
  String get homeContinueDhikrSubtitle => 'মনোযোগী স্মরণে আবার ফিরে আসুন।';

  @override
  String get homeContinueDoneTitle => 'আজ আপনি ভালো করছেন';

  @override
  String get homeContinueDoneSubtitle => 'আপনার ছন্দটি কোমল রাখুন।';

  @override
  String get homeSmartGuidanceTitle => 'পরবর্তী সেরা পদক্ষেপ';

  @override
  String get homeSmartGuidanceDescription =>
      'নামাজের সময় ও আজকের কার্যক্রম দেখে বেছে নেওয়া একটি সময়োপযোগী পরবর্তী পদক্ষেপ।';

  @override
  String get homeSmartWhyThisSuggestion => 'কেন';

  @override
  String get homeSmartUpdatesToday => 'আজ আপডেট হয়';

  @override
  String homeSmartCompletePrayerTitle(String prayerName) {
    return 'আপনার $prayerName নামাজ সম্পন্ন করুন';
  }

  @override
  String get homeSmartCompletePrayerSubtitle =>
      'এই নামাজের ওয়াক্ত চলছে। প্রস্তুত হলে রেকর্ড করুন।';

  @override
  String homeSmartCompletePrayerReason(String prayerName) {
    return 'এই মুহূর্তে $prayerName আপনার দিনের সবচেয়ে সময়োপযোগী কাজ।';
  }

  @override
  String homeSmartMissedPrayerTitle(String prayerName) {
    return '$prayerName-এর জন্য একটি কোমল পুনরুদ্ধার পরিকল্পনা দরকার';
  }

  @override
  String get homeSmartMissedPrayerSubtitle =>
      'মিস হওয়া নামাজটি কাজা পরিকল্পনায় যোগ করে অপরাধবোধ ছাড়াই এগিয়ে যান।';

  @override
  String get homeSmartMissedPrayerReason =>
      'মিস হওয়া একটি নামাজের জন্য এখন একটি স্পষ্ট ও বাস্তবসম্মত পদক্ষেপ দরকার।';

  @override
  String get homeSmartMissedJumuahTitle => 'মিস হওয়া জুমুআ পর্যালোচনা করুন';

  @override
  String get homeSmartMissedJumuahSubtitle =>
      'উপযুক্ত যোহরের পরবর্তী পদক্ষেপ পর্যালোচনা করতে নামাজ ট্র্যাকার খুলুন।';

  @override
  String get homeSmartMissedJumuahReason =>
      'জুমুআর বিষয়টি সাধারণ কাজা তালিকার বদলে নামাজের রেকর্ডে স্পষ্টভাবে অনুসরণ করা দরকার।';

  @override
  String homeSmartUpcomingPrayerTitle(String prayerName, String countdown) {
    return '$prayerName শুরু হবে $countdown পরে';
  }

  @override
  String get homeSmartUpcomingPrayerSubtitle =>
      'ওয়াক্ত শুরু হওয়ার আগে প্রস্তুতির জন্য একটি শান্ত স্মরণিকা।';

  @override
  String get homeSmartUpcomingPrayerReason =>
      'পরবর্তী নামাজ এক ঘণ্টার মধ্যে শুরু হবে, তাই একটু প্রস্তুতি সহায়ক হতে পারে।';

  @override
  String homeSmartContinueDhikrTitle(String itemTitle) {
    return '$itemTitle চালিয়ে যাবেন?';
  }

  @override
  String get homeSmartContinueDhikrSubtitle =>
      'আপনি ইতিমধ্যে শুরু করেছেন। অল্প সময় ফিরে আসাও জিকিরের ছন্দ ধরে রাখতে পারে।';

  @override
  String get homeSmartContinueDhikrReason =>
      'চলমান জিকিরে একবার মনোযোগ দিয়ে ফিরলে তা সম্পন্ন করা সহজ হয়।';

  @override
  String homeSmartContinueAmalTitle(String itemTitle) {
    return '$itemTitle চালিয়ে যান';
  }

  @override
  String homeSmartStartAmalTitle(String itemTitle) {
    return '$itemTitle শুরু করুন';
  }

  @override
  String get homeSmartAmalSubtitle =>
      'একটি ছোট দৈনিক আমল আপনার দিনকে ধীরে এগিয়ে নিতে পারে।';

  @override
  String get homeSmartAmalReason =>
      'অল্প মনোযোগী সময়ে সম্পন্ন করার মতো একটি দৈনিক আমল প্রস্তুত আছে।';

  @override
  String homeSmartStartDhikrTitle(String itemTitle) {
    return '$itemTitle শুরু করুন';
  }

  @override
  String get homeSmartStartDhikrSubtitle =>
      'মনোযোগী স্মরণের একটি ছোট মুহূর্ত দিয়ে শুরু করুন।';

  @override
  String get homeSmartStartDhikrReason =>
      'শান্ত একটি মুহূর্ত পেলেই আপনার নির্ধারিত জিকির লক্ষ্যটি শুরু করতে পারেন।';

  @override
  String get homeSmartDoneTitle => 'আপনার ট্র্যাক করা অগ্রাধিকারগুলো সম্পন্ন';

  @override
  String get homeSmartDoneSubtitle =>
      'কৃতজ্ঞতা, প্রতিফলন বা বিশ্রামের জন্য একটি শান্ত মুহূর্ত নিন।';

  @override
  String get homeSmartDoneReason =>
      'এই মুহূর্তে অপেক্ষমান কোনো জরুরি ট্র্যাক করা কাজ নেই।';

  @override
  String get homeSmartReviewTodayTitle => 'আজকের ট্র্যাকার পর্যালোচনা করুন';

  @override
  String get homeSmartReviewTodaySubtitle =>
      'একটি ট্র্যাক করা কাজ এখনও মনোযোগ চায়, তবে এই মুহূর্তে সময়-সংবেদনশীল কোনো পরামর্শ নেই।';

  @override
  String get homeSmartReviewTodayReason =>
      'একবার দেখে নিলে আপনার দিনের উপযোগী পরবর্তী পদক্ষেপ বেছে নেওয়া সহজ হবে।';

  @override
  String get homeSmartSetPrayerTimesTitle => 'স্থানীয় নামাজের সময় সেট করুন';

  @override
  String get homeSmartSetPrayerTimesSubtitle =>
      'সময়োপযোগী নামাজ-কেন্দ্রিক গাইডেন্স পেতে আপনার লোকেশন যোগ করুন।';

  @override
  String get homeSmartSetPrayerTimesReason =>
      'নামাজের সময় জানা থাকলে এই বিভাগটি আপনার দিনের জন্য আরও কার্যকর পরবর্তী পদক্ষেপ বেছে নিতে পারে।';

  @override
  String get homeSmartLoadingTitle => 'আপনার পরবর্তী পদক্ষেপ প্রস্তুত হচ্ছে';

  @override
  String get homeSmartLoadingSubtitle =>
      'আজকের নামাজ, আমল ও জিকিরের অগ্রগতি যাচাই করা হচ্ছে।';

  @override
  String get homeSmartLoadingReason =>
      'ভুল কাজের পরামর্শ এড়াতে এই বিভাগটি আজকের রেকর্ডের জন্য অপেক্ষা করে।';

  @override
  String get homeSmartErrorTitle => 'আপনার পরবর্তী পদক্ষেপ প্রস্তুত করা যায়নি';

  @override
  String get homeSmartErrorSubtitle =>
      'আজকের অগ্রগতি পর্যালোচনা করতে ট্র্যাকার বিভাগগুলো খুলুন।';

  @override
  String get homeSmartUnavailableTitle => 'গাইডেন্স শিগগিরই ফিরে আসবে';

  @override
  String get homeSmartUnavailableSubtitle =>
      'এই মুহূর্তে আপনার ট্র্যাকারগুলো পড়া যায়নি। সেভ করা ডেটা এই ডিভাইসেই আছে।';

  @override
  String get homeSmartUnavailableReason =>
      'আজকের রেকর্ড সাময়িকভাবে পাওয়া না গেলে এই বিভাগটি পরামর্শ দেওয়া বিরত রাখে।';

  @override
  String get homeSmartOpenPrayerAction => 'নামাজ খুলুন';

  @override
  String get homeSmartOpenKazaAction => 'কাজা পরিকল্পনা খুলুন';

  @override
  String get homeSmartSetPrayerTimesAction => 'নামাজের সময় সেট করুন';

  @override
  String get homeSmartUpdatingAction => 'আপডেট হচ্ছে';

  @override
  String get homeSmartUnavailableAction => 'সাময়িকভাবে অনুপলব্ধ';

  @override
  String get homeSmartPrepareAction => 'প্রস্তুতি নিন';

  @override
  String get homeSmartContinueAction => 'চালিয়ে যান';

  @override
  String get homeSmartStartAction => 'শুরু করুন';

  @override
  String get homeSmartReviewAction => 'ট্র্যাকার দেখুন';

  @override
  String get homeSmartViewProgressAction => 'অগ্রগতি দেখুন';

  @override
  String get homeOpenPrayer => 'নামাজ ট্র্যাকার খুলুন';

  @override
  String get homeOpenDailyAmal => 'দৈনিক আমল খুলুন';

  @override
  String get homeOpenDhikr => 'জিকির খুলুন';

  @override
  String get homeSetLocation => 'লোকেশন সেট করুন';

  @override
  String get homePrayerTimesNotConfiguredTitle =>
      'নামাজের সময় এখনো সেট করা হয়নি';

  @override
  String get homePrayerTimesNotConfiguredSubtitle =>
      'সঠিক স্থানীয় নামাজের সময় দেখতে আপনার লোকেশন সেট করুন।';

  @override
  String get homeAddFirstAmal => 'দৈনিক আমল যোগ করুন';

  @override
  String get homeAddFirstDhikr => 'জিকির যোগ করুন';

  @override
  String get homeStatsShortcut => 'পরিসংখ্যান';

  @override
  String get homeCurrentStreak => 'বর্তমান ধারা';

  @override
  String get homeBestStreak => 'সেরা ধারা';

  @override
  String get homeCompletedTargets => 'সম্পন্ন';

  @override
  String get homePendingItems => 'বাকি';

  @override
  String get homeNextPrayer => 'পরবর্তী নামাজ';

  @override
  String get homeStartsIn => 'শুরু হবে';

  @override
  String get homeNoDataYet => 'শুরু করতে আপনার দৈনিক আমল সেট করুন।';

  @override
  String get homeSmallStepMessage => 'একটি ছোট পদক্ষেপও অগ্রগতি।';

  @override
  String get homeAllPrayersCompleted =>
      'আজকের সব নামাজ সম্পন্ন। আল্লাহ কবুল করুন।';

  @override
  String get homeAllPrayersListedToday =>
      'আজকের সব নামাজের সময় দেখানো হয়েছে।';

  @override
  String get homeDateLabelBangla => 'বাংলা';

  @override
  String get homeDateLabelEnglish => 'ইংরেজি';

  @override
  String get homeDateLabelHijri => 'হিজরি';

  @override
  String get homeJumuahBadge => 'জুমা মোবারক';

  @override
  String get homeProgressLoading => 'লোড হচ্ছে…';

  @override
  String get homeProgressError => 'অগ্রগতি লোড করা যায়নি।';

  @override
  String get homePrayerTimesFetchingToday => 'আজকের নামাজের সময় আনা হচ্ছে…';

  @override
  String get homePrayerTimesUnableToLoad =>
      'এখন নামাজের সময় লোড করা যাচ্ছে না।';

  @override
  String get homePrayerTimesCheckConnectionSettings =>
      'নামাজের লোকেশন ও সেটিংস দেখুন।';

  @override
  String get homePrayerTimesRetry => 'আবার চেষ্টা করুন';

  @override
  String get homePrayerSettingsButton => 'নামাজ সেটিংস';

  @override
  String get homeTodaysPrayers => 'আজকের নামাজ';

  @override
  String get homeProgressNoTargets =>
      'দৈনিক অগ্রগতি দেখতে নামাজ, আমল বা জিকির সেট করুন।';

  @override
  String get homeProgressFromYesterday => 'গতকাল থেকে';

  @override
  String get homePriorityTodayTitle => 'আজকের অগ্রাধিকার';

  @override
  String get homeOtherSectionsTitle => 'অন্যান্য বিভাগ';

  @override
  String get homeReportsTitle => 'প্রতিবেদন';

  @override
  String get homeRemindersTitle => 'রিমাইন্ডার';

  @override
  String homeStreakDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString দিন',
      one: '১ দিন',
    );
    return '$_temp0';
  }

  @override
  String get homeAllDhikrCompleted => 'আজকের সব জিকির সম্পন্ন। আলহামদুলিল্লাহ!';

  @override
  String get homeDhikrTargetLabel => 'লক্ষ্য';

  @override
  String get homeDhikrEmptySubtitle =>
      'ধারাবাহিক জিকিরের অভ্যাস গড়তে প্রথম লক্ষ্য শুরু করুন।';

  @override
  String get homeNoDhikrConfigured => 'এখনো কোনো জিকির কনফিগার করা হয়নি।';

  @override
  String get homeAmalEmptySubtitle =>
      'দৈনিক আমল ট্র্যাক শুরু করতে প্রথম আইটেম তৈরি করুন।';

  @override
  String get homeNoAmalConfigured => 'এখনো কোনো দৈনিক আমল কনফিগার করা হয়নি।';

  @override
  String get homeAmalPartialLabel => 'আংশিক';

  @override
  String homeMorePendingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+ $countStringটি আরো বাকি';
  }

  @override
  String homeMoreItemsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+ আরও $countStringটি';
  }

  @override
  String get homeTapToView => 'দেখতে ট্যাপ করুন';

  @override
  String get homeTapToReflect => 'রিফ্লেক্ট করতে ট্যাপ করুন';

  @override
  String get homeAllClearLabel => 'সব ঠিক';

  @override
  String get homeViewProgressLabel => 'অগ্রগতি দেখুন';

  @override
  String homeReadingGroupsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি গ্রুপ',
      one: '$countStringটি গ্রুপ',
    );
    return '$_temp0';
  }

  @override
  String homeDuaCategoriesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি ক্যাটাগরি',
      one: '$countStringটি ক্যাটাগরি',
    );
    return '$_temp0';
  }

  @override
  String homeReflectionEntriesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি এন্ট্রি',
      one: '$countStringটি এন্ট্রি',
    );
    return '$_temp0';
  }

  @override
  String homeReflectionGroupsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি গ্রুপ',
      one: '$countStringটি গ্রুপ',
    );
    return '$_temp0';
  }

  @override
  String homeTargetsProgressCount(int completed, int total) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$completedString / $totalString';
  }

  @override
  String get homeCountdownStartingNow => 'এখন শুরু হচ্ছে';

  @override
  String homeCountdownHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$hoursString ঘণ্টা $minutesString মিনিটে';
  }

  @override
  String homeCountdownMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString মিনিটে';
  }

  @override
  String homeCountdownCompactHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$hoursString ঘণ্টা $minutesString মিনিট';
  }

  @override
  String homeCountdownCompactMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString মিনিট';
  }

  @override
  String get newReminder => 'নতুন রিমাইন্ডার';

  @override
  String get notificationsReady => 'নোটিফিকেশন চালু আছে';

  @override
  String get notificationsBlocked => 'নোটিফিকেশন বন্ধ আছে';

  @override
  String get enableNotifications => 'নোটিফিকেশন চালু করুন';

  @override
  String get activeReminders => 'সক্রিয়';

  @override
  String get scheduledToday => 'আজকের';

  @override
  String get prayerLinked => 'নামাজের সাথে যুক্ত';

  @override
  String get nextReminder => 'পরবর্তী রিমাইন্ডার';

  @override
  String get noNextReminder => 'কোন রিমাইন্ডার নেই';

  @override
  String get createFirstReminder => 'প্রথম রিমাইন্ডার তৈরি করুন';

  @override
  String get allFilter => 'সব';

  @override
  String get trackerFilter => 'ট্র্যাকার';

  @override
  String get prayerFilter => 'নামাজ';

  @override
  String get duaFilter => 'দোয়া';

  @override
  String get todayFilter => 'আজ';

  @override
  String get morningAmal => 'সকালের আমল';

  @override
  String get quranReading => 'কুরআন তিলাওয়াত';

  @override
  String get duaAfterMaghrib => 'মাগরিবের পরের দোয়া';

  @override
  String get chooseReminderTarget => 'টার্গেট বেছে নিন';

  @override
  String get searchTrackerOrDua => 'খুঁজুন...';

  @override
  String get noItemsFound => 'কিছু পাওয়া যায়নি';

  @override
  String get step1TargetType => 'ক্যাটাগরি বেছে নিন';

  @override
  String get step2SelectTarget => 'আইটেম বেছে নিন';

  @override
  String get typePrayer => 'নামাজ';

  @override
  String get typeTracker => 'ট্র্যাকার';

  @override
  String get typeDua => 'দোয়া';

  @override
  String get prayerTimeWarning =>
      'নামাজের সময়ের রিমাইন্ডারের জন্য নামাজের সময় সেটিংস প্রয়োজন।';

  @override
  String get prayerRelativeReminderLocationWarning =>
      'প্রার্থনা-সংক্রান্ত রিমাইন্ডার শিডিউল করার আগে প্রার্থনার লোকেশন সেটিংস প্রয়োজন।';

  @override
  String get prayerSettings => 'নামাজের সেটিংস';

  @override
  String get deleteReminder => 'রিমাইন্ডার মুছুন';

  @override
  String get deleteReminderConfirm =>
      'আপনি কি নিশ্চিত যে আপনি এই রিমাইন্ডারটি মুছে ফেলতে চান?';

  @override
  String get delete => 'মুছুন';

  @override
  String get errorLoadingReminders =>
      'রিমাইন্ডার লোড করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।';

  @override
  String get customFilter => 'কাস্টম';

  @override
  String get personal => 'ব্যক্তিগত';

  @override
  String get worship => 'ইবাদত';

  @override
  String get study => 'অধ্যয়ন';

  @override
  String get family => 'পরিবার';

  @override
  String get finance => 'অর্থ';

  @override
  String get health => 'স্বাস্থ্য';

  @override
  String get other => 'অন্যান্য';

  @override
  String get customReminder => 'কাস্টম রিমাইন্ডার';

  @override
  String get createCustomReminder => 'কাস্টম রিমাইন্ডার তৈরি করুন';

  @override
  String get reminderTitle => 'রিমাইন্ডারের শিরোনাম';

  @override
  String get reminderNoteOptional => 'নোট (ঐচ্ছিক)';

  @override
  String get reminderCategory => 'ক্যাটাগরি';

  @override
  String get newCategory => 'নতুন ক্যাটাগরি';

  @override
  String get noCategoriesYet => 'এখনো কোনো ক্যাটাগরি নেই';

  @override
  String get continueToSchedule => 'সময় নির্ধারণ করতে এগিয়ে যান';

  @override
  String get chooseCategory => 'অনুগ্রহ করে একটি ক্যাটাগরি নির্বাচন করুন';

  @override
  String get quickPresets => 'সহজ প্রিসেটসমূহ';

  @override
  String get morePresets => 'অন্যান্য প্রিসেট';

  @override
  String get createManually => 'ম্যানুয়ালি তৈরি করুন';

  @override
  String get presetReminder => 'প্রিসেট রিমাইন্ডার';

  @override
  String get presetReminderPreview => 'প্রিসেট প্রিভিউ';

  @override
  String get editSchedule => 'সময় পরিবর্তন করুন';

  @override
  String get saveReminder => 'রিমাইন্ডার সেভ করুন';

  @override
  String get reminderSavedSuccess => 'রিমাইন্ডার সফলভাবে সংরক্ষিত হয়েছে';

  @override
  String get tahajjudReminder => 'তাহাজ্জুদ রিমাইন্ডার';

  @override
  String get tahajjudReminderSubtitle => 'রাতের শেষ ভাগের নামাজের রিমাইন্ডার';

  @override
  String get tahajjudReminderNote =>
      'ধীরে উঠুন, অজু করুন এবং তাহাজ্জুদের নামাজ আদায় করুন।';

  @override
  String get chashtDuhaReminder => 'চাশত / দুহা';

  @override
  String get chashtDuhaReminderSubtitle => 'পূর্বাহ্নের নামাজের রিমাইন্ডার';

  @override
  String get chashtDuhaReminderNote =>
      'সূর্যোদয়ের পর যখন সূর্য কিছুটা উপরে উঠে, তখন চাশত/দুহার নামাজ আদায় করুন।';

  @override
  String get suhurReminder => 'সাহরি রিমাইন্ডার';

  @override
  String get suhurReminderSubtitle => 'সাহরি খাওয়ার রিমাইন্ডার';

  @override
  String get suhurReminderNote => 'ফজরের পূর্বে সাহরি প্রস্তুত ও গ্রহণ করুন।';

  @override
  String get morningAzkarReminder => 'সকাল বেলার আজকার';

  @override
  String get morningAzkarReminderSubtitle => 'ফজরের পর সকালের দোয়া ও জিকির';

  @override
  String get morningAzkarReminderNote =>
      'ফজরের নামাজের পর সকালের আজকারগুলো পাঠ করুন।';

  @override
  String get eveningAzkarReminder => 'বিকাল বেলার আজকার';

  @override
  String get eveningAzkarReminderSubtitle => 'আছরের পর বিকালের দোয়া ও জিকির';

  @override
  String get eveningAzkarReminderNote =>
      'আছরের নামাজের পর বিকালের আজকারগুলো পাঠ করুন।';

  @override
  String get fridaySurahKahfReminder => 'জুমাবারের সূরা আল-কাহাফ';

  @override
  String get fridaySurahKahfReminderSubtitle => 'জুমাবারের তেলাওয়াত';

  @override
  String get fridaySurahKahfReminderNote =>
      'জুমাবারে সূরা আল-কাহাফ তেলাওয়াত করুন।';

  @override
  String get dailyQuranReminder => 'প্রতিদিনের কুরআন তেলাওয়াত';

  @override
  String get dailyQuranReminderSubtitle =>
      'প্রতিদিন কুরআনের কিছু অংশ তেলাওয়াত করুন';

  @override
  String get dailyQuranReminderNote => 'আজ কুরআনের কিছু অংশ তেলাওয়াত করুন।';

  @override
  String get istighfarReminder => 'ইস্তিগফার';

  @override
  String get istighfarReminderSubtitle => 'প্রতিদিন ক্ষমা প্রার্থনা করা';

  @override
  String get istighfarReminderNote =>
      'কিছুক্ষণ সময় নিয়ে \'আস্তাগফিরুল্লাহ\' বলুন।';

  @override
  String get salawatReminder => 'সালাওয়াত / দরুদ শরিফ';

  @override
  String get salawatReminderSubtitle => 'রাসূলুল্লাহ ﷺ এর প্রতি দরুদ প্রেরণ';

  @override
  String get salawatReminderNote =>
      'রাসূলুল্লাহ ﷺ এর প্রতি সালাওয়াত ও দরুদ প্রেরণ করুন।';

  @override
  String get sadaqahReminder => 'সাদাকাহ / দান';

  @override
  String get sadaqahReminderSubtitle => 'সাপ্তাহিক দান ও সাদাকাহর রিমাইন্ডার';

  @override
  String get sadaqahReminderNote => 'অল্প হলেও কিছু সাদাকাহ বা দান করুন।';

  @override
  String get nightAndEarlyMorning => 'রাত ও শেষ রাত';

  @override
  String get prayerAdjacent => 'নামাজ সংশ্লিষ্ট';

  @override
  String get quranAndDhikr => 'কুরআন ও জিকির';

  @override
  String get goodDeeds => 'নেক আমল';

  @override
  String get suggestions => 'প্রস্তাবনা';

  @override
  String get allReminders => 'সব রিমাইন্ডার';

  @override
  String get customAndPersonal => 'কাস্টম ও ব্যক্তিগত';

  @override
  String get otherReminders => 'অন্যান্য';

  @override
  String get noorReminderHub => 'আজকের জন্য আপনার নরম স্মরণ';

  @override
  String remindersActiveToday(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'আজ $countStringটি রিমাইন্ডার সক্রিয়',
      one: 'আজ ১টি রিমাইন্ডার সক্রিয়',
    );
    return '$_temp0';
  }

  @override
  String get prayerWindowTahajjudBest => 'তাহাজ্জুদ (সেরা সময়)';

  @override
  String get prayerWindowTahajjudNight => 'তাহাজ্জুদ';

  @override
  String get prayerWindowForbiddenSunrise => 'নিষিদ্ধ সূর্যোদয়';

  @override
  String get prayerWindowIshraq => 'ইশরাক / নফল';

  @override
  String get prayerWindowChasht => 'চাশত / দুহা';

  @override
  String get prayerWindowForbiddenZawal => 'নিষিদ্ধ জাওয়াল';

  @override
  String get prayerWindowForbiddenSunset => 'নিষিদ্ধ সূর্যাস্ত';

  @override
  String get prayerForbiddenSunrise => 'সূর্যোদয়';

  @override
  String get sunrise => 'সূর্যোদয়';

  @override
  String get sunset => 'সূর্যাস্ত';

  @override
  String get prayerForbiddenZawal => 'জাওয়াল';

  @override
  String get awal => 'আউয়াল';

  @override
  String get prayerForbiddenSunset => 'সূর্যাস্ত';

  @override
  String get prayerForbiddenTimesTitle => 'নিষিদ্ধ সময়';

  @override
  String get prayerNow => 'এখন';

  @override
  String prayerNextIn(Object prayerName) {
    return 'পরবর্তী $prayerName আর:';
  }

  @override
  String get homeDefaultDisplayName => 'হে আল্লাহর বান্দা';

  @override
  String get homeQuickActionDuaSubtitle => 'দৈনিক দোয়া';

  @override
  String get homeQuickActionReflectionSubtitle => 'চিন্তাভাবনা লিখুন';

  @override
  String get homeQuickActionReportsSubtitle => 'সাপ্তাহিক ও মাসিক';

  @override
  String get homeQuickActionStatsSubtitle => 'অগ্রগতি ট্র্যাকিং';

  @override
  String get homeQuickActionRemindersSubtitle => 'অভ্যাস মনে রাখুন';

  @override
  String get homeQuickActionRoutinesSubtitle => 'দিন পরিকল্পনা';

  @override
  String get homePrayerTimesLocationGPSPrompt =>
      'অনুগ্রহ করে ডিভাইসের লোকেশন (জিপিএস) চালু করুন এবং আবার চেষ্টা করুন।';

  @override
  String get homePrayerTimesGPSRetry => 'জিপিএস পুনরায় চেষ্টা করুন';

  @override
  String get homePrayerTimesOpenSettings => 'সেটিংস খুলুন';

  @override
  String get homePrayerTimesPermissionPrompt =>
      'ডাইনামিক নামাজের সময় দেখতে লোকেশন পারমিশন দিন।';

  @override
  String get homePrayerTimesPermissionGrant => 'অনুমতি দিন';

  @override
  String get homePrayerTimesNoInternetTitle => 'কোনো ইন্টারনেট সংযোগ নেই';

  @override
  String get prayerTimesErrorGeneric =>
      'নামাজের সময় লোড করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।';

  @override
  String get prayerLocationUpdatedSuccessfully =>
      'লোকেশন সফলভাবে আপডেট করা হয়েছে';

  @override
  String get homePrayerTimesNoInternetSubtitle =>
      'লোকেশন খুঁজতে নেটওয়ার্কে সংযোগ করা যায়নি। সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get homePrayerTimesNoInternetRetry => 'সংযোগ পুনরায় চেষ্টা করুন';

  @override
  String get division => 'বিভাগ';

  @override
  String get district => 'জেলা';

  @override
  String get cityUpazila => 'শহর / উপজেলা';

  @override
  String get confirmLocation => 'লোকেশন নিশ্চিত করুন';

  @override
  String get selectLocationOffline => 'অফলাইনে লোকেশন সিলেক্ট করুন';

  @override
  String get selectLocationOfflineDescription =>
      'অফলাইনে নামাজের সময় হিসাব করার জন্য আপনার বিভাগ, জেলা এবং শহর নির্ধারণ করুন।';

  @override
  String get settingUpLocationFeedback => 'লোকেশন সেট করা হচ্ছে…';

  @override
  String get homePrayerTimesUpdateLocation => 'অবস্থান আপডেট করুন';

  @override
  String get prayerSeeAllTimes => 'সব নামাজের সময় দেখুন';

  @override
  String get prayerMethodKarachi => 'করাচি ইউনিভার্সিটি অব ইসলামিক সায়েন্সেস';

  @override
  String get prayerMethodIsna => 'ইসলামিক সোসাইটি অব নর্থ আমেরিকা (ISNA)';

  @override
  String get prayerMethodMuslimWorldLeague => 'মুসলিম ওয়ার্ল্ড লীগ';

  @override
  String get prayerMethodUmmAlQura => 'উম্মুল কুরা, মক্কা';

  @override
  String get prayerMethodEgyptian => 'মিশরীয় জেনারেল অথরিটি';

  @override
  String get prayerMethodGulf => 'উপসাগরীয় অঞ্চল (Gulf Region)';

  @override
  String get prayerMethodKuwait => 'কুয়েত';

  @override
  String get prayerMethodQatar => 'কাতার';

  @override
  String get prayerMethodSingapore => 'সিঙ্গাপুর';

  @override
  String get prayerMethodTurkey => 'দিয়ানেত, তুরস্ক';

  @override
  String get prayerMethodDubai => 'দুবাই';

  @override
  String get prayerMadhabStandard => 'সাধারণ (শাফেয়ী, মালিকী, হাম্বলী)';

  @override
  String get prayerMadhabHanafi => 'হানাফী';

  @override
  String get prayerRuleMiddleOfNight => 'অর্ধ রাত্রি (Middle of Night)';

  @override
  String get prayerRuleOneSeventh => 'রাত্রির এক সপ্তমাংশ';

  @override
  String get prayerRuleAngleBased => 'কোণ ভিত্তিক (Angle based)';

  @override
  String get quickReport => 'দ্রুত রিপোর্ট';

  @override
  String get quickReportSubtitle =>
      'আজকের অগ্রগতি, ধারাবাহিকতা ও কামব্যাক স্ট্রিকের দ্রুত সারাংশ।';

  @override
  String get viewDetailsStats => 'বিস্তারিত স্ট্যাটস দেখুন';

  @override
  String get quickReportTodaySnapshot => 'আজকের সারাংশ';

  @override
  String get quickReportConsistency => 'ধারাবাহিকতা';

  @override
  String get todaySnapshot => 'আজকের সারাংশ';

  @override
  String get sectionProgress => 'বিভাগের অগ্রগতি';

  @override
  String get monthToDate => 'এই মাসে এখন পর্যন্ত';

  @override
  String get weekToDate => 'এই সপ্তাহে এখন পর্যন্ত';

  @override
  String supportiveCountLabel(String completed, String total) {
    return '$completed / $totalটি সহায়ক মুহাসাবা';
  }

  @override
  String readingPlansCountLabel(String completed, String total) {
    return '$completed / $totalটি রিডিং প্ল্যান';
  }

  @override
  String get statsPeriodYesterday => 'গতকাল';

  @override
  String get statsPeriodPreviousWeek => 'গত সপ্তাহ';

  @override
  String get statsPeriodPreviousMonth => 'গত মাস';

  @override
  String statsCompareImprovement(String percent, String period) {
    return '$period-এর তুলনায় $percent% অগ্রগতি বৃদ্ধি পেয়েছে';
  }

  @override
  String statsCompareDecline(String percent, String period) {
    return '$period-এর তুলনায় $percent% অগ্রগতি হ্রাস পেয়েছে';
  }

  @override
  String statsCompareSoFar(String current, String previous, String period) {
    return 'আজ এ পর্যন্ত $current% · $period: $previous%';
  }

  @override
  String statsCompareEqual(String period) {
    return '$period-এর সমান অগ্রগতি';
  }

  @override
  String get statsHighlightBestDay => 'সেরা দিন';

  @override
  String get statsHighlightWeakestDay => 'অগ্রগতির সুযোগ';

  @override
  String get statsWeeklyHighsLows => 'সাপ্তাহিক হাইলাইটস';

  @override
  String get statsAccordionPrayer => 'নামাজের বিস্তারিত';

  @override
  String get statsAccordionAmal => 'আমলের বিস্তারিত';

  @override
  String get statsAccordionDhikr => 'জিকির ও ইস্তিগফার';

  @override
  String get statsAccordionReading => 'পড়ার অগ্রগতি';

  @override
  String get statsAccordionReflection => 'প্রতিফলন ও লগ';

  @override
  String get exactAlarmPermissionTitle => 'নির্ভুল অ্যালার্ম বন্ধ আছে';

  @override
  String get exactAlarmPermissionSubtitle =>
      'নামাজ ও আজকারের সঠিক সময়ে অ্যালার্ম পেতে সেটিংসে নির্ভুল অ্যালার্মের অনুমতি দিন।';

  @override
  String get exactAlarmPermissionGrant => 'নির্ভুল অ্যালার্ম চালু করুন';

  @override
  String get core_reminder_fajr => 'ফজরের নামাজ';

  @override
  String get core_reminder_dhuhr => 'যোহরের নামাজ';

  @override
  String get core_reminder_asr => 'আসরের নামাজ';

  @override
  String get core_reminder_maghrib => 'মাগরিবের নামাজ';

  @override
  String get core_reminder_isha => 'ইশার নামাজ';

  @override
  String get core_reminder_morning_azkar => 'সকালের আজকার';

  @override
  String get core_reminder_evening_azkar => 'সন্ধ্যার আজকার';

  @override
  String get core_reminder_night_amal => 'ঘুমের আগে করণীয়';

  @override
  String core_reminder_fajr_body(String remaining) {
    return 'ফজরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String core_reminder_dhuhr_body(String remaining) {
    return 'যোহরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String core_reminder_asr_body(String remaining) {
    return 'আসরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String core_reminder_maghrib_body(String remaining) {
    return 'মাগরিবের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String get core_reminder_isha_body =>
      'ইশার নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get core_reminder_morning_azkar_body =>
      'ফজরের নামাজের পরের মাসনুন জিকির ও দোয়াগুলো পড়ে নিন।';

  @override
  String get core_reminder_evening_azkar_body =>
      'মাগরিবের নামাজের পরের মাসনুন জিকির ও দোয়াগুলো পড়ে নিন।';

  @override
  String get core_reminder_night_amal_body =>
      'ঘুমানোর আগে আজকের আমলগুলো ট্র্যাকারে লিখে রাখুন। মিসওয়াকের সাথে অজু করুন এবং ঘুমানোর আগের আজকার পড়ে ঘুমান।';

  @override
  String coreReminderAwalBody(String remaining) {
    return 'আউয়াল ওয়াক্তেই নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String get coreReminderAwalBodyPlain =>
      'আউয়াল ওয়াক্তেই নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String coreReminderJamaatBody(String remaining) {
    return 'মসজিদে জামাতের সাথে নামাজ আদায়ের চেষ্টা করুন। অজুর সময় মিসওয়াক করতে ভুলবেন না। ওয়াক্ত শেষ হতে বাকি $remaining।';
  }

  @override
  String get coreReminderJamaatBodyPlain =>
      'মসজিদে জামাতের সাথে নামাজ আদায়ের চেষ্টা করুন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get coreReminderJumuahTitle => 'জুমুআর নামাজ';

  @override
  String get coreReminderJumuahBody =>
      'আজ জুমুআ। গোসল করে আগে আগে মসজিদে যান, মন দিয়ে খুতবা শুনুন।';

  @override
  String get core_reminder_fajr_body_plain =>
      'ফজরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get core_reminder_dhuhr_body_plain =>
      'যোহরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get core_reminder_asr_body_plain =>
      'আসরের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get core_reminder_maghrib_body_plain =>
      'মাগরিবের নামাজ আদায় করে নিন। অজুর সময় মিসওয়াক করতে ভুলবেন না।';

  @override
  String get reminderDefaultBody =>
      'সময় হয়েছে, সম্পন্ন হলে ট্র্যাকারে চিহ্ন দিন।';

  @override
  String jamaahReminderBody(String time) {
    return 'জামাত $time-এ, প্রস্তুতি নিন।';
  }

  @override
  String snoozeReminderTitle(String title) {
    return 'আবার মনে করিয়ে দিচ্ছি: $title';
  }

  @override
  String get alarmMissionLabel => 'মিশন';

  @override
  String get reminderMissionOptional => 'মিশন (ঐচ্ছিক)';

  @override
  String get reminderMissionDhikr => 'জিকির';

  @override
  String get reminderMissionTyping => 'টাইপিং';

  @override
  String get reminderMissionHusna => 'আসমাউল হুসনা';

  @override
  String get reminderMissionDhikrDefault => 'সুবহানাল্লাহ';

  @override
  String get presetSurahYasinNote => 'সকালে সূরা ইয়াসিন তিলাওয়াত করুন।';

  @override
  String get presetSurahWaqiahNote => 'সূরা ওয়াকিয়াহ তিলাওয়াত করুন।';

  @override
  String get presetSurahMulkNote => 'ঘুমানোর আগে সূরা মুলক তিলাওয়াত করুন।';

  @override
  String reminderRemainingHoursMinutes(String hours, String minutes) {
    return '$hours ঘণ্টা $minutes মিনিট';
  }

  @override
  String reminderRemainingHours(String hours) {
    return '$hours ঘণ্টা';
  }

  @override
  String reminderRemainingMinutes(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String get jumuahPrepReminder => 'জুমু‘আর প্রস্তুতি';

  @override
  String get jumuahPrepReminderSubtitle => 'জুমু‘আর নামাজের প্রস্তুতি';

  @override
  String get jumuahPrepReminderNote =>
      'গোসল করুন, পরিষ্কার পোশাক পরুন, আতর লাগান এবং আগেভাগে মসজিদের উদ্দেশ্যে রওনা হোন।';

  @override
  String get sleepReminder => 'ঘুমানোর প্রস্তুতি';

  @override
  String get sleepReminderSubtitle => 'রাতের বিশ্রামের প্রস্তুতি';

  @override
  String get sleepReminderNote =>
      'সূরা আল-মুলক তিলাওয়াত করুন, অজু করুন এবং ঘুমের সুন্নাতগুলো পালন করুন।';

  @override
  String get streakRescueReminder => 'স্ট্রিক রক্ষা করুন';

  @override
  String get streakRescueReminderSubtitle =>
      'প্রতিদিনের ট্র্যাকিং স্ট্রিক সচল রাখুন';

  @override
  String get streakRescueReminderNote =>
      'আজকের নামাজ ও আমলগুলো রেকর্ড করে আপনার ধারাবাহিকতা বজায় রাখুন।';

  @override
  String get coreFilter => 'কোর';

  @override
  String get azkarFilter => 'আজকার';

  @override
  String get alarmFilter => 'অ্যালার্ম';

  @override
  String get coreReminders => 'কোর রিমাইন্ডার';

  @override
  String get coreBadge => 'কোর';

  @override
  String get jamaahReminders => 'জামাত রিমাইন্ডার';

  @override
  String get beforeJamaahOffset => 'রিমাইন্ডার অফসেট';

  @override
  String get deliveryMode => 'অ্যালার্টের ধরণ';

  @override
  String get todayOverride => 'আজকের পরিবর্তন';

  @override
  String get none => 'নেই';

  @override
  String get tahajjudWakeupPreset => 'তাহাজ্জুদ';

  @override
  String get tahajjudWakeupPresetSubtitle =>
      'রাতের শেষ ভাগের নামাজের রিমাইন্ডার';

  @override
  String get tahajjudWakeupPresetNote =>
      'ধীরে উঠুন, অজু করুন এবং ফজরের আগে তাহাজ্জুদ আদায় করুন।';

  @override
  String get suhurReminderPreset => 'সেহরি';

  @override
  String get suhurReminderPresetSubtitle => 'সেহরি খাওয়ার রিমাইন্ডার';

  @override
  String get suhurReminderPresetNote =>
      'বরকতময় সেহরি খেয়ে রোযার প্রস্তুতি নিন।';

  @override
  String get surahKahfFridayPreset => 'সূরা কাহফ';

  @override
  String get surahKahfFridayPresetSubtitle => 'শুক্রবারের তিলাওয়াত';

  @override
  String get surahKahfFridayPresetNote =>
      'আজ জুমু\'আর দিন, সূরা কাহফ তিলাওয়াত করুন।';

  @override
  String get jumuahPrepPreset => 'জুমু\'আর প্রস্তুতি';

  @override
  String get jumuahPrepPresetSubtitle => 'শুক্রবার জুমু‘আর নামাজের প্রস্তুতি';

  @override
  String get jumuahPrepPresetNote =>
      'গোসল করে পরিষ্কার কাপড় পরে আগেভাগে মসজিদে যান।';

  @override
  String get sleepReminderFajrPreset => 'ফজরের জন্য ঘুম';

  @override
  String get sleepReminderFajrPresetSubtitle => 'ফজরে সহজে উঠতে আগে ঘুমান';

  @override
  String get sleepReminderFajrPresetNote =>
      'ফজরে সহজে উঠতে এখন ঘুমের প্রস্তুতি নিন।';

  @override
  String get streakProtectionPreset => 'স্ট্রিক সুরক্ষা';

  @override
  String get streakProtectionPresetSubtitle => 'রাতের উদ্ধারকারী রিমাইন্ডার';

  @override
  String get streakProtectionPresetNote =>
      'ঘুমানোর আগে আজকের নামাজ আর আমলগুলো লিখে রাখুন।';

  @override
  String get accept => 'গ্রহণ করুন';

  @override
  String get dismiss => 'বাতিল করুন';

  @override
  String get remindLater => 'পরে মনে করান';

  @override
  String get suggestionMissedFajrTitle => 'ফজরের ধারাবাহিকতা রক্ষা করবেন?';

  @override
  String get suggestionMissedFajrDesc =>
      'আপনি এই সপ্তাহে ৩ বার ফজর মিস করেছেন বা দেরি করেছেন। একটি ঘুম-পূর্ব সুন্নাহ রিমাইন্ডার আপনাকে ফজরে সহজে উঠতে সাহায্য করতে পারে।';

  @override
  String get suggestionLateCompletionTitle =>
      'রিমাইন্ডারের সময় পরিবর্তন করবেন?';

  @override
  String get suggestionLateCompletionDesc =>
      'আপনি সাধারণত এই অভ্যাসটি নির্ধারিত সময়ের পরে সম্পন্ন করেন। এটিকে আপনার বাস্তব দৈনন্দিন রীতির সাথে মিলাতে সময় পরিবর্তন করবেন?';

  @override
  String get suggestionBundlingTitle => 'নোটিফিকেশনের চাপ কমাবেন?';

  @override
  String get suggestionBundlingDesc =>
      'আপনার ৩টি বা তার বেশি রিমাইন্ডার খুব কাছাকাছি সময়ে নির্ধারিত আছে। এগুলোকে একটি একক সময়ে একত্রিত করবেন?';

  @override
  String get suggestionLowProgressTitle => 'স্ট্রিক বজায় রাখবেন?';

  @override
  String get suggestionLowProgressDesc =>
      'আজকে আপনার আমলের অগ্রগতি বেশ কম। স্ট্রিকটি সচল রাখতে একটি রাতের উদ্ধারকারী রিমাইন্ডার চালু করবেন?';

  @override
  String get suggestionFridayTitle => 'জুমু‘আর বরকতময় রুটিন';

  @override
  String get suggestionFridayDesc =>
      'জুমু‘আহ এসে গেছে। আপনার রুটিনে সূরা আল-কাহফ এবং জুমু‘আর প্রস্তুতি রিমাইন্ডারগুলো যুক্ত করবেন?';

  @override
  String get suggestionRamadanTitle => 'রমাদান বরকত হাব';

  @override
  String get suggestionRamadanDesc =>
      'রমাদান মোবারক! এই পবিত্র মাসে সঠিক সেহরি এলার্ট এবং ইফতারের সুন্নাহ রিমাইন্ডারগুলো সক্রিয় করবেন?';

  @override
  String get jamaahReminderHubTitle => 'জামাত রিমাইন্ডার হাব';

  @override
  String get jamaahReminderHubSubtitle =>
      'জামাতের নামাজের জন্য ম্যানুয়াল সময় এবং অ্যালার্ম সেট আপ করুন।';

  @override
  String get regularJamaahTime => 'জামাতের নিয়মিত সময়';

  @override
  String get jamaahLabel => 'জামাত:';

  @override
  String get todayJamaahLabel => 'আজকের জামাত:';

  @override
  String get notSet => 'সেট নেই';

  @override
  String get minuteShort => 'মি.';

  @override
  String minutesBefore(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString মি. আগে';
  }

  @override
  String get silentNotification => 'নীরব নোটিফিকেশন';

  @override
  String get strongAlarm => 'তীব্র অ্যালার্ম';

  @override
  String jamaahReminderTitle(String prayerName) {
    return '$prayerName জামাত';
  }

  @override
  String get beforePrayerStart => 'নামাজের ওয়াক্ত শুরুর আগে';

  @override
  String get afterPrayerStart => 'নামাজের ওয়াক্ত শুরুর পরে';

  @override
  String get beforePrayerEnd => 'নামাজের ওয়াক্ত শেষের আগে';

  @override
  String get beforeJamaah => 'জামাতের আগে';

  @override
  String get afterJamaah => 'জামাতের পরে';

  @override
  String get silentLabel => 'নীরব';

  @override
  String get alarmLabel => 'অ্যালার্ম';

  @override
  String get silentDesc => 'শুধুমাত্র নোটিফিকেশন দেখাবে।';

  @override
  String get alarmDesc =>
      'অনুমতি সাপেক্ষে অ্যালার্ম স্ক্রীন সহ শক্তিশালী অ্যালার্ট।';

  @override
  String get noorReminderHubTitle => 'নূর রিমাইন্ডার হাব';

  @override
  String get noorReminderHubSubtitle =>
      'ব্যক্তিগতকৃত অ্যালার্মের সাথে আপনার দৈনন্দিন ইবাদত বজায় রাখুন';

  @override
  String get jamaahTimeNotConfigured =>
      'এই রিমাইন্ডারটি প্রিভিউ করতে প্রথমে জামাতের নিয়মিত সময় সেট করুন।';

  @override
  String get alarmsPrecise => 'অ্যালার্ম নির্ভুল';

  @override
  String get alarmsInexact => 'অ্যালার্ম নির্ভুল নয়';

  @override
  String nextAtTime(String time) {
    return 'পরবর্তী $time টায়';
  }

  @override
  String tomorrowAtTime(String time) {
    return 'আগামীকাল $time টায়';
  }

  @override
  String get notScheduled => 'নির্ধারিত নয়';

  @override
  String get smartSuggestionsTitle => 'স্মার্ট পরামর্শ';

  @override
  String get suggestionDismissed => 'পরামর্শটি বাতিল করা হয়েছে';

  @override
  String get suggestionRemindLater => '২৪ ঘণ্টার জন্য স্থগিত করা হয়েছে';

  @override
  String get suggestionApplied => 'প্রিসেট সফলভাবে সক্রিয় করা হয়েছে';

  @override
  String get beforeStartLabel => 'শুরুর আগে';

  @override
  String get afterStartLabel => 'শুরুর পরে';

  @override
  String get beforeEndLabel => 'শেষের আগে';

  @override
  String get beforeJamaahLabel => 'জামাতের আগে';

  @override
  String get afterJamaahLabel => 'জামাতের পরে';

  @override
  String get reminderTitleHint => 'রিমাইন্ডারের শিরোনাম লিখুন';

  @override
  String get reminderTitleRequired => 'রিমাইন্ডারের শিরোনাম আবশ্যক';

  @override
  String get reminderNoteHint => 'বিস্তারিত বা নোট লিখুন';

  @override
  String get categoryNameHint => 'ক্যাটাগরির নাম লিখুন';

  @override
  String lateCompletionSuggestionDescription(String time) {
    return 'আপনি সাধারণত এই রিমাইন্ডারটি দেরিতে সম্পন্ন করেন। এটিকে $time-এ নিয়ে গেলে সুবিধা হতে পারে।';
  }

  @override
  String bundlingSuggestionDescription(String time) {
    return 'আপনার খুব কাছাকাছি সময়ে ৩টি বা তার বেশি নোটিফিকেশন আছে। এগুলোকে $time-এ একত্রিত করবেন?';
  }

  @override
  String get categoryExists =>
      'এই নামের একটি ক্যাটাগরি ইতিমধ্যে বিদ্যমান রয়েছে।';

  @override
  String get selectIcon => 'আইকন নির্বাচন করুন';

  @override
  String get selectColorAccent => 'কালার অ্যাকসেন্ট নির্বাচন করুন';

  @override
  String get beforeWord => 'আগে';

  @override
  String get afterWord => 'পর';

  @override
  String minutesBeforeLabel(String offset, String label, String prayer) {
    return '$offset মি. $prayer-এর $label';
  }

  @override
  String minutesAfterLabel(String offset, String label, String prayer) {
    return '$offset মি. $prayer-এর $label';
  }

  @override
  String scheduledAtTime(String day, String time) {
    return '$day • $time';
  }

  @override
  String get shortMon => 'সোম';

  @override
  String get shortTue => 'মঙ্গল';

  @override
  String get shortWed => 'বুধ';

  @override
  String get shortThu => 'বৃহঃ';

  @override
  String get shortFri => 'শুক্র';

  @override
  String get shortSat => 'শনি';

  @override
  String get shortSun => 'রবি';

  @override
  String get fullScreenIntentPermissionTitle =>
      'ফুল-স্ক্রিন অ্যালার্ট বন্ধ আছে';

  @override
  String get fullScreenIntentPermissionSubtitle =>
      'ফোন লক থাকা অবস্থায় সরাসরি অ্যালার্ম স্ক্রিন দেখতে, সেটিংসে ফুল-স্ক্রিন নোটিফিকেশনের অনুমতি দিন।';

  @override
  String get fullScreenIntentPermissionGrant =>
      'ফুল-স্ক্রিন অ্যালার্টের অনুমতি দিন';

  @override
  String get strongAlarm_readinessTitle => 'স্ট্রং অ্যালার্ম প্রস্তুতি';

  @override
  String get strongAlarm_readinessDescription =>
      'Android অনুমতি দিলে আপনার অ্যালার্ম শব্দ, ভাইব্রেশন এবং ফুল-স্ক্রিন সতর্কতা দিতে পারবে।';

  @override
  String get strongAlarm_reliabilitySettingsTitle =>
      'স্ট্রং অ্যালার্ম নির্ভরযোগ্যতা';

  @override
  String get strongAlarm_reliabilitySettingsDescription =>
      'সঠিক সময়ে অ্যালার্ম রিমাইন্ডারের জন্য ব্যবহৃত অনুমতি ও ডিভাইস সেটিংস দেখুন।';

  @override
  String get strongAlarm_ready => 'স্ট্রং অ্যালার্ম প্রস্তুত';

  @override
  String get strongAlarm_setupNeeded => 'স্ট্রং অ্যালার্ম সেটআপ প্রয়োজন';

  @override
  String get strongAlarm_setupNeededDescription =>
      'নির্ভরযোগ্যভাবে বাজতে প্রয়োজনীয় অ্যালার্ম অনুমতিগুলো দিন।';

  @override
  String get strongAlarm_required => 'প্রয়োজনীয়';

  @override
  String get strongAlarm_recommended => 'সুপারিশকৃত';

  @override
  String get strongAlarm_notifications => 'নোটিফিকেশন';

  @override
  String get strongAlarm_compactReadyTitle => 'স্ট্রং অ্যালার্ম প্রস্তুত';

  @override
  String get strongAlarm_compactReadyDescription =>
      'আপনার অ্যালার্ম শব্দ ও ভাইব্রেশনসহ বাজবে। ফোন লক থাকলে এটি ফুল-স্ক্রিন খুলতে পারে।';

  @override
  String get strongAlarm_compactReadyWithTipsDescription =>
      'প্রয়োজনীয় অনুমতিগুলো দেওয়া আছে। কিছু ফোনে ঐচ্ছিক ব্যাটারি বা ব্যাকগ্রাউন্ড সেটিংস নির্ভরযোগ্যতা বাড়াতে পারে।';

  @override
  String get strongAlarm_compactReadyScreenOnNote =>
      'স্ক্রিন আগে থেকেই অন থাকলে Android উচ্চ অগ্রাধিকারের নোটিফিকেশন দেখাতে পারে।';

  @override
  String get strongAlarm_compactSetupNeededTitle =>
      'স্ট্রং অ্যালার্ম সেটআপ প্রয়োজন';

  @override
  String get strongAlarm_compactSetupNeededDescription =>
      'সঠিক অ্যালার্ম রিমাইন্ডারের জন্য প্রয়োজনীয় অনুমতিগুলো দিন।';

  @override
  String get strongAlarm_reliabilitySettings => 'নির্ভরযোগ্যতা সেটিংস';

  @override
  String get strongAlarm_fixNow => 'এখন ঠিক করুন';

  @override
  String get strongAlarm_viewTips => 'পরামর্শ দেখুন';

  @override
  String get strongAlarm_notificationsDescription =>
      'Android যেন অ্যালার্ম সতর্কতা ও অ্যাকশন বোতাম দেখাতে পারে।';

  @override
  String get strongAlarm_exactAlarm => 'নির্ভুল অ্যালার্ম';

  @override
  String get strongAlarm_exactAlarmDescription =>
      'রিমাইন্ডার যেন নির্ধারিত সময়ে বাজতে পারে।';

  @override
  String get strongAlarm_fullScreen => 'লক অবস্থায় ফুল-স্ক্রিন';

  @override
  String get strongAlarm_fullScreenWhenLocked => 'লক অবস্থায় ফুল-স্ক্রিন';

  @override
  String get strongAlarm_fullScreenDescription =>
      'ফোন লক বা স্ক্রিন বন্ধ থাকলে Android যেন অ্যালার্ম স্ক্রিন দেখাতে পারে।';

  @override
  String get strongAlarm_channelPriority => 'অ্যালার্ম নোটিফিকেশন অগ্রাধিকার';

  @override
  String get strongAlarm_alarmNotificationPriorityTitle =>
      'অ্যালার্ম নোটিফিকেশন অগ্রাধিকার';

  @override
  String get strongAlarm_channelPriorityDescription =>
      'অ্যালার্ম নোটিফিকেশন দৃশ্যমান ও জরুরি রাখে।';

  @override
  String get strongAlarm_batteryOptimization => 'ব্যাটারি অপ্টিমাইজেশন';

  @override
  String get strongAlarm_batteryOptimizationDescription =>
      'কঠোর ব্যাটারি সেভিং থাকা ফোনে ভালো ডেলিভারির জন্য সুপারিশকৃত।';

  @override
  String get strongAlarm_autoStart =>
      'অটো-স্টার্ট ও ব্যাকগ্রাউন্ড অ্যাক্টিভিটি';

  @override
  String get strongAlarm_autoStartBackgroundTitle =>
      'অটো-স্টার্ট ও ব্যাকগ্রাউন্ড অ্যাক্টিভিটি';

  @override
  String get strongAlarm_autoStartDescription =>
      'কিছু ফোনে রিস্টার্টের পরে বা অ্যাপ ব্যাকগ্রাউন্ডে থাকলে অ্যালার্ম চালাতে এটি সুপারিশকৃত।';

  @override
  String get strongAlarm_allowed => 'অনুমোদিত';

  @override
  String get strongAlarm_missing => 'অনুমতি প্রয়োজন';

  @override
  String get strongAlarm_high => 'উচ্চ';

  @override
  String get strongAlarm_notOptimized => 'অপ্টিমাইজ করা নেই';

  @override
  String get strongAlarm_optimized => 'অপ্টিমাইজ করা';

  @override
  String get strongAlarm_openSettings => 'সেটিংস খুলুন';

  @override
  String get strongAlarm_allow => 'অনুমতি দিন';

  @override
  String get strongAlarm_disableOptimization => 'অপ্টিমাইজেশন বন্ধ করুন';

  @override
  String get strongAlarm_manualCheck => 'ম্যানুয়াল চেক';

  @override
  String get strongAlarm_refresh => 'রিফ্রেশ';

  @override
  String get strongAlarm_screenOnNotice => 'স্ক্রিন অন থাকলে';

  @override
  String get strongAlarm_screenOnNoticeDescription =>
      'ফোনের স্ক্রিন আগে থেকেই অন থাকলে Android ফুল-স্ক্রিন খোলার বদলে অ্যালার্মকে উচ্চ অগ্রাধিকারের নোটিফিকেশন হিসেবে দেখাতে পারে। শব্দ ও ভাইব্রেশন তবুও চলবে।';

  @override
  String get strongAlarm_screenOnBehaviorTitle => 'স্ক্রিন অন থাকলে';

  @override
  String get strongAlarm_screenOnBehaviorDescription =>
      'ফোনের স্ক্রিন আগে থেকেই অন থাকলে Android ফুল-স্ক্রিন খোলার বদলে অ্যালার্মকে উচ্চ অগ্রাধিকারের নোটিফিকেশন হিসেবে দেখাতে পারে। শব্দ ও ভাইব্রেশন তবুও চলবে।';

  @override
  String get strongAlarm_oemXiaomiGuidance =>
      'Auto-start চালু করুন এবং Battery saver-এ No restrictions নির্বাচন করুন।';

  @override
  String get strongAlarm_oemOppoGuidance =>
      'Auto launch, Background activity এবং Battery optimization: Don\'t optimize চেক করুন।';

  @override
  String get strongAlarm_oemVivoGuidance =>
      'Auto-start চালু করুন এবং Background power consumption Allow করুন।';

  @override
  String get strongAlarm_oemSamsungGuidance =>
      'Battery Unrestricted করুন এবং Sleeping apps / Deep sleeping apps থেকে অ্যাপটি সরান।';

  @override
  String get strongAlarm_oemHuaweiGuidance =>
      'App launch খুলে Manage manually করুন এবং auto-launch, secondary launch ও background running চালু করুন।';

  @override
  String get strongAlarm_oemTranssionGuidance =>
      'Auto-start management চেক করুন এবং battery optimization-এ background activity অনুমতি দিন।';

  @override
  String get strongAlarm_advancedReliabilityGuidance =>
      'উন্নত নির্ভরযোগ্যতা নির্দেশনা';

  @override
  String get strongAlarm_showBatteryOptimizationGuidance =>
      'ব্যাটারি অপ্টিমাইজেশন নির্দেশনা দেখান';

  @override
  String get strongAlarm_showBatteryOptimizationGuidanceDescription =>
      'আরও নির্ভরযোগ্য অ্যালার্ম ডেলিভারির জন্য ব্যাটারি অপ্টিমাইজেশন বন্ধ করার পরামর্শ দেখান।';

  @override
  String get strongAlarm_showAutoStartGuidance =>
      'অটো-স্টার্ট/ব্যাকগ্রাউন্ড নির্দেশনা দেখান';

  @override
  String get strongAlarm_showAutoStartGuidanceDescription =>
      'ব্যাকগ্রাউন্ড অ্যাক্টিভিটি অনুমতি দেওয়ার জন্য নির্মাতা-নির্দিষ্ট নির্দেশনা দেখান।';

  @override
  String get strongAlarm_strictReliabilityWarnings =>
      'কঠোর নির্ভরযোগ্যতা সতর্কতা';

  @override
  String get strongAlarm_strictReliabilityWarningsDescription =>
      'সুপারিশকৃত নির্ভরযোগ্যতা সেটিংস সম্পন্ন না থাকলে সেভ করার আগে অতিরিক্ত সতর্কতা দেখান।';

  @override
  String get strongAlarm_r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'সুপারিশকৃত সেটিংসে নজর দেওয়া দরকার';

  @override
  String get strongAlarm_recommendedSettingsMissingDescription =>
      'কিছু ঐচ্ছিক নির্ভরযোগ্যতা সেটিংস এখনো সম্পন্ন নয়। আপনি এখন ঠিক করতে পারেন বা তবুও অ্যালার্ম সেভ করতে পারেন।';

  @override
  String get strongAlarm_fixSettings => 'সেটিংস ঠিক করুন';

  @override
  String get strongAlarm_saveAnyway => 'তবুও সেভ করুন';

  @override
  String get reminderReliabilityTitle => 'রিমাইন্ডার নির্ভরযোগ্যতা';

  @override
  String get reminderReliabilityReady => 'প্রস্তুত';

  @override
  String get reminderReliabilityNeedsAttention => 'নজর দেওয়া দরকার';

  @override
  String get reminderReliabilityReview => 'রিভিউ করুন';

  @override
  String get reminderReliabilityChecking =>
      'রিমাইন্ডার সেটিংস চেক করা হচ্ছে...';

  @override
  String get reminderReliabilityUnknown =>
      'এখন রিমাইন্ডার নির্ভরযোগ্যতা চেক করা যাচ্ছে না।';

  @override
  String get reminderReliabilityAllReadyMessage =>
      'এই ডিভাইসে রিমাইন্ডার ও স্ট্রং অ্যালার্ম প্রস্তুত।';

  @override
  String get reminderReliabilityItemsNeedAttention =>
      'টি বিষয় স্ট্রং অ্যালার্মের জন্য নজর দেওয়া দরকার';

  @override
  String get reminderReliabilityDescription =>
      'নোটিফিকেশন রিমাইন্ডার ও ফুল-স্ক্রিন স্ট্রং অ্যালার্মে প্রভাব ফেলে এমন ফোন সেটিংস চেক করুন।';

  @override
  String get reminderReliabilityNotificationsTitle => 'নোটিফিকেশন';

  @override
  String get reminderReliabilityNotificationsMessage =>
      'Android যেন রিমাইন্ডার সতর্কতা ও অ্যাকশন বোতাম দেখাতে পারে।';

  @override
  String get reminderReliabilityExactAlarmTitle => 'নির্ভুল অ্যালার্ম';

  @override
  String get reminderReliabilityExactAlarmMessage =>
      'রিমাইন্ডার যেন নির্ধারিত সময়ে বাজতে পারে।';

  @override
  String get reminderReliabilityBatteryTitle => 'ব্যাকগ্রাউন্ড অটো-স্টার্ট';

  @override
  String get reminderReliabilityBatteryMessage =>
      'অপশনাল: Realme/Xiaomi এর মতো ফোনে অ্যালার্ম ঠিকমতো কাজ করার জন্য এটি চালু করা জরুরি।';

  @override
  String get reminderReliabilityFullScreenTitle => 'ফুল-স্ক্রিন অ্যালার্ম';

  @override
  String get reminderReliabilityFullScreenMessage =>
      'ফোন লক থাকলে স্ট্রং অ্যালার্ম যেন অ্যালার্ম স্ক্রিন খুলতে পারে।';

  @override
  String get reminderReliabilityStrongChannelTitle =>
      'স্ট্রং অ্যালার্ম সার্ভিস চ্যানেল';

  @override
  String get reminderReliabilityStrongChannelMessage =>
      'অ্যালার্ম সার্ভিস শব্দ বাজানোর সময় ফুল-স্ক্রিন স্ট্রং অ্যালার্ম দৃশ্যমান রাখে।';

  @override
  String get reminderReliabilityStrongAlarmFallbackChannelTitle =>
      'স্ট্রং অ্যালার্ম ফলব্যাক সাউন্ড';

  @override
  String get reminderReliabilityStrongAlarmFallbackChannelMessage =>
      'নেটিভ স্ট্রং অ্যালার্ম সার্ভিস কাজ না করলে ব্যবহৃত শব্দযুক্ত নোটিফিকেশন ফলব্যাক নিয়ন্ত্রণ করে।';

  @override
  String get reminderReliabilityChannelsTitle => 'রিমাইন্ডার চ্যানেল';

  @override
  String get reminderReliabilityChannelsMessage =>
      'জেন্টল ও সাইলেন্ট রিমাইন্ডার নোটিফিকেশন চ্যানেল চালু রাখে।';

  @override
  String get reminderReliabilityGentleChannelTitle =>
      'জেন্টল রিমাইন্ডার সাউন্ড';

  @override
  String get reminderReliabilityGentleChannelMessage =>
      'সাধারণ রিমাইন্ডার নোটিফিকেশনের শব্দ ও ভাইব্রেশন নিয়ন্ত্রণ করে।';

  @override
  String get reminderReliabilityPrayerChannelTitle =>
      'নামাজের অ্যালার্ট সাউন্ড';

  @override
  String get reminderReliabilityPrayerChannelMessage =>
      'নামাজের রিমাইন্ডার নোটিফিকেশনের শব্দ ও ভাইব্রেশন নিয়ন্ত্রণ করে।';

  @override
  String get reminderReliabilityAzkarChannelTitle => 'আজকার অ্যালার্ট সাউন্ড';

  @override
  String get reminderReliabilityAzkarChannelMessage =>
      'আজকার ও জিকির রিমাইন্ডার নোটিফিকেশনের শব্দ ও ভাইব্রেশন নিয়ন্ত্রণ করে।';

  @override
  String get reminderReliabilityJamaahChannelTitle => 'জামাআত অ্যালার্ট সাউন্ড';

  @override
  String get reminderReliabilityJamaahChannelMessage =>
      'জামাআত রিমাইন্ডার নোটিফিকেশনের শব্দ ও ভাইব্রেশন নিয়ন্ত্রণ করে।';

  @override
  String get reminderReliabilitySilentChannelTitle => 'সাইলেন্ট রিমাইন্ডার';

  @override
  String get reminderReliabilitySilentChannelMessage =>
      'শব্দ ছাড়া দৃশ্যমান ভাইব্রেটিং রিমাইন্ডার চালু রাখে।';

  @override
  String get reminderReliabilityChannelMissing =>
      'Android নোটিফিকেশন চ্যানেলটি পাওয়া যাচ্ছে না।';

  @override
  String get reminderReliabilityChannelImportanceLow =>
      'নোটিফিকেশনের অগ্রাধিকার খুব কম।';

  @override
  String get reminderReliabilityChannelSoundMissing => 'শব্দ বন্ধ করা আছে।';

  @override
  String get reminderReliabilitySilentChannelSoundEnabled =>
      'নীরব রিমাইন্ডারের জন্য শব্দ বন্ধ থাকা উচিত।';

  @override
  String get reminderReliabilityChannelVibrationDisabled =>
      'ভাইব্রেশন বন্ধ করা আছে।';

  @override
  String get reminderReliabilityOptionalChannelMessage =>
      'বর্তমানে চালু থাকা কোনো রিমাইন্ডার এই চ্যানেলের ওপর নির্ভর করে না।';

  @override
  String get reminderReliabilityBackgroundTitle => 'ব্যাকগ্রাউন্ড অ্যাক্টিভিটি';

  @override
  String get reminderReliabilityBackgroundMessage =>
      'কিছু ফোনে নির্ভরযোগ্য অ্যালার্মের জন্য অটো-স্টার্ট বা আনরেস্ট্রিক্টেড ব্যাকগ্রাউন্ড অ্যাক্টিভিটি দরকার হতে পারে।';

  @override
  String get reminderReliabilityDoNotDisturbTitle => 'ডু নট ডিস্টার্ব';

  @override
  String get reminderReliabilityDoNotDisturbMessage =>
      'ডু নট ডিস্টার্ব এই ডিভাইসে রিমাইন্ডার শব্দ বন্ধ করতে পারে।';

  @override
  String get reminderReliabilityNativeBridgeTitle => 'নেটিভ অ্যালার্ম ব্রিজ';

  @override
  String get reminderReliabilityNativeBridgeMessage =>
      'Android অ্যালার্ম ব্রিজ সাড়া দেয়নি, তাই স্ট্রং অ্যালার্ম পাওয়া নাও যেতে পারে।';

  @override
  String get reminderReliabilityOpenSettings => 'সেটিংস খুলুন';

  @override
  String get reminderReliabilityRequestPermission => 'অনুমতি দিন';

  @override
  String get testSilentReminder => 'নীরব রিমাইন্ডারের টেস্ট';

  @override
  String get testSilentReminderBody => 'টেস্ট সফল — নীরব রিমাইন্ডার কাজ করছে।';

  @override
  String get testGentleReminder => 'মৃদু রিমাইন্ডারের টেস্ট';

  @override
  String get testGentleReminderBody => 'টেস্ট সফল — মৃদু রিমাইন্ডার কাজ করছে।';

  @override
  String get testStrongAlarm => 'তীব্র অ্যালার্ম পরীক্ষা করুন';

  @override
  String get testSilentReminderScheduled =>
      '২০ সেকেন্ড পরের জন্য নীরব টেস্ট রিমাইন্ডার সেট করা হয়েছে।';

  @override
  String get testGentleReminderScheduled =>
      '২০ সেকেন্ড পরের জন্য মৃদু টেস্ট রিমাইন্ডার সেট করা হয়েছে।';

  @override
  String get reminderReliabilityTestAlarm =>
      '৩০ সেকেন্ড পরে স্ট্রং অ্যালার্ম টেস্ট করুন';

  @override
  String get reminderReliabilityCancelTestAlarm => 'টেস্ট অ্যালার্ম বাতিল করুন';

  @override
  String get reminderReliabilityTestTitle => 'রিমাইন্ডার নির্ভরযোগ্যতা টেস্ট';

  @override
  String get reminderReliabilityTestBody =>
      'এই টেস্ট অ্যালার্ম এই ডিভাইসে স্ট্রং অ্যালার্ম বাজতে পারে কিনা নিশ্চিত করে।';

  @override
  String get reminderReliabilityTestScheduled =>
      '৩০ সেকেন্ড পরের জন্য টেস্ট অ্যালার্ম সেট করা হয়েছে।';

  @override
  String get reminderReliabilityTestFailed => 'টেস্ট অ্যালার্ম সেট করা যায়নি।';

  @override
  String get reminderReliabilityWakeHelperWarning =>
      'নোটিফিকেশন সেট করা হয়েছে, তবে এই ডিভাইসে লক-স্ক্রিন ওয়েক নিশ্চিত করা যায়নি।';

  @override
  String get reminderReliabilityExactAlarmTestDelayWarning =>
      'এক্স্যাক্ট অ্যালার্ম অনুমতি বন্ধ আছে, তাই লক-স্ক্রিন টেস্ট রিমাইন্ডার দেরিতে আসতে পারে।';

  @override
  String get reminderReliabilityTestCancelled =>
      'টেস্ট অ্যালার্ম বাতিল করা হয়েছে।';

  @override
  String get reminderReliabilityTestCancelFailed =>
      'টেস্ট অ্যালার্ম বাতিল করা যায়নি।';

  @override
  String get reminderReliabilityDuplicatesTitle => 'ডুপ্লিকেট রিমাইন্ডার';

  @override
  String get reminderReliabilityDuplicatesMessageNone => 'নেই';

  @override
  String get reminderReliabilityDuplicatesMessageFound =>
      'ডুপ্লিকেট পাওয়া গেছে';

  @override
  String get reminderReliabilityPendingAlarmsTitle =>
      'অপেক্ষমাণ নেটিভ অ্যালার্ম';

  @override
  String reminderReliabilityPendingAlarmsMessage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'বর্তমানে $countStringটি নেটিভ অ্যালার্ম অপেক্ষমাণ';
  }

  @override
  String get reminderReliabilityLastTestTitle => 'সর্বশেষ টেস্ট';

  @override
  String get reminderReliabilityLastTestPassed => 'পাস করেছে';

  @override
  String get reminderReliabilityLastTestFailed => 'ফেইল করেছে';

  @override
  String get reminderReliabilityLastTestNotTested => 'টেস্ট করা হয়নি';

  @override
  String get reminderReliabilityRepairDuplicates => 'ঠিক করুন';

  @override
  String get reminderHubTitle => 'রিমাইন্ডার হাব';

  @override
  String get reminderHubSubtitle =>
      'আপনার আজকের নামাজ, জিকির এবং আমলের রিমাইন্ডার।';

  @override
  String get reminderTabToday => 'আজ';

  @override
  String get reminderTabReminders => 'রিমাইন্ডার';

  @override
  String get reminderTabSetup => 'সেটআপ';

  @override
  String get addCustomReminder => 'কাস্টম রিমাইন্ডার';

  @override
  String get todaysRemindersTitle => 'আজকের রিমাইন্ডার';

  @override
  String get reminderUpcomingSectionTitle => 'আসন্ন';

  @override
  String get reminderEarlierSectionTitle => 'আজকের আগের রিমাইন্ডার';

  @override
  String get reminderCompatibleSourceNote =>
      'দৈনিক সম্পন্ন ট্র্যাকিং প্রস্তুত না হওয়া পর্যন্ত বিদ্যমান আসন্ন রিমাইন্ডার সোর্স ব্যবহার করা হচ্ছে।';

  @override
  String get reminderNoUpcomingToday => 'আজ আর কোনো আসন্ন রিমাইন্ডার নেই।';

  @override
  String get reminderNoEarlierToday => 'আজ এখনো আগের কোনো রিমাইন্ডার নেই।';

  @override
  String get reminderNoNextReminderToday => 'আজ কোনো আসন্ন রিমাইন্ডার নেই।';

  @override
  String get reminderPrayerLocationWarning =>
      'নামাজ-সম্পর্কিত রিমাইন্ডারের সঠিক সময় দেখাতে আগে নামাজের লোকেশন সেটিংস দিন।';

  @override
  String get reminderRuleDaily => 'দৈনিক';

  @override
  String get reminderRuleWeekly => 'সাপ্তাহিক';

  @override
  String get reminderTimeNow => 'এখন';

  @override
  String reminderTimeIn(String time) {
    return '$time পরে';
  }

  @override
  String reminderTimeTriggeredAgo(String time) {
    return '$time আগে ট্রিগার হয়েছে';
  }

  @override
  String reminderTimeWithRemaining(String time, String remaining) {
    return '$time · $remaining';
  }

  @override
  String reminderRuleWithDelivery(String summary, String delivery) {
    return '$summary · $delivery';
  }

  @override
  String reminderTimeMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesStringমি';
  }

  @override
  String reminderTimeHours(int hours) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '$hoursStringঘ';
  }

  @override
  String reminderTimeHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$hoursStringঘ $minutesStringমি';
  }

  @override
  String get reminderStatusUpcoming => 'আসন্ন';

  @override
  String get reminderStatusTriggered => 'ট্রিগার হয়েছে';

  @override
  String get reminderStatusMissed => 'মিস হয়েছে';

  @override
  String get reminderStatusDismissed => 'বন্ধ করা হয়েছে';

  @override
  String get reminderStatusSnoozed => 'স্নুজ করা হয়েছে';

  @override
  String get reminderStatusCompleted => 'সম্পন্ন';

  @override
  String reminderNextSummary(String time, String remaining) {
    return 'পরবর্তী: $time · $remaining';
  }

  @override
  String reminderRingsIn(String remaining) {
    return 'বাজবে $remaining';
  }

  @override
  String get reminderPreviewTomorrow => 'আগামীকাল';

  @override
  String get reminderPreviewLoading => 'রিমাইন্ডারের সঠিক সময় লোড হচ্ছে…';

  @override
  String get reminderPrayerPreviewUnavailable =>
      'নামাজের সঠিক সময় সাময়িকভাবে পাওয়া যাচ্ছে না। ইন্টারনেট সংযোগ এবং নামাজের সেটিংস দেখুন।';

  @override
  String get reminderBasicSetupTitle => 'বেসিক সেটআপ';

  @override
  String get reminderBasicSetupDescription =>
      'এই তিনটি বেসিক অনুমতি দিয়ে শুরু করুন। এগুলো চালু থাকলে বেশিরভাগ ফোনে রিমাইন্ডার ঠিকভাবে কাজ করে।';

  @override
  String get reminderAdvancedTroubleshootingTitle => 'অ্যাডভান্সড ট্রাবলশুটিং';

  @override
  String get reminderAdvancedTroubleshootingDescription =>
      'বেসিক সেটআপের পরও রিমাইন্ডার কাজ না করলে ব্যাটারি অপ্টিমাইজেশন এবং অটো-স্টার্ট/ব্যাকগ্রাউন্ড অ্যাক্টিভিটি সেটিংস দেখুন।';

  @override
  String get reminderAdvancedDiagnosticsTitle => 'অ্যাডভান্সড ডায়াগনস্টিকস';

  @override
  String get reminderAdvancedDiagnosticsDescription =>
      'আরও গভীরভাবে সমস্যা খুঁজতে টেকনিক্যাল নোটিফিকেশন চ্যানেল এবং নেটিভ অ্যালার্ম চেক।';

  @override
  String get remindersCustomGroupTitle => 'কাস্টম রিমাইন্ডার';

  @override
  String get remindersHeaderTitle => 'রিমাইন্ডার';

  @override
  String get remindersHeaderSubtitle =>
      'নামাজ, আমল, জিকির এবং দৈনন্দিন রুটিনের জন্য মৃদু নোটিফিকেশন বা তীব্র অ্যালার্ম সেট করুন।';

  @override
  String get remindersQuickCreateTitle => 'দ্রুত তৈরি';

  @override
  String get reminderQuickActionPrayer => 'নামাজ';

  @override
  String get reminderQuickActionDaily => 'দৈনিক';

  @override
  String get reminderQuickActionWeekly => 'সাপ্তাহিক';

  @override
  String get reminderQuickActionCustom => 'কাস্টম';

  @override
  String get reminderQuickActionStrongAlarm => 'তীব্র অ্যালার্ম';

  @override
  String get remindersPrayerReminderTitle => 'নামাজের রিমাইন্ডার';

  @override
  String get remindersPrayerReminderSubtitle =>
      'নামাজের সময় অনুযায়ী স্বয়ংক্রিয় রিমাইন্ডার।';

  @override
  String get remindersDailyReminderTitle => 'দৈনিক রিমাইন্ডার';

  @override
  String get remindersDailyReminderSubtitle =>
      'প্রতিদিন একটি নির্দিষ্ট সময় সেট করুন।';

  @override
  String get remindersWeeklyReminderTitle => 'সাপ্তাহিক রিমাইন্ডার';

  @override
  String get remindersWeeklyReminderSubtitle =>
      'সপ্তাহের নির্দিষ্ট দিনগুলোতে পুনরাবৃত্তি করুন।';

  @override
  String get remindersUpcomingTitle => 'আসন্ন রিমাইন্ডারসমূহ';

  @override
  String get remindersNoUpcomingTitle =>
      'কোনো আসন্ন রিমাইন্ডার নেই। অভ্যাসে নিয়মিত হতে আপনার প্রথম রিমাইন্ডারটি তৈরি করুন।';

  @override
  String get remindersPrayerGroupTitle => 'নামাজের রিমাইন্ডার';

  @override
  String get remindersDailyGroupTitle => 'দৈনিক রিমাইন্ডার';

  @override
  String get remindersWeeklyGroupTitle => 'সাপ্তাহিক রিমাইন্ডার';

  @override
  String get remindersOtherGroupTitle => 'অন্যান্য রিমাইন্ডার';

  @override
  String get upcomingPrayerRemindersTitle => 'আসন্ন নামাজের রিমাইন্ডার';

  @override
  String get upcomingAmalRemindersTitle => 'আসন্ন আমলের রিমাইন্ডার';

  @override
  String get upcomingCustomRemindersTitle => 'আসন্ন কাস্টম রিমাইন্ডার';

  @override
  String get upcomingPrayersAndAmalsTitle => 'আসন্ন নামাজ ও আমলের রিমাইন্ডার';

  @override
  String get prayerAndAmalRemindersTitle => 'নামাজ ও আমল রিমাইন্ডার';

  @override
  String get prayerAndAmalRemindersSubtitle =>
      '৫ ওয়াক্ত নামাজ এবং ৩টি দৈনন্দিন আমল রিমাইন্ডার পরিচালনা করুন।';

  @override
  String get customRemindersTitle => 'কাস্টম রিমাইন্ডার';

  @override
  String get customRemindersSubtitle => 'আপনার ব্যক্তিগত রিমাইন্ডারসমূহ।';

  @override
  String get noCustomRemindersYet => 'এখনো কোনো কাস্টম রিমাইন্ডার নেই।';

  @override
  String get newCustomReminderTitle => 'নতুন কাস্টম রিমাইন্ডার';

  @override
  String get editCustomReminderTitle => 'কাস্টম রিমাইন্ডার পরিবর্তন';

  @override
  String get reminderDeliverySilentTitle => 'নীরব';

  @override
  String get reminderDeliverySilentDescription =>
      'শুধুমাত্র নোটিফিকেশন, কোনো শব্দ নেই।';

  @override
  String get reminderDeliveryGentleTitle => 'মৃদু';

  @override
  String get reminderDeliveryGentleDescription =>
      'ডিভাইসের ডিফল্ট নোটিফিকেশন শব্দ।';

  @override
  String get reminderDeliveryFullScreenOptionTitle =>
      'লক-স্ক্রিনে ফুল-স্ক্রিন দেখান';

  @override
  String get reminderDeliveryFullScreenOptionDesc =>
      'লক-স্ক্রিনে পুরো স্ক্রিন জুড়ে দেখাবে। স্ক্রিন জ্বলবে কি না সেটিংসে ঠিক করুন।';

  @override
  String reminderDeliveryFullScreenLabel(String style) {
    return '$style · ফুল-স্ক্রিন';
  }

  @override
  String get reminderFullScreenSilentDescription =>
      'শব্দ বা ভাইব্রেশন ছাড়াই লক-স্ক্রিনে পুরো স্ক্রিনে দেখাবে।';

  @override
  String get reminderFullScreenGentleDescription =>
      'লক-স্ক্রিনে পুরো স্ক্রিনে দেখাবে, সাথে একবার ছোট শব্দ।';

  @override
  String get reminderFullScreenPermissionWarning =>
      'ফুল-স্ক্রিনের অনুমতি বন্ধ আছে। এর বদলে সাধারণ নোটিফিকেশন আসবে।';

  @override
  String get reminderFullScreenTestButton =>
      'লক-স্ক্রিনে পরীক্ষা করুন (২০ সেকেন্ড পরে)';

  @override
  String get reminderFullScreenPreviewButton => 'ফুল-স্ক্রিন প্রিভিউ দেখুন';

  @override
  String get reminderFullScreenPreviewFailed => 'প্রিভিউ খোলা যায়নি।';

  @override
  String reminderSameMinuteWarning(String names) {
    return 'এই সময়ে আরেকটা রিমাইন্ডার আছে: $names। শব্দ বাজবে শুধু একটাতে।';
  }

  @override
  String get reminderSameMinuteMoveFive => '৫ মিনিট পরে দিন';

  @override
  String get reminderFullScreenTestScheduled =>
      '২০ সেকেন্ড পরের জন্য টেস্ট সেট হয়েছে। ফোন লক করে স্ক্রিন বন্ধ করে দিন।';

  @override
  String get reminderFullScreenTestFailed =>
      'ফুল-স্ক্রিন টেস্ট সেট করা যায়নি। নোটিফিকেশনের অনুমতি দেখুন।';

  @override
  String get reminderFullScreenSnoozeAction => '১০ মিনিট পরে মনে করান';

  @override
  String get reminderFullScreenOpenAppAction => 'অ্যাপে খুলুন';

  @override
  String get fullScreenReminderSettingsTitle => 'ফুল-স্ক্রিন রিমাইন্ডার';

  @override
  String get fullScreenReminderSettingsSubtitle =>
      'নীরব/মৃদু ফুল-স্ক্রিন রিমাইন্ডার লক-স্ক্রিনে কীভাবে আসবে।';

  @override
  String get fullScreenWakeScreenOnTitle => 'স্ক্রিন জ্বলে উঠবে';

  @override
  String get fullScreenWakeScreenOnDesc =>
      'রিমাইন্ডারের সময় স্ক্রিন নিজে জ্বলে উঠে লক-স্ক্রিনে রিমাইন্ডার দেখাবে।';

  @override
  String get fullScreenWakeScreenOffTitle => 'স্ক্রিন বন্ধই থাকবে';

  @override
  String get fullScreenWakeScreenOffDesc =>
      'স্ক্রিন জ্বলবে না। পরে স্ক্রিন চালু করলেই রিমাইন্ডারটি সামনে দেখাবে।';

  @override
  String get fullScreenPermissionOff =>
      'ফুল-স্ক্রিনের অনুমতি বন্ধ। রিমাইন্ডার সাধারণ নোটিফিকেশন হয়ে আসবে।';

  @override
  String get fullScreenPermissionOpenSettings => 'অনুমতি দিন';

  @override
  String get fullScreenTestReminderTitle => 'টেস্ট রিমাইন্ডার';

  @override
  String get fullScreenTestReminderBody =>
      'ফুল-স্ক্রিন রিমাইন্ডার দেখতে এমন হবে।';

  @override
  String get reminderDeliveryStrongTitle => 'তীব্র অ্যালার্ম';

  @override
  String get reminderDeliveryStrongDescription =>
      'ভাইব্রেশন ও অ্যালার্ম স্ক্রিন সহ বাজবে।';

  @override
  String get reminderStrongReliabilityWarning =>
      'নির্ভরযোগ্য তীব্র অ্যালার্মের জন্য কিছু সেটিংসে নজর দেওয়া প্রয়োজন।';

  @override
  String get reminderReviewReliability => 'পর্যালোচনা';

  @override
  String get reminderPreviewTitle => 'প্রিভিউ';

  @override
  String get reminderCreateTitle => 'নতুন রিমাইন্ডার';

  @override
  String get reminderEditTitle => 'রিমাইন্ডার এডিট';

  @override
  String get reminderCreateButton => 'রিমাইন্ডার তৈরি করুন';

  @override
  String get reminderSaveChangesButton => 'পরিবর্তন সংরক্ষণ করুন';

  @override
  String get r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'সুপারিশকৃত সেটিংসে নজর দেওয়া দরকার';

  @override
  String get reminderTypeLockedTitle => 'টাইপ পরিবর্তন লক করা আছে';

  @override
  String get reminderTypeLockedMessage =>
      'এডিট করার সময় রিমাইন্ডারের টাইপ পরিবর্তন করা যায় না। অন্য টাইপের জন্য নতুন রিমাইন্ডার তৈরি করুন।';

  @override
  String get reminderPrayerTimingTitle => 'নামাজের সময়';

  @override
  String get reminderOffsetMinutesTitle => 'অফসেট মিনিট';

  @override
  String reminderSnoozeMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString মিনিট স্নুজ';
  }

  @override
  String get reminderSnoozeDurationTitle => 'স্নুজ করার সময়কাল';

  @override
  String get reminderRingtoneTitle => 'রিংটোন';

  @override
  String get ringtoneDefault => 'ডিফল্ট';

  @override
  String get ringtoneBeep => 'বিপ বিপ';

  @override
  String get ringtoneAzan => 'আযান';

  @override
  String get forgotPassword => 'পাসওয়ার্ড ভুলে গেছেন?';

  @override
  String get resetPasswordTitle => 'পাসওয়ার্ড রিসেট';

  @override
  String get resetPasswordSubtitle =>
      'আপনার ইমেইল ঠিকানা লিখুন এবং আমরা আপনাকে পাসওয়ার্ড রিসেট করার জন্য একটি লিংক পাঠাবো।';

  @override
  String get sendResetLink => 'রিসেট লিংক পাঠান';

  @override
  String get resetLinkSentTitle => 'আপনার ইনবক্স চেক করুন';

  @override
  String get resetLinkSentSubtitle =>
      'আমরা আপনার ইমেইল ঠিকানায় একটি পাসওয়ার্ড রিসেট লিংক পাঠিয়েছি। অনুগ্রহ করে আপনার ইনবক্স এবং স্প্যাম ফোল্ডার চেক করুন।';

  @override
  String get updatePasswordTitle => 'নতুন পাসওয়ার্ড তৈরি করুন';

  @override
  String get updatePasswordSubtitle =>
      'আপনার নতুন পাসওয়ার্ডটি পূর্বে ব্যবহৃত পাসওয়ার্ড থেকে আলাদা হতে হবে।';

  @override
  String get newPassword => 'নতুন পাসওয়ার্ড';

  @override
  String get confirmPassword => 'পাসওয়ার্ড নিশ্চিত করুন';

  @override
  String get updatePasswordBtn => 'পাসওয়ার্ড আপডেট করুন';

  @override
  String get passwordUpdatedTitle => 'পাসওয়ার্ড আপডেট হয়েছে';

  @override
  String get passwordUpdatedSubtitle =>
      'আপনার পাসওয়ার্ড সফলভাবে পরিবর্তন করা হয়েছে।';

  @override
  String get authErrorPasswordsDoNotMatch => 'পাসওয়ার্ড মিলছে না.';

  @override
  String get reminderAlarmFallbackTitle => 'রিমাইন্ডার';

  @override
  String get reminderAlarmFallbackMessage => 'একটি রিমাইন্ডারের সময় হয়েছে।';

  @override
  String get reminderAlarmDismiss => 'অ্যালার্ম বন্ধ করুন';

  @override
  String get reminderAlarmSnooze => 'অ্যালার্ম স্নুজ করুন';

  @override
  String get widgetFardCompactAction => 'পড়েছি';

  @override
  String get widgetFardCompactCompleted => 'ফরজ ✓';

  @override
  String get widgetOpenPrayerCompact => 'নামাজ খুলুন';

  @override
  String get widgetNextCompact => 'পরবর্তী';

  @override
  String get widgetRowFard => 'ফরজ:';

  @override
  String get routineWidgetTitle => 'আজকের রুটিন';

  @override
  String get routineWidgetNow => 'এখন';

  @override
  String get routineWidgetEmpty => 'আজ রুটিনে কিছু নেই';

  @override
  String get widgetRowExtra => 'সুন্নাহ:';

  @override
  String get widgetRowMissed => 'বাদ:';

  @override
  String get widgetFardJamaahShort => 'জা';

  @override
  String get widgetFardAwalShort => 'আ';

  @override
  String get widgetFardLateShort => 'দে';

  @override
  String get widgetMarkFard => 'ফরজ পড়েছি';

  @override
  String get widgetFardDone => 'ফরজ ✓';

  @override
  String get widgetBeforeShort => 'আগে';

  @override
  String get widgetAfterShort => 'পরে';

  @override
  String get widgetWitrShort => 'বিতর';

  @override
  String widgetTimeRemaining(String time) {
    return 'বাকি $time';
  }

  @override
  String get widgetTimeRemainingPrefix => 'বাকি';

  @override
  String homeSmartPrayerEndingTitle(String prayerName) {
    return '$prayerName এর সময় প্রায় শেষ';
  }

  @override
  String get homeSmartPrayerEndingSubtitle =>
      'সময় শেষ হওয়ার আগে আপনার নামাজ আদায় করুন।';

  @override
  String get homeSmartPrayerEndingReason =>
      'বর্তমানের নামাজের সময় প্রায় শেষ হওয়ার কারণে এটি দেখাচ্ছে।';

  @override
  String homeSmartPrayerWindowRoutineTitle(String routineSlotLabel) {
    return 'আপনার $routineSlotLabel রুটিন সম্পন্ন করুন';
  }

  @override
  String homeSmartPrayerWindowRoutineSubtitle(String itemName) {
    return '$itemName এখনও বাকি আছে।';
  }

  @override
  String get homeSmar9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'এই রুটিনটি বর্তমান নামাজের সময়ের সাথে মিলে যায় বলে এটি দেখাচ্ছে।';

  @override
  String get homeSmartPostPrayerTitle => 'নামাজের পর চালিয়ে যান';

  @override
  String homeSmartPostPrayerSubtitle(String itemName) {
    return '$itemName এখনও বাকি আছে।';
  }

  @override
  String homeSmartPostPrayerReason(String prayerName) {
    return 'আপনি সম্প্রতি $prayerName আদায় করেছেন বলে এটি দেখাচ্ছে।';
  }

  @override
  String homeSmartRoutineSlotTitle(String routineSlotLabel) {
    return 'আপনার $routineSlotLabel রুটিন বাকি আছে';
  }

  @override
  String homeSmartRoutineSlotSubtitle(String itemName) {
    return '$itemName এখনও অসম্পূর্ণ।';
  }

  @override
  String get homeSmartRoutineSlotReason =>
      'এই রুটিনটি বর্তমান সময়ের সাথে মানানসই বলে এটি দেখাচ্ছে।';

  @override
  String get homeSmartDayEndingTitle => 'দিন শেষ হওয়ার আগে ছোট্ট একটি পদক্ষেপ';

  @override
  String homeSmartDayEndingSubtitle(String itemName) {
    return '$itemName এখনও বাকি আছে।';
  }

  @override
  String get homeSmartDayEndingReason =>
      'দিন প্রায় শেষ হওয়ার কারণে এটি দেখাচ্ছে।';

  @override
  String get homeSmartCompleteNowAction => 'এখনই সম্পন্ন করুন';

  @override
  String get homeSmartLowEffortTitle => 'ছোট একটি কাজ দিয়ে শুরু করুন';

  @override
  String homeSmartLowEffortSubtitle(String itemName) {
    return '$itemName দিয়ে আজকের দিনটি সচল রাখতে পারেন।';
  }

  @override
  String get homeSmartLowEffortReason =>
      'অনেকগুলো কাজ বাকি আছে এবং এটি শুরু করা সহজ বলে এটি দেখাচ্ছে।';

  @override
  String get homeSmartAdaptiveTitle => 'আপনার পরবর্তী সেরা পদক্ষেপ';

  @override
  String homeSmartAdaptiveSubtitle(String itemName) {
    return '$itemName এখনও বাকি আছে।';
  }

  @override
  String get homeSmartAdaptiveReason =>
      'আজকের বর্তমান অগ্রগতির ওপর ভিত্তি করে এটি দেখাচ্ছে।';

  @override
  String get homeSmartSilentSuccessTitle => 'আজকের মূল রুটিন সম্পন্ন হয়েছে';

  @override
  String get homeSmartSilentSuccessSubtitle => 'আপনি আজকের জন্য সঠিক পথে আছেন।';

  @override
  String get homeSmartSilentSuccessReason =>
      'আপনার মূল ট্র্যাক করা আইটেমগুলো সম্পন্ন হয়েছে বলে এটি দেখাচ্ছে।';

  @override
  String get routineSlotAfterIsha => 'এশার পর';

  @override
  String get routineSlotCustom => 'কাস্টম';

  @override
  String get reminderChannelSoftName => 'নীরব রিমাইন্ডার';

  @override
  String get reminderChannelSoftDescription =>
      'শব্দ ছাড়া শান্ত রিমাইন্ডার নোটিফিকেশন।';

  @override
  String get reminderChannelGentleName => 'মৃদু রিমাইন্ডার';

  @override
  String get reminderChannelGentleDescription =>
      'ডিভাইসের নোটিফিকেশন শব্দসহ দৈনন্দিন রিমাইন্ডার।';

  @override
  String get reminderChannelFullScreenSilentName =>
      'নীরব ফুল-স্ক্রিন রিমাইন্ডার';

  @override
  String get reminderChannelFullScreenSilentDescription =>
      'শব্দ বা ভাইব্রেশন ছাড়া লক-স্ক্রিন রিমাইন্ডার।';

  @override
  String get reminderChannelFullScreenGentleName =>
      'মৃদু ফুল-স্ক্রিন রিমাইন্ডার';

  @override
  String get reminderChannelFullScreenGentleDescription =>
      'একবার ছোট শব্দসহ লক-স্ক্রিন রিমাইন্ডার।';

  @override
  String get reminderChannelPrayerName => 'নামাজ অ্যালার্ট';

  @override
  String get reminderChannelPrayerDescription =>
      'ডিভাইসের নোটিফিকেশন শব্দসহ নামাজের সময়ের রিমাইন্ডার নোটিফিকেশন।';

  @override
  String get reminderChannelStrongServiceName => 'স্ট্রং অ্যালার্ম সার্ভিস';

  @override
  String get reminderChannelStrongServiceDescription =>
      'অ্যালার্ম সার্ভিস শব্দ বাজানোর সময় ফুল-স্ক্রিন স্ট্রং অ্যালার্ম দৃশ্যমান রাখে।';

  @override
  String get reminderChannelStrongFallbackName => 'স্ট্রং অ্যালার্ম ফলব্যাক';

  @override
  String get reminderChannelStrongFallbackDescription =>
      'নেটিভ স্ট্রং অ্যালার্ম ব্যবহার করা না গেলে শব্দযুক্ত ফলব্যাক নোটিফিকেশন।';

  @override
  String get reminderChannelAzkarName => 'আজকার রিমাইন্ডার';

  @override
  String get reminderChannelAzkarDescription =>
      'ডিভাইসের নোটিফিকেশন শব্দসহ আজকার রিমাইন্ডার নোটিফিকেশন।';

  @override
  String get reminderChannelJamaahName => 'জামাত অ্যালার্ট';

  @override
  String get reminderChannelJamaahDescription =>
      'ডিভাইসের নোটিফিকেশন শব্দসহ জামাআতের রিমাইন্ডার নোটিফিকেশন।';

  @override
  String get cloudBackupAndSync => 'ক্লাউড ব্যাকআপ এবং সিঙ্ক';

  @override
  String get signIn => 'সাইন ইন';

  @override
  String get signUp => 'সাইন আপ';

  @override
  String get signOut => 'সাইন আউট';

  @override
  String get email => 'ইমেল ঠিকানা';

  @override
  String get password => 'পাসওয়ার্ড';

  @override
  String get displayName => 'প্রদর্শন নাম';

  @override
  String get displayNameHint => 'আপনার নাম';

  @override
  String get accountMismatch => 'অ্যাকাউন্ট অমিল';

  @override
  String get continueLocalOnly => 'শুধু লোকাল ব্যবহার করুন';

  @override
  String get deviceAlreadyLinked =>
      'এই ডিভাইসটি ইতিমধ্যে অন্য একটি ক্লাউড অ্যাকাউন্টের সাথে যুক্ত।';

  @override
  String get authErrorTooManyAttempts =>
      'ইমেলের জন্য অতিরিক্ত প্রচেষ্টা করা হয়েছে। দয়া করে আবার চেষ্টা করার আগে কিছুক্ষণ অপেক্ষা করুন।';

  @override
  String get authErrorEmailNotConfirmed =>
      'দয়া করে সাইন ইন করার আগে আপনার ইমেল যাচাই করুন।';

  @override
  String get authErrorOtpExpired =>
      'এই যাচাইকরণ লিঙ্কটির মেয়াদ শেষ হয়ে গেছে। দয়া করে একটি নতুন ইমেলের অনুরোধ করুন।';

  @override
  String get authErrorInvalidCredentials =>
      'এই ইমেইল আর পাসওয়ার্ড কোনো অ্যাকাউন্টের সাথে মেলেনি।';

  @override
  String get authErrorUserAlreadyExists =>
      'এই ইমেল দিয়ে ইতিমধ্যে একটি অ্যাকাউন্ট তৈরি করা আছে। দয়া করে সাইন ইন করুন।';

  @override
  String get authErrorNetworkFailure =>
      'কোনো ইন্টারনেট সংযোগ নেই। আপনার সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।';

  @override
  String get authErrorMissingConfig =>
      'এই বিল্ডের জন্য ক্লাউড সাইন-ইন কনফিগার করা নেই।';

  @override
  String get continueWithGoogle => 'Google দিয়ে চালিয়ে যান';

  @override
  String get orUseEmailInstead => 'অথবা ইমেইল দিয়ে';

  @override
  String get authErrorGoogleUnavailable =>
      'এখন Google দিয়ে লগইন করা যাচ্ছে না। ইমেইল দিয়ে লগইন করুন।';

  @override
  String get authErrorGoogleFailed =>
      'Google দিয়ে লগইন হয়নি। ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get authErrorInvalidConfig =>
      'ক্লাউড সাইন-ইন কনফিগারেশন অকার্যকর। দয়া করে সাপোর্টের সাথে যোগাযোগ করুন।';

  @override
  String get authErrorLocalSetupFailure =>
      'লোকাল অ্যাকাউন্ট সেটআপের সময় কোনো সমস্যা হয়েছে। দয়া করে অ্যাপটি রিস্টার্ট করুন বা সাপোর্টের সাথে যোগাযোগ করুন।';

  @override
  String get authErrorUnknown =>
      'একটি অপ্রত্যাশিত ত্রুটি ঘটেছে। দয়া করে পরে আবার চেষ্টা করুন।';

  @override
  String get authErrorCloudUnavailable =>
      'ক্লাউড সার্ভিসে পৌঁছানো সম্ভব হয়নি। অনুগ্রহ করে পরে আবার চেষ্টা করুন।';

  @override
  String get authErrorTimeout =>
      'ক্লাউড সার্ভিসে পৌঁছানো সম্ভব হয়নি। অনুগ্রহ করে পরে আবার চেষ্টা করুন।';

  @override
  String get authErrorTooManyRequests =>
      'অতিরিক্ত প্রচেষ্টা করা হয়েছে। অনুগ্রহ করে পরে আবার চেষ্টা করুন।';

  @override
  String get authErrorWeakPassword =>
      'পাসওয়ার্ডটি অত্যন্ত দুর্বল। কমপক্ষে ৮ অক্ষর, ছোট হাতের অক্ষর, বড় হাতের অক্ষর, সংখ্যা এবং একটি চিহ্ন ব্যবহার করুন।';

  @override
  String get authErrorSamePassword =>
      'নতুন পাসওয়ার্ডটি পূর্বে ব্যবহৃত পাসওয়ার্ড থেকে আলাদা হতে হবে।';

  @override
  String get signUpEmailConfirmationRequired =>
      'অ্যাকাউন্ট তৈরি হয়েছে। সাইন ইন করার আগে আপনার ইমেল চেক করে নিশ্চিত করুন।';

  @override
  String get validationNameEmpty => 'আপনার প্রদর্শন নাম লিখুন।';

  @override
  String get validationEmailEmpty => 'একটি ইমেল ঠিকানা লিখুন।';

  @override
  String get validationEmailInvalid => 'একটি সঠিক ইমেল ঠিকানা লিখুন।';

  @override
  String get validationPasswordEmpty => 'একটি পাসওয়ার্ড লিখুন।';

  @override
  String get validationPasswordLength => 'পাসওয়ার্ড কমপক্ষে ১২ অক্ষরের হতে হবে';

  @override
  String get validationPasswordLetter =>
      'পাসওয়ার্ডে কমপক্ষে একটি অক্ষর থাকতে হবে';

  @override
  String get validationPasswordLowercase =>
      'পাসওয়ার্ডে কমপক্ষে একটি ছোট হাতের অক্ষর থাকতে হবে';

  @override
  String get validationPasswordUppercase =>
      'পাসওয়ার্ডে কমপক্ষে একটি বড় হাতের অক্ষর থাকতে হবে';

  @override
  String get validationPasswordDigit =>
      'পাসওয়ার্ডে কমপক্ষে একটি সংখ্যা থাকতে হবে';

  @override
  String get validationPasswordSymbol =>
      'পাসওয়ার্ডে কমপক্ষে একটি চিহ্ন থাকতে হবে';

  @override
  String get passwordRuleLength => '১২+ অক্ষর';

  @override
  String get passwordRuleLetter => 'একটি অক্ষর যুক্ত';

  @override
  String get passwordRuleLowercase => 'একটি ছোট হাতের অক্ষর যুক্ত';

  @override
  String get passwordRuleUppercase => 'একটি বড় হাতের অক্ষর যুক্ত';

  @override
  String get passwordRuleNumber => 'একটি সংখ্যা যুক্ত';

  @override
  String get passwordRuleSymbol => 'একটি চিহ্ন যুক্ত';

  @override
  String get todayAmal => 'আজকের আমল';

  @override
  String itemsPlannedToday(int total) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'আজকে $totalStringটি আমল পরিকল্পনা করা হয়েছে';
  }

  @override
  String get streak => 'স্ট্রিক';

  @override
  String get homeShowcaseTodayPrayerTitle => 'আজকের নামাজ';

  @override
  String get homeShowcaseTodayPrayerDescription =>
      'আজকের নামাজের অবস্থা এবং পরবর্তী নামাজের সময় এখানে দেখুন।';

  @override
  String get homeShowcaseNextBestActionTitle => 'পরবর্তী করণীয়';

  @override
  String get homeShowcaseNextBestActionDescription =>
      'নামাজের সময়, রিমাইন্ডার এবং আজকের প্রগ্রেস অনুযায়ী করণীয় সাজেশন দেখুন।';

  @override
  String get homeShowcaseTodayProgressTitle => 'আজকের অগ্রগতি';

  @override
  String get homeShowcaseTodayProgressDescription =>
      'নামাজ, আমল এবং জিকিরের অগ্রগতি এক নজরে দেখুন।';

  @override
  String get homeShowcaseQuickActionsTitle => 'দ্রুত অ্যাকশন';

  @override
  String get homeShowcaseQuickActionsDescription =>
      'গুরুত্বপূর্ণ ট্র্যাকিং সেকশনে দ্রুত যেতে এখান থেকে ব্যবহার করুন।';

  @override
  String get showcaseSkip => 'এড়িয়ে যান';

  @override
  String get showcasePrevious => 'পূর্ববর্তী';

  @override
  String get showcaseNext => 'পরবর্তী';

  @override
  String get showcaseDone => 'শেষ';

  @override
  String get showcaseClose => 'বন্ধ করুন';

  @override
  String showcaseProgressLabel(int currentStep, int totalSteps) {
    final intl.NumberFormat currentStepNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentStepString = currentStepNumberFormat.format(
      currentStep,
    );
    final intl.NumberFormat totalStepsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalStepsString = totalStepsNumberFormat.format(totalSteps);

    return '$totalStepsStringটির মধ্যে $currentStepString';
  }

  @override
  String get settingsAppGuideTitle => 'অ্যাপ গাইড';

  @override
  String get settingsAppGuideSubtitle => 'যেকোনো সময় সহায়ক গাইড আবার দেখুন।';

  @override
  String get settingsReplayHomeGuide => 'হোম গাইড আবার দেখুন';

  @override
  String get settingsResetAllGuides => 'সব গাইড রিসেট করুন';

  @override
  String get settingsGuidesResetMessage => 'সব গাইড রিসেট করা হয়েছে।';

  @override
  String get settingsHomeGuideReplayQueued =>
      'হোমে ফিরলে হোম গাইড আবার দেখানো হবে।';

  @override
  String get prayerShowcasePrayerTimesTitle => 'নামাজের সময়';

  @override
  String get prayerShowcasePrayerTimesDesc =>
      'আজকের নামাজের সময়, চলমান ওয়াক্ত এবং আসন্ন নামাজ এখানে দেখুন।';

  @override
  String get prayerShowcaseTrackPrayerTitle => 'নামাজ ট্র্যাক করুন';

  @override
  String get prayerShowcaseTrackPrayerDesc =>
      'নামাজ আদায়, জামাতে পড়া, আগে পড়া, দেরিতে পড়া বা মিসড স্ট্যাটাস মার্ক করুন।';

  @override
  String get prayerShowcaseMissedPrayersTitle => 'মিসড নামাজ';

  @override
  String get prayerShowcaseMissedPrayersDesc =>
      'মিসড নামাজগুলো দেখুন এবং কাজা ট্র্যাকিং গুছিয়ে রাখুন।';

  @override
  String get prayerShowcasePrayerSettingsTitle => 'নামাজ সেটিংস';

  @override
  String get prayerShowcasePrayerSettingsDesc =>
      'লোকেশন, ক্যালকুলেশন পদ্ধতি, মাজহাব এবং নামাজের সময়ের পছন্দ আপডেট করুন।';

  @override
  String get showcaseKazaWelcomeTitle => 'কাজা ম্যানেজারে স্বাগতম';

  @override
  String get showcaseKazaWelcomeDesc =>
      'এখানে আপনার ছুটে যাওয়া নামাজ এবং জীবনের পেছনের কাজাগুলোর হিসাব রাখুন।';

  @override
  String get showcaseKazaTabsTitle => 'রিসেন্ট এবং লাইফটাইম';

  @override
  String get showcaseKazaTabsDesc =>
      'সাম্প্রতিক ছুটে যাওয়া নামাজ এবং জীবনের অতীতের কাজার হিসাবের মাঝে পরিবর্তন করতে এখানে ট্যাপ করুন।';

  @override
  String get showcaseKazaSummaryTitle => 'কাজার সারাংশ';

  @override
  String get showcaseKazaSummaryDesc =>
      'আপনার কাজা আদায়ের অগ্রগতি এবং বাকি থাকা কাজাগুলো একনজরে দেখুন।';

  @override
  String get showcaseKazaCalendarTitle => 'মাসিক কাজা ক্যালেন্ডার';

  @override
  String get showcaseKazaCalendarDesc =>
      'অতীতের যেকোনো দিনে ট্যাপ করে নামাজ কাজা বা আদায় হয়েছে হিসেবে মার্ক করুন।';

  @override
  String get showcaseKazaLifetimeTitle => 'লাইফটাইম কাজা';

  @override
  String get showcaseKazaLifetimeDesc =>
      'বছর বছর আগের পুরোনো কাজাগুলো ম্যানেজ করতে এই ট্যাবে আসুন।';

  @override
  String get prayerShowcaseScoringInfoTitle => 'পয়েন্ট হিসাব পদ্ধতি';

  @override
  String get prayerShowcaseScoringInfoDesc =>
      'জামায়াত, আউয়াল ওয়াক্ত এবং কাজা নামাজের পয়েন্ট কীভাবে হিসাব করা হয় তা দেখতে এখানে ট্যাপ করুন।';

  @override
  String get settingsReplayPrayerGuide => 'নামাজ গাইড আবার দেখুন';

  @override
  String get settingsPrayerGuideReplayQueued =>
      'নামাজ পেজে গেলে নামাজ গাইড আবার দেখানো হবে।';

  @override
  String get amalShowcaseProgressTitle => 'আমল ট্র্যাকার';

  @override
  String get amalShowcaseProgressDesc =>
      'আপনার প্রতিদিনের আমল এবং সুন্নাহর অগ্রগতি ট্র‍্যাক করুন।';

  @override
  String get amalShowcaseCategoryTitle => 'ক্যাটাগরি ফিল্টার';

  @override
  String get amalShowcaseCategoryDesc =>
      'নফল নামাজ, কুরআন, দোয়ার মতো ক্যাটাগরি দিয়ে তালিকা ছোট করুন।';

  @override
  String get amalShowcaseFabTitle => 'নতুন আমল যুক্ত করুন';

  @override
  String get amalShowcaseFabDesc =>
      'নতুন আমল তৈরি করুন অথবা আমাদের তালিকা থেকে বেছে নিন।';

  @override
  String get amalShowcasePresetAmalsTitle => 'দৈনিক আমল যুক্ত করা হয়েছে';

  @override
  String get amalShowcasePresetAmalsDesc =>
      'আপনার বেছে নেওয়া টেমপ্লেটের আমলগুলো এখানে যোগ করা আছে, প্রতিটি নিজের রুটিনের সময়ে। চাইলে বদলাতে বা মুছতে পারবেন।';

  @override
  String get amalShowcaseInitialProgressTitle => 'আমল সম্পন্ন করুন';

  @override
  String get amalShowcaseInitialProgressDesc =>
      'কার্ডের টিক বাটনে চাপ দিয়ে আমল সম্পন্ন করুন; আজকের অগ্রগতি সাথে সাথে বাড়বে।';

  @override
  String get amalShowcaseRoutineLinkedTitle => 'রুটিনের সাথে সংযুক্ত';

  @override
  String get amalShowcaseRoutineLinkedDesc =>
      'কার্ডের নিচের সময়ের চিপ (যেমন ফজরের পর) বলে আমলটা রুটিনের কোন সময়ে আছে; রুটিন পাতাতেও সেই সময়ে দেখাবে।';

  @override
  String get amalShowcaseSilentRemindersTitle => 'রিমাইন্ডার';

  @override
  String get amalShowcaseSilentRemindersDesc =>
      'কোনো আমল মনে করিয়ে দিতে কার্ডের ⋮ মেনু থেকে \"রিমাইন্ডার\" বেছে নিন।';

  @override
  String get settingsReplayAmalGuide => 'আমল গাইড আবার দেখুন';

  @override
  String get settingsAmalGuideReplayQueued =>
      'আমল পেজে গেলে আমল গাইড আবার দেখানো হবে।';

  @override
  String get dhikrShowcaseProgressTitle => 'জিকির অগ্রগতি';

  @override
  String get dhikrShowcaseProgressDesc =>
      'আপনার প্রতিদিনের জিকির সম্পন্ন এবং লক্ষ্যের অগ্রগতি ট্র‍্যাক করুন।';

  @override
  String get dhikrShowcaseTasbihTitle => 'তাসবিহ কাউন্টার';

  @override
  String get dhikrShowcaseTasbihDesc =>
      'বড় কাউন্টারে চাপ দিয়ে গুনুন। কোনো সময় বেছে নিলে কাউন্টার সেই সময়ের সংখ্যা দেখায় (যেমন \"এই সময়ে ৩৩ এর মধ্যে\"), নিচে আজকের মোট।';

  @override
  String get dhikrShowcaseFabTitle => 'নতুন জিকির যুক্ত করুন';

  @override
  String get dhikrShowcaseFabDesc =>
      'নতুন জিকির তৈরি করুন অথবা আমাদের তালিকা থেকে বেছে নিন।';

  @override
  String get dhikrShowcasePresetDhikrsTitle => 'দৈনিক জিকির যুক্ত করা হয়েছে';

  @override
  String get dhikrShowcasePresetDhikrsDesc =>
      'আপনার ব্যবহারের জন্য গুরুত্বপূর্ণ জিকিরগুলো যুক্ত করা হয়েছে। সবগুলো দেখতে ডানে-বামে সুইপ করতে পারেন এবং জিকির শুরু করতে যেকোনো কার্ডে ট্যাপ করে সেটি সিলেক্ট করতে পারেন!';

  @override
  String get dhikrShowcaseInitialProgressTitle => 'কোন সময়ে গোনা হয়';

  @override
  String get dhikrShowcaseInitialProgressDesc =>
      'রুটিনে থাকা জিকিরে \"+\" চাপলে এখন যে সময় চলছে সেখানে গোনা হয়। সেই সময়ের সংখ্যা পূর্ণ হলে অ্যাপ জানিয়ে দেয়, অন্য সময়ে যায় না। উপরের চিপ থেকে নির্দিষ্ট সময় বেছেও গুনতে পারেন।';

  @override
  String get dhikrShowcaseRoutineLinkedTitle => 'রুটিনের সাথে সংযুক্ত';

  @override
  String get dhikrShowcaseRoutineLinkedDesc =>
      'কার্ডের নিচের সময়ের চিপগুলো (যেমন ফজরের পর, আসরের পর) বলে জিকিরটা রুটিনের কোন কোন সময়ে আছে; রুটিন পাতাতেও সেখানে দেখাবে।';

  @override
  String get dhikrShowcaseSilentRemindersTitle => 'জিকিরের রিমাইন্ডার';

  @override
  String get dhikrShowcaseSilentRemindersDesc =>
      'দরুদ আর ইস্তিগফারের রিমাইন্ডারে \"পড়েছি\" চাপলে এখানে নিজে থেকেই গোনা হয়। অন্য জিকিরের জন্য কার্ডের ⋮ মেনু থেকে রিমাইন্ডার দিন।';

  @override
  String get settingsReplayDhikrGuide => 'জিকির গাইড আবার দেখুন';

  @override
  String get settingsDhikrGuideReplayQueued =>
      'জিকির পেজে গেলে জিকির গাইড আবার দেখানো হবে।';

  @override
  String get readingShowcaseProgressTitle => 'পড়ার ফোকাস';

  @override
  String get readingShowcaseProgressDesc =>
      'আপনার কোরআন, হাদিস এবং ইসলামিক বই পড়ার অগ্রগতি মনিটর করুন।';

  @override
  String get readingShowcaseFabTitle => 'নতুন পড়ার প্ল্যান যুক্ত করুন';

  @override
  String get readingShowcaseFabDesc =>
      'প্রতিদিনের নতুন পড়ার লক্ষ্য এবং মাইলস্টোন সেট করুন।';

  @override
  String get readingShowcasePresetReadingsTitle =>
      'পড়ার পরিকল্পনা যুক্ত করা হয়েছে';

  @override
  String get readingShowcasePresetReadingsDesc =>
      'কোরআন, হাদিস এবং তাফসির নিয়মিত পড়ার অভ্যাস গড়তে কিছু রিডিং প্ল্যান আগে থেকেই আপনার তালিকায় যুক্ত করা হয়েছে।';

  @override
  String get readingShowcaseInitialProgressTitle => 'পড়ার অগ্রগতির হিসাব';

  @override
  String get readingShowcaseInitialProgressDesc =>
      'অগ্রগতি কীভাবে ট্র‍্যাক করতে হয় তা বোঝাতে আজকের জন্য তাফসির ১০ মিনিট (সম্পূর্ণ) এবং কোরআন ৫ মিনিট পড়া হয়েছে হিসেবে মার্ক করা হয়েছে।';

  @override
  String get readingShowcaseRoutineLinkedTitle => 'রুটিনের সাথে সংযুক্ত';

  @override
  String get readingShowcaseRoutineLinkedDesc =>
      'এই পড়ার লক্ষ্যগুলো আপনার দৈনিক রুটিন স্লটের (যেমন: ফজর, আসর, ঘুমানোর আগে) সাথে যুক্ত করা হয়েছে যা রুটিন ট্যাবেও দেখতে পাবেন।';

  @override
  String get readingShowcaseSilentRemindersTitle => 'পড়ার রিমাইন্ডার';

  @override
  String get readingShowcaseSilentRemindersDesc =>
      'প্রতিদিন পড়ার অভ্যাস মনে করিয়ে দিতে কোরআন (সকাল ৬:৩০) ও তাফসিরের (রাত ১০:০০) জন্য সাইলেন্ট রিমাইন্ডার সেট করা আছে।';

  @override
  String get settingsReplayReadingGuide => 'পড়ার গাইড আবার দেখুন';

  @override
  String get settingsReadingGuideReplayQueued =>
      'পড়ার পেজে গেলে পড়ার গাইড আবার দেখানো হবে।';

  @override
  String get duaShowcaseSearchTitle => 'দোয়া লাইব্রেরি অনুসন্ধান';

  @override
  String get duaShowcaseSearchDesc =>
      'সব কালেকশন থেকে খুঁজুন অথবা দ্রুত অনুভূতির ট্যাগ ব্যবহার করে যা খুঁজছেন তা বের করুন।';

  @override
  String get duaShowcaseLibraryTitle => 'দোয়া কালেকশন';

  @override
  String get duaShowcaseLibraryDesc =>
      'হিসনুল মুসলিম-এর মতো খাঁটি এবং বিস্তারিত দোয়া বইগুলো ব্রাউজ করুন।';

  @override
  String get settingsReplayDuaGuide => 'দোয়া গাইড আবার দেখুন';

  @override
  String get settingsDuaGuideReplayQueued =>
      'দোয়া পেজে গেলে দোয়া গাইড আবার দেখানো হবে।';

  @override
  String get remindersShowcaseTabsTitle => 'রিমাইন্ডার হাব ট্যাব';

  @override
  String get remindersShowcaseTabsDesc =>
      'আজকের শিডিউল, রিমাইন্ডার অ্যালার্ম ও প্রিসেট ম্যানেজ এবং পারমিশন সেটআপ ট্যাবের মাঝে নেভিগেট করুন।';

  @override
  String get remindersShowcaseTimelineTitle => 'আজকের শিডিউল ও ফোকাস';

  @override
  String get remindersShowcaseTimelineDesc =>
      'আপনার পরবর্তী রিমাইন্ডারে ফোকাস রাখুন এবং আজকের সম্পন্ন ও আসন্ন অ্যালার্টগুলো ট্র্যাক করুন।';

  @override
  String get remindersShowcasePresetsTitle => 'রিকমেন্ডেড প্রিসেট';

  @override
  String get remindersShowcasePresetsDesc =>
      'তাহাজ্জুদ, সূরা ওয়াকিয়াহ, সূরা ইয়াসিন, সূরা মুলক এবং প্রতিদিনের রুটিনের জন্য ১-ট্যাপ প্রিসেট সহজেই চালু করুন।';

  @override
  String get remindersShowcaseCoreTitle => 'ডিফল্ট কোর রিমাইন্ডার';

  @override
  String get remindersShowcaseCoreDesc =>
      'ডিফল্টভাবে ৮টি আবশ্যিক রিমাইন্ডার অন রয়েছে। আপনার ইচ্ছামতো যেকোনো রিমাইন্ডারে ট্যাপ করে সময় পরিবর্তন বা বন্ধ করতে পারেন।';

  @override
  String get remindersShowcaseStrongAlarmTitle => 'রিমাইন্ডার ডেলিভারি মোড';

  @override
  String get remindersShowcaseStrongAlarmDesc =>
      'রিমাইন্ডার গ্রুপ খুলে রিমাইন্ডারগুলো দেখুন এবং সমর্থিত হলে স্ট্রং অ্যালার্মসহ প্রয়োজনীয় ডেলিভারি মোড নির্বাচন করুন।';

  @override
  String get remindersShowcaseCustomTitle => 'কাস্টম রিমাইন্ডার তৈরি করুন';

  @override
  String get remindersShowcaseCustomDesc =>
      'যেকোনো ব্যক্তিগত লক্ষ্যের জন্য কাস্টম সাউন্ড, শিডিউল এবং রিপিট নিয়ম সহ নিজের রিমাইন্ডার তৈরি করুন।';

  @override
  String get remindersShowcasePermissionsTitle => 'আবশ্যিক সেটআপ পারমিশন';

  @override
  String get remindersShowcasePermissionsDesc =>
      'সঠিক সময়ে অ্যালার্ম বাজার জন্য অবশ্যই ৩টি মূল পারমিশন (Notifications, Exact Alarms, Full-Screen Intent) অন করতে হবে।';

  @override
  String get remindersShowcaseTestTitle => 'টেস্ট ও ট্রাবলশুটিং';

  @override
  String get remindersShowcaseTestDesc =>
      'যেকোনো সময় অ্যালার্ম টেস্ট করুন অথবা নিরবচ্ছিন্ন নোটিফিকেশনের জন্য ব্যাটারি অপটিমাইজেশন সেটিংস ঠিক করুন।';

  @override
  String get settingsReplayRemindersGuide => 'রিমাইন্ডার গাইড আবার দেখুন';

  @override
  String get settingsRemindersGuideReplayQueued =>
      'রিমাইন্ডার পেজে গেলে রিমাইন্ডার গাইড আবার দেখানো হবে।';

  @override
  String get statsShowcasePeriodTitle => 'সময়কাল';

  @override
  String get statsShowcasePeriodDesc =>
      'সময়ের সাথে আপনার অগ্রগতি বিশ্লেষণ করতে আজ, সাপ্তাহিক, মাসিক অথবা ক্যালেন্ডার ভিউ পরিবর্তন করুন।';

  @override
  String get statsShowcaseHeroTitle => 'অগ্রগতির সারাংশ';

  @override
  String get statsShowcaseHeroDesc =>
      'নির্ধারিত সময়কালের জন্য আপনার অগ্রগতির একটি দ্রুত স্ন্যাপশট পান।';

  @override
  String get statsShowcaseInsightTitle => 'স্মার্ট অন্তর্দৃষ্টি';

  @override
  String get statsShowcaseInsightDesc =>
      'আপনার শক্তির জায়গা বুঝতে এবং ছোট ছোট উন্নতি করতে ডাইনামিক বিশ্লেষণ গ্রহণ করুন।';

  @override
  String get settingsReplayStatsGuide => 'স্ট্যাটস গাইড আবার দেখুন';

  @override
  String get settingsStatsGuideReplayQueued =>
      'স্ট্যাটস পেজে গেলে স্ট্যাটস গাইড আবার দেখানো হবে।';

  @override
  String get settingsShowcaseProfileTitle => 'আপনার প্রোফাইল ও লক্ষ্য';

  @override
  String get settingsShowcaseProfileDesc =>
      'আপনার প্রোফাইল ম্যানেজ করুন, ইসলামিক লক্ষ্যগুলো সেট করুন এবং অ্যাকাউন্টেবিলিটি শেয়ারিং কনফিগার করুন।';

  @override
  String get settingsShowcaseAppGuideTitle => 'অ্যাপ গাইড';

  @override
  String get settingsShowcaseAppGuideDesc =>
      'কখনো রিফ্রেশার দরকার হলে, এখান থেকে যেকোনো ইন্টারেক্টিভ গাইড পুনরায় দেখতে পারেন।';

  @override
  String get settingsReplaySettingsGuide => 'সেটিংস গাইড আবার দেখুন';

  @override
  String get settingsSettingsGuideReplayQueued =>
      'সেটিংস গাইড কিছুক্ষণের মধ্যেই আবার দেখানো হবে.';

  @override
  String get cloudBackupAndSyncSubtitle =>
      'আপনার প্রতিদিনের নামাজ, অভ্যাসের হিসাব, আত্ম-পর্যালোচনা জার্নাল এবং জিকিরের তথ্য নিরাপদে ব্যাকআপ ও সিনক্রোনাইজড রাখুন।';

  @override
  String get cloudLinkedAccount => 'সংযুক্ত ক্লাউড অ্যাকাউন্ট';

  @override
  String get cloudStatusRestoring => 'অবস্থা: ক্লাউড ব্যাকআপ রিস্টোর করা হচ্ছে';

  @override
  String get cloudStatusRestoreComplete => 'অবস্থা: রিস্টোর সম্পন্ন হয়েছে';

  @override
  String get cloudStatusConnected => 'অবস্থা: সংযুক্ত';

  @override
  String get cloudStatusSyncFailed =>
      'সাইন ইন করা আছে, কিন্তু সর্বশেষ সিঙ্ক ব্যর্থ হয়েছে';

  @override
  String get cloudStatusRestorePending => 'অবস্থা: অফলাইনে রিস্টোর পেন্ডিং';

  @override
  String get cloudStatusRestoreFailed =>
      'সাইন ইন করা হয়েছে, কিন্তু রিস্টোর ব্যর্থ হয়েছে';

  @override
  String get cloudStatusRestoreBlocked => 'অবস্থা: রিস্টোর ব্লকড';

  @override
  String get cloudRetryBtn => 'আবার চেষ্টা করুন';

  @override
  String get cloudAccountMismatchSubtitle =>
      'লোকাল ডেটা সুরক্ষিত রাখতে ক্লাউড বাইন্ডিং ব্লক করা হয়েছে।';

  @override
  String get cloudBackupInactive => 'ক্লাউড ব্যাকআপ নিষ্ক্রিয়';

  @override
  String get cloudBackupInactiveSubtitle =>
      'আপনার লোকাল ডেটা নিরাপদে সিঙ্ক করতে সাইন ইন করুন।';

  @override
  String get friendSharingLabel => 'ফ্রেন্ড শেয়ারিং';

  @override
  String get friendSharingSubtitle =>
      'আপনার অনুমোদিত একজন বন্ধুর সাথে অগ্রগতি শেয়ার করুন।';

  @override
  String get friendSharingDesc =>
      'আপনার অনুমোদিত বন্ধুদের সাথে অগ্রগতির পরিসংখ্যান শেয়ার করুন।';

  @override
  String get friendSharingNoConnected => 'এখনো কোনো বন্ধু যুক্ত নেই।';

  @override
  String get friendSharingEmailLabel => 'বন্ধুর ইমেইল';

  @override
  String get friendSharingSearchBtn => 'অনুসন্ধান করুন';

  @override
  String get friendSharingSendReqBtn => 'অনুরোধ পাঠান';

  @override
  String get friendSharingFoundPrefix => 'পাওয়া গেছে: ';

  @override
  String get friendSharingDisconnectBtn => 'সংযোগ বিচ্ছিন্ন করুন';

  @override
  String get friendSharingIncomingTitle => 'আসা অনুরোধ';

  @override
  String get friendSharingAcceptBtn => 'গ্রহণ করুন';

  @override
  String get friendSharingDeclineBtn => 'প্রত্যাখ্যান করুন';

  @override
  String get friendSharingOutgoingTitle => 'পাঠানো অনুরোধ';

  @override
  String get friendSharingPending => 'অপেক্ষমাণ';

  @override
  String get friendSharingRefreshBtn => 'রিফ্রেশ করুন';

  @override
  String get statsViewingPartnerStats => 'বন্ধুর পরিসংখ্যান দেখছেন';

  @override
  String statsUpdatedAt(String date) {
    return 'আপডেট হয়েছে: $date';
  }

  @override
  String get statsRefreshPartnerStats => 'বন্ধুর পরিসংখ্যান রিফ্রেশ করুন';

  @override
  String get statsWaktLateAlone => 'দেরি / একা';

  @override
  String get statsWaktKaza => 'কাজা আদায়';

  @override
  String get statsLateKazaMiss => 'দেরি / কাজা / মিস';

  @override
  String get statsTodayInfoTooltip =>
      'এই সেকশনটি আজকের নামাজ, আমল, এবং অন্যান্য প্রোগ্রেস এর একটি সামারি দেখায়, পাশাপাশি দেরি বা মিস হওয়া নামাজের দিকে দৃষ্টি আকর্ষণ করে।';

  @override
  String get statsWeeklyInfoTooltip =>
      'এই বিভাগটি আপনার সাপ্তাহিক ধারাবাহিকতা বিশ্লেষণ করে, যার মধ্যে জামাত বনাম একা নামাজের অনুপাত, নামাজে দেরির পরিসংখ্যান এবং সামগ্রিক আমলসমূহ সম্পন্ন করার তথ্য অন্তর্ভুক্ত রয়েছে।';

  @override
  String get statsLegendBad => 'দুর্বল (<৩৪%)';

  @override
  String get statsLegendGood => 'ভালো (৩৪-৫৯%)';

  @override
  String get statsLegendBetter => 'খুব ভালো (৬০-৮৪%)';

  @override
  String get statsLegendBest => 'সেরা (>৮৪%)';

  @override
  String get statsLabelBest => 'সেরা';

  @override
  String get statsActivityInfoTitle => 'দৈনিক কার্যকলাপে অগ্রগতি';

  @override
  String get statsActivityInfoContent =>
      'এই স্ট্রিপটি মাসের প্রতিটি দিনের জন্য আপনার ট্র্যাক করা নামাজ ও আমলের সামগ্রিক অগ্রগতি নির্দেশ করে।\n\nঅগ্রগতি হিসেব করার নিয়ম (একই রঙের ঘনত্বের মাত্রা):\n• দুর্বল: খুব হালকা রঙ (< ৩৪% সম্পন্ন)\n• ভালো: হালকা-মাঝারি রঙ (৩৪% - ৫৯% সম্পন্ন)\n• খুব ভালো: মাঝারি-গাঢ় রঙ (৬০% - ৮৪% সম্পন্ন)\n• সেরা: গাঢ় রঙ (> ৮৪% সম্পন্ন এবং সোনালী বর্ডার)\n\nধূসর ডটগুলো ট্র্যাকিং না করা বা কোনো রেকর্ড না থাকা দিন নির্দেশ করে।';

  @override
  String get statsShowcaseTodayTitle => 'আজকের সারাংশ';

  @override
  String get statsShowcaseTodayDesc =>
      'আপনার আজকের সকল কাজের একটি বিস্তারিত সারাংশ দেখুন।';

  @override
  String get statsShowcaseOwnerTitle => 'নিজের ও বন্ধুর পরিসংখ্যান';

  @override
  String get statsShowcaseOwnerDesc =>
      'নিজের ব্যক্তিগত পরিসংখ্যান এবং সংযুক্ত বন্ধুর অগ্রগতির মধ্যে সহজেই পরিবর্তন করুন।';

  @override
  String get statsShowcaseComparisonTitle => 'আগের সময়ের সঙ্গে তুলনা';

  @override
  String get statsShowcaseComparisonDesc =>
      'গতকালের বা আগের সময়ের তুলনায় আপনার আমলের অগ্রগতি কেমন তা সরাসরি তুলনা করুন।';

  @override
  String get statsShowcaseWeeklyTrendTitle => 'সাপ্তাহিক দৃশ্য';

  @override
  String get statsShowcaseWeeklyTrendDesc =>
      'পুরো সপ্তাহের প্রতিদিনের আমল ও নামাজের অগ্রগতির গ্রাফ এক নজরে পর্যবেক্ষণ করুন।';

  @override
  String get statsShowcaseWeeklyConsistencyTitle => 'সাপ্তাহিক ধারাবাহিকতা';

  @override
  String get statsShowcaseWeeklyConsistencyDesc =>
      'নামাজ, জিকির, কুরআন ও আমল—প্রতিটি ক্যাটাগরিতে প্রতিদিন আপনার ধারাবাহিকতা কেমন ছিল তা ট্র্যাক করুন।';

  @override
  String get statsShowcaseMonthlyCalendarTitle => 'মাসিক কার্যক্রম ক্যালেন্ডার';

  @override
  String get statsShowcaseMonthlyCalendarDesc =>
      'রঙিন হিটম্যাপ ক্যালেন্ডারের মাধ্যমে মাসের প্রতিটি দিনে আপনার আমলের তীব্রতা ও ধারাবাহিকতা দেখুন।';

  @override
  String get statsShowcaseMonthlyPrayerTitle => 'মাসিক নামাজের বিস্তারিত';

  @override
  String get statsShowcaseMonthlyPrayerDesc =>
      'জামাত, সময়মতো আদায় ও কাজাসহ এই মাসের পাঁচ ওয়াক্ত নামাজের বিস্তারিত পরিসংখ্যান দেখুন।';

  @override
  String get statsShowcaseDayDetailSheetTitle =>
      'নির্দিষ্ট দিনের বিস্তারিত শিট';

  @override
  String get statsShowcaseDayDetailSheetDesc =>
      'ক্যালেন্ডার বা নেভিগেটরের যেকোনো তারিখে ট্যাপ করলেই সেই দিনের সম্পূর্ণ আমল ও নামাজের লগ নিচের শিটে খুলে যাবে।';

  @override
  String get statsWeeklyProgressTrend => 'সাপ্তাহিক অগ্রগতির ধারা';

  @override
  String get statsWeeklyProgressTrendSubtitle =>
      'প্রতিদিন আপনার মোট আমল সম্পন্ন করার হার';

  @override
  String get statsWeeklyConsistencyCategory => 'বিভাগ ভিত্তিক ধারাবাহিকতা';

  @override
  String get statsWeeklyConsistencyCategorySubtitle =>
      'প্রতিদিন কোন কোন বিভাগে আমল সক্রিয় ছিল';

  @override
  String get exitAppTitle => 'অ্যাপ থেকে বের হবেন?';

  @override
  String get exitAppMessage => 'আপনি কি সত্যিই অ্যাপ থেকে বের হতে চান?';

  @override
  String get exitAppCancel => 'না';

  @override
  String get exitAppConfirm => 'হ্যাঁ';

  @override
  String get scoringSystemTitle => 'স্কোরিং পদ্ধতি';

  @override
  String get scoringSystemDescription =>
      'আপনি কীভাবে নামাজ আদায় করেছেন তার ওপর ভিত্তি করে আপনার দৈনন্দিন নামাজের অগ্রগতি হিসাব করা হয়। প্রতিটি নামাজের মান আপনার দৈনন্দিন লক্ষ্যের ২০% (১.০ পয়েন্ট) পর্যন্ত।';

  @override
  String get scoringJamaah => 'জামাত / দলবদ্ধভাবে';

  @override
  String get scoringAwalAlone => 'আউয়াল / একাকী';

  @override
  String get scoringKaza => 'কাজা';

  @override
  String get scoringGotIt => 'ঠিক আছে';

  @override
  String get dhikrManualInputHint => 'ইনপুট (যেমন: ৫০)';

  @override
  String get moodPeaceful => 'শান্তিপূর্ণ';

  @override
  String get moodGrateful => 'কৃতজ্ঞ';

  @override
  String get moodStruggling => 'সংগ্রামরত';

  @override
  String get moodGuilty => 'অপরাধবোধ';

  @override
  String get moodMotivated => 'অনুপ্রাণিত';

  @override
  String get moodTired => 'ক্লান্ত';

  @override
  String get moodHopeful => 'আশাবাদী';

  @override
  String get moodCustom => 'কাস্টম';

  @override
  String get intentionFajr => 'সময়মতো ফজর';

  @override
  String get intentionQuran => 'কুরআন তিলাওয়াত';

  @override
  String get intentionAnger => 'রাগ নিয়ন্ত্রণ';

  @override
  String get intentionTime => 'সময় অপচয় রোধ';

  @override
  String get intentionDhikr => 'জিকিরে মনোযোগ';

  @override
  String get intentionPatient => 'ধৈর্য ধারণ';

  @override
  String get mistakeAnger => 'রাগ';

  @override
  String get mistakeBackbiting => 'গীবত';

  @override
  String get mistakeLie => 'মিথ্যা';

  @override
  String get mistakeTime => 'সময় অপচয়';

  @override
  String get mistakePrayer => 'নামাজ কাজা';

  @override
  String get mistakeDelayed => 'নামাজ দেরিতে পড়া';

  @override
  String get mistakeHabit => 'বদভ্যাস';

  @override
  String get mistakeDisrespect => 'অসম্মান';

  @override
  String get mistakeJealousy => 'ঈর্ষা';

  @override
  String get actionIstighfar => 'ইস্তিগফার';

  @override
  String get actionNafl => 'নফল নামাজ';

  @override
  String get actionCharity => 'সাদাকাহ';

  @override
  String get actionQuran => 'কুরআন';

  @override
  String get actionDhikr => 'জিকির';

  @override
  String get actionApology => 'ক্ষমা প্রার্থনা';

  @override
  String get actionHelp => 'সাহায্য করা';

  @override
  String get actionFasting => 'রোজা';

  @override
  String get customMoodLabel => 'কাস্টম মুড লিখুন';

  @override
  String get customMoodHint => 'আপনি কেমন অনুভব করছেন?';

  @override
  String get shortNoteHint => 'আজকের মানসিক অবস্থা সংক্ষেপে লিখুন...';

  @override
  String get intentionDetailsLabel => 'নিয়তের বিস্তারিত';

  @override
  String get gratitudeLabel => 'কৃতজ্ঞতা / আলহামদুলিল্লাহ';

  @override
  String get gratitudeHint => 'আজ আপনি কোন বিষয়ের জন্য কৃতজ্ঞ?';

  @override
  String get lessonsHint => 'আজ আপনি কী শিখলেন?';

  @override
  String get goodDeedsHint => 'কোনো বিশেষ নেক আমল?';

  @override
  String get mistakesHint => 'সংশোধনের জন্য চিহ্নিত ভুল';

  @override
  String get privateNoteHint => 'অতিরিক্ত ব্যক্তিগত নোট...';

  @override
  String get unknownMood => 'অজানা মুড';

  @override
  String get noNote => 'কোনো নোট নেই';

  @override
  String get correctionActionPresetLabel => 'সংশোধনমূলক কাজের প্রিসেট';

  @override
  String get statusPlanned => 'পরিকল্পিত';

  @override
  String get statusDone => 'সম্পন্ন';

  @override
  String get statusSkipped => 'বাদ দেওয়া হয়েছে';

  @override
  String get unknownMistake => 'অজানা ভুল';

  @override
  String get mistakePresetLabel => 'ভুল / গুনাহ এর প্রিসেট';

  @override
  String get mistakeWhatHappenedHint => 'কী ঘটেছিল? (যেমন: রাগ, গীবত...)';

  @override
  String get actionPlanHint => 'সংশোধনের উপায় (যেমন: ইস্তিগফার, ক্ষমা...)';

  @override
  String get triggerContextHint => 'কী কারণে ঘটলো বা প্রসঙ্গ...';

  @override
  String get whyHappenedHint => 'কেন এমন হলো?';

  @override
  String get preventionPlanHint => 'ভবিষ্যতে কীভাবে এই গুনাহ থেকে বাঁচবেন?';

  @override
  String get noRecentDailyReflections => 'সাম্প্রতিক কোনো দৈনিক মুহাসাবাহ নেই।';

  @override
  String get noPendingSelfCorrections =>
      'অমীমাংসিত কোনো আত্মসংশোধন নেই। মাশাআল্লাহ!';

  @override
  String get noRecentSelfCorrections => 'সাম্প্রতিক কোনো আত্মসংশোধন লগ নেই।';

  @override
  String get intentionPrefix => 'নিয়ত: ';

  @override
  String get actionPrefix => 'কাজ: ';

  @override
  String get manageTabLabel => 'পরিচালনা';

  @override
  String get upcomingToday => 'আজকের আগামী';

  @override
  String get completedToday => 'আজকের সম্পন্ন';

  @override
  String get recommendedPresets => 'প্রস্তাবিত প্রিসেট';

  @override
  String get recommendedPresetsDesc =>
      'সাধারণ ইসলামিক অভ্যাসের জন্য এক-ক্লিক প্রিসেট।';

  @override
  String get presetTahajjud => 'তাহাজ্জুদ রিমাইন্ডার';

  @override
  String get presetSurahMulk => 'সূরা মুলক রিমাইন্ডার';

  @override
  String get presetEndDayIstighfar => 'দিন শেষে ইস্তিগফার';

  @override
  String get presetDailySadaqah => 'দৈনিক সাদাকাহ রিমাইন্ডার';

  @override
  String get coreRemindersDesc =>
      'সর্বদা সচল। আপনি সময় এবং অ্যালার্ম স্টাইল কাস্টমাইজ করতে পারেন।';

  @override
  String get prayerReminders => 'নামাজের রিমাইন্ডার';

  @override
  String get prayerRemindersDesc => 'ফজর, জোহর, আসর, মাগরিব, এশা';

  @override
  String get dhikrRemindersTitle => 'জিকির রিমাইন্ডার';

  @override
  String get dhikrRemindersDesc => 'সকালের জিকির, সন্ধ্যার জিকির';

  @override
  String get nightAmalTitle => 'রাতের আমল';

  @override
  String get nightAmalDesc => 'দৈনিক রাতের জবাবদিহিতা';

  @override
  String get customReminders => 'কাস্টম রিমাইন্ডার';

  @override
  String get customRemindersDesc => 'আপনার দ্বারা তৈরি ঐচ্ছিক রিমাইন্ডার।';

  @override
  String get basicSetup => 'সাধারণ সেটআপ';

  @override
  String get testReminderDelivery => 'রিমাইন্ডার ডেলিভারি টেস্ট করুন';

  @override
  String get testReminderDesc =>
      'এই ডিভাইসে প্রতিটি রিমাইন্ডার স্টাইল কীভাবে কাজ করে তা চেক করুন।';

  @override
  String get silentTest => 'সাইলেন্ট টেস্ট';

  @override
  String get notificationOnly => 'শুধুমাত্র নোটিফিকেশন';

  @override
  String get gentleTest => 'জেন্টল টেস্ট';

  @override
  String get soundVibration => 'সাউন্ড + ভাইব্রেশন';

  @override
  String get strongAlarmTest => 'স্ট্রং অ্যালার্ম টেস্ট';

  @override
  String get fullScreenAlarm30s => '৩০ সেকেন্ডে ফুল-স্ক্রিন অ্যালার্ম';

  @override
  String get cancelTest => 'টেস্ট বাতিল করুন';

  @override
  String get stopAnyTestAlarm => 'যেকোনো টেস্ট অ্যালার্ম থামান';

  @override
  String get presetNoteTahajjud => 'তাহাজ্জুদ নামাজের জন্য উঠুন।';

  @override
  String get presetNoteSurahWaqiah => 'মাগরিবের পর সূরা ওয়াকিয়াহ পাঠ করুন।';

  @override
  String get presetNoteSurahYasin => 'রহমতের জন্য সূরা ইয়াসিন পাঠ করুন।';

  @override
  String get presetNoteSurahMulk => 'ঘুমানোর আগে সূরা মুলক পাঠ করুন।';

  @override
  String get presetNoteIstighfar =>
      'ইস্তিগফার ও আত্মালোচনার মাধ্যমে দিন শেষ করুন।';

  @override
  String get presetNoteSadaqah => 'এমনকি অল্প পরিমাণ হলেও সাদাকাহ দিন।';

  @override
  String get settingsGroupAccountBackup => 'অ্যাকাউন্ট ও ব্যাকআপ';

  @override
  String get settingsProfileTitle => 'প্রোফাইল';

  @override
  String get settingsProfileSubtitleLoggedOut =>
      'আপনার ট্র্যাকার ডেটা সিঙ্ক ও ব্যাকআপ করতে সাইন ইন করুন।';

  @override
  String settingsProfileSubtitleLoggedIn(String name) {
    return '$name হিসেবে লগ ইন আছেন';
  }

  @override
  String get settingsCloudSyncTitle => 'ক্লাউড ব্যাকআপ ও সিঙ্ক';

  @override
  String get settingsCloudSyncSubtitle =>
      'সাইন ইন, ব্যাকআপ, রিস্টোর এবং আপনার ট্র্যাকার ডেটা সিঙ্ক করুন।';

  @override
  String get settingsCloudSyncBadgeSynced => 'সিঙ্কড';

  @override
  String get settingsGroupPersonalization => 'পার্সোনালাইজেশন';

  @override
  String get settingsThemeAppearanceTitle => 'থিম ও অ্যাপিয়ারেন্স';

  @override
  String get settingsThemeAppearanceSubtitle =>
      'আপনার অ্যাপ থিম ও ভিজ্যুয়াল স্টাইল বেছে নিন।';

  @override
  String get settingsLanguageSubtitle =>
      'অ্যাপের ভাষা ও টেক্সট পছন্দ বেছে নিন।';

  @override
  String get settingsTimeStyleTitle => 'সময় নির্বাচনের ধরন';

  @override
  String get settingsTimeStyleSubtitle =>
      'অ্যানালগ বা ডিজিটাল টাইম পিকার ধরন বেছে নিন।';

  @override
  String get settingsGroupPrayerReminders => 'নামাজ ও রিমাইন্ডার';

  @override
  String get settingsPrayerTimeTitle => 'নামাজের সময় সেটিংস';

  @override
  String get settingsPrayerTimeSubtitle =>
      'অবস্থান ও নামাজের হিসাব সেটিংস পরিচালনা করুন।';

  @override
  String get settingsRemindersSubtitle =>
      'নোটিফিকেশন এবং অ্যালার্ম নির্ভরযোগ্যতা পরিচালনা করুন।';

  @override
  String get settingsStrongAlarmTitle => 'স্ট্রং অ্যালার্ম';

  @override
  String get settingsStrongAlarmSubtitle =>
      'সাইলেন্ট মোডেও নির্ভরযোগ্য অ্যালার্ম।';

  @override
  String get settingsGroupPrivacyData => 'প্রাইভেসি ও ডেটা';

  @override
  String get settingsPrivacyTitle => 'প্রাইভেসি সেটিংস';

  @override
  String get settingsPrivacySubtitle =>
      'লোকাল-ফার্স্ট স্টোরেজ এবং প্রাইভেসির তথ্য পর্যালোচনা করুন।';

  @override
  String get settingsFriendSharingTitle => 'ফ্রেন্ড শেয়ারিং';

  @override
  String get settingsFriendSharingSubtitle =>
      'আপনার যুক্ত করা বন্ধু এবং শেয়ার করা ডেটা পরিচালনা করুন।';

  @override
  String get settingsComingSoon => 'শীঘ্রই আসছে!';

  @override
  String get settingsDataManagementTitle => 'ডেটা ম্যানেজমেন্ট';

  @override
  String get settingsDataManagementSubtitle =>
      'আপনার লোকাল ডেটা এক্সপোর্ট, ইমপোর্ট এবং পরিচালনা করুন।';

  @override
  String get settingsGroupHelpApp => 'হেল্প ও অ্যাপ';

  @override
  String get settingsAboutAppTitle => 'অ্যাপ সম্পর্কে';

  @override
  String get settingsAboutAppSubtitle => 'ভার্সন তথ্য, আপডেট এবং ক্রেডিট।';

  @override
  String get settingsDetailProfileSubtitle =>
      'আপনার প্রোফাইলের বিবরণ এবং সিঙ্ক অ্যাকাউন্ট পরিচালনা করুন।';

  @override
  String get settingsDetailProfileNotSignedIn => 'সাইন ইন করা হয়নি';

  @override
  String get settingsDetailProfileSyncInfo =>
      'ক্লাউডে আপনার নামাজের সময়, প্রতিদিনের অভ্যাস, পড়ার লগ এবং মুহাসাবা জার্নাল সিঙ্ক করতে সাইন ইন করুন।';

  @override
  String get settingsDetailProfileSignInBtn => 'সাইন ইন / সাইন আপ';

  @override
  String get settingsDetailProfileName => 'নাম';

  @override
  String get settingsDetailProfileNameNotSet => 'সেট করা হয়নি';

  @override
  String get settingsDetailProfileEmail => 'ইমেইল';

  @override
  String get settingsDetailProfileSyncStatus => 'সিঙ্ক স্ট্যাটাস';

  @override
  String get settingsDetailProfileLogOut => 'লগ আউট';

  @override
  String get settingsSyncRestoring => 'ক্লাউড ব্যাকআপ রিস্টোর হচ্ছে';

  @override
  String get settingsSyncComplete => 'রিস্টোর সম্পন্ন হয়েছে';

  @override
  String get settingsSyncConnected => 'সংযুক্ত ও সিঙ্কড';

  @override
  String get settingsSyncPendingOffline => 'অফলাইন রিস্টোর অপেক্ষমাণ';

  @override
  String get settingsSyncFailed => 'রিস্টোর ব্যর্থ হয়েছে';

  @override
  String get settingsSyncBlocked => 'রিস্টোর অবরুদ্ধ';

  @override
  String get partnerTrustedCircleTitle => 'বিশ্বস্ত বৃত্ত';

  @override
  String get partnerTrustedCircleSubtitle =>
      'আপনার অগ্রগতির সারাংশ শুধুমাত্র আপনার অনুমোদিত মানুষের সাথে শেয়ার করুন।';

  @override
  String get partnerPrivateByDefault => 'ডিফল্টরূপে ব্যক্তিগত';

  @override
  String get partnerConnectedFriends => 'যুক্ত\nবন্ধু';

  @override
  String get partnerPendingRequests => 'অপেক্ষমাণ\nঅনুরোধ';

  @override
  String get partnerSummaryOnly => 'শুধুমাত্র\nসারাংশ';

  @override
  String get partnerSharingMode => 'শেয়ারিং মোড';

  @override
  String get partnerSecurityBanner =>
      'শুধুমাত্র অনুমোদিত বন্ধুরা অগ্রগতির সারাংশ দেখতে পারেন। ব্যক্তিগত নোট এবং প্রতিফলন শেয়ার করা হয় না।';

  @override
  String get partnerTabConnected => 'যুক্ত আছে';

  @override
  String get partnerTabRequests => 'অনুরোধ';

  @override
  String get partnerTabAddFriend => 'বন্ধু যুক্ত করুন';

  @override
  String get partnerNoConnectedFriends => 'এখনো কোনো বন্ধু যুক্ত নেই।';

  @override
  String get partnerStatusConnected => 'যুক্ত আছে';

  @override
  String get partnerDisconnect => 'বিচ্ছিন্ন করুন';

  @override
  String get partnerDisconnectConfirmTitle => 'বন্ধু বিচ্ছিন্ন করবেন?';

  @override
  String get partnerDisconnectConfirmMessage =>
      'আপনি কি নিশ্চিত যে আপনি এই বন্ধুকে বিচ্ছিন্ন করতে চান? আপনি আর তাদের সাথে অগ্রগতি শেয়ার করতে পারবেন না।';

  @override
  String get partnerNoPendingRequests => 'কোনো অপেক্ষমাণ অনুরোধ নেই।';

  @override
  String get partnerRequestsToYou => 'আপনার কাছে আসা অনুরোধ';

  @override
  String get partnerYourRequests => 'আপনার পাঠানো অনুরোধ';

  @override
  String get partnerDecline => 'প্রত্যাখ্যান করুন';

  @override
  String get partnerAcceptTrust => 'গ্রহণ করুন';

  @override
  String get partnerRequestPending => 'অনুরোধ অপেক্ষমাণ';

  @override
  String get partnerAddTrustedFriend => 'বিশ্বস্ত বন্ধু যুক্ত করুন';

  @override
  String get partnerAddFriendSubtitle =>
      'একটি ব্যক্তিগত অনুরোধ পাঠাতে ইমেইল লিখুন।';

  @override
  String get partnerEmailHint => 'friend@example.com';

  @override
  String get partnerFindFriendBtn => 'বন্ধু খুঁজুন';

  @override
  String get partnerSearchResult => 'অনুসন্ধানের ফলাফল';

  @override
  String get partnerSendRequestBtn => 'অনুরোধ পাঠান';

  @override
  String get statsDialogInfoTitle => 'তথ্য';

  @override
  String get statsDialogOkBtn => 'ঠিক আছে';

  @override
  String get partnerStatsNoInternet =>
      'বন্ধুর পরিসংখ্যান দেখতে ইন্টারনেট সংযোগ প্রয়োজন।';

  @override
  String get partnerStatsNotAvailable =>
      'এখনো কোনো পরিসংখ্যান পাওয়া যায়নি। আপনার বন্ধুকে অ্যাপ সিঙ্ক করতে বলুন।';

  @override
  String get partnerStatsNoFriend => 'এখনো কোনো বন্ধু যুক্ত নেই।';

  @override
  String get partnerStatsGenericError =>
      'বন্ধুর সাথে শেয়ার করার অনুরোধ ব্যর্থ হয়েছে।';

  @override
  String get partnerErrorSignIn => 'বন্ধুর সাথে শেয়ার করতে সাইন ইন করুন।';

  @override
  String get partnerErrorNoInternet =>
      'বন্ধুর সাথে শেয়ারের জন্য ইন্টারনেট লাগবে।';

  @override
  String get partnerErrorNoFriend => 'কোনো গৃহীত বন্ধু-সংযোগ পাওয়া যায়নি।';

  @override
  String get partnerErrorPending => 'একটি বন্ধু অনুরোধ আগে থেকেই অপেক্ষমাণ।';

  @override
  String get partnerErrorAlreadyConnected =>
      'এই বন্ধুর সাথে আপনি আগে থেকেই যুক্ত।';

  @override
  String get partnerErrorUserNotFound =>
      'এই ইমেইলে কোনো ব্যবহারকারী পাওয়া যায়নি।';

  @override
  String get partnerErrorSnapshotRejected => 'পরিসংখ্যান শেয়ার করা যায়নি।';

  @override
  String get partnerErrorInvalidResponse =>
      'বন্ধুর শেয়ার থেকে অপ্রত্যাশিত উত্তর এসেছে।';

  @override
  String get partnerErrorInvalidEmail => 'সঠিক ইমেইল ঠিকানা দিন।';

  @override
  String get statsOwnerMyStats => 'আমার পরিসংখ্যান';

  @override
  String get statsOwnerPartnerStats => 'বন্ধুর পরিসংখ্যান';

  @override
  String get statsActivityNone => 'কোনোটি নয়';

  @override
  String get statsActivityLow => 'কম';

  @override
  String get statsActivityGood => 'ভালো';

  @override
  String get statsActivityBetter => 'খুব ভালো';

  @override
  String get statsActivityBest => 'সেরা';

  @override
  String get statsCompletedSuffix => ' সম্পন্ন';

  @override
  String get statsPrayedSuffix => ' পড়া হয়েছে';

  @override
  String get statsMonthlyCalendarTitle => 'মাসিক কার্যকলাপ ক্যালেন্ডার';

  @override
  String get statsMonthlyTrendTitle => 'মাসিক অগ্রগতি ট্রেন্ড';

  @override
  String get statsMonthlyTrendSubtitle => 'সপ্তাহ অনুযায়ী গড় সম্পন্ন';

  @override
  String statsWeekNumber(String number) {
    return 'সপ্তাহ $number';
  }

  @override
  String get arabicFontSettingsTitle => 'আরবি পড়ার সেটিংস';

  @override
  String get arabicFontSettingsDescription =>
      'অ্যাপের সর্বত্র আরবি লেখা কেমন দেখাবে তা কাস্টমাইজ করুন।';

  @override
  String get fontSize => 'ফন্টের আকার';

  @override
  String get fontFace => 'ফন্ট স্টাইল';

  @override
  String get preview => 'প্রিভিউ';

  @override
  String get fontFamily => 'ফন্ট ফ্যামিলি';

  @override
  String get systemDefault => 'সিস্টেম ডিফল্ট';

  @override
  String get kazaMonthlySummaryTitle => 'মাসিক কাজা সামারি';

  @override
  String get kazaMonthlySummarySubtitle =>
      'সিলেক্ট করা মাসের কাজা নামাজের একটি সংক্ষিপ্ত ধারণা';

  @override
  String get kazaMonthlySummaryDesc =>
      'সিলেক্ট করা মাসের কাজা নামাজের সম্পূর্ণ বিবরণ';

  @override
  String get kazaMissedThisMonth => 'এই মাসে মিস হয়েছে';

  @override
  String kazaNewKazaInMonth(String month) {
    return '$month-এ নতুন কাজা';
  }

  @override
  String get kazaMadeUpThisMonth => 'এই মাসে আদায় হয়েছে';

  @override
  String kazaCompletedInMonth(String month) {
    return '$month-এ সম্পন্ন হয়েছে';
  }

  @override
  String get kazaPendingFromMonth => 'এই মাস থেকে এখনো বাকি';

  @override
  String get kazaFromThisMonth => 'এই মাস থেকে';

  @override
  String get kazaOlderBacklogReduced => 'পুরনো কাজা ক্লিয়ার';

  @override
  String get kazaCompletedFromOlder => 'পুরনো ব্যালেন্স থেকে সম্পন্ন';

  @override
  String get kazaNoDataTitle => 'কোনো ডাটা নেই';

  @override
  String get kazaNoDataSubtitle =>
      'এই মাসে আপনার নামাজের হিসাব রাখা শুরু করুন।';

  @override
  String get kazaGreatProgressTitle => 'অসাধারণ অগ্রগতি!';

  @override
  String kazaGreatProgressSubtitle(String count) {
    return 'আপনি এই মাসে $count ওয়াক্ত কাজা আদায় করেছেন।\nএভাবে চালিয়ে যান।';
  }

  @override
  String get kazaNeedsAttentionTitle => 'নজর দেওয়া প্রয়োজন';

  @override
  String kazaNeedsAttentionSubtitle(String missed, String madeUp) {
    return 'আদায়ের ($madeUp) চেয়ে মিস হওয়ার পরিমাণ ($missed) বেশি।\nবাকি থাকা কাজাগুলো পড়ে ফেলার চেষ্টা করুন।';
  }

  @override
  String get kazaPrayerBreakdown => 'নামাজ অনুযায়ী বিবরণ';

  @override
  String get kazaBreakdownMissed => 'এই মাসে\nমিস হয়েছে';

  @override
  String get kazaBreakdownMadeUp => 'এই মাসে\nআদায়';

  @override
  String get kazaBreakdownPending => 'এখনো\nবাকি';

  @override
  String get kazaBreakdownOlder => 'পুরনো কাজা\nক্লিয়ার';

  @override
  String get kazaInsightsTitle => 'ইনসাইটস';

  @override
  String kazaInsightsCompleted(String count) {
    return 'এই মাসে আপনি মোট $count ওয়াক্ত আদায় করেছেন।';
  }

  @override
  String kazaInsightsOlderBacklog(String count) {
    return 'যার মধ্যে $count ওয়াক্ত পুরনো কাজা থেকে ক্লিয়ার করেছেন।';
  }

  @override
  String kazaInsightsPending(String count) {
    return 'এই মাসের মিস হওয়া নামাজের $count ওয়াক্ত এখনো বাকি।';
  }

  @override
  String get kazaChartFromThisMonth => 'এই মাস থেকে';

  @override
  String get kazaChartFromOlder => 'পুরনো ব্যালেন্স থেকে';

  @override
  String get kazaChartMadeUp => 'এই মাসে\nআদায়';

  @override
  String get kazaRecentMissed => 'রিসেন্ট মিসড';

  @override
  String get kazaPrayersCount => 'ওয়াক্ত';

  @override
  String get kazaDoneThisMonth => 'এই মাসে সম্পন্ন';

  @override
  String get kazaRecentKazas => 'রিসেন্ট কাজা';

  @override
  String get kazaLifetimeBacklogTab => 'লাইফটাইম কাজা';

  @override
  String get kazaCalendarInfo =>
      'ক্যালেন্ডারে শুধুমাত্র বর্তমান মাস দেখানো হচ্ছে।\nপুরনো কাজাগুলো স্বয়ংক্রিয়ভাবে লাইফটাইম কাজাতে যুক্ত হয়ে যায়।';

  @override
  String get kazaMixed => 'মিক্সড';

  @override
  String get kazaCompleteAction => 'আদায়';

  @override
  String get kazaTotalOlderPending => 'মোট পুরনো পেন্ডিং';

  @override
  String get kazaCompletedOlderThisMonth => 'এই মাসে সম্পন্ন (পুরনো থেকে)';

  @override
  String get kazaOlderTrackerSubtitle =>
      'বাল্ক বা অনেক পুরনো কাজা ট্র্যাক করতে এটি ব্যবহার করুন';

  @override
  String get kazaOlderTrackerEditBalance => 'প্রাথমিক ব্যালেন্স পরিবর্তন করুন';

  @override
  String get kazaMarkOneDone => '১টি আদায়\nকরুন';

  @override
  String get deviceAlarmSettingsRequired => 'প্রয়োজনীয়';

  @override
  String deviceAlarmSettingsTitle(String brandName) {
    return '$brandName সেটআপ';
  }

  @override
  String get deviceAlarmSettingsIntro =>
      'অ্যালার্ম ঠিকমতো কাজ করার জন্য এবং অ্যাপ বন্ধ থাকলেও যাতে রিমাইন্ডার বাজে, সেজন্য আপনার ফোনের এই সেটিংসগুলো চেক করুন:';

  @override
  String get deviceGuideXiaomiAutoStartTitle =>
      'অটো-স্টার্ট (সবচেয়ে গুরুত্বপূর্ণ)';

  @override
  String get deviceGuideXiaomiAutoStartDesc =>
      'অ্যান্ড্রয়েড পারমিশন দেওয়া থাকলেও Xiaomi অনেক সময় লক স্ক্রিনে অ্যালার্ম ব্লক করে দেয়।\n\nদয়া করে Allow করুন:\n• Show on Lock screen\n• Open new windows while running in the background\n• Display pop-up windows\n• Background autostart\n• Battery: No restrictions\n\nএগুলো Xiaomi-র নিজস্ব সেটিংস এবং ম্যানুয়ালি অন করতে হবে।';

  @override
  String get deviceGuideXiaomiAutoStartAction => 'পারমিশন খুলুন';

  @override
  String get deviceGuideXiaomiOtherPermissionsTitle =>
      'অন্যান্য পারমিশন (লক স্ক্রিন)';

  @override
  String get deviceGuideXiaomiOtherPermissionsDesc =>
      'শাওমি (Xiaomi) ফোনগুলোতে লক স্ক্রিনের ওপর অ্যালার্ম বাজার প্রক্রিয়া ডিফল্টভাবে ব্লক করা থাকে।\n\nঅনুগ্রহ করে এলাও করুন:\n• লক স্ক্রিনে দেখান (Show on Lock screen)\n• ব্যাকগ্রাউন্ডে চলার সময় নতুন উইন্ডো ওপেন করুন\n• পপ-আপ উইন্ডো প্রদর্শন করুন';

  @override
  String get deviceGuideXiaomiOtherPermissionsAction =>
      'অন্যান্য পারমিশন ওপেন করুন';

  @override
  String get deviceGuideXiaomiBatteryTitle => 'ব্যাটারি সেটিংস';

  @override
  String get deviceGuideXiaomiBatteryDesc =>
      'সেটিংস → অ্যাপস → অ্যাপস পরিচালনা (Manage apps) → IAM → ব্যাটারি\n• \"কোনো নিষেধাজ্ঞা নেই\" (No restrictions) / \"Unrestricted\" সিলেক্ট করুন\n• ব্যাকগ্রাউন্ড অ্যাক্টিভিটি চালু করুন = অন (ON)';

  @override
  String get deviceGuideXiaomiBatteryAction => 'ব্যাটারি সেটিংস খুলুন';

  @override
  String get deviceGuideRealmeAutoLaunchTitle => 'অটো-লঞ্চ / স্টার্টআপ';

  @override
  String get deviceGuideRealmeAutoLaunchDesc =>
      'সেটিংস → অ্যাপস → বিশেষ অ্যাপ অ্যাক্সেস (Special app access) → অটো-লঞ্চ (Auto-launch) / স্টার্টআপ ম্যানেজার\n• IAM = চালু করুন (Enable)\n• সেকেন্ডারি লঞ্চ / ব্যাকগ্রাউন্ড লঞ্চ = এলাও (Allow)';

  @override
  String get deviceGuideRealmeAutoLaunchAction => 'অটো-লঞ্চ খুলুন';

  @override
  String get deviceGuideRealmeBatteryTitle => 'ব্যাটারি অপ্টিমাইজেশন';

  @override
  String get deviceGuideRealmeBatteryDesc =>
      'সেটিংস → ব্যাটারি → ব্যাটারি অপ্টিমাইজেশন\n• IAM → অপ্টিমাইজ করবেন না (Don\'t optimize)';

  @override
  String get deviceGuideRealmeBatteryAction => 'ব্যাটারি সেটিংস খুলুন';

  @override
  String get deviceGuideVivoAutoStartTitle => 'অটো-স্টার্ট';

  @override
  String get deviceGuideVivoAutoStartDesc =>
      'সেটিংস → অ্যাপস এবং নোটিফিকেশন → অ্যাপ ম্যানেজার → IAM\n• \"অটো-স্টার্ট\" (Auto-start) অন (ON) করুন';

  @override
  String get deviceGuideVivoAutoStartAction => 'অটো-স্টার্ট খুলুন';

  @override
  String get deviceGuideVivoBatteryTitle => 'ব্যাটারি অপ্টিমাইজেশন';

  @override
  String get deviceGuideVivoBatteryDesc =>
      'সেটিংস → ব্যাটারি → ব্যাটারি অপ্টিমাইজেশন\n• IAM এর জন্য \"অপ্টিমাইজ করবেন না\" (Don\'t optimize) সিলেক্ট করুন';

  @override
  String get deviceGuideVivoBatteryAction => 'ব্যাটারি সেটিংস খুলুন';

  @override
  String get deviceGuideSamsungSleepTitle => 'স্লিপিং অ্যাপস';

  @override
  String get deviceGuideSamsungSleepDesc =>
      'সেটিংস → ব্যাটারি → ব্যাকগ্রাউন্ড ব্যবহারের সীমাবদ্ধতা (Background usage limits)\n• \"স্লিপিং অ্যাপস\" (Sleeping apps) এবং \"ডিপ স্লিপিং অ্যাপস\" (Deep sleeping apps) থেকে IAM রিমুভ করুন\n• \"কখনো স্লিপিং অ্যাপ নয়\" (Never sleeping apps) তে IAM এড করুন';

  @override
  String get deviceGuideSamsungSleepAction => 'ব্যাটারির সীমা খুলুন';

  @override
  String get deviceGuideSamsungBatteryTitle => 'ব্যাটারি অপ্টিমাইজেশন';

  @override
  String get deviceGuideSamsungBatteryDesc =>
      'সেটিংস → অ্যাপস → IAM → ব্যাটারি\n• \"সীমাহীন\" (Unrestricted) সিলেক্ট করুন';

  @override
  String get deviceGuideSamsungBatteryAction => 'অ্যাপের তথ্য খুলুন';

  @override
  String get deviceGuideGenericBackgroundTitle =>
      'ব্যাকগ্রাউন্ড অ্যাক্টিভিটি অনুমোদন করুন';

  @override
  String get deviceGuideGenericBackgroundDesc =>
      'সেটিংস → অ্যাপস → IAM এ যান\n• অটো-স্টার্ট চালু করুন / ব্যাকগ্রাউন্ড অ্যাক্টিভিটি অনুমোদন করুন';

  @override
  String get deviceGuideGenericBackgroundAction => 'অটো-স্টার্ট খুলুন';

  @override
  String get deviceGuideGenericBatteryTitle => 'ব্যাটারি অপ্টিমাইজেশন';

  @override
  String get deviceGuideGenericBatteryDesc =>
      'IAM এর ব্যাটারি সেটিংসে যান\n• \"সীমাহীন\" (Unrestricted) বা \"অপ্টিমাইজ করবেন না\" (Don\'t optimize) সেট করুন';

  @override
  String get deviceGuideGenericBatteryAction => 'অ্যাপ সেটিংস খুলুন';

  @override
  String get statsPrayerMonthlySummary => 'নামাজের মাসিক হিসাব';

  @override
  String get statsPrayerWeeklySummary => 'নামাজের সাপ্তাহিক হিসাব';

  @override
  String get statsWaqtRead => 'ওয়াক্ত পড়া';

  @override
  String get statsWaqt => 'ওয়াক্ত';

  @override
  String get statsFardRakatLabel => 'ফরজ রাকাত';

  @override
  String get statsSunnahRakatLabel => 'সুন্নত রাকাত';

  @override
  String get statsWaqtStatus => 'ওয়াক্তের অবস্থা';

  @override
  String get statsOtherProgress => 'অন্যান্য অগ্রগতি';

  @override
  String get statsTimesRead => 'বার পঠিত';

  @override
  String get statsSectionReflectionAndKaffarah => 'প্রতিফলন ও কাফফারা';

  @override
  String get settingsGroupGeneral => 'সাধারণ';

  @override
  String get settingsGroupIbadahTime => 'ইবাদত ও সময়';

  @override
  String get settingsGroupDeviceData => 'ডিভাইস ও ডেটা';

  @override
  String get settingsTileAppearanceLanguage => 'অ্যাপিয়ারেন্স ও ভাষা';

  @override
  String get settingsTileAppearanceLanguageSubtitle =>
      'থিম, ভাষা, সংখ্যা ও সময় ফরম্যাট';

  @override
  String get settingsTileTextReading => 'লেখা ও পড়া';

  @override
  String get settingsTileTextReadingSubtitle => 'ফন্ট, লেখার আকার ও আরবি পাঠ';

  @override
  String get settingsTilePrayerCalendar => 'নামাজ ও লোকেশন';

  @override
  String get settingsTilePrayerCalendarSubtitle => 'লোকেশন এবং হিসাব পদ্ধতি';

  @override
  String get settingsTileRemindersAlarms => 'রিমাইন্ডার ও অ্যালার্ম';

  @override
  String get settingsTileRemindersAlarmsSubtitle =>
      'সাউন্ড, স্নুজ ও অ্যালার্ম আচরণ';

  @override
  String get settingsTileDevicePermissions => 'ডিভাইস পারমিশন';

  @override
  String settingsTileDevicePermissionsSubtitleDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalStringটির মধ্যে $doneStringটি সম্পন্ন';
  }

  @override
  String get settingsTileDataBackupSync => 'ডেটা, ব্যাকআপ ও সিঙ্ক';

  @override
  String settingsTileDataBackupSyncSubtitleSynced(String time) {
    return 'সর্বশেষ সিঙ্ক: আজ $time';
  }

  @override
  String get settingsTilePrivacySecurity => 'প্রাইভেসি ও নিরাপত্তা';

  @override
  String get settingsTilePrivacySecuritySubtitle =>
      'শেয়ারিং, অ্যাপ লক ও ব্যক্তিগত ডেটা';

  @override
  String get appGuideFeatureCategoryHomeTitle => 'আজ ও দৈনিক অগ্রগতি';

  @override
  String get appGuideFeatureCategoryHomeDesc =>
      'আজকের ড্যাশবোর্ড, দৈনিক অগ্রগতি আর পরের করণীয় সম্পর্কে জানুন।';

  @override
  String get appGuideFeatureCategoryPrayerTitle => 'নামাজ';

  @override
  String get appGuideFeatureCategoryPrayerDesc =>
      'নামাজ ট্র্যাকিং, কাজা, সময় এবং পরিসংখ্যান সম্পর্কে জানুন।';

  @override
  String get appGuideFeatureCategoryAmalTitle => 'আমল ও রুটিন';

  @override
  String get appGuideFeatureCategoryAmalDesc =>
      'দৈনিক আমল, স্মার্ট রুটিন, কাস্টম রুটিন এবং অগ্রগতি ট্র্যাক করুন।';

  @override
  String get appGuideFeatureCategoryStatsTitle => 'পরিসংখ্যান';

  @override
  String get appGuideFeatureCategoryStatsDesc =>
      'দৈনিক, সাপ্তাহিক ও মাসিক রিপোর্ট এবং ক্যালেন্ডার হিস্ট্রি দেখুন।';

  @override
  String get appGuideFeatureCategoryRemindersTitle => 'রিমাইন্ডার ও অ্যালার্ম';

  @override
  String get appGuideFeatureCategoryRemindersDesc =>
      'রিমাইন্ডার তৈরি, শক্তিশালী অ্যালার্ম এবং ডিভাইস সেটিংস শিখুন।';

  @override
  String get appGuideFeatureCategorySettingsTitle => 'ব্যাকআপ ও সিঙ্ক';

  @override
  String get appGuideFeatureCategorySettingsDesc =>
      'ক্লাউড সিঙ্ক, ব্যাকআপ, রিস্টোর এবং ডেটা ম্যানেজমেন্ট শিখুন।';

  @override
  String get appGuideFeatureDetailDesc =>
      'এই ফিচারের মাধ্যমে আপনি আপনার প্রাত্যহিক আমলগুলো আরও সহজভাবে ট্র্যাক করতে পারবেন।';

  @override
  String get appGuideFeatureDetailCap1 => 'ফিচারটির মূল ড্যাশবোর্ড ব্যবহার';

  @override
  String get appGuideFeatureDetailCap2 => 'নতুন এন্ট্রি যোগ করা';

  @override
  String get appGuideFeatureDetailCap3 => 'পূর্বের রেকর্ড দেখা';

  @override
  String get appGuideFeatureDetailCap4 => 'প্রগ্রেস ট্র্যাকিং এবং রিপোর্ট';

  @override
  String get appGuideFeatureDetailNav1 => 'নিচের মেনু';

  @override
  String get appGuideFeatureDetailNav3 => 'ড্যাশবোর্ড';

  @override
  String get appGuideFeatureDetailStep1 => 'পেজ খুলুন';

  @override
  String get appGuideFeatureDetailStep2 => 'অপশন নির্বাচন করুন';

  @override
  String get appGuideFeatureDetailStep3 => 'তথ্য দিন';

  @override
  String get appGuideFeatureDetailStep4 => 'সেভ করে দিন';

  @override
  String get appGuideFeatureDetailFaqQ1 => 'তথ্য সেভ হচ্ছে না কেন?';

  @override
  String get appGuideFeatureDetailFaqA1 =>
      'দয়া করে ইন্টারনেট সংযোগ চেক করুন অথবা অ্যাপটি রিস্টার্ট দিন।';

  @override
  String get appGuideFeatureDetailFaqQ2 => 'ভুল তথ্য দিলে কীভাবে পরিবর্তন করব?';

  @override
  String get appGuideFeatureDetailFaqA2 =>
      'রেকর্ডের ওপর ট্যাপ করে এডিট অপশন থেকে পরিবর্তন করতে পারবেন।';

  @override
  String get appGuideTutorialHomeTitle => 'অ্যাপ ওভারভিউ ও ব্যবহার শিখুন';

  @override
  String get appGuideTutorialPrayerTitle => 'নামাজ ট্র্যাকিং ও কাজা রেকর্ড';

  @override
  String get appGuideTutorialAmalTitle => 'দৈনিক আমল সেটআপ';

  @override
  String get appGuideTutorialRemindersTitle => 'রিমাইন্ডার ও অ্যালার্ম সেটআপ';

  @override
  String get appGuideTutorialStatsTitle => 'পরিসংখ্যান ও রিপোর্ট দেখা';

  @override
  String get appGuideTutorialSettingsTitle => 'ব্যাকআপ ও সিঙ্ক কীভাবে করবেন';

  @override
  String get appGuideLearnAppUsage => 'অ্যাপ ব্যবহার শিখুন';

  @override
  String get appGuideLearnAppUsageDesc =>
      'অ্যাপের প্রতিটি ফিচার কীভাবে কাজ করে এবং কোথায় কী পাবেন, সহজে জেনে নিন।';

  @override
  String appGuideProgressText(int viewed, int total) {
    final intl.NumberFormat viewedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String viewedString = viewedNumberFormat.format(viewed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalStringটির মধ্যে $viewedStringটি গাইড দেখা হয়েছে';
  }

  @override
  String get appGuideSearchHint => 'কোন ফিচার সম্পর্কে জানতে চান?';

  @override
  String get appGuideFilter => 'ফিল্টার';

  @override
  String get appGuideDetails => 'বিস্তারিত';

  @override
  String get appGuideTabFeatureGuide => 'ফিচার গাইড';

  @override
  String get appGuideTabTutorials => 'টিউটোরিয়াল';

  @override
  String get appGuideFilterAll => 'সব';

  @override
  String get appGuideFilterStart => 'শুরু করুন';

  @override
  String get appGuideFilterPrayer => 'নামাজ';

  @override
  String get appGuideFilterAmal => 'আমল';

  @override
  String get appGuideFilterReminders => 'রিমাইন্ডার';

  @override
  String get appGuideFilterMore => 'আরও';

  @override
  String get appGuideBadgeNew => 'নতুন';

  @override
  String appGuideDurationStr(String time) {
    return 'সময়: $time';
  }

  @override
  String get appGuideViewInApp => 'অ্যাপে দেখুন';

  @override
  String get appGuideComingSoon => 'শীঘ্রই আসছে!';

  @override
  String get appGuideWatchVideo => 'ভিডিও দেখুন';

  @override
  String get appGuideStartingGuide => 'গাইড শুরু করা হচ্ছে...';

  @override
  String get appGuideUnknown => 'অজানা';

  @override
  String get appGuideDetailsNotFound => 'বিস্তারিত তথ্য পাওয়া যায়নি';

  @override
  String get appGuideViewed => 'গাইড দেখা হয়েছে';

  @override
  String get appGuideTabDescription => 'বিবরণ';

  @override
  String get appGuideTabWhatToDo => 'কী করবেন';

  @override
  String get appGuideTabIfProblem => 'সমস্যা হলে';

  @override
  String get appGuideWhatYouCanDo => 'এখানে আপনি যা করতে পারবেন';

  @override
  String get appGuideWhereToFind => 'কোথায় পাবেন';

  @override
  String get appGuideBriefSteps => 'সংক্ষিপ্ত ধাপ';

  @override
  String get appGuideWatchTutorial => 'টিউটোরিয়াল দেখুন';

  @override
  String get appGuideWatchTutorialDesc =>
      'এই ফিচারটি ধাপে ধাপে দেখে বা ভিডিও দেখে শিখুন।';

  @override
  String get appGuideFeatureCategoryDuaTitle => 'দোয়া ও জিকির';

  @override
  String get appGuideFeatureCategoryDuaDesc =>
      'কুরআনের দোয়া, জিকির কাউন্টার, টার্গেট এবং ইতিহাস দেখুন ও জানুন।';

  @override
  String get appGuideTutorialDuaTitle => 'দোয়া ট্র্যাকিং ব্যবহার';

  @override
  String get appGuideFeatureCategoryKazaTitle => 'কাজা';

  @override
  String get appGuideFeatureCategoryKazaDesc =>
      'কাজা নামাজ ম্যানেজমেন্ট সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialKazaTitle => 'কাজা ম্যানেজমেন্ট এর ব্যবহার';

  @override
  String get appGuideFeatureCategoryRoutineTitle => 'রুটিন';

  @override
  String get appGuideFeatureCategoryRoutineDesc =>
      'স্মার্ট রুটিন সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialRoutineTitle => 'রুটিন সেটআপ এর ব্যবহার';

  @override
  String get appGuideFeatureCategoryDhikrTitle => 'জিকির';

  @override
  String get appGuideFeatureCategoryDhikrDesc =>
      'জিকির ট্র্যাকিং সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialDhikrTitle => 'জিকির এর ব্যবহার';

  @override
  String get appGuideFeatureCategoryReadingTitle => 'পড়া';

  @override
  String get appGuideFeatureCategoryReadingDesc =>
      'কুরআন ও বই পড়া সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialReadingTitle => 'পড়া এর ব্যবহার';

  @override
  String get appGuideFeatureCategoryReflectionTitle => 'মুহাসাবা';

  @override
  String get appGuideFeatureCategoryReflectionDesc =>
      'পার্সোনাল মুহাসাবা সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialReflectionTitle => 'মুহাসাবার ব্যবহার';

  @override
  String get appGuideFeatureCategorySharingTitle => 'ফ্রেন্ড শেয়ারিং';

  @override
  String get appGuideFeatureCategorySharingDesc =>
      'ফ্রেন্ড শেয়ারিং সম্পর্কে জানুন।';

  @override
  String get appGuideTutorialSharingTitle => 'শেয়ারিং এর ব্যবহার';

  @override
  String get appGuideDetail_home_desc =>
      'হোম ড্যাশবোর্ড থেকে আপনি আপনার দৈনিক অগ্রগতি, প্রয়োজনীয় টুলের কুইক অ্যাক্সেস এবং পরবর্তী করণীয় সমূহের ওভারভিউ পাবেন।';

  @override
  String get appGuideDetail_home_cap1 => 'আজকের অগ্রগতি দেখুন';

  @override
  String get appGuideDetail_home_cap2 => 'পরবর্তী করণীয় চেক করুন';

  @override
  String get appGuideDetail_home_cap3 => 'প্রয়োজনীয় টুলের কুইক অ্যাক্সেস';

  @override
  String get appGuideDetail_home_cap4 => 'দৈনিক অনুপ্রেরণা';

  @override
  String get appGuideDetail_home_nav1 => 'অ্যাপ ওপেন';

  @override
  String get appGuideDetail_home_nav2 => 'হোম ট্যাব';

  @override
  String get appGuideDetail_home_nav3 => 'ড্যাশবোর্ড';

  @override
  String get appGuideDetail_home_step1 => 'অ্যাপ ওপেন করুন';

  @override
  String get appGuideDetail_home_step2 => 'উপরের প্রগ্রেস কার্ডটি দেখুন';

  @override
  String get appGuideDetail_home_step3 => 'পরবর্তী নামাজ বা আমল চেক করুন';

  @override
  String get appGuideDetail_home_step4 => 'পরামর্শকৃত কাজটি সম্পন্ন করুন';

  @override
  String get appGuideDetail_home_faqQ1 => 'নেক্সট বেস্ট অ্যাকশন কী?';

  @override
  String get appGuideDetail_home_faqA1 =>
      'এটি আপনাকে এই মুহূর্তে সবচেয়ে গুরুত্বপূর্ণ কাজটি করার পরামর্শ দেয়।';

  @override
  String get appGuideDetail_home_faqQ2 => 'অগ্রগতি কীভাবে হিসাব করা হয়?';

  @override
  String get appGuideDetail_home_faqA2 =>
      'আপনার আজকের সম্পন্ন করা নামাজ, আমল এবং রুটিনের ওপর ভিত্তি করে।';

  @override
  String get appGuideDetail_prayer_desc =>
      'আপনার ৫ ওয়াক্ত নামাজ ট্র্যাক করুন, নামাজের সঠিক সময় দেখুন এবং নিয়মিত নামাজ পড়ার অভ্যাস গড়ে তুলুন।';

  @override
  String get appGuideDetail_prayer_cap1 => 'দৈনিক নামাজ লগ করুন';

  @override
  String get appGuideDetail_prayer_cap2 => 'নামাজের সময়সূচি দেখুন';

  @override
  String get appGuideDetail_prayer_cap3 =>
      'জামাত নাকি একা পড়েছেন তা ট্র্যাক করুন';

  @override
  String get appGuideDetail_prayer_cap4 => 'নামাজের পরিসংখ্যান';

  @override
  String get appGuideDetail_prayer_nav1 => 'হোম';

  @override
  String get appGuideDetail_prayer_nav2 => 'নামাজ ট্যাব';

  @override
  String get appGuideDetail_prayer_nav3 => 'ট্র্যাকার';

  @override
  String get appGuideDetail_prayer_step1 => 'নামাজ ট্যাবে যান';

  @override
  String get appGuideDetail_prayer_step2 => 'বর্তমান নামাজ সিলেক্ট করুন';

  @override
  String get appGuideDetail_prayer_step3 =>
      'কীভাবে পড়েছেন তা বেছে নিন (জামাত/একা)';

  @override
  String get appGuideDetail_prayer_step4 => 'আপনার অগ্রগতি আপডেট করতে সেভ করুন';

  @override
  String get appGuideDetail_prayer_faqQ1 => 'লগ করা নামাজ কীভাবে এডিট করব?';

  @override
  String get appGuideDetail_prayer_faqA1 =>
      'লগ করা নামাজের ওপর আবার ট্যাপ করে স্ট্যাটাস পরিবর্তন করুন।';

  @override
  String get appGuideDetail_prayer_faqQ2 => 'নামাজের সময়গুলো কি সঠিক?';

  @override
  String get appGuideDetail_prayer_faqA2 =>
      'হ্যাঁ, আপনার ডিভাইসের লোকেশনের ওপর ভিত্তি করে এগুলো হিসাব করা হয়।';

  @override
  String get appGuideDetail_kaza_desc =>
      'আপনার ছুটে যাওয়া নামাজ (কাজা) সুন্দরভাবে ম্যানেজ করুন এবং সেগুলো আদায় করার অগ্রগতি ট্র্যাক করুন।';

  @override
  String get appGuideDetail_kaza_cap1 => 'ছুটে যাওয়া নামাজ লগ করুন';

  @override
  String get appGuideDetail_kaza_cap2 => 'কাজা আদায়ের অগ্রগতি ট্র্যাক করুন';

  @override
  String get appGuideDetail_kaza_cap3 => 'বাকি থাকা কাজা দেখুন';

  @override
  String get appGuideDetail_kaza_cap4 => 'কাজার হিস্ট্রি';

  @override
  String get appGuideDetail_kaza_nav1 => 'নামাজ ট্যাব';

  @override
  String get appGuideDetail_kaza_nav2 => 'কাজা সেকশন';

  @override
  String get appGuideDetail_kaza_nav3 => 'কাজা ম্যানেজ করুন';

  @override
  String get appGuideDetail_kaza_step1 => 'কাজা সেকশনে যান';

  @override
  String get appGuideDetail_kaza_step2 =>
      'মোট ছুটে যাওয়া নামাজের সংখ্যা যোগ করুন';

  @override
  String get appGuideDetail_kaza_step3 => 'একটি কাজা নামাজ আদায় করুন';

  @override
  String get appGuideDetail_kaza_step4 => 'কাউন্টার কমাতে লগ করুন';

  @override
  String get appGuideDetail_kaza_faqQ1 => 'পুরোনো কাজা কীভাবে যোগ করব?';

  @override
  String get appGuideDetail_kaza_faqA1 =>
      '\'কাজা যোগ করুন\' বাটনে ক্লিক করে আপনার আনুমানিক ছুটে যাওয়া নামাজের সংখ্যা দিন।';

  @override
  String get appGuideDetail_kaza_faqQ2 =>
      'আমি কি ওয়াক্ত অনুযায়ী কাজা ট্র্যাক করতে পারি?';

  @override
  String get appGuideDetail_kaza_faqA2 =>
      'হ্যাঁ, আপনি ৫ ওয়াক্ত নামাজের কাজা আলাদাভাবে ম্যানেজ করতে পারবেন।';

  @override
  String get appGuideDetail_amal_desc =>
      'আমল ট্র্যাকারের সাহায্যে আপনার দৈনন্দিন ইসলামিক অভ্যাস এবং কাজগুলোর হিসাব রাখুন।';

  @override
  String get appGuideDetail_amal_cap1 => 'দৈনিক অভ্যাস ট্র্যাক করুন';

  @override
  String get appGuideDetail_amal_cap2 => 'কাস্টম আমল লিস্ট';

  @override
  String get appGuideDetail_amal_cap3 => 'ডেইলি স্ট্রিক';

  @override
  String get appGuideDetail_amal_cap4 => 'আমলের হিস্ট্রি';

  @override
  String get appGuideDetail_amal_nav1 => 'হোম';

  @override
  String get appGuideDetail_amal_nav2 => 'আমল ট্যাব';

  @override
  String get appGuideDetail_amal_nav3 => 'দৈনিক কাজ';

  @override
  String get appGuideDetail_amal_step1 => 'আমল ট্যাব ওপেন করুন';

  @override
  String get appGuideDetail_amal_step2 => 'আপনার দৈনিক কাজগুলো দেখুন';

  @override
  String get appGuideDetail_amal_step3 => 'সম্পন্ন করা কাজে ট্যাপ করে টিক দিন';

  @override
  String get appGuideDetail_amal_step4 => 'একটি ডেইলি স্ট্রিক তৈরি করুন';

  @override
  String get appGuideDetail_amal_faqQ1 => 'আমি কি কাস্টম আমল যোগ করতে পারব?';

  @override
  String get appGuideDetail_amal_faqA1 =>
      'হ্যাঁ, আপনি নিজের মতো কাস্টম কাজ তৈরি ও যোগ করতে পারবেন।';

  @override
  String get appGuideDetail_amal_faqQ2 => 'একদিন মিস করলে কী হবে?';

  @override
  String get appGuideDetail_amal_faqA2 =>
      'আপনার স্ট্রিক রিসেট হয়ে যাবে, তবে আপনার হিস্ট্রি নিরাপদে থাকবে।';

  @override
  String get appGuideDetail_dhikr_desc =>
      'একটি ডিজিটাল তাসবিহ কাউন্টার যা আপনাকে জিকির করতে এবং দৈনিক টার্গেট ট্র্যাক করতে সাহায্য করবে।';

  @override
  String get appGuideDetail_dhikr_cap1 => 'ডিজিটাল কাউন্টার';

  @override
  String get appGuideDetail_dhikr_cap2 => 'দৈনিক টার্গেট সেট করুন';

  @override
  String get appGuideDetail_dhikr_cap3 => 'বিভিন্ন ধরনের জিকির';

  @override
  String get appGuideDetail_dhikr_cap4 => 'ভাইব্রেশন ফিডব্যাক';

  @override
  String get appGuideDetail_dhikr_nav1 => 'টুলস';

  @override
  String get appGuideDetail_dhikr_nav2 => 'জিকির';

  @override
  String get appGuideDetail_dhikr_nav3 => 'তাসবিহ';

  @override
  String get appGuideDetail_dhikr_step1 => 'লিস্ট থেকে একটি জিকির সিলেক্ট করুন';

  @override
  String get appGuideDetail_dhikr_step2 => 'একটি টার্গেট নির্ধারণ করুন';

  @override
  String get appGuideDetail_dhikr_step3 => 'স্ক্রিনে ট্যাপ করে গণনা করুন';

  @override
  String get appGuideDetail_dhikr_step4 => 'টার্গেট পূরণ করুন';

  @override
  String get appGuideDetail_dhikr_faqQ1 => 'আমি কীভাবে কাউন্টার রিসেট করব?';

  @override
  String get appGuideDetail_dhikr_faqA1 =>
      'কাউন্টারের পাশে থাকা রিসেট আইকনে ট্যাপ করুন।';

  @override
  String get appGuideDetail_dhikr_faqQ2 => 'স্ক্রিন অফ থাকলেও কি এটি কাজ করে?';

  @override
  String get appGuideDetail_dhikr_faqA2 =>
      'হ্যাঁ, আপনি স্ক্রিনের দিকে না তাকিয়ে ভলিউম বাটন দিয়েও গুনতে পারবেন।';

  @override
  String get appGuideDetail_reading_desc =>
      'কুরআন এবং ইসলামিক বই পড়ুন এবং আপনার দৈনিক পড়ার লক্ষ্য ট্র্যাক করুন।';

  @override
  String get appGuideDetail_reading_cap1 => 'কুরআন পাঠ';

  @override
  String get appGuideDetail_reading_cap2 => 'বুকমার্ক পেজ';

  @override
  String get appGuideDetail_reading_cap3 => 'পড়ার সময় ট্র্যাক করুন';

  @override
  String get appGuideDetail_reading_cap4 => 'পড়ার লক্ষ্য নির্ধারণ করুন';

  @override
  String get appGuideDetail_reading_nav1 => 'হোম';

  @override
  String get appGuideDetail_reading_nav2 => 'পড়া';

  @override
  String get appGuideDetail_reading_nav3 => 'লাইব্রেরি';

  @override
  String get appGuideDetail_reading_step1 => 'পড়া সেকশন ওপেন করুন';

  @override
  String get appGuideDetail_reading_step2 => 'একটি সূরা বা বই সিলেক্ট করুন';

  @override
  String get appGuideDetail_reading_step3 => 'পড়ুন এবং বুকমার্ক যোগ করুন';

  @override
  String get appGuideDetail_reading_step4 => 'আপনার দৈনিক পড়া লগ করুন';

  @override
  String get appGuideDetail_reading_faqQ1 =>
      'আমি কি আমার পড়ার পজিশন সেভ করতে পারব?';

  @override
  String get appGuideDetail_reading_faqA1 =>
      'হ্যাঁ, অ্যাপটি স্বয়ংক্রিয়ভাবে আপনার সর্বশেষ পড়া পজিশন সেভ করে রাখে।';

  @override
  String get appGuideDetail_reading_faqQ2 => 'অনুবাদ কি পাওয়া যাবে?';

  @override
  String get appGuideDetail_reading_faqA2 =>
      'হ্যাঁ, সেটিংস থেকে একাধিক অনুবাদ নির্বাচন করা যায়।';

  @override
  String get appGuideDetail_reminders_desc =>
      'নামাজ এবং দৈনন্দিন ইসলামিক অভ্যাসের জন্য কাস্টম রিমাইন্ডার এবং শক্তিশালী অ্যালার্ম সেট করুন।';

  @override
  String get appGuideDetail_reminders_cap1 => 'নামাজের অ্যালার্ম';

  @override
  String get appGuideDetail_reminders_cap2 => 'কাস্টম রিমাইন্ডার';

  @override
  String get appGuideDetail_reminders_cap3 => 'স্ট্রং অ্যালার্ম মোড';

  @override
  String get appGuideDetail_reminders_cap4 => 'স্নুজ অপশন';

  @override
  String get appGuideDetail_reminders_nav1 => 'সেটিংস';

  @override
  String get appGuideDetail_reminders_nav2 => 'রিমাইন্ডার';

  @override
  String get appGuideDetail_reminders_nav3 => 'অ্যালার্ম ম্যানেজ করুন';

  @override
  String get appGuideDetail_reminders_step1 => 'রিমাইন্ডারে যান';

  @override
  String get appGuideDetail_reminders_step2 => 'অ্যাড রিমাইন্ডার এ ট্যাপ করুন';

  @override
  String get appGuideDetail_reminders_step3 =>
      'সময় এবং ফ্রিকোয়েন্সি সেট করুন';

  @override
  String get appGuideDetail_reminders_step4 => 'অ্যালার্ম সেভ করুন';

  @override
  String get appGuideDetail_reminders_faqQ1 => 'আমার অ্যালার্ম কেন বাজেনি?';

  @override
  String get appGuideDetail_reminders_faqA1 =>
      'অনুগ্রহ করে নিশ্চিত করুন যে অ্যাপটির নোটিফিকেশন এবং অ্যালার্ম পারমিশন আছে।';

  @override
  String get appGuideDetail_reminders_faqQ2 => 'স্ট্রং অ্যালার্ম কী?';

  @override
  String get appGuideDetail_reminders_faqA2 =>
      'এটি বন্ধ করার জন্য আপনাকে একটি টাস্ক সমাধান বা কনফার্ম করতে হবে।';

  @override
  String get appGuideDetail_routine_desc =>
      'দিনের নির্দিষ্ট সময়ের জন্য একাধিক কাজ এবং আমল একসাথে গ্রুপ করে স্মার্ট রুটিন তৈরি করুন।';

  @override
  String get appGuideDetail_routine_cap1 => 'সকাল/সন্ধ্যার রুটিন';

  @override
  String get appGuideDetail_routine_cap2 => 'গ্রুপ করা কাজ';

  @override
  String get appGuideDetail_routine_cap3 => 'রুটিন রিমাইন্ডার';

  @override
  String get appGuideDetail_routine_cap4 => 'অগ্রগতি ট্র্যাকিং';

  @override
  String get appGuideDetail_routine_nav1 => 'আমল ট্যাব';

  @override
  String get appGuideDetail_routine_nav2 => 'রুটিন';

  @override
  String get appGuideDetail_routine_nav3 => 'আমার রুটিন';

  @override
  String get appGuideDetail_routine_step1 => 'নতুন একটি রুটিন তৈরি করুন';

  @override
  String get appGuideDetail_routine_step2 => 'রুটিনে কাজ যোগ করুন';

  @override
  String get appGuideDetail_routine_step3 =>
      'একটি নির্দিষ্ট সময় নির্ধারণ করুন';

  @override
  String get appGuideDetail_routine_step4 => 'কাজগুলো একসাথে সম্পন্ন করুন';

  @override
  String get appGuideDetail_routine_faqQ1 =>
      'আমি কি আমার রুটিন শেয়ার করতে পারব?';

  @override
  String get appGuideDetail_routine_faqA1 =>
      'বর্তমানে রুটিনগুলো শুধুমাত্র আপনার ডিভাইসেই থাকে।';

  @override
  String get appGuideDetail_routine_faqQ2 =>
      'রুটিনের অগ্রগতি কীভাবে ট্র্যাক করা হয়?';

  @override
  String get appGuideDetail_routine_faqA2 =>
      'ভিতরের সব কাজ চেক করা হলে রুটিনটি সম্পন্ন হয়।';

  @override
  String get appGuideDetail_dua_desc =>
      'যেকোনো পরিস্থিতির জন্য কুরআনিক এবং মাসনুন দোয়ার বিশাল সংগ্রহ অ্যাক্সেস করুন।';

  @override
  String get appGuideDetail_dua_cap1 => 'ক্যাটাগরি অনুযায়ী দোয়া';

  @override
  String get appGuideDetail_dua_cap2 => 'আরবি, অনুবাদ ও উচ্চারণ';

  @override
  String get appGuideDetail_dua_cap3 => 'প্রিয় দোয়াগুলো';

  @override
  String get appGuideDetail_dua_cap4 => 'সার্চ সুবিধা';

  @override
  String get appGuideDetail_dua_nav1 => 'টুলস';

  @override
  String get appGuideDetail_dua_nav2 => 'দোয়া';

  @override
  String get appGuideDetail_dua_nav3 => 'সংগ্রহ';

  @override
  String get appGuideDetail_dua_step1 => 'দোয়া সেকশন ওপেন করুন';

  @override
  String get appGuideDetail_dua_step2 => 'ক্যাটাগরি অনুযায়ী ব্রাউজ করুন';

  @override
  String get appGuideDetail_dua_step3 => 'দোয়াটি পড়ুন';

  @override
  String get appGuideDetail_dua_step4 => 'ফেভারিট করতে হার্ট আইকনে ট্যাপ করুন';

  @override
  String get appGuideDetail_dua_faqQ1 => 'অডিও তিলাওয়াত কি আছে?';

  @override
  String get appGuideDetail_dua_faqA1 =>
      'হ্যাঁ, অনেক দোয়ার অডিও তিলাওয়াত আছে যা আপনি প্লে করতে পারবেন।';

  @override
  String get appGuideDetail_dua_faqQ2 => 'আমি কি টেক্সট কপি করতে পারব?';

  @override
  String get appGuideDetail_dua_faqA2 =>
      'হ্যাঁ, টেক্সট কপি করতে দোয়ার ওপর লং প্রেস করুন।';

  @override
  String get appGuideDetail_stats_desc =>
      'বিস্তারিত চার্ট এবং পরিসংখ্যানের মাধ্যমে সময়ের সাথে আপনার ধর্মীয় অগ্রগতি ভিজ্যুয়ালাইজ করুন।';

  @override
  String get appGuideDetail_stats_cap1 => 'সাপ্তাহিক/মাসিক চার্ট';

  @override
  String get appGuideDetail_stats_cap2 => 'নামাজের ধারাবাহিকতা';

  @override
  String get appGuideDetail_stats_cap3 => 'আমল সম্পন্ন করার হার';

  @override
  String get appGuideDetail_stats_cap4 => 'ডেটা এক্সপোর্ট';

  @override
  String get appGuideDetail_stats_nav1 => 'হোম';

  @override
  String get appGuideDetail_stats_nav2 => 'পরিসংখ্যান';

  @override
  String get appGuideDetail_stats_nav3 => 'রিপোর্ট';

  @override
  String get appGuideDetail_stats_step1 => 'পরিসংখ্যান ট্যাবে যান';

  @override
  String get appGuideDetail_stats_step2 => 'সময়ের পিরিয়ড সিলেক্ট করুন';

  @override
  String get appGuideDetail_stats_step3 => 'আপনার অগ্রগতির চার্ট দেখুন';

  @override
  String get appGuideDetail_stats_step4 => 'আপনার অভ্যাসগুলো বিশ্লেষণ করুন';

  @override
  String get appGuideDetail_stats_faqQ1 => 'আমি কত পুরোনো স্ট্যাটস দেখতে পারব?';

  @override
  String get appGuideDetail_stats_faqA1 =>
      'আপনি অ্যাপ ব্যবহার শুরু করার দিন থেকে সব ডেটা দেখতে পারবেন।';

  @override
  String get appGuideDetail_stats_faqQ2 =>
      'আমি কি আমার রিপোর্ট এক্সপোর্ট করতে পারব?';

  @override
  String get appGuideDetail_stats_faqA2 =>
      'হ্যাঁ, আপনি সেটিংস থেকে আপনার মাসিক সামারি এক্সপোর্ট করতে পারবেন।';

  @override
  String get appGuideDetail_reflection_desc =>
      'আপনার চিন্তাভাবনা, কৃতজ্ঞতা এবং দৈনন্দিন ইসলামিক মুহাসাবা লিখে রাখার জন্য একটি পার্সোনাল জার্নাল।';

  @override
  String get appGuideDetail_reflection_cap1 => 'দৈনিক জার্নালিং';

  @override
  String get appGuideDetail_reflection_cap2 => 'কৃতজ্ঞতা প্রকাশ';

  @override
  String get appGuideDetail_reflection_cap3 => 'প্রাইভেট এবং সুরক্ষিত';

  @override
  String get appGuideDetail_reflection_cap4 => 'মুহাসাবা হিস্ট্রি';

  @override
  String get appGuideDetail_reflection_nav1 => 'টুলস';

  @override
  String get appGuideDetail_reflection_nav2 => 'মুহাসাবা';

  @override
  String get appGuideDetail_reflection_nav3 => 'জার্নাল';

  @override
  String get appGuideDetail_reflection_step1 => 'মুহাসাবা ওপেন করুন';

  @override
  String get appGuideDetail_reflection_step2 =>
      '\"নতুন এন্ট্রি\"-তে ট্যাপ করুন';

  @override
  String get appGuideDetail_reflection_step3 => 'আপনার ভাবনাগুলো লিখুন';

  @override
  String get appGuideDetail_reflection_step4 => 'মুহাসাবা সেভ করুন';

  @override
  String get appGuideDetail_reflection_faqQ1 => 'আমার জার্নাল কি প্রাইভেট?';

  @override
  String get appGuideDetail_reflection_faqA1 =>
      'হ্যাঁ, আপনার মুহাসাবাগুলো শুধুমাত্র আপনার ডিভাইসেই নিরাপদে স্টোর থাকে।';

  @override
  String get appGuideDetail_reflection_faqQ2 =>
      'আমি কি মুহাসাবা সেকশনটি লক করে রাখতে পারব?';

  @override
  String get appGuideDetail_reflection_faqA2 =>
      'আপনি সিকিউরিটি সেটিংস থেকে অ্যাপ-লক অন করতে পারবেন।';

  @override
  String get appGuideDetail_sharing_desc =>
      'বন্ধুদের সাথে যুক্ত হোন এবং একে অপরকে অনুপ্রাণিত করতে নিজেদের অগ্রগতি শেয়ার করুন।';

  @override
  String get appGuideDetail_sharing_cap1 => 'বন্ধু যোগ করুন';

  @override
  String get appGuideDetail_sharing_cap2 => 'মাইলফলক শেয়ার করুন';

  @override
  String get appGuideDetail_sharing_cap3 => 'মোটিভেশন বোর্ড';

  @override
  String get appGuideDetail_sharing_cap4 => 'প্রাইভেসি কন্ট্রোল';

  @override
  String get appGuideDetail_sharing_nav1 => 'প্রোফাইল';

  @override
  String get appGuideDetail_sharing_nav2 => 'বন্ধুরা';

  @override
  String get appGuideDetail_sharing_nav3 => 'কমিউনিটি';

  @override
  String get appGuideDetail_sharing_step1 => 'বন্ধুদের সেকশনে যান';

  @override
  String get appGuideDetail_sharing_step2 => 'ফ্রেন্ড রিকোয়েস্ট পাঠান';

  @override
  String get appGuideDetail_sharing_step3 => 'আপনার দৈনিক অগ্রগতি শেয়ার করুন';

  @override
  String get appGuideDetail_sharing_step4 => 'বন্ধুদের অনুপ্রাণিত করুন';

  @override
  String get appGuideDetail_sharing_faqQ1 => 'কোন ডেটা শেয়ার করা হয়?';

  @override
  String get appGuideDetail_sharing_faqA1 =>
      'শুধুমাত্র সেই মাইলফলকগুলো যেগুলো আপনি নিজে শেয়ার করতে চান।';

  @override
  String get appGuideDetail_sharing_faqQ2 =>
      'আমি কি কোনো বন্ধুকে রিমুভ করতে পারব?';

  @override
  String get appGuideDetail_sharing_faqA2 =>
      'হ্যাঁ, আপনি যেকোনো সময় আপনার ফ্রেন্ডলিস্ট ম্যানেজ করতে পারবেন।';

  @override
  String get appGuideNew => 'নতুন';

  @override
  String get locationMethodTitle => 'আপনি কীভাবে আপনার লোকেশন সেট করতে চান?';

  @override
  String get locationMethodGps => 'GPS এর মাধ্যমে (অটোমেটিক)';

  @override
  String get locationMethodGpsSubtitle =>
      'স্বয়ংক্রিয়ভাবে আপনার বর্তমান শহর খুঁজে বের করুন';

  @override
  String get locationMethodManual => 'ম্যানুয়ালি সিলেক্ট করুন';

  @override
  String get locationMethodManualSubtitle => 'তালিকা থেকে আপনার জেলা বেছে নিন';

  @override
  String get locationSettingsUpdateBtn => 'লোকেশন পরিবর্তন করুন';

  @override
  String get showcaseKazaLifetimeEditTitle => 'আজীবন বকেয়া সম্পাদনা';

  @override
  String get showcaseKazaLifetimeEditDesc =>
      'আপনার হিসাব অনুযায়ী আজীবন বকেয়া কাজার সংখ্যা এখান থেকে আপডেট করুন।';

  @override
  String get showcaseKazaLifetimeStatsTitle => 'আজীবন পরিসংখ্যান';

  @override
  String get showcaseKazaLifetimeStatsDesc =>
      'আপনার মোট বকেয়া কাজা এবং এই মাসে কতগুলো আদায় করেছেন তা দেখুন।';

  @override
  String get showcaseKazaLifetimeListTitle => 'নামাজ অনুযায়ী ট্র্যাকার';

  @override
  String get showcaseKazaLifetimeListDesc =>
      'প্রতিটি নামাজের জন্য আলাদাভাবে বকেয়া কাজা দেখুন এবং ম্যানেজ করুন।';

  @override
  String get showcaseKazaMonthlySummaryTitle => 'মাসিক কাজা সামারি';

  @override
  String get showcaseKazaMonthlySummaryDesc =>
      'সিলেক্ট করা মাসের কাজা নামাজের একটি সংক্ষিপ্ত ধারণা';

  @override
  String get showcaseKazaMonthlyProgressTitle => 'মাসিক অগ্রগতি';

  @override
  String get showcaseKazaMonthlyProgressDesc =>
      'এই মাসে কতগুলো নতুন কাজা মিস হয়েছে এবং কতগুলো পুরোনো আদায় করেছেন তার তুলনা দেখুন।';

  @override
  String get showcaseKazaMonthlyBreakdownTitle => 'কাজা ক্লিয়ারেন্স';

  @override
  String get showcaseKazaMonthlyBreakdownDesc =>
      'এই মাসে সম্পন্ন করা কাজাগুলোর একটি বিস্তারিত ব্রেকডাউন।';

  @override
  String get showcaseKazaMonthlyInsightsTitle => 'মাসিক ইনসাইটস';

  @override
  String get showcaseKazaMonthlyInsightsDesc =>
      'আপনার কাজা ট্র্যাকিংয়ের ওপর ভিত্তি করে কিছু দরকারি টিপস ও ইনসাইটস।';

  @override
  String get showcaseKazaRecentTabTitle => 'সাম্প্রতিক কাজা';

  @override
  String get showcaseKazaRecentTabDesc =>
      'বর্তমান এবং আগের মাসের কাজাগুলো এখান থেকে ম্যানেজ করুন।';

  @override
  String get showcaseKazaDayDetailsTitle => 'দিনের বিস্তারিত';

  @override
  String get showcaseKazaDayDetailsDesc =>
      'সিলেক্ট করা দিনে কোন ওয়াক্তের কত কাজা ছিল বা আদায় করেছেন তা বিস্তারিত দেখুন।';

  @override
  String get showcaseReflectionDateSwitcherTitle => 'তারিখ নির্বাচন';

  @override
  String get showcaseReflectionDateSwitcherDesc =>
      'আজসহ সর্বশেষ ৭ দিনের মুহাসাবা দেখতে বা সম্পাদনা করতে তারিখ পরিবর্তন করুন।';

  @override
  String get showcaseReflectionDailyTabTitle => 'দৈনন্দিন মুহাসাবাহ';

  @override
  String get showcaseReflectionDailyTabDesc =>
      'দিনের শেষে নিজের হিসাব নিন। দিনে একটাই মুহাসাবাহ, আবার সেভ করলে সেটাই আপডেট হয়।';

  @override
  String get showcaseReflectionMoodTitle => 'আজকের মেজাজ';

  @override
  String get showcaseReflectionMoodDesc =>
      'আজ মনের অবস্থা কেমন, একটা চিপে ট্যাপ করে বাছুন।';

  @override
  String get showcaseReflectionShortNoteTitle => 'সংক্ষিপ্ত নোট';

  @override
  String get showcaseReflectionShortNoteDesc =>
      'চাইলে আজকের বিশেষ কোনো কথা লিখে রাখুন। এটা ঐচ্ছিক।';

  @override
  String get showcaseReflectionIntentionTitle => 'কালকের নিয়ত';

  @override
  String get showcaseReflectionIntentionDesc =>
      'কালকের জন্য একটা নিয়ত চিপ থেকে বাছুন বা নিজে লিখুন।';

  @override
  String get showcaseReflectionDeeperTitle => 'বিস্তারিত মুহাসাবা';

  @override
  String get showcaseReflectionDeeperDesc =>
      'কৃতজ্ঞতা, ভুল এবং ভালো কাজগুলো বিস্তারিতভাবে পর্যালোচনা করুন।';

  @override
  String get showcaseReflectionSelfTabTitle => 'আত্মসংশোধন';

  @override
  String get showcaseReflectionSelfTabDesc =>
      'কোনো ভুল হলে লিখে রাখুন আর কীভাবে শুধরাবেন ঠিক করুন। দিনে যতগুলো খুশি লেখা যায়।';

  @override
  String get showcaseReflectionMistakesTitle => 'ভুল ও সংশোধনের উপায়';

  @override
  String get showcaseReflectionMistakesDesc =>
      'চিপ থেকে ভুল আর সংশোধনের উপায় বাছুন বা নিজে লিখুন, তারপর গোপনে সংরক্ষণ করুন।';

  @override
  String get showcaseReflectionOngoingTitle => 'অপেক্ষমাণ সংশোধন';

  @override
  String get showcaseReflectionOngoingDesc =>
      'যে সংশোধনগুলো এখনো বাকি। শেষ হলে \"সম্পন্ন\" চাপুন।';

  @override
  String get showcaseReflectionHistoryTitle => 'সাম্প্রতিক ইতিহাস';

  @override
  String get showcaseReflectionHistoryDesc =>
      'আগের এন্ট্রিগুলো। ট্যাপ করলে বিস্তারিত দেখা, সম্পাদনা বা মুছে ফেলা যাবে।';

  @override
  String get showcaseRoutineSummaryTitle => 'আজকের রুটিন';

  @override
  String get showcaseRoutineSummaryDesc =>
      'আপনার আজকের রুটিন কাজের সার্বিক অগ্রগতি বা শূন্য অবস্থার সারসংক্ষেপ এখানে দেখুন।';

  @override
  String get showcaseRoutineSlotSelectorTitle => 'স্লট নির্বাচন';

  @override
  String get showcaseRoutineSlotSelectorDesc =>
      'তাহাজ্জুদ, ফজরের পর, দুহা থেকে ঘুমানোর আগে পর্যন্ত, রুটিনের সময়গুলোর মাঝে দ্রুত যান।';

  @override
  String get showcaseRoutineSlotHeaderTitle => 'সময়ভিত্তিক রুটিন স্লট';

  @override
  String get showcaseRoutineSlotHeaderDesc =>
      'রুটিন সাজানো আছে নামাজের ওয়াক্ত আর দিনের সময় ধরে (যেমন ফজরের পর, দুহা, ঘুমানোর আগে), যাতে প্রতিটা কাজ তার সময়ে মনে পড়ে।';

  @override
  String get showcaseRoutineTaskListTitle => 'কাজের তালিকা';

  @override
  String get showcaseRoutineTaskListDesc =>
      'এটি আপনার রুটিনের অল-ইন-ওয়ান কন্ট্রোল সেন্টার। এখান থেকেই সরাসরি সব কাজ করা যাবে: আমল সম্পন্ন করা, এক ট্যাপে জিকির কাউন্ট বাড়ানো, পড়ার অগ্রগতি আপডেট করা এবং সরাসরি দোয়াতে ট্যাপ করে তা পড়া! আইটেমগুলোর ক্রম পরিবর্তন করতে ডানপাশের হ্যান্ডেল ধরে ড্র্যাগ করতে পারেন।';

  @override
  String get routineShowcaseAmalTitle => 'আমল সম্পন্ন করুন';

  @override
  String get routineShowcaseAmalDesc =>
      'রুটিন থেকেই টিক দিয়ে আমল সম্পন্ন করুন, আমলের পাতায় যেতে হবে না।';

  @override
  String get routineShowcaseDhikrTitle => 'জিকির গণনা করুন';

  @override
  String get routineShowcaseDhikrDesc =>
      'রুটিন থেকেই \"+\" চেপে এই সময়ের জিকির গুনুন; সংখ্যা জিকির পাতাতেও যোগ হয়।';

  @override
  String get routineShowcaseReadingTitle => 'পড়ার প্রগ্রেস আপডেট';

  @override
  String get routineShowcaseReadingDesc =>
      'আপডেট বাটনে চাপ দিয়ে আজ কত পৃষ্ঠা বা মিনিট পড়লেন লিখে দিন।';

  @override
  String get routineShowcaseDuaTitle => 'সরাসরি দোয়া পড়ুন';

  @override
  String get routineShowcaseDuaDesc =>
      'যেকোনো দোয়ার ওপর সরাসরি ট্যাপ করলেই তার সম্পূর্ণ আরবি, বাংলা উচ্চারণ ও অর্থ সহ বিস্তারিত শিট খুলে যাবে!';

  @override
  String get showcaseRoutineAddTaskTitle => 'কাজ যুক্ত করুন';

  @override
  String get showcaseRoutineAddTaskDesc =>
      'আপনার ট্র্যাকার থেকে আমল, জিকির বা নতুন কোনো কাজ এই নির্দিষ্ট স্লটে যুক্ত করুন।';

  @override
  String get showcaseSharingHeaderTitle => 'বিশ্বস্ত বলয়';

  @override
  String get showcaseSharingHeaderDesc =>
      'পারস্পরিক জবাবদিহিতা ও উৎসাহের জন্য আপনার বিশ্বস্ত বন্ধুদের সাথে শুধু কাজের সারসংক্ষেপ শেয়ার করুন। আপনার ব্যক্তিগত তথ্য সম্পূর্ণ গোপন থাকবে।';

  @override
  String get showcaseSharingSummaryTitle => 'শেয়ারিং স্ট্যাটাস';

  @override
  String get showcaseSharingSummaryDesc =>
      'এখানে আপনার বর্তমান সংযোগ অবস্থা এবং শেয়ারিং মোডের সারসংক্ষেপ দেখুন।';

  @override
  String get showcaseSharingConnectedTitle => 'গ্রহণ করা সংযোগ';

  @override
  String get showcaseSharingConnectedDesc =>
      'আপনার অনুমোদিত ও যুক্ত থাকা সব বন্ধুদের তালিকা এই ট্যাবে দেখা যাবে।';

  @override
  String get showcaseSharingPendingTitle => 'অপেক্ষমাণ সংযোগ';

  @override
  String get showcaseSharingPendingDesc =>
      'আপনার পাঠানো বা বন্ধুদের থেকে আসা অপেক্ষমাণ অনুরোধগুলো এখানে দেখতে পাবেন এবং গ্রহণ বা প্রত্যাখ্যান করতে পারবেন।';

  @override
  String get showcaseSharingAddTitle => 'বন্ধুকে যুক্ত করা';

  @override
  String get showcaseSharingAddDesc =>
      'এই ট্যাবে গিয়ে বন্ধুর ইমেইল দিয়ে অনুসন্ধান করুন এবং বিশ্বস্ত বন্ধুদের সার্কেলের জন্য অনুরোধ পাঠান।';

  @override
  String get showcaseSharingDisconnectTitle => 'সংযোগ বিচ্ছিন্ন করা';

  @override
  String get showcaseSharingDisconnectDesc =>
      'বন্ধুর নামের পাশে থাকা মেনু ব্যবহার করে যেকোনো সময় ডেটা শেয়ারিং বন্ধ বা সংযোগ বিচ্ছিন্ন করুন।';

  @override
  String get showcaseAppGuideFeatureTabTitle => 'ফিচার গাইড ট্যাব';

  @override
  String get showcaseAppGuideFeatureTabDesc =>
      'ইসলামিক আমল ট্র্যাকার অ্যাপের প্রতিটি ফিচারের বিস্তারিত গাইড এবং ব্যবহারবিধি এখানে ব্রাউজ করুন।';

  @override
  String get showcaseAppGuideTutorialsTabTitle => 'টিউটোরিয়াল ট্যাব';

  @override
  String get showcaseAppGuideTutorialsTabDesc =>
      'অ্যাপের বিভিন্ন কাজের ভিজ্যুয়াল ডেমোনস্ট্রেশন এবং ভিডিও টিউটোরিয়াল দেখতে এই ট্যাবে যান।';

  @override
  String get showcaseAppGuideSearchTitle => 'সার্চ';

  @override
  String get showcaseAppGuideSearchDesc =>
      'নামাজ, কাজা বা জিকিরের মতো নির্দিষ্ট ফিচারের গাইড দ্রুত খুঁজে পেতে এখানে কিওয়ার্ড লিখুন।';

  @override
  String get showcaseAppGuideProgressTitle => 'দেখা হয়েছে এমন ফিচারের অগ্রগতি';

  @override
  String get showcaseAppGuideProgressDesc =>
      'অ্যাপের সবগুলো ফিচার ভালোভাবে আয়ত্ত করতে আপনি কতগুলো গাইড দেখেছেন তা এখানে ট্র্যাক করুন।';

  @override
  String get showcaseAppGuideReplayTitle => 'ইন্টার্যাকটিভ গাইড পুনরায় চালানো';

  @override
  String get showcaseAppGuideReplayDesc =>
      'যেকোনো টিউটোরিয়ালের \'অ্যাপে দেখুন\' বাটনে ক্লিক করে সরাসরি সেই স্ক্রিনে গিয়ে ইন্টার্যাকটিভ গাইড আবার চালাতে পারেন।';

  @override
  String get showcaseAppGuideVideoTitle => 'ভিডিও টিউটোরিয়াল অংশ';

  @override
  String get showcaseAppGuideVideoDesc =>
      'ধাপে ধাপে ভিডিও ডেমোনস্ট্রেশন দেখে অ্যাপের সেরা ব্যবহার এবং অ্যাডভান্সড ফিচারগুলো বুঝে নিন।';

  @override
  String get showcaseDuaBookHeaderTitle => 'বইয়ের পরিচিতি';

  @override
  String get showcaseDuaBookHeaderDesc =>
      'এই দোয়া বইয়ের নাম, সংক্ষিপ্ত পরিচিতি এবং মোট দোয়ার সংখ্যা এখানে দেখতে পাবেন।';

  @override
  String get showcaseDuaBookProgressTitle => 'প্রিয় দোয়ার অগ্রগতি';

  @override
  String get showcaseDuaBookProgressDesc =>
      'এই বই থেকে আপনি কতগুলো দোয়া বুকমার্ক বা ফেভারিট করেছেন তা এখানে ট্র্যাক করতে পারবেন।';

  @override
  String get showcaseDuaBookSearchTitle => 'বইয়ের ভেতরের সার্চ';

  @override
  String get showcaseDuaBookSearchDesc =>
      'বাংলা, ইংরেজি বা আরবি কিওয়ার্ড লিখে এই বইয়ের ভেতর থেকে যেকোনো দোয়া খুব সহজেই খুঁজে বের করুন।';

  @override
  String get showcaseDuaBookSearchScopeTitle => 'সার্চের ক্ষেত্র নির্বাচন';

  @override
  String get showcaseDuaBookSearchScopeDesc =>
      'সঠিক ফলাফলের জন্য শুধু শিরোনাম, আরবি মূল পাঠ, অনুবাদ বা উচ্চারণের মধ্যে সার্চ সীমাবদ্ধ করতে পারেন।';

  @override
  String get showcaseDuaBookSurahFilterTitle => 'সূরা ও আয়াত ফিল্টার';

  @override
  String get showcaseDuaBookSurahFilterDesc =>
      'কুরআনিক দোয়ার ক্ষেত্রে নির্দিষ্ট সূরা অথবা আয়াতের নম্বর সিলেক্ট করে খুব দ্রুত দোয়া খুঁজে নিন।';

  @override
  String get showcaseDuaBookCategoryFilterTitle => 'ক্যাটাগরি ফিল্টার';

  @override
  String get showcaseDuaBookCategoryFilterDesc =>
      'নির্দিষ্ট বিষয় বা সাব-ক্যাটাগরি সিলেক্ট করে দোয়ার তালিকা আরও সংক্ষিপ্ত করুন।';

  @override
  String get showcaseDuaBookExpandableTitle => 'প্রসারণযোগ্য অধ্যায়';

  @override
  String get showcaseDuaBookExpandableDesc =>
      'দোয়াগুলো অধ্যায় অনুযায়ী সাজানো আছে। যেকোনো অধ্যায়ের হেডার ট্যাপ করে দোয়ার তালিকা খুলতে বা বন্ধ করতে পারেন।';

  @override
  String get showcaseDuaBookItemTitle => 'দোয়া নির্বাচন';

  @override
  String get showcaseDuaBookItemDesc =>
      'যেকোনো দোয়ার কার্ডে ট্যাপ করে আরবি, উচ্চারণ, অর্থ এবং অডিও সহ বিস্তারিত পেজ দেখে নিন।';

  @override
  String get homeNotificationPermissionTitle => 'রিমাইন্ডার পারমিশন বন্ধ';

  @override
  String get homeNotificationPermissionDesc =>
      'নামাজ ও আমলের আপডেট পেতে পারমিশন দিন।';

  @override
  String get homeNotificationPermissionEnable => 'চালু করুন';

  @override
  String get homeTutorialTitle => 'অ্যাপ টিউটোরিয়াল';

  @override
  String get homeTutorialDesc => 'অ্যাপটি কীভাবে ব্যবহার করবেন তা জানতে পারেন।';

  @override
  String get homeTutorialWatch => 'দেখুন';

  @override
  String get kazaEditLifetimeBacklogTitle => 'আগের হিসাব সংশোধন';

  @override
  String get kazaEditLifetimeBacklogDesc =>
      'এই অ্যাপটি ব্যবহার শুরু করার পূর্বে আপনার কাজা হওয়া মোট নামাজের সংখ্যা সেট করুন।';

  @override
  String get commonSomethingWentWrong =>
      'কিছু একটা সমস্যা হয়েছে। অনুগ্রহ করে আবার চেষ্টা করুন।';

  @override
  String get locationGpsFetchFailedManualFallback =>
      'GPS দিয়ে আপনার লোকেশন পাওয়া যায়নি। আবার চেষ্টা করুন অথবা ম্যানুয়ালি লোকেশন নির্বাচন করুন।';

  @override
  String get alarmWakeUpDuaTitle => 'ঘুম থেকে ওঠার দোয়া';

  @override
  String get reminderMissionDhikrTextLabel => 'জিকিরের লেখা';

  @override
  String get reminderMissionTapCountLabel => 'ট্যাপ সংখ্যা';

  @override
  String get reminderTestAlarmScreenUi => 'অ্যালার্ম স্ক্রিন টেস্ট করুন';

  @override
  String get reminderScheduleLabel => 'সময়সূচি';

  @override
  String get reminderTimeLabel => 'সময়';

  @override
  String husnaMissionProgress(String current, String total) {
    return 'আসমাউল হুসনা মিশন ($current/$total)';
  }

  @override
  String get husnaMissionPrompt =>
      'অ্যালার্ম বন্ধ করতে এই নামের সঠিক অর্থ নির্বাচন করুন:';

  @override
  String get typingMissionInputHint => 'এখানে টাইপ করুন...';

  @override
  String get typingMissionIncorrectHint =>
      'ভুল হয়েছে — ভুল অংশ মুছে আবার চেষ্টা করুন';

  @override
  String reminderDefaultDelivery(String delivery) {
    return 'ডিফল্ট: $delivery';
  }

  @override
  String reminderActiveCount(String count) {
    return '$countটি সক্রিয়';
  }

  @override
  String reminderWeeklyOnDay(String day) {
    return 'প্রতি $day';
  }

  @override
  String statsViewingPartnerNamed(String name) {
    return '$name-এর পরিসংখ্যান দেখছেন';
  }

  @override
  String statsJamaatVersusAlone(String jamaat, String alone) {
    return '$jamaat বনাম $alone';
  }

  @override
  String routineAddToSlot(String slot) {
    return '$slot-এ যোগ করুন';
  }

  @override
  String get routineSelectItemToAdd =>
      'এই রুটিন স্লটে যোগ করার জন্য একটি আইটেম নির্বাচন করুন';

  @override
  String get routineAllCaughtUp => 'সব আইটেম যোগ করা হয়েছে!';

  @override
  String get routineAllItemsAlreadyInSlot =>
      'আপনার সব আইটেম ইতিমধ্যে এই স্লটে যোগ করা আছে।';

  @override
  String routineSessionProgress(String progress) {
    return 'সেশন: $progress';
  }

  @override
  String routineOverallProgress(String progress) {
    return 'সার্বিক: $progress';
  }

  @override
  String get arabicScriptUthmani => 'উসমানী পাঠ';

  @override
  String get arabicScriptIndoPak => 'ইন্দোপাক লিপি';

  @override
  String get arabicFontNooreHuda => 'সহজ বাংলা';

  @override
  String get arabicFontNotoNaskh => 'সহজ পাঠ';

  @override
  String get arabicFontAmiriQuran => 'কুরআনিক';

  @override
  String get arabicFontScheherazade => 'ক্লাসিক';

  @override
  String get replayOnboardingTitle => 'অ্যাপের পরিচিতি আবার দেখুন';

  @override
  String get replayOnboardingDesc =>
      'অ্যাপের শুরুর পরিচিতি ও সেটআপ আবার প্রথম থেকে দেখুন।';

  @override
  String get replayOnboardingConfirmTitle => 'অ্যাপের পরিচিতি আবার দেখবেন?';

  @override
  String get replayOnboardingConfirmBody =>
      'এতে আপনার আমলের হিসাব, সেটিংস বা অ্যাকাউন্ট মুছে যাবে না।\nশুধু শুরুর পরিচিতিটা আবার দেখানো হবে।';

  @override
  String get replayOnboardingConfirmAction => 'আবার দেখি';

  @override
  String get replayOnboardingError =>
      'পরিচিতি আবার চালু করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get onboardingExitConfirmTitle => 'পরিচিতি থেকে বের হবেন?';

  @override
  String get onboardingExitConfirmBody =>
      'এটি আপনাকে মূল অ্যাপে ফিরিয়ে নিয়ে যাবে।';

  @override
  String get onboardingExitConfirmAction => 'বের হন';

  @override
  String get onboardingExitConfirmCancel => 'চালিয়ে যান';

  @override
  String get splashAppTitle => 'ইসলামিক আমল ট্র্যাকার';

  @override
  String get splashTagline => 'আপনার দৈনন্দিন ইবাদতকে সমৃদ্ধ করুন';

  @override
  String get splashCreateAccount => 'অ্যাকাউন্ট তৈরি করুন';

  @override
  String get splashAlreadyHaveAccount => 'ইতিমধ্যে অ্যাকাউন্ট আছে?';

  @override
  String get splashSignIn => 'সাইন ইন';

  @override
  String get splashContinueOfflinePrompt => 'অফলাইন মোডে চালিয়ে যান';

  @override
  String get splashStartOffline => 'অফলাইনে শুরু করুন';

  @override
  String get reliabilityPromptTitle => 'নামাজের সময় ঠিক মিনিটে রাখুন';

  @override
  String get reliabilityPromptBody =>
      'ব্যাটারি বাঁচাতে আপনার ফোন অ্যাপ বন্ধ থাকলে উইজেট ও নামাজের রিমাইন্ডার দেরিতে আপডেট করতে পারে। নিচের সেটিংগুলো একবার চালু করলেই সব ঠিক সময়ে চলবে।';

  @override
  String get reliabilityPromptExactTitle => 'অ্যালার্ম ও রিমাইন্ডার';

  @override
  String get reliabilityPromptExactDesc =>
      'ওয়াক্ত শুরু হওয়ার সাথে সাথেই উইজেট বদলাবে।';

  @override
  String get reliabilityPromptBatteryTitle => 'ব্যাটারি সীমাবদ্ধতা বন্ধ';

  @override
  String get reliabilityPromptBatteryDesc =>
      'ফোন যেন অ্যাপকে ব্যাকগ্রাউন্ডে থামিয়ে না দেয়।';

  @override
  String get reliabilityPromptFullScreenTitle =>
      'লক-স্ক্রিনে ফুল-স্ক্রিন রিমাইন্ডার';

  @override
  String get reliabilityPromptFullScreenDesc =>
      'নামাজের রিমাইন্ডার লক-স্ক্রিনে পুরো স্ক্রিনে দেখাতে এই অনুমতি লাগে।';

  @override
  String get reliabilityPromptAutoStartTitle => 'অটো-স্টার্ট';

  @override
  String reliabilityPromptAutoStartDesc(String brand) {
    return '$brand ফোনে এই অ্যাপের জন্য অটো-স্টার্ট / ব্যাকগ্রাউন্ড অ্যাক্টিভিটিও চালু করুন।';
  }

  @override
  String get reliabilityPromptEnable => 'চালু করুন';

  @override
  String get reliabilityPromptAllow => 'অনুমতি দিন';

  @override
  String get reliabilityPromptOpen => 'খুলুন';

  @override
  String get reliabilityPromptDoneIt => 'করেছি';

  @override
  String get reliabilityPromptAllSet => 'সব ঠিক আছে';

  @override
  String get reliabilityPromptClose => 'বন্ধ করুন';

  @override
  String get reliabilityPromptLater => 'পরে';

  @override
  String get reliabilityPromptNeverAgain => 'আর দেখাবেন না';

  @override
  String get widgetReliabilityStatusTitle => 'ঠিক সময়ে আপডেট';

  @override
  String get widgetReliabilityStatusOk => 'চালু আছে — উইজেট ঠিক সময়ে বদলাবে।';

  @override
  String get widgetReliabilityStatusFix =>
      'সেটআপ বাকি — দেরিতে আপডেট ঠিক করতে চাপুন।';

  @override
  String get dhikrIntervalSettingsTitle => 'দরুদ ও ইস্তিগফার';

  @override
  String get dhikrIntervalSettingsSubtitle =>
      'ফজর থেকে ঘুমের সময় পর্যন্ত কিছুক্ষণ পর পর মনে করিয়ে দেবে';

  @override
  String get dhikrIntervalKindDurood => 'দরুদ';

  @override
  String get dhikrIntervalKindIstighfar => 'ইস্তিগফার';

  @override
  String get dhikrIntervalStatusOff => 'বন্ধ';

  @override
  String dhikrIntervalStatusOn(String interval, String time) {
    return '$interval পর পর, $time পর্যন্ত';
  }

  @override
  String get dhikrIntervalEvery => 'কত পর পর';

  @override
  String get dhikrIntervalCustom => 'নিজে ঠিক করুন';

  @override
  String get dhikrIntervalCustomTitle => 'কত মিনিট পর পর? (১৫–২৪০)';

  @override
  String get dhikrIntervalCustomInvalid =>
      '১৫ থেকে ২৪০-এর মধ্যে একটা সংখ্যা দিন';

  @override
  String get dhikrIntervalSave => 'সংরক্ষণ';

  @override
  String get dhikrIntervalCancel => 'বাতিল';

  @override
  String get dhikrIntervalUntil => 'কখন পর্যন্ত (ঘুমের সময়)';

  @override
  String get dhikrIntervalStartsAfterFajr =>
      'ফজরের ওয়াক্ত শুরুর পর থেকে চলবে। কোনো নামাজের ওয়াক্ত শুরুর ১০ মিনিটের মধ্যে আসবে না।';

  @override
  String get dhikrIntervalNoLocation =>
      'লোকেশন দেওয়া নেই, তাই ফজর সকাল ৫টা ধরা হচ্ছে।';

  @override
  String get dhikrIntervalSound => 'শব্দ';

  @override
  String get dhikrIntervalSoundAudio => 'শব্দসহ';

  @override
  String get dhikrIntervalSoundSilent => 'নিঃশব্দ';

  @override
  String get dhikrIntervalQuietSlots => 'যে সময় রিমাইন্ডার চান না';

  @override
  String get dhikrIntervalQuietSlotsHint =>
      'সর্বোচ্চ ৩টা, যেমন অফিস বা দুপুরের ঘুম।';

  @override
  String get dhikrIntervalAddQuietSlot => 'সময় যোগ করুন';

  @override
  String dhikrIntervalQuietSlotRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get dhikrIntervalQuietSlotStart => 'কখন থেকে';

  @override
  String get dhikrIntervalQuietSlotEnd => 'কখন পর্যন্ত';

  @override
  String get dhikrIntervalCountPerTap => '\"পড়েছি\" চাপলে কতবার যোগ হবে';

  @override
  String dhikrIntervalNext(String time) {
    return 'পরের রিমাইন্ডার: $time';
  }

  @override
  String dhikrIntervalNextTomorrow(String time) {
    return 'পরের রিমাইন্ডার: আগামীকাল $time';
  }

  @override
  String dhikrIntervalPausedToday(String names) {
    return '$names আজকের জন্য বন্ধ (\"আজ আর না\" চাপা হয়েছিল)।';
  }

  @override
  String get dhikrIntervalResumeToday => 'আজ আবার চালু করুন';

  @override
  String get dhikrIntervalPreview => 'দেখে নিন';

  @override
  String get dhikrIntervalPreviewFailed =>
      'দেখানো গেল না। নোটিফিকেশনের অনুমতি দেখুন।';

  @override
  String get dhikrIntervalNotifDuroodTitle => 'দরুদ শরিফ';

  @override
  String get dhikrIntervalNotifDuroodBody =>
      'একবার দরুদ পড়ে নিন: আল্লাহুম্মা সাল্লি আলা মুহাম্মাদ ﷺ';

  @override
  String get dhikrIntervalNotifIstighfarTitle => 'ইস্তিগফার';

  @override
  String get dhikrIntervalNotifIstighfarBody =>
      'আস্তাগফিরুল্লাহ। একটু সময় নিয়ে ক্ষমা চেয়ে নিন।';

  @override
  String get dhikrIntervalNotifBothTitle => 'দরুদ ও ইস্তিগফার';

  @override
  String get dhikrIntervalNotifBothBody => 'দরুদ আর ইস্তিগফার পড়ে নিন';

  @override
  String dhikrIntervalNotifDuroodDone(String count) {
    return 'দরুদ পড়েছি (+$count)';
  }

  @override
  String dhikrIntervalNotifIstighfarDone(String count) {
    return 'ইস্তিগফার পড়েছি (+$count)';
  }

  @override
  String get dhikrIntervalNotifNotToday => 'আজ না';

  @override
  String dhikrIntervalDayPlan(String reminders, String count, String total) {
    return 'দিনে $remindersটা রিমাইন্ডার × $count = $total বার';
  }

  @override
  String dhikrIntervalTodayTarget(String target) {
    return 'আজ $target বার';
  }

  @override
  String dhikrReminderCountNote(String done, String target) {
    return 'রিমাইন্ডার থেকে: $done/$target';
  }

  @override
  String dhikrIntervalNotifRecitedShort(String count) {
    return 'পড়েছি (+$count)';
  }

  @override
  String get dhikrIntervalNotifDuroodShort => 'দরুদ';

  @override
  String get dhikrIntervalNotifIstighfarShort => 'ইস্তিগফার';

  @override
  String dhikrIntervalNotifDuroodAdded(String count) {
    return 'দরুদ $count বার যোগ হলো';
  }

  @override
  String dhikrIntervalNotifIstighfarAdded(String count) {
    return 'ইস্তিগফার $count বার যোগ হলো';
  }

  @override
  String get dhikrIntervalChannelSilent => 'দরুদ ও ইস্তিগফার (নিঃশব্দ)';

  @override
  String get dhikrIntervalChannelDurood => 'দরুদের রিমাইন্ডার';

  @override
  String get dhikrIntervalChannelIstighfar => 'ইস্তিগফারের রিমাইন্ডার';

  @override
  String get dhikrIntervalChannelDescription =>
      'দিনের বেলা দরুদ ও ইস্তিগফারের রিমাইন্ডার';

  @override
  String get dhikrIntervalCountInvalid =>
      '১ থেকে ১০০০-এর মধ্যে একটা সংখ্যা দিন';

  @override
  String get dhikrIntervalFullScreen => 'লক স্ক্রিনে পুরো স্ক্রিনে দেখাও';

  @override
  String get dhikrIntervalFullScreenDesc =>
      'ফোন লক থাকলে পুরো স্ক্রিন জুড়ে আসবে। ফোন ব্যবহারের সময় উপরে ব্যানার হিসেবে আসবে।';

  @override
  String get dhikrIntervalNotifClose => 'বন্ধ করুন';

  @override
  String get dhikrIntervalPreviewBoth => 'দুটো একসাথে দেখুন (১ মিনিট পরে)';

  @override
  String get dhikrIntervalPreviewBothScheduled =>
      '১ মিনিট পরে আসবে। পুরো স্ক্রিন দেখতে এখন ফোন লক করে রাখুন।';

  @override
  String get signOutPendingChanges => 'কিছু পরিবর্তন এখনো সিঙ্ক হয়নি।';

  @override
  String get signOutCouldNotFinish =>
      'সাইন আউট শেষ করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get signOutSyncNow => 'এখনই সিঙ্ক করুন';

  @override
  String get signOutUnsyncableTitle =>
      'কিছু পরিবর্তন ক্লাউডে সেভ করা যাচ্ছে না';

  @override
  String signOutUnsyncableBody(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countStringটি পরিবর্তন',
      one: '১টি পরিবর্তন',
    );
    return 'সার্ভার বারবার $_temp0 ফিরিয়ে দিচ্ছে, তাই এগুলো ক্লাউডে সেভ করা যাচ্ছে না। সাইন আউট করলে এগুলো এই ফোন থেকেও মুছে যাবে।';
  }

  @override
  String get signOutUnsyncableCancel => 'বাতিল';

  @override
  String get signOutUnsyncableConfirm => 'তবুও সাইন আউট করুন';

  @override
  String get myDay => 'আমার দিন';

  @override
  String get myDaySubtitle => 'নামাজের সময় ধরে পুরো দিন সাজান।';

  @override
  String get plannerTimeline => 'সময়সূচি';

  @override
  String get plannerNowRunning => 'এখনকার রুটিন';

  @override
  String plannerTasksLeft(String count) {
    return '$countটি কাজ বাকি';
  }

  @override
  String get plannerTasksDone => 'এই রুটিনের সব কাজ শেষ';

  @override
  String plannerLeft(String duration) {
    return '$duration বাকি';
  }

  @override
  String plannerDurationHm(String hours, String minutes) {
    return '$hours ঘণ্টা $minutes মিনিট';
  }

  @override
  String plannerDurationH(String hours) {
    return '$hours ঘণ্টা';
  }

  @override
  String plannerDurationM(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String get plannerNoLocation =>
      'নামাজের লোকেশন দেওয়া নেই, তাই এখানে নামাজের সময় আনুমানিক। নামাজ পাতায় লোকেশন দিন।';

  @override
  String get plannerEmptyTitle => 'এখনো কোনো ব্লক নেই';

  @override
  String get plannerEmptyBody =>
      'পড়াশোনা, কাজ, ব্যায়াম, ঘুম, দিনে যা যা আছে, সময়ের ব্লক হিসেবে যোগ করুন। নামাজের সাথে বেঁধে দিলে ব্লক প্রতিদিন নামাজের সময়ের সাথে সরে যাবে।';

  @override
  String get plannerAddBlock => 'ব্লক যোগ করুন';

  @override
  String get plannerEditBlock => 'ব্লক বদলান';

  @override
  String get plannerBlockTitle => 'নাম';

  @override
  String get plannerBlockTitleHint => 'যেমন: গণিত';

  @override
  String get plannerBlockTitleRequired => 'নাম লিখুন';

  @override
  String get plannerNote => 'নোট (ঐচ্ছিক)';

  @override
  String get plannerCategory => 'বিভাগ';

  @override
  String get plannerNewCategory => 'নতুন বিভাগ';

  @override
  String get plannerEditCategory => 'বিভাগ বদলান';

  @override
  String get plannerCategoryName => 'বিভাগের নাম';

  @override
  String get plannerCategoryIcon => 'আইকন';

  @override
  String get plannerCategoryColor => 'রঙ';

  @override
  String get plannerRemoveCategory => 'বিভাগ সরান';

  @override
  String get plannerRemoveCategoryBody =>
      'তালিকা থেকে সরে যাবে। যে ব্লকে এটা আছে, সেগুলোতে থেকে যাবে।';

  @override
  String get plannerStart => 'শুরু';

  @override
  String get plannerEnd => 'শেষ';

  @override
  String get plannerFixedTime => 'নির্দিষ্ট সময়';

  @override
  String get plannerWithPrayer => 'নামাজের সাথে';

  @override
  String plannerOffsetAfter(String prayer, String minutes) {
    return '$prayer-এর $minutes মিনিট পরে';
  }

  @override
  String plannerOffsetBefore(String prayer, String minutes) {
    return '$prayer-এর $minutes মিনিট আগে';
  }

  @override
  String plannerOffsetAt(String prayer) {
    return '$prayer-এর সময়';
  }

  @override
  String get plannerRepeat => 'কবে';

  @override
  String get plannerEveryDay => 'প্রতিদিন';

  @override
  String get plannerExceptFriday => 'শুক্রবার বাদে';

  @override
  String get plannerPickDays => 'দিন বাছাই';

  @override
  String get plannerOnce => 'একবার';

  @override
  String get plannerWeekdaysShort => 'সোম,মঙ্গল,বুধ,বৃহঃ,শুক্র,শনি,রবি';

  @override
  String get plannerPickAtLeastOneDay => 'অন্তত একটা দিন বাছাই করুন';

  @override
  String plannerPreview(String day, String range) {
    return '$day: $range';
  }

  @override
  String get plannerNextDay => 'পরের দিন';

  @override
  String plannerOverlapWarning(String prayers) {
    return 'এই সময়ের মধ্যে $prayers পড়েছে।';
  }

  @override
  String get plannerDeleteTitle => 'ব্লক মুছবেন?';

  @override
  String get plannerDeleteBody => 'আগের দিনগুলোর চিহ্ন থেকে যাবে।';

  @override
  String get plannerStatusDone => 'হয়েছে';

  @override
  String get plannerStatusPartial => 'আংশিক';

  @override
  String get plannerStatusSkipped => 'বাদ পড়েছে';

  @override
  String get plannerStatusClear => 'চিহ্ন মুছুন';

  @override
  String get plannerFromLastNight => 'গত রাত থেকে';

  @override
  String plannerRoutineAmal(String items) {
    return 'রুটিনের আমল: $items';
  }

  @override
  String get plannerCatIbadah => 'ইবাদত';

  @override
  String get plannerCatStudy => 'পড়াশোনা';

  @override
  String get plannerCatSkill => 'দক্ষতা শেখা';

  @override
  String get plannerCatWork => 'কাজ';

  @override
  String get plannerCatHealth => 'স্বাস্থ্য';

  @override
  String get plannerCatFamily => 'পরিবার';

  @override
  String get plannerCatRest => 'বিশ্রাম';

  @override
  String get plannerCatSleep => 'ঘুম';

  @override
  String plannerNowAt(String time) {
    return 'এখন · $time';
  }

  @override
  String get plannerTemplates => 'টেমপ্লেট';

  @override
  String get plannerUseTemplate => 'টেমপ্লেট থেকে শুরু';

  @override
  String get plannerTemplatePickTitle => 'একটা টেমপ্লেট বেছে নিন';

  @override
  String get plannerTemplatePickBody =>
      'পরে প্রতিটা ব্লক নিজের মতো বদলাতে পারবেন।';

  @override
  String plannerTemplateBlockCount(String count) {
    return '$countটা ব্লক';
  }

  @override
  String get plannerTemplateReviewBody =>
      'যেগুলো লাগবে না সেগুলোর টিক তুলে দিন। আগের ব্লকগুলো যেমন আছে তেমনই থাকবে।';

  @override
  String get plannerTemplateAlreadyAdded => 'আগে থেকেই আছে';

  @override
  String plannerTemplateAdd(String count) {
    return '$countটা ব্লক যোগ করুন';
  }

  @override
  String plannerTemplateAdded(String count) {
    return '$countটা ব্লক যোগ হয়েছে';
  }

  @override
  String get plannerNextBlock => 'পরের রুটিন';

  @override
  String plannerStartsIn(String duration) {
    return '$duration পরে';
  }

  @override
  String plannerThenAt(String title, String time) {
    return 'এরপর $title, $time';
  }

  @override
  String get plannerReminder => 'রিমাইন্ডার';

  @override
  String get plannerReminderAdd => 'রিমাইন্ডার দিন';

  @override
  String get plannerReminderSaveAndAdd => 'সেভ করে রিমাইন্ডার দিন';

  @override
  String get plannerReminderAtStart => 'ব্লক শুরুর সময়ে';

  @override
  String plannerReminderBefore(String minutes) {
    return 'শুরুর $minutes মিনিট আগে';
  }

  @override
  String plannerReminderAfter(String minutes) {
    return 'শুরুর $minutes মিনিট পরে';
  }

  @override
  String get plannerReminderOwnTime => 'নিজের ঠিক করা সময়ে';

  @override
  String get plannerReminderOff => 'বন্ধ আছে';

  @override
  String get plannerReminderEdit => 'রিমাইন্ডার বদলান';

  @override
  String get plannerReminderRemove => 'রিমাইন্ডার সরান';

  @override
  String get plannerReminderFollows =>
      'ব্লকের সময় বদলালে রিমাইন্ডারও সাথে সরে যাবে।';

  @override
  String get plannerReminderDailyNote =>
      'নামাজের সাথে বাঁধা রিমাইন্ডার প্রতিদিন বাজে।';

  @override
  String get plannerReminderNoOnce =>
      'একবারের ব্লকে রিমাইন্ডার দেওয়া যায় না।';

  @override
  String amalSunDone(String done, String total) {
    return '$done/$total আমল হয়েছে';
  }

  @override
  String get amalSunAll => 'সব আমল';

  @override
  String get amalSunAnytime => 'যেকোনো সময়';

  @override
  String get amalSunNow => 'এখন';

  @override
  String amalSunDotSemantics(String prayer, String done, String total) {
    return '$prayer: $done/$total আমল হয়েছে';
  }

  @override
  String get amalWhenLabel => 'কখন করবেন';

  @override
  String get routineNewTime => 'নতুন সময়';

  @override
  String get routineNewTimeTitle => 'নতুন সময় যোগ করুন';

  @override
  String get routineNewTimeBody =>
      'তৈরি সময় থেকে বাছুন, অথবা নিজের মতো বানান।';

  @override
  String get routineBuiltinTimes => 'তৈরি সময়';

  @override
  String get routineBuiltinTimesHint =>
      'টিক দেওয়াগুলো এখন রুটিনে আছে। চাপলে যোগ হয় বা সরে যায়।';

  @override
  String get routineMakeOwnTime => 'নিজের সময় বানান';

  @override
  String get routineFromTemplate => 'পুরো দিনের টেমপ্লেট থেকে শুরু করুন';

  @override
  String get routineTimeHasItems =>
      'এই সময়ে জিনিস আছে, তাই এটা রুটিনে থাকবে। সরাতে আগে জিনিসগুলো সরান।';

  @override
  String get routineBadgeBuiltin => 'তৈরি সময়';

  @override
  String get routineTimeMenu => 'সময়ের অপশন';

  @override
  String get routineRemoveTime => 'রুটিন থেকে সময়টা সরান';

  @override
  String get routineTimeEmpty => 'এখনো কিছু নেই। নিচের বোতাম চেপে যোগ করুন।';

  @override
  String routineTimeRunning(String range) {
    return '$range · এখন চলছে';
  }

  @override
  String get routineOtherDayNote =>
      'অন্য দিন শুধু দেখা যায়; টিক আর গণনা আজকের জন্য।';

  @override
  String get showcaseRoutineNewTimeTitle => 'নতুন সময়';

  @override
  String get showcaseRoutineNewTimeDesc =>
      'তৈরি সময় (যেমন ফজরের পর) রুটিনে রাখুন, অথবা পড়াশোনা বা কাজের মতো নিজের সময় বানান।';

  @override
  String get routineEditTime => 'সময় বদলান';

  @override
  String routineEditTimeTitle(String name) {
    return '$name: সময় বদলান';
  }

  @override
  String get routineResetTime => 'আগের মতো করুন';

  @override
  String routineDeleteTimeItemsMove(String count) {
    return 'এই সময়ে $countটা জিনিস আছে। সময়টা মুছলে সেগুলো মুছবে না: \"যেকোনো সময়\"-এ চলে যাবে, আর অন্য কোনো সময়েও থাকলে সেখানে থেকে যাবে।';
  }

  @override
  String routineTimeChangedWindow(String window) {
    return '$window · বদলানো';
  }

  @override
  String get routineBadgeOwn => 'নিজের সময়';

  @override
  String get routineTimeReminder => 'রিমাইন্ডার';

  @override
  String get routineTimeReminderOn => 'রিমাইন্ডার চালু আছে';

  @override
  String routineNudgeStartTitle(String time, String minutes) {
    return '$minutes মিনিট পরে: $time';
  }

  @override
  String routineNudgeEndTitle(String time, String minutes) {
    return '$time শেষ হতে $minutes মিনিট';
  }

  @override
  String routineNudgeMore(String count) {
    return 'আরও $countটা';
  }

  @override
  String routineNudgeEmptyStart(String time) {
    return '$time শুরু হচ্ছে';
  }

  @override
  String get routineNudgeSnooze => '১০ মিনিট পরে';

  @override
  String get routineNudgeSkip => 'আজ বাদ';

  @override
  String get routineNudgeCardTitle => 'রুটিনের রিমাইন্ডার চালু করবেন?';

  @override
  String get routineNudgeCardBody =>
      'প্রতিটা সময় শুরুর ১০ মিনিট আগে জানিয়ে দেবে কী করার আছে, আর কাজ বাকি থাকলে শেষ হওয়ার ১০ মিনিট আগে আরেকবার। সব হয়ে গেলে চুপ থাকবে। আলাদা করে কিছু বসাতে হবে না।';

  @override
  String get routineNudgeTurnOn => 'চালু করুন';

  @override
  String get routineNudgeNotNow => 'এখন না';

  @override
  String get routineNudgeOnLabel => 'রুটিনের স্বয়ংক্রিয় রিমাইন্ডার';

  @override
  String get routineNudgeOnHint => 'প্রতিটা সময় শুরুর ও শেষের ১০ মিনিট আগে';

  @override
  String get routineNudgeTimeOff =>
      'এই সময়ের স্বয়ংক্রিয় রিমাইন্ডার বন্ধ করুন';

  @override
  String get routineNudgeTimeOn =>
      'এই সময়ের স্বয়ংক্রিয় রিমাইন্ডার চালু করুন';

  @override
  String get showcaseRoutineNudgeTitle => 'রুটিনের রিমাইন্ডার';

  @override
  String get showcaseRoutineNudgeDesc =>
      'চালু করলে প্রতিটা সময় শুরুর ও শেষের ১০ মিনিট আগে মৃদু নোটিফিকেশন আসবে, বাকি কাজের নামসহ। আলাদা করে কিছু বসাতে হবে না।';

  @override
  String get goalsTabToday => 'আজ';

  @override
  String get goalsTabGoals => 'লক্ষ্য';

  @override
  String get goalsNewGoal => 'নতুন লক্ষ্য';

  @override
  String get goalsEdit => 'লক্ষ্য বদলান';

  @override
  String get goalsNewTask => 'নতুন কাজ';

  @override
  String get goalsTemplates => 'তৈরি লক্ষ্য';

  @override
  String get goalsTemplateSheetTitle => 'তৈরি লক্ষ্য থেকে শুরু করুন';

  @override
  String get goalsTemplateHint =>
      'এগুলো শুধু পরামর্শ: সেভ করার আগে যেকোনো কিছু বদলাতে বা বাদ দিতে পারবেন।';

  @override
  String goalsTemplateSteps(String count) {
    return '$countটা ধাপ';
  }

  @override
  String goalsTemplateDays(String count) {
    return '$count দিন';
  }

  @override
  String get goalsEmptyTitle => 'এখনো কোনো লক্ষ্য নেই';

  @override
  String get goalsEmptyBody =>
      'একটা লক্ষ্য যোগ করুন, যেমন কোনো দক্ষতা শেখা বা কুরআন খতম। ধাপে ভাগ করুন, আর কাজগুলো দিন ও রুটিনের সময়ের সাথে জুড়ে দিন।';

  @override
  String get goalsSectionActive => 'লক্ষ্য';

  @override
  String get goalsSectionUpcoming => 'সামনের কাজ';

  @override
  String get goalsSectionNoDate => 'অন্য কাজ';

  @override
  String goalsSectionReached(String count) {
    return 'পূরণ হয়েছে ($count)';
  }

  @override
  String get goalsTodayTasks => 'আজকের কাজ';

  @override
  String get goalsDayTasks => 'এই দিনের কাজ';

  @override
  String get goalsOverdueTasks => 'আগের দিনের বাকি কাজ';

  @override
  String get goalsMoveToToday => 'আজকে আনুন';

  @override
  String get goalsTitleLabel => 'লক্ষ্য';

  @override
  String get goalsTitleHint => 'যেমন: কুরআন খতম';

  @override
  String get goalsTitleRequired => 'লক্ষ্যটা লিখুন';

  @override
  String get goalsNoCategory => 'কোনোটা না';

  @override
  String get goalsTargetDate => 'শেষ তারিখ';

  @override
  String get goalsNoDate => 'তারিখ নেই';

  @override
  String get goalsPickDate => 'তারিখ বাছুন';

  @override
  String get goalsMilestones => 'ধাপ (ঐচ্ছিক)';

  @override
  String get goalsMilestonesTitle => 'ধাপ';

  @override
  String goalsMilestoneHint(String number) {
    return 'ধাপ $number';
  }

  @override
  String get goalsAddMilestone => 'ধাপ যোগ করুন';

  @override
  String get goalsRemoveStep => 'ধাপটা সরান';

  @override
  String goalsStepTaskCount(String count) {
    return '$countটা কাজ';
  }

  @override
  String goalsStepsProgress(String done, String total) {
    return '$done/$total ধাপ';
  }

  @override
  String goalsTasksProgress(String done, String total) {
    return '$done/$total কাজ';
  }

  @override
  String goalsDaysLeft(String count) {
    return 'আর $count দিন';
  }

  @override
  String get goalsDueToday => 'আজ শেষ দিন';

  @override
  String goalsDaysLate(String count) {
    return '$count দিন পেরিয়ে গেছে';
  }

  @override
  String goalsNextTask(String title) {
    return 'পরের কাজ: $title';
  }

  @override
  String get goalsTasks => 'কাজ';

  @override
  String get goalsNoTasksYet => 'এখনো কোনো কাজ নেই';

  @override
  String goalsDoneTasks(String count) {
    return 'সম্পন্ন ($count)';
  }

  @override
  String get goalsMarkReached => 'পূরণ হয়েছে';

  @override
  String get goalsReopen => 'আবার চালু করুন';

  @override
  String get goalsDeleteTitle => 'লক্ষ্যটা মুছবেন?';

  @override
  String get goalsDeleteBodyNoTasks => 'এর ধাপগুলোও মুছে যাবে।';

  @override
  String goalsDeleteBody(String count) {
    return 'এর ধাপগুলোও মুছে যাবে। এর $countটা কাজের কী হবে?';
  }

  @override
  String get goalsDeleteWithTasks => 'এগুলোও মুছুন';

  @override
  String get goalsDeleteKeepTasks => 'কাজগুলো রাখুন';

  @override
  String get taskEdit => 'কাজ বদলান';

  @override
  String get taskTitleLabel => 'কাজ';

  @override
  String get taskTitleHint => 'যেমন: অধ্যায় ৩-এর অনুশীলনী';

  @override
  String get taskTitleRequired => 'কাজটা লিখুন';

  @override
  String get taskDay => 'দিন';

  @override
  String get taskToday => 'আজ';

  @override
  String get taskTomorrow => 'কাল';

  @override
  String get taskTime => 'রুটিনের সময়';

  @override
  String get taskAnyTime => 'যেকোনো সময়';

  @override
  String get taskGoal => 'লক্ষ্য';

  @override
  String get taskNoGoal => 'লক্ষ্য ছাড়া';

  @override
  String get taskMilestone => 'ধাপ';

  @override
  String get taskNoMilestone => 'ধাপ ছাড়া';

  @override
  String get taskEstimate => 'কতক্ষণ লাগবে';

  @override
  String get taskNoEstimate => 'ঠিক নেই';

  @override
  String get taskDeleteTitle => 'কাজটা মুছবেন?';

  @override
  String get weeklyReviewNotificationTitle => 'সাপ্তাহিক হিসাবের সময়';

  @override
  String get weeklyReviewNotificationBody =>
      'এই সপ্তাহের কাজ আর লক্ষ্যগুলো একবার দেখে নিন, তারপর পরের সপ্তাহ সাজান।';

  @override
  String get weeklyReviewButton => 'সাপ্তাহিক হিসাব';

  @override
  String get weeklyReviewCardTitle => 'এই সপ্তাহের হিসাব';

  @override
  String get weeklyReviewCardBody =>
      'কয়েক মিনিট: সপ্তাহটা কেমন গেল দেখুন, বাকি কাজ সরিয়ে নিন, পরের সপ্তাহের ফোকাস বাছুন।';

  @override
  String get weeklyReviewStart => 'শুরু করুন';

  @override
  String get weeklyReviewNotThisWeek => 'এই সপ্তাহে না';

  @override
  String weeklyReviewWeekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get weeklyReviewStepSummary => 'হিসাব';

  @override
  String get weeklyReviewStepLeftover => 'বাকি কাজ';

  @override
  String get weeklyReviewStepFocus => 'ফোকাস';

  @override
  String get weeklyReviewStepNotes => 'নোট';

  @override
  String weeklyReviewStepOf(String step, String total) {
    return 'ধাপ $step/$total';
  }

  @override
  String get weeklyReviewNext => 'পরের ধাপ';

  @override
  String get weeklyReviewBack => 'আগের ধাপ';

  @override
  String get weeklyReviewFinish => 'শেষ করুন';

  @override
  String get weeklyReviewSaved => 'হিসাব সংরক্ষিত হয়েছে';

  @override
  String get weeklyReviewTasksDone => 'শেষ হওয়া কাজ';

  @override
  String weeklyReviewTasksPlanned(String count) {
    return 'এই সপ্তাহের জন্য ছিল $countটি';
  }

  @override
  String get weeklyReviewLeftoverCount => 'বাকি';

  @override
  String get weeklyReviewGoalsReached => 'পূরণ হওয়া লক্ষ্য';

  @override
  String get weeklyReviewBlocks => 'আমার দিন';

  @override
  String weeklyReviewBlocksValue(String done, String partial, String skipped) {
    return '$doneটি হয়েছে · $partialটি আংশিক · $skippedটি বাদ';
  }

  @override
  String get weeklyReviewGoalsTitle => 'লক্ষ্য';

  @override
  String weeklyReviewGoalDoneThisWeek(String count) {
    return 'এই সপ্তাহে +$count';
  }

  @override
  String get weeklyReviewGoalReached => 'এই সপ্তাহে পূরণ হয়েছে';

  @override
  String get weeklyReviewGoalDueSoon => 'শেষ তারিখ কাছে';

  @override
  String get weeklyReviewGoalLate => 'তারিখ পার হয়েছে';

  @override
  String get weeklyReviewEmptyWeek =>
      'এই সপ্তাহে কোনো কাজ পরিকল্পনা বা শেষ হয়নি। সমস্যা নেই, পরের সপ্তাহ নতুন শুরু।';

  @override
  String get weeklyReviewLeftoverHint =>
      'প্রতিটি কাজের জন্য বেছে নিন। যেটা বদলাবেন না, সেটা যেমন আছে তেমনই থাকবে।';

  @override
  String get weeklyReviewLeftoverEmpty => 'কোনো কাজ বাকি নেই। মাশাআল্লাহ!';

  @override
  String get weeklyReviewKeep => 'যেমন আছে';

  @override
  String get weeklyReviewNoDate => 'তারিখ ছাড়া';

  @override
  String get weeklyReviewDrop => 'বাদ দিন';

  @override
  String get weeklyReviewMoveTo => 'সরিয়ে নিন';

  @override
  String weeklyReviewAllTo(String day) {
    return 'সব $day-এ নিন';
  }

  @override
  String get weeklyReviewAllKeep => 'সব যেমন আছে';

  @override
  String weeklyReviewFocusHint(String max) {
    return 'পরের সপ্তাহে যে লক্ষ্যগুলো আগে রাখবেন, এমন $maxটি পর্যন্ত বাছুন। ঐচ্ছিক।';
  }

  @override
  String weeklyReviewFocusCount(String count, String max) {
    return '$maxটির মধ্যে $countটি বাছা হয়েছে';
  }

  @override
  String get weeklyReviewFocusEmpty =>
      'কোনো চলমান লক্ষ্য নেই। লক্ষ্য ট্যাব থেকে যেকোনো সময় নতুন লক্ষ্য যোগ করতে পারেন।';

  @override
  String get weeklyReviewWentWell => 'কী ভালো হলো?';

  @override
  String get weeklyReviewToChange => 'কী বদলাব?';

  @override
  String get weeklyReviewNotesHint => 'দুটোই ঐচ্ছিক।';

  @override
  String get weeklyReviewFocusSection => 'এই সপ্তাহের ফোকাস';

  @override
  String get weeklyReviewStatusDone => 'সম্পন্ন';

  @override
  String get weeklyReviewStatusSkipped => 'এই সপ্তাহে বাদ';

  @override
  String get weeklyReviewStatusOpen => 'এখনো হয়নি';

  @override
  String get weeklyReviewEdit => 'দেখুন বা বদলান';

  @override
  String get weeklyReviewPast => 'আগের হিসাব';

  @override
  String get weeklyReviewSettingsTitle => 'সেটিং';

  @override
  String get weeklyReviewSettingDay => 'হিসাবের দিন';

  @override
  String get weeklyReviewSettingDayHint => 'সপ্তাহ এই দিনে শেষ হয়।';

  @override
  String get weeklyReviewSettingNotify => 'হিসাবের দিনে মনে করিয়ে দিন';

  @override
  String get weeklyReviewSettingTime => 'মনে করানোর সময়';

  @override
  String get weeklyReviewDelete => 'হিসাব মুছুন';

  @override
  String get weeklyReviewDeleteConfirm =>
      'এই হিসাবটি মুছবেন? কাজ আর লক্ষ্য যেমন আছে তেমনই থাকবে।';

  @override
  String get weeklyReviewSkipStep => 'বাদ দিন';

  @override
  String get focusTitle => 'ফোকাস';

  @override
  String get focusPhaseWork => 'কাজের সময়';

  @override
  String get focusPhaseShortBreak => 'ছোট বিরতি';

  @override
  String get focusPhaseLongBreak => 'লম্বা বিরতি';

  @override
  String get focusPaused => 'থেমে আছে';

  @override
  String get focusFinishedNotice => 'ফোকাস শেষ। অ্যাপ খুললে হিসাবে যোগ হবে।';

  @override
  String get focusPause => 'থামান';

  @override
  String get focusResume => 'আবার চালু';

  @override
  String get focusStop => 'শেষ করুন';

  @override
  String get focusStart => 'শুরু করুন';

  @override
  String get focusStartFocus => 'ফোকাস শুরু';

  @override
  String get focusModeLabel => 'কীভাবে';

  @override
  String get focusModePomodoro => 'পোমোডোরো';

  @override
  String get focusModeCountdown => 'নির্দিষ্ট সময়';

  @override
  String get focusModeStopwatch => 'স্টপওয়াচ';

  @override
  String get focusModeBlock => 'রুটিনের সময় শেষ পর্যন্ত';

  @override
  String get focusLength => 'কতক্ষণ';

  @override
  String get focusCustom => 'নিজে ঠিক করুন';

  @override
  String get focusWorkLength => 'কাজ (মিনিট)';

  @override
  String get focusShortBreakLength => 'ছোট বিরতি (মিনিট)';

  @override
  String get focusLongBreakLength => 'লম্বা বিরতি (মিনিট)';

  @override
  String get focusLongBreakEvery => 'কত রাউন্ড পর লম্বা বিরতি';

  @override
  String get focusRounds => 'মোট রাউন্ড';

  @override
  String focusBlockUntil(String time) {
    return '$time পর্যন্ত';
  }

  @override
  String get focusStopwatchHint => 'আপনি শেষ না করা পর্যন্ত সময় গুনবে।';

  @override
  String get focusNoLink => 'নির্দিষ্ট কিছু না';

  @override
  String get focusCategory => 'বিভাগ';

  @override
  String get focusRunning => 'ফোকাস চলছে';

  @override
  String get focusNoneRunning => 'কোনো ফোকাস চলছে না।';

  @override
  String get focusDiscard => 'বাদ দিন';

  @override
  String get focusDiscardConfirm =>
      'এই সেশন বাদ দেবেন? সময়টা হিসাবে যোগ হবে না।';

  @override
  String get focusStopConfirm => 'সেশন শেষ করে হিসাবে রাখবেন?';

  @override
  String focusSaved(String time) {
    return '$time ফোকাস হিসাবে যোগ হয়েছে';
  }

  @override
  String get focusTooShort => 'এক মিনিটের কম, তাই রাখা হয়নি।';

  @override
  String focusToday(String time) {
    return 'আজ: $time';
  }

  @override
  String get focusLog => 'ফোকাসের হিসাব';

  @override
  String get focusAddManual => 'হাতে সময় যোগ';

  @override
  String get focusManualTitle => 'ফোকাসের সময় লিখুন';

  @override
  String get focusEditManual => 'ফোকাসের সময় বদলান';

  @override
  String get focusManualHint =>
      'টাইমার চালাতে ভুলে গেছেন? এখানে লিখুন। শেষ ৭ দিনের হিসাব বদলানো যায়।';

  @override
  String get focusDay => 'দিন';

  @override
  String get focusHours => 'ঘণ্টা';

  @override
  String get focusMinutesField => 'মিনিট';

  @override
  String get focusNote => 'নোট (ঐচ্ছিক)';

  @override
  String get focusSave => 'সংরক্ষণ করুন';

  @override
  String get focusDurationRequired => 'শূন্যের বেশি সময় লিখুন।';

  @override
  String get focusLogEmpty => 'শেষ ৭ দিনে এখনো কোনো ফোকাস নেই।';

  @override
  String get focusDeleteConfirm => 'এই হিসাবটি মুছবেন?';

  @override
  String get focusSourceManual => 'হাতে লেখা';

  @override
  String get focusAlreadyRunning =>
      'একটা ফোকাস চলছে। নতুনটা শুরু করলে আগেরটা শেষ হয়ে হিসাবে যোগ হবে।';

  @override
  String get focusGoal => 'লক্ষ্য';

  @override
  String get focusNoGoal => 'লক্ষ্য ছাড়া';

  @override
  String focusRoundOf(String round, String total) {
    return 'রাউন্ড $round/$total';
  }

  @override
  String get focusElapsed => 'ফোকাস হয়েছে';

  @override
  String get focusRemaining => 'বাকি';

  @override
  String get timeTab => 'সময়';

  @override
  String get timePeriodDay => 'দিন';

  @override
  String get timePeriodWeek => 'সপ্তাহ';

  @override
  String get timePeriodMonth => 'মাস';

  @override
  String get timeFocused => 'ফোকাস';

  @override
  String timePlannedValue(String time) {
    return 'পরিকল্পনা $time';
  }

  @override
  String timeTargetValue(String time) {
    return 'লক্ষ্য $time';
  }

  @override
  String get timeStreak => 'ফোকাসের ধারা';

  @override
  String timeStreakDays(String count) {
    return '$count দিন';
  }

  @override
  String timeBestHour(String time) {
    return 'সবচেয়ে বেশি $time-এর দিকে';
  }

  @override
  String get timeRoutineScore => 'রুটিন ও সময়';

  @override
  String get timeRoutineScoreHint =>
      'নিজের ব্লক শেষ আর পরিকল্পনার কতটা সময় হলো';

  @override
  String get timeRoutineScoreNone => 'এই দিনের কোনো পরিকল্পনা নেই';

  @override
  String get timeByCategory => 'বিভাগ ধরে';

  @override
  String get timeTargets => 'দৈনিক লক্ষ্য';

  @override
  String get timeTargetsHint =>
      'ঐচ্ছিক: প্রতিদিন কোন বিভাগে কতক্ষণ দিতে চান। না চাইলে শূন্য রাখুন।';

  @override
  String get timeNoTarget => 'নেই';

  @override
  String get timeEmptyTitle => 'এখনো কোনো সময় নেই';

  @override
  String get timeEmptyBody =>
      'ফোকাস শুরু করুন বা সময় লিখুন, এখানে বিভাগ ধরে দেখাবে।';

  @override
  String get timeMonthNoPlan =>
      'মাসে শুধু ফোকাসের সময় দেখায়; পরিকল্পনা আর লক্ষ্য দিন ও সপ্তাহে।';

  @override
  String reflectionFocusLine(String time) {
    return 'এই দিনের ফোকাস: $time';
  }

  @override
  String reflectionFocusOfPlan(String time, String plan, String percent) {
    return 'ফোকাস: পরিকল্পনার $plan-এর মধ্যে $time ($percent%)';
  }

  @override
  String get screenTimeTitle => 'ফোনে সময়';

  @override
  String get screenTimeAskTitle => 'ফোনে কত সময় যায় দেখতে চান?';

  @override
  String get screenTimeAskBody =>
      'Android-এর ব্যবহারের তথ্য (Usage access) দিলে অ্যাপ দেখাতে পারবে সময় নষ্টের অ্যাপে কত গেল, পড়াশোনা/কাজের ব্লক আর নামাজের ওয়াক্তে ফোন-এ কত গেল, আর কতবার ফোন খোলা হলো। শুধু পড়া হবে, এই ফোনেই থাকবে, কখনো sync বা শেয়ার হবে না।';

  @override
  String get screenTimeAllow => 'সেটিংসে চালু করুন';

  @override
  String get screenTimeNotNeeded => 'দরকার নেই';

  @override
  String get screenTimeShowCard => 'ফোনে সময় দেখুন';

  @override
  String get screenTimeWaste => 'সময় নষ্টের অ্যাপ';

  @override
  String screenTimeMostly(String app) {
    return 'বেশি $app';
  }

  @override
  String get screenTimeUnlocks => 'ফোন খোলা';

  @override
  String screenTimeTotal(String time) {
    return 'মোট $time';
  }

  @override
  String get screenTimeInBlocks => 'পড়াশোনা/কাজের ব্লকে';

  @override
  String get screenTimeInPrayer => 'নামাজের ওয়াক্তে';

  @override
  String get screenTimeChangeKind => 'ধরন বদলান';

  @override
  String get screenTimeKindWork => 'কাজের';

  @override
  String get screenTimeKindNeutral => 'সাধারণ';

  @override
  String get screenTimeKindWaste => 'সময় নষ্টের';

  @override
  String get screenTimeShowAll => 'সব অ্যাপ দেখুন';

  @override
  String get screenTimeShowLess => 'কম দেখুন';

  @override
  String get screenTimePrivacy => 'এই হিসাব শুধু এই ফোনেই থাকে।';

  @override
  String screenTimeLineWaste(String time) {
    return 'সময় নষ্টের অ্যাপে $time';
  }

  @override
  String screenTimeLineWasteMostly(String time, String app) {
    return 'সময় নষ্টের অ্যাপে $time, বেশি $app';
  }

  @override
  String screenTimeLineBlocks(String time) {
    return 'পড়াশোনা/কাজের ব্লকে $time';
  }

  @override
  String get salahLockTitle => 'সালাত লক';

  @override
  String get salahLockSubtitle => 'নামাজের সময় সময়-নষ্টের অ্যাপ লক';

  @override
  String get salahLockIntro =>
      'আপনার বাছাই করা প্রতিটি নামাজের সময়ে কিছুক্ষণ বাছাই করা অ্যাপগুলোর ওপর একটা লক স্ক্রিন আসবে। নামাজ পড়ে \"নামাজ পড়েছি\" চাপলেই লক সঙ্গে সঙ্গে শেষ।';

  @override
  String get salahLockMasterSwitch => 'সালাত লক চালু করুন';

  @override
  String get salahLockPermissionsTitle => 'এই ফোনে যা লাগবে';

  @override
  String get salahLockPermUsage =>
      'অ্যাপ ব্যবহারের তথ্য (কোন অ্যাপ খোলা আছে বুঝতে)';

  @override
  String get salahLockPermOverlay =>
      'অন্য অ্যাপের ওপরে দেখানো (লক স্ক্রিন দেখাতে)';

  @override
  String get salahLockAllow => 'অনুমতি দিন';

  @override
  String get salahLockAllowed => 'দেওয়া আছে';

  @override
  String get salahLockNeedsPermission => 'অনুমতি বাকি: লক এখনো কাজ করবে না';

  @override
  String get salahLockPrayersTitle => 'কোন নামাজে, কখন';

  @override
  String get salahLockFromStart => 'ওয়াক্ত শুরু';

  @override
  String get salahLockFromJamaah => 'জামাত';

  @override
  String get salahLockStarts => 'শুরু';

  @override
  String get salahLockLength => 'কতক্ষণ';

  @override
  String salahLockOffsetAfter(String minutes) {
    return '$minutes মি পরে';
  }

  @override
  String salahLockOffsetBefore(String minutes) {
    return '$minutes মি আগে';
  }

  @override
  String get salahLockOffsetAt => 'ঠিক তখন';

  @override
  String salahLockMinutes(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String salahLockTodayRange(String start, String end) {
    return 'আজ $start – $end';
  }

  @override
  String get salahLockNoJamaah =>
      'জামাতের সময় সেট নেই; ওয়াক্ত শুরু থেকে ধরা হবে।';

  @override
  String get salahLockAppsTitle => 'যে অ্যাপগুলো লক হবে';

  @override
  String salahLockAppsCount(String count) {
    return '$countটি অ্যাপ';
  }

  @override
  String get salahLockAppsEdit => 'বদলান';

  @override
  String get salahLockAppsHint =>
      'সময় নষ্টের অ্যাপ আগে থেকেই বাছা আছে। ফোন, SMS আর এই অ্যাপ কখনো লক হয় না।';

  @override
  String get salahLockAppsEmpty => 'এই ফোনে কোনো অ্যাপ পাওয়া যায়নি।';

  @override
  String get salahLockAppsSearch => 'অ্যাপ খুঁজুন';

  @override
  String get salahLockUnlockRule =>
      'জরুরি হলে: একটা বাক্য লিখে ৩০ সেকেন্ড অপেক্ষা করলে অ্যাপ ১০ মিনিটের জন্য খুলবে, দিনে ৩ বার পর্যন্ত।';

  @override
  String get salahLockPhoneOnly =>
      'অ্যাপের তালিকা শুধু এই ফোনে থাকে; নামাজের সময়গুলো আপনার সব ফোনে যায়।';

  @override
  String get salahLockCardOff =>
      'বন্ধ · নামাজের সময় সময়-নষ্টের অ্যাপ লক করুন';

  @override
  String salahLockCardNext(String time) {
    return 'চালু · পরের লক $time';
  }

  @override
  String get salahLockCardOn => 'চালু';

  @override
  String get salahLockSentence =>
      'I am opening this app at prayer time knowingly';

  @override
  String salahLockScreenTitle(String prayer) {
    return '$prayer-এর সময়';
  }

  @override
  String salahLockScreenUntil(String time) {
    return '$time পর্যন্ত এই অ্যাপ লক';
  }

  @override
  String get salahLockPrayed => 'নামাজ পড়েছি';

  @override
  String get salahLockOpenAnyway => 'তবুও খুলুন';

  @override
  String get salahLockGoBack => 'ফিরে যান';

  @override
  String get salahLockTypeSentence => 'খুলতে নিচের বাক্যটি হুবহু লিখুন';

  @override
  String salahLockWait(String seconds) {
    return 'অপেক্ষা করুন… $seconds সে';
  }

  @override
  String salahLockUnlocksLeft(String count) {
    return 'আজ আর $count বার';
  }

  @override
  String get salahLockNoUnlocksLeft => 'আজ আর খোলার সুযোগ নেই';

  @override
  String salahLockNotificationBody(String prayer, String time) {
    return '$prayer: $time পর্যন্ত সময়-নষ্টের অ্যাপ লক';
  }

  @override
  String get strictLockChannel => 'অ্যাপ লক';

  @override
  String get salahLockPause => 'কিছুদিন বন্ধ রাখুন';

  @override
  String get salahLockPauseToday => 'শুধু আজ';

  @override
  String salahLockPauseDays(String days) {
    return '$days দিন';
  }

  @override
  String salahLockPausedUntil(String date) {
    return '$date পর্যন্ত বন্ধ';
  }

  @override
  String get salahLockResume => 'আবার চালু করুন';

  @override
  String get salahLockExcusedHint =>
      'কোনো নামাজ \'ছাড়\' চিহ্নিত করলে সেটার লকও হবে না।';

  @override
  String get focusLockTitle => 'ফোকাস লক';

  @override
  String get focusLockSubtitle =>
      'পড়াশোনা বা কাজের সময় মনোযোগ নষ্টের অ্যাপ লক';

  @override
  String get focusLockIntro =>
      'ফোকাস টাইমার চলার সময়, অথবা আপনার বাছাই করা রুটিনের সময়ে, বাছাই করা অ্যাপগুলোর ওপর লক স্ক্রিন আসবে।';

  @override
  String get focusLockMasterSwitch => 'ফোকাস লক চালু করুন';

  @override
  String get focusLockWhenTitle => 'কখন';

  @override
  String get focusLockTimer => 'ফোকাস টাইমার চলার সময়';

  @override
  String get focusLockTimerHint =>
      'শুধু কাজের সময়; বিরতি আর থামানো টাইমারে লক থাকে না।';

  @override
  String get focusLockTimesHint =>
      'আর এই রুটিনের সময়গুলোতে, টাইমার চলুক বা না চলুক:';

  @override
  String get focusLockNoTimes =>
      'এখনো কোনো রুটিনের সময় নেই। আমার দিন থেকে যোগ করুন।';

  @override
  String get focusLockDifficultyTitle => 'জরুরি দরকারে খুলতে চাইলে';

  @override
  String get focusLockSoft => 'নরম';

  @override
  String get focusLockMedium => 'মাঝারি';

  @override
  String get focusLockSoftRule =>
      'একটা প্রশ্ন আর ১০ সেকেন্ড অপেক্ষা; তারপর অ্যাপ ৫ মিনিটের জন্য খুলবে।';

  @override
  String get focusLockMediumRule =>
      'একটা বাক্য লিখে ৩০ সেকেন্ড অপেক্ষা; তারপর অ্যাপ ১০ মিনিটের জন্য খুলবে, দিনে ৩ বার পর্যন্ত।';

  @override
  String get focusLockPhoneOnly =>
      'অ্যাপের তালিকা শুধু এই ফোনে থাকে; সময় আর বাধার মাত্রা আপনার সব ফোনে যায়।';

  @override
  String get focusLockCardOff =>
      'বন্ধ · ফোকাসের সময় মনোযোগ নষ্টের অ্যাপ লক করুন';

  @override
  String focusLockCardRunning(String time) {
    return 'এখন লক চলছে · $time পর্যন্ত';
  }

  @override
  String get focusLockInThisTime => 'এই সময়ে ফোকাস লক';

  @override
  String get focusLockInThisTimeHint => 'পুরো সময়টা বাছাই করা অ্যাপ লক থাকবে।';

  @override
  String get focusLockTurnOnFirst => 'এটা চালু করলে ফোকাস লকও চালু হবে।';

  @override
  String get focusLockDefaultTitle => 'ফোকাস';

  @override
  String get focusLockSentence => 'I am leaving my focus time knowingly';

  @override
  String focusLockScreenTitle(String title) {
    return 'এখন $title-এর সময়';
  }

  @override
  String get focusLockSoftQuestion => 'আসলেই এখন খুলবেন? ফোকাসের সময় চলছে।';

  @override
  String focusLockNotificationBody(String title, String time) {
    return '$title: $time পর্যন্ত অ্যাপ লক';
  }

  @override
  String get strictDndTitle => 'লকের সময় ডু নট ডিস্টার্ব';

  @override
  String get strictDndHint =>
      'কল আর নোটিফিকেশন চুপ থাকবে, অ্যালার্ম বাজবে। লক শেষে ফোন আগের অবস্থায় ফিরে যাবে।';

  @override
  String get strictDndNeedsAccess => '\"Do Not Disturb access\" অনুমতি লাগবে';

  @override
  String get sleepLockTitle => 'ঘুমের লক';

  @override
  String get sleepLockSubtitle => 'রাতে ফজর পর্যন্ত অ্যাপ লক';

  @override
  String get sleepLockIntro =>
      'রাতে আপনার ঠিক করা সময় থেকে ফজর পর্যন্ত বাছাই করা অ্যাপগুলোর ওপর লক স্ক্রিন আসবে, যাতে সময়মতো ঘুমাতে পারেন আর ফজরে উঠতে পারেন।';

  @override
  String get sleepLockMasterSwitch => 'ঘুমের লক চালু করুন';

  @override
  String get sleepLockStart => 'শুরু';

  @override
  String get sleepLockEnd => 'শেষ';

  @override
  String get sleepLockEndFajr => 'ফজরের ওয়াক্তে';

  @override
  String get sleepLockEndFixed => 'নির্দিষ্ট সময়ে';

  @override
  String sleepLockRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get sleepLockCardOff => 'বন্ধ · রাতে ফজর পর্যন্ত অ্যাপ লক করুন';

  @override
  String get sleepLockSentence =>
      'I am staying up knowingly instead of sleeping';

  @override
  String get sleepLockScreenTitle => 'এখন ঘুমের সময়';

  @override
  String get sleepLockSoftQuestion => 'আসলেই এখন খুলবেন? এখন ঘুমের সময়।';

  @override
  String sleepLockNotificationBody(String time) {
    return '$time পর্যন্ত অ্যাপ লক';
  }

  @override
  String get dailyLimitTitle => 'দৈনিক সীমা';

  @override
  String get dailyLimitSubtitle => 'অ্যাপের জন্য দিনে কত সময়, তার সীমা';

  @override
  String get dailyLimitIntro =>
      'কোন অ্যাপ দিনে কতক্ষণ চালাবেন ঠিক করুন। শেষ হওয়ার ৫ মিনিট আগে জানানো হবে; সময় শেষ হলে অ্যাপ রাত ১২টা পর্যন্ত লক থাকবে।';

  @override
  String get dailyLimitMasterSwitch => 'দৈনিক সীমা চালু করুন';

  @override
  String get dailyLimitTotalTitle => 'সব সময় নষ্টের অ্যাপ মিলিয়ে';

  @override
  String get dailyLimitTotalSwitch => 'সবগুলোর জন্য একটা সীমা';

  @override
  String get dailyLimitTotalHint =>
      'ফোনে সময়ের তালিকায় যেগুলো সময় নষ্টের অ্যাপ হিসেবে আছে।';

  @override
  String dailyLimitUsedLeft(String used, String left) {
    return 'আজ ব্যবহার $used · বাকি $left';
  }

  @override
  String get dailyLimitAppsTitle => 'অ্যাপ অনুযায়ী সীমা';

  @override
  String get dailyLimitRemove => 'সীমা তুলে দিন';

  @override
  String get dailyLimitAddApp => 'অ্যাপ যোগ করুন';

  @override
  String get dailyLimitAddHint =>
      'আজ যেটা বেশি চলেছে সেটা আগে। নতুন সীমা ৩০ মিনিট দিয়ে শুরু হয়।';

  @override
  String dailyLimitUsedToday(String time) {
    return 'আজ $time';
  }

  @override
  String get dailyLimitPerDay => 'দিনে';

  @override
  String get dailyLimitHowItWorks =>
      'শেষ হওয়ার ৫ মিনিট আগে নোটিফিকেশন আসবে; তারপর অ্যাপ রাত ১২টা পর্যন্ত লক থাকবে। নতুন দিনে আবার শুরু থেকে।';

  @override
  String get dailyLimitPhoneOnly =>
      'সীমাগুলো আপনার সব ফোনে যায়; সময় প্রতিটা ফোনে আলাদা করে গোনা হয়।';

  @override
  String get dailyLimitCardOff => 'বন্ধ · অ্যাপের জন্য দিনের সময় বেঁধে দিন';

  @override
  String dailyLimitCardOn(String count) {
    return 'চালু · $countটি সীমা';
  }

  @override
  String get dailyLimitTotalName => 'সময় নষ্টের অ্যাপ';

  @override
  String dailyLimitWarnTitle(String title, String minutes) {
    return '$title: আজ আর $minutes মিনিট বাকি';
  }

  @override
  String get dailyLimitWarnBody => 'তারপর রাত ১২টা পর্যন্ত লক থাকবে।';

  @override
  String get dailyLimitSentence => 'I am going over my daily limit knowingly';

  @override
  String dailyLimitScreenTitle(String title) {
    return '$title: আজকের সময় শেষ';
  }

  @override
  String get dailyLimitSoftQuestion => 'আজকের সময় শেষ। তবুও খুলবেন?';

  @override
  String get dailyLimitNotificationBody => 'আজকের সীমা খেয়াল রাখা হচ্ছে';

  @override
  String get mentorTitle => 'মেন্টর';

  @override
  String get mentorSubtitle =>
      'শিক্ষক, উস্তাদ বা অভিভাবকের সাথে নিজের অগ্রগতি শেয়ার';

  @override
  String get mentorPrinciple =>
      'আপনি নিজেই নিজের অগ্রগতির একটা দৈনিক সারাংশ শেয়ার করেন। কেউ আপনার ফোন, অ্যাপ বা নোট দেখতে পারে না। কী যাবে আপনি ঠিক করেন, যেকোনো সময় বন্ধ করতে পারেন।';

  @override
  String get mentorScopeRoutine => 'রুটিন ও লক্ষ্য';

  @override
  String get mentorScopeTime => 'সময় ও ফোকাস';

  @override
  String get mentorScopeWaste => 'মোট সময় নষ্ট';

  @override
  String get mentorScopeLocks => 'লকের ঘটনা';

  @override
  String get mentorScopeIbadah => 'আমল ও নামাজ';

  @override
  String get mentorNeedSignIn => 'মেন্টর মোডের জন্য সাইন ইন করুন';

  @override
  String get mentorNeedSignInBody =>
      'শেয়ার আপনার অ্যাকাউন্ট দিয়ে হয়। সেটিং থেকে সাইন ইন করে এখানে ফিরে আসুন।';

  @override
  String get mentorNoInternet => 'ইন্টারনেট সংযোগ লাগবে';

  @override
  String get mentorCodeNotFound => 'এই কোডের কোনো মেন্টর নেই';

  @override
  String get mentorOwnCode => 'এটা আপনার নিজের কোড';

  @override
  String get mentorFailed => 'কিছু একটা সমস্যা হয়েছে, আবার চেষ্টা করুন';

  @override
  String get mentorRemoveTitle => 'শেয়ার বন্ধ করবেন?';

  @override
  String mentorRemoveStudentSide(String name) {
    return '$name আর আপনার অগ্রগতি দেখবেন না। কারো সাথে শেয়ার না থাকলে আপনার পাঠানো সারাংশ মুছে যায়।';
  }

  @override
  String mentorRemoveMentorSide(String name) {
    return 'আপনি আর $name-এর অগ্রগতি দেখবেন না।';
  }

  @override
  String get mentorRemove => 'বন্ধ করুন';

  @override
  String get mentorMyMentors => 'আমার মেন্টর';

  @override
  String get mentorAddTitle => 'মেন্টর যোগ করুন';

  @override
  String get mentorCodeField => 'মেন্টরের কোড (৮ অক্ষর)';

  @override
  String get mentorWhatShared => 'যা শেয়ার হবে:';

  @override
  String get mentorConsent =>
      'শুধু দিনের সারাংশ যায়; অ্যাপের নাম, নোট বা আপনার লেখা কখনো যায় না। মেন্টর মেনে নিলে তবেই দেখতে পাবেন।';

  @override
  String get mentorCodeShape => 'মেন্টরের কোডে ৮টি অক্ষর ও সংখ্যা থাকে';

  @override
  String get mentorRequestSent =>
      'অনুরোধ পাঠানো হয়েছে। মেন্টর মেনে নিলে শেয়ার শুরু হবে।';

  @override
  String get mentorSendRequest => 'অনুরোধ পাঠান';

  @override
  String get mentorIAmMentor => 'আমি মেন্টর';

  @override
  String get mentorNoStudents => 'এখনো কোনো ছাত্র নেই। ছাত্রকে আপনার কোড দিন।';

  @override
  String get mentorStatusAccepted => 'শেয়ার চলছে';

  @override
  String get mentorStatusPending => 'মেন্টরের অপেক্ষায়';

  @override
  String get mentorStopSharing => 'শেয়ার বন্ধ';

  @override
  String get mentorWantsToShare => 'আপনার সাথে নিজের অগ্রগতি শেয়ার করতে চান';

  @override
  String get mentorNoSummaryYet => 'এখনো কোনো সারাংশ আসেনি';

  @override
  String get mentorDecline => 'না';

  @override
  String get mentorAccept => 'মেনে নিন';

  @override
  String mentorLineRoutine(String value) {
    return 'রুটিন $value%';
  }

  @override
  String mentorLineStudy(String value) {
    return 'পড়াশোনা $value মি';
  }

  @override
  String mentorLineFocus(String value) {
    return 'ফোকাস $value মি';
  }

  @override
  String mentorLineWaste(String value) {
    return 'সময় নষ্ট $value মি';
  }

  @override
  String mentorLinePrayers(String value) {
    return 'নামাজ $value';
  }

  @override
  String mentorLineUnlocks(String value) {
    return 'তবুও খোলা $value বার';
  }

  @override
  String get mentorWeekSubtitle => 'গত ৭ দিন, শুধু যা শেয়ার করেন';

  @override
  String get mentorMyCode => 'আমার মেন্টর কোড';

  @override
  String get mentorCopyCode => 'কোড কপি করুন';

  @override
  String get mentorCodeCopied => 'কোড কপি হয়েছে';

  @override
  String get mentorMyCodeHint =>
      'ছাত্র এই কোড দিয়ে আপনার সাথে নিজের অগ্রগতি শেয়ার করবে। প্রতিটা অনুরোধ আপনি মেনে নেবেন।';

  @override
  String mentorCardSharing(String count) {
    return 'আপনি $count জন মেন্টরের সাথে অগ্রগতি শেয়ার করছেন';
  }

  @override
  String mentorCardStudents(String count) {
    return '$count জন ছাত্র আপনার সাথে শেয়ার করছে';
  }

  @override
  String get mentorCardOff => 'শিক্ষক বা উস্তাদের সাথে অগ্রগতি শেয়ার করুন';

  @override
  String get mentorDashboardTitle => 'আমার ছাত্ররা';

  @override
  String get mentorDashboardSubtitle =>
      'প্রত্যেক ছাত্র কেমন চলছে, তাদের শেয়ার করা অংশ থেকে';

  @override
  String get mentorDashboardStudents => 'ছাত্র';

  @override
  String get mentorDashboardNeedAttention => 'খেয়াল দরকার';

  @override
  String mentorDashboardCardLine(String count, String attention) {
    return '$count জন ছাত্র · $attention জনের খেয়াল দরকার';
  }

  @override
  String get mentorDashboardNote =>
      'সতর্কবার্তা শুধু ছাত্রের শেয়ার করা অংশ থেকে আসে। ছাত্র যেকোনো সময় শেয়ার বন্ধ করতে পারেন।';

  @override
  String get mentorGroups => 'গ্রুপ';

  @override
  String get mentorGroupsHint =>
      'আপনার নিজের গ্রুপ, যেমন ক্লাস বা হালাকা। ছাত্ররা এগুলো দেখেন না।';

  @override
  String get mentorGroupsEmpty => 'এখনো কোনো গ্রুপ নেই।';

  @override
  String get mentorManageGroups => 'গ্রুপ সাজান';

  @override
  String get mentorNewGroup => 'নতুন গ্রুপ';

  @override
  String get mentorRenameGroup => 'গ্রুপের নাম বদলান';

  @override
  String get mentorGroupNameHint => 'যেমন ক্লাস ৯, হিফজ ব্যাচ';

  @override
  String get mentorPutInGroup => 'গ্রুপে রাখুন';

  @override
  String get mentorNoGroup => 'গ্রুপ ছাড়া';

  @override
  String get mentorAllStudents => 'সবাই';

  @override
  String get mentorSortBy => 'সাজান:';

  @override
  String get mentorSortAlerts => 'খেয়াল দরকার আগে';

  @override
  String get mentorSortRoutine => 'রুটিন';

  @override
  String get mentorSortName => 'নাম';

  @override
  String mentorAlertNoSummary(String days) {
    return '$days দিন ধরে কোনো সারাংশ আসেনি';
  }

  @override
  String mentorAlertLowRoutine(String days) {
    return '$days দিন ধরে রুটিন ৫০%-এর নিচে';
  }

  @override
  String mentorAlertNoStudy(String days) {
    return '$days দিন ধরে পড়াশোনার সময় শূন্য';
  }

  @override
  String get mentorAlertLockOff => 'একটা লক বন্ধ করা হয়েছে';

  @override
  String get mentorAlertNoPermission => 'লক চালু, কিন্তু অনুমতি নেই';

  @override
  String mentorAlertManyUnlocks(String count) {
    return '$count বার তবুও খোলা হয়েছে';
  }

  @override
  String mentorAlertHighWaste(String time) {
    return 'সময় নষ্ট $time';
  }

  @override
  String get mentorSendTitle => 'কিছু পাঠান';

  @override
  String get mentorKindTask => 'একটা কাজ';

  @override
  String get mentorKindTarget => 'দৈনিক সময়';

  @override
  String get mentorKindBlock => 'রুটিনের সময়';

  @override
  String get mentorAssignTitle => 'শিরোনাম';

  @override
  String get mentorAssignNote => 'নোট (ঐচ্ছিক)';

  @override
  String get mentorAssignNoDue => 'শেষ তারিখ নেই';

  @override
  String get mentorTargetPerDay => 'প্রতিদিন';

  @override
  String get mentorAssignHint =>
      'ছাত্র মেনে নিলে তবেই তার পরিকল্পনায় যোগ হবে।';

  @override
  String get mentorSendButton => 'পাঠান';

  @override
  String get mentorAssignIncomplete => 'আগে দরকারি ঘরগুলো পূরণ করুন';

  @override
  String get mentorAssignSentToast => 'পাঠানো হয়েছে। ছাত্রের অপেক্ষায়।';

  @override
  String get mentorEveryDay => 'প্রতিদিন';

  @override
  String mentorTaskLine(String title) {
    return 'কাজ: $title';
  }

  @override
  String mentorTaskDueLine(String title, String date) {
    return 'কাজ: $title · $date-এর মধ্যে';
  }

  @override
  String mentorTargetLine(String category, String time) {
    return 'প্রতিদিন $category $time';
  }

  @override
  String mentorBlockLine(String title, String start, String end, String days) {
    return 'রুটিন: $title, $start–$end, $days';
  }

  @override
  String get mentorAssignSent => 'উত্তরের অপেক্ষায়';

  @override
  String get mentorAssignAccepted => 'মেনে নেওয়া হয়েছে';

  @override
  String get mentorAssignDeclined => 'না বলা হয়েছে';

  @override
  String get mentorAssignDone => 'সম্পন্ন';

  @override
  String get mentorAssignCancelled => 'বাতিল';

  @override
  String get mentorAssignAddedToPlan => 'আপনার পরিকল্পনায় যোগ হয়েছে';

  @override
  String get mentorMarkDone => 'হয়েছে';

  @override
  String get mentorAssignCancel => 'বাতিল করুন';

  @override
  String get mentorComments => 'মন্তব্য';

  @override
  String get mentorNoComments => 'এখনো কোনো মন্তব্য নেই।';

  @override
  String get mentorCommentHint => 'ছোট একটা মন্তব্য';

  @override
  String get hardLevel => 'কঠিন (মেন্টরের কোড)';

  @override
  String get hardRule =>
      'শুধু মেন্টরের ৬ অঙ্কের কোড দিলে অ্যাপ ১০ মিনিটের জন্য খুলবে। কোড ইন্টারনেট ছাড়াই কাজ করে।';

  @override
  String get hardNeedsMentor =>
      'কঠিন মাত্রার জন্য একজন মেন্টর লাগবে: মেন্টর পেজ থেকে যোগ করুন।';

  @override
  String get hardInactive =>
      'এই ফোনে এখনো মেন্টরের কোড নেই, তাই আপাতত মাঝারি হিসেবে চলছে।';

  @override
  String get hardLeaveTitle => 'কঠিন মাত্রা ছাড়বেন?';

  @override
  String hardLeaveWait(String time) {
    return 'একটু ভেবে দেখুন। $time পর নিশ্চিত করতে পারবেন। কঠিন মাত্রা বন্ধ হলে মেন্টর জানতে পারবেন।';
  }

  @override
  String get hardLeaveReady =>
      'এখন নিশ্চিত করতে পারেন। কঠিন মাত্রা বন্ধ হলে মেন্টর জানতে পারবেন।';

  @override
  String get hardLeaveKeep => 'রেখে দিন';

  @override
  String get hardLeaveConfirm => 'ছেড়ে দিন';

  @override
  String get hardCodeTitle => 'খোলার কোড';

  @override
  String get hardCodeShow => 'দেখান';

  @override
  String hardCodeChangesIn(String time) {
    return '$time পর বদলাবে';
  }

  @override
  String get hardCodeHint =>
      'ছাত্রের লক কঠিন মাত্রায় থাকলে এই কোড দিয়ে অ্যাপ ১০ মিনিটের জন্য খোলে। দরকার হলে তবেই বলুন।';

  @override
  String get hardEnterCode => 'মেন্টরের দেওয়া ৬ অঙ্কের কোড লিখুন';

  @override
  String get hardWrongCode => 'কোড মেলেনি';

  @override
  String get hardNoCode =>
      'মেন্টরের কোড এখনো এই ফোনে নেই। ইন্টারনেটসহ অ্যাপ একবার খুলুন।';

  @override
  String get mentorAlertHardOff => 'কঠিন মাত্রা বন্ধ করা হয়েছে';

  @override
  String get reminderIosStrongNote =>
      'iPhone-এ এই রিমাইন্ডার লম্বা অ্যালার্ম শব্দসহ নোটিফিকেশন হিসেবে আসবে; ফোন সাইলেন্ট থাকলে শব্দ হবে না। ফুল-স্ক্রিন অ্যালার্ম, মিশন ও স্নুজ আপাতত শুধু Android-এ কাজ করে।';

  @override
  String get reminderIosFullScreenNote =>
      'iPhone-এ এই রিমাইন্ডার সাধারণ নোটিফিকেশন হিসেবে আসবে। লক-স্ক্রিনে পুরো স্ক্রিনে দেখানো আপাতত শুধু Android-এ কাজ করে।';

  @override
  String get dhikrIntervalIosNote =>
      'iPhone-এ এগুলো নোটিফিকেশন হিসেবে আসে, দিনে সর্বোচ্চ ১৪টা: বিরতি ছোট হলে সময়গুলো ছড়িয়ে দেওয়া হয়। \"পড়েছি\" নোটিফিকেশনের একটা বোতাম; অ্যাপ পরেরবার খুললে গণনা যোগ হয়।';

  @override
  String get jamaahTimesTitle => 'জামাতের সময়';

  @override
  String get jamaahTimesSubtitle =>
      'মসজিদের জামাতের সময় আর জামাতের রিমাইন্ডার';

  @override
  String get jamaahTimesIntro =>
      'আপনার মসজিদে কোন নামাজের জামাত কখন হয়, এখানে দিয়ে রাখুন। তাহলে:';

  @override
  String get jamaahTimesUseReminder =>
      'নামাজের মূল রিমাইন্ডার জামাতের কয়েক মিনিট আগে বাজবে';

  @override
  String get jamaahTimesUseLock => 'সালাত লক জামাতের সময় ধরে চলতে পারবে';

  @override
  String get jamaahTimesUseText =>
      'যেকোনো রিমাইন্ডার জামাতের আগে বা পরে রাখতে পারবেন';

  @override
  String get jamaahTimesHowTo =>
      'একটা নামাজে চাপ দিয়ে নিয়মিত সময় দিন। কোনো দিন জামাত অন্য সময়ে হলে শুধু আজকের জন্য আলাদা সময় দিন।';

  @override
  String get jamaahTimesSetButton => 'জামাতের সময় সেট করুন';

  @override
  String get jamaahClearTime => 'সময় মুছুন';

  @override
  String get jamaahCoreLeadLabel => 'মূল রিমাইন্ডার জামাতের কত মিনিট আগে';

  @override
  String get jamaahCoreHint =>
      'জামাতের সময় দেওয়া থাকলে এই নামাজের মূল রিমাইন্ডার নিজের সময়ের বদলে জামাতের আগে বাজে। সময় মুছলে আগের সময়ে ফিরে যায়।';

  @override
  String get jamaahCoreHintNoTime =>
      'জামাতের সময় দিলে এই নামাজের মূল রিমাইন্ডার জামাতের আগে বাজবে।';

  @override
  String get jamaahJumuahFollowsDhuhr =>
      'শুক্রবারে যোহরের মূল রিমাইন্ডার জুমু\'আর জামাতের আগে বাজবে।';

  @override
  String dhikrSunDone(String done, String total) {
    return '$done/$total জিকির পূর্ণ';
  }

  @override
  String get dhikrSunAll => 'সব জিকির';

  @override
  String readingSunDone(String done, String total) {
    return '$done/$total পড়া পূর্ণ';
  }

  @override
  String get readingSunAll => 'সব পড়া';

  @override
  String timeSunDotSemantics(String prayer, String done, String total) {
    return '$prayer: $totalটির মধ্যে $doneটি পূর্ণ';
  }

  @override
  String timeAnytimeMore(String count) {
    return 'যেকোনো সময়ের আরও $countটি আছে';
  }

  @override
  String get timeAnytimeMoreAction => 'দেখুন';

  @override
  String get timeGroupEmpty => 'এই সময়ে এখনো কিছু রাখা নেই';

  @override
  String get timeGroupEmptyBody =>
      'কোনো কিছুর \"রুটিনে যোগ করুন\" থেকে এই সময় দিলে এখানে আসবে।';

  @override
  String timeOwnCount(String done, String target) {
    return 'এই সময়ে: $done/$target';
  }

  @override
  String get arabicEnlargeHint => 'বড় করে দেখুন';

  @override
  String get arabicSmaller => 'আরবি লেখা ছোট';

  @override
  String get arabicBigger => 'আরবি লেখা বড়';

  @override
  String get routineOrderNotSaved => 'নতুন ক্রম সেভ হয়নি, আবার চেষ্টা করুন।';

  @override
  String get readingAppTextSizeTitle => 'অ্যাপের লেখার আকার';

  @override
  String get readingAppTextSizeHint =>
      'পুরো অ্যাপের লেখা ছোট-বড় করে। ফোনের নিজের লেখার আকারের সাথে মিলে কাজ করে।';

  @override
  String get textSizeSmall => 'ছোট';

  @override
  String get textSizeNormal => 'স্বাভাবিক';

  @override
  String get textSizeLarge => 'বড়';

  @override
  String get textSizeExtraLarge => 'খুব বড়';

  @override
  String get readingPreviewSample => 'আজকের আমল · ফজরের পর ৩টি বাকি';

  @override
  String get arabicScriptTitle => 'লিপি';

  @override
  String get arabicScriptIndoPakDesi => 'ইন্দোপাক (দেশি)';

  @override
  String get arabicScriptUthmaniMadina => 'উসমানি (মদিনা)';

  @override
  String get arabicScriptHint =>
      'ইন্দোপাক বাছলে কুরআনের আয়াত হাফেজি কুরআনের লিপিতে দেখায়, যেখানে সেই লেখা আছে।';

  @override
  String get arabicFontTitle => 'ফন্ট';

  @override
  String get arabicSizeTitle => 'আরবির আকার';

  @override
  String get arabicBoldTitle => 'মোটা লেখা';

  @override
  String get fontNoorehuda => 'নূরেহুদা';

  @override
  String get fontNoorehudaHint => 'দেশি ধাঁচ, সবার পরিচিত';

  @override
  String get fontHafs => 'মুসহাফ (হাফস)';

  @override
  String get fontHafsHint => 'মদিনার ছাপা কুরআনের মতো';

  @override
  String get fontScheherazade => 'শাহারাজাদ';

  @override
  String get fontScheherazadeHint => 'পরিষ্কার, বড় অক্ষর';

  @override
  String get fontNotoNaskh => 'নোটো নাসখ';

  @override
  String get fontNotoNaskhHint => 'সাধারণ বইয়ের মতো, সহজ';

  @override
  String get fontAmiriQuran => 'আমিরি কুরআন';

  @override
  String get fontAmiriQuranHint => 'ক্যালিগ্রাফির মতো';

  @override
  String get fontAmiriColored => 'আমিরি (রঙিন চিহ্ন)';

  @override
  String get fontAmiriColoredHint => 'হরকত আর মদ আলাদা রঙে, শিখতে সুবিধা';

  @override
  String get fontIndoPakMushaf => 'ইন্দোপাক মুসহাফ';

  @override
  String get lineSpacingTitle => 'লাইনের ফাঁক';

  @override
  String get lineSpacingCompact => 'ঘন';

  @override
  String get lineSpacingNormal => 'স্বাভাবিক';

  @override
  String get lineSpacingWide => 'খোলা';

  @override
  String get banglaReadingTitle => 'বাংলা অর্থ ও উচ্চারণ';

  @override
  String get banglaReadingHint => 'দোয়ার অর্থ আর উচ্চারণের লেখার আকার।';

  @override
  String get banglaSizeTitle => 'বাংলার আকার';

  @override
  String get banglaReadingSample =>
      'আল্লাহ ছাড়া কোনো ইলাহ নেই, তিনি এক, তাঁর কোনো শরিক নেই।';

  @override
  String get easyReadingTitle => 'সহজে পড়ার মোড';

  @override
  String get easyReadingHint =>
      'এক ট্যাপে আরবি আর বাংলা বড়, মোটা আর খোলা হয়। বন্ধ করলে আপনার আগের সেটিং ফিরে আসে।';

  @override
  String get easyReadingOnSnack => 'সহজে পড়ার মোড চালু';

  @override
  String get easyReadingOffSnack => 'সহজে পড়ার মোড বন্ধ';

  @override
  String textReadingSummary(String size, String font) {
    return 'লেখা: $size · আরবি: $font';
  }

  @override
  String get settingsSearchHint => 'সেটিং খুঁজুন (যেমন: আরবি, অ্যালার্ম)';

  @override
  String get settingsSearchEmpty => 'এই নামে কোনো সেটিং পাওয়া যায়নি';

  @override
  String get settingsSearchResults => 'খোঁজার ফল';

  @override
  String get settingsSearchClear => 'খোঁজা মুছুন';

  @override
  String get settingsGroupDisplay => 'প্রদর্শন';

  @override
  String get settingsGroupPrayer => 'নামাজ';

  @override
  String get settingsGroupReminders => 'রিমাইন্ডার ও অ্যালার্ম';

  @override
  String get settingsGroupFocus => 'মনোযোগ ও সুরক্ষা';

  @override
  String get settingsGroupHelp => 'সাহায্য';

  @override
  String get settingsGroupAccount => 'অ্যাকাউন্ট';

  @override
  String get settingsAccountSignedOut =>
      'সাইন ইন করলে ক্লাউডে ব্যাকআপ আর সিঙ্ক চালু হবে';

  @override
  String get settingsSyncOk => 'সিঙ্ক হয়েছে';

  @override
  String get settingsSyncProblem => 'সিঙ্কে সমস্যা';

  @override
  String settingsAppearanceSummary(String theme, String language) {
    return '$theme · $language';
  }

  @override
  String get settingsWidgetsTitle => 'হোম স্ক্রিন উইজেট';

  @override
  String get settingsWidgetsSubtitle => 'নামাজ, আমল আর জিকিরের উইজেট';

  @override
  String settingsJamaahSummary(String count) {
    return '$countটি ওয়াক্তে সেট করা';
  }

  @override
  String get settingsReliabilityTitle => 'ফোন যেন রিমাইন্ডার না আটকায়';

  @override
  String get settingsReliabilitySubtitle =>
      'অ্যালার্ম, নোটিফিকেশন, ব্যাটারি আর অটো-স্টার্ট';

  @override
  String settingsReliabilityBadge(String count) {
    return '$countটি বাকি';
  }

  @override
  String get settingsLocksTitle => 'লক ও দৈনিক সীমা';

  @override
  String get settingsLocksSubtitle => 'নামাজ, ফোকাস আর ঘুমের লক, দৈনিক সীমা';

  @override
  String settingsLocksOnCount(String count) {
    return '$countটি চালু';
  }

  @override
  String get lockStatusOn => 'চালু';

  @override
  String get lockStatusOff => 'বন্ধ';

  @override
  String get settingsLocksPermissionsTitle => 'দরকারি অনুমতি';

  @override
  String get settingsLocksPermissionsSubtitle =>
      'লক দেখাতে আর অ্যাপের ব্যবহার জানতে যে অনুমতি লাগে';

  @override
  String get settingsFaqTitle => 'প্রশ্নোত্তর';

  @override
  String get settingsFaqSubtitle => 'সাধারণ প্রশ্নের উত্তর';

  @override
  String get settingsContactTitle => 'যোগাযোগ ও ফিডব্যাক';

  @override
  String get settingsContactSubtitle => 'সমস্যা জানান, পরামর্শ দিন';

  @override
  String get settingsSupportAppTitle => 'অ্যাপকে সাহায্য করুন';

  @override
  String get settingsSupportAppSubtitle => 'শেয়ার করুন আর রেটিং দিন';

  @override
  String get settingsAboutTitle => 'অ্যাপ পরিচিতি ও নীতিমালা';

  @override
  String get settingsAboutSubtitle =>
      'সংস্করণ, ডেভেলপার, গোপনীয়তা আর লাইসেন্স';

  @override
  String settingsVersion(String version) {
    return 'সংস্করণ $version';
  }

  @override
  String get signOutConfirmTitle => 'সাইন আউট করবেন?';

  @override
  String get signOutConfirmBody =>
      'এই ফোন থেকে আপনার তথ্য সরে যাবে। ক্লাউডে যা সিঙ্ক হয়েছে তা থেকে যাবে, আবার সাইন ইন করলে ফিরে আসবে।';

  @override
  String settingsWidgetsCount(String count) {
    return '$countটি যোগ করা';
  }

  @override
  String settingsDuroodEvery(String minutes) {
    return 'দরুদ: প্রতি $minutes মিনিট';
  }

  @override
  String get settingsFullScreenOn => 'পূর্ণ স্ক্রিন চালু';

  @override
  String lockOnNamed(String name) {
    return '$name চালু';
  }

  @override
  String settingsDailyLimitCount(String count) {
    return 'দৈনিক সীমা $countটি';
  }

  @override
  String dailyLimitAppsCount(String count) {
    return '$countটি অ্যাপে';
  }

  @override
  String get settingsHelpContactTitle => 'প্রশ্নোত্তর ও যোগাযোগ';

  @override
  String get settingsHelpContactSubtitle => 'সমস্যা জানান, পরামর্শ দিন';

  @override
  String get settingsProfileAndSync => 'প্রোফাইল ও সিঙ্ক';

  @override
  String settingsVersionLine(String version) {
    return 'আমল ট্র্যাকার · $version';
  }

  @override
  String get madhabShortStandard => 'শাফেয়ী';

  @override
  String get textSizeFollowPhone => 'ফোনের সেটিং মেনে চলুন';

  @override
  String get textSizeFollowPhoneShort => 'ফোনের মতো';

  @override
  String get readingPreviewNote => 'এভাবে দেখাবে পুরো অ্যাপে';

  @override
  String get showTransliterationTitle => 'উচ্চারণ দেখান';

  @override
  String get arabicScriptIndoPakShort => 'ইন্দোপাক';

  @override
  String get arabicScriptUthmaniShort => 'উসমানি';

  @override
  String get sleepUntilFajr => 'ফজর পর্যন্ত';

  @override
  String get locksHubHint =>
      'সুইচে টাপ করলে চালু বা বন্ধ, নামে টাপ করলে বিস্তারিত পাতা।';

  @override
  String get permissionGiven => 'দেওয়া আছে';

  @override
  String get permissionGive => 'দিন';

  @override
  String get usageAccessTitle => 'ব্যবহারের তথ্য (Usage access)';

  @override
  String get usageAccessNeeded => 'কোন অ্যাপ কতক্ষণ চলছে জানতে লাগে';

  @override
  String get overlayTitle => 'অন্য অ্যাপের উপর দেখানো';

  @override
  String get overlayNeeded => 'লক দেখাতে লাগে';

  @override
  String get settingsPickTitle => 'বেছে নিন';

  @override
  String get indopakFontShort => 'ইন্দোপাক ফন্ট';

  @override
  String get indopakFontDialogTitle => 'ইন্দোপাক লিপির ফন্ট';

  @override
  String indopakFontDialogBody(String font) {
    return 'ইন্দোপাক লিপির কিছু বিশেষ চিহ্ন শুধু ইন্দোপাক ফন্টেই ঠিকমতো দেখা যায়, তাই এই আয়াতে ফন্ট বদলায় না। আপনার বাছাই করা ফন্ট ($font) বাকি দোয়াগুলোতে খাটবে।\n\nএই আয়াত অন্য ফন্টে পড়তে চাইলে উসমানী পাঠ বেছে নিন।';
  }

  @override
  String get indopakFontShowUthmani => 'উসমানী পাঠে দেখুন';

  @override
  String get indopakFontOk => 'ঠিক আছে';

  @override
  String get indopakFontSettingsNote =>
      'ইন্দোপাক লিপিতে কুরআনের আয়াত সবসময় ইন্দোপাক ফন্টে দেখায়, কারণ এর বিশেষ চিহ্ন অন্য ফন্টে নেই। এখানে বাছাই করা ফন্ট বাকি দোয়া ও আরবি লেখায় খাটবে।';

  @override
  String get routineChipNow => 'এখন';

  @override
  String get routineChipLastNight => 'গত রাত';

  @override
  String get routineChipWholeDay => 'পুরো দিন';

  @override
  String get routineChipWholeDayDetail => 'সব সময়';

  @override
  String get routineFilterAll => 'সব';

  @override
  String get routineTimeAllDone => 'মাশাআল্লাহ, এই সময়ের সব শেষ';

  @override
  String routineDoneFolded(String count) {
    return 'সম্পন্ন $countটি · দেখুন';
  }

  @override
  String get routineHideDone => 'সম্পন্নগুলো লুকান';

  @override
  String get routineReadAllDuas => 'সব দোয়া পড়ুন';

  @override
  String routineReadRestDuas(String count) {
    return 'বাকি $countটি দোয়া পড়ুন';
  }

  @override
  String get routineReadDuasAgain => 'দোয়াগুলো আবার পড়ুন';

  @override
  String get routineReadDuasShort => 'পড়ুন';

  @override
  String duaReaderTitle(String time) {
    return '$time · দোয়া';
  }

  @override
  String get duaReaderMissing => 'দোয়াটি পাওয়া যায়নি।';

  @override
  String get duaReaderReadNext => 'পড়েছি, পরেরটা';

  @override
  String get duaReaderRead => 'পড়েছি';

  @override
  String get duaReaderNext => 'পরেরটা';

  @override
  String get duaReaderFinish => 'শেষ';

  @override
  String get duaReaderMarkedRead => 'পড়া হয়েছে';

  @override
  String get duaReaderUndo => 'বাতিল';

  @override
  String duaReaderUpNext(String title) {
    return 'পরের: $title';
  }

  @override
  String get duaReaderPrevious => 'আগের দোয়া';

  @override
  String get duaReaderNextTooltip => 'পরের দোয়া';

  @override
  String get duaReaderAllReadTitle => 'মাশাআল্লাহ!';

  @override
  String get duaReaderSomeLeft => 'কিছু দোয়া বাকি আছে';

  @override
  String duaReaderReadCount(String read, String total) {
    return 'আজ $totalটির মধ্যে $readটি দোয়া পড়া হয়েছে';
  }

  @override
  String get duaReaderReadRest => 'বাকিগুলো পড়ুন';

  @override
  String get duaReaderBack => 'রুটিনে ফিরে যান';

  @override
  String get routineStartDhikr => 'জিকির শুরু করুন';

  @override
  String routineDhikrRest(String count) {
    return 'চালিয়ে যান: বাকি $countটি';
  }

  @override
  String get routineDhikrAgain => 'জিকির আবার করুন';

  @override
  String get routineDhikrShort => 'শুরু';

  @override
  String dhikrSessionTitle(String time) {
    return '$time · জিকির';
  }

  @override
  String get dhikrSessionAutoNext => 'লক্ষ্য পূরণ হলে নিজে থেকেই পরেরটায় যাবে';

  @override
  String get dhikrSessionPrevious => 'আগের জিকির';

  @override
  String get dhikrSessionNext => 'পরের জিকির';

  @override
  String get dhikrSessionSomeLeft => 'কিছু জিকির বাকি আছে';

  @override
  String dhikrSessionDoneCount(String done, String total) {
    return 'আজ $totalটির মধ্যে $doneটি জিকির পূর্ণ হয়েছে';
  }

  @override
  String get dhikrSessionRest => 'বাকিগুলো শেষ করুন';

  @override
  String get widgetsPageStatusCheckFailed =>
      'উইজেটের অবস্থা দেখা যায়নি। নিচের নিয়মে নিজে যোগ করুন।';

  @override
  String get widgetsPageRefreshed =>
      'উইজেটের তথ্য ও অবস্থা নতুন করে আনা হয়েছে।';

  @override
  String get widgetsPageRefreshFailed =>
      'উইজেট রিফ্রেশ করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get widgetsPagePinGuideTitle => 'উইজেট যোগ করার নির্দেশিকা';

  @override
  String get widgetsPageNoDialogTitle => 'নিশ্চিত করার পপআপ দেখতে পাচ্ছেন না?';

  @override
  String get widgetsPageNoDialogBody =>
      'Xiaomi, POCO, Vivo, Realme বা Samsung ফোনে নিজস্ব নিরাপত্তা ব্যবস্থার কারণে সরাসরি পপআপ আটকে যেতে পারে।';

  @override
  String get widgetsPageGrantPopup => 'অ্যাপ সেটিংসে পপআপের অনুমতি দিন';

  @override
  String get widgetsPageOrManual => 'অথবা নিজে যোগ করুন (সবচেয়ে সহজ)';

  @override
  String get widgetsPageGuideStep1 =>
      'হোম স্ক্রিনের খালি জায়গায় কিছুক্ষণ চেপে ধরে রাখুন।';

  @override
  String get widgetsPageGuideStep2 =>
      'উইজেট অপশনে গিয়ে \"Islamic Amal Tracker\" খুঁজুন।';

  @override
  String widgetsPageGuideStep3(String title) {
    return '$title টেনে এনে হোম স্ক্রিনে বসিয়ে দিন।';
  }

  @override
  String get widgetsPageGotIt => 'বুঝেছি';

  @override
  String get widgetsPageDirectAddUnsupported =>
      'এই লঞ্চারে সরাসরি যোগ করা যায় না। নিচের নিয়মে নিজে যোগ করুন।';

  @override
  String get widgetsPagePinRequestFailed =>
      'উইজেট যোগ করার অনুরোধ পাঠানো যায়নি। নিচের নিয়মে নিজে যোগ করুন।';

  @override
  String get widgetsPageAddFailed => 'উইজেট যোগ করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get widgetsPagePrayerDescription =>
      'এখনকার আর পরের নামাজের সময় দেখায়।';

  @override
  String get widgetsPageAmalDescription =>
      'আজকের বাকি আমল দেখায়, সেখান থেকেই দ্রুত শেষ করা যায়।';

  @override
  String get widgetsPageDhikrDescription =>
      'জিকিরের অগ্রগতি দেখায়, হোম স্ক্রিন থেকেই গোনা যায়।';

  @override
  String get widgetsPageSubtitle =>
      'নামাজ, আমল ও জিকিরের উইজেট সরাসরি হোম স্ক্রিনে যোগ করুন';

  @override
  String get widgetsPageCheckingSupport =>
      'সরাসরি যোগ করা যায় কি না দেখা হচ্ছে';

  @override
  String get widgetsPageOneTap => 'এক চাপে উইজেট যোগ করুন';

  @override
  String get widgetsPageManualNeeded => 'নিজে যোগ করতে হবে';

  @override
  String get widgetsPageCheckingDescription =>
      'লঞ্চার আর উইজেটের বর্তমান অবস্থা দেখা হচ্ছে।';

  @override
  String get widgetsPageOneTapDescription =>
      'যোগ করার বোতাম চাপলে Android নিশ্চিত করতে বলবে, সেখানে Add চাপুন।';

  @override
  String get widgetsPageManualDescription =>
      'এই ফোনের লঞ্চারে সরাসরি উইজেট যোগ করা যায় না। নিচের নিয়মে নিজে যোগ করুন।';

  @override
  String get widgetsPageAvailableDescription =>
      'কোনটি যোগ করা আছে দেখুন, অথবা দরকারি উইজেট সরাসরি যোগ করুন।';

  @override
  String widgetsPageBrandSetupTitle(String brand) {
    return '$brand ফোনে উইজেটের বিশেষ অনুমতি';
  }

  @override
  String widgetsPageBrandSetupDescription(String brand) {
    return 'আপনার $brand ফোনে পপআপ আর সরাসরি উইজেট যোগ করার জন্য দরকারি সেটিং।';
  }

  @override
  String get widgetsPageManualSetupDescription =>
      'সরাসরি যোগ না হলে বা লঞ্চার সমর্থন না করলে এই নিয়মে যোগ করুন।';

  @override
  String get widgetsPageManualStep1 =>
      'ফোনের হোম স্ক্রিনের খালি জায়গায় কিছুক্ষণ চেপে ধরুন।';

  @override
  String get widgetsPageManualStep2 => 'উইজেট বা Add widgets অপশন খুলুন।';

  @override
  String get widgetsPageManualStep3 =>
      'Islamic Amal Tracker বেছে নিয়ে দরকারি উইজেটটি টেনে আনুন।';

  @override
  String get widgetsPageManualStep4 =>
      'তথ্য পুরোনো দেখালে নিচের রিফ্রেশ বোতাম চাপুন।';

  @override
  String get widgetsPageRefreshButton => 'উইজেটের তথ্য ও অবস্থা রিফ্রেশ করুন';

  @override
  String get settingsCheckingStatus => 'দেখা হচ্ছে…';

  @override
  String get widgetsPageAdded => 'যোগ করা আছে';

  @override
  String get widgetsPageNotAdded => 'যোগ করা হয়নি';

  @override
  String get widgetsPageUseManual => 'নিজে যোগ করুন';

  @override
  String get widgetsPageAddAnother => 'আরেকটি যোগ করুন';

  @override
  String get widgetsPageAddToHome => 'হোম স্ক্রিনে যোগ করুন';

  @override
  String get permissionsPageLocationOff => 'লোকেশন বন্ধ';

  @override
  String get permissionsPageAllowFromSettings => 'সেটিংস থেকে অনুমতি দিন';

  @override
  String get permissionsPagePermissionNeeded => 'অনুমতি দরকার';

  @override
  String get permissionsPageSubtitle =>
      'অ্যালার্ম, নোটিফিকেশন, ব্যাকগ্রাউন্ড আর লোকেশনের অনুমতি দেখুন';

  @override
  String get permissionsPageAlarmDescription =>
      'স্ট্রং অ্যালার্ম আর রিমাইন্ডার ঠিকমতো বাজার জন্য দরকারি Android সেটিং।';

  @override
  String permissionsPageBrandGuideTitle(String brand) {
    return '$brand ফোনের বিশেষ অনুমতি';
  }

  @override
  String permissionsPageBrandGuideDescription(String brand) {
    return 'আপনার $brand ফোনে পপআপ, অটো-স্টার্ট আর ব্যাটারি সেটিংয়ের নির্দেশিকা।';
  }

  @override
  String get permissionsPageLocationDescription =>
      'সঠিক নামাজের সময় হিসাবের জন্য লোকেশন চালু রাখা আর অনুমতি দেওয়া দরকার।';

  @override
  String get permissionsPageTurnOnLocation => 'লোকেশন চালু করুন';

  @override
  String get permissionsPageAllow => 'অনুমতি দিন';

  @override
  String get permissionsPageSeparateTitle => 'ফিচারের সেটিং আলাদা থাকবে';

  @override
  String get permissionsPageSeparateDescription =>
      'এই পাতায় শুধু ফোনের অনুমতি আর নির্ভরযোগ্যতা দেখায়। রিমাইন্ডার বানাতে বা বদলাতে রিমাইন্ডার পাতায় যান।';

  @override
  String get faqPageSubtitle => 'সাধারণ প্রশ্নের উত্তর';

  @override
  String contactOpenFailedCopied(String link) {
    return 'অ্যাপটি সরাসরি খোলা যায়নি। লিংকটি কপি করা হয়েছে: $link';
  }

  @override
  String get contactPageSubtitle =>
      'সমস্যা জানান, পরামর্শ দিন বা সরাসরি যোগাযোগ করুন';

  @override
  String get contactReportIssue => 'সমস্যা জানান';

  @override
  String get contactReportIssueSubtitle =>
      'WhatsApp, Facebook বা ইমেইলে সমস্যার কথা জানান';

  @override
  String get contactSendFeedback => 'মতামত ও পরামর্শ';

  @override
  String get contactSendFeedbackSubtitle =>
      'ফেসবুক গ্রুপ, পেজ বা ইমেইলে মতামত দিন';

  @override
  String get contactUs => 'যোগাযোগ করুন';

  @override
  String get contactReportIssuePageSubtitle =>
      'কোনো সমস্যা বা ত্রুটি সরাসরি আমাদের জানান';

  @override
  String get contactReportIssueBody =>
      'আমরা আপনার মতামতকে গুরুত্ব দিই এবং আপনাকে সবচেয়ে ভালো অভিজ্ঞতা দিতে চেষ্টা করি। অ্যাপ ব্যবহারের সময় কোনো সমস্যা বা ত্রুটি পেলে বিস্তারিত লিখে স্ক্রিনশট বা ভিডিওসহ জানান। এতে সমস্যাটি দ্রুত খুঁজে বের করে ঠিক করা সহজ হয়।\n\nঅ্যাপকে আরও ভালো করতে সাহায্য করার জন্য ধন্যবাদ। জাযাকাল্লাহু খাইরান!';

  @override
  String get webGuideTitle => 'ব্যবহারের নিয়ম (পুরো গাইড)';

  @override
  String get webGuideSubtitle => 'ছবিসহ ধাপে ধাপে, ওয়েবসাইটে · PDF-ও আছে';

  @override
  String get homeWebGuideTitle => 'পুরো ব্যবহারের নিয়ম এখন ওয়েবসাইটে';

  @override
  String get homeWebGuideDesc => 'ছবিসহ ধাপে ধাপে প্রতিটা পাতা, PDF-ও আছে';

  @override
  String get homeWebGuideOpen => 'গাইড খুলুন';

  @override
  String get homeWebGuideLater => 'পরে';

  @override
  String get contactWhatsAppTitle => 'WhatsApp';

  @override
  String get contactWhatsAppNumber => '০১৭৩০৮১৪৮৫৩';

  @override
  String get contactFacebookPageTitle => 'ফেসবুক পেজ';

  @override
  String get contactInstagramTitle => 'ইনস্টাগ্রাম';

  @override
  String get contactFacebookGroupTitle => 'ফেসবুক গ্রুপ';

  @override
  String get contactEmailTitle => 'ইমেইল';

  @override
  String get aboutWebsiteTitle => 'ওয়েবসাইট';

  @override
  String get aboutPrivacyPolicyTitle => 'গোপনীয়তা নীতি (পুরোটা)';

  @override
  String get aboutPrivacyPolicySubtitle => 'ওয়েবসাইটে পুরো নীতিটা পড়ুন';

  @override
  String get contactWhatsApp => 'WhatsApp-এ মেসেজ দিন';

  @override
  String get contactFacebookChat => 'ফেসবুক পেজে কথা বলুন';

  @override
  String get contactEmail => 'ইমেইল পাঠান';

  @override
  String get contactIssueEmailPrompt =>
      'সমস্যার বিবরণ:\n\nকীভাবে আবার ঘটে:\n\nযা হওয়ার কথা ছিল:\n\nযা হয়েছে:';

  @override
  String get contactSendFeedbackPageSubtitle =>
      'অ্যাপকে আরও ভালো করতে আপনার পরামর্শ দিন';

  @override
  String get contactSendFeedbackBody =>
      'আপনার যেকোনো গঠনমূলক পরামর্শ বা নতুন ফিচারের ভাবনা অ্যাপকে আরও সুন্দর করতে সাহায্য করবে। আপনার মূল্যবান মতামত আমাদের জানান।\n\nঅ্যাপকে আরও ভালো করতে সাহায্য করার জন্য ধন্যবাদ। জাযাকাল্লাহু খাইরান!';

  @override
  String get contactJoinFacebookGroup => 'ফেসবুক গ্রুপে যুক্ত হন';

  @override
  String get contactMessageFacebookPage => 'ফেসবুক পেজে মেসেজ দিন';

  @override
  String get contactFeedbackEmailPrompt => 'আপনার পরামর্শ বা মতামত:\n';

  @override
  String supportShareText(String url) {
    return 'Islamic Amal Tracker দিয়ে নামাজ, প্রতিদিনের আমল, জিকির, পড়া আর ইসলামি রুটিনের হিসাব রাখুন।\n$url';
  }

  @override
  String get supportLinkCopied => 'প্লে স্টোরের লিংক কপি হয়েছে।';

  @override
  String get supportStoreOpenFailed => 'প্লে স্টোর খোলা যায়নি।';

  @override
  String get supportPageSubtitle =>
      'অ্যাপটি শেয়ার করুন আর প্লে স্টোরে রেটিং দিন';

  @override
  String get supportMattersTitle => 'আপনার সহযোগিতা গুরুত্বপূর্ণ';

  @override
  String get supportMattersDescription =>
      'অ্যাপটি শেয়ার করলে আর সৎ রেটিং দিলে এটি আরও মানুষের কাছে পৌঁছায়।';

  @override
  String get supportShareSubtitle =>
      'পরিবার ও বন্ধুদের সাথে অ্যাপটি শেয়ার করুন';

  @override
  String get supportRateSubtitle => 'প্লে স্টোরে আপনার সৎ রেটিং দিন';

  @override
  String get aboutPrivacyOverviewBody =>
      '• আপনার হিসাবের ডেটা প্রথমে আপনার ফোনেই রাখা হয়।\n\n• সাইন ইন করলে সমর্থিত ডেটা ক্লাউডের সাথে সিঙ্ক হতে পারে।\n\n• পার্টনার শেয়ারিং চালু করলে শুধু নির্ধারিত সারাংশ আপনার যুক্ত পার্টনারের সাথে শেয়ার হয়।\n\n• আত্মমূল্যায়নের (Reflection) ব্যক্তিগত লেখা ফোনেই থাকে, যদি না অ্যাপের কোনো নির্দিষ্ট সিঙ্ক নিয়ম স্পষ্ট করে অন্য কিছু বলে।';

  @override
  String get aboutDeveloperName => 'সালেক বিন হোসাইন';

  @override
  String get aboutPrivacyInfoSubtitle =>
      'ফোনে রাখা ডেটা, ক্লাউড সিঙ্ক ও পার্টনার শেয়ারিং';

  @override
  String get aboutLicensesSubtitle =>
      'অ্যাপে ব্যবহৃত সফটওয়্যার প্যাকেজ ও লাইসেন্স দেখুন';

  @override
  String supportEmailCopied(String email) {
    return 'মেইল অ্যাপ খোলা যায়নি। ইমেইল ঠিকানা কপি করা হয়েছে: $email';
  }

  @override
  String get faqQ1 => 'সাইন ইন না করেও কি অ্যাপ ব্যবহার করা যাবে?';

  @override
  String get faqA1 =>
      'হ্যাঁ। অ্যাপটি ইন্টারনেট ছাড়াই চলে, তাই হিসাব রাখার মূল সব কিছু সাইন ইন ছাড়াই করা যায়। সাইন ইন করলে সমর্থিত ডেটা ক্লাউডে সিঙ্ক হয় আর নতুন ফোনে ফিরিয়ে আনা যায়।';

  @override
  String get faqQ2 => 'আমার ডেটা কোথায় রাখা হয়?';

  @override
  String get faqA2 =>
      'হিসাবের ডেটা প্রথমে ফোনের নিজস্ব ডেটাবেসে রাখা হয়। সাইন ইন করা থাকলে সমর্থিত ডেটা পরে ক্লাউডের সাথে সিঙ্ক হতে পারে।';

  @override
  String get faqQ3 => 'অ্যালার্ম বা রিমাইন্ডার কাজ না করলে কী করব?';

  @override
  String get faqA3 =>
      'সেটিংস → ডিভাইস পারমিশন খুলে নোটিফিকেশন, Exact Alarm, পূর্ণ স্ক্রিন আর ব্যাটারি/অটো-স্টার্টের অবস্থা দেখুন। রিমাইন্ডার বানানো বা সময় বদলানো রিমাইন্ডার পাতা থেকে করুন।';

  @override
  String get faqQ4 => 'লোকেশনের অনুমতি কেন দরকার?';

  @override
  String get faqA4 =>
      'আপনার এলাকার সঠিক নামাজের সময় হিসাবের জন্য লোকেশন ব্যবহার হয়। নামাজের সেটিংসে নিজে থেকে বা হাতে লোকেশন বেছে নেওয়া যায়।';

  @override
  String get faqQ5 => 'কত দিন আগের হিসাব বদলানো যায়?';

  @override
  String get faqA5 =>
      'দৈনিক আমল, জিকির, পড়া ও আত্মমূল্যায়নে আজসহ শেষ ৭ দিনের হিসাব বদলানো যায়। ভবিষ্যতের দিন বা এর আগের হিসাব বদলানো যায় না।';

  @override
  String get faqQ6 => 'হোম স্ক্রিনের উইজেট হালনাগাদ না হলে কী করব?';

  @override
  String get faqA6 =>
      'সেটিংস → হোম স্ক্রিন উইজেট থেকে রিফ্রেশ বোতাম চাপুন। তারপরও না হলে ব্যাটারির সীমা আর ব্যাকগ্রাউন্ডের অনুমতি দেখুন।';

  @override
  String get faqQ7 => 'পার্টনার শেয়ারিংয়ে কী শেয়ার হয়?';

  @override
  String get faqA7 =>
      'শুধু এই ফিচারের জন্য নির্ধারিত সারাংশ আর পরিসংখ্যান যুক্ত পার্টনারের সাথে শেয়ার হয়। আত্মমূল্যায়নের ব্যক্তিগত লেখা নিজে থেকে প্রকাশ করা হয় না।';

  @override
  String get widgetsPagePrayerWidget => 'নামাজের উইজেট';

  @override
  String get widgetsPageAmalWidget => 'দৈনিক আমলের উইজেট';

  @override
  String get widgetsPageDhikrWidget => 'জিকিরের উইজেট';

  @override
  String get widgetsPageAvailable => 'যেসব উইজেট আছে';

  @override
  String get settingsDeviceFallback => 'ডিভাইস';

  @override
  String get widgetsPageManualSetupTitle => 'নিজে উইজেট যোগ করার নিয়ম';

  @override
  String get permissionsPageReady => 'ঠিক আছে';

  @override
  String get permissionsPageAlarmTitle => 'অ্যালার্ম ও নোটিফিকেশন ঠিকমতো আসা';

  @override
  String get permissionsPagePrayerLocation => 'নামাজের সময়ের জন্য লোকেশন';

  @override
  String get permissionsPageLocationAccess => 'লোকেশনের অনুমতি';

  @override
  String get faqSectionTitle => 'সাধারণ প্রশ্ন';

  @override
  String get supportActionsTitle => 'যেভাবে সাহায্য করবেন';

  @override
  String get supportShareTitle => 'Islamic Amal Tracker শেয়ার করুন';

  @override
  String get supportRateTitle => 'অ্যাপকে রেটিং দিন';

  @override
  String get supportCopyLinkTitle => 'অ্যাপের লিংক কপি করুন';

  @override
  String get aboutPrivacyOverviewTitle => 'গোপনীয়তার সংক্ষেপ';

  @override
  String get aboutApplicationTitle => 'অ্যাপ';

  @override
  String get aboutDeveloperTitle => 'ডেভেলপার';

  @override
  String get aboutContactDeveloper => 'ডেভেলপারের সাথে যোগাযোগ';

  @override
  String get aboutPrivacyLegalTitle => 'গোপনীয়তা ও নীতিমালা';

  @override
  String get aboutPrivacyInfoTitle => 'গোপনীয়তার তথ্য';

  @override
  String get aboutLicensesTitle => 'ওপেন সোর্স লাইসেন্স';

  @override
  String get settingsShowcaseAppearanceTitle => 'অ্যাপের থিম ও ভাষা';

  @override
  String get settingsShowcaseAppearanceDesc =>
      'পছন্দের রঙের থিম, ডার্ক মোড আর বাংলা/ইংরেজি ভাষা বদলান।';

  @override
  String get settingsShowcaseWidgetsTitle => 'হোম উইজেট ও ডিভাইস পারমিশন';

  @override
  String get settingsShowcaseWidgetsDesc =>
      'নামাজ, আমল ও জিকিরের উইজেট হোম স্ক্রিনে যোগ করুন আর ডিভাইসের অনুমতিগুলো ঠিক করুন।';

  @override
  String get widgetsPageRoutineWidget => 'আজকের রুটিনের উইজেট';

  @override
  String get widgetsPageRoutineDescription =>
      'আজকের নামাজ আর রুটিনের সময়গুলো, সাথে আমল ও জিকির দেখায়; হোম স্ক্রিন থেকেই টিক দেওয়া যায়।';

  @override
  String get phoneCheckIntro =>
      'অ্যাপ বন্ধ থাকলেও রিমাইন্ডার, অ্যালার্ম আর উইজেট যেন ঠিক সময়ে চলে, সেজন্য ফোনের এই সেটিংগুলো লাগে। যেটা বাকি, তার পাশের বোতামে চাপ দিন।';

  @override
  String get phoneCheckAllReadyTitle => 'সব ঠিক আছে';

  @override
  String get phoneCheckAllReadyBody => 'রিমাইন্ডার আর উইজেট ঠিক সময়ে চলবে।';

  @override
  String phoneCheckMissingTitle(String count) {
    return '$countটি সেটিং বাকি';
  }

  @override
  String get phoneCheckMissingBody =>
      'নিচে যেগুলোর পাশে বোতাম আছে, সেগুলো চালু করুন।';

  @override
  String get phoneCheckGroupAlerts => 'রিমাইন্ডার ও অ্যালার্ম';

  @override
  String get phoneCheckGroupBackground => 'অ্যাপ বন্ধ থাকলেও';

  @override
  String get phoneCheckGroupLocks => 'লকের জন্য';

  @override
  String get phoneCheckGroupOther => 'অন্যান্য';

  @override
  String get phoneCheckGroupMore => 'আরও';

  @override
  String get phoneCheckNotificationsTitle => 'নোটিফিকেশন';

  @override
  String get phoneCheckNotificationsNeed => 'রিমাইন্ডার দেখাতে লাগে';

  @override
  String get phoneCheckExactTitle => 'ঠিক মিনিটে অ্যালার্ম';

  @override
  String get phoneCheckExactNeed =>
      'রিমাইন্ডার বাজা আর নামাজের উইজেট বদলানো যেন ঠিক সময়ে হয়';

  @override
  String get phoneCheckFullScreenTitle => 'লক-স্ক্রিনে পুরো স্ক্রিন';

  @override
  String get phoneCheckFullScreenNeed =>
      'ফোন লক থাকলেও অ্যালার্ম আর ফুল-স্ক্রিন রিমাইন্ডার দেখাতে লাগে';

  @override
  String get phoneCheckAlarmChannelTitle => 'অ্যালার্মের নোটিফিকেশন জরুরি';

  @override
  String get phoneCheckAlarmChannelNeed =>
      'স্ট্রং অ্যালার্মের নোটিফিকেশন যেন চুপচাপ না আসে';

  @override
  String get phoneCheckAutoStartDone => 'চালু করেছেন বলে জানিয়েছেন';

  @override
  String get phoneCheckLocationNeed =>
      'নিজের জায়গা থেকে নামাজের সময় নিতে লাগে; শহর বেছে নিলে লাগে না';

  @override
  String phoneCheckBrandGuide(String brand) {
    return '$brand ফোনে ধাপে ধাপে';
  }

  @override
  String get phoneCheckReadFailed => 'ফোনের সেটিং পড়া যায়নি।';

  @override
  String get phoneCheckSeeAll => 'সব সেটিং দেখুন';

  @override
  String get profileSyncBackupTitle => 'সিঙ্ক ও ব্যাকআপ';

  @override
  String get profileSyncBackupSubtitle =>
      'এখনই সিঙ্ক করুন, আটকে গেলে আবার চেষ্টা করুন';

  @override
  String get syncNowButton => 'এখনই সিঙ্ক করুন';

  @override
  String get syncNowDone => 'সিঙ্ক হয়ে গেছে';

  @override
  String get syncNowFailed =>
      'সিঙ্ক শেষ হয়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।';

  @override
  String cloudSyncErrorLabel(String message) {
    return 'সমস্যা: $message';
  }

  @override
  String get onboardingStepGender => 'আপনি';

  @override
  String get prayerGenderTitle => 'আপনি ভাই না বোন?';

  @override
  String get prayerGenderSubtitle =>
      'নামাজের পাতা আর উইজেট এটা দেখে সাজানো হবে। পরে সেটিংসের নামাজ অংশ থেকে বদলাতে পারবেন।';

  @override
  String get prayerGenderMale => 'ভাই';

  @override
  String get prayerGenderMaleDescription =>
      'জামাতে পড়লে পুরো পয়েন্ট, একা পড়লে অর্ধেক। \"ছাড়\" থাকবে না।';

  @override
  String get prayerGenderFemale => 'বোন';

  @override
  String get prayerGenderFemaleDescription =>
      'আউয়াল ওয়াক্তে পড়লে পুরো পয়েন্ট। জামাত আর জুমু\'আ থাকবে না; \"ছাড়\" থাকবে।';

  @override
  String get prayerGenderLater => 'পরে';

  @override
  String get prayerGenderNotSet => 'বলা হয়নি';

  @override
  String get profilePrayerGenderTitle => 'নামাজের হিসাব (ভাই / বোন)';

  @override
  String get scoringAwalOnTime => 'আউয়াল ওয়াক্তে';

  @override
  String get scoringLate => 'দেরিতে (ওয়াক্তের ভেতরে)';

  @override
  String get fardTakbirUla => 'তাকবীরে উলা';

  @override
  String get fardMasbuq => 'মাসবুক';

  @override
  String get fardJamaatSplitHint =>
      'তাকবীরে উলা: প্রথম তাকবীর পেয়েছি বা কোনো রাকাত ছোটেনি · মাসবুক: অন্তত এক রাকাত ছুটেছে';

  @override
  String get jamaatSplitTitle => 'জামাতকে তাকবীরে উলা ও মাসবুকে ভাগ করুন';

  @override
  String get jamaatSplitDescription =>
      'তাকবীরে উলা (কোনো রাকাত ছোটেনি) ১ পয়েন্ট, মাসবুক (রাকাত ছুটেছে) ০.৮। উইজেটে বোতাম: তাকবীরে উলা, মাসবুক, আউয়াল।';

  @override
  String get excusedPeriodTitle => 'নামাজে ছাড়ের দিন চলছে';

  @override
  String get excusedPeriodDescription =>
      'হায়েজ বা নিফাসের দিনে চালু করুন: পাঁচ ওয়াক্তের রিমাইন্ডার বাজবে না, আর নামাজ \"ছাড়\" হিসেবে গোনা হবে। ১০ দিন পরে নিজে বন্ধ হবে।';

  @override
  String excusedPeriodOn(String days) {
    return 'চালু আছে, আরও $days দিন। শেষ হলে বন্ধ করে দিন, নইলে নিজে বন্ধ হবে।';
  }

  @override
  String get widgetFardTakbirUlaShort => 'তা';

  @override
  String get widgetFardMasbuqShort => 'মা';

  @override
  String takbirUlaCardTitle(String days, String goal) {
    return 'তাকবীরে উলা: $days/$goal দিন';
  }

  @override
  String takbirUlaCardDone(String days) {
    return 'আলহামদুলিল্লাহ! টানা $days দিন তাকবীরে উলা';
  }

  @override
  String takbirUlaCardToday(String count, String total) {
    return 'আজ: $count/$total ওয়াক্ত তাকবীরে উলা সহ';
  }

  @override
  String get takbirUlaCardRule =>
      'পাঁচ ওয়াক্তই তাকবীরে উলা সহ হলে একটা দিন গোনা হয়; একদিন বাদ পড়লে আবার শুরু।';

  @override
  String get takbirUlaCardHadith =>
      '\"যে ব্যক্তি আল্লাহর জন্য চল্লিশ দিন জামাতে তাকবীরে উলা সহ নামাজ পড়ে, তার জন্য দুটি মুক্তি লেখা হয়: জাহান্নাম থেকে মুক্তি আর নিফাক থেকে মুক্তি।\" (তিরমিযী ২৪১)';

  @override
  String get dhikrResetDone => 'গোনা ০ করা হয়েছে';

  @override
  String get dhikrResetUndo => 'ফিরিয়ে নিন';

  @override
  String routineKindAllDone(String kind) {
    return 'এই সময়ের সব $kind শেষ';
  }

  @override
  String get arabicEasyModeMinNote => 'সহজ পড়া চালু: লেখা এর চেয়ে ছোট হবে না';

  @override
  String get routinePickTimesHint => 'একাধিক সময় বাছতে পারেন';

  @override
  String get routineKindHabit => 'অভ্যাস';

  @override
  String get routineKindReflection => 'আত্মপর্যালোচনা';

  @override
  String get routineNewHabit => 'নতুন অভ্যাস';

  @override
  String get routineNewHabitHint =>
      'হাঁটা, ব্যায়াম, খাওয়া: শুধু রুটিনে দেখাবে';

  @override
  String get routineHabitName => 'অভ্যাসের নাম';

  @override
  String get routineRenameItem => 'নাম বদলান';

  @override
  String get routineChangeTimes => 'সময় বদলান';

  @override
  String get routineMoveToHabit => 'অভ্যাসে সরান';

  @override
  String get routineMoveToAmal => 'আমলে ফেরান';

  @override
  String get routineMovedToHabit => 'অভ্যাসে সরানো হলো: এখন শুধু রুটিনে দেখাবে';

  @override
  String get routineMovedToAmal => 'আমলে ফেরানো হলো';

  @override
  String get routineDeleteHabit => 'অভ্যাস মুছুন';

  @override
  String routineDeleteHabitBody(String name) {
    return '$name মুছবেন? সব রুটিন সময় থেকে সরে যাবে।';
  }

  @override
  String dhikrDayTotal(String done, String target) {
    return 'আজ মোট: $done/$target';
  }

  @override
  String dhikrTapTimeFull(String time) {
    return '$time-এর সংখ্যা পূর্ণ';
  }

  @override
  String dhikrTapTimeFullNext(String time, String next, String clock) {
    return '$time-এর সংখ্যা পূর্ণ · পরের সময় $next $clock';
  }

  @override
  String dhikrTapNotStarted(String time, String clock) {
    return '$time-এর সময় এখনো আসেনি · শুরু $clock';
  }

  @override
  String dhikrTapCountedLastNight(String time) {
    return 'গতরাতের $time-এ গোনা হলো';
  }

  @override
  String get dhikrTapAllDone => 'আজ এই জিকিরের সব সময় পূর্ণ';

  @override
  String dhikrDayTotalNoTarget(String done) {
    return 'আজ মোট: $done';
  }

  @override
  String get reminderOwnMessageTitle => 'নিজের মেসেজ (ঐচ্ছিক)';

  @override
  String get reminderOwnMessageHelp =>
      'নোটিফিকেশন আর ফুল-স্ক্রিনে এই লেখা দেখাবে। খালি রাখলে অ্যাপের মেসেজ যাবে।';

  @override
  String get reminderOwnMessageHint => 'নিজের মতো করে লিখুন';

  @override
  String get reminderOwnMessageReset => 'অ্যাপের মেসেজে ফিরুন';

  @override
  String get dhikrIntervalOwnMessage => 'নিজের মেসেজ';

  @override
  String get dhikrIntervalOwnMessageApp => 'অ্যাপের মেসেজ';

  @override
  String get dhikrIntervalOwnMessageMine => 'নিজের লেখা';

  @override
  String get routineSlotDuha => 'দুহা (চাশত)';

  @override
  String get plannerNightLastThird => 'রাতের শেষ তৃতীয়াংশ';

  @override
  String get sleepTimeQuestion => 'সাধারণত কখন ঘুমান?';

  @override
  String get sleepTimeBody =>
      '\"ঘুমানোর আগে\" সময়টা আপনার ঘুমের ৩০ মিনিট আগে বসবে। পরে রুটিন পাতা থেকে বদলাতে পারবেন।';

  @override
  String get sleepTimeOther => 'অন্য সময়';

  @override
  String get presetSunnahDhikrPack => 'সকাল-সন্ধ্যার সুন্নাহ জিকির';

  @override
  String get presetSunnahDhikrPackDescription =>
      'ফজর ও মাগরিবের পর: জাহান্নাম থেকে আশ্রয় ৭ বার, সাইয়্যেদুল ইস্তিগফার, তাহলিল ১০ বার; ফজরের পর সুবহানাল্লাহি ওয়া বিহামদিহি ১০০ বার';

  @override
  String get presetSayyidulIstighfar =>
      'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ';

  @override
  String get presetSubhanAllahiWaBihamdihi =>
      'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';

  @override
  String get presetLaIlahaIllallahWahdahu =>
      'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

  @override
  String get presetDaySunnahPack => 'দিন-রাতের সুন্নাহ আমল';

  @override
  String get presetDaySunnahPackDescription =>
      'দুহার নামাজ, এশার পর সূরা বাকারার শেষ ২ আয়াত, ঘুমানোর আগে সূরা সাজদা';

  @override
  String get presetDuhaPrayer => 'দুহার নামাজ';

  @override
  String get presetBaqarahLastTwo => 'সূরা বাকারার শেষ ২ আয়াত';

  @override
  String get presetSurahSajdah => 'সূরা সাজদা';

  @override
  String get presetAllahummaAjirni =>
      'আল্লাহুম্মা আজিরনি মিনান নার · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ';

  @override
  String get presetAllahummaAjirniNote =>
      'উচ্চারণ: আল্লাহুম্মা আজিরনি মিনান নার।\nঅর্থ: হে আল্লাহ, আমাকে জাহান্নাম থেকে রক্ষা করুন।\nফজর ও মাগরিবের পর ৭ বার (আবু দাউদ ৫০৭৯)।';

  @override
  String get presetSayyidulIstighfarNote =>
      'উচ্চারণ: আল্লাহুম্মা আনতা রাব্বি, লা ইলাহা ইল্লা আনতা, খালাকতানি ওয়া আনা আবদুকা, ওয়া আনা আলা আহদিকা ওয়া ওয়াদিকা মাসতাতাতু, আউযু বিকা মিন শাররি মা সানাতু, আবুউ লাকা বিনিমাতিকা আলাইয়া, ওয়া আবুউ লাকা বিযাম্বি, ফাগফিরলি, ফাইন্নাহু লা ইয়াগফিরুয যুনুবা ইল্লা আনতা।\nঅর্থ: হে আল্লাহ, আপনি আমার রব, আপনি ছাড়া কোনো ইলাহ নেই। আপনি আমাকে সৃষ্টি করেছেন, আমি আপনার বান্দা। সাধ্যমতো আপনার অঙ্গীকার ও প্রতিশ্রুতির উপর আছি। আমার কাজের মন্দ থেকে আপনার আশ্রয় চাই। আমার উপর আপনার নিয়ামত স্বীকার করি, আমার গুনাহও স্বীকার করি। তাই আমাকে ক্ষমা করুন, আপনি ছাড়া কেউ গুনাহ ক্ষমা করে না।\nসকালে ও সন্ধ্যায় (বুখারি ৬৩০৬)।';

  @override
  String get presetLaIlahaIllallahWahdahuNote =>
      'উচ্চারণ: লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু লা শারিকা লাহু, লাহুল মুলকু ওয়া লাহুল হামদু, ওয়া হুয়া আলা কুল্লি শাইয়িন কাদির।\nঅর্থ: আল্লাহ ছাড়া কোনো ইলাহ নেই, তিনি একক, তাঁর কোনো শরিক নেই। রাজত্ব তাঁরই, প্রশংসাও তাঁরই, আর তিনি সব কিছুর উপর ক্ষমতাবান।\nফজর ও মাগরিবের পর ১০ বার।';

  @override
  String get presetSubhanAllahiWaBihamdihiNote =>
      'উচ্চারণ: সুবহানাল্লাহি ওয়া বিহামদিহি।\nঅর্থ: আল্লাহ পবিত্র, আর সব প্রশংসা তাঁরই।\nদিনে ১০০ বার (বুখারি ৬৪০৫)।';

  @override
  String get presetTahajjudTwoRakah => 'তাহাজ্জুদ ২ রাকাত';

  @override
  String get plannerTemplateAmalTitle => 'সাথে যোগ হবে এই আমল';

  @override
  String get plannerTemplateAmalBody =>
      'প্রতিটা নিজের রুটিনের সময়ে বসবে। যেগুলো আগে থেকে আছে সেগুলো নতুন করে আসবে না, শুধু না-থাকা সময়গুলো যোগ হবে।';

  @override
  String get plannerTemplateAmalAddTimes => 'আগে থেকেই আছে · সময় যোগ হবে';

  @override
  String plannerTemplateAddAll(String count) {
    return '$countটা যোগ করুন';
  }

  @override
  String plannerTemplateAddedAll(String count) {
    return '$countটা যোগ হয়েছে';
  }

  @override
  String get duaIsDhikrCountThere => 'এটা জিকির পাতায় আছে, সেখানে গুনে নিন।';

  @override
  String duaIsDhikrTimesSet(String times) {
    return 'এটা জিকির পাতায় আগে থেকেই আছে, সেখানেই সময় বসানো হলো: $times';
  }

  @override
  String duaIsAmalTimesSet(String times) {
    return 'এটা আমল পাতায় আগে থেকেই আছে, সেখানেই সময় বসানো হলো: $times';
  }

  @override
  String get presetAllAlreadyAdded => 'সব আগে থেকেই আছে';

  @override
  String routineMoreTimes(String count) {
    return 'আরও সময় ($count)';
  }

  @override
  String get routineFewerTimes => 'কম দেখান';

  @override
  String get dhikrCountEachTime => 'প্রতিবার কতবার';

  @override
  String get dhikrCountPerDay => 'দিনে কতবার';

  @override
  String dhikrDayTotalTimesFormula(String times, String count, String total) {
    return '$timesটা সময় × $count = দিনে $total বার';
  }

  @override
  String dhikrDayTotalFromTimes(String total) {
    return 'দিনে মোট $total বার';
  }

  @override
  String get dhikrOwnCountTitle => 'কোনো সময়ে আলাদা সংখ্যা (অপশনাল)';

  @override
  String get dhikrOwnCountField => 'আলাদা হলে';

  @override
  String onboardingStarterPresetShort(String count) {
    return '$countটি আমল, নিজ নিজ সময়ে';
  }

  @override
  String get onboardingStarterManualShort => 'খালি ট্র্যাকার';

  @override
  String get onboardingPresetDayTitle => 'আপনার দিনটা এমন হবে';

  @override
  String onboardingPresetDaySummary(String items, String times) {
    return '$itemsটি · $timesটি সময়ে';
  }

  @override
  String get onboardingPresetPerTimeNote => 'সংখ্যাগুলো প্রতিবারের।';

  @override
  String onboardingSleepBeforeNote(String items, String from, String to) {
    return '\"ঘুমানোর আগে\" ($items) বসবে $from থেকে $to।';
  }

  @override
  String get onboardingSettingsTitle => 'আপনার সেটিংস';

  @override
  String get onboardingSettingsLater => 'পরে বদলানো যাবে';

  @override
  String duaInRoutine(String times) {
    return 'রুটিনে আছে: $times';
  }

  @override
  String get authResendEmail => 'আবার পাঠান';

  @override
  String authResendIn(String seconds) {
    return '$seconds সেকেন্ড পর আবার পাঠাতে পারবেন';
  }

  @override
  String get authResendSent =>
      'আবার পাঠানো হয়েছে। ইনবক্স আর স্প্যাম ফোল্ডার দেখুন।';

  @override
  String authConfirmEmailSentTo(String email) {
    return '$email ঠিকানায় একটি কনফার্মেশন লিংক পাঠানো হয়েছে। লিংকে চাপুন, তারপর লগইন করুন।';
  }

  @override
  String get authConfirmedSignIn => 'কনফার্ম করেছি, লগইন করুন';

  @override
  String get authEmailNotConfirmedResendHint =>
      'কনফার্মেশন মেইল পাননি? আবার পাঠিয়ে নিন।';

  @override
  String get resetLinkSameDeviceNote =>
      'যে ফোন থেকে রিসেট চেয়েছেন, সেই ফোনেই লিংকটি খুলুন। একাধিক মেইল এলে সবশেষেরটির লিংক কাজ করবে।';

  @override
  String get authNoAccountPrompt => 'অ্যাকাউন্ট নেই?';

  @override
  String get authInvalidCredentialsHint =>
      'এই ইমেইলে আগে কখনো অ্যাকাউন্ট না খুলে থাকলে এখনই খুলে নিন। খোলা থাকলে পাসওয়ার্ড দেখে নিন বা রিসেট করুন।';

  @override
  String get authCreateAccountWithEmail => 'এই ইমেইলে নতুন অ্যাকাউন্ট খুলুন';

  @override
  String get authHaveAccountPrompt => 'আগে থেকেই অ্যাকাউন্ট আছে?';

  @override
  String get passwordUpdatedSignedIn =>
      'আপনি এখন নতুন পাসওয়ার্ড দিয়ে লগইন অবস্থায় আছেন।';

  @override
  String get signingOut => 'সাইন আউট হচ্ছে…';

  @override
  String get signOutRecoveryTitle => 'সাইন আউট শেষ হয়নি';

  @override
  String get signOutRecoveryBody =>
      'আগের সাইন আউট মাঝপথে থেমে গিয়েছিল। আপনার তথ্য নিরাপদ রাখতে আগে এটা শেষ করুন।';

  @override
  String get signOutRecoveryRetry => 'সাইন আউট শেষ করুন';

  @override
  String get signOutRecoveryRecoverHint =>
      'কিছু পরিবর্তন সিঙ্ক না হয়ে থাকলে আগের অ্যাকাউন্টে আবার লগইন করুন, পরিবর্তনগুলো রক্ষা পাবে।';

  @override
  String get signOutRecoveryRecoverButton => 'আগের অ্যাকাউন্টে লগইন';

  @override
  String get signOutRecoveryStillPending =>
      'কিছু পরিবর্তন এখনো আগের অ্যাকাউন্টের। নিচে সেই অ্যাকাউন্টে লগইন করুন।';

  @override
  String get signOutRecoveryWrongAccount => 'আগের অ্যাকাউন্টেই লগইন করতে হবে।';

  @override
  String get signOutRecoveryCheckFailed => 'সাইন আউটের অবস্থা দেখা যায়নি।';

  @override
  String get signOutRecoveryCheckAgain => 'আবার দেখুন';

  @override
  String get signOutSyncingFirst => 'সাইন আউটের আগে বাকি পরিবর্তন সিঙ্ক হচ্ছে…';

  @override
  String get easyReadingLocksNote =>
      'সহজে পড়ার মোড চালু, তাই লেখা মোটা আর লাইনের ফাঁক খোলা থাকছে। বদলাতে চাইলে মোডটি বন্ধ করুন।';

  @override
  String get showcaseGoalsTabsTitle => 'রুটিনের তিন ভাগ';

  @override
  String get showcaseGoalsTabsDesc =>
      '\"আজ\"-এ দিনের রুটিন, \"লক্ষ্য\"-এ বড় লক্ষ্য আর কাজ, \"সময়\"-এ কোথায় কত সময় গেল।';

  @override
  String get showcaseGoalsFocusTitle => 'ফোকাস টাইমার';

  @override
  String get showcaseGoalsFocusDesc =>
      '\"ফোকাস শুরু\" চাপলে টাইমার চলে আর সময়টা কোনো কাজ বা লক্ষ্যের হিসাবে জমা হয়। \"ফোকাসের হিসাব\"-এ আগের সব ফোকাস।';

  @override
  String get showcaseGoalsActionsTitle => 'লক্ষ্য আর কাজ যোগ করুন';

  @override
  String get showcaseGoalsActionsDesc =>
      'নিজের লক্ষ্য বানান বা তৈরি লক্ষ্য থেকে বেছে নিন, তারপর ছোট কাজে ভাগ করে দিন ও রুটিনের সময়ের সাথে জুড়ে দিন। সপ্তাহ শেষে \"সাপ্তাহিক হিসাব\"-এ ফিরে দেখুন।';

  @override
  String get showcaseTimePeriodTitle => 'দিন, সপ্তাহ, মাস';

  @override
  String get showcaseTimePeriodDesc =>
      'কোন সময়ের হিসাব দেখবেন বেছে নিন; তীর দিয়ে আগের দিনে বা সপ্তাহে যান।';

  @override
  String get showcaseTimeTilesTitle => 'ফোকাসের সময় আর ধারা';

  @override
  String get showcaseTimeTilesDesc =>
      'এই সময়ে কতক্ষণ ফোকাস করলেন, পরিকল্পনার সাথে মিলিয়ে, আর টানা কত দিন ফোকাস চলছে।';

  @override
  String get showcaseTimeScoreTitle => 'রুটিন ও সময়';

  @override
  String get showcaseTimeScoreDesc =>
      'আজকের রুটিনের কতটা হলো আর রুটিনের সময়গুলো কেমন কাটল, এক নজরে।';

  @override
  String get showcaseTimeCategoriesTitle => 'বিভাগ ধরে সময়';

  @override
  String get showcaseTimeCategoriesDesc =>
      'পড়াশোনা, কাজ, ইবাদতের মতো বিভাগে কত সময় গেল। \"দৈনিক লক্ষ্য\"-এ প্রতিটা বিভাগের জন্য দিনে কতক্ষণ চান ঠিক করুন।';

  @override
  String get showcaseDhikrRemSwitchTitle => 'দরুদ রিমাইন্ডার';

  @override
  String get showcaseDhikrRemSwitchDesc =>
      'চালু থাকলে ফজরের পর থেকে ঘুমের সময় পর্যন্ত কিছুক্ষণ পর পর দরুদ পড়ার কথা মনে করিয়ে দেয়। নিচে ইস্তিগফারেরও একই রকম আলাদা রিমাইন্ডার আছে।';

  @override
  String get showcaseDhikrRemBothTitle => 'একসাথে দেখে নিন';

  @override
  String get showcaseDhikrRemBothDesc =>
      'এক মিনিট পরে দরুদ আর ইস্তিগফারের রিমাইন্ডার একসাথে আসবে। ফোন লক করে রাখলে পুরো স্ক্রিনে কেমন দেখায় তাও দেখবেন।';

  @override
  String get showcaseDhikrRemEveryTitle => 'কত পর পর';

  @override
  String get showcaseDhikrRemEveryDesc =>
      'কতক্ষণ পর পর মনে করাবে বেছে নিন, বা নিজে মিনিট লিখে দিন। নামাজের ওয়াক্ত শুরুর ১০ মিনিটের মধ্যে রিমাইন্ডার আসে না।';

  @override
  String get showcaseDhikrRemUntilTitle => 'কখন পর্যন্ত';

  @override
  String get showcaseDhikrRemUntilDesc =>
      'রাতে কোন সময়ের পর আর রিমাইন্ডার আসবে না, সাধারণত আপনার ঘুমের সময়।';

  @override
  String get showcaseDhikrRemQuietTitle => 'যে সময় চান না';

  @override
  String get showcaseDhikrRemQuietDesc =>
      'অফিস, ক্লাস বা দুপুরের ঘুমের মতো সময় যোগ করুন; তখন রিমাইন্ডার চুপ থাকবে।';

  @override
  String get showcaseDhikrRemCountTitle => '\"পড়েছি\" আর দিনের হিসাব';

  @override
  String get showcaseDhikrRemCountDesc =>
      'রিমাইন্ডারে \"পড়েছি\" চাপলে কতবার যোগ হবে। নিচে দিনের হিসাব: কয়টা রিমাইন্ডার × এত বার; জিকির পাতায় দরুদ এই লক্ষ্যেই গোনা হয়।';

  @override
  String get showcaseDhikrRemPreviewTitle => 'দেখে নিন';

  @override
  String get showcaseDhikrRemPreviewDesc =>
      'এখনই একটা দরুদ রিমাইন্ডার দেখিয়ে দেয়, যাতে বুঝতে পারেন কেমন আসবে।';

  @override
  String get showcaseSalahLockIntroDesc =>
      'নামাজের সময় কিছুক্ষণ বাছাই করা অ্যাপগুলো খুললে লক স্ক্রিন আসে, যাতে আগে নামাজ পড়ে নেন। এখান থেকে চালু করুন।';

  @override
  String get showcaseSalahLockWhenDesc =>
      'কোন কোন নামাজে লক হবে, আর ওয়াক্ত শুরু বা জামাতের কতক্ষণ আগে থেকে কতক্ষণ থাকবে।';

  @override
  String get showcaseFocusLockIntroDesc =>
      'পড়াশোনা বা কাজের সময় মনোযোগ নষ্ট করা অ্যাপগুলো লক থাকে। এখান থেকে চালু করুন।';

  @override
  String get showcaseFocusLockWhenDesc =>
      'ফোকাস টাইমার চলার সময়, আর চাইলে রুটিনের নির্দিষ্ট কিছু সময়ে, টাইমার চলুক বা না চলুক।';

  @override
  String get showcaseSleepLockIntroDesc =>
      'রাতে ঠিক করা সময় থেকে ফজর পর্যন্ত বাছাই করা অ্যাপ লক থাকে, যাতে সময়মতো ঘুমান আর ফজরে ওঠেন।';

  @override
  String get showcaseSleepLockWhenDesc =>
      'লক কখন শুরু হবে, আর ফজর পর্যন্ত নাকি নির্দিষ্ট সময় পর্যন্ত থাকবে।';

  @override
  String get showcaseDailyLimitIntroDesc =>
      'কোন অ্যাপ দিনে কতক্ষণ চালাবেন ঠিক করুন। সময় শেষ হওয়ার ৫ মিনিট আগে জানায়, শেষ হলে লক স্ক্রিন আসে।';

  @override
  String get showcaseDailyLimitTotalDesc =>
      'সব সময়-নষ্টের অ্যাপ মিলিয়ে দিনে মোট কত সময়, তার একটা সীমা।';

  @override
  String get showcaseDailyLimitAppsDesc =>
      'আলাদা আলাদা অ্যাপের জন্য নিজের সীমা যোগ করুন।';

  @override
  String get showcaseStrictPermissionsDesc =>
      'লক কাজ করতে ফোনের দুটো অনুমতি লাগে: কোন অ্যাপ চলছে জানা আর তার উপর লক স্ক্রিন দেখানো। বাকি থাকলে এখান থেকে দিন।';

  @override
  String get showcaseStrictDifficultyDesc =>
      'জরুরি দরকারে লক খুলতে কতটা বাধা থাকবে: নরম, মাঝারি বা কঠিন। কঠিন রাখলে বন্ধ করতে কিছুক্ষণ অপেক্ষা করতে হয়।';

  @override
  String get showcaseStrictAppsDesc =>
      'কোন অ্যাপগুলো লক হবে বেছে নিন; সময় নষ্ট করে এমন অ্যাপ আগে থেকে বাছাই করা থাকে।';

  @override
  String get showcaseLocksSalahDesc =>
      'নামাজের সময় বাছাই করা অ্যাপ লক। পাশের সুইচে চালু/বন্ধ, নামে চাপলে বিস্তারিত।';

  @override
  String get showcaseLocksFocusDesc =>
      'পড়াশোনা বা কাজের সময়, ফোকাস টাইমারের সাথে, মনোযোগ নষ্টের অ্যাপ লক।';

  @override
  String get showcaseLocksSleepDesc =>
      'রাতে ঘুমের সময় থেকে ফজর পর্যন্ত অ্যাপ লক।';

  @override
  String get showcaseLocksDailyDesc => 'কোন অ্যাপ দিনে কতক্ষণ চলবে, তার সীমা।';

  @override
  String get showcaseLocksPermissionsDesc =>
      'সব লকের জন্য এই অনুমতিগুলো লাগে। সবুজ টিক মানে দেওয়া আছে; না থাকলে \"দিন\" চাপুন।';

  @override
  String get appGuideTourRoutineGoals => 'রুটিন: লক্ষ্য';

  @override
  String get appGuideTourRoutineTime => 'রুটিন: সময় ও ফোকাস';

  @override
  String get appGuideTourDhikrReminders => 'দরুদ ও ইস্তিগফার রিমাইন্ডার';

  @override
  String get appGuideReadGuide => 'গাইড পড়ুন';

  @override
  String get reflectionMoodRequired => 'আজকের মেজাজ বাছাই করুন';

  @override
  String get reflectionMistakeRequired => 'ভুল বা গুনাহটা লিখুন';

  @override
  String get reflectionSaved => 'সংরক্ষিত হয়েছে';

  @override
  String get reflectionDeleted => 'মুছে ফেলা হয়েছে';

  @override
  String get reflectionShowMore => 'আরও দেখুন';

  @override
  String get reflectionSaveChanges => 'পরিবর্তন সংরক্ষণ করুন';

  @override
  String get reflectionEditingEntry => 'আগের এন্ট্রি সম্পাদনা করছেন';

  @override
  String get reflectionShortNoteOptional => 'সংক্ষিপ্ত নোট (ঐচ্ছিক)';

  @override
  String get reflectionTooOldToChange =>
      '৭ দিনের বেশি পুরোনো, তাই শুধু মুছে ফেলা যাবে।';

  @override
  String get reflectionChangeFailed =>
      'পরিবর্তন সেভ হয়নি। শুধু শেষ ৭ দিনের এন্ট্রি বদলানো যায়।';

  @override
  String get reflectionDaySavedNote =>
      'এই দিনের মুহাসাবাহ সেভ করা আছে। বদলে আবার সেভ করলে এটাই আপডেট হবে।';

  @override
  String get reflectionUpdateMuhasabah => 'মুহাসাবাহ আপডেট করুন';

  @override
  String get homeSignInTitle => 'আপনার হিসাব ব্যাকআপ রাখুন';

  @override
  String get homeSignInDesc =>
      'সাইন ইন করলে ফোন বদলালে বা অ্যাপ আবার ইনস্টল করলেও আমলের হিসাব হারাবে না';

  @override
  String get homeSignInAction => 'সাইন ইন';

  @override
  String get batteryUnrestrictedHint =>
      'রিমাইন্ডার যেন ঠিক সময়ে বাজে, এই অ্যাপের ব্যাটারি ব্যবহার Unrestricted (বাধাহীন) করে দিন, অথবা এর ব্যাটারি অপটিমাইজেশন বন্ধ করুন।';

  @override
  String routineStickyTitle(String time, String range) {
    return 'এখন: $time ($range)';
  }

  @override
  String routineStickyLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি কাজ বাকি';
  }

  @override
  String get routineStickyEmpty => 'এই সময়ের কাজ চালিয়ে যান';

  @override
  String get routineStickyChannel => 'রুটিন চলছে';

  @override
  String get routineStickyChannelDescription =>
      'যেসব রুটিন সময়ে চালু করেছেন, সেই সময় চলার পুরোটা জুড়ে থাকে';

  @override
  String get routineStickyTimeOn => 'এই সময় চলার পুরোটা নোটিফিকেশন রাখুন';

  @override
  String get routineStickyTimeOff => 'এই সময় চলার নোটিফিকেশন বন্ধ করুন';

  @override
  String get routineSupportTitle => 'রুটিন সাপোর্ট';

  @override
  String get routineSupportHint =>
      'প্রতিটা সময় শুরু হলে নোটিফিকেশন, চলার পুরোটা জুড়ে থাকে, সাথে সম্পন্ন বোতাম; বাকি থাকা কাজ একসাথে দেখায়, নতুন করে সাজানো যায়';

  @override
  String get routineSupportDone => 'সম্পন্ন ✓';

  @override
  String routineSupportMissedTitle(String count) {
    return '$countটা কাজ বাকি রয়ে গেল';
  }

  @override
  String get routineSupportReplan => 'সাজিয়ে দাও';

  @override
  String get routineSupportSkipAll => 'আজ সব বাদ';

  @override
  String routineSupportSummaryTitle(String done, String total) {
    return 'আজ $totalটার মধ্যে $doneটা হয়েছে';
  }

  @override
  String get routineSupportSummaryAllDone =>
      'মাশাআল্লাহ! আজকের রুটিনের সব কাজ হয়েছে';

  @override
  String get routineSupportLater => 'বাকিগুলো কাল';

  @override
  String routineSupportSummaryLabel(String time) {
    return 'দিনের শেষে হিসাব: $time';
  }

  @override
  String get routineSupportSummaryHint => 'দিন কেমন গেল, বাকিগুলো কালকে';

  @override
  String get routineSupportSummaryChange => 'হিসাবের সময় বদলান';

  @override
  String get routineSupportReplanTitle => 'বাকি কাজগুলো সাজান';

  @override
  String get routineSupportAllNow => 'এখনই শুরু, একটার পর একটা';

  @override
  String get routineSupportFreeSlots => 'আজ পরে, ফাঁকা সময়ে';

  @override
  String get routineSupportAllTomorrow => 'সব কালকে';

  @override
  String get routineSupportDidIt => 'করেছি ✓';

  @override
  String get routineSupportDoNow => 'এখন করব';

  @override
  String get routineSupportSkipToday => 'আজ বাদ';

  @override
  String get routineSupportNoRoom => 'আজ জায়গা নেই';

  @override
  String get routineSupportConfirm => 'এভাবে সাজাও';

  @override
  String get routineSupportNothingLeft => 'সব ঠিকঠাক, কিছু বাকি নেই';

  @override
  String get presetThreeQuls => 'তিন কুল (ইখলাস, ফালাক, নাস)';

  @override
  String get presetThreeQulsNote =>
      'সূরা ইখলাস, ফালাক আর নাস একসাথে একবার পড়লে এক গণনা।\nসকাল ও সন্ধ্যায় ৩ বার (আবু দাউদ ৫০৮২)।';

  @override
  String get presetBismillahilladhi =>
      'বিসমিল্লাহিল্লাজি লা ইয়াদুররু · بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ';

  @override
  String get presetBismillahilladhiNote =>
      'উচ্চারণ: বিসমিল্লাহিল্লাজি লা ইয়াদুররু মাআসমিহি শাইউন ফিল আরদি ওয়ালা ফিস সামায়ি ওয়া হুয়াস সামিউল আলিম।\nঅর্থ: আল্লাহর নামে, যাঁর নামের সাথে আসমান ও জমিনে কোনো কিছুই ক্ষতি করতে পারে না, আর তিনি সর্বশ্রোতা, সর্বজ্ঞ।\nসকাল ও সন্ধ্যায় ৩ বার (তিরমিজি ৩৩৮৮)।';

  @override
  String get presetHasbiyallahu =>
      'হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া · حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ';

  @override
  String get presetHasbiyallahuNote =>
      'উচ্চারণ: হাসবিয়াল্লাহু লা ইলাহা ইল্লা হুয়া, আলাইহি তাওয়াক্কালতু ওয়া হুয়া রাব্বুল আরশিল আজিম।\nঅর্থ: আল্লাহই আমার জন্য যথেষ্ট, তিনি ছাড়া কোনো ইলাহ নেই, তাঁর উপরই ভরসা করেছি, আর তিনি মহান আরশের রব।\nসকাল ও সন্ধ্যায় ৭ বার (আবু দাউদ ৫০৮১)।';

  @override
  String get challengeNiyamahWeek1 => 'নিয়ামাহ আমল চ্যালেঞ্জ · সপ্তাহ ১';

  @override
  String challengeStartsOn(String date) {
    return 'শুরু $date। আমলগুলো এখনই শুরু করতে পারেন।';
  }

  @override
  String get challengeEndedNote =>
      'চ্যালেঞ্জ শেষ। অংশ নেওয়ার জন্য জাযাকাল্লাহু খাইরান।';

  @override
  String get challengeJoin => 'যোগ দিন';

  @override
  String get challengeSignInToJoin => 'যোগ দিতে সাইন ইন করুন';

  @override
  String get challengeIntro =>
      'দিনে কমপক্ষে ১০০ বার ইস্তিগফার আর ১০০ বার দরুদ (যেকোনো সময়, যত খুশি), সকাল-সন্ধ্যায় তিন কুল আর ৩টা দোয়া, টানা ৫ দিন।';

  @override
  String get challengeJoinTitle => 'চ্যালেঞ্জে যোগ দিন';

  @override
  String get challengeJoinBody =>
      'নিচের জিকিরগুলো আপনার জিকির পাতায় আর মিসওয়াক আমল পাতায় বসে যাবে। যেটা আগে থেকে আছে সেটা দুইবার হবে না; তার লক্ষ্য কম হলে শুধু বাড়বে।';

  @override
  String get challengeConsent =>
      'যোগ দিলে এই নাম আর চ্যালেঞ্জের দিনগুলোর ইস্তিগফার, দরুদ ও সকাল-সন্ধ্যার আমলের সংখ্যা লিডারবোর্ডে সবাই দেখতে পাবে। আপনার email কেউ দেখবে না।';

  @override
  String get challengeItemPresent => 'আগে থেকেই আছে';

  @override
  String get challengeItemAdd => 'যোগ হবে';

  @override
  String get challengeJoined => 'চ্যালেঞ্জে যোগ দিয়েছেন';

  @override
  String challengeDaysDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalString দিনের $doneString দিন পূর্ণ';
  }

  @override
  String get challengeTodayLeft => 'আজ বাকি';

  @override
  String get challengeTodayDone => 'আজকের সব আমল পূর্ণ, আলহামদুলিল্লাহ';

  @override
  String challengeDayShort(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'দিন $dayString';
  }

  @override
  String get challengeJoinFailed => 'যোগ দেওয়া যায়নি, আবার চেষ্টা করুন।';

  @override
  String get challengeDetailTitle => 'চ্যালেঞ্জের হিসাব';

  @override
  String get challengeSeeDetails => 'পুরো হিসাব দেখুন';

  @override
  String get challengeDhikrHeading => 'জিকির';

  @override
  String get challengeNotStarted => 'চ্যালেঞ্জ এখনো শুরু হয়নি।';

  @override
  String get challengeDhikrTargetHeading => 'জিকির (দিনের লক্ষ্য)';

  @override
  String get challengeDayCompleteRow => 'দিন পূর্ণ';

  @override
  String get challengeRunningShort => 'চলছে';

  @override
  String get challengeTodayShort => 'আজ';

  @override
  String challengeDayRunning(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return '$dayString নম্বর দিন চলছে';
  }

  @override
  String get challengeShortIstighfar => 'ইস্তিগফার';

  @override
  String get challengeShortDurood => 'দরুদ';

  @override
  String get challengeShortThreeQuls => 'তিন কুল';

  @override
  String get challengeShortAjirni => 'আজিরনি';

  @override
  String get challengeShortBismillah => 'বিসমিল্লাহ';

  @override
  String get challengeShortHasbiyallah => 'হাসবিয়াল্লাহ';

  @override
  String challengePerDay(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'দিনে কমপক্ষে $countString বার, যত খুশি';
  }

  @override
  String challengePerMorningEvening(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সকালে ও সন্ধ্যায় $countString বার করে';
  }

  @override
  String get challengeAfterFivePrayers => '৫ ওয়াক্ত নামাজের পর';

  @override
  String get challengeHandleLabel => 'লিডারবোর্ডে আপনার নাম';

  @override
  String get challengeHandleHelper =>
      '৩-২০ অক্ষর: বাংলা বা ইংরেজি অক্ষর, সংখ্যা, _ আর . (email নয়)';

  @override
  String get challengeHandleEmpty => 'নাম লিখুন';

  @override
  String get challengeHandleInvalid =>
      '৩ থেকে ২০ অক্ষরের নাম দিন; শুধু অক্ষর, সংখ্যা, _ আর . চলবে';

  @override
  String get challengeHandleTaken =>
      'এই নামটা আগে থেকেই কেউ নিয়েছে। নাম আলাদা হতে হবে, অন্য একটা লিখুন।';

  @override
  String get challengeHandleOffline =>
      'নাম যাচাই করতে ইন্টারনেট লাগবে। সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get challengeTabMine => 'আমার হিসাব';

  @override
  String get challengeTabLeaderboard => 'লিডারবোর্ড';

  @override
  String get challengeLeaderboardTitle => 'আমল চ্যালেঞ্জ সপ্তাহ ১';

  @override
  String challengeLeaderboardSummary(int done, int days, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString/$daysString দিন পূর্ণ · মোট $totalString জিকির';
  }

  @override
  String challengeLeaderboardRank(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return '#$rankString';
  }

  @override
  String get challengeLeaderboardYou => 'আপনি';

  @override
  String challengeLeaderboardYourRank(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return 'আপনার অবস্থান: #$rankString';
  }

  @override
  String get challengeLeaderboardEmpty => 'এখনো কেউ নেই।';

  @override
  String get challengeLeaderboardError =>
      'লিডারবোর্ড আনা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।';

  @override
  String get challengeLeaderboardRetry => 'আবার চেষ্টা করুন';

  @override
  String get challengeLeaderboardNote =>
      'পূর্ণ দিন বেশি যার, সে আগে; সমান হলে মোট জিকির দেখে। গোনার কয়েক সেকেন্ড পর সংখ্যা এখানে আসে; নতুন করে দেখতে নিচে টানুন।';

  @override
  String challengeLbDayStatus(int day, int left) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);
    final intl.NumberFormat leftNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String leftString = leftNumberFormat.format(left);

    return 'আজ $dayString নম্বর দিন · $leftString দিন বাকি';
  }

  @override
  String get challengeLbLastDay => 'আজ শেষ দিন';

  @override
  String challengeLbStartsOn(String date) {
    return 'শুরু $date';
  }

  @override
  String get challengeLbEnded => 'চ্যালেঞ্জ শেষ হয়েছে';

  @override
  String get challengeLbPeople => 'জন অংশ নিচ্ছেন';

  @override
  String get challengeLbNoMissPeople => 'জন কোনো দিন বাদ দেননি';

  @override
  String get challengeLbTotalDhikr => 'মোট জিকির';

  @override
  String challengeLbFilterAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'সবাই · $countString';
  }

  @override
  String get challengeLbFilterNoMiss => 'কোনো দিন বাদ নেই';

  @override
  String get challengeLbSearch => 'নাম খুঁজুন';

  @override
  String get challengeLbSearchClear => 'খোঁজা বন্ধ';

  @override
  String get challengeLbNoMatch => 'কাউকে পাওয়া যায়নি';

  @override
  String challengeLbDays(int done, int days) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    return '$doneString/$daysString দিন';
  }

  @override
  String challengeLbRange(int from, int to, int total) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String toString = toNumberFormat.format(to);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$totalString জনের মধ্যে $fromString–$toString';
  }

  @override
  String challengeLbRangeOpen(int from, int to) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String toString = toNumberFormat.format(to);

    return '$fromString–$toString';
  }

  @override
  String challengeLbPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'পেজ $pageString';
  }

  @override
  String get challengeLbPrevious => 'আগের পেজ';

  @override
  String get challengeLbNext => 'পরের পেজ';

  @override
  String get challengeLbOrderNote =>
      'বেশি দিন পূর্ণ যার সে আগে; সমান হলে মোট জিকির দেখে। নতুন করে দেখতে নিচে টানুন।';

  @override
  String challengeLbMeTitle(String handle) {
    return 'আপনি · $handle';
  }

  @override
  String challengeLbMeLine(int done, int days, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString/$daysString দিন · $totalString জিকির';
  }

  @override
  String challengeLbMeHint(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return 'আজ পূর্ণ করলে ~#$rankString';
  }

  @override
  String get challengeLbShowMe => 'আমাকে দেখাও';

  @override
  String challengeLbRank(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return '#$rankString';
  }

  @override
  String get dhikrTapTimeOver => 'আজ এই জিকিরের সময় শেষ';

  @override
  String dhikrGateFrom(String clock) {
    return '$clock থেকে গোনা যাবে';
  }

  @override
  String dhikrGateOver(String done, String target) {
    return 'সময় শেষ · $done/$target';
  }

  @override
  String get dhikrGateOverShort => 'সময় শেষ';

  @override
  String get dhikrGateAllDone => 'আজকের সব সময় পূর্ণ';

  @override
  String get dhikrMarkDone => 'করেছিলাম';

  @override
  String get dhikrMarkDoneHint =>
      'ফোন ছাড়া পড়ে থাকলে এক চাপে পুরো সংখ্যা বসিয়ে দিন।';

  @override
  String dhikrSessionNotYet(String time, String clock) {
    return '$time শুরু হবে $clock-এ। তখন গোনা যাবে, এখন শুধু পড়ে দেখতে পারেন।';
  }

  @override
  String dhikrSessionOver(String time) {
    return '$time-এর সময় শেষ। ফোন ছাড়া পড়ে থাকলে \"করেছিলাম\" চাপুন।';
  }

  @override
  String dhikrSessionClosed(String time) {
    return '$time-এর সময় শেষ, এখন আর বদলানো যাবে না।';
  }

  @override
  String get dhikrRulesTooltip => 'জিকির গোনার নিয়ম';

  @override
  String get dhikrRulesTitle => 'জিকির গোনার নিয়ম';

  @override
  String get dhikrRulesIntro =>
      'জিকির পেজ, রুটিন আর উইজেট, সব জায়গায় একই নিয়ম। যেখান থেকেই গুনুন, গোনা একই জায়গায় যোগ হয়।';

  @override
  String get dhikrRuleTimedTitle => 'সময়ের জিকির';

  @override
  String get dhikrRuleTimedBody =>
      'যে জিকির কোনো সময়ের জন্য রাখা (ফজরের পর, মাগরিবের পর…), সেটা শুধু ওই সময় চলাকালীন গোনা যায়। কার্ডে শুধু ওই সময়ের সংখ্যা থাকে, যেমন ৩/৭।';

  @override
  String get dhikrRuleEarlyTitle => 'সময় আসার আগে';

  @override
  String get dhikrRuleEarlyBody =>
      '+ বাটন ধূসর থাকে, পাশে লেখা থাকে কখন থেকে গোনা যাবে, যেমন \"৫:৪১ PM থেকে গোনা যাবে\"।';

  @override
  String get dhikrRuleLateTitle => 'সময় পার হলে';

  @override
  String get dhikrRuleLateBody =>
      'আর গোনা যায় না। ফোন হাতে না থাকলেও যদি পড়ে থাকেন, সেদিন রাত ১২টা পর্যন্ত কার্ডের \"করেছিলাম\" চাপুন, এক চাপে পুরো সংখ্যা বসে যাবে।';

  @override
  String get dhikrRuleAnytimeTitle => 'যেকোনো সময়ের জিকির';

  @override
  String get dhikrRuleAnytimeBody =>
      'দরুদ, ইস্তিগফার বা যে জিকিরের কোনো সময় বাছাই করা নেই, সেটা সারাদিন গোনা যায়। কোনো জিকির সারাদিন গুনতে চাইলে জিকিরটা এডিট করে তার সময়গুলো তুলে দিন।';

  @override
  String get dhikrRulePastTitle => 'আগের দিন';

  @override
  String get dhikrRulePastBody => 'আগের দিনের সময়ের জিকির আর বদলানো যায় না।';

  @override
  String get dhikrRuleReminderTitle => 'দরুদ ও ইস্তিগফারের রিমাইন্ডার';

  @override
  String get dhikrRuleReminderBody =>
      'দরুদ আর ইস্তিগফারের রিমাইন্ডার শুরু থেকেই চালু থাকে, ৩০ মিনিট পর পর। নোটিফিকেশনে \"পড়েছি\" চাপুন বা কার্ডে \"+\", দুটোই একই কার্ডে সারাদিন গোনা হয়। কত পর পর, কতবার, কখন পর্যন্ত, সব বদলানো যায় কার্ডের মেনুর \"রিমাইন্ডার\" থেকে, বা সেটিংস থেকে। তাই এ দুটোর জন্য নিজে আলাদা জিকির বানানোর দরকার নেই।';

  @override
  String dhikrReminderScheduleNote(String interval, String count) {
    return '$interval পর পর $count বার';
  }

  @override
  String get dhikrAddDuroodHint =>
      'দরুদ আর ইস্তিগফার আলাদা করে যোগ করতে হবে না। এদের রিমাইন্ডার শুরু থেকেই চালু (৩০ মিনিট পর পর), প্রথমবার \"পড়েছি\" চাপলেই জিকির পেজে কার্ড চলে আসে। কত পর পর বা কতবার, বদলানো যায়।';

  @override
  String get dhikrAddDuroodHintAction => 'রিমাইন্ডার সেটিংস';

  @override
  String get challengeRulesTooltip => 'চ্যালেঞ্জের নিয়ম';

  @override
  String get challengeRulesTitle => 'চ্যালেঞ্জের নিয়ম';

  @override
  String challengeRulesIntro(String days) {
    return 'প্রতিদিনের আমলগুলো পূর্ণ করা, টানা $days দিন।';
  }

  @override
  String get challengeRuleDatesTitle => 'কবে';

  @override
  String challengeRuleDatesBody(String from, String to, String days) {
    return '$from থেকে $to, টানা $days দিন। শুরুর আগেও আমলগুলো করতে পারবেন, অভ্যাস করে নিতে পারেন; তবে চ্যালেঞ্জের হিসাব আর লিডারবোর্ড শুরু হবে $from থেকে।';
  }

  @override
  String get challengeRuleDailyTitle => 'প্রতিদিনের আমল';

  @override
  String get challengeRuleCompleteTitle => 'দিন পূর্ণ';

  @override
  String get challengeRuleCompleteBody =>
      'সবগুলো জিকির লক্ষ্য পর্যন্ত হলে দিনটা পূর্ণ হয়, \"দিন পূর্ণ\" সারিতে টিক পড়ে। একটাও বাকি থাকলে দিনটা পূর্ণ হয় না।';

  @override
  String get challengeRuleTimesTitle => 'সকাল-সন্ধ্যার জিকির';

  @override
  String get challengeRuleTimesBody =>
      'এগুলো শুধু ফজরের পর আর মাগরিবের পরের সময়ের ভেতরেই গোনা যায়, আগে বা পরে নয়। ফোন হাতে না থাকলেও পড়ে থাকলে সেদিন রাত ১২টা পর্যন্ত কার্ডের \"করেছিলাম\" চেপে পুরো সংখ্যা বসাতে পারবেন। ইস্তিগফার আর দরুদ দিনের যেকোনো সময় গোনা যায়।';

  @override
  String get challengeRuleBoardTitle => 'লিডারবোর্ড';

  @override
  String get challengeRuleBoardBody =>
      'যার পূর্ণ দিন বেশি সে আগে; সমান হলে মোট জিকির দেখে। গোনার কয়েক সেকেন্ড পর সংখ্যা লিডারবোর্ডে যায়, এর জন্য ইন্টারনেট লাগে।';

  @override
  String get challengeRuleNameTitle => 'আপনার নাম';

  @override
  String get challengeRuleNameBody =>
      'লিডারবোর্ডে সবাই আপনার বাছাই করা নাম আর সংখ্যা দেখে। আপনার email কেউ দেখে না।';

  @override
  String get challengeRuleHonestyTitle => 'নিয়ত';

  @override
  String get challengeRuleHonestyBody =>
      'অ্যাপ শুধু আপনার গোনার হিসাব রাখে, কে সত্যি পড়েছে তা যাচাই করে না। আল্লাহর সন্তুষ্টির জন্য সততার সাথে গুনুন।';

  @override
  String get challengeCardBadge => 'আমল চ্যালেঞ্জ';

  @override
  String get challengeCardLocked =>
      'এটা আমল চ্যালেঞ্জের কার্ড। চ্যালেঞ্জ শেষ না হওয়া পর্যন্ত এর সংখ্যা আর সময় বদলানো যাবে না।';

  @override
  String get challengeCardNoRemove =>
      'এটা আমল চ্যালেঞ্জের কার্ড। ১৬ ডিসেম্বর চ্যালেঞ্জ শেষ হওয়ার পর সরাতে পারবেন।';

  @override
  String get challengeTodayDhikrButton => 'আজকের জিকির';

  @override
  String get challengeTodayDhikrTitle => 'আজকের চ্যালেঞ্জ জিকির';

  @override
  String get challengeTodayDhikrHint =>
      'সকাল-সন্ধ্যার ৪টা জিকির শুধু ফজরের পর আর মাগরিবের পরের সময়ে গোনা যায়। সময় পেরিয়ে গেলে রাত ১২টা পর্যন্ত \"করেছিলাম\" চাপুন। ইস্তিগফার আর দরুদ সারাদিন যত খুশি।';

  @override
  String get challengeTodayDhikrEmpty =>
      'চ্যালেঞ্জের কার্ডগুলো এখনো পাওয়া যায়নি। একটু পরে আবার খুলুন।';

  @override
  String get challengeRuleCardsTitle => 'কোন কার্ড গোনা হয়';

  @override
  String get challengeRuleCardsBody =>
      'শুধু চ্যালেঞ্জে যোগ দেওয়ার সময় বসা ৬টা কার্ড গোনা হয়, কার্ডে \"আমল চ্যালেঞ্জ\" লেখা থাকে। নিজের বানানো অন্য কার্ড চ্যালেঞ্জে গোনা হয় না।\n• ইস্তিগফার আর দরুদ: ১০০ হলে দিনের লক্ষ্য পূর্ণ, তারপরও যত খুশি গুনতে পারবেন। দরুদ-ইস্তিগফার রিমাইন্ডারে \"পড়েছি\" চাপলেও এই কার্ডেই যোগ হয়।\n• সকাল-সন্ধ্যার ৪টা জিকির: প্রতি ওয়াক্তে সংখ্যা ঠিক করা (সকালে ২০, সন্ধ্যায় ২০), এর বেশি গোনা হয় না।';

  @override
  String get appUpdateTitle => 'নতুন আপডেট এসেছে';

  @override
  String get appUpdateBody =>
      'অ্যাপের নতুন সংস্করণ এসেছে। সব কিছু ঠিকমতো চলতে এখনই আপডেট করে নিন।';

  @override
  String get appUpdateNow => 'আপডেট করুন';

  @override
  String get appUpdateLater => 'পরে';

  @override
  String get alarmGuardSection => 'অ্যালার্ম';

  @override
  String get alarmGuardTitle => 'কড়া অ্যালার্ম';

  @override
  String get alarmGuardSwitch => 'কড়া অ্যালার্ম সুরক্ষা';

  @override
  String get alarmGuardSubtitle =>
      'মিশন শেষ না করে বাজতে থাকা অ্যালার্ম থেকে পালানো যাবে না';

  @override
  String get alarmGuardWhatTitle => 'মিশনসহ অ্যালার্ম বাজার সময়';

  @override
  String get alarmGuardWhatReboot =>
      'ফোন বন্ধ বা রিস্টার্ট করলেও লাভ নেই: ফোন চালু করে আনলক করলেই অ্যালার্ম আবার বাজবে (৩ ঘণ্টা পর্যন্ত)।';

  @override
  String get alarmGuardWhatVolume =>
      'ভলিউম কমানো যাবে না। অ্যালার্ম অন্তত ৮০% এ বাজবে, শেষ হলে আপনার আগের ভলিউম ফিরে আসবে।';

  @override
  String get alarmGuardWhatPower =>
      'পাওয়ার মেনু খুললেই বন্ধ হয়ে যাবে, তাই সেখান থেকে ফোন বন্ধ করা যাবে না (অ্যাক্সেসিবিলিটি অনুমতি লাগবে)।';

  @override
  String get alarmGuardWhatUninstall =>
      'অ্যাপ uninstall বা force stop করা যাবে না, Settings-এ এই অ্যাপের পেজ খুললেই বন্ধ হবে (ডিভাইস অ্যাডমিন আর অ্যাক্সেসিবিলিটি লাগবে)।';

  @override
  String get alarmGuardLimits =>
      'শুধু মিশনসহ অ্যালার্ম সুরক্ষিত থাকে, আর বাজা শুরুর পর সর্বোচ্চ ৩০ মিনিট। জোর করে রিস্টার্ট (পাওয়ার আর ভলিউম চেপে ধরা) বা safe mode কোনো অ্যাপই আটকাতে পারে না; তখন ফোন চালু হলে অ্যালার্ম আবার বাজবে। লক স্ক্রিন থেকে জরুরি কল সবসময় করা যাবে।';

  @override
  String get alarmGuardAccessibilityTitle => 'পাওয়ার মেনু ও সেটিংস পাহারা';

  @override
  String get alarmGuardAccessibilityNeed =>
      'Accessibility-তে “আমল ট্র্যাকার কড়া অ্যালার্ম ও কনটেন্ট ফিল্টার” চালু করুন';

  @override
  String get alarmGuardAdminTitle => 'Uninstall আটকানো';

  @override
  String get alarmGuardAdminNeed => 'ঐচ্ছিক: ডিভাইস অ্যাডমিন চালু করুন';

  @override
  String get alarmGuardAdminRemove => 'বন্ধ করুন';

  @override
  String alarmGuardMissingCount(String count) {
    return '$countটি অনুমতি বাকি';
  }

  @override
  String get alarmGuardDisclosureTitle =>
      'কড়া অ্যালার্মের জন্য অ্যাক্সেসিবিলিটি';

  @override
  String get alarmGuardDisclosureBody =>
      'আমল ট্র্যাকার Android-এর অ্যাক্সেসিবিলিটি সার্ভিস শুধু কড়া অ্যালার্ম সুরক্ষার জন্য ব্যবহার করে, আর শুধু মিশনসহ অ্যালার্ম বাজার সময় (সর্বোচ্চ ৩০ মিনিট)।\n\nতখন এটা:\n• পাওয়ার মেনু বন্ধ করে দেয়,\n• Settings-এ এই অ্যাপের পেজ (App info, force stop, uninstall), এই অ্যাপ uninstall করার ডায়ালগ আর ডিভাইস অ্যাডমিন বন্ধ করার স্ক্রিন-লক প্রম্পট বন্ধ করে দেয়,\n• ভলিউম বাটন উপেক্ষা করে,\nতারপর আবার অ্যালার্ম দেখায়।\n\nএই স্ক্রিনগুলো চিনতে শুধু পাওয়ার মেনু, Settings, প্যাকেজ ইনস্টলার আর হোম স্ক্রিনের ডায়ালগের শিরোনাম ও বাটনের লেখা পড়ে। এর জন্য অন্য কোনো অ্যাপ পড়ে না, আর কিছুই সেভ করা বা কোথাও পাঠানো হয় না। (কনটেন্ট ফিল্টার একই সার্ভিস ব্যবহার করে শুধু আপনি চালু করলে, আর সেখানে আলাদা করে জানিয়ে দেয়।)\n\nএখান থেকে বা Android-এর Accessibility সেটিংস থেকে যেকোনো সময় বন্ধ করা যায়।';

  @override
  String get alarmGuardDisclosureAgree => 'রাজি, এগিয়ে যান';

  @override
  String get alarmGuardDisclosureDecline => 'এখন না';

  @override
  String get contentFilterSection => 'সুরক্ষা';

  @override
  String get contentFilterTitle => 'কনটেন্ট ফিল্টার';

  @override
  String get contentFilterSubtitle =>
      'অশ্লীল সাইট ব্লক, জোর করে SafeSearch, ছোট ভিডিওতে সীমা';

  @override
  String get contentFilterIntro =>
      'ফ্রি, আর আপনার ফোনেই চলে। শুধু ওয়েবসাইটের নাম (DNS) ফিল্টারের ভেতর দিয়ে যায়: একটা ফ্যামিলি DNS সার্ভিস (Cloudflare for Families, ব্যাকআপ হিসেবে CleanBrowsing) অশ্লীল আর ক্ষতিকর সাইট ব্লক করে, আর Google, Bing ও YouTube নিরাপদ মোডে থাকে। বাকি সব ইন্টারনেট আগের মতোই সরাসরি যায়, তাই কিছু ধীর হয় না।';

  @override
  String get contentFilterDnsSwitch => 'অশ্লীল সাইট ব্লক করুন';

  @override
  String get contentFilterDnsHint => 'সব browser আর অ্যাপে কাজ করে';

  @override
  String get contentFilterSafeSearch =>
      'Google, Bing ও DuckDuckGo-তে SafeSearch';

  @override
  String get contentFilterYoutubeTitle => 'YouTube Restricted Mode';

  @override
  String get contentFilterYoutubeOff => 'বন্ধ';

  @override
  String get contentFilterYoutubeModerate => 'মাঝারি';

  @override
  String get contentFilterYoutubeStrict => 'কড়া';

  @override
  String get contentFilterYoutubeHint =>
      'মাঝারি মোডে বেশিরভাগ প্রাপ্তবয়স্ক ভিডিও লুকানো থাকে, লেকচার আর পড়ার ভিডিও চলে। কড়া মোডে আরও অনেক কিছু লুকায়, অনেক সাধারণ ভিডিওও।';

  @override
  String get contentFilterShortsTitle => 'ছোট ভিডিও';

  @override
  String get contentFilterShortsHint =>
      'YouTube Shorts, Instagram Reels, TikTok, Likee, Snack Video';

  @override
  String get contentFilterShortsOff => 'চালু থাকবে';

  @override
  String get contentFilterShortsBlock => 'বন্ধ';

  @override
  String get contentFilterShortsLimit => 'দৈনিক সীমা';

  @override
  String contentFilterShortsMinutes(String minutes) {
    return 'দিনে $minutes মিনিট';
  }

  @override
  String contentFilterShortsToday(String minutes) {
    return 'আজ: $minutes মিনিট';
  }

  @override
  String get contentFilterKeywords => 'খারাপ শব্দের সার্চ ব্লক করুন';

  @override
  String get contentFilterKeywordsHint =>
      'Chrome, Samsung Internet, Firefox, Opera, Edge, Brave ইত্যাদিতে, বাংলা আর ইংরেজিতে';

  @override
  String get contentFilterNeedsAccessibility =>
      'ছোট ভিডিও আর সার্চের জন্য নিচের অ্যাক্সেসিবিলিটি অনুমতি লাগবে।';

  @override
  String get contentFilterAccessibilityTitle => 'অ্যাক্সেসিবিলিটি';

  @override
  String get contentFilterAccessibilityNeed =>
      'Accessibility-তে “আমল ট্র্যাকার কড়া অ্যালার্ম ও কনটেন্ট ফিল্টার” চালু করুন';

  @override
  String get contentFilterStatusTitle => 'অবস্থা';

  @override
  String get contentFilterRunning => 'ফিল্টার চলছে';

  @override
  String get contentFilterStopped =>
      'ফিল্টার চলছে না। আবার চালু করতে ট্যাপ করুন।';

  @override
  String get contentFilterOtherVpn =>
      'অন্য একটা VPN চালু, তাই ফিল্টার বন্ধ হয়ে গেছে। একসাথে একটাই VPN চলতে পারে।';

  @override
  String get contentFilterSelfTestFailed =>
      'এই ফোনে ফিল্টার চালু থাকলে ইন্টারনেট চলছিল না, তাই ফিল্টার নিজে থেকে বন্ধ হয়ে গেছে। আবার চেষ্টা করতে ট্যাপ করুন।';

  @override
  String get contentFilterSelfTestToast =>
      'ফিল্টার বন্ধ হয়ে গেছে: চালু থাকলে এই ফোনে ইন্টারনেট চলছিল না।';

  @override
  String contentFilterBlockedToday(String count) {
    return 'আজ ব্লক হয়েছে: $countটি';
  }

  @override
  String get contentFilterAlwaysOnTitle => 'রিস্টার্টের পরও চালু রাখুন';

  @override
  String get contentFilterAlwaysOnBody =>
      'Android-এর VPN সেটিংসে আমল ট্র্যাকারের পাশের গিয়ার আইকনে ট্যাপ করে “Always-on VPN” চালু করুন। তাহলে Android নিজেই ফিল্টার চালু রাখবে।';

  @override
  String get contentFilterOpenVpnSettings => 'VPN সেটিংস খুলুন';

  @override
  String get contentFilterPrivateDnsTitle => 'বাড়তি স্তর: Private DNS';

  @override
  String get contentFilterPrivateDnsBody =>
      'এই অ্যাপ ছাড়াও Android নিজে ফিল্টার করতে পারে। Settings → Network & internet (Samsung-এ: Connections → More connection settings) → Private DNS-এ গিয়ে “Private DNS provider hostname” বেছে লিখুন:';

  @override
  String get contentFilterPrivateDnsCopy => 'কপি';

  @override
  String get contentFilterPrivateDnsCopied => 'কপি হয়েছে';

  @override
  String get contentFilterPrivateDnsOpen => 'সেটিংস খুলুন';

  @override
  String get contentFilterPrivateDnsFamily =>
      'Private DNS: ফ্যামিলি ফিল্টার বসানো আছে';

  @override
  String contentFilterPrivateDnsOther(String host) {
    return 'Private DNS-এ অন্য একটা সার্ভার ($host) বসানো। ফিল্টারের বদলে ওটা ব্যবহার হয়; উপরের host লিখুন বা Private DNS “Automatic” করুন।';
  }

  @override
  String get contentFilterHardHint =>
      'কঠিন (মেন্টরসহ): Settings-এ এই অ্যাপের পেজ, uninstall আর অন্য VPN-এর প্রম্পট বন্ধ থাকে। কিছু বন্ধ করতে আগে ৫ মিনিট অপেক্ষা করতে হয়, আর মেন্টর সেটা দেখতে পান।';

  @override
  String get contentFilterLimits =>
      'কোনো ফিল্টারই সব আটকাতে পারে না, আর কেউ চাইলে এড়ানোর উপায় খুঁজে নিতে পারে (safe mode, অন্য ফোন)। এটা একটা শক্ত সাহায্য, নিশ্চয়তা নয়।';

  @override
  String get contentFilterVpnDisclosureTitle => 'VPN সম্পর্কে';

  @override
  String get contentFilterVpnDisclosureBody =>
      'Android জিজ্ঞেস করবে আমল ট্র্যাকারকে VPN চালু করতে দেবেন কিনা। এটা এই ফোনের ভেতরের একটা ফিল্টার, কোনো সার্ভার নয়: শুধু ওয়েবসাইটের নাম (DNS প্রশ্ন) এর ভেতর দিয়ে একটা ফ্যামিলি DNS সার্ভিসে (Cloudflare for Families, CleanBrowsing) যায়। বাকি ইন্টারনেট ছোঁয়া হয় না, পড়া হয় না, কোথাও পাঠানো হয় না, আর কোনো বিজ্ঞাপন ব্লক বা বদলানো হয় না। শুধু দিনে কয়টা নাম ব্লক হলো সেই সংখ্যা ফোনে থাকে।\n\nএকসাথে একটাই VPN চলতে পারে।';

  @override
  String get contentFilterA11yDisclosureTitle =>
      'কনটেন্ট ফিল্টারের জন্য অ্যাক্সেসিবিলিটি';

  @override
  String get contentFilterA11yDisclosureBody =>
      'ছোট ভিডিও আর ব্লক করা সার্চ বন্ধ করতে আমল ট্র্যাকার Android-এর অ্যাক্সেসিবিলিটি সার্ভিস ব্যবহার করে (কড়া অ্যালার্মেরটাই)। তখন এটা:\n• YouTube, Instagram আর TikTok-এর মতো অ্যাপে ছোট ভিডিওর স্ক্রিন (তার id দিয়ে) খোঁজে, আর সেটা বন্ধ করে বা মিনিট গোনে,\n• browser-এর ঠিকানার ঘর পড়ে, ঠিকানা বা সার্চে ব্লক করা শব্দ থাকলে পেজটা বন্ধ করে,\n• মেন্টরসহ কঠিন মোডে Settings-এ এই অ্যাপের পেজ আর অন্য VPN-এর প্রম্পট বন্ধ করে।\n\nআর কিছুই পড়ে না। শুধু আজকের ছোট ভিডিওর মিনিট আর ব্লক হওয়া পেজের সংখ্যা ফোনে রাখে, কোথাও কিছু পাঠায় না। এখান থেকে বা Android-এর Accessibility সেটিংস থেকে যেকোনো সময় বন্ধ করা যায়।';

  @override
  String get contentFilterVpnDenied =>
      'VPN-এর অনুমতি দেওয়া হয়নি, তাই ফিল্টার বন্ধ থাকল।';

  @override
  String get contentFilterChannel => 'কনটেন্ট ফিল্টার';

  @override
  String get contentFilterNotificationTitle => 'কনটেন্ট ফিল্টার চালু';

  @override
  String get contentFilterNotificationBody =>
      'অশ্লীল সাইট ব্লক আর SafeSearch চালু আছে।';

  @override
  String get contentFilterSessionName => 'আমল ট্র্যাকার ফিল্টার';

  @override
  String get contentFilterShortsBlockedToast =>
      'আমল ট্র্যাকারে ছোট ভিডিও বন্ধ করা আছে।';

  @override
  String get contentFilterShortsLimitToast => 'আজকের ছোট ভিডিওর সময় শেষ।';

  @override
  String get contentFilterKeywordToast =>
      'কনটেন্ট ফিল্টার এই সার্চ ব্লক করেছে।';

  @override
  String get mentorAlertFilterOff => 'কনটেন্ট ফিল্টার বন্ধ করেছে';

  @override
  String get settingsPrayerTrackingSubtitle =>
      'নামাজের পাতা, উইজেট আর রিমাইন্ডার এটা দেখে সাজানো হয়';

  @override
  String get settingsHowToUseTitle => 'কীভাবে ব্যবহার করবেন';

  @override
  String get settingsHowToUseSubtitle => 'ভিডিও গাইড আর ওয়েবসাইটের পুরো নিয়ম';

  @override
  String get locksPermissionsAllGiven => 'দুটো অনুমতিই দেওয়া আছে';

  @override
  String get reminderMoreOptions => 'আরও অপশন';

  @override
  String get reminderMoreOptionsAlarmHint =>
      'পরে মনে করানো, রিংটোন, মিশন, নিজের মেসেজ';

  @override
  String get reminderMoreOptionsAlarmOnlyHint => 'পরে মনে করানো, রিংটোন, মিশন';

  @override
  String get reminderMoreOptionsMessageHint => 'নিজের মেসেজ';

  @override
  String get quickActionsArrange => 'সাজান';

  @override
  String get quickActionsArrangeTitle => 'দ্রুত প্রবেশ সাজান';

  @override
  String get quickActionsArrangeHint =>
      'কোনটা দেখাবে তা চালু বা বন্ধ করুন, টেনে ক্রম বদলান।';

  @override
  String get quickActionsArrangeReset => 'আগের মতো করুন';

  @override
  String get quickActionsArrangeDone => 'ঠিক আছে';

  @override
  String get quickFocusLabel => 'ফোকাস টাইমার';

  @override
  String get quickKazaLabel => 'কাজা হিসাব';

  @override
  String get quickJamaatLabel => 'জামাতের সময়';

  @override
  String get quickReadingLabel => 'কুরআন ও পড়া';

  @override
  String quickStatusLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি বাকি';
  }

  @override
  String get quickStatusAllDone => 'সব শেষ';

  @override
  String get quickStatusNothing => 'এখনো কিছু নেই';

  @override
  String quickStatusOn(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countStringটি চালু';
  }

  @override
  String get quickStatusWritten => 'আজ লেখা হয়েছে';

  @override
  String get quickStatusNotWritten => 'আজ লেখা বাকি';

  @override
  String quickStatusToday(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'আজ $percentString%';
  }

  @override
  String get quickStatusRunning => 'চলছে';

  @override
  String quickStatusMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return 'আজ $minutesString মিনিট';
  }

  @override
  String get quickStatusStart => 'শুরু করুন';

  @override
  String get quickStatusKaza => 'বাকি নামাজ';

  @override
  String quickStatusJamaatSet(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString ওয়াক্ত দেওয়া';
  }

  @override
  String get quickStatusJamaatNone => 'সময় দিন';

  @override
  String get quickStatusDua => 'দৈনিক দোয়া';

  @override
  String get quickStatusFriends => 'একসাথে আমল';

  @override
  String get dhikrCardTitle => 'দরুদ ও ইস্তিগফার';

  @override
  String dhikrCardToday(int count, int target) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'আজ $countString/$targetString বার';
  }

  @override
  String dhikrCardTodayCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'আজ $countString বার';
  }

  @override
  String get dhikrCardOff => 'রিমাইন্ডার বন্ধ';

  @override
  String get dhikrCardPausedToday => 'আজকের জন্য বন্ধ';

  @override
  String dhikrCardDurood(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'দরুদ +$countString';
  }

  @override
  String dhikrCardIstighfar(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ইস্তিগফার +$countString';
  }

  @override
  String dhikrCardAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString যোগ হয়েছে';
  }

  @override
  String get dhikrCardNotAdded => 'যোগ করা গেল না';

  @override
  String get dhikrCardSwitch => 'দরুদ ও ইস্তিগফারের রিমাইন্ডার';

  @override
  String get morePageSubtitle => 'অ্যাপের সব অংশ এক জায়গায়';

  @override
  String get moreGroupWorship => 'ইবাদত';

  @override
  String get moreGroupDay => 'দিন সাজানো';

  @override
  String get moreGroupProgress => 'হিসাব ও সঙ্গী';

  @override
  String get moreGuestName => 'অতিথি';

  @override
  String get moreGuestHint => 'সাইন ইন করলে ব্যাকআপ থাকবে';

  @override
  String get moreProfileHint => 'প্রোফাইল ও সিঙ্ক';

  @override
  String get quickStatusReading => 'আজকের পড়া';

  @override
  String get quickFriendsLabel => 'বন্ধুদের সাথে';

  @override
  String statsTakbirUlaStreak(String days, String goal) {
    return 'টানা $days/$goal দিন';
  }

  @override
  String statsTakbirUlaPrayers(String count, String total) {
    return '$count/$total ওয়াক্ত তাকবীরে উলা সহ';
  }

  @override
  String statsTakbirUlaFullDays(String days, String total) {
    return '$total দিনের মধ্যে $days দিন পাঁচ ওয়াক্তই';
  }

  @override
  String get quranSurahsTab => 'সূরা';

  @override
  String get quranJuzTab => 'পারা';

  @override
  String get quranBookmarksTab => 'বুকমার্ক';

  @override
  String get quranSearchHint =>
      'সূরা, ২:২৫৫, পৃষ্ঠা ৩০২, আরবি শব্দ বা অর্থের শব্দ (যেমন ধৈর্য)';

  @override
  String get quranContinueReading => 'পড়া চালিয়ে যান';

  @override
  String get quranStartReading => 'কুরআন পড়া শুরু করুন';

  @override
  String get quranStartReadingHint =>
      'আল-ফাতিহা থেকে শুরু করুন। পরের বার যেখানে থেমেছিলেন, সেখান থেকেই খুলবে।';

  @override
  String quranSurahAyah(String surah, String ayah) {
    return '$surah, আয়াত $ayah';
  }

  @override
  String quranSurahName(String name) {
    return 'সূরা $name';
  }

  @override
  String quranAyahCount(String count) {
    return '$count আয়াত';
  }

  @override
  String get quranMakki => 'মাক্কী';

  @override
  String get quranMadani => 'মাদানী';

  @override
  String quranJuzNumber(String number) {
    return 'পারা $number';
  }

  @override
  String quranPageNumber(String number) {
    return 'পৃষ্ঠা $number';
  }

  @override
  String quranHizbNumber(String number) {
    return 'হিযব $number';
  }

  @override
  String quranHizbQuarter(String number, String fraction) {
    return 'হিযব $number, $fraction';
  }

  @override
  String quranJuzStart(String surah, String ayah) {
    return 'শুরু: $surah, আয়াত $ayah';
  }

  @override
  String get quranGoToPage => 'পৃষ্ঠায় যান';

  @override
  String get quranGoToPageHint => '১ থেকে ৬০৪';

  @override
  String get quranOpen => 'খুলুন';

  @override
  String get quranInvalidPage => '১ থেকে ৬০৪-এর মধ্যে একটা পৃষ্ঠা লিখুন।';

  @override
  String get quranSajdaHint => 'সিজদার আয়াত';

  @override
  String get quranBookmarkAdd => 'বুকমার্ক করুন';

  @override
  String get quranBookmarkRemove => 'বুকমার্ক সরান';

  @override
  String get quranBookmarkAdded => 'বুকমার্ক করা হয়েছে';

  @override
  String get quranBookmarkRemoved => 'বুকমার্ক সরানো হয়েছে';

  @override
  String get quranBookmarkEdit => 'নাম আর রঙ';

  @override
  String get quranBookmarkLabelHint => 'নাম (ইচ্ছা হলে)';

  @override
  String get quranBookmarksEmpty =>
      'এখনো কোনো বুকমার্ক নেই। কোনো আয়াতে লম্বা চাপ দিয়ে বুকমার্ক করুন।';

  @override
  String get quranCopyAyah => 'কপি করুন';

  @override
  String get quranCopied => 'আয়াত কপি হয়েছে';

  @override
  String get quranCopySource => 'উৎস: Tanzil.net';

  @override
  String get quranReaderSettings => 'পড়ার সেটিংস';

  @override
  String get quranReaderFontNote =>
      'এগুলো শুধু কুরআনে। দোয়ার পাতা Settings-এর \"লেখা ও পড়া\" মেনে চলে।';

  @override
  String get quranPreviousSurah => 'আগের সূরা';

  @override
  String get quranNextSurah => 'পরের সূরা';

  @override
  String get quranAcknowledgements => 'কৃতজ্ঞতা';

  @override
  String get quranAcknowledgementsSubtitle =>
      'কুরআনের লেখা আর ফন্ট কোথা থেকে নেওয়া';

  @override
  String get quranAckTextTitle => 'কুরআনের লেখা: Tanzil Project';

  @override
  String get quranAckTextBody =>
      'আরবি লেখা (উসমানী) আর তার তথ্য (সূরা, পারা, হিযব, রুকু, মাদানী মুসহাফের ৬০৪ পৃষ্ঠা আর সিজদার জায়গা) Tanzil Project থেকে নেওয়া। লেখা হুবহু রাখা হয়েছে, কিছুই বদলানো হয়নি।';

  @override
  String get quranAckOpenTanzil => 'tanzil.net খুলুন';

  @override
  String get quranAckNoticeTitle => 'Tanzil-এর notice, ফাইলে যেমন আছে';

  @override
  String get quranAckDisplayNote =>
      'প্রতিটা ফন্টকে লেখা সেই রূপে দেওয়া হয় যেভাবে সে ঠিকমতো আঁকে (যেমন খাড়া জবর অক্ষরের ওপরে)। শুধু দেখানোটা বদলায়, রাখা লেখা Tanzil-এর মতোই হুবহু থাকে।';

  @override
  String get quranAckFontsTitle => 'ফন্ট';

  @override
  String get quranAckFontHafs =>
      'KFGQPC Hafs: বাদশাহ ফাহাদ কুরআন মুদ্রণ কমপ্লেক্স। বিনা মূল্যে ব্যবহার, কপি আর বিতরণ করা যায়; বিক্রি বা বদলানো যায় না।';

  @override
  String get quranAckFontOfl =>
      'Amiri Quran, Scheherazade New আর Noto Naskh Arabic: SIL Open Font License।';

  @override
  String get quranAckFontNoorehuda =>
      'Noorehuda: noorehidayat.org, app-এর সাথে বিনা মূল্যে বিতরণ করা যায়।';

  @override
  String get quranNoResults => 'কিছু পাওয়া যায়নি';

  @override
  String quranSearchAyahs(String count) {
    return 'এই শব্দ আছে এমন আয়াত ($count)';
  }

  @override
  String quranSearchShowingFirst(String count) {
    return 'প্রথম $countটা দেখানো হচ্ছে।';
  }

  @override
  String quranSearchOpenAyah(String ref) {
    return '$ref খুলুন';
  }

  @override
  String get quranLoadError => 'কুরআনের লেখা খোলা যায়নি।';

  @override
  String get quranTryAgain => 'আবার চেষ্টা করুন';

  @override
  String quranJuzPage(String juz, String page) {
    return 'পারা $juz · পৃষ্ঠা $page';
  }

  @override
  String quranAyahNumberLabel(String number) {
    return 'আয়াত $number';
  }

  @override
  String get quranFractionQuarter => '¼';

  @override
  String get quranFractionHalf => '½';

  @override
  String get quranFractionThreeQuarters => '¾';

  @override
  String quranRangeLabel(String surah, String from, String to) {
    return '$surah, আয়াত $from–$to';
  }

  @override
  String quranSearchOpenRange(String range) {
    return '$range পড়ুন';
  }

  @override
  String get quranRangeDone => 'এই অংশটা পড়া শেষ';

  @override
  String get quranRangeContinue => 'পরের আয়াত থেকে পড়ুন';

  @override
  String get quranRangeWholeSurah => 'পুরো সূরা পড়ুন';

  @override
  String get quranHomeSubtitle => 'পুরো কুরআন আরবিতে পড়ুন';

  @override
  String get quranFontKitab => 'কিতাব';

  @override
  String get quranAckFontKitab =>
      'কিতাব: Quran Academy (github.com/quranacademy/kitab-font), SIL-এর Scheherazade থেকে বানানো। SIL Open Font License 1.1।';

  @override
  String get quranStoryMode => 'স্টোরি মোড';

  @override
  String quranSearchStoryRange(String range) {
    return '$range এক-এক আয়াতে পড়ুন';
  }

  @override
  String get quranStoryHint =>
      'পরের আয়াতে যেতে ওপরে সোয়াইপ করুন বা পর্দায় চাপ দিন';

  @override
  String get quranStoryPrevious => 'আগের আয়াত';

  @override
  String get quranStoryNext => 'পরের আয়াত';

  @override
  String quranStoryNextSurah(String surah) {
    return 'পরের: $surah';
  }

  @override
  String get quranStoryAgain => 'আবার শুরু থেকে';

  @override
  String get quranStoryClose => 'বন্ধ করুন';

  @override
  String duaStoryTitle(String query) {
    return 'খোঁজা: $query';
  }

  @override
  String get duaStoryHint => 'পরের দোয়ায় যেতে ওপরে সোয়াইপ করুন';

  @override
  String get duaStoryDone => 'খোঁজায় আসা সব দোয়া দেখা শেষ';

  @override
  String get duaStoryBack => 'খোঁজায় ফিরে যান';

  @override
  String get quranPageMode => 'পৃষ্ঠা মোড';

  @override
  String get quranAyahByAyah => 'আয়াত ধরে পড়ুন';

  @override
  String quranPageOf(String page, String total) {
    return 'পৃষ্ঠা $page / $total';
  }

  @override
  String get quranFocusLine => 'যে আয়াত পড়ছি সেটা আলাদা করে দেখাও';

  @override
  String get quranFocusLineHint =>
      'ওপরের দিকের আয়াতটা হালকা রঙে থাকবে, পড়ার জায়গা হারাবে না।';

  @override
  String get quranKeepScreenOn => 'পর্দা জ্বলে থাকুক';

  @override
  String get quranKeepScreenOnHint => 'কুরআন খোলা থাকলে পর্দা নিভবে না।';

  @override
  String get quranShareImage => 'ছবি করে শেয়ার করুন';

  @override
  String get quranShare => 'শেয়ার করুন';

  @override
  String get quranShareFailed => 'ছবি বানানো গেল না, আবার চেষ্টা করুন।';

  @override
  String quranShareFooter(String app) {
    return 'কুরআনের লেখা: Tanzil.net · $app';
  }

  @override
  String quranTimeLeftSurah(String minutes) {
    return 'সূরা শেষ হতে ~$minutes মিনিট';
  }

  @override
  String quranTimeLeftJuz(String minutes) {
    return 'পারা শেষ হতে ~$minutes মিনিট';
  }

  @override
  String quranTimeLeftRange(String minutes) {
    return 'এই অংশ শেষ হতে ~$minutes মিনিট';
  }

  @override
  String quranGoBack(String place) {
    return 'ফিরে যান: $place';
  }

  @override
  String partnerAccessWhatSees(String name) {
    return '$name আপনার কী দেখবেন?';
  }

  @override
  String partnerAccessWhatYouShow(String name) {
    return 'আপনি $name-কে কী দেখাবেন?';
  }

  @override
  String get partnerAccessSummary => 'সারাংশ';

  @override
  String get partnerAccessSummaryHint => 'এখন যেমন: %, স্ট্রিক, ক্যালেন্ডার';

  @override
  String get partnerAccessFull => 'পূর্ণ';

  @override
  String get partnerAccessFullHint => 'দিন ধরে, আপনি যে অংশগুলো বাছবেন';

  @override
  String get partnerAccessPartsTitle => 'কোন অংশগুলো';

  @override
  String get partnerAccessSelectAll => 'সব বেছে নিন';

  @override
  String get partnerScopePrayer => 'নামাজ (প্রতি ওয়াক্ত)';

  @override
  String get partnerScopeJamaat => 'জামাত ও তাকবীরে উলা';

  @override
  String get partnerScopeSunnah => 'সুন্নাত ও বিতর';

  @override
  String get partnerScopeAmal => 'দৈনিক আমল';

  @override
  String get partnerScopeDhikr => 'যিকির';

  @override
  String get partnerScopeReading => 'কুরআন ও পড়া';

  @override
  String get partnerScopeKaza => 'কাযা';

  @override
  String get partnerScopeRoutine => 'প্ল্যানার ও রুটিন';

  @override
  String get partnerScopeGoals => 'লক্ষ্য ও ফোকাস';

  @override
  String get partnerAccessPrivateTitle => 'ব্যক্তিগত';

  @override
  String get partnerScopeMood => 'মুহাসাবার মুড ও আগামীকালের নিয়ত';

  @override
  String get partnerScopeMoodHint => 'চালু করলে আরেকবার নিশ্চিত করতে হবে';

  @override
  String get partnerAccessMoodConfirmTitle => 'মুড ও নিয়ত দেখাবেন?';

  @override
  String partnerAccessMoodConfirmBody(String name) {
    return '$name আপনার মুহাসাবার মুড আর আগামীকালের নিয়ত দেখবেন। নোট কখনো যাবে না।';
  }

  @override
  String get partnerAccessMoodConfirmYes => 'দেখান';

  @override
  String get partnerAccessNever =>
      'কখনো যাবে না: গুনাহের হিসাব · মুহাসাবার নোট · লোকেশন · সেটিংস · লকের কোড';

  @override
  String get partnerAccessOldDays => 'পুরনো দিনগুলো';

  @override
  String get partnerAccessFromToday => 'আজ থেকে';

  @override
  String get partnerAccessAllPast => 'আগের সবও';

  @override
  String get partnerAccessHowLong => 'কতদিন';

  @override
  String get partnerAccess7Days => '৭ দিন';

  @override
  String get partnerAccess30Days => '৩০ দিন';

  @override
  String get partnerAccessUntilStopped => 'যতদিন না বন্ধ করি';

  @override
  String get partnerAccessPickParts => 'অন্তত একটা অংশ বাছুন';

  @override
  String get partnerAccessDefaultNote =>
      'শুরুতে \"সারাংশ\" বাছা থাকে। \"পূর্ণ\" বাছলে অংশের তালিকা খোলে, সব টিক বন্ধ অবস্থায়।';

  @override
  String partnerAccessConfirmTitle(String name) {
    return '$name-কে অনুরোধ পাঠাবেন?';
  }

  @override
  String partnerAccessConfirmAcceptTitle(String name) {
    return '$name-এর অনুরোধ গ্রহণ করবেন?';
  }

  @override
  String partnerAccessConfirmChangeTitle(String name) {
    return '$name যা দেখেন, বদলাবেন?';
  }

  @override
  String partnerAccessConfirmLead(String name) {
    return '$name দিন ধরে এগুলো দেখবেন:';
  }

  @override
  String partnerAccessConfirmLeadOnAccept(String name) {
    return '$name গ্রহণ করলে তিনি দিন ধরে এগুলো দেখবেন:';
  }

  @override
  String partnerAccessConfirmFromDay(String date) {
    return 'আজ ($date) থেকে, আগের দিন নয়';
  }

  @override
  String get partnerAccessConfirmAllDays => 'আগের দিনগুলোও';

  @override
  String get partnerAccessConfirmUntil => 'যতদিন না আপনি বন্ধ করেন';

  @override
  String partnerAccessConfirmForDays(String days) {
    return '$days দিন, তারপর আবার সারাংশ';
  }

  @override
  String get partnerAccessConfirmMoodOn => 'মুহাসাবার মুড ও নিয়ত: দেখাবেন';

  @override
  String get partnerAccessConfirmMoodOff => 'মুহাসাবার মুড ও নিয়ত: দেখাবেন না';

  @override
  String partnerAccessConfirmSummary(String name) {
    return '$name শুধু সারাংশ দেখবেন: %, স্ট্রিক, ক্যালেন্ডার।';
  }

  @override
  String get partnerAccessConfirmFoot =>
      'দেখবেন না: গুনাহের হিসাব · মুহাসাবার নোট · লোকেশন · সেটিংস · লকের কোড। যেকোনো সময় বন্ধ করতে পারবেন, সঙ্গে সঙ্গে কাজ করবে।';

  @override
  String get partnerAccessBack => 'ফিরে যান';

  @override
  String get partnerAccessSend => 'পাঠান';

  @override
  String get partnerAccessSave => 'সংরক্ষণ করুন';

  @override
  String get partnerAccessAccept => 'গ্রহণ করুন';

  @override
  String get partnerAccessSendRequest => 'অনুরোধ পাঠান';

  @override
  String partnerAccessAddTitle(String name) {
    return '$name-কে অনুরোধ';
  }

  @override
  String get partnerAccessFullSubtitle => 'পূর্ণ অ্যাক্সেস: কী কী দেখবেন';

  @override
  String partnerAccessSeesAll(String count) {
    return 'সব দেখেন · $countটি অংশ';
  }

  @override
  String partnerAccessSeesSome(String count) {
    return '$countটি অংশ দেখেন';
  }

  @override
  String get partnerAccessSeesNothing => 'কিছুই দেখেন না';

  @override
  String get partnerAccessOffered => 'প্রস্তাব: পূর্ণ';

  @override
  String partnerAccessLastSeen(String time) {
    return 'শেষ দেখেছেন: $time';
  }

  @override
  String partnerAccessYouShow(String level) {
    return 'আপনি দেখান: $level';
  }

  @override
  String get partnerAccessShowsYouAll => 'আপনাকে সব দেখান';

  @override
  String partnerAccessShowsYouParts(String count) {
    return 'আপনাকে $countটি অংশ দেখান';
  }

  @override
  String get partnerAccessBothSummary => 'দুজনেই সারাংশ দেখান';

  @override
  String partnerAccessSeeDay(String name) {
    return '$name-এর দিন দেখুন';
  }

  @override
  String get partnerAccessSeeStats => 'পরিসংখ্যান দেখুন';

  @override
  String get partnerAccessMenu => 'অ্যাক্সেস';

  @override
  String partnerAccessSheetTitle(String name) {
    return '$name-এর অ্যাক্সেস';
  }

  @override
  String get partnerAccessRowSees => 'দেখেন';

  @override
  String get partnerAccessRowLastSeen => 'শেষ দেখেছেন';

  @override
  String get partnerAccessNeverSeen => 'এখনো দেখেননি';

  @override
  String get partnerAccessRowParts => 'অংশ';

  @override
  String partnerAccessPartsCount(String count) {
    return '৯টির মধ্যে $countটি';
  }

  @override
  String get partnerAccessRowMood => 'মুহাসাবার মুড ও নিয়ত';

  @override
  String get partnerAccessShown => 'দেখান';

  @override
  String get partnerAccessNotShown => 'দেখান না';

  @override
  String get partnerAccessRowFrom => 'পুরনো দিন';

  @override
  String partnerAccessFromDate(String date) {
    return '$date থেকে';
  }

  @override
  String get partnerAccessAllDays => 'সব দিন';

  @override
  String get partnerAccessRowExpiry => 'মেয়াদ';

  @override
  String partnerAccessExpiresOn(String date) {
    return '$date পর্যন্ত';
  }

  @override
  String get partnerAccessChange => 'বদলান';

  @override
  String get partnerAccessHistory => 'ইতিহাস';

  @override
  String get partnerAccessPreview => 'প্রিভিউ';

  @override
  String get partnerAccessToSummary => 'সারাংশে নামিয়ে দিন';

  @override
  String get partnerAccessStop => 'অ্যাক্সেস বন্ধ করুন';

  @override
  String partnerAccessStopNote(String name) {
    return 'বন্ধ করলে সঙ্গে সঙ্গে কাজ করে। $name যুক্ত থাকবেন, কিন্তু আর কিছুই দেখবেন না। পুরোপুরি সরাতে ⋮ মেনুর \"বিচ্ছিন্ন করুন\"।';
  }

  @override
  String partnerAccessStopConfirmTitle(String name) {
    return '$name-এর অ্যাক্সেস বন্ধ করবেন?';
  }

  @override
  String partnerAccessSummaryConfirmTitle(String name) {
    return '$name-কে শুধু সারাংশ দেখাবেন?';
  }

  @override
  String partnerAccessSummaryConfirmBody(String name) {
    return 'দিনের বিস্তারিত সঙ্গে সঙ্গে বন্ধ হবে। $name %, স্ট্রিক আর ক্যালেন্ডার দেখতে থাকবেন।';
  }

  @override
  String get partnerAccessGiveSummary => 'আবার সারাংশ দেখান';

  @override
  String get partnerAccessGiveFull => 'পূর্ণ অ্যাক্সেস দিন';

  @override
  String get partnerAccessSaved => 'সংরক্ষণ হয়েছে';

  @override
  String get partnerAccessHistoryTitle => 'দেখার ইতিহাস';

  @override
  String partnerAccessHistorySubtitle(String name) {
    return '$name কখন কী খুলেছেন';
  }

  @override
  String partnerAccessHistoryDay(String date) {
    return '$date-এর দিন';
  }

  @override
  String partnerAccessHistoryRange(String from, String to) {
    return '$from থেকে $to';
  }

  @override
  String get partnerAccessHistoryGranted => 'পূর্ণ অ্যাক্সেস দেওয়া হয়েছে';

  @override
  String get partnerAccessHistoryChanged => 'অ্যাক্সেস বদলানো হয়েছে';

  @override
  String get partnerAccessHistorySummary => 'সারাংশে নামানো হয়েছে';

  @override
  String get partnerAccessHistoryBlocked => 'অ্যাক্সেস বন্ধ করা হয়েছে';

  @override
  String get partnerAccessHistoryEmpty => 'এখনো কিছু খোলা হয়নি';

  @override
  String get partnerAccessHistoryToday => 'আজ';

  @override
  String get partnerAccessHistoryYesterday => 'গতকাল';

  @override
  String partnerAccessHistoryFoot(String name) {
    return 'শুধু সময় আর কোন দিন বা সপ্তাহ খুলেছেন, সেটুকু রাখা হয়, শেষ ৩০ দিনের। $name-এর ফোনে আপনার তথ্য জমা থাকে না।';
  }

  @override
  String partnerAccessOffersDay(String name) {
    return '$name আপনাকে তার দিন দেখাতে চান';
  }

  @override
  String get partnerAccessOfferUntilStopped => 'যতদিন না তিনি বন্ধ করেন';

  @override
  String partnerAccessOfferForDays(String days) {
    return '$days দিনের জন্য';
  }

  @override
  String partnerAccessAcceptNote(String name) {
    return 'গ্রহণ করাই সম্মতি, আলাদা কোনো কার্ড আসবে না। আপনি কী দেখাবেন সেটা আলাদা: $name পূর্ণ দিলেও আপনি সারাংশ রাখতে পারেন।';
  }

  @override
  String partnerAccessDayTitle(String name) {
    return '$name-এর দিন';
  }

  @override
  String partnerAccessReadOnly(String ago) {
    return 'শুধু দেখা যাবে, বদলানো যাবে না · শেষ আপডেট $ago';
  }

  @override
  String get partnerAccessReadOnlyNoTime => 'শুধু দেখা যাবে, বদলানো যাবে না';

  @override
  String get partnerAccessTabDay => 'দিন';

  @override
  String get partnerAccessTabWeek => 'সপ্তাহ ও মাস';

  @override
  String get partnerAccessTileQuran => 'কুরআন';

  @override
  String partnerAccessMinutes(String count) {
    return '$count মি.';
  }

  @override
  String get partnerAccessNotCounted => 'হিসাবে নেই';

  @override
  String partnerAccessSunnahLine(String done, String total) {
    return 'সুন্নাত $done/$total রাকাত';
  }

  @override
  String get partnerAccessWitrDone => 'বিতর পড়েছেন';

  @override
  String get partnerAccessWitrNotDone => 'বিতর পড়া হয়নি';

  @override
  String get partnerAccessLateMadeUp => 'পরে আদায়';

  @override
  String get partnerAccessOnTimeAlone => 'একা, সময়মতো';

  @override
  String get partnerAccessHabits => 'অভ্যাস';

  @override
  String get partnerAccessSkipped => 'বাদ';

  @override
  String partnerAccessFocusMinutes(String count) {
    return 'ফোকাস $count মিনিট';
  }

  @override
  String partnerAccessGoalTasks(String done, String total) {
    return '$done/$totalটি কাজ';
  }

  @override
  String get partnerAccessTodayTasks => 'দিনের কাজ';

  @override
  String partnerAccessKazaLeft(String count) {
    return 'কাযা বাকি $count ওয়াক্ত';
  }

  @override
  String partnerAccessKazaToday(String count) {
    return 'এই দিনে আদায় $count';
  }

  @override
  String get partnerAccessMoodTitle => 'মুহাসাবা';

  @override
  String partnerAccessMoodLabel(String mood) {
    return 'মুড: $mood';
  }

  @override
  String partnerAccessIntentionLabel(String text) {
    return 'আগামীকালের নিয়ত: $text';
  }

  @override
  String partnerAccessMoodNotShared(String name) {
    return 'মুহাসাবা: $name শেয়ার করেননি। চালু করলে এখানে শুধু মুড আর আগামীকালের নিয়ত দেখাবে, নোট কখনো না।';
  }

  @override
  String partnerAccessLockedDay(String date, String name, String from) {
    return '$date শেয়ার করা হয়নি। $name $from থেকে দেখাচ্ছেন।';
  }

  @override
  String partnerAccessRevoked(String name) {
    return '$name এখন আর দিনের বিস্তারিত দেখাচ্ছেন না।';
  }

  @override
  String get partnerAccessOffline => 'অনলাইনে এলে দেখা যাবে।';

  @override
  String get partnerAccessLoadError => 'লোড করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get partnerAccessRetry => 'আবার চেষ্টা করুন';

  @override
  String get partnerAccessWeekPrayers => 'এই সপ্তাহের নামাজ';

  @override
  String get partnerAccessMonthTitle => 'এই মাসের দিনগুলো';

  @override
  String get partnerAccessLegendNotShared => 'শেয়ার হয়নি';

  @override
  String get partnerAccessThisWeek => 'এই সপ্তাহ';

  @override
  String get partnerAccessInARow => 'টানা';

  @override
  String partnerAccessDays(String count) {
    return '$count দিন';
  }

  @override
  String get partnerAccessInJamaat => 'জামাতে';

  @override
  String partnerAccessPreviewTitle(String name) {
    return 'প্রিভিউ: $name ঠিক এভাবে দেখবেন';
  }

  @override
  String get partnerAccessNotSharing =>
      'এই বন্ধু দিনের বিস্তারিত দেখাচ্ছেন না।';

  @override
  String get partnerAccessBlockedError =>
      'এই বন্ধু এখন আপনাকে কিছুই দেখাচ্ছেন না।';

  @override
  String get partnerAccessNothingRecorded => 'কিছু লেখা নেই';

  @override
  String get partnerAccessModeFull => 'পূর্ণ / সারাংশ';

  @override
  String get quranHomeTitle => 'আল-কুরআন';

  @override
  String quranHomeStats(String surahs, String juz, String pages) {
    return '$surahs সূরা · $juz পারা · $pages পৃষ্ঠা';
  }

  @override
  String get quranWhereYouStopped => 'যেখানে থেমেছিলেন';

  @override
  String get quranStartHere => 'এখান থেকে শুরু করুন';

  @override
  String quranSurahPercentRead(String percent) {
    return 'সূরার $percent% পড়া হয়েছে';
  }

  @override
  String quranMinutesToFinish(String minutes) {
    return 'শেষ হতে ~$minutes মিনিট';
  }

  @override
  String get quranStartNow => 'পড়া শুরু করুন';

  @override
  String get quranDailySurahs => 'প্রতিদিনের সূরা';

  @override
  String get quranWhenFriday => 'শুক্রবার';

  @override
  String get quranWhenBeforeSleep => 'ঘুমের আগে';

  @override
  String get quranWhenAfterPrayer => 'নামাজের পর';

  @override
  String get quranWhenAnyTime => 'যেকোনো সময়';

  @override
  String get quranAyatulKursi => 'আয়াতুল কুরসি';

  @override
  String get quranPagesTab => 'পৃষ্ঠা';

  @override
  String get quranReadingNow => 'পড়ছেন';

  @override
  String get quranSearch => 'খুঁজুন';

  @override
  String quranStartsFrom(String place) {
    return '$place থেকে';
  }

  @override
  String get quranBack => 'ফিরে যান';

  @override
  String quranRukuCount(String count) {
    return '$count রুকু';
  }

  @override
  String quranAyahOfTotal(String ayah, String total) {
    return 'আয়াত $ayah / $total';
  }

  @override
  String get quranKeep => 'রাখুন';

  @override
  String get quranKept => 'রাখা আছে';

  @override
  String get quranPicture => 'ছবি';

  @override
  String get quranCopyShort => 'কপি';

  @override
  String get quranMore => 'আরও';

  @override
  String get quranThemeNote =>
      'রং আসে অ্যাপের থিম থেকে। বদলাতে: সেটিংস › প্রদর্শন';

  @override
  String get quranBookmarksEmptyTitle => 'এখনো কোনো আয়াত রাখেননি';

  @override
  String get quranBookmarksEmptyBody =>
      'পড়ার সময় আয়াতে একবার ছুঁয়ে \"রাখুন\" চাপলে এখানে জমা থাকবে।';

  @override
  String get quranLoadErrorHint =>
      'আবার চেষ্টা করুন। না হলে অ্যাপটা একবার বন্ধ করে খুলুন।';

  @override
  String get quranSearchGoTo => 'সরাসরি আয়াতে যান';

  @override
  String get quranSearchReadPart => 'এই অংশটা পড়ুন';

  @override
  String get quranReadIt => 'পড়ুন';

  @override
  String get quranSeeInStory => 'স্টোরিতে দেখুন';

  @override
  String get quranMoreMatches => 'আরও মিল';

  @override
  String get quranSearchTryThese => 'এভাবেও খোঁজা যায়';

  @override
  String get quranSearchExamples => 'ইয়াসীন|১৮:১-১০|পারা ৩০|ধৈর্য|الملك';

  @override
  String get quranPageSwipeHint => 'পাতা উল্টাতে পাশে সোয়াইপ করুন';

  @override
  String get quranArabicFont => 'আরবি ফন্ট';

  @override
  String get quranTextSize => 'লেখার আকার';

  @override
  String get quranTranslationsTitle => 'অনুবাদ';

  @override
  String get quranTranslationsHint =>
      'প্রতিটা আয়াতের নিচে দেখাবে। সবগুলো বন্ধ রাখলে শুধু আরবি থাকবে।';

  @override
  String quranTranslationFrom(String source) {
    return '$source থেকে';
  }

  @override
  String get quranAckTranslationsTitle => 'অনুবাদ';

  @override
  String get quranAckTranslationKhan =>
      'মুহিউদ্দীন খানের বাংলা অনুবাদ, Tanzil থেকে (tanzil.net, bn.bengali, শেষ হালনাগাদ ৩০ এপ্রিল ২০১১)। Tanzil যেভাবে দিয়েছে, হুবহু সেভাবেই দেখানো হয়।';

  @override
  String get quranFootnotes => 'পাদটীকা';

  @override
  String get quranAckTranslationZakaria =>
      'ড. আবু বকর মুহাম্মাদ যাকারিয়ার বাংলা অনুবাদ ও পাদটীকা, QuranEnc.com থেকে (সংস্করণ ১.১.১)। QuranEnc যেভাবে দিয়েছে, হুবহু সেভাবেই দেখানো হয়।';

  @override
  String get quranWordMeanings => 'শব্দার্থ';

  @override
  String get quranWordMeaningsSource =>
      'শব্দার্থ: QUL (কুরআনিক ইউনিভার্সাল লাইব্রেরি)।';

  @override
  String get quranWordByWordMode => 'শব্দে শব্দে অর্থ';

  @override
  String get quranWordByWordModeHint =>
      'প্রতিটা আরবি শব্দের নিচে তার বাংলা অর্থ দেখাবে।';

  @override
  String get quranAckWordMeanings =>
      'বাংলা শব্দার্থ QUL থেকে, Tarteel-এর কুরআনিক ইউনিভার্সাল লাইব্রেরি (qul.tarteel.ai), যেভাবে দিয়েছে সেভাবেই। যে শব্দের বাংলা অর্থ উৎসে নেই, সেখানে কিছু দেখানো হয় না।';

  @override
  String get quranDownloads => 'ডাউনলোড';

  @override
  String get quranDownloadsHint =>
      'শুধু নামানোর সময় ইন্টারনেট লাগবে, এরপর ইন্টারনেট ছাড়াই খুলবে।';

  @override
  String get quranDownloadsTafsir => 'তাফসীর';

  @override
  String quranVersion(String version) {
    return 'সংস্করণ $version';
  }

  @override
  String quranDownloadSize(String size) {
    return '$size MB';
  }

  @override
  String get quranDownload => 'নামান';

  @override
  String quranDownloading(String percent) {
    return 'নামানো হচ্ছে… $percent%';
  }

  @override
  String get quranDownloaded => 'ফোনে আছে';

  @override
  String get quranDownloadDelete => 'মুছে দিন';

  @override
  String quranDownloadDeleteTitle(String name) {
    return '$name মুছে দেবেন?';
  }

  @override
  String get quranDownloadDeleteBody =>
      'ফোন থেকে মুছে যাবে। পরে যেকোনো সময় আবার নামানো যাবে।';

  @override
  String get quranDownloadFailedOffline =>
      'নামানো যায়নি: ইন্টারনেট নেই। সংযোগ পেলে আবার চেষ্টা করুন।';

  @override
  String get quranDownloadFailedDamaged =>
      'ফাইলটা পুরো আসেনি। আবার চেষ্টা করুন।';

  @override
  String get quranDownloadFailedServer =>
      'এখন নামানো যাচ্ছে না। একটু পরে আবার চেষ্টা করুন।';

  @override
  String get quranTafsir => 'তাফসীর';

  @override
  String get quranTafsirNoneTitle => 'ফোনে এখনো কোনো তাফসীর নেই';

  @override
  String get quranTafsirNoneBody =>
      'একবার নামিয়ে নিলে এরপর ইন্টারনেট ছাড়াই পড়া যাবে।';

  @override
  String get quranTafsirLoadError =>
      'তাফসীরটা খোলা যায়নি। মুছে আবার নামিয়ে দেখুন।';

  @override
  String get quranAckTafsirMukhtasar =>
      'তাফসীর: আল-মুখতাসার ফি তাফসীরিল কুরআনের বাংলা অনুবাদ, QuranEnc.com থেকে। QuranEnc যেভাবে দিয়েছে, হুবহু সেভাবেই নামানো হয়।';

  @override
  String get quranDownloadsSettingHint => 'ইন্টারনেট ছাড়া পড়ার জন্য তাফসীর';

  @override
  String quranTafsirGroup(String from, String to) {
    return 'আয়াত $from–$to-এর তাফসীর একসাথে';
  }

  @override
  String get quranAckTafsirIbnKathir =>
      'তাফসীর ইবনে কাসীর বাংলা (তাফসীর পাবলিকেশন কমিটি), Tarteel-এর QUL (qul.tarteel.ai) থেকে। QUL যেভাবে দিয়েছে, হুবহু সেভাবেই নামানো হয়; QUL-এর ফাইলে যেখানে আরবির জায়গায় \"(আরবি)\" লেখা, সেখানে সেটাই দেখায়।';

  @override
  String get quranAckTafsirAhsanulBayaan =>
      'তাফসীর আহসানুল বায়ান বাংলা (হাফেয সালাহুদ্দীন ইউসুফ), Tarteel-এর QUL (qul.tarteel.ai) থেকে। QUL যেভাবে দিয়েছে, হুবহু সেভাবেই নামানো হয়।';

  @override
  String get quranAckTafsirZakaria =>
      'ড. আবু বকর মুহাম্মাদ যাকারিয়ার বাংলা তাফসীর, Tarteel-এর QUL (qul.tarteel.ai) থেকে। QUL যেভাবে দিয়েছে, হুবহু সেভাবেই নামানো হয়।';

  @override
  String get quranDownloadsTranslations => 'অনুবাদ';

  @override
  String get quranDownloadsHintTranslation =>
      'নামানোর পর পড়ার সেটিংসে অন্য অনুবাদের সাথে দেখাবে।';

  @override
  String get quranAckTranslationMoreBn =>
      'আরও চারটা বাংলা অনুবাদ (ডাউনলোড): তাইসীরুল কুরআন, শাইখ মুজিবুর রহমান আর রাওয়াইউল বায়ান Tarteel-এর QUL (qul.tarteel.ai) থেকে; ড. জহুরুল হকের অনুবাদ Tanzil থেকে, fawazahmed0-এর quran-api হয়ে। চারটাই deen-room-databases (gitlab.com/deen-room-databases) সংগ্রহ থেকে নেওয়া। লেখা যেভাবে দিয়েছে, হুবহু সেভাবেই নামানো হয়।';

  @override
  String get quranAckTranslationSaheeh =>
      'ইংরেজি অনুবাদ (ডাউনলোড): সহীহ ইন্টারন্যাশনাল, Tanzil (tanzil.net/trans) থেকে, ২৪ এপ্রিল ২০১১-এর সংস্করণ, কোনো বদল ছাড়া, Tanzil-এর নোটিশসহ।';

  @override
  String quranSearchMeaning(String count) {
    return 'অনুবাদে পাওয়া গেছে ($count)';
  }

  @override
  String get quranShareTranslation => 'ছবিতে অনুবাদ';

  @override
  String get quranShareArabicOnly => 'শুধু আরবি';

  @override
  String quranShareTranslator(String name) {
    return 'অনুবাদ: $name';
  }

  @override
  String get quranReadingMode => 'পড়ার ধরন';

  @override
  String get quranReadingModeHint =>
      'কুরআনের মূল পাতা আর তালিকা থেকে সূরা কীভাবে খুলবে।';

  @override
  String get quranReadingModeList => 'তালিকা';

  @override
  String get quranReadingModePage => 'পাতা';

  @override
  String get quranReadingModeStory => 'স্টোরি';

  @override
  String get quranRecentSearches => 'সম্প্রতি খোঁজা';

  @override
  String get quranRecentSearchesClear => 'মুছে দিন';

  @override
  String get quranDailyRecitation => 'প্রতিদিনের তিলাওয়াত';

  @override
  String get quranArrange => 'সাজান';

  @override
  String get quranArrangeTitle => 'প্রতিদিনের তিলাওয়াত সাজান';

  @override
  String get quranArrangeHint => 'টেনে ক্রম বদলান, ✕ দিয়ে সরান।';

  @override
  String get quranArrangeAdd => 'যোগ করুন';

  @override
  String get quranArrangeOtherSurah => 'অন্য সূরা…';

  @override
  String get quranArrangeReset => 'আগের মতো করুন';

  @override
  String get quranArrangeEmpty => 'কিছু বাছাই করা নেই। নিচ থেকে যোগ করুন।';

  @override
  String get quranArrangeSave => 'সংরক্ষণ করুন';

  @override
  String quranRemoveItem(String name) {
    return '$name সরান';
  }

  @override
  String get quranBaqarahLastTwo => 'বাকারার শেষ দুই আয়াত';

  @override
  String get quranWhenAfterIsha => 'এশার পর';

  @override
  String get quranWhenNight => 'রাতে';

  @override
  String quranJuzPages(String from, String to) {
    return 'পৃষ্ঠা $from–$to';
  }

  @override
  String get quranPageNumberField => 'পৃষ্ঠা নম্বর';

  @override
  String get quranGo => 'যান';

  @override
  String get quranJuzField => 'পারা';

  @override
  String quranLastPage(String page) {
    return 'সর্বশেষ পৃষ্ঠা $page';
  }

  @override
  String get quranSavedAyahs => 'সংরক্ষিত আয়াত';

  @override
  String quranSavedOn(String date) {
    return 'সংরক্ষিত: $date';
  }

  @override
  String get quranPickRangeTitle => 'আয়াত বাছাই করে পড়ুন';

  @override
  String get quranFilterReset => 'রিসেট';

  @override
  String get quranSurahLabel => 'সূরা';

  @override
  String get quranPickSurah => 'সূরা বাছাই করুন';

  @override
  String get quranAyahFrom => 'আয়াত থেকে';

  @override
  String get quranAyahTo => 'আয়াত পর্যন্ত';

  @override
  String get quranWholeSurah => 'পুরো সূরা';

  @override
  String quranFirstN(String count) {
    return 'প্রথম $count';
  }

  @override
  String quranLastN(String count) {
    return 'শেষ $count';
  }

  @override
  String get quranRangeIncludes =>
      'আরবি, আপনার বাছাই করা অনুবাদ, শব্দার্থ আর তাফসির একসাথে আসবে।';

  @override
  String get quranTopicsTitle => 'বিষয় অনুযায়ী আয়াত';

  @override
  String quranTopicsSubtitle(String count) {
    return 'কুরআনিক দোয়ার $countটি বিষয়ভিত্তিক আয়াত থেকে';
  }

  @override
  String get quranAllTopics => 'সব বিষয়';

  @override
  String get quranKindAll => 'সব';

  @override
  String get quranKindDua => 'দোয়া';

  @override
  String get quranKindMessage => 'বার্তা';

  @override
  String quranTopicCount(String count) {
    return '$countটি বিষয়ভিত্তিক আয়াত';
  }

  @override
  String quranTopicCountIn(String place, String count) {
    return '$place-এর মধ্যে $countটি বিষয়ভিত্তিক আয়াত';
  }

  @override
  String get quranTopicNone => 'এখানে এই বিষয়ে কোনো আয়াত নেই';

  @override
  String quranShowMore(String count) {
    return 'আরও $countটি দেখুন';
  }

  @override
  String get quranSurahPickerSearch => 'নাম বা নম্বর: বাকারা, ২, البقرة';

  @override
  String quranAllSurahs(String count) {
    return 'সব $count';
  }

  @override
  String quranAyahPickerTitle(String surah) {
    return '$surah: আয়াত বাছাই';
  }

  @override
  String get quranAyahPickStart => 'প্রথমে শুরুর আয়াতে চাপুন';

  @override
  String get quranAyahPickEnd => 'এবার শেষের আয়াতে চাপুন';

  @override
  String get quranAyahPickDone => 'বাছাই হয়েছে। আবার চাপলে নতুন করে বাছাই।';

  @override
  String quranAyahPickConfirm(String count) {
    return 'ঠিক আছে · $countটি আয়াত';
  }

  @override
  String get quranAyahPickClear => 'মুছুন';

  @override
  String quranAyahN(String number) {
    return 'আয়াত $number';
  }

  @override
  String get quranOneAyah => '১টি আয়াত';

  @override
  String get quranFindTitle => 'কুরআনে অনুসন্ধান';

  @override
  String get quranFindByWord => 'শব্দ দিয়ে খুঁজুন';

  @override
  String get quranFindByAyah => 'আয়াত বাছুন';

  @override
  String get quranFindHint => 'সূরার নাম বা অর্থের শব্দ লিখুন';

  @override
  String get quranFindFilter => 'অনুসন্ধান ফিল্টার';

  @override
  String get quranFindClear => 'মুছে ফেলুন';

  @override
  String get quranFindRecent => 'সাম্প্রতিক অনুসন্ধান';

  @override
  String get quranFindClearAll => 'সব মুছুন';

  @override
  String quranFindRemoveRecent(String query) {
    return '$query মুছুন';
  }

  @override
  String get quranFindHistoryCleared => 'সাম্প্রতিক অনুসন্ধান মুছে ফেলা হয়েছে';

  @override
  String get quranFindUndo => 'ফিরিয়ে আনুন';

  @override
  String get quranFindShowAll => 'সব দেখুন';

  @override
  String get quranFindShowLess => 'কম দেখুন';

  @override
  String get quranFindQuick => 'দ্রুত খুঁজুন';

  @override
  String get quranFindQuickWords =>
      'ধৈর্য|তাওবা|রিজিক|ক্ষমা|সালাত|জান্নাত|রহমত|দোয়া|ঈমান|তাকওয়া';

  @override
  String get quranFindSurahMatches => 'সূরার নামে মিল';

  @override
  String get quranFindArabicMatches => 'আরবি আয়াতে মিল';

  @override
  String get quranFindTranslationMatches => 'অনুবাদে মিল';

  @override
  String get quranFindDirect => 'সরাসরি যান';

  @override
  String quranFindCount(String count) {
    return '$countটি';
  }

  @override
  String quranFindCountOf(String shown, String count) {
    return '$countটির মধ্যে প্রথম $shownটি';
  }

  @override
  String quranFindAyahTitle(String surah, String ayah) {
    return '$surah · আয়াত $ayah';
  }

  @override
  String get quranFindReadWhole => 'পুরো আয়াত পড়ুন';

  @override
  String get quranFindNoResults => 'কোনো ফলাফল পাওয়া যায়নি';

  @override
  String get quranFindNoResultsBody => 'অন্য কোনো শব্দ দিয়ে অনুসন্ধান করুন।';

  @override
  String get quranFindRemoveFilters => 'ফিল্টার সরান';

  @override
  String get quranFindLoading => 'অনুবাদ তৈরি হচ্ছে…';

  @override
  String get quranFindError => 'অনুসন্ধান চালানো যায়নি। আবার চেষ্টা করুন।';

  @override
  String get quranFindRetry => 'আবার চেষ্টা করুন';

  @override
  String get quranFindMissingTranslation =>
      'এই অনুবাদটি ফোনে নেই। এতে খুঁজতে আগে ডাউনলোড করুন।';

  @override
  String get quranFindOpenDownloads => 'ডাউনলোড পাতায় যান';

  @override
  String get quranFindSurahField => 'সূরা';

  @override
  String get quranFindJuzField => 'পারা';

  @override
  String get quranFindTranslatorField => 'অনুবাদক';

  @override
  String get quranFindAllSurahs => 'সব সূরা';

  @override
  String get quranFindAllJuz => 'সব পারা';

  @override
  String get quranFindExact => 'হুবহু শব্দ মিলিয়ে খুঁজুন';

  @override
  String get quranFindExactChip => 'হুবহু মিল';

  @override
  String get quranFindApply => 'প্রয়োগ করুন';

  @override
  String get quranFindReset => 'রিসেট';

  @override
  String quranFindNoOverlap(String surah, String juz) {
    return '$surah পারা $juz-এ নেই। অন্য সূরা বা পারা বাছুন।';
  }

  @override
  String get quranFindMoreTranslations => 'আরও অনুবাদ ডাউনলোড করুন';

  @override
  String quranFindRemoveFilter(String name) {
    return '$name ফিল্টার সরান';
  }

  @override
  String get quranFindFiltersOn => 'ফিল্টার চালু আছে';

  @override
  String get quranFindPickSurah => 'সূরা বাছুন';

  @override
  String get quranFindPickerHint => 'নাম বা নম্বর লিখুন';

  @override
  String get quranFindSelectSurah => 'সূরা নির্বাচন করুন';

  @override
  String get quranFindNoSurah => 'সূরা বাছতে চাপুন';

  @override
  String get quranFindStartAyah => 'শুরুর আয়াত';

  @override
  String get quranFindEndAyah => 'শেষ আয়াত';

  @override
  String get quranFindEndHint => 'একটি আয়াত পড়তে শেষ ঘরটি খালি রাখুন।';

  @override
  String get quranFindNeedSurah => 'প্রথমে একটি সূরা নির্বাচন করুন।';

  @override
  String get quranFindNeedStart => 'শুরুর আয়াত নম্বর লিখুন।';

  @override
  String quranFindTooBig(String count) {
    return 'এই সূরায় মোট $countটি আয়াত রয়েছে।';
  }

  @override
  String get quranFindZero => 'আয়াত নম্বর ১ বা তার বেশি হতে হবে।';

  @override
  String get quranFindEndBeforeStart =>
      'শেষ আয়াত শুরুর আয়াতের চেয়ে ছোট হতে পারবে না।';

  @override
  String quranFindPreviewOne(String ayah) {
    return 'আয়াত $ayah';
  }

  @override
  String quranFindPreviewRange(String from, String to) {
    return 'আয়াত $from থেকে $to';
  }

  @override
  String quranFindPreviewTotal(String count) {
    return 'মোট $countটি আয়াত';
  }

  @override
  String get quranFindReadOne => 'আয়াতটি পড়ুন';

  @override
  String get quranFindReadMany => 'আয়াতগুলো পড়ুন';

  @override
  String get quranFindRecentRanges => 'সম্প্রতি দেখা';

  @override
  String quranFindRangeShort(String ayah) {
    return 'আয়াত $ayah';
  }

  @override
  String quranFindRangeShortMany(String from, String to) {
    return 'আয়াত $from–$to';
  }

  @override
  String get quranFindSelected => 'বাছাই করা';

  @override
  String get quranPickSurahOrAyah => 'সূরা বা আয়াত বদলান';

  @override
  String get quranPrevAyah => 'আগের আয়াত';

  @override
  String get quranNextAyah => 'পরের আয়াত';

  @override
  String get quranGoToAyah => 'নির্দিষ্ট আয়াতে যান';

  @override
  String get quranBookmark => 'বুকমার্ক';

  @override
  String quranFootnotesShow(String count) {
    return 'পাদটীকা দেখুন ($count)';
  }

  @override
  String quranSourceVersion(String version) {
    return 'সংস্করণ $version';
  }

  @override
  String get quranSourceQuranEnc => 'Source: QuranEnc.com';

  @override
  String get quranMakeImage => 'ছবি তৈরি';

  @override
  String get quranCopyWhat => 'কী কপি করবেন';

  @override
  String get quranCopyArabic => 'শুধু আরবি';

  @override
  String get quranCopyMeaning => 'শুধু অর্থ';

  @override
  String get quranCopyBoth => 'আরবি ও অর্থ';

  @override
  String get quranOtherTranslations => 'অন্যান্য অনুবাদ';

  @override
  String get quranOtherTranslationsHint =>
      'শুধু এই আয়াতের জন্য; পড়ার সেটিংস যেমন আছে তেমনই থাকবে।';

  @override
  String get quranReadTafsir => 'তাফসীর পড়ুন';

  @override
  String get quranTafsirPick => 'তাফসীর নির্বাচন';

  @override
  String get quranTafsirReadFull => 'সম্পূর্ণ তাফসীর পড়ুন';

  @override
  String get quranAyahAndMeaning => 'আয়াত ও অর্থ';

  @override
  String get quranTafsirTextSettings => 'তাফসীরের লেখা';

  @override
  String get quranLineSpacing => 'লাইনের ফাঁক';

  @override
  String get quranArabicLineSpacing => 'আরবির লাইনের ফাঁক';

  @override
  String get quranTranslationSize => 'অনুবাদের লেখার আকার';

  @override
  String get quranShowTranslations => 'অনুবাদ দেখান';

  @override
  String get quranPrimaryTranslation => 'প্রধান';

  @override
  String get quranMakePrimary => 'প্রধান করুন';

  @override
  String get quranTranslationsOrderHint =>
      'টেনে ক্রম বদলান। প্রথমটি প্রধান অনুবাদ।';

  @override
  String quranTafsirDownloadAndOpen(String size) {
    return 'নামান ($size)';
  }

  @override
  String get quranTafsirNotDownloadedBody =>
      'একবার নামিয়ে নিলে এখানেই পড়া যাবে, ইন্টারনেট ছাড়াও।';

  @override
  String quranTafsirOf(String name) {
    return 'তাফসীর: $name';
  }

  @override
  String get quranResetDefault => 'আগের মতো';

  @override
  String get quranTapToShowControls =>
      'খালি জায়গায় চাপলে বোতামগুলো ফিরে আসবে';

  @override
  String quranFootnotesCount(String count) {
    return 'পাদটীকা ($count)';
  }

  @override
  String quranFootnoteN(String n) {
    return 'টীকা $n';
  }

  @override
  String get quranReadFullScreen => 'পূর্ণ পর্দায় পড়ুন';

  @override
  String get quranPrevNote => 'আগের টীকা';

  @override
  String get quranNextNote => 'পরের টীকা';

  @override
  String get quranTranslationInfo => 'অনুবাদের তথ্য';

  @override
  String get quranInfoTranslator => 'অনুবাদক';

  @override
  String get quranInfoLanguage => 'ভাষা';

  @override
  String get quranInfoVersion => 'সংস্করণ';

  @override
  String get quranInfoSource => 'উৎস';

  @override
  String get quranInfoCredit => 'স্বত্ব ও কৃতজ্ঞতা';

  @override
  String get quranInfoAuthorSource => 'লেখক ও পরিচিতি';

  @override
  String get quranOpenSource => 'মূল উৎস দেখুন';

  @override
  String get quranLanguageBn => 'বাংলা';

  @override
  String get quranLanguageEn => 'ইংরেজি';

  @override
  String get quranLongTextSettings => 'তাফসীর ও পাদটীকার লেখা';

  @override
  String get quranTafsirDownloadedSection => 'ডাউনলোড করা';

  @override
  String get quranTafsirDownloadSection => 'ডাউনলোড করুন';

  @override
  String get quranTafsirSelected => 'নির্বাচিত';

  @override
  String get quranTafsirOffline => 'অফলাইনে পড়ুন';

  @override
  String quranTafsirDownloadingShort(String percent) {
    return 'ডাউনলোড হচ্ছে • $percent%';
  }

  @override
  String get quranNeedInternet => 'ইন্টারনেট সংযোগ প্রয়োজন';

  @override
  String get quranTafsirAboutSource => 'তাফসীরের পরিচিতি ও উৎস';

  @override
  String get quranTafsirDeleteDownload => 'ডাউনলোড মুছুন';

  @override
  String get quranAyahAndTranslationShow => 'আয়াত ও অনুবাদ দেখুন';

  @override
  String get quranStyleArabic => 'শুধু আরবি';

  @override
  String get quranStyleTranslation => 'অর্থসহ';

  @override
  String get quranStyleWordByWord => 'শব্দে শব্দে';

  @override
  String get quranSizeArabic => 'আরবি';

  @override
  String get quranSizeTranslation => 'অনুবাদ';

  @override
  String get quranSizeWordMeaning => 'শব্দার্থ';

  @override
  String get quranTranslationPick => 'অনুবাদ নির্বাচন';

  @override
  String quranTranslationCount(Object count) {
    return '$countটি';
  }

  @override
  String get quranWordSettings => 'শব্দার্থ সেটিংস';

  @override
  String get quranMoreSettings => 'আরও সেটিংস';

  @override
  String get quranResetDefaults => 'ডিফল্টে ফিরুন';

  @override
  String get quranResetTitle => 'পড়ার সেটিংস শুরুর মতো করবেন?';

  @override
  String get quranResetBody =>
      'ফন্ট, লেখার আকার, পড়ার ধরন, শব্দার্থ আর আরও সেটিংস শুরুর মতো হবে। বাছাই করা অনুবাদ, তাদের ক্রম আর ডাউনলোড যেমন আছে থাকবে। সম্পন্ন চাপলে তবেই সংরক্ষণ হবে।';

  @override
  String get quranSettingsDone => 'সম্পন্ন';

  @override
  String get quranSettingsApply => 'নির্বাচন করুন';

  @override
  String get quranArabicTextSize => 'আরবি লেখার আকার';

  @override
  String quranSelectedTranslations(Object count) {
    return 'নির্বাচিত অনুবাদ ($count)';
  }

  @override
  String get quranDragToReorder => 'টেনে ক্রম বদলান';

  @override
  String get quranFilterAll => 'সব';

  @override
  String get quranTranslationDownloaded => 'ডাউনলোড করা';

  @override
  String get quranTranslationInApp => 'অ্যাপে আছে';

  @override
  String get quranKeepOneTranslation => 'অন্তত একটি অনুবাদ রাখতে হবে।';

  @override
  String get quranNoOtherTranslations => 'এই ভাষায় আর কোনো অনুবাদ নেই।';

  @override
  String get quranDownloadFailedShort => 'ডাউনলোড হয়নি';

  @override
  String get quranWordShowHow => 'শব্দার্থ দেখাবেন কীভাবে?';

  @override
  String get quranWordAlways => 'সবসময়';

  @override
  String get quranWordOnTap => 'শব্দে চাপলে';

  @override
  String get quranWordOnTapHint =>
      'আরবি শব্দে চাপলে সেই শব্দের অর্থ দেখাবে, আবার চাপলে লুকাবে।';

  @override
  String get quranWordLanguage => 'শব্দার্থের ভাষা';

  @override
  String get quranWordLanguageOnly => 'এখন শুধু বাংলা শব্দার্থ আছে।';

  @override
  String get quranWordSize => 'শব্দার্থের আকার';

  @override
  String get quranWordSpacing => 'শব্দের ফাঁক';

  @override
  String get quranSpacingCompact => 'কম';

  @override
  String get quranSpacingMedium => 'মাঝারি';

  @override
  String get quranSpacingRelaxed => 'বেশি';

  @override
  String get quranWordFullTranslation => 'পূর্ণ অনুবাদ দেখান';

  @override
  String get quranAyahInfoSection => 'আয়াতের তথ্য';

  @override
  String get quranShowAyahNumbers => 'আয়াত নম্বর';

  @override
  String get quranShowJuzPage => 'পারা ও পৃষ্ঠা নম্বর';

  @override
  String get quranAyahDividers => 'আয়াতের মাঝে বিভাজক';

  @override
  String get quranWhileReadingSection => 'পড়ার সময়';

  @override
  String get quranHideBarsOnScroll => 'স্ক্রল করলে হেডার লুকান';

  @override
  String get quranHideBarsOnScrollHint =>
      'নিচে গেলে হেডার লুকাবে, ওপরে গেলে ফিরে আসবে।';

  @override
  String get quranKeepScreenAwake => 'স্ক্রিন জাগিয়ে রাখুন';

  @override
  String get quranKeepScreenAwakeHint =>
      'তিলাওয়াতের সময় স্ক্রিন নিজে থেকে বন্ধ হবে না। রিডার থেকে বের হলে স্বাভাবিক নিয়মে ফিরবে।';

  @override
  String get quranOtherSection => 'অন্যান্য';

  @override
  String get quranOpenSurahAs => 'সূরা খুলবে যেভাবে';

  @override
  String get quranPreview => 'প্রিভিউ';

  @override
  String get quranPreviewExpand => 'পুরো পর্দায় প্রিভিউ';

  @override
  String get quranPreviewCollapse => 'প্রিভিউ ছোট করুন';

  @override
  String get quranBackToSettings => 'সেটিংসে ফিরুন';

  @override
  String get quranAddToCollection => 'কালেকশনে রাখুন';

  @override
  String get quranChangeCollections => 'কালেকশন পরিবর্তন';

  @override
  String get quranBookmarkRemoveTitle => 'বুকমার্ক সরাবেন?';

  @override
  String quranBookmarkRemoveBody(String ayah) {
    return '$ayah বুকমার্ক থেকে সরে যাবে।';
  }

  @override
  String quranBookmarkRemoveCollections(String count) {
    return '$countটি কালেকশন থেকেও সরে যাবে।';
  }

  @override
  String get quranRemove => 'সরান';

  @override
  String get quranNewCollection => 'নতুন কালেকশন';

  @override
  String get quranMyCollections => 'আমার কালেকশন';

  @override
  String quranCollectionAyahCount(String count) {
    return '$countটি আয়াত';
  }

  @override
  String quranCollectionsSelected(String count) {
    return '$countটি নির্বাচিত';
  }

  @override
  String get quranSaveChoice => 'সংরক্ষণ করুন';

  @override
  String quranSavedToCollections(String count) {
    return '$countটি কালেকশনে রাখা হয়েছে';
  }

  @override
  String get quranSavedInBookmarksOnly => 'কোনো কালেকশনে নেই, বুকমার্কে আছে';

  @override
  String get quranSuggestedCollectionsHint =>
      'শুরু করতে কয়েকটি বেছে নিন। যেগুলো বাছবেন, শুধু সেগুলোই তৈরি হবে।';

  @override
  String get quranSuggestFavourite => 'প্রিয় আয়াত';

  @override
  String get quranSuggestMemorize => 'মুখস্থ করব';

  @override
  String get quranSuggestDuas => 'দোয়ার আয়াত';

  @override
  String get quranSuggestReadAgain => 'আবার পড়ব';

  @override
  String get quranSuggestInspiration => 'অনুপ্রেরণা';

  @override
  String get quranSearchCollections => 'কালেকশন খুঁজুন';

  @override
  String get quranNoCollectionMatch => 'এই নামে কোনো কালেকশন নেই';

  @override
  String get quranEditCollection => 'কালেকশন সম্পাদনা';

  @override
  String get quranCollectionName => 'কালেকশনের নাম';

  @override
  String get quranCollectionNameHint => 'যেমন: প্রিয় আয়াত';

  @override
  String get quranCollectionNameTaken => 'এই নামে আগেই একটি কালেকশন আছে';

  @override
  String get quranCollectionIcon => 'আইকন';

  @override
  String get quranCollectionColor => 'রং';

  @override
  String get quranCreate => 'তৈরি করুন';

  @override
  String get quranClearText => 'মুছুন';

  @override
  String get quranIconFolder => 'ফোল্ডার';

  @override
  String get quranIconHeart => 'হৃদয়';

  @override
  String get quranIconStar => 'তারা';

  @override
  String get quranIconQuran => 'কুরআন';

  @override
  String get quranIconCrescent => 'চাঁদ';

  @override
  String get quranIconLeaf => 'পাতা';

  @override
  String get quranIconBookmark => 'বুকমার্ক';

  @override
  String get quranColorGold => 'সোনালি';

  @override
  String get quranColorTeal => 'সবুজাভ নীল';

  @override
  String get quranColorBlue => 'নীল';

  @override
  String get quranColorPurple => 'বেগুনি';

  @override
  String get quranColorPink => 'গোলাপি';

  @override
  String get quranColorOrange => 'কমলা';

  @override
  String get quranSavedSearchHint => 'সংরক্ষিত আয়াত খুঁজুন';

  @override
  String get quranSavedFilter => 'ফিল্টার';

  @override
  String get quranSavedFilterTitle => 'শুধু দেখাও';

  @override
  String get quranSavedFilterCollection => 'কালেকশন';

  @override
  String get quranSavedFilterAll => 'সব';

  @override
  String get quranSavedFilterClear => 'ফিল্টার মুছুন';

  @override
  String get quranCollectionsCard => 'কালেকশন';

  @override
  String quranCountShort(String count) {
    return '$countটি';
  }

  @override
  String get quranBookmarkedAyahs => 'বুকমার্ক করা আয়াত';

  @override
  String get quranSortLabel => 'সাজানো';

  @override
  String get quranSortNewest => 'সম্প্রতি সংরক্ষিত';

  @override
  String get quranSortOldest => 'পুরোনো আগে';

  @override
  String get quranSortMushaf => 'সূরার ক্রমানুসারে';

  @override
  String get quranSortRecentlyAdded => 'সম্প্রতি যুক্ত করা';

  @override
  String get quranSortUpdated => 'সম্প্রতি আপডেট করা';

  @override
  String get quranSortName => 'নাম অনুসারে';

  @override
  String get quranSortMostAyahs => 'সর্বাধিক আয়াত';

  @override
  String get quranSortCustom => 'নিজের সাজানো ক্রম';

  @override
  String get quranSavedNoMatch => 'খোঁজার সঙ্গে মেলে এমন কোনো আয়াত নেই';

  @override
  String quranMoreCount(String count) {
    return '+$count';
  }

  @override
  String quranCollectionsCount(String count) {
    return '$countটি কালেকশন';
  }

  @override
  String quranLastAdded(String ayah) {
    return 'সর্বশেষ যোগ • $ayah';
  }

  @override
  String get quranCollectionEmpty => 'এখনও কোনো আয়াত যোগ করা হয়নি';

  @override
  String get quranPinTop => 'উপরে পিন করুন';

  @override
  String get quranUnpin => 'পিন সরান';

  @override
  String get quranEditAction => 'সম্পাদনা করুন';

  @override
  String get quranReorderAction => 'ক্রম পরিবর্তন করুন';

  @override
  String get quranDeleteAction => 'মুছে ফেলুন';

  @override
  String quranDeleteCollectionTitle(String name) {
    return '“$name” মুছে ফেলবেন?';
  }

  @override
  String get quranDeleteCollectionBody =>
      'শুধু কালেকশনটি মুছবে। এর আয়াতগুলো বুকমার্কে থাকবে।';

  @override
  String get quranCollectionDeleted => 'কালেকশন মুছে ফেলা হয়েছে';

  @override
  String get quranReorderHint => 'টেনে ক্রম বদলান';

  @override
  String get quranNoCollectionsTitle => 'এখনও কোনো কালেকশন নেই';

  @override
  String get quranNoCollectionsBody =>
      'আয়াত গুছিয়ে রাখতে একটি কালেকশন তৈরি করুন।';

  @override
  String get quranPinned => 'পিন করা';

  @override
  String get quranSearchInCollection => 'এই কালেকশনে খুঁজুন';

  @override
  String get quranAddAyahs => 'আয়াত যোগ করুন';

  @override
  String get quranReadAyah => 'পড়ুন';

  @override
  String get quranAddFromBookmarks => 'আগে বুকমার্ক করা আয়াত থেকে';

  @override
  String get quranAddFromSurah => 'সূরা আর আয়াত বেছে';

  @override
  String get quranAddFromSearch => 'কুরআন সার্চ থেকে';

  @override
  String quranAddedToCollection(String count) {
    return '$countটি আয়াত যোগ হয়েছে';
  }

  @override
  String get quranAlreadyInCollection => 'আগেই এই কালেকশনে আছে';

  @override
  String quranAddSelected(String count) {
    return '$countটি যোগ করুন';
  }

  @override
  String get quranAllBookmarksIn => 'সব বুকমার্ক আগেই এই কালেকশনে আছে';

  @override
  String get quranCopyToCollection => 'অন্য কালেকশনে যোগ করুন';

  @override
  String get quranMoveToCollection => 'অন্য কালেকশনে সরান';

  @override
  String get quranRemoveFromCollection => 'এই কালেকশন থেকে সরান';

  @override
  String get quranRemovedFromCollection => 'কালেকশন থেকে সরানো হয়েছে';

  @override
  String quranMovedTo(String name) {
    return '“$name”-এ সরানো হয়েছে';
  }

  @override
  String quranAddedTo(String name) {
    return '“$name”-এ যোগ হয়েছে';
  }

  @override
  String get quranPickCollection => 'কালেকশন বেছে নিন';

  @override
  String get quranNoOtherCollection => 'আর কোনো কালেকশন নেই';

  @override
  String get quranCollectionGone => 'কালেকশনটি আর নেই';

  @override
  String quranAddToNamed(String name) {
    return '“$name”-এ যোগ করুন';
  }

  @override
  String get quranInCollection => 'কালেকশনে আছে';

  @override
  String quranCollectionCreated(String name) {
    return '“$name” কালেকশন তৈরি হয়েছে';
  }

  @override
  String quranPickedAyahs(String count) {
    return '$countটি আয়াত বাছা হয়েছে';
  }

  @override
  String get quranCollectionManage => 'কালেকশন পরিচালনা';

  @override
  String get quranHighlight => 'হাইলাইট';

  @override
  String get quranHighlightPickColor => 'রং বেছে নিন';

  @override
  String get quranHighlightRemove => 'হাইলাইট সরান';

  @override
  String get quranHighlightSaved => 'হাইলাইট করা হয়েছে';

  @override
  String get quranHighlightRemoved => 'হাইলাইট সরানো হয়েছে';

  @override
  String get quranHighlightAction => 'হাইলাইট করুন';

  @override
  String get quranChangeHighlightColor => 'রং পরিবর্তন করুন';

  @override
  String get quranColorYellow => 'হলুদ';

  @override
  String get quranColorGreen => 'সবুজ';

  @override
  String get quranNoteTitle => 'ব্যক্তিগত নোট';

  @override
  String get quranMyNote => 'আমার নোট';

  @override
  String get quranNoteHint =>
      'এই আয়াত থেকে আপনার উপলব্ধি, শিক্ষা বা জীবনে প্রয়োগের বিষয়গুলো লিখুন…';

  @override
  String get quranNotePrivate => 'এই নোট শুধু আপনিই দেখতে পাবেন।';

  @override
  String get quranNoteSaved => 'নোট সংরক্ষণ হয়েছে';

  @override
  String get quranNoteDeleted => 'নোট মুছে ফেলা হয়েছে';

  @override
  String get quranWriteNote => 'নোট লিখুন';

  @override
  String get quranEditNote => 'নোট সম্পাদনা করুন';

  @override
  String get quranDeleteNoteTitle => 'নোট মুছে ফেলবেন?';

  @override
  String get quranDeleteNoteBody => 'এই আয়াতের ব্যক্তিগত নোট মুছে যাবে।';

  @override
  String get quranDraftRestored => 'সংরক্ষণ না করা খসড়া ফিরিয়ে আনা হয়েছে';

  @override
  String get quranShowAyahText => 'আয়াত দেখান';

  @override
  String get quranHideAyahText => 'আয়াত লুকান';

  @override
  String get quranNoteCopy => 'নোট কপি করুন';

  @override
  String get quranNoteCopied => 'নোট কপি হয়েছে';

  @override
  String get quranMyNotes => 'আমার নোট';

  @override
  String quranNotesCount(String count) {
    return '$countটি ব্যক্তিগত নোট';
  }

  @override
  String get quranNotesSearchHint => 'নোট বা সূরার নাম খুঁজুন';

  @override
  String get quranSeeAyah => 'আয়াত দেখুন';

  @override
  String get quranToday => 'আজ';

  @override
  String get quranYesterday => 'গতকাল';

  @override
  String get quranNotesEmptyTitle => 'এখনও কোনো নোট নেই';

  @override
  String get quranNotesEmptyBody =>
      'পড়ার সময় আয়াতের ⋯ থেকে \"নোট লিখুন\" চাপুন।';

  @override
  String get quranSortRecentlyEdited => 'সম্প্রতি সম্পাদিত';

  @override
  String get quranMyHighlights => 'আমার হাইলাইট';

  @override
  String get quranHighlightsSearchHint => 'সূরা বা আয়াত খুঁজুন';

  @override
  String get quranSortRecentlyHighlighted => 'সম্প্রতি হাইলাইট করা';

  @override
  String get quranHighlightsEmptyTitle => 'এখনও কোনো হাইলাইট নেই';

  @override
  String get quranHighlightsEmptyBody =>
      'পড়ার সময় আয়াতের ⋯ থেকে \"হাইলাইট করুন\" চাপুন।';

  @override
  String get quranHighlightsNoMatch => 'মেলে এমন কোনো হাইলাইট করা আয়াত নেই';

  @override
  String get quranNotesCard => 'নোট';

  @override
  String get quranHighlightsCard => 'হাইলাইট';

  @override
  String get quranSavedFilterHighlight => 'হাইলাইটের রং';

  @override
  String get quranSetReminder => 'রিমাইন্ডার দিন';

  @override
  String get quranReminderWhen => 'কবে মনে করাব?';

  @override
  String get quranReminderTomorrow => 'আগামীকাল';

  @override
  String quranReminderInDays(String count) {
    return '$count দিন পর';
  }

  @override
  String get quranReminderPickDate => 'তারিখ বাছুন';

  @override
  String get quranReminderTime => 'কখন?';

  @override
  String get quranReminderOnce => 'শুধু একবার';

  @override
  String get quranReminderSet => 'রিমাইন্ডার সেট করুন';

  @override
  String get quranReminderUpdate => 'রিমাইন্ডার বদলান';

  @override
  String get quranReminderCancel => 'রিমাইন্ডার বাতিল করুন';

  @override
  String quranReminderSetDone(String when) {
    return 'রিমাইন্ডার সেট হয়েছে: $when';
  }

  @override
  String get quranReminderCancelled => 'রিমাইন্ডার বাতিল হয়েছে';

  @override
  String quranReminderActive(String when) {
    return 'রিমাইন্ডার চালু: $when';
  }

  @override
  String get quranReminderPast => 'এই সময় পেরিয়ে গেছে। পরের কোনো সময় বাছুন।';

  @override
  String get quranReminderNoPermission =>
      'অ্যাপের নোটিফিকেশন বন্ধ, তাই রিমাইন্ডার আসবে না। ফোনের সেটিংসে নোটিফিকেশন চালু করুন।';

  @override
  String get quranReminderFailed =>
      'রিমাইন্ডার সেট করা গেল না। আবার চেষ্টা করুন।';

  @override
  String get quranReminderNotificationTitle =>
      '📖 আয়াতটি আবার পড়ার সময় হয়েছে';

  @override
  String quranReminderNotificationRef(String surah, String ayah) {
    return '$surah · আয়াত $ayah';
  }

  @override
  String get quranReminderNotificationBody =>
      'কয়েক মুহূর্ত সময় নিয়ে আয়াতটি আবার পড়ুন।';

  @override
  String get quranAyahReminders => 'কুরআনের আয়াতের রিমাইন্ডার';

  @override
  String get quranReminderEdit => 'বদলান';

  @override
  String get quranOpenAyah => 'আয়াত খুলুন';

  @override
  String get quranSaveFailed =>
      'সংরক্ষণ করা যায়নি। আপনার লেখা এই ফোনে রাখা আছে।';

  @override
  String get quranHighlightChangeColor => 'রং পরিবর্তন করুন';

  @override
  String get quranListenTitle => 'তিলাওয়াত শুনুন';

  @override
  String get quranListenEntryHint => 'সূরা ও আয়াত বেছে নিন';

  @override
  String get quranListenLastSession => 'সর্বশেষ শুনছিলেন';

  @override
  String get quranListenNowPlaying => 'এখন শুনছেন';

  @override
  String get quranListenFinished => 'শোনা শেষ';

  @override
  String get quranListenResume => 'আবার চালান';

  @override
  String get quranListenPause => 'থামান';

  @override
  String get quranListenPlay => 'চালান';

  @override
  String get quranListenBismillah => 'বিসমিল্লাহ';

  @override
  String get quranListenNew => 'নতুন তিলাওয়াত';

  @override
  String get quranListenSurah => 'সূরা';

  @override
  String get quranListenWholeSurah => 'সম্পূর্ণ সূরা';

  @override
  String get quranListenAyahRange => 'নির্দিষ্ট আয়াত';

  @override
  String get quranListenFromAyah => 'শুরু আয়াত';

  @override
  String get quranListenToAyah => 'শেষ আয়াত';

  @override
  String quranListenRangeSummary(String count, String minutes) {
    return 'মোট $countটি আয়াত · প্রায় $minutes মিনিট';
  }

  @override
  String get quranListenNeedBoth => 'শুরু ও শেষ আয়াত লিখুন';

  @override
  String quranListenAyahLimits(String count) {
    return 'আয়াত নম্বর ১ থেকে $count পর্যন্ত';
  }

  @override
  String get quranListenOrder => 'শুরু আয়াত শেষ আয়াতের পরে হতে পারে না';

  @override
  String get quranListenReciter => 'কারি';

  @override
  String get quranListenStart => 'শোনা শুরু করুন';

  @override
  String get quranListenDownloaded => 'ডাউনলোড করা তিলাওয়াত';

  @override
  String get quranListenCouldNotStart =>
      'তিলাওয়াত শুরু করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get quranAudioPickSurah => 'সূরা নির্বাচন করুন';

  @override
  String get quranAudioSurahSearchHint => 'সূরার নাম বা নম্বর লিখুন';

  @override
  String get quranAudioFilterAll => 'সব সূরা';

  @override
  String get quranAudioFilterDownloaded => 'ডাউনলোড করা';

  @override
  String get quranAudioSurahComplete => 'ডাউনলোড সম্পূর্ণ';

  @override
  String quranAudioSurahPartial(String done, String total) {
    return '$done/$total আয়াত সংরক্ষিত';
  }

  @override
  String get quranAudioNoDownloads =>
      'এই কারি ও মানে এখনো কিছু ডাউনলোড করা নেই।';

  @override
  String quranAudioKbps(String kbps) {
    return '$kbps kbps';
  }

  @override
  String get quranAudioReciterTitle => 'কারি ও অডিওর মান';

  @override
  String get quranAudioPickReciter => 'কারি বেছে নিন';

  @override
  String get quranAudioSample => 'নমুনা';

  @override
  String quranAudioSampleOf(String reciter) {
    return '$reciter-এর নমুনা শুনুন';
  }

  @override
  String get quranAudioSampleStop => 'নমুনা থামান';

  @override
  String get quranAudioSampleFailed => 'নমুনা বাজানো যায়নি। ইন্টারনেট দেখুন।';

  @override
  String get quranAudioQuality => 'অডিওর মান';

  @override
  String get quranAudioQualityLow => 'কম ডেটা';

  @override
  String get quranAudioQualityHigh => 'উচ্চ মান';

  @override
  String quranAudioOfflineAll(String count) {
    return '$countটি আয়াতই অফলাইনে আছে';
  }

  @override
  String quranAudioOfflineSome(String done, String count) {
    return '$countটির মধ্যে $doneটি ডাউনলোড করা আছে';
  }

  @override
  String get quranAudioOfflineNone => 'শুনতে ইন্টারনেট প্রয়োজন';

  @override
  String get quranAudioConfirm => 'নিশ্চিত করুন';

  @override
  String get quranPlayerPlaying => 'তিলাওয়াত চলছে';

  @override
  String get quranPlayerPaused => 'থেমে আছে';

  @override
  String get quranPlayerLoading => 'লোড হচ্ছে…';

  @override
  String get quranPlayerBuffering => 'নেট থেকে আনছে…';

  @override
  String get quranPlayerEnded => 'তিলাওয়াত শেষ';

  @override
  String get quranPlayerError => 'বাজানো যায়নি';

  @override
  String get quranPlayerNothing => 'এখন কোনো তিলাওয়াত চলছে না।';

  @override
  String get quranPlayerMinimize => 'ছোট করুন';

  @override
  String get quranPlayerDownload => 'এই রেঞ্জ ডাউনলোড করুন';

  @override
  String get quranPlayerChangeReciter => 'কারি বদলান';

  @override
  String quranPlayerPositionOf(String position, String count) {
    return '$countটির মধ্যে $position';
  }

  @override
  String get quranPlayerPrevious => 'আগের আয়াত';

  @override
  String get quranPlayerNext => 'পরের আয়াত';

  @override
  String get quranPlayerRepeat => 'রিপিট';

  @override
  String get quranPlayerSpeed => 'গতি';

  @override
  String get quranPlayerTimer => 'টাইমার';

  @override
  String get quranPlayerAyahs => 'আয়াত';

  @override
  String quranPlayerSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String get quranPlayerEndOfRange => 'রেঞ্জ শেষে';

  @override
  String get quranPlayerSeek => 'আয়াতের ভেতরের অবস্থান';

  @override
  String get quranPlayerReciterFailed =>
      'এই রেকর্ডিং চালানো যায়নি। কারি বদলানো হয়নি।';

  @override
  String get quranPlayerRetry => 'আবার চেষ্টা করুন';

  @override
  String get quranPlayerSkip => 'এই আয়াত বাদ দিন';

  @override
  String quranPlayerErrorAyah(String ayah) {
    return 'আয়াত $ayah বাজানো যায়নি।';
  }

  @override
  String get quranQueueTitle => 'আয়াতের তালিকা';

  @override
  String get quranQueueHeard => 'শোনা হয়েছে';

  @override
  String get quranQueuePlaying => 'চলছে';

  @override
  String get quranQueuePaused => 'থেমে আছে';

  @override
  String get quranQueueLeft => 'বাকি';

  @override
  String get quranQueueSkipped => 'বাদ দেওয়া';

  @override
  String get quranQueueNotOffline => 'অফলাইনে নেই';

  @override
  String get quranQueueFind => 'আয়াত নম্বর খুঁজুন';

  @override
  String quranQueueNotInRange(String ayah) {
    return 'আয়াত $ayah এই রেঞ্জে নেই';
  }

  @override
  String quranQueuePlayAyah(String ayah) {
    return 'আয়াত $ayah চালান';
  }

  @override
  String get quranMiniOpen => 'প্লেয়ার খুলুন';

  @override
  String get quranMiniClose => 'তিলাওয়াত বন্ধ করুন';

  @override
  String get quranRepeatTitle => 'রিপিট ও বিরতি';

  @override
  String get quranRepeatAyahQuestion => 'প্রতিটি আয়াত কতবার শুনবেন?';

  @override
  String get quranRepeatRangeQuestion => 'পুরো রেঞ্জ কতবার শুনবেন?';

  @override
  String get quranRepeatGapQuestion => 'প্রতিবার শোনার পর বিরতি';

  @override
  String get quranRepeatGapOff => 'নেই';

  @override
  String quranRepeatGapSeconds(String seconds) {
    return '$seconds সে.';
  }

  @override
  String get quranRepeatGapAdaptive => 'আয়াতের সমান সময়';

  @override
  String get quranRepeatGapAdaptiveHint =>
      'আয়াত যতক্ষণ ধরে বাজল, ততক্ষণ বিরতি (বেছে নেওয়া গতি ধরে)। নিজে পড়ে মুখস্থ করার জন্য ভালো।';

  @override
  String get quranRepeatForever => 'অসীম';

  @override
  String quranRepeatTimes(String count) {
    return '$count বার';
  }

  @override
  String get quranRepeatAyahForeverHint =>
      'প্রতিটি আয়াত বাজতে থাকবে, যতক্ষণ না আপনি পরের আয়াতে যান। এর সঙ্গে রেঞ্জ রিপিট চলে না।';

  @override
  String get quranRepeatRangeForeverHint =>
      'শেষ আয়াতের পর রেঞ্জ আবার শুরু হবে, যতক্ষণ না আপনি থামান।';

  @override
  String quranRepeatSummary(String ayah, String range) {
    return 'প্রতি আয়াত $ayah · পুরো রেঞ্জ $range';
  }

  @override
  String quranRepeatTotal(
    String ayahs,
    String ayahPlays,
    String rangePlays,
    String total,
  ) {
    return '$ayahs × $ayahPlays × $rangePlays = মোট $total বার আয়াত বাজবে';
  }

  @override
  String get quranRepeatApply => 'প্রয়োগ করুন';

  @override
  String get quranRepeatReset => 'স্বাভাবিক করুন';

  @override
  String get quranPracticeTitle => 'মুখস্থ অনুশীলন';

  @override
  String quranPracticeHeard(String done, String total) {
    return 'শুনেছেন $done/$total বার';
  }

  @override
  String quranPracticeRange(String done, String total) {
    return 'রেঞ্জ $done/$total';
  }

  @override
  String get quranPracticeYourTurn => 'এবার আপনি পড়ুন';

  @override
  String quranPracticeNext(String ayah, String play) {
    return 'এরপর আয়াত $ayah · $play বার';
  }

  @override
  String get quranPracticeSeconds => 'সেকেন্ড';

  @override
  String quranPracticeSecondsLeft(String seconds) {
    return 'আর $seconds সেকেন্ড';
  }

  @override
  String get quranPracticePause => 'থামুন';

  @override
  String get quranPracticeResume => 'চালিয়ে যান';

  @override
  String get quranPracticeSkip => 'বিরতি এড়ান';

  @override
  String get quranSpeedTitle => 'তিলাওয়াতের গতি';

  @override
  String get quranSpeed075 => 'ধীরে ধীরে শেখার জন্য';

  @override
  String get quranSpeed085 => 'স্বাভাবিকের চেয়ে ধীরে';

  @override
  String get quranSpeed100 => 'স্বাভাবিক গতি';

  @override
  String get quranSpeed115 => 'সামান্য দ্রুত';

  @override
  String get quranSpeed125 => 'দ্রুত পুনরাবৃত্তি';

  @override
  String get quranSpeed150 => 'আরও দ্রুত';

  @override
  String get quranSpeedReset => 'স্বাভাবিক গতিতে ফিরুন';

  @override
  String get quranSpeedPitch => 'কণ্ঠের স্বাভাবিক স্বর বজায় থাকে।';

  @override
  String get quranSleepTitle => 'স্লিপ টাইমার';

  @override
  String quranSleepMinutes(String minutes) {
    return '$minutes মিনিট';
  }

  @override
  String get quranSleepCustom => 'নিজে সময় দিন';

  @override
  String get quranSleepHours => 'ঘণ্টা';

  @override
  String get quranSleepMins => 'মিনিট';

  @override
  String get quranSleepCustomInvalid => '০ মিনিটের বেশি সময় বেছে নিন';

  @override
  String get quranSleepEndOfRange => 'এই রেঞ্জ শেষে';

  @override
  String get quranSleepEndOfRangeHint =>
      'এই চক্রের শেষ আয়াতের পর থামবে, আর নতুন চক্র শুরু হবে না।';

  @override
  String get quranSleepEndOfRangeOff => 'অসীম আয়াত রিপিটের সঙ্গে চলে না';

  @override
  String get quranSleepFinishAyah => 'চলমান আয়াত শেষ করে থামুন';

  @override
  String get quranSleepFinishAyahHint => 'বন্ধ থাকলে সময় শেষ হলেই থামবে।';

  @override
  String quranSleepStartMinutes(String time) {
    return '$time পরে থামান';
  }

  @override
  String get quranSleepStartEnd => 'রেঞ্জ শেষে থামান';

  @override
  String quranSleepDuration(String hours, String minutes) {
    return '$hours ঘণ্টা $minutes মিনিট';
  }

  @override
  String get quranSleepActiveTitle => 'স্লিপ টাইমার চালু';

  @override
  String get quranSleepLeft => 'বাকি';

  @override
  String get quranSleepWillFinishAyah => 'চলমান আয়াত শেষ করে থামবে';

  @override
  String get quranSleepWillStopAtOnce => 'সময় শেষ হলেই থামবে';

  @override
  String quranSleepAdd(String minutes) {
    return '+ $minutes মিনিট';
  }

  @override
  String get quranSleepChange => 'সময় পরিবর্তন করুন';

  @override
  String get quranSleepCancel => 'টাইমার বাতিল করুন';

  @override
  String get quranSleepTimeUp =>
      'সময় শেষ হয়েছে। বর্তমান আয়াত শেষে তিলাওয়াত থামবে।';

  @override
  String get quranSleepAtRangeEnd => 'এই রেঞ্জের শেষ আয়াতের পর থামবে।';

  @override
  String get quranDlSetupTitle => 'তিলাওয়াত ডাউনলোড';

  @override
  String quranDlOnlyAyah(String ayah) {
    return 'শুধু আয়াত $ayah';
  }

  @override
  String quranDlThisRange(String from, String to) {
    return 'আয়াত $from–$to';
  }

  @override
  String quranDlWholeSurah(String surah) {
    return 'সম্পূর্ণ সূরা $surah';
  }

  @override
  String get quranDlWholeQuran => 'সম্পূর্ণ কুরআন';

  @override
  String quranDlSurahCount(String count) {
    return '$count সূরা';
  }

  @override
  String quranDlAyahs(String count) {
    return '$countটি আয়াত';
  }

  @override
  String get quranDlCounting => 'ফোনে কী আগেই আছে দেখছি…';

  @override
  String quranDlHaveNew(String have, String fresh) {
    return 'আগেই আছে $haveটি · নতুন $freshটি';
  }

  @override
  String quranDlAboutSize(String size) {
    return 'প্রায় $size লাগবে (আনুমানিক)';
  }

  @override
  String get quranDlAllHere => 'সবটাই আগে থেকে ফোনে আছে';

  @override
  String get quranDlLarge => 'বড় ডাউনলোড। Wi-Fi-তে নামানো ভালো।';

  @override
  String get quranDlWifiOnly =>
      'ডাউনলোড Wi-Fi-র অপেক্ষা করবে (স্টোরেজে বদলানো যায়)।';

  @override
  String quranDlStart(String count) {
    return '$countটি আয়াত ডাউনলোড করুন';
  }

  @override
  String get quranDlPlayOffline => 'অফলাইনে শুনুন';

  @override
  String get quranDlStarted => 'ডাউনলোড শুরু হয়েছে। ডাউনলোড পাতায় দেখুন।';

  @override
  String get quranDlSeeDownloads => 'ডাউনলোড';

  @override
  String get quranDlFailed => 'ডাউনলোড শুরু করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get quranDlNoStorage =>
      'ফোনের অডিও ফোল্ডার খোলা যাচ্ছে না, তাই ডাউনলোড করা যাচ্ছে না।';

  @override
  String get quranDlQuranConfirmTitle => 'পুরো কুরআন ডাউনলোড করবেন?';

  @override
  String quranDlQuranConfirmBody(String count, String size) {
    return '$countটি ফাইল, প্রায় $size (আনুমানিক)। অনেক সময় লাগতে পারে, ফোনে এতটা জায়গা খালি থাকতে হবে।';
  }

  @override
  String get quranDlConfirm => 'ডাউনলোড করুন';

  @override
  String get quranDlCancel => 'বাতিল';

  @override
  String quranDlMb(String size) {
    return '$size এমবি';
  }

  @override
  String quranDlGb(String size) {
    return '$size জিবি';
  }

  @override
  String get quranDlPageTitle => 'ডাউনলোড';

  @override
  String get quranDlTabActive => 'চলমান';

  @override
  String get quranDlTabSaved => 'সংরক্ষিত';

  @override
  String quranDlReady(String done, String total) {
    return '$totalটির মধ্যে $doneটি প্রস্তুত';
  }

  @override
  String get quranDlPause => 'বিরতি দিন';

  @override
  String get quranDlResume => 'আবার চালান';

  @override
  String get quranDlRetry => 'আবার চেষ্টা করুন';

  @override
  String get quranDlWaiting => 'অপেক্ষায়';

  @override
  String get quranDlPaused => 'থামানো';

  @override
  String quranDlFailedSome(String count) {
    return '$countটি ফাইল আসেনি';
  }

  @override
  String get quranDlDone => 'সম্পন্ন';

  @override
  String get quranDlClearDone => 'শেষগুলো সরান';

  @override
  String get quranDlOffline => 'ইন্টারনেট নেই। ফিরে এলে ডাউনলোড চলবে।';

  @override
  String get quranDlWaitWifi => 'Wi-Fi-র অপেক্ষায়।';

  @override
  String get quranDlStorageFull =>
      'ফোনে জায়গা নেই। জায়গা খালি করে আবার চালান।';

  @override
  String get quranDlAppClosed =>
      'অ্যাপ পুরো বন্ধ করলে ডাউনলোড থামবে। অডিও পেজ খুললে আবার চলবে।';

  @override
  String get quranDlNoActive => 'এখন কিছু ডাউনলোড হচ্ছে না।';

  @override
  String get quranDlStorageRow => 'অডিও স্টোরেজ';

  @override
  String get quranDlSearch => 'সূরার নাম বা নম্বর লিখুন';

  @override
  String get quranDlNoSaved =>
      'এখনো কিছু সংরক্ষিত নেই। ইন্টারনেট ছাড়া শুনতে সূরা বা আয়াত ডাউনলোড করুন।';

  @override
  String get quranDlChooseToListen => 'শোনার জন্য বেছে নিন';

  @override
  String get quranDlOfflineFooter => 'ইন্টারনেট ছাড়াই শুনতে পারবেন';

  @override
  String quranDlSavedPartial(String have, String total) {
    return '$have/$total আয়াত সংরক্ষিত';
  }

  @override
  String get quranDlWholeSurahShort => 'সম্পূর্ণ সূরা';

  @override
  String get quranDlReadyOffline => 'অফলাইনে প্রস্তুত';

  @override
  String quranDlPartOffline(String have, String total) {
    return '$totalটির মধ্যে $haveটি অফলাইনে';
  }

  @override
  String quranDlStartFrom(String ayah) {
    return 'আয়াত $ayah থেকে শুরু হবে';
  }

  @override
  String get quranDlPickStart => 'কোথা থেকে শুরু';

  @override
  String get quranDlDelete => 'ডাউনলোড মুছুন';

  @override
  String get quranDlDeleteTitle => 'ডাউনলোড মুছবেন?';

  @override
  String quranDlDeleteFiles(String count) {
    return '$countটি ফাইল মুছে যাবে';
  }

  @override
  String quranDlDeleteKeep(String keep, String count) {
    return 'অন্য রেঞ্জে থাকা $keepটি আয়াত রেখে $countটি ফাইল মুছবে।';
  }

  @override
  String get quranDlDeleteNothing =>
      'এখানকার সব ফাইল অন্য রেঞ্জে লাগে, তাই ফোন থেকে কিছু মুছবে না; শুধু এই তালিকা সরবে।';

  @override
  String quranDlFrees(String size) {
    return 'প্রায় $size খালি হবে';
  }

  @override
  String get quranDlDeleteYes => 'মুছে ফেলুন';

  @override
  String get quranDlDeleted => 'মুছে ফেলা হয়েছে';

  @override
  String get quranDlDeleteFailed => 'কিছু ফাইল মোছা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get quranStorageTitle => 'অডিও স্টোরেজ';

  @override
  String get quranStorageTotal => 'মোট';

  @override
  String get quranStorageDownloads => 'ডাউনলোড';

  @override
  String get quranStorageCache => 'অস্থায়ী ক্যাশ';

  @override
  String get quranStorageUnknown => 'আকার জানা যায়নি';

  @override
  String get quranStorageFree => 'জায়গা খালি করুন';

  @override
  String get quranStorageClearCache => 'ক্যাশ পরিষ্কার করুন';

  @override
  String get quranStorageClearCacheHint => 'ডাউনলোড থাকবে';

  @override
  String get quranStorageCleared => 'ক্যাশ পরিষ্কার হয়েছে';

  @override
  String get quranStorageManage => 'ডাউনলোড দেখুন';

  @override
  String get quranStorageWifiOnly => 'শুধু Wi-Fi-তে ডাউনলোড';

  @override
  String get quranStorageCacheLimit => 'ক্যাশের সীমা';

  @override
  String get quranStorageEmpty => 'এই ফোনে কোনো তিলাওয়াত রাখা নেই।';

  @override
  String get quranDlDeletePlaying =>
      'এর কিছু অংশ এখন বাজছে। মুছলে তিলাওয়াত থামবে।';

  @override
  String quranDlSavedRow(String reciter, String quality) {
    return '$reciter · $quality';
  }

  @override
  String quranDlPickAyah(String ayah) {
    return 'আয়াত $ayah';
  }

  @override
  String get quranDlNoMatch => 'মিলে যায় এমন কিছু সংরক্ষিত নেই।';

  @override
  String get quranDlLoading => 'লোড হচ্ছে…';

  @override
  String get quranDlCouldNotPlay => 'চালু করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String quranDlQueued(String count) {
    return 'আরও $countটি অপেক্ষায়';
  }

  @override
  String get quranDlSettings => 'স্টোরেজ সেটিংস';

  @override
  String get quranDlCancelJob => 'ডাউনলোড বাতিল';

  @override
  String get quranDlCancelKeeps => 'যেগুলো নেমে গেছে সেগুলো থাকবে।';

  @override
  String get quranStorageCacheHelp =>
      'সম্প্রতি অনলাইনে শোনা তিলাওয়াত, কিছুদিন রাখা হয়। নিজে থেকেই মুছে যায়।';

  @override
  String get quranStorageDownloadsHelp => 'অফলাইনে শুনতে যা ডাউনলোড করেছেন।';

  @override
  String quranRecoverTitle(String ayah) {
    return '$ayah শোনা যাচ্ছে না';
  }

  @override
  String quranRecoverWhere(String surah, String range) {
    return '$surah · $range';
  }

  @override
  String get quranRecoverOffline =>
      'ইন্টারনেট নেই, আর এই আয়াতটি ফোনে নামানো নেই।';

  @override
  String get quranRecoverLocal =>
      'এই আয়াতের ডাউনলোড করা ফাইলটি নেই বা খোলা যাচ্ছে না।';

  @override
  String get quranRecoverNetwork => 'লোড করার সময় সংযোগ কেটে গেছে।';

  @override
  String get quranRecoverServer => 'তিলাওয়াতের সার্ভার এখন সাড়া দিচ্ছে না।';

  @override
  String get quranRecoverMissing =>
      'এই কারির এই আয়াতের রেকর্ডিং পাওয়া যায়নি।';

  @override
  String get quranRecoverCorrupt => 'অডিও ফাইলটি নষ্ট।';

  @override
  String get quranRecoverUnsupported =>
      'এই ফোন এই অডিও ফাইলটি চালাতে পারছে না।';

  @override
  String get quranRecoverOther => 'বাজাতে গিয়ে সমস্যা হয়েছে।';

  @override
  String get quranRecoverTried =>
      'এই আয়াতের সব উৎস চেষ্টা করা হয়েছে। কিছু বাদ দেওয়া হয়নি।';

  @override
  String get quranRecoverRetry => 'আবার চেষ্টা করুন';

  @override
  String quranRecoverSkipTo(String ayah) {
    return '$ayah থেকে চালান';
  }

  @override
  String get quranRecoverStop => 'এখানেই থামুন';

  @override
  String get quranRecoverSkipNote => 'বাদ দেওয়া আয়াত শোনা হিসেবে ধরা হবে না।';

  @override
  String get quranDoneTitle => 'শোনা শেষ হয়েছে';

  @override
  String get quranDonePartialTitle => 'রেঞ্জের কিছু অংশ শোনা হয়েছে';

  @override
  String quranDoneHeard(String count) {
    return '$countটি আয়াত শুনেছেন';
  }

  @override
  String quranDonePartial(String heard, String total, String left) {
    return '$totalটির মধ্যে $heardটি আয়াত শুনেছেন · বাকি $leftটি';
  }

  @override
  String get quranDoneAgain => 'আবার শুনুন';

  @override
  String quranDoneNext(String count, String from, String to) {
    return 'পরের $countটি আয়াত শুনুন ($from–$to)';
  }

  @override
  String get quranDoneOther => 'অন্য রেঞ্জ বেছে নিন';

  @override
  String quranDoneRemaining(String count) {
    return 'বাকি $countটি আয়াত শুনুন';
  }

  @override
  String get quranDoneClose => 'বন্ধ করুন';

  @override
  String get quranListenThisSurah => 'এই সূরা শুনুন';

  @override
  String get quranListenThisRange => 'এই রেঞ্জ শুনুন';

  @override
  String get quranListenFromHere => 'এখান থেকে শুনুন';

  @override
  String get quranListenAyahOnly => 'আয়াতটি শুনুন';

  @override
  String get quranDlPlaylist => 'প্লেলিস্ট';

  @override
  String get quranPlaylistsTitle => 'আমার প্লেলিস্ট';

  @override
  String quranPlaylistsCount(String count) {
    return '$countটি প্লেলিস্ট';
  }

  @override
  String get quranPlaylistsOpenHint => 'নিজের সাজানো সূরা আর আয়াত';

  @override
  String get quranPlaylistNew => 'নতুন প্লেলিস্ট';

  @override
  String get quranPlaylistsEmptyTitle => 'এখনো কোনো প্লেলিস্ট নেই';

  @override
  String get quranPlaylistsEmptyBody =>
      'নিজের পছন্দের ক্রমে সূরা আর আয়াত সাজিয়ে এক চাপে শুনুন।';

  @override
  String quranPlaylistMeta(String entries, String ayahs) {
    return '$entriesটি অংশ · $ayahs আয়াত';
  }

  @override
  String quranPlaylistMinutes(String minutes) {
    return 'প্রায় $minutes মিনিট';
  }

  @override
  String get quranPlaylistNoItems => 'এখনো কোনো অংশ নেই';

  @override
  String get quranPlaylistNoItemsBody =>
      'একটা সূরা, একটা আয়াত বা কয়েকটা আয়াত যোগ করুন।';

  @override
  String get quranPlaylistPlay => 'প্লেলিস্ট শুনুন';

  @override
  String quranPlaylistContinueFrom(String item) {
    return 'অংশ $item থেকে চালিয়ে যান';
  }

  @override
  String get quranPlaylistPlayingNow => 'এখন বাজছে';

  @override
  String get quranPlaylistItems => 'অংশগুলো';

  @override
  String get quranPlaylistAddItem => 'অংশ যোগ করুন';

  @override
  String get quranPlaylistEditItem => 'অংশ বদলান';

  @override
  String get quranPlaylistAddButton => 'যোগ করুন';

  @override
  String quranPlaylistItemAdded(String name) {
    return '“$name”-এ যোগ হয়েছে';
  }

  @override
  String get quranPlaylistItemRemoved => 'অংশটি সরানো হয়েছে';

  @override
  String get quranPlaylistRemoveItem => 'প্লেলিস্ট থেকে সরান';

  @override
  String get quranPlaylistPlayFromHere => 'এখান থেকে শুনুন';

  @override
  String get quranPlaylistRename => 'নাম বদলান';

  @override
  String get quranPlaylistDuplicate => 'কপি করুন';

  @override
  String get quranPlaylistDelete => 'প্লেলিস্ট মুছুন';

  @override
  String get quranPlaylistManage => 'প্লেলিস্টের অপশন';

  @override
  String quranPlaylistDeleteTitle(String name) {
    return '“$name” মুছবেন?';
  }

  @override
  String get quranPlaylistDeleteBody =>
      'শুধু প্লেলিস্টটি মুছবে। ডাউনলোড করা তিলাওয়াত, বুকমার্ক আর কালেকশন থাকবে।';

  @override
  String get quranPlaylistDeleted => 'প্লেলিস্ট মুছে ফেলা হয়েছে';

  @override
  String quranPlaylistCreated(String name) {
    return '“$name” তৈরি হয়েছে';
  }

  @override
  String get quranPlaylistNameTitle => 'প্লেলিস্টের নাম';

  @override
  String get quranPlaylistNameHint => 'যেমন: ঘুমানোর আগে';

  @override
  String get quranPlaylistErrNameEmpty => 'প্লেলিস্টের একটা নাম দিন';

  @override
  String get quranPlaylistErrNameTaken => 'এই নামে আরেকটি প্লেলিস্ট আছে';

  @override
  String get quranPlaylistErrNewer =>
      'অ্যাপের নতুন সংস্করণে সংরক্ষিত। বদলাতে অ্যাপ আপডেট করুন।';

  @override
  String get quranPlaylistErrAccount =>
      'অ্যাকাউন্ট বদলেছে, তাই কিছু সংরক্ষণ হয়নি।';

  @override
  String get quranPlaylistErrGeneric => 'সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get quranPlaylistPlayEmpty => 'আগে একটা অংশ যোগ করুন';

  @override
  String get quranPlaylistPlayNoSource => 'এই কারির তিলাওয়াত পাওয়া যায়নি';

  @override
  String get quranPlaylistPlayFailed =>
      'প্লেয়ার চালু হয়নি। আবার চেষ্টা করুন।';

  @override
  String get quranPlaylistSettings => 'শোনার সেটিং';

  @override
  String get quranPlaylistSettingsHint =>
      'এই প্লেলিস্ট বাজলে প্রতিবার নিজে থেকে চালু হবে।';

  @override
  String get quranPlaylistSettingsNone =>
      'প্লেয়ারের সেটিংয়ে, একবার, শুরু থেকে বাজবে';

  @override
  String get quranPlaylistEachAyah => 'প্রতিটি আয়াত';

  @override
  String get quranPlaylistGap => 'প্রতি আয়াতের পর বিরতি';

  @override
  String get quranPlaylistWhole => 'পুরো প্লেলিস্ট';

  @override
  String get quranPlaylistSpeed => 'গতি';

  @override
  String get quranPlaylistSpeedPlayer => 'প্লেয়ারের মতো';

  @override
  String get quranPlaylistStart => 'শুরু হবে';

  @override
  String get quranPlaylistStartBeginning => 'শুরু থেকে';

  @override
  String get quranPlaylistStartLast => 'যেখানে থেমেছিল';

  @override
  String get quranPlaylistReciter => 'কারি';

  @override
  String get quranPlaylistReciterUsual => 'আপনার সাধারণ কারি';

  @override
  String get quranPlaylistReciterOwn => 'এই প্লেলিস্টের নিজের কারি';

  @override
  String get quranPlaylistUseUsualReciter => 'সাধারণ কারি ব্যবহার করুন';

  @override
  String get quranPlaylistSettingsSave => 'সেটিং সংরক্ষণ করুন';

  @override
  String get quranPlaylistSettingsReset => 'প্লেয়ারের সেটিং ব্যবহার করুন';

  @override
  String get quranPlaylistSettingsSaved => 'শোনার সেটিং সংরক্ষিত';

  @override
  String quranPlaylistChipAyah(String count) {
    return 'প্রতি আয়াত $count';
  }

  @override
  String quranPlaylistChipWhole(String count) {
    return 'পুরো প্লেলিস্ট $count';
  }

  @override
  String quranPlaylistChipGap(String gap) {
    return 'বিরতি: $gap';
  }

  @override
  String quranPlaylistChipSpeed(String speed) {
    return 'গতি ${speed}x';
  }

  @override
  String get quranPlaylistChipResume => 'যেখানে থেমেছিল সেখান থেকে';

  @override
  String get quranPlaylistOffline => 'অফলাইনে শোনা';

  @override
  String get quranPlaylistDlNot => 'এখনো ডাউনলোড করা হয়নি। ইন্টারনেটে বাজবে।';

  @override
  String quranPlaylistDlPartial(String present, String total) {
    return '$totalটির মধ্যে $presentটি ফাইল ফোনে আছে';
  }

  @override
  String get quranPlaylistDlReady => 'ইন্টারনেট ছাড়াই শোনার জন্য তৈরি';

  @override
  String get quranPlaylistDlQueued => 'ডাউনলোডের অপেক্ষায়';

  @override
  String quranPlaylistDlDownloading(String done, String total) {
    return 'ডাউনলোড হচ্ছে: $totalটির মধ্যে $doneটি';
  }

  @override
  String get quranPlaylistDlPaused => 'ডাউনলোড থেমে আছে';

  @override
  String quranPlaylistDlMissingNew(String count) {
    return 'নতুন $countটি ফাইল নামানো বাকি';
  }

  @override
  String get quranPlaylistDlFailed => 'কিছু ফাইল নামেনি';

  @override
  String quranPlaylistDlOnPhone(String size) {
    return 'ফোনে $size';
  }

  @override
  String get quranPlaylistDlShared =>
      'অন্য তিলাওয়াতের জন্য নামানো ফাইলই ব্যবহার হয়, আলাদা কপি হয় না।';

  @override
  String quranPlaylistDlDownload(String size) {
    return 'ডাউনলোড করুন (প্রায় $size)';
  }

  @override
  String quranPlaylistDlDownloadRest(String size) {
    return 'বাকিগুলো ডাউনলোড (প্রায় $size)';
  }

  @override
  String get quranPlaylistDlRemoveTitle => 'এই প্লেলিস্টের ডাউনলোড মুছবেন?';

  @override
  String quranPlaylistDlRemoveBody(String remove, String size) {
    return '$removeটি ফাইল মুছবে, প্রায় $size খালি হবে।';
  }

  @override
  String quranPlaylistDlRemoveKeep(String keep) {
    return '$keepটি ফাইল থাকবে, কারণ অন্য তিলাওয়াত বা প্লেলিস্টে লাগে।';
  }

  @override
  String get quranPlaylistDlRemoveNothing =>
      'সব ফাইল অন্য কিছুতে লাগে, তাই কিছুই মুছবে না।';

  @override
  String get quranPlaylistDlRemoved =>
      'ডাউনলোড মুছে ফেলা হয়েছে। প্লেলিস্ট থাকছে।';

  @override
  String get quranPlaylistDlNoStorage => 'ফোনের স্টোরেজ পড়া যায়নি';

  @override
  String get quranPlaylistAddTo => 'প্লেলিস্টে যোগ করুন';

  @override
  String get quranPlaylistOpen => 'খুলুন';

  @override
  String get quranPlaylistAddSurah => 'এই সূরা প্লেলিস্টে যোগ করুন';

  @override
  String get quranPlaylistAddRange => 'এই আয়াতগুলো প্লেলিস্টে যোগ করুন';

  @override
  String get quranPlaylistListenAll => 'সব শুনুন';

  @override
  String get quranPlaylistAddShort => 'প্লেলিস্টে যোগ';

  @override
  String quranPlaylistLeftOut(String count) {
    return '$countটি বাদ পড়েছে (আয়াত নয়, বা আর নেই)';
  }

  @override
  String quranPlayerPlaylistItem(String item, String total) {
    return 'অংশ $item/$total';
  }

  @override
  String get quranPlayerPreviousItem => 'আগের অংশ';

  @override
  String get quranPlayerNextItem => 'পরের অংশ';

  @override
  String get quranPlayerItemsTitle => 'অংশগুলো';

  @override
  String get quranPlayerFromCollection => 'একটি কালেকশন';

  @override
  String get quranPlayerFromBookmarks => 'বুকমার্ক';

  @override
  String get quranPlayerOpenPlaylist => 'প্লেলিস্ট খুলুন';
}
