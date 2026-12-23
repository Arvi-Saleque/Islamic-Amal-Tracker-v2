// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Amal Tracker';

  @override
  String get today => 'Today';

  @override
  String get prayer => 'Prayer';

  @override
  String get prayerHeaderSubtitle => 'Track your daily salah with consistency';

  @override
  String get activeNow => 'ACTIVE NOW';

  @override
  String get upcoming => 'UPCOMING';

  @override
  String get amal => 'Amal';

  @override
  String get dhikr => 'Dhikr';

  @override
  String get reading => 'Reading';

  @override
  String get dua => 'Dua';

  @override
  String get reflection => 'Reflection';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get todaySubtitle => 'Track today\'s prayers, routines, and progress.';

  @override
  String get localDatabaseError => 'Local database error';

  @override
  String get preparingOfflineData => 'Preparing offline data';

  @override
  String get creatingTodayOfflineData =>
      'Creating today prayer logs and default categories';

  @override
  String get todayPrayerLogs => 'Today prayer logs';

  @override
  String fixedPrayersReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString fixed prayers ready';
  }

  @override
  String get dailyAmalCategories => 'Daily Amal categories';

  @override
  String defaultCategoriesReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString default categories';
  }

  @override
  String get dhikrCategories => 'Dhikr categories';

  @override
  String counterGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString counter groups';
  }

  @override
  String get readingCategories => 'Reading categories';

  @override
  String progressGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString progress groups';
  }

  @override
  String get privateReflectionCategories => 'Private reflection categories';

  @override
  String positiveTrackingGroupsReady(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString positive tracking groups';
  }

  @override
  String get loadingFromLocalDatabase => 'Loading from local database';

  @override
  String get prayerSetup => 'Prayer setup';

  @override
  String todayPrayerSetupTitle(String prayerName, int rakat) {
    final intl.NumberFormat rakatNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String rakatString = rakatNumberFormat.format(rakat);

    return '$prayerName - $rakatString fard rakat';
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

    return 'Fard: $fardStatus | Sunnah before: $sunnahBeforeString | Sunnah after: $sunnahAfterString';
  }

  @override
  String get prayerSubtitle =>
      'Record fard, sunnah, jamaat, late, missed, and kaza states.';

  @override
  String get amalSubtitle =>
      'Create fully custom daily amal items and routines.';

  @override
  String get dhikrSubtitle =>
      'Count dhikr, durood, miswak, and other repeatable targets.';

  @override
  String get readingSubtitle =>
      'Track Quran, hadith, tafsir, and Islamic reading progress.';

  @override
  String get duaSubtitle => 'Browse curated duas and attach them to routines.';

  @override
  String get reflectionSubtitle => 'Private self-review and daily improvement';

  @override
  String get reportsSubtitle =>
      'Review progress with gentle consistency and comeback streaks.';

  @override
  String get settingsSubtitle =>
      'Manage language, theme, prayer settings, reminders, and privacy.';

  @override
  String get onboardingWelcomeTitle => 'Begin with clarity';

  @override
  String get onboardingWelcomeDescription =>
      'Set up a calm, private space for prayer, daily amal, dhikr, reading, dua, and reflection.';

  @override
  String get onboardingWelcomeSubtitle =>
      'Build your daily prayer, dhikr, reading and amal routine with clarity.';

  @override
  String get onboardingPrivateTitle => 'Your data stays local';

  @override
  String get onboardingPrivateDescription =>
      'Your tracking and reflection notes stay on this device unless you choose otherwise later.';

  @override
  String get onboardingPrayerTimesTitle => 'Prayer times need your location';

  @override
  String get onboardingPrayerTimesDescription =>
      'Use current location or enter coordinates manually. If you skip this, no location is saved and prayer times stay hidden until you configure them.';

  @override
  String get onboardingReadyTitle => 'Start gently';

  @override
  String get onboardingReadyDescription =>
      'Your starter trackers are ready. Begin with one small action and let consistency grow at a human pace.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingContinueManually => 'Continue manually';

  @override
  String get onboardingSkipForNow => 'Skip for now';

  @override
  String get onboardingSetLocation => 'Set location';

  @override
  String get onboardingStartTracking => 'Start tracking';

  @override
  String get onboardingStartUsingApp => 'Start using Amal Tracker';

  @override
  String get onboardingLocationSheetSubtitle =>
      'Optional. Save a real location now, or leave it empty and configure it later.';

  @override
  String get resetOnboardingTitle => 'Reset onboarding';

  @override
  String get resetOnboardingDescription =>
      'Show the first-time setup flow again on the next app start.';

  @override
  String get resetOnboardingDone => 'Onboarding has been reset.';

  @override
  String get onboardingStepWelcome => 'Welcome';

  @override
  String get onboardingStepLanguage => 'Language';

  @override
  String get onboardingStepTheme => 'Theme';

  @override
  String get onboardingStepLocation => 'Location';

  @override
  String get onboardingStepPrayerRules => 'Prayer rules';

  @override
  String get onboardingStepNotifications => 'Notifications';

  @override
  String get onboardingStepFinish => 'Finish';

  @override
  String get onboardingLanguageTitle => 'Choose your language';

  @override
  String get onboardingLanguageSubtitle =>
      'You can change this later from Settings.';

  @override
  String get onboardingUseSystemLanguage => 'Use system language';

  @override
  String get onboardingUseSystemLanguageDescription =>
      'Follow your device language when the app starts.';

  @override
  String get onboardingEnglish => 'English';

  @override
  String get onboardingEnglishDescription =>
      'Use English for the app interface.';

  @override
  String get onboardingBangla => 'বাংলা';

  @override
  String get onboardingBanglaDescription => 'Use Bangla for the app interface.';

  @override
  String get onboardingThemeTitle => 'Choose your theme';

  @override
  String get onboardingThemeSubtitle =>
      'Pick the look that feels calm and comfortable for daily use.';

  @override
  String get onboardingThemeChoiceDescription =>
      'Preview the app with this calm visual mood.';

  @override
  String get onboardingUseCurrentLocation => 'Use current location';

  @override
  String get onboardingUseCurrentLocationDescription =>
      'Grant permission and save your real location for prayer times.';

  @override
  String get onboardingManualLocation => 'Set location manually';

  @override
  String get onboardingManualLocationDescription =>
      'Enter coordinates yourself without using device location.';

  @override
  String get onboardingSkipLocation => 'Skip location';

  @override
  String get onboardingSkipLocationDescription =>
      'No location will be saved. Prayer times can be configured later.';

  @override
  String get onboardingLocationTitle => 'Set your prayer time location';

  @override
  String get onboardingLocationBoldMessage =>
      'Your location is needed only to calculate accurate local prayer times.';

  @override
  String get onboardingLocationTrackingInfo =>
      'Amal Tracker does not need your location for daily amal, dhikr, reading, dua or reflection tracking. These features work fully without location.';

  @override
  String get onboardingLocationDisabledWarning =>
      'If location is not turned on, prayer times and prayer-time-based reminders will stay disabled until you set a location.';

  @override
  String get onboardingLocationSuccess => 'Location set successfully.';

  @override
  String get onboardingLocationDeniedManual =>
      'Location was not enabled. You can still use the app manually.';

  @override
  String get onboardingLocationTryAgain => 'Try again';

  @override
  String get onboardingManualLocationHelper =>
      'You can enter coordinates manually if location permission is not available.';

  @override
  String get onboardingLocationNameLabel => 'City / area name';

  @override
  String get onboardingSaveManualLocation => 'Save location';

  @override
  String get onboardingPrayerRulesTitle => 'Prayer time rules';

  @override
  String get onboardingPrayerRulesDescription =>
      'These rules help calculate prayer times more accurately for your location.';

  @override
  String get onboardingPrayerRulesNoLocationInfo =>
      'Prayer time rules are saved, but prayer times will appear after you set a location.';

  @override
  String get onboardingMadhhabSection => 'Madhhab';

  @override
  String get onboardingMadhhabHanafiDescription => 'Use Hanafi Asr timing.';

  @override
  String get onboardingMadhhabStandardDescription =>
      'Use Shafi, Maliki, and Hanbali Asr timing.';

  @override
  String get onboardingAdjustPrayerRules => 'Adjust prayer rules';

  @override
  String get onboardingSetupModeTitle => 'How do you want to begin?';

  @override
  String get onboardingSetupModeSubtitle =>
      'You can start simple and customize everything later.';

  @override
  String get onboardingManualMode => 'Full Manual Mode';

  @override
  String get onboardingManualModeDescription =>
      'Start with an empty flexible setup. You will create your own daily amal, dhikr, reading and reflection items.';

  @override
  String get onboardingPresetMode => 'Preset mode';

  @override
  String get onboardingPresetModeDescription =>
      'Choose a gentle starter direction. Presets are not applied until you confirm them later.';

  @override
  String get onboardingPresetGentle => 'Gentle';

  @override
  String get onboardingPresetGentleDescription =>
      'A light start for one or two daily habits.';

  @override
  String get onboardingPresetBalanced => 'Balanced Starter Preset';

  @override
  String get onboardingPresetBalancedDescription =>
      'Start with a small balanced routine for prayer, dhikr, reading and daily amal.';

  @override
  String get onboardingPresetFocused => 'Focused';

  @override
  String get onboardingPresetFocusedDescription =>
      'A stronger setup for users who already have a daily rhythm.';

  @override
  String get onboardingPresetPrayerFocused => 'Prayer-Focused Preset';

  @override
  String get onboardingPresetPrayerFocusedDescription =>
      'Focus first on prayer consistency, sunnah and kaza tracking.';

  @override
  String get onboardingPresetDhikrQuran => 'Everyday amal';

  @override
  String get onboardingPresetDhikrQuranDescription =>
      'Morning and evening azkar, tasbih after prayers, sunnah dhikr, Quran, Duha, Tahajjud and a few surahs, each at its own time.';

  @override
  String get onboardingItemSubhanallah => 'SubhanAllah';

  @override
  String get onboardingItemAlhamdulillah => 'Alhamdulillah';

  @override
  String get onboardingItemAllahuAkbar => 'Allahu Akbar';

  @override
  String get onboardingItemAstaghfirullah => 'Astaghfirullah';

  @override
  String get onboardingItemDurood => 'Durood';

  @override
  String get onboardingItemQuran10 => 'Quran 10 minutes';

  @override
  String get onboardingItemHadith => 'Hadith 1–2';

  @override
  String get onboardingItemTafsir10 => 'Tafsir 10 minutes';

  @override
  String get onboardingStarterChoiceTitle => 'How do you want to start?';

  @override
  String get onboardingStarterManualTitle => 'I\'ll set it up myself';

  @override
  String get onboardingStarterManualDescription =>
      'Start with an empty tracker and add your own amal later.';

  @override
  String get onboardingPresetPreviewTitle => 'This preset adds';

  @override
  String get onboardingPresetGroupDhikr => 'Dhikr';

  @override
  String get onboardingPresetGroupReading => 'Quran & reading';

  @override
  String get onboardingPresetGroupSurah => 'Amal & surahs';

  @override
  String onboardingPresetTimes(String count) {
    return '$count times';
  }

  @override
  String get onboardingPresetNoReminders =>
      'No extra reminders are added. You can turn one on for any amal later.';

  @override
  String get onboardingPresetStudentBusy => 'Student / Busy Routine';

  @override
  String get onboardingPresetStudentBusyDescription =>
      'Start with a light routine that is easy to maintain.';

  @override
  String get onboardingNotificationsTitle =>
      'Reminders stay under your control';

  @override
  String get onboardingNotificationsDescription =>
      'Enable reminders only when you want them. Prayer-relative reminders wait until prayer settings exist.';

  @override
  String get onboardingNotificationsSetupTitle => 'Enable gentle reminders?';

  @override
  String get onboardingNotificationsSetupSubtitle =>
      'Reminders can help you stay consistent without pressure.';

  @override
  String get onboardingNotificationsOptionalInfo =>
      'Notifications are optional. You can use Amal Tracker fully without them.';

  @override
  String get onboardingEnableReminders => 'Enable reminders';

  @override
  String get onboardingEnableRemindersDescription =>
      'Ask permission and prepare eligible reminders for your setup.';

  @override
  String get onboardingNotNow => 'Not now';

  @override
  String get onboardingNotNowDescription =>
      'No permission will be requested. You can enable reminders later.';

  @override
  String get onboardingPrayerRemindersNeedLocation =>
      'Prayer-time reminders will become available after you set your location.';

  @override
  String get onboardingNotificationPermissionDenied =>
      'Notifications were not enabled. You can turn them on later.';

  @override
  String get onboardingEnableNotifications => 'Prepare reminders';

  @override
  String get onboardingEnableNotificationsDescription =>
      'Keep notification setup in mind for reminders you create later.';

  @override
  String get onboardingSkipNotifications => 'Skip reminders';

  @override
  String get onboardingSkipNotificationsDescription =>
      'You can turn reminders on from any tracker when you need them.';

  @override
  String get onboardingFinishTitle => 'Your space is ready';

  @override
  String get onboardingFinishDescription =>
      'Begin with one sincere action. The app will grow with your routine.';

  @override
  String get onboardingFinishReadyTitle => 'You are ready to begin';

  @override
  String get onboardingFinishStartSmallMessage =>
      'Start small. Consistency matters more than perfection.';

  @override
  String get onboardingSummaryLanguage => 'Language';

  @override
  String get onboardingSummaryTheme => 'Theme';

  @override
  String get onboardingSummaryLocation => 'Location';

  @override
  String get onboardingSummaryPrayerRules => 'Prayer rules';

  @override
  String get onboardingSummarySetupMode => 'Setup mode';

  @override
  String get onboardingSummaryNotifications => 'Notifications';

  @override
  String get onboardingSummaryNotificationsEnabled => 'Enabled';

  @override
  String get onboardingSummaryManual => 'Manual';

  @override
  String get onboardingSummarySystemDefault => 'System default';

  @override
  String get onboardingNotSetYet => 'Not set yet';

  @override
  String get onboardingFinishSummaryPrivacy => 'Private tracking stays local.';

  @override
  String get onboardingFinishSummaryPrayerTimes =>
      'Prayer times appear only after a real location is saved.';

  @override
  String get onboardingFinishSummaryRoutine =>
      'Starter presets are optional and never forced.';

  @override
  String get foundationStatus => 'Foundation ready';

  @override
  String get foundationDescription =>
      'The app shell, routes, theme tokens, and localization are in place. Feature modules can now be added on top of this structure.';

  @override
  String get offlineFirst => 'Offline-first';

  @override
  String get offlineFirstDescription =>
      'Local data will be the source of truth so tracking works without internet.';

  @override
  String get dynamicEngine => 'Dynamic tracker engine';

  @override
  String get dynamicEngineDescription =>
      'Prayer, amal, dhikr, reading, dua, and reflection will share one flexible foundation.';

  @override
  String get privacyFirst => 'Privacy-first';

  @override
  String get privacyFirstDescription =>
      'Sensitive reflection data should stay local unless the user explicitly enables sync.';

  @override
  String get themeSectionTitle => 'Theme';

  @override
  String get themeSectionDescription =>
      'Choose a calm Islamic visual mood for the app foundation.';

  @override
  String get themeMinimalWhite => 'Minimal White';

  @override
  String get themeSoftGreen => 'Soft Green';

  @override
  String get themeIvoryGold => 'Ivory Gold';

  @override
  String get themeBlackGold => 'Black Gold';

  @override
  String get themeRamadanEmber => 'Ramadan Ember';

  @override
  String get themeMosqueAqua => 'Mosque Aqua';

  @override
  String get themeEmeraldEmber => 'Emerald Ember';

  @override
  String get themeDeepTealNight => 'Deep Teal Night';

  @override
  String get themeManuscriptSepia => 'Manuscript Sepia';

  @override
  String get themeLanternGold => 'Lantern Gold';

  @override
  String get themeIamLight => 'IAM Light';

  @override
  String get themeIamDark => 'IAM Dark';

  @override
  String get addDailyAmal => 'Add Amal';

  @override
  String get editDailyAmal => 'Edit Amal';

  @override
  String get noDailyAmalItems => 'No daily amal items yet';

  @override
  String get addFirstAmal =>
      'Create your first daily amal and it will appear here for today\'s checklist.';

  @override
  String get itemName => 'Item name';

  @override
  String get itemNameRequired => 'Enter an item name';

  @override
  String get category => 'Category';

  @override
  String get categoryMiswak => 'Miswak';

  @override
  String get categoryNaflPrayer => 'Nafl Prayer';

  @override
  String get categoryQuran => 'Quran';

  @override
  String get categoryDua => 'Dua';

  @override
  String get categoryMasnunAmal => 'Masnun Amal';

  @override
  String get categoryCharity => 'Charity';

  @override
  String get categoryParents => 'Parents';

  @override
  String get categoryGoodCharacter => 'Good Character';

  @override
  String get categoryCustom => 'Custom';

  @override
  String get manageCategories => 'Manage categories';

  @override
  String get addCategory => 'New Category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Category Name';

  @override
  String get categoryNameRequired => 'Category name is required';

  @override
  String get defaultCategory => 'Default category';

  @override
  String get edit => 'Edit';

  @override
  String get archive => 'Remove';

  @override
  String get archiveItemTitle => 'Remove amal?';

  @override
  String archiveItemMessage(String itemName) {
    return 'Remove $itemName from the checklist? Old history will stay safe.';
  }

  @override
  String get archiveCategoryTitle => 'Remove category?';

  @override
  String archiveCategoryMessage(String categoryName) {
    return 'Remove $categoryName? Items in this category will be hidden, but old history will stay safe.';
  }

  @override
  String get all => 'All';

  @override
  String get todaysProgress => 'Today\'s progress';

  @override
  String get completed => 'completed';

  @override
  String get categoryProgress => 'Category progress';

  @override
  String get dailyChecklist => 'Daily checklist';

  @override
  String get noItemsInCategory => 'No items in this category yet.';

  @override
  String get addFromPresets => 'Add from presets';

  @override
  String get presets => 'Presets';

  @override
  String get presetAdded => 'Preset added to your checklist';

  @override
  String get presetAddedWithReminderFailures =>
      'Preset added, but some reminders could not be created.';

  @override
  String get presetBasicReading => 'Basic Reading Routine';

  @override
  String get presetBasicReadingDescription =>
      'Establish a daily habit of 10 min Quran, 1-2 Hadith, and 10 min Tafsir.';

  @override
  String get presetDailyQuran10Min => 'Quran 10 minutes';

  @override
  String get presetHadith1_2 => 'Hadith 1-2';

  @override
  String get presetTafsir10Min => 'Tafsir 10 minutes';

  @override
  String get selectItemsToAdd => 'Select items to add to your routine';

  @override
  String get alreadyAdded => 'Already added';

  @override
  String get reflectionStatusRequired => 'Choose a reflection status';

  @override
  String get privateNoteSaved => 'Private note saved';

  @override
  String get presetMiswakStarter => 'Miswak Starter';

  @override
  String get presetMiswakStarterDescription =>
      'Sunnah of miswak with the five prayers, one amal in all five times.';

  @override
  String get presetAyatulKursiStarter => 'Ayatul Kursi Starter';

  @override
  String get presetAyatulKursiStarterDescription =>
      'Ayatul Kursi after every obligatory prayer, one amal in all five times.';

  @override
  String get presetQuranStarter => 'Quran Starter';

  @override
  String get presetQuranStarterDescription =>
      'Surah Yasin, Waqiah, and Mulk with reminders.';

  @override
  String get presetBasicDailyStarter => 'Basic Daily Starter';

  @override
  String get presetBasicDailyStarterDescription =>
      'Essential daily habits like charity and helping others.';

  @override
  String get presetMiswakFajr => 'Miswak (Fajr)';

  @override
  String get presetMiswakDhuhr => 'Miswak (Dhuhr)';

  @override
  String get presetMiswakAsr => 'Miswak (Asr)';

  @override
  String get presetMiswakMaghrib => 'Miswak (Maghrib)';

  @override
  String get presetMiswakIsha => 'Miswak (Isha)';

  @override
  String get presetAyatulKursiFajr => 'Ayatul Kursi (Fajr)';

  @override
  String get presetAyatulKursiDhuhr => 'Ayatul Kursi (Dhuhr)';

  @override
  String get presetAyatulKursiAsr => 'Ayatul Kursi (Asr)';

  @override
  String get presetAyatulKursiMaghrib => 'Ayatul Kursi (Maghrib)';

  @override
  String get presetAyatulKursiIsha => 'Ayatul Kursi (Isha)';

  @override
  String get presetSurahYasin => 'Surah Yasin';

  @override
  String get presetSurahWaqiah => 'Surah Waqiah';

  @override
  String get presetGiveCharity => 'Give Charity';

  @override
  String get presetHelpSomeone => 'Help Someone';

  @override
  String get presetUseMiswak => 'Use miswak';

  @override
  String get presetAyatulKursi => 'Ayatul Kursi';

  @override
  String get onboardingPresetAfterEveryPrayer => 'after every prayer';

  @override
  String get presetCategoryMiswak => 'Miswak';

  @override
  String get presetReadSurahMulk => 'Surah Mulk';

  @override
  String get presetCategoryQuran => 'Quran';

  @override
  String get presetMakeDuaForParents => 'Make dua for parents';

  @override
  String get presetCategoryDua => 'Dua';

  @override
  String get presetMorningAzkar => 'Morning azkar';

  @override
  String get presetEveningAzkar => 'Evening azkar';

  @override
  String get presetCategoryMasnunAmal => 'Masnun Amal';

  @override
  String get presetTwoRakahNafl => 'Two rakah nafl';

  @override
  String get presetCategoryNaflPrayer => 'Nafl Prayer';

  @override
  String get presetReadOnePageQuran => 'Read one page Quran';

  @override
  String get presetReviewShortSurah => 'Review a short surah';

  @override
  String get presetListenQuranRecitation => 'Listen to Quran recitation';

  @override
  String get presetBeginnerDhikr => 'Beginner Dhikr';

  @override
  String get presetBeginnerDhikrDescription =>
      'A simple daily dhikr counter for SubhanAllah, Alhamdulillah, Allahu Akbar.';

  @override
  String get presetSubhanAllah => 'SubhanAllah';

  @override
  String get presetAlhamdulillah => 'Alhamdulillah';

  @override
  String get presetAllahuAkbar => 'Allahu Akbar';

  @override
  String get presetCategoryPraise => 'Praise';

  @override
  String get presetDuroodShareef => 'Durood Shareef';

  @override
  String get presetAstaghfirullah => 'Astaghfirullah';

  @override
  String get presetCategorySeekingForgiveness => 'Seeking Forgiveness';

  @override
  String get presetMorningEveningDhikr => 'Morning & Evening Dhikr';

  @override
  String get presetMorningEveningDhikrDescription =>
      'Essential daily remembrance.';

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

    return '$completedString of $totalString complete • $percentString%';
  }

  @override
  String get addNewAmal => 'Add new amal';

  @override
  String get addAmalTitle => 'Add Amal';

  @override
  String get addAmalSubtitle => 'Choose how you want to add a new amal';

  @override
  String get createCustomAmal => 'Create custom amal';

  @override
  String get createCustomAmalDesc => 'Add your own daily task and schedule';

  @override
  String get addFromPresetsDescAmal => 'Tahajjud, Yasin, Mulk, Istighfar...';

  @override
  String get done => 'Done';

  @override
  String get pending => 'Pending';

  @override
  String get onPathOfPleasure => 'On the path of Allah\'s pleasure';

  @override
  String amongTotalAmal(int total) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Among $totalString amal today';
  }

  @override
  String get previousDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get goToToday => 'Go to today';

  @override
  String get prayerProgress => 'Prayer progress';

  @override
  String get fardComplete => 'fard complete';

  @override
  String get prayerChecklist => 'Prayer checklist';

  @override
  String get fard => 'Fard';

  @override
  String fardRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString fard rakat';
  }

  @override
  String sunnahBeforeRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Sunnah before: $countString rakat';
  }

  @override
  String sunnahAfterRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Sunnah after: $countString rakat';
  }

  @override
  String witrRakat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Witr: $countString rakat';
  }

  @override
  String get onTime => 'On time';

  @override
  String get late => 'Late';

  @override
  String get kaza => 'Kaza';

  @override
  String get missed => 'Missed';

  @override
  String get excused => 'Excused';

  @override
  String get prayerDayExcusedTitle => 'Excused all day';

  @override
  String get prayerDayExcusedHint =>
      'Unprayed fard of this day become excused.';

  @override
  String get congregation => 'Congregation';

  @override
  String get alone => 'Alone';

  @override
  String get prayed => 'Prayed';

  @override
  String get notApplicable => 'N/A';

  @override
  String get jamaah => 'Jamaah';

  @override
  String get fardPrayerTime => 'Fard prayer time';

  @override
  String get naflPrayerTime => 'Nafl prayer time';

  @override
  String get forbiddenTime => 'Forbidden time';

  @override
  String get tahajjudTime => 'Tahajjud time';

  @override
  String get prayerSettingsTitle => 'Prayer settings';

  @override
  String get jumuah => 'Jumuah';

  @override
  String get jumuahMode => 'Friday Jumuah mode';

  @override
  String get jumuahTracking => 'Use Jumuah on Fridays';

  @override
  String get jumuahTrackingDescription =>
      'When enabled, Friday Dhuhr becomes Jumuah with Jumuah, Dhuhr instead, missed, and excused options.';

  @override
  String get jumuahWithCongregation => 'Jumuah with congregation';

  @override
  String get dhuhrPrayedInstead => 'Dhuhr prayed instead';

  @override
  String get prayerTimes => 'Prayer times';

  @override
  String get prayerTimesNotConfiguredTitle =>
      'Prayer times are not set up yet. Set your location.';

  @override
  String get prayerTimesNotConfiguredSubtitle =>
      'Turn on location or set your location manually to see accurate prayer times.';

  @override
  String get prayerTimesSetLocationButton => 'Set location';

  @override
  String get prayerTimesUnavailable => 'Prayer times need a location';

  @override
  String get prayerTimesUnavailableDescription =>
      'Turn on location or set your location manually to see prayer times.';

  @override
  String get prayerTimeSettingsTitle => 'Prayer time settings';

  @override
  String get prayerTimeSettingsDescription =>
      'Choose your calculation rule and Asr rule.';

  @override
  String get prayerTimeSettingsDefaultConcept =>
      'If you are unsure about these calculation methods, it is perfectly fine to leave them on their default settings.';

  @override
  String get prayerTimeSettingsAccuracyNote =>
      'We are continuously working to make the prayer time calculations more accurate and reliable.';

  @override
  String get prayerLocationLabel => 'Location label';

  @override
  String get currentLocation => 'Current location';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get latitudeInvalid => 'Enter a latitude from -90 to 90';

  @override
  String get longitudeInvalid => 'Enter a longitude from -180 to 180';

  @override
  String get calculationMethod => 'Calculation rule';

  @override
  String get asrRule => 'Asr rule';

  @override
  String get highLatitudeRule => 'High-latitude rule';

  @override
  String get useCurrentLocation => 'Use current location';

  @override
  String get savePrayerTimeSettings => 'Save times';

  @override
  String get prayerTimeSettingsSaved => 'Prayer time settings saved';

  @override
  String get prayerSettingsSavedReminderUpdateFailed =>
      'Settings saved, but reminders could not be updated. Please try again.';

  @override
  String get locationServicesDisabled => 'Location services are disabled.';

  @override
  String get locationPermissionDenied => 'Location permission was denied.';

  @override
  String get locationPermissionDeniedForever =>
      'Location permission is permanently denied. Please enable it in app settings.';

  @override
  String get locationTimeout => 'Location request timed out. Please try again.';

  @override
  String get locationError => 'Could not fetch location.';

  @override
  String get fetchingLocation => 'Fetching location…';

  @override
  String get prayerTimeOffsetsTitle => 'Time adjustment (precaution)';

  @override
  String get prayerSettingsErrorInvalidLocation =>
      'Prayer times could not be calculated for this location. Please choose a valid location.';

  @override
  String get prayerTimeOffsetsDescription =>
      'Minutes added to each calculated time. The Bangladesh preset matches the Islamic Foundation timetable.';

  @override
  String get prayerOffsetPresetBangladesh => 'Bangladesh (Islamic Foundation)';

  @override
  String get prayerOffsetPresetNone => 'No adjustment';

  @override
  String prayerOffsetMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get prayerOffsetSunriseHint =>
      'Sunrise ends Fajr, so keeping it earlier is the safer side.';

  @override
  String get prayerOffsetDecrease => 'Decrease';

  @override
  String get prayerOffsetIncrease => 'Increase';

  @override
  String get prayerReminderWindowExpiringTitle => 'Keep prayer reminders on';

  @override
  String get prayerReminderWindowExpiringBody =>
      'Open the app once so the next days\' prayer reminders can be scheduled.';

  @override
  String get note => 'Note';

  @override
  String prayerNoteTitle(String prayerName) {
    return '$prayerName note';
  }

  @override
  String get fajr => 'Fajr';

  @override
  String get dhuhr => 'Dhuhr';

  @override
  String get asr => 'Asr';

  @override
  String get maghrib => 'Maghrib';

  @override
  String get isha => 'Isha';

  @override
  String get addDhikr => 'Add Dhikr';

  @override
  String get editDhikr => 'Edit Dhikr';

  @override
  String get dhikrName => 'Dhikr name';

  @override
  String get dhikrNameRequired => 'Enter a dhikr name';

  @override
  String get optionalTarget => 'Target count';

  @override
  String get dhikrSessionTargetOptional => 'Session Target (Optional)';

  @override
  String get targetCount => 'Target';

  @override
  String get targetCountInvalid => 'Enter a positive target count';

  @override
  String get dhikrProgress => 'Dhikr progress';

  @override
  String get totalDhikrToday => 'Total dhikr today';

  @override
  String get dhikrList => 'Dhikr list';

  @override
  String get dhikrCounter => 'Dhikr counter';

  @override
  String get addNewDhikr => 'Add new dhikr';

  @override
  String get addDhikrTitle => 'Add Dhikr';

  @override
  String get addDhikrSubtitle => 'Choose how you want to add a new dhikr';

  @override
  String get createCustomDhikr => 'Create custom dhikr';

  @override
  String get createCustomDhikrDesc => 'Create a custom dhikr to track daily';

  @override
  String get addFromPresetsDescDhikr =>
      'Morning, Evening, After Prayer Adhkar...';

  @override
  String get morning => 'Morning';

  @override
  String get plusOne => '+1';

  @override
  String get reset => 'Reset';

  @override
  String get noTarget => 'No target';

  @override
  String ofTarget(int target) {
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'of $targetString';
  }

  @override
  String ofTargetThisTime(String target) {
    return 'of $target this time';
  }

  @override
  String get noDhikrItems => 'No dhikr items yet';

  @override
  String get addFirstDhikr =>
      'Add a dhikr with a target count, then count it from here every day.';

  @override
  String get startFirstRemembrance => 'Start your first remembrance';

  @override
  String get addDhikrTargetBegin =>
      'Add a Dhikr target and begin with a calm heart.';

  @override
  String get addFirstDhikrButton => 'Add First Dhikr';

  @override
  String get progress => 'Progress';

  @override
  String get dhikrCategoryTasbih => 'Tasbih';

  @override
  String get dhikrCategoryIstighfar => 'Istighfar';

  @override
  String get dhikrCategoryDurood => 'Durood';

  @override
  String get dhikrCategoryMorning => 'Morning Dhikr';

  @override
  String get dhikrCategoryEvening => 'Evening Dhikr';

  @override
  String get removeDhikrTitle => 'Remove dhikr?';

  @override
  String removeDhikrMessage(String dhikrName) {
    return 'Remove $dhikrName from your dhikr list? Old history will stay safe.';
  }

  @override
  String get duaLibrary => 'Dua library';

  @override
  String get duaSearchHint => 'Search dua, meaning, source...';

  @override
  String get allDuas => 'All duas';

  @override
  String get favoriteDuas => 'Favorites';

  @override
  String get duasAvailable => 'Duas';

  @override
  String get savedDuas => 'Saved';

  @override
  String get source => 'Source';

  @override
  String get transliteration => 'Transliteration';

  @override
  String get meaning => 'Meaning';

  @override
  String get banglaMeaning => 'Bangla meaning';

  @override
  String get personalNote => 'Personal note';

  @override
  String get addPersonalNote => 'Add your own note';

  @override
  String get saveNote => 'Save note';

  @override
  String get noDuasFound => 'No duas found';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get favorite => 'Save dua';

  @override
  String get removeFavorite => 'Remove saved dua';

  @override
  String get addDuaToDailyAmal => 'Add to Daily Amal';

  @override
  String get duaAddedToDailyAmal => 'Added to Daily Amal';

  @override
  String get duaMarkedCompletedToday => 'Marked done in Daily Amal for today';

  @override
  String get duaAlreadyInDailyAmal => 'Already in Daily Amal';

  @override
  String get addReading => 'Add Reading';

  @override
  String get editReading => 'Edit Reading';

  @override
  String get readingPlanName => 'Reading plan name';

  @override
  String get readingPlanNameRequired => 'Enter a reading plan name';

  @override
  String get readingProgress => 'Reading progress';

  @override
  String get readingHeaderSubtitle =>
      'Track your Quran, hadith, tafsir, and Islamic book progress.';

  @override
  String get readingFocusSubtitle => 'Knowledge is light.';

  @override
  String get nextReading => 'Next Reading';

  @override
  String get plansCompleted => 'Plans Completed';

  @override
  String get dailyReadingFocus => 'Daily Reading Focus';

  @override
  String get totalReadingToday => 'Total reading today';

  @override
  String get readingList => 'Reading list';

  @override
  String get addNewReading => 'Add new reading';

  @override
  String get addReadingTitle => 'Add Reading';

  @override
  String get addReadingSubtitle => 'Choose how you want to track your reading';

  @override
  String get createCustomReading => 'Create custom reading';

  @override
  String get createCustomReadingDesc => 'Track any Islamic book or material';

  @override
  String get addFromPresetsDescReading => 'Quran, Hadith, Seerah, Tafsir...';

  @override
  String pagesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get noReadingItems => 'No reading plans yet';

  @override
  String get addFirstReading =>
      'Add a Quran, hadith, tafsir, or book reading plan and track daily progress here.';

  @override
  String get completedValue => 'Completed';

  @override
  String get completedValueRequired => 'Enter a valid completed value';

  @override
  String get targetValueInvalid => 'Enter a valid target value';

  @override
  String get targetValue => 'Target';

  @override
  String get readingUnit => 'Unit';

  @override
  String get readingType => 'Reading type';

  @override
  String get sourceName => 'Source name';

  @override
  String get startReference => 'Start reference';

  @override
  String get endReference => 'End reference';

  @override
  String get durationMinutes => 'Duration minutes';

  @override
  String get readingNote => 'Reading note';

  @override
  String get logReading => 'Log reading';

  @override
  String get updateProgress => 'Update';

  @override
  String get removeReadingTitle => 'Remove reading plan?';

  @override
  String removeReadingMessage(String readingName) {
    return 'Remove $readingName from your reading list? Old history will stay safe.';
  }

  @override
  String defaultTargetWithUnit(String value, String unit) {
    return 'Default target: $value $unit';
  }

  @override
  String get optionalNote => 'Note (Optional)';

  @override
  String get sourceNameHint => 'e.g., Al Quran, Tafsir Ibn Kathir';

  @override
  String get startReferenceHint => 'e.g., Surah Al-Baqarah 1, Page 35';

  @override
  String get pages => 'Pages';

  @override
  String get minutes => 'Minutes';

  @override
  String get ayah => 'Ayah';

  @override
  String get surah => 'Surah';

  @override
  String get juz => 'Juz';

  @override
  String get chapters => 'Chapters';

  @override
  String get hadithCount => 'Hadith';

  @override
  String get custom => 'Custom';

  @override
  String get quran => 'Quran';

  @override
  String get hadith => 'Hadith';

  @override
  String get tafsir => 'Tafsir';

  @override
  String get seerah => 'Seerah';

  @override
  String get islamicBook => 'Islamic book';

  @override
  String get addReflection => 'Add Reflection';

  @override
  String get editReflection => 'Edit Reflection';

  @override
  String get reflectionName => 'Reflection item name';

  @override
  String get reflectionNameRequired => 'Enter a reflection item name';

  @override
  String get reflectionMode => 'Reflection mode';

  @override
  String get reflectionModeSelfControl => 'Self-control';

  @override
  String get reflectionModeHabitResistance => 'Habit resistance';

  @override
  String get reflectionModeRepentance => 'Repentance';

  @override
  String get reflectionModeGratitude => 'Gratitude';

  @override
  String get reflectionModeDailyReview => 'Daily review';

  @override
  String get reflectionModeCustom => 'Custom';

  @override
  String get reflectionIntention => 'Intention';

  @override
  String get reflectionIntentionHint => 'e.g., Control anger before speaking';

  @override
  String get defaultReflectionPrompt => 'Default reflection prompt';

  @override
  String get defaultReflectionPromptHint => 'e.g., What triggered me today?';

  @override
  String get reflectionRoutineSlot => 'Routine slot';

  @override
  String get reflectionSetupHint => 'Use item menu to add a reminder';

  @override
  String get privateByDefault => 'Private by default';

  @override
  String get reflectionEmptySubtitle =>
      'Start your journey of self-improvement and daily reflection.';

  @override
  String get reflectionTrigger => 'What triggered it?';

  @override
  String get reflectionTriggerHint => 'e.g., Boredom, stress, argument';

  @override
  String get reflectionResponse => 'How did you respond?';

  @override
  String get reflectionResponseHint => 'e.g., Felt urge but walked away';

  @override
  String get reflectionRepentance => 'Repentance or dua';

  @override
  String get reflectionRepentanceHint =>
      'e.g., Astaghfirullah, seeking strength';

  @override
  String get reflectionNextPlan => 'Plan for next time';

  @override
  String get reflectionNextPlanHint =>
      'e.g., Put phone away when feeling stressed';

  @override
  String get additionalPrivateNote => 'Additional private note';

  @override
  String get statusRequired => 'Status is required';

  @override
  String get reflectionProgress => 'Reflection progress';

  @override
  String get supportiveReflectionToday => 'Supportive reflections today';

  @override
  String supportiveReflectionCount(int value, int total) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$valueString/$totalString supportive reflections today';
  }

  @override
  String get reflectionList => 'Reflection list';

  @override
  String get noReflectionItems => 'No reflection items yet';

  @override
  String get addFirstReflection =>
      'Add a private growth area and track it with mercy-focused notes.';

  @override
  String get moreOptions => 'More options';

  @override
  String get logReflection => 'Log reflection';

  @override
  String get privateReflectionHint =>
      'This is private local-first reflection data. Keep notes practical and mercy-focused.';

  @override
  String get reflectionStatus => 'Reflection status';

  @override
  String get resistanceCount => 'Times resisted';

  @override
  String get privateNote => 'Private note';

  @override
  String get removeReflectionTitle => 'Remove reflection item?';

  @override
  String removeReflectionMessage(String reflectionName) {
    return 'Remove $reflectionName from your reflection list? Old history will stay safe.';
  }

  @override
  String get muhasabahStrugglesTab => 'Struggles';

  @override
  String get muhasabahGratitudeTab => 'Gratitude / Blessings';

  @override
  String get muhasabahDailyReflectionTab => 'Daily Reflection';

  @override
  String get muhasabahSelfCorrectionTab => 'Self-Correction';

  @override
  String get muhasabahMood => 'Mood / Spiritual State';

  @override
  String get muhasabahShortNote => 'Short Reflection Note';

  @override
  String get muhasabahSaveReflection => 'Save Reflection';

  @override
  String get muhasabahDeeperReflection => 'Add deeper reflection';

  @override
  String get muhasabahLessonsLearned => 'Lessons Learned';

  @override
  String get muhasabahGoodDeeds => 'Good Deeds';

  @override
  String get muhasabahMistakesNoticed => 'Mistakes Noticed';

  @override
  String get muhasabahPrivateNote => 'Private Note';

  @override
  String get muhasabahMistakeOrSin => 'Mistake / Sin';

  @override
  String get muhasabahCorrectionAction => 'Correction Action';

  @override
  String get muhasabahSavePrivately => 'Save Privately';

  @override
  String get muhasabahMoreDetails => 'Add more details';

  @override
  String get muhasabahWhatHappened => 'What happened?';

  @override
  String get muhasabahWhyHappened => 'Why did it happen?';

  @override
  String get muhasabahTargetAmount => 'Target amount';

  @override
  String get muhasabahCompletedAmount => 'Completed amount';

  @override
  String get muhasabahPreventionPlan => 'Prevention plan';

  @override
  String get muhasabahPendingCorrections => 'Pending Corrections';

  @override
  String get muhasabahRecentHistory => 'Recent History';

  @override
  String get muhasabahMarkDone => 'Mark Done';

  @override
  String get muhasabahPlanned => 'Planned';

  @override
  String get muhasabahDone => 'Done';

  @override
  String get muhasabahSkipped => 'Skipped';

  @override
  String get logGratitude => 'Log Gratitude';

  @override
  String get gratitudeProgress => 'Gratitude progress';

  @override
  String gratitudeLoggedCount(int value, int total) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String valueString = valueNumberFormat.format(value);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$valueString/$totalString blessings logged today';
  }

  @override
  String get logged => 'Logged';

  @override
  String get whatGratefulFor => 'What are you grateful for today?';

  @override
  String get howExpressedGratitude => 'How did you express gratitude?';

  @override
  String get howExpressedHint => 'e.g., Said Alhamdulillah, did a good deed';

  @override
  String get blessingsRealized => 'Lessons or blessings realized';

  @override
  String get blessingsRealizedHint => 'e.g., Felt content, noticed peace';

  @override
  String get gratitudeNoteHint => 'Write down a blessing or gratitude note...';

  @override
  String get notMarked => 'Pending';

  @override
  String get cleanDay => 'Clean day';

  @override
  String get resisted => 'Resisted';

  @override
  String get struggled => 'Struggled';

  @override
  String get repented => 'Repented';

  @override
  String get needsReflection => 'Needs reflection';

  @override
  String get reminder => 'Reminder';

  @override
  String get snoozeFiveMins => 'Snooze (5 mins)';

  @override
  String get snoozeTenMins => 'Snooze (10 mins)';

  @override
  String get dismissAlarm => 'Dismiss Alarm';

  @override
  String get snoozeAction => 'Snooze';

  @override
  String get dismissAction => 'Dismiss';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get removeReminder => 'Remove reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get repeatDays => 'Repeat days';

  @override
  String get everyDay => 'Every day';

  @override
  String get reminderSaved => 'Reminder saved';

  @override
  String get reminderRemoved => 'Reminder removed';

  @override
  String get reminderBlocked => 'Notifications are not allowed yet.';

  @override
  String get reminderType => 'Reminder type';

  @override
  String get fixedTime => 'Fixed time';

  @override
  String get beforePrayer => 'Before prayer';

  @override
  String get afterPrayer => 'After prayer';

  @override
  String get prayerAnchor => 'Prayer';

  @override
  String offsetMinutes(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString min';
  }

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get prayerNotAvailable =>
      'Prayer times not available. Reminder will activate once prayer times are set up.';

  @override
  String reminderPreviewTime(String time) {
    return '~$time today';
  }

  @override
  String get reminderNoLocationPreview =>
      'Turn on location or set your location manually to preview accurate prayer-time reminders.';

  @override
  String get mercyProgress => 'Mercy-based progress';

  @override
  String get reportsMercyNote =>
      'These reports are for personal consistency, not spiritual judgment.';

  @override
  String get consistency => 'Consistency';

  @override
  String get thisWeek => 'This week';

  @override
  String get thisMonth => 'This month';

  @override
  String get activeDays => 'Active days';

  @override
  String get bestStretch => 'Best stretch';

  @override
  String get comebackStreak => 'Comeback streak';

  @override
  String get noReportTarget => 'No active target yet';

  @override
  String reportMetricValue(String completed, String total) {
    return '$completed of $total';
  }

  @override
  String daysCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString days';
  }

  @override
  String bestStretchValue(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Best stretch: $countString days';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get failedToSavePrayer => 'Failed to save prayer data';

  @override
  String get dhikrCountSaveFailed =>
      'The count was not saved. Earlier days can only be changed for 7 days.';

  @override
  String get typingMissionVerificationFailed => 'Verification failed.';

  @override
  String get typingMissionRetryVerification => 'Retry verification';

  @override
  String get typingMissionTitle => 'Typing Mission';

  @override
  String get typingMissionPrompt =>
      'Type the exact text below to dismiss the alarm:';

  @override
  String get kazaManager => 'Kaza Manager';

  @override
  String get kazaManagerSubtitle =>
      'Track and make up your missed prayers step by step.';

  @override
  String get kazaTotalPending => 'Total pending';

  @override
  String kazaPendingPrayers(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString prayers';
  }

  @override
  String get kazaAllClear => 'All clear';

  @override
  String get kazaAllClearSubtitle => 'No pending kaza prayers recorded.';

  @override
  String get kazaTodayMakeup => 'Today\'s makeup';

  @override
  String get kazaDateMakeup => 'Kaza for this date';

  @override
  String get kazaPendingLabel => 'Pending';

  @override
  String get kazaCompletedLabel => 'Completed total';

  @override
  String get kazaTodayLabel => 'Today';

  @override
  String get kazaDailyTarget => 'Daily target';

  @override
  String get kazaNoDailyTarget => 'No target set';

  @override
  String get kazaEditPending => 'Edit pending count';

  @override
  String get kazaEditTarget => 'Edit daily target';

  @override
  String get kazaPendingCount => 'Pending prayers owed';

  @override
  String get kazaDailyTargetHint => 'How many kaza per day (optional)';

  @override
  String get kazaEstimate => 'Progress estimate';

  @override
  String kazaEstimateDays(int days) {
    final intl.NumberFormat daysNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String daysString = daysNumberFormat.format(days);

    return '~$daysString days at current target';
  }

  @override
  String get kazaEstimateNoTarget => 'Set a daily target to see estimate';

  @override
  String get kazaEncouragement =>
      'Every kaza prayer completed is a step toward peace. Take it one prayer at a time.';

  @override
  String get kazaCountInvalid => 'Enter 0 or a positive number';

  @override
  String get kazaTargetInvalid => 'Enter a positive number or leave blank';

  @override
  String get kazaNoPrayersTitle => 'No kaza prayers for this date';

  @override
  String get kazaNoPrayersSubtitle =>
      'Alhamdulillah. No missed prayers need makeup on this date.';

  @override
  String get kazaSelectedDay => 'Selected day';

  @override
  String get kazaLifetime => 'Lifetime';

  @override
  String get kazaRemaining => 'Need to do';

  @override
  String get kazaDone => 'Done';

  @override
  String get kazaMarkDone => 'Mark kaza done';

  @override
  String get reminders => 'Reminders';

  @override
  String get remindersSubtitle =>
      'All your scheduled notifications in one place.';

  @override
  String get noRemindersYet => 'No reminders set';

  @override
  String get noRemindersDescription =>
      'Add reminders from any amal, dhikr, reading, or dua item.';

  @override
  String get routines => 'Routines';

  @override
  String get routinesSubtitle =>
      'Organize your amal, dhikr, reading, and reflection by time of day.';

  @override
  String get noRoutinesYet => 'No items in any routine';

  @override
  String get noRoutinesDescription =>
      'Open any amal, dhikr, reading, or reflection item and assign it to a routine slot.';

  @override
  String get routineSlotLabel => 'Routine slot';

  @override
  String get routineSlotNone => 'None';

  @override
  String get routineSlotAfterFajr => 'After Fajr';

  @override
  String get routineSlotMorning => 'Morning';

  @override
  String get routineSlotAfterAsr => 'After Asr';

  @override
  String get routineSlotAfterMaghrib => 'After Maghrib';

  @override
  String get routineSlotBeforeSleep => 'Before Sleep';

  @override
  String get routineSlotFriday => 'Friday';

  @override
  String get routineSlotTahajjud => 'Tahajjud';

  @override
  String get routineSlotAfterJumuah => 'After Jumu\'ah';

  @override
  String get routineSlotAfterDhuhr => 'After Dhuhr';

  @override
  String get assignToRoutine => 'Assign to routine';

  @override
  String routineCurrentlyIn(String slots) {
    return 'Currently in $slots';
  }

  @override
  String routineSlotAssigned(String slot) {
    return 'Added to $slot';
  }

  @override
  String get routineSlotRemoved => 'Removed from routine';

  @override
  String get removeFromRoutine => 'Remove from routine';

  @override
  String get removeFromRoutineConfirm =>
      'Are you sure you want to remove this item from your routine?';

  @override
  String get noItemsInRoutineSlot => 'No items in this slot yet';

  @override
  String get assignRoutineSlotHint =>
      'Assign items from Amal, Dhikr, Reading, or Reflection';

  @override
  String get todaysRoutine => 'Today\'s Routine';

  @override
  String get routineFocusSubtitle => 'Small consistent steps build the day.';

  @override
  String routineCompletedCount(String completed, String total) {
    return '$completed/$total completed';
  }

  @override
  String routineSlotDoneCount(String completed, String total) {
    return '$completed/$total done';
  }

  @override
  String get routineTimeline => 'Routine Timeline';

  @override
  String get routineItemPending => 'Pending';

  @override
  String get routineItemDone => 'Done';

  @override
  String routineSlotProgress(String percent) {
    return '$percent% done';
  }

  @override
  String get routineProgress => 'Routine progress';

  @override
  String get undo => 'Undo';

  @override
  String get routineActionUpdate => 'Update';

  @override
  String get routineActionLog => 'Log';

  @override
  String get routineActionCount => '+1';

  @override
  String get settingsAppearanceTitle => 'Appearance';

  @override
  String get settingsAppearanceDescription =>
      'Customize your visual preference.';

  @override
  String get settingsThemeLightTitle => 'IAM Light';

  @override
  String get settingsThemeLightDescription =>
      'Clean, light design with warm accents.';

  @override
  String get settingsThemeDarkTitle => 'IAM Dark';

  @override
  String get settingsThemeDarkDescription =>
      'Premium, distraction-free dark experience.';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageDescription =>
      'Select your preferred application language.';

  @override
  String get settingsLanguageSystem => 'System Default';

  @override
  String get settingsLanguageSystemDescription => 'Follow device settings.';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageEnglishDescription => 'Standard English layout.';

  @override
  String get settingsLanguageBangla => 'Bangla';

  @override
  String get settingsLanguageBanglaDescription => 'বাংলা ভাষায় ট্র্যাক করুন।';

  @override
  String get settingsPrayerTitle => 'Prayer time settings';

  @override
  String get settingsPrayerDescription =>
      'Manage your location and calculation parameters.';

  @override
  String get settingsPrayerManage => 'Manage';

  @override
  String get settingsPrayerLocationNotSet => 'Location not set';

  @override
  String get hijriAdjustTitle => 'Hijri date';

  @override
  String get hijriAdjustDescription =>
      'Set automatically by your location\'s moon sighting. If it doesn\'t match the date announced where you live, move it by a day.';

  @override
  String get hijriAdjustAuto => 'Automatic (by location)';

  @override
  String get hijriAdjustPlus1 => 'Moved 1 day forward';

  @override
  String get hijriAdjustPlus2 => 'Moved 2 days forward';

  @override
  String get hijriAdjustMinus1 => 'Moved 1 day back';

  @override
  String get hijriAdjustMinus2 => 'Moved 2 days back';

  @override
  String get hijriAdjustEarlierTooltip => 'One day back';

  @override
  String get hijriAdjustLaterTooltip => 'One day forward';

  @override
  String get hijriAdjustReset => 'Back to automatic';

  @override
  String get settingsRemindersTitle => 'Reminder Settings';

  @override
  String get settingsDuroodIstighfarTitle => 'Durood & Istighfar reminders';

  @override
  String get settingsRemindersDescription =>
      'Manage prayer, amal, dhikr, dua, and custom reminders.';

  @override
  String get settingsRemindersManageTitle => 'Manage reminders';

  @override
  String get settingsPrivacyDataTitle => 'Privacy & Data';

  @override
  String get settingsPrivacyDataDescription =>
      'Learn how your private information is handled.';

  @override
  String get settingsLocalFirstTitle => 'Local-first data storage';

  @override
  String get settingsLocalFirstDescription =>
      'Your personal tracking data and reflection logs stay on this device. Prayer time setup may use your location only for calculation and scheduling.';

  @override
  String get settingsDangerZoneTitle => 'Danger Zone';

  @override
  String get settingsResetOnboardingConfirmTitle => 'Reset Onboarding?';

  @override
  String get settingsResetOnboardingConfirmMessage =>
      'This will show the first-time setup flow again. Your existing logs and items will be preserved, but you will go through onboarding again.';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsReset => 'Reset';

  @override
  String get timePicker_selectTime => 'Select Time';

  @override
  String get timePicker_cancel => 'Cancel';

  @override
  String get timePicker_confirm => 'Confirm';

  @override
  String get timePicker_analog => 'Analog';

  @override
  String get timePicker_digital => 'Digital';

  @override
  String get timePicker_analogTitle => 'Analog Watch';

  @override
  String get timePicker_digitalTitle => 'Digital Clock';

  @override
  String get timePicker_analogDescription =>
      'Classic circular watch-style time selector.';

  @override
  String get timePicker_digitalDescription =>
      'Modern wheel-based digital time selector.';

  @override
  String get timePicker_chooseStyle => 'Time Selection Style';

  @override
  String get timePicker_chooseStyleDescription =>
      'Choose how you want to select time across the app.';

  @override
  String get timePicker_preview => 'Preview';

  @override
  String get timePicker_demo => 'Demo';

  @override
  String get timePicker_selected => 'Selected';

  @override
  String get timePicker_select => 'Select';

  @override
  String get timePicker_currentPreference => 'Current preference';

  @override
  String get more => 'More';

  @override
  String get moreSections => 'More sections';

  @override
  String get moreSectionsSubtitle =>
      'Quickly jump to other parts of your tracker.';

  @override
  String get close => 'Close';

  @override
  String get statsLabel => 'Stats & Progress';

  @override
  String get statsSubtitle => 'Daily, weekly, monthly and calendar insights';

  @override
  String get statsModeToday => 'Today';

  @override
  String get statsModeWeek => 'Week';

  @override
  String get statsModeMonth => 'Month';

  @override
  String get statsModeCalendar => 'Calendar';

  @override
  String get statsCalendarProgress => 'Calendar Progress';

  @override
  String get statsCalendarSubtitle => 'Tap a day to reflect on it';

  @override
  String get statsMonthlySubtitle => 'A calm monthly consistency view';

  @override
  String get statsOverallProgress => 'Overall Progress';

  @override
  String get statsCompleted => 'Completed';

  @override
  String get statsPartial => 'Partial';

  @override
  String get statsMissed => 'Missed';

  @override
  String get statsNotMarked => 'Not marked';

  @override
  String get statsLogged => 'Logged';

  @override
  String get statsEmpty => 'Empty';

  @override
  String get statsPerfectDay => 'Perfect day';

  @override
  String get statsProductiveDay => 'Productive day';

  @override
  String get statsPartialDay => 'Partial day';

  @override
  String get statsLoggedDay => 'Logged day';

  @override
  String get statsEmptyDay => 'Empty day';

  @override
  String get statsNoRecordsForDay => 'No records for this day';

  @override
  String get statsCalendarGrowthHint =>
      'Your calendar will grow as you track your daily amal';

  @override
  String get statsEmptyStateMessage =>
      'Your progress will appear after you start tracking Prayer, Amal, Dhikr, Reading, or Reflection.';

  @override
  String statsHeaderSubtitle(String date) {
    return 'Track your prayer, amal, dhikr, reading and reflection journey · $date';
  }

  @override
  String get statsHeroTodayTitle => 'Your Amal Journey Today';

  @override
  String get statsHeroWeekTitle => 'This Week\'s Consistency';

  @override
  String get statsHeroMonthTitle => 'Monthly Progress';

  @override
  String statsTargetsCompleted(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$completedString of $targetString targets completed';
  }

  @override
  String statsActiveDaysOutOf(int active, int total) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$activeString active days out of $totalString';
  }

  @override
  String statsActiveDaysThisMonth(int active) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);

    String _temp0 = intl.Intl.pluralLogic(
      active,
      locale: localeName,
      other: '$activeString active days this month',
      one: '1 active day this month',
    );
    return '$_temp0';
  }

  @override
  String statsProgressCompletedPercent(int percent, String message) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString% completed. $message';
  }

  @override
  String statsCurrentStreakDays(int count, String message) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return 'Current streak: $_temp0. $message';
  }

  @override
  String statsBestStreakDays(int count, String message) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return 'Best streak: $_temp0. $message';
  }

  @override
  String statsDaysCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String statsStrongestSection(String period, String section) {
    return 'Your strongest section $period was $section.';
  }

  @override
  String statsProgressDays(int activeDays, String period) {
    final intl.NumberFormat activeDaysNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeDaysString = activeDaysNumberFormat.format(activeDays);

    String _temp0 = intl.Intl.pluralLogic(
      activeDays,
      locale: localeName,
      other: '$activeDaysString days',
      one: '1 day',
    );
    return 'You made progress on $_temp0 $period.';
  }

  @override
  String get statsPeriodToday => 'today';

  @override
  String get statsPeriodThisWeek => 'this week';

  @override
  String get statsPeriodThisMonth => 'this month';

  @override
  String get statsPreviousDay => 'Previous day';

  @override
  String get statsPreviousWeek => 'Previous week';

  @override
  String get statsPreviousMonth => 'Previous month';

  @override
  String get statsNextDay => 'Next day';

  @override
  String get statsNextWeek => 'Next week';

  @override
  String get statsNextMonth => 'Next month';

  @override
  String get statsGentleDayLook => 'A gentle look at this day';

  @override
  String get statsWeeklyRhythm => 'Your rhythm across the week';

  @override
  String get statsEncouragementPerfect =>
      'A full day of steady care. May it continue.';

  @override
  String get statsEncouragementStrong =>
      'A strong rhythm is forming. Keep it gentle.';

  @override
  String get statsEncouragementPartial =>
      'Every marked step counts. Continue with ease.';

  @override
  String get statsEncouragementStartSmall =>
      'Begin with one small amal. The day is still open.';

  @override
  String get statsStartSmallToday => 'Start with one small amal today.';

  @override
  String get statsOpenTarget => 'Open target';

  @override
  String get statsTarget => 'Target';

  @override
  String get statsSelectedDayDetail => 'Selected day detail';

  @override
  String get statsPrivateReflectionHidden =>
      'Private reflection notes are not shown here.';

  @override
  String get statsNoKazaRecordForDay => 'No kaza record for this day.';

  @override
  String get statsNothingTargetedForDay => 'Nothing targeted for this day.';

  @override
  String get statsLoadingYourData => 'Loading your data…';

  @override
  String get statsSomethingWentWrong => 'Something went wrong';

  @override
  String get statsCompletedLowercase => 'completed';

  @override
  String get statsCurrentStreak => 'Current Streak';

  @override
  String get statsBestStreak => 'Best Streak';

  @override
  String statsCompletedOfTarget(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$completedString of $targetString completed';
  }

  @override
  String get statsSectionPrayer => 'Prayer';

  @override
  String get statsSectionDailyAmal => 'Daily Amal';

  @override
  String get statsSectionDhikr => 'Dhikr';

  @override
  String get statsSectionReading => 'Reading';

  @override
  String get statsSectionReflection => 'Reflection';

  @override
  String get statsSectionKaza => 'Kaza';

  @override
  String get statsSeparate => 'Separate';

  @override
  String get statsDailyActivity => 'Daily Activity';

  @override
  String get statsThisWeek => 'This Week';

  @override
  String get statsNone => 'None';

  @override
  String get statsFull => 'Full';

  @override
  String get statsFard => 'Fard';

  @override
  String get statsPunctuality => 'Punctuality';

  @override
  String get statsJamaat => 'Jamaat';

  @override
  String get statsSunnah => 'Sunnah';

  @override
  String get statsBefore => 'Before';

  @override
  String get statsAfter => 'After';

  @override
  String get statsWitr => 'Witr';

  @override
  String statsStatusWithLabel(String label, String status) {
    return '$label: $status';
  }

  @override
  String get statsPrivateReflection => 'Private reflection';

  @override
  String get statsReflectionCheckIn => 'Reflection check-in';

  @override
  String statsIntensityOutOfFive(int intensity) {
    final intl.NumberFormat intensityNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String intensityString = intensityNumberFormat.format(intensity);

    return 'Intensity: $intensityString/5';
  }

  @override
  String statsResistanceCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString resistances',
      one: '1 resistance',
    );
    return '$_temp0';
  }

  @override
  String get statsDetailsArePrivate => 'Details are private';

  @override
  String statsSessionsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String statsPagesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String statsMinutesShort(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString min';
  }

  @override
  String get statsGunahKaza => 'Gunah / Kaza';

  @override
  String statsPrayersCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString prayers',
      one: '1 prayer',
    );
    return '$_temp0';
  }

  @override
  String get statsTimesUnit => 'times';

  @override
  String get statsOvercome => 'Overcome';

  @override
  String get homeGreeting => 'Assalamu Alaikum';

  @override
  String get homeArabicGreeting => 'السَّلَامُ عَلَيْكُمْ';

  @override
  String get homeGreetingMorning => 'Good Morning';

  @override
  String get homeGreetingAfternoon => 'Good Afternoon';

  @override
  String get homeGreetingEvening => 'Good Evening';

  @override
  String get homeGreetingNight => 'Good Night';

  @override
  String get homeSubtitleMorning => 'Let today begin with sincerity.';

  @override
  String get homeSubtitleAfternoon => 'Keep the momentum going.';

  @override
  String get homeSubtitleEvening => 'Reflect and be grateful.';

  @override
  String get homeSubtitleNight => 'End your day with remembrance.';

  @override
  String get homeTodayJourneyTitle => 'Today\'s Journey';

  @override
  String get homeTodayProgressTitle => 'Today\'s Progress';

  @override
  String homeProgressOverallPercent(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString% overall';
  }

  @override
  String homeProgressStepsCompleted(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString steps completed today',
      one: '1 step completed today',
    );
    return '$_temp0';
  }

  @override
  String get homePrayerTitle => 'Prayer';

  @override
  String get homeDailyAmalTitle => 'Daily Amal';

  @override
  String get homeDhikrTitle => 'Dhikr';

  @override
  String get homeReadingTitle => 'Reading';

  @override
  String get homeReflectionTitle => 'Reflection';

  @override
  String get homeDuaTitle => 'Dua';

  @override
  String get homeKazaTitle => 'Kaza';

  @override
  String get homeQuickActionsTitle => 'Quick Access';

  @override
  String get homeContinueTodayTitle => 'Continue Today';

  @override
  String homeContinueCompletePrayer(String prayerName) {
    return 'Complete $prayerName prayer';
  }

  @override
  String homeContinueCompleteItem(String itemTitle) {
    return 'Complete $itemTitle';
  }

  @override
  String homeContinueItem(String itemTitle) {
    return 'Continue $itemTitle';
  }

  @override
  String get homeContinuePrayerSubtitle =>
      'You still have time. Make it count.';

  @override
  String get homeContinueAmalSubtitle => 'Keep building your daily habits.';

  @override
  String get homeContinueDhikrSubtitle => 'Reconnect with mindful remembrance.';

  @override
  String get homeContinueDoneTitle => 'You are doing well today';

  @override
  String get homeContinueDoneSubtitle => 'Keep your rhythm gentle.';

  @override
  String get homeSmartGuidanceTitle => 'Next best action';

  @override
  String get homeSmartGuidanceDescription =>
      'One timely next step, chosen from your prayer window and today’s activity.';

  @override
  String get homeSmartWhyThisSuggestion => 'Why';

  @override
  String get homeSmartUpdatesToday => 'Updates today';

  @override
  String homeSmartCompletePrayerTitle(String prayerName) {
    return 'Complete your $prayerName prayer';
  }

  @override
  String get homeSmartCompletePrayerSubtitle =>
      'This prayer window is active. Record it when you are ready.';

  @override
  String homeSmartCompletePrayerReason(String prayerName) {
    return '$prayerName is the most timely action for your day right now.';
  }

  @override
  String homeSmartMissedPrayerTitle(String prayerName) {
    return '$prayerName needs a gentle recovery plan';
  }

  @override
  String get homeSmartMissedPrayerSubtitle =>
      'Add the missed prayer to your kaza plan and continue without guilt.';

  @override
  String get homeSmartMissedPrayerReason =>
      'A missed prayer is waiting for one clear, practical next step.';

  @override
  String get homeSmartMissedJumuahTitle => 'Review your missed Jumu\'ah';

  @override
  String get homeSmartMissedJumuahSubtitle =>
      'Open Prayer Tracker to review the appropriate Dhuhr follow-up.';

  @override
  String get homeSmartMissedJumuahReason =>
      'Jumu\'ah needs a clear follow-up in your prayer record rather than the regular kaza list.';

  @override
  String homeSmartUpcomingPrayerTitle(String prayerName, String countdown) {
    return '$prayerName is coming in $countdown';
  }

  @override
  String get homeSmartUpcomingPrayerSubtitle =>
      'A calm reminder to prepare before the prayer window begins.';

  @override
  String get homeSmartUpcomingPrayerReason =>
      'Your next prayer begins within the hour, so a little preparation may help.';

  @override
  String homeSmartContinueDhikrTitle(String itemTitle) {
    return 'Continue $itemTitle?';
  }

  @override
  String get homeSmartContinueDhikrSubtitle =>
      'You have already started. A short return can keep your remembrance rhythm.';

  @override
  String get homeSmartContinueDhikrReason =>
      'An in-progress dhikr is often easier to complete with one focused return.';

  @override
  String homeSmartContinueAmalTitle(String itemTitle) {
    return 'Continue $itemTitle';
  }

  @override
  String homeSmartStartAmalTitle(String itemTitle) {
    return 'Begin $itemTitle';
  }

  @override
  String get homeSmartAmalSubtitle =>
      'A small daily deed can gently move your day forward.';

  @override
  String get homeSmartAmalReason =>
      'This is an available daily amal you can complete in a focused moment.';

  @override
  String homeSmartStartDhikrTitle(String itemTitle) {
    return 'Begin $itemTitle';
  }

  @override
  String get homeSmartStartDhikrSubtitle =>
      'Start with a short moment of mindful remembrance.';

  @override
  String get homeSmartStartDhikrReason =>
      'A configured dhikr target is ready whenever you have a quiet moment.';

  @override
  String get homeSmartDoneTitle => 'Your tracked priorities are complete';

  @override
  String get homeSmartDoneSubtitle =>
      'Take a quiet moment for gratitude, reflection, or rest.';

  @override
  String get homeSmartDoneReason =>
      'There is no urgent tracked action waiting for you right now.';

  @override
  String get homeSmartReviewTodayTitle => 'Review today\'s tracker';

  @override
  String get homeSmartReviewTodaySubtitle =>
      'A tracked item still needs attention, but there is no time-sensitive suggestion right now.';

  @override
  String get homeSmartReviewTodayReason =>
      'A quick review will help you choose the next step that fits your day.';

  @override
  String get homeSmartSetPrayerTimesTitle => 'Set up your local prayer times';

  @override
  String get homeSmartSetPrayerTimesSubtitle =>
      'Add your location to receive timely prayer-focused guidance.';

  @override
  String get homeSmartSetPrayerTimesReason =>
      'Prayer times help this section choose a more useful next step for your day.';

  @override
  String get homeSmartLoadingTitle => 'Preparing your next step';

  @override
  String get homeSmartLoadingSubtitle =>
      'Checking today’s prayer, amal, and dhikr progress.';

  @override
  String get homeSmartLoadingReason =>
      'This section waits for today\'s records so it does not recommend the wrong action.';

  @override
  String get homeSmartErrorTitle => 'Couldn’t prepare your next step';

  @override
  String get homeSmartErrorSubtitle =>
      'Open the tracker sections to review today’s progress.';

  @override
  String get homeSmartUnavailableTitle => 'Guidance will return shortly';

  @override
  String get homeSmartUnavailableSubtitle =>
      'Your trackers could not be read right now. Your saved data is still on this device.';

  @override
  String get homeSmartUnavailableReason =>
      'The section pauses recommendations when today\'s records are temporarily unavailable.';

  @override
  String get homeSmartOpenPrayerAction => 'Open Prayer';

  @override
  String get homeSmartOpenKazaAction => 'Open kaza plan';

  @override
  String get homeSmartSetPrayerTimesAction => 'Set prayer times';

  @override
  String get homeSmartUpdatingAction => 'Updating';

  @override
  String get homeSmartUnavailableAction => 'Unavailable';

  @override
  String get homeSmartPrepareAction => 'Prepare';

  @override
  String get homeSmartContinueAction => 'Continue';

  @override
  String get homeSmartStartAction => 'Start';

  @override
  String get homeSmartReviewAction => 'Review tracker';

  @override
  String get homeSmartViewProgressAction => 'View progress';

  @override
  String get homeOpenPrayer => 'Open Prayer Tracker';

  @override
  String get homeOpenDailyAmal => 'Open Daily Amal';

  @override
  String get homeOpenDhikr => 'Open Dhikr';

  @override
  String get homeSetLocation => 'Set location';

  @override
  String get homePrayerTimesNotConfiguredTitle =>
      'Prayer times are not set up yet';

  @override
  String get homePrayerTimesNotConfiguredSubtitle =>
      'Set your location to see accurate local prayer times.';

  @override
  String get homeAddFirstAmal => 'Add Daily Amal';

  @override
  String get homeAddFirstDhikr => 'Add Dhikr';

  @override
  String get homeStatsShortcut => 'Stats';

  @override
  String get homeCurrentStreak => 'Current streak';

  @override
  String get homeBestStreak => 'Best streak';

  @override
  String get homeCompletedTargets => 'completed';

  @override
  String get homePendingItems => 'pending';

  @override
  String get homeNextPrayer => 'Next Prayer';

  @override
  String get homeStartsIn => 'Starts in';

  @override
  String get homeNoDataYet => 'Set up your daily amal to begin.';

  @override
  String get homeSmallStepMessage => 'A gentle step forward is still progress.';

  @override
  String get homeAllPrayersCompleted =>
      'All prayers completed today. May Allah accept them.';

  @override
  String get homeAllPrayersListedToday => 'All prayers for today are listed.';

  @override
  String get homeDateLabelBangla => 'Bangla';

  @override
  String get homeDateLabelEnglish => 'English';

  @override
  String get homeDateLabelHijri => 'Hijri';

  @override
  String get homeJumuahBadge => 'Jumu\'ah Mubarak';

  @override
  String get homeProgressLoading => 'Loading…';

  @override
  String get homeProgressError => 'Progress could not be loaded.';

  @override
  String get homePrayerTimesFetchingToday => 'Fetching today’s prayer times…';

  @override
  String get homePrayerTimesUnableToLoad =>
      'Unable to load prayer times right now.';

  @override
  String get homePrayerTimesCheckConnectionSettings =>
      'Check your prayer location and settings.';

  @override
  String get homePrayerTimesRetry => 'Retry';

  @override
  String get homePrayerSettingsButton => 'Prayer settings';

  @override
  String get homeTodaysPrayers => 'Today’s prayers';

  @override
  String get homeProgressNoTargets =>
      'Set up Prayer, Amal, or Dhikr to see your daily progress.';

  @override
  String get homeProgressFromYesterday => 'from yesterday';

  @override
  String get homePriorityTodayTitle => 'Priority Today';

  @override
  String get homeOtherSectionsTitle => 'Other Sections';

  @override
  String get homeReportsTitle => 'Reports';

  @override
  String get homeRemindersTitle => 'Reminders';

  @override
  String homeStreakDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get homeAllDhikrCompleted =>
      'All dhikr completed for today. Alhamdulillah!';

  @override
  String get homeDhikrTargetLabel => 'target';

  @override
  String get homeDhikrEmptySubtitle =>
      'Start your first dhikr target to build a consistent remembrance habit.';

  @override
  String get homeNoDhikrConfigured => 'No dhikr configured yet.';

  @override
  String get homeAmalEmptySubtitle =>
      'Create your first amal item to begin tracking your daily deeds.';

  @override
  String get homeNoAmalConfigured => 'No daily amal configured yet.';

  @override
  String get homeAmalPartialLabel => 'partial';

  @override
  String homeMorePendingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+ $countString more pending';
  }

  @override
  String homeMoreItemsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+ $countString more';
  }

  @override
  String get homeTapToView => 'Tap to view';

  @override
  String get homeTapToReflect => 'Tap to reflect';

  @override
  String get homeAllClearLabel => 'All clear';

  @override
  String get homeViewProgressLabel => 'View progress';

  @override
  String homeReadingGroupsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString groups',
      one: '$countString group',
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
      other: '$countString categories',
      one: '$countString category',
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
      other: '$countString entries',
      one: '$countString entry',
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
      other: '$countString groups',
      one: '$countString group',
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

    return '$completedString of $totalString';
  }

  @override
  String get homeCountdownStartingNow => 'Starting now';

  @override
  String homeCountdownHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return 'in ${hoursString}h ${minutesString}m';
  }

  @override
  String homeCountdownMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return 'in ${minutesString}m';
  }

  @override
  String homeCountdownCompactHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '${hoursString}h ${minutesString}m';
  }

  @override
  String homeCountdownCompactMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '${minutesString}m';
  }

  @override
  String get newReminder => 'New Reminder';

  @override
  String get notificationsReady => 'Notifications are ready';

  @override
  String get notificationsBlocked => 'Notifications are blocked';

  @override
  String get enableNotifications => 'Enable notifications';

  @override
  String get activeReminders => 'Active';

  @override
  String get scheduledToday => 'Today';

  @override
  String get prayerLinked => 'Prayer Linked';

  @override
  String get nextReminder => 'Next Reminder';

  @override
  String get noNextReminder => 'No upcoming reminder';

  @override
  String get createFirstReminder => 'Create first reminder';

  @override
  String get allFilter => 'All';

  @override
  String get trackerFilter => 'Tracker';

  @override
  String get prayerFilter => 'Prayer';

  @override
  String get duaFilter => 'Dua';

  @override
  String get todayFilter => 'Today';

  @override
  String get morningAmal => 'Morning Amal';

  @override
  String get quranReading => 'Quran Reading';

  @override
  String get duaAfterMaghrib => 'Dua after Maghrib';

  @override
  String get chooseReminderTarget => 'Choose Target';

  @override
  String get searchTrackerOrDua => 'Search items...';

  @override
  String get noItemsFound => 'No items found';

  @override
  String get step1TargetType => 'Select Category';

  @override
  String get step2SelectTarget => 'Select Item';

  @override
  String get typePrayer => 'Prayer';

  @override
  String get typeTracker => 'Tracker';

  @override
  String get typeDua => 'Dua';

  @override
  String get prayerTimeWarning =>
      'Prayer-time reminders need prayer time settings.';

  @override
  String get prayerRelativeReminderLocationWarning =>
      'Prayer-relative reminders need prayer location settings before they can be scheduled.';

  @override
  String get prayerSettings => 'Prayer Settings';

  @override
  String get deleteReminder => 'Delete Reminder';

  @override
  String get deleteReminderConfirm =>
      'Are you sure you want to delete this reminder?';

  @override
  String get delete => 'Delete';

  @override
  String get errorLoadingReminders =>
      'Could not load reminders. Please try again.';

  @override
  String get customFilter => 'Custom';

  @override
  String get personal => 'Personal';

  @override
  String get worship => 'Worship';

  @override
  String get study => 'Study';

  @override
  String get family => 'Family';

  @override
  String get finance => 'Finance';

  @override
  String get health => 'Health';

  @override
  String get other => 'Other';

  @override
  String get customReminder => 'Custom Reminder';

  @override
  String get createCustomReminder => 'Create Custom Reminder';

  @override
  String get reminderTitle => 'Reminder Title';

  @override
  String get reminderNoteOptional => 'Note (Optional)';

  @override
  String get reminderCategory => 'Category';

  @override
  String get newCategory => 'New Category';

  @override
  String get noCategoriesYet => 'No categories yet';

  @override
  String get continueToSchedule => 'Continue to Schedule';

  @override
  String get chooseCategory => 'Please select a category';

  @override
  String get quickPresets => 'Quick Presets';

  @override
  String get morePresets => 'More Presets';

  @override
  String get createManually => 'Create Manually';

  @override
  String get presetReminder => 'Preset Reminder';

  @override
  String get presetReminderPreview => 'Preset Preview';

  @override
  String get editSchedule => 'Edit Schedule';

  @override
  String get saveReminder => 'Save Reminder';

  @override
  String get reminderSavedSuccess => 'Reminder saved successfully';

  @override
  String get tahajjudReminder => 'Tahajjud Reminder';

  @override
  String get tahajjudReminderSubtitle => 'Night prayer reminder';

  @override
  String get tahajjudReminderNote =>
      'Wake gently, make wudu, and pray Tahajjud.';

  @override
  String get chashtDuhaReminder => 'Chasht / Duha';

  @override
  String get chashtDuhaReminderSubtitle => 'Mid-morning prayer reminder';

  @override
  String get chashtDuhaReminderNote =>
      'Pray Chasht/Duha after sunrise when the sun has risen.';

  @override
  String get suhurReminder => 'Suhur Reminder';

  @override
  String get suhurReminderSubtitle => 'Pre-dawn meal reminder';

  @override
  String get suhurReminderNote => 'Prepare for suhur before Fajr.';

  @override
  String get morningAzkarReminder => 'Morning Azkar';

  @override
  String get morningAzkarReminderSubtitle =>
      'Post-Fajr daily morning remembrance';

  @override
  String get morningAzkarReminderNote => 'Recite morning adhkar after Fajr.';

  @override
  String get eveningAzkarReminder => 'Evening Azkar';

  @override
  String get eveningAzkarReminderSubtitle => 'Post-Asr remembrance';

  @override
  String get eveningAzkarReminderNote => 'Recite evening adhkar after Asr.';

  @override
  String get fridaySurahKahfReminder => 'Friday Surah Al-Kahf';

  @override
  String get fridaySurahKahfReminderSubtitle => 'Friday recitation';

  @override
  String get fridaySurahKahfReminderNote => 'Read Surah Al-Kahf on Friday.';

  @override
  String get dailyQuranReminder => 'Daily Quran Reading';

  @override
  String get dailyQuranReminderSubtitle => 'Read a portion of Quran daily';

  @override
  String get dailyQuranReminderNote => 'Read a portion of the Quran today.';

  @override
  String get istighfarReminder => 'Istighfar';

  @override
  String get istighfarReminderSubtitle => 'Seek daily forgiveness';

  @override
  String get istighfarReminderNote => 'Take a moment to say Astaghfirullah.';

  @override
  String get salawatReminder => 'Salawat';

  @override
  String get salawatReminderSubtitle => 'Send blessings upon the Prophet ﷺ';

  @override
  String get salawatReminderNote => 'Send salawat upon the Prophet ﷺ.';

  @override
  String get sadaqahReminder => 'Sadaqah';

  @override
  String get sadaqahReminderSubtitle => 'Weekly charity reminder';

  @override
  String get sadaqahReminderNote => 'Give charity, even if small.';

  @override
  String get nightAndEarlyMorning => 'Night & Early Morning';

  @override
  String get prayerAdjacent => 'Prayer-adjacent';

  @override
  String get quranAndDhikr => 'Quran & Dhikr';

  @override
  String get goodDeeds => 'Good Deeds';

  @override
  String get suggestions => 'Suggestions';

  @override
  String get allReminders => 'All Reminders';

  @override
  String get customAndPersonal => 'Custom & Personal';

  @override
  String get otherReminders => 'Other';

  @override
  String get noorReminderHub => 'Your gentle nudges for today';

  @override
  String remindersActiveToday(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString reminders active today',
      one: '1 reminder active today',
    );
    return '$_temp0';
  }

  @override
  String get prayerWindowTahajjudBest => 'Tahajjud (Best Time)';

  @override
  String get prayerWindowTahajjudNight => 'Tahajjud';

  @override
  String get prayerWindowForbiddenSunrise => 'Forbidden Sunrise';

  @override
  String get prayerWindowIshraq => 'Ishraq / Nafl';

  @override
  String get prayerWindowChasht => 'Chasht / Duha';

  @override
  String get prayerWindowForbiddenZawal => 'Forbidden Zawal';

  @override
  String get prayerWindowForbiddenSunset => 'Forbidden Sunset';

  @override
  String get prayerForbiddenSunrise => 'Sunrise';

  @override
  String get sunrise => 'Sunrise';

  @override
  String get sunset => 'Sunset';

  @override
  String get prayerForbiddenZawal => 'Zawal';

  @override
  String get awal => 'Awal';

  @override
  String get prayerForbiddenSunset => 'Sunset';

  @override
  String get prayerForbiddenTimesTitle => 'FORBIDDEN TIMES';

  @override
  String get prayerNow => 'NOW';

  @override
  String prayerNextIn(Object prayerName) {
    return 'Next: $prayerName in';
  }

  @override
  String get homeDefaultDisplayName => 'O Servant of Allah';

  @override
  String get homeQuickActionDuaSubtitle => 'Daily supplications';

  @override
  String get homeQuickActionReflectionSubtitle => 'Write thoughts';

  @override
  String get homeQuickActionReportsSubtitle => 'Weekly & monthly';

  @override
  String get homeQuickActionStatsSubtitle => 'Track progress';

  @override
  String get homeQuickActionRemindersSubtitle => 'Never miss habits';

  @override
  String get homeQuickActionRoutinesSubtitle => 'Plan your day';

  @override
  String get homePrayerTimesLocationGPSPrompt =>
      'Please turn on device location (GPS) and retry.';

  @override
  String get homePrayerTimesGPSRetry => 'Retry GPS';

  @override
  String get homePrayerTimesOpenSettings => 'Open Settings';

  @override
  String get homePrayerTimesPermissionPrompt =>
      'Allow location permission to view dynamic prayer times.';

  @override
  String get homePrayerTimesPermissionGrant => 'Grant';

  @override
  String get homePrayerTimesNoInternetTitle => 'No internet connection';

  @override
  String get prayerTimesErrorGeneric =>
      'Could not load prayer times. Please try again.';

  @override
  String get prayerLocationUpdatedSuccessfully =>
      'Location updated successfully';

  @override
  String get homePrayerTimesNoInternetSubtitle =>
      'Couldn\'t reach the network while finding your location. Check your connection and try again.';

  @override
  String get homePrayerTimesNoInternetRetry => 'Retry Connection';

  @override
  String get division => 'Division';

  @override
  String get district => 'District';

  @override
  String get cityUpazila => 'City / Upazila';

  @override
  String get confirmLocation => 'Confirm Location';

  @override
  String get selectLocationOffline => 'Select Location Offline';

  @override
  String get selectLocationOfflineDescription =>
      'Choose your division, district, and city to calculate offline prayer times.';

  @override
  String get settingUpLocationFeedback => 'Setting up location…';

  @override
  String get homePrayerTimesUpdateLocation => 'Update Location';

  @override
  String get prayerSeeAllTimes => 'See all prayer times';

  @override
  String get prayerMethodKarachi => 'University of Islamic Sciences, Karachi';

  @override
  String get prayerMethodIsna => 'Islamic Society of North America';

  @override
  String get prayerMethodMuslimWorldLeague => 'Muslim World League';

  @override
  String get prayerMethodUmmAlQura => 'Umm al-Qura, Makkah';

  @override
  String get prayerMethodEgyptian => 'Egyptian General Authority';

  @override
  String get prayerMethodGulf => 'Gulf Region';

  @override
  String get prayerMethodKuwait => 'Kuwait';

  @override
  String get prayerMethodQatar => 'Qatar';

  @override
  String get prayerMethodSingapore => 'Singapore';

  @override
  String get prayerMethodTurkey => 'Diyanet, Turkey';

  @override
  String get prayerMethodDubai => 'Dubai';

  @override
  String get prayerMadhabStandard => 'Standard (Shafi, Maliki, Hanbali)';

  @override
  String get prayerMadhabHanafi => 'Hanafi';

  @override
  String get prayerRuleMiddleOfNight => 'Middle of the night';

  @override
  String get prayerRuleOneSeventh => 'One seventh of the night';

  @override
  String get prayerRuleAngleBased => 'Angle based';

  @override
  String get quickReport => 'Quick Report';

  @override
  String get quickReportSubtitle =>
      'A fast summary of today’s progress, consistency, and comeback streaks.';

  @override
  String get viewDetailsStats => 'View Details Stats';

  @override
  String get quickReportTodaySnapshot => 'Today\'s Snapshot';

  @override
  String get quickReportConsistency => 'Consistency';

  @override
  String get todaySnapshot => 'Today\'s Snapshot';

  @override
  String get sectionProgress => 'Section Progress';

  @override
  String get monthToDate => 'Month to Date';

  @override
  String get weekToDate => 'Week to Date';

  @override
  String supportiveCountLabel(String completed, String total) {
    return '$completed / $total supportive';
  }

  @override
  String readingPlansCountLabel(String completed, String total) {
    return '$completed / $total plans';
  }

  @override
  String get statsPeriodYesterday => 'yesterday';

  @override
  String get statsPeriodPreviousWeek => 'last week';

  @override
  String get statsPeriodPreviousMonth => 'last month';

  @override
  String statsCompareImprovement(String percent, String period) {
    return '$percent% increase compared to $period';
  }

  @override
  String statsCompareDecline(String percent, String period) {
    return '$percent% decrease compared to $period';
  }

  @override
  String statsCompareSoFar(String current, String previous, String period) {
    return 'So far $current% today · $period: $previous%';
  }

  @override
  String statsCompareEqual(String period) {
    return 'Same progress as $period';
  }

  @override
  String get statsHighlightBestDay => 'Best Day';

  @override
  String get statsHighlightWeakestDay => 'Needs Focus';

  @override
  String get statsWeeklyHighsLows => 'Weekly Highlights';

  @override
  String get statsAccordionPrayer => 'Prayer Details';

  @override
  String get statsAccordionAmal => 'Amal Details';

  @override
  String get statsAccordionDhikr => 'Dhikr & Istighfar';

  @override
  String get statsAccordionReading => 'Reading Progress';

  @override
  String get statsAccordionReflection => 'Reflection & Logs';

  @override
  String get exactAlarmPermissionTitle => 'Precise Alarms Disabled';

  @override
  String get exactAlarmPermissionSubtitle =>
      'For perfectly timed prayer and azkar alerts, please allow exact alarms in settings.';

  @override
  String get exactAlarmPermissionGrant => 'Allow Precise Alarms';

  @override
  String get core_reminder_fajr => 'Fajr Prayer';

  @override
  String get core_reminder_dhuhr => 'Dhuhr Prayer';

  @override
  String get core_reminder_asr => 'Asr Prayer';

  @override
  String get core_reminder_maghrib => 'Maghrib Prayer';

  @override
  String get core_reminder_isha => 'Isha Prayer';

  @override
  String get core_reminder_morning_azkar => 'Morning Azkar';

  @override
  String get core_reminder_evening_azkar => 'Evening Azkar';

  @override
  String get core_reminder_night_amal => 'Before Sleep';

  @override
  String core_reminder_fajr_body(String remaining) {
    return 'Pray Fajr now. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String core_reminder_dhuhr_body(String remaining) {
    return 'Pray Dhuhr now. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String core_reminder_asr_body(String remaining) {
    return 'Pray Asr now. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String core_reminder_maghrib_body(String remaining) {
    return 'Pray Maghrib now. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String get core_reminder_isha_body =>
      'Pray Isha now. Don\'t forget miswak during wudu.';

  @override
  String get core_reminder_morning_azkar_body =>
      'Read the masnun dhikr and duas after Fajr.';

  @override
  String get core_reminder_evening_azkar_body =>
      'Read the masnun dhikr and duas after Maghrib.';

  @override
  String get core_reminder_night_amal_body =>
      'Log today\'s amal in the tracker before sleeping. Make wudu with miswak and read the bedtime azkar.';

  @override
  String coreReminderAwalBody(String remaining) {
    return 'Pray early in its time. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String get coreReminderAwalBodyPlain =>
      'Pray early in its time. Don\'t forget miswak during wudu.';

  @override
  String coreReminderJamaatBody(String remaining) {
    return 'Try to pray with the jama\'ah in the mosque. Don\'t forget miswak during wudu. Time left in this prayer: $remaining.';
  }

  @override
  String get coreReminderJamaatBodyPlain =>
      'Try to pray with the jama\'ah in the mosque. Don\'t forget miswak during wudu.';

  @override
  String get coreReminderJumuahTitle => 'Jumu\'ah Prayer';

  @override
  String get coreReminderJumuahBody =>
      'It\'s Jumu\'ah. Take a ghusl, go to the mosque early and listen to the khutbah.';

  @override
  String get core_reminder_fajr_body_plain =>
      'Pray Fajr now. Don\'t forget miswak during wudu.';

  @override
  String get core_reminder_dhuhr_body_plain =>
      'Pray Dhuhr now. Don\'t forget miswak during wudu.';

  @override
  String get core_reminder_asr_body_plain =>
      'Pray Asr now. Don\'t forget miswak during wudu.';

  @override
  String get core_reminder_maghrib_body_plain =>
      'Pray Maghrib now. Don\'t forget miswak during wudu.';

  @override
  String get reminderDefaultBody =>
      'It\'s time. Mark it in the tracker when done.';

  @override
  String jamaahReminderBody(String time) {
    return 'Jama\'ah at $time, get ready.';
  }

  @override
  String snoozeReminderTitle(String title) {
    return 'Reminder again: $title';
  }

  @override
  String get alarmMissionLabel => 'Mission';

  @override
  String get reminderMissionOptional => 'Mission (optional)';

  @override
  String get reminderMissionDhikr => 'Dhikr';

  @override
  String get reminderMissionTyping => 'Typing';

  @override
  String get reminderMissionHusna => 'Asma ul Husna';

  @override
  String get reminderMissionDhikrDefault => 'Subhanallah';

  @override
  String get presetSurahYasinNote => 'Read Surah Yasin this morning.';

  @override
  String get presetSurahWaqiahNote => 'Read Surah Waqiah.';

  @override
  String get presetSurahMulkNote => 'Read Surah Mulk before sleeping.';

  @override
  String reminderRemainingHoursMinutes(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String reminderRemainingHours(String hours) {
    return '$hours h';
  }

  @override
  String reminderRemainingMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get jumuahPrepReminder => 'Jumu\'ah Preparation';

  @override
  String get jumuahPrepReminderSubtitle => 'Prepare for Friday prayer';

  @override
  String get jumuahPrepReminderNote =>
      'Perform ghusl, wear clean clothes, apply attar, and walk early to the mosque.';

  @override
  String get sleepReminder => 'Sleep Wind-down';

  @override
  String get sleepReminderSubtitle => 'Prepare for restful sleep';

  @override
  String get sleepReminderNote =>
      'Recite Surah Al-Mulk, make wudu, and follow the sleep sunnahs.';

  @override
  String get streakRescueReminder => 'Streak Rescue';

  @override
  String get streakRescueReminderSubtitle =>
      'Rescue your daily tracking streak';

  @override
  String get streakRescueReminderNote =>
      'Log today\'s salah and routines to keep your comeback streak alive.';

  @override
  String get coreFilter => 'Core';

  @override
  String get azkarFilter => 'Azkar';

  @override
  String get alarmFilter => 'Alarms';

  @override
  String get coreReminders => 'Core Reminders';

  @override
  String get coreBadge => 'Core';

  @override
  String get jamaahReminders => 'Jama‘ah Reminders';

  @override
  String get beforeJamaahOffset => 'Reminder offset';

  @override
  String get deliveryMode => 'Alert style';

  @override
  String get todayOverride => 'Today\'s Override';

  @override
  String get none => 'None';

  @override
  String get tahajjudWakeupPreset => 'Tahajjud';

  @override
  String get tahajjudWakeupPresetSubtitle => 'End of night wake-up call';

  @override
  String get tahajjudWakeupPresetNote =>
      'Wake up gently, make wudu, and pray Tahajjud before Fajr.';

  @override
  String get suhurReminderPreset => 'Suhur';

  @override
  String get suhurReminderPresetSubtitle => 'Pre-dawn meal wake-up';

  @override
  String get suhurReminderPresetNote =>
      'Eat Suhur to prepare for the fast with blessings.';

  @override
  String get surahKahfFridayPreset => 'Surah Kahf';

  @override
  String get surahKahfFridayPresetSubtitle => 'Friday recitation';

  @override
  String get surahKahfFridayPresetNote => 'It\'s Jumu\'ah, read Surah Kahf.';

  @override
  String get jumuahPrepPreset => 'Jumu\'ah Prep';

  @override
  String get jumuahPrepPresetSubtitle => 'Friday congregational prayer prep';

  @override
  String get jumuahPrepPresetNote =>
      'Take ghusl, wear clean clothes and go to the mosque early.';

  @override
  String get sleepReminderFajrPreset => 'Sleep for Fajr';

  @override
  String get sleepReminderFajrPresetSubtitle => 'Wind down early for Fajr';

  @override
  String get sleepReminderFajrPresetNote =>
      'Wind down now to wake up easily for Fajr prayer.';

  @override
  String get streakProtectionPreset => 'Streak Protection';

  @override
  String get streakProtectionPresetSubtitle =>
      'Night rescue checklist reminder';

  @override
  String get streakProtectionPresetNote =>
      'Make sure to record today\'s salah and habits before sleeping.';

  @override
  String get accept => 'Accept';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get remindLater => 'Remind Later';

  @override
  String get suggestionMissedFajrTitle => 'Restore Fajr Consistency?';

  @override
  String get suggestionMissedFajrDesc =>
      'You missed or delayed Fajr 3 times this week. Setting a sleep wind-down reminder can help you wake up early.';

  @override
  String get suggestionLateCompletionTitle => 'Optimize Reminder Time?';

  @override
  String get suggestionLateCompletionDesc =>
      'You usually complete this habit later than scheduled. Move it to match your actual daily rhythm?';

  @override
  String get suggestionBundlingTitle => 'Reduce Notification Fatigue?';

  @override
  String get suggestionBundlingDesc =>
      'You have 3+ reminders scheduled close to each other. Group them together into a single slot for a calmer routine?';

  @override
  String get suggestionLowProgressTitle => 'Protect Your Streak?';

  @override
  String get suggestionLowProgressDesc =>
      'Your daily progress is lower than usual tonight. Let\'s set a night rescue reminder to save today\'s habits.';

  @override
  String get suggestionFridayTitle => 'Blessed Friday Routine';

  @override
  String get suggestionFridayDesc =>
      'Friday is here. Enable the Surah Al-Kahf and Jumu‘ah preparation reminders for your blessed routine?';

  @override
  String get suggestionRamadanTitle => 'Ramadan Blessings Hub';

  @override
  String get suggestionRamadanDesc =>
      'Ramadan Mubarak! Enable precise pre-dawn Suhur alerts and Iftar reflection reminders for this holy month?';

  @override
  String get jamaahReminderHubTitle => 'Jama‘ah Reminders';

  @override
  String get jamaahReminderHubSubtitle =>
      'Configure manual congregation times and custom alerts for jama‘ah.';

  @override
  String get regularJamaahTime => 'Regular Jama‘ah Time';

  @override
  String get jamaahLabel => 'Jama‘ah:';

  @override
  String get todayJamaahLabel => 'Today:';

  @override
  String get notSet => 'Not set';

  @override
  String get minuteShort => 'min';

  @override
  String minutesBefore(int n) {
    final intl.NumberFormat nNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String nString = nNumberFormat.format(n);

    return '$nString min before';
  }

  @override
  String get silentNotification => 'Silent notification';

  @override
  String get strongAlarm => 'Strong alarm';

  @override
  String jamaahReminderTitle(String prayerName) {
    return '$prayerName Jama‘ah';
  }

  @override
  String get beforePrayerStart => 'Before prayer start';

  @override
  String get afterPrayerStart => 'After prayer start';

  @override
  String get beforePrayerEnd => 'Before prayer end';

  @override
  String get beforeJamaah => 'Before Jama‘ah';

  @override
  String get afterJamaah => 'After Jama‘ah';

  @override
  String get silentLabel => 'Silent';

  @override
  String get alarmLabel => 'Alarm';

  @override
  String get silentDesc => 'Shows notification only.';

  @override
  String get alarmDesc =>
      'Stronger alert with alarm screen when permission allows.';

  @override
  String get noorReminderHubTitle => 'Noor Reminder Hub';

  @override
  String get noorReminderHubSubtitle =>
      'Sustain your daily worship with personalized alerts';

  @override
  String get jamaahTimeNotConfigured =>
      'Configure regular Jama‘ah time first to preview this reminder.';

  @override
  String get alarmsPrecise => 'Alarms Precise';

  @override
  String get alarmsInexact => 'Alarms Inexact';

  @override
  String nextAtTime(String time) {
    return 'Next at $time';
  }

  @override
  String tomorrowAtTime(String time) {
    return 'Tomorrow at $time';
  }

  @override
  String get notScheduled => 'Not scheduled';

  @override
  String get smartSuggestionsTitle => 'Smart Suggestions';

  @override
  String get suggestionDismissed => 'Suggestion dismissed';

  @override
  String get suggestionRemindLater => 'Snoozed for 24h';

  @override
  String get suggestionApplied => 'Preset enabled successfully';

  @override
  String get beforeStartLabel => 'Before start';

  @override
  String get afterStartLabel => 'After start';

  @override
  String get beforeEndLabel => 'Before end';

  @override
  String get beforeJamaahLabel => 'Before Jama‘ah';

  @override
  String get afterJamaahLabel => 'After Jama‘ah';

  @override
  String get reminderTitleHint => 'Enter reminder title';

  @override
  String get reminderTitleRequired => 'Reminder title is required';

  @override
  String get reminderNoteHint => 'Enter details or notes';

  @override
  String get categoryNameHint => 'Enter category name';

  @override
  String lateCompletionSuggestionDescription(String time) {
    return 'You usually complete this reminder late. Move scheduled time to $time to match your natural routine?';
  }

  @override
  String bundlingSuggestionDescription(String time) {
    return 'You have multiple reminders scheduled close to each other. Group them at $time for a calmer flow?';
  }

  @override
  String get categoryExists => 'A category with this name already exists.';

  @override
  String get selectIcon => 'Select Icon';

  @override
  String get selectColorAccent => 'Select Color Accent';

  @override
  String get beforeWord => 'before';

  @override
  String get afterWord => 'after';

  @override
  String minutesBeforeLabel(String offset, String label, String prayer) {
    return '$offset min $label $prayer';
  }

  @override
  String minutesAfterLabel(String offset, String label, String prayer) {
    return '$offset min $label $prayer';
  }

  @override
  String scheduledAtTime(String day, String time) {
    return '$day at $time';
  }

  @override
  String get shortMon => 'Mon';

  @override
  String get shortTue => 'Tue';

  @override
  String get shortWed => 'Wed';

  @override
  String get shortThu => 'Thu';

  @override
  String get shortFri => 'Fri';

  @override
  String get shortSat => 'Sat';

  @override
  String get shortSun => 'Sun';

  @override
  String get fullScreenIntentPermissionTitle => 'Full-Screen Alerts Disabled';

  @override
  String get fullScreenIntentPermissionSubtitle =>
      'To see the alarm screen immediately when your phone is locked, please allow full-screen notifications.';

  @override
  String get fullScreenIntentPermissionGrant => 'Allow Full-Screen Alerts';

  @override
  String get strongAlarm_readinessTitle => 'Strong Alarm Readiness';

  @override
  String get strongAlarm_readinessDescription =>
      'Your alarm can ring with sound, vibration, and full-screen alert when Android allows it.';

  @override
  String get strongAlarm_reliabilitySettingsTitle => 'Strong Alarm Reliability';

  @override
  String get strongAlarm_reliabilitySettingsDescription =>
      'Check the permissions and device settings used for accurate alarm reminders.';

  @override
  String get strongAlarm_ready => 'Strong alarm is ready';

  @override
  String get strongAlarm_setupNeeded => 'Strong alarm setup needed';

  @override
  String get strongAlarm_setupNeededDescription =>
      'To ring reliably, please allow the required alarm permissions.';

  @override
  String get strongAlarm_required => 'Required';

  @override
  String get strongAlarm_recommended => 'Recommended';

  @override
  String get strongAlarm_notifications => 'Notifications';

  @override
  String get strongAlarm_compactReadyTitle => 'Strong alarm is ready';

  @override
  String get strongAlarm_compactReadyDescription =>
      'Your alarm will ring with sound and vibration. When your phone is locked, it can open full-screen.';

  @override
  String get strongAlarm_compactReadyWithTipsDescription =>
      'Required permissions are allowed. Optional battery or background settings may improve reliability on some phones.';

  @override
  String get strongAlarm_compactReadyScreenOnNote =>
      'When your screen is already on, Android may show a high-priority notification.';

  @override
  String get strongAlarm_compactSetupNeededTitle => 'Strong alarm setup needed';

  @override
  String get strongAlarm_compactSetupNeededDescription =>
      'Allow the required permissions for accurate alarm reminders.';

  @override
  String get strongAlarm_reliabilitySettings => 'Reliability settings';

  @override
  String get strongAlarm_fixNow => 'Fix now';

  @override
  String get strongAlarm_viewTips => 'View tips';

  @override
  String get strongAlarm_notificationsDescription =>
      'Allows Android to show alarm alerts and action buttons.';

  @override
  String get strongAlarm_exactAlarm => 'Exact Alarm';

  @override
  String get strongAlarm_exactAlarmDescription =>
      'Allows reminders to fire at the scheduled time.';

  @override
  String get strongAlarm_fullScreen => 'Full-screen when locked';

  @override
  String get strongAlarm_fullScreenWhenLocked => 'Full-screen when locked';

  @override
  String get strongAlarm_fullScreenDescription =>
      'Allows Android to show the alarm screen when your phone is locked or the screen is off.';

  @override
  String get strongAlarm_channelPriority => 'Alarm notification priority';

  @override
  String get strongAlarm_alarmNotificationPriorityTitle =>
      'Alarm notification priority';

  @override
  String get strongAlarm_channelPriorityDescription =>
      'Keeps alarm notifications visible and urgent.';

  @override
  String get strongAlarm_batteryOptimization => 'Battery Optimization';

  @override
  String get strongAlarm_batteryOptimizationDescription =>
      'Recommended for better delivery on phones with aggressive battery saving.';

  @override
  String get strongAlarm_autoStart => 'Auto-start & Background Activity';

  @override
  String get strongAlarm_autoStartBackgroundTitle =>
      'Auto-start & Background Activity';

  @override
  String get strongAlarm_autoStartDescription =>
      'Recommended on some phones so alarms can run after restart or while the app is in the background.';

  @override
  String get strongAlarm_allowed => 'Allowed';

  @override
  String get strongAlarm_missing => 'Needs permission';

  @override
  String get strongAlarm_high => 'High';

  @override
  String get strongAlarm_notOptimized => 'Not optimized';

  @override
  String get strongAlarm_optimized => 'Optimized';

  @override
  String get strongAlarm_openSettings => 'Open settings';

  @override
  String get strongAlarm_allow => 'Allow';

  @override
  String get strongAlarm_disableOptimization => 'Disable optimization';

  @override
  String get strongAlarm_manualCheck => 'Manual check';

  @override
  String get strongAlarm_refresh => 'Refresh';

  @override
  String get strongAlarm_screenOnNotice => 'Screen-on behavior';

  @override
  String get strongAlarm_screenOnNoticeDescription =>
      'When your phone screen is already on, Android may show the alarm as a high-priority notification instead of opening full-screen. Sound and vibration will still run.';

  @override
  String get strongAlarm_screenOnBehaviorTitle => 'Screen-on behavior';

  @override
  String get strongAlarm_screenOnBehaviorDescription =>
      'When your phone screen is already on, Android may show the alarm as a high-priority notification instead of opening full-screen. Sound and vibration will still run.';

  @override
  String get strongAlarm_oemXiaomiGuidance =>
      'Check Auto-start and set Battery saver to No restrictions.';

  @override
  String get strongAlarm_oemOppoGuidance =>
      'Check Auto launch, Background activity, and Battery optimization: Don\'t optimize.';

  @override
  String get strongAlarm_oemVivoGuidance =>
      'Check Auto-start and allow Background power consumption.';

  @override
  String get strongAlarm_oemSamsungGuidance =>
      'Set Battery to Unrestricted and remove the app from Sleeping apps or Deep sleeping apps.';

  @override
  String get strongAlarm_oemHuaweiGuidance =>
      'Open App launch, manage manually, and allow auto-launch, secondary launch, and background running.';

  @override
  String get strongAlarm_oemTranssionGuidance =>
      'Check Auto-start management and allow background activity in battery optimization.';

  @override
  String get strongAlarm_advancedReliabilityGuidance =>
      'Advanced reliability guidance';

  @override
  String get strongAlarm_showBatteryOptimizationGuidance =>
      'Show battery optimization guidance';

  @override
  String get strongAlarm_showBatteryOptimizationGuidanceDescription =>
      'Show tips to disable battery optimization for more reliable alarm delivery.';

  @override
  String get strongAlarm_showAutoStartGuidance =>
      'Show auto-start/background activity guidance';

  @override
  String get strongAlarm_showAutoStartGuidanceDescription =>
      'Show manufacturer-specific guidance for allowing background activity.';

  @override
  String get strongAlarm_strictReliabilityWarnings =>
      'Strict reliability warnings';

  @override
  String get strongAlarm_strictReliabilityWarningsDescription =>
      'Show an extra warning before saving if recommended reliability settings are not handled.';

  @override
  String get strongAlarm_r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'Recommended settings need attention';

  @override
  String get strongAlarm_recommendedSettingsMissingDescription =>
      'Some optional reliability settings are not handled yet. You can fix them now or save the alarm anyway.';

  @override
  String get strongAlarm_fixSettings => 'Fix settings';

  @override
  String get strongAlarm_saveAnyway => 'Save anyway';

  @override
  String get reminderReliabilityTitle => 'Reminder Reliability';

  @override
  String get reminderReliabilityReady => 'Ready';

  @override
  String get reminderReliabilityNeedsAttention => 'Needs attention';

  @override
  String get reminderReliabilityReview => 'Review';

  @override
  String get reminderReliabilityChecking => 'Checking reminder settings...';

  @override
  String get reminderReliabilityUnknown =>
      'Unable to check reminder reliability right now.';

  @override
  String get reminderReliabilityAllReadyMessage =>
      'Reminders and strong alarms are ready on this device.';

  @override
  String get reminderReliabilityItemsNeedAttention =>
      'items need attention for strong alarms';

  @override
  String get reminderReliabilityDescription =>
      'Check the phone settings that affect notification reminders and full-screen strong alarms.';

  @override
  String get reminderReliabilityNotificationsTitle => 'Notifications';

  @override
  String get reminderReliabilityNotificationsMessage =>
      'Allows Android to show reminder alerts and action buttons.';

  @override
  String get reminderReliabilityExactAlarmTitle => 'Exact alarms';

  @override
  String get reminderReliabilityExactAlarmMessage =>
      'Allows reminders to fire at the scheduled time.';

  @override
  String get reminderReliabilityBatteryTitle => 'Background Auto Start';

  @override
  String get reminderReliabilityBatteryMessage =>
      'Optional: Required on devices like Xiaomi/Realme to allow alarms to ring properly.';

  @override
  String get reminderReliabilityFullScreenTitle => 'Full-screen alarms';

  @override
  String get reminderReliabilityFullScreenMessage =>
      'Allows strong alarms to open the alarm screen when the phone is locked.';

  @override
  String get reminderReliabilityStrongChannelTitle =>
      'Strong alarm service channel';

  @override
  String get reminderReliabilityStrongChannelMessage =>
      'Keeps the full-screen strong alarm visible while the alarm service plays sound.';

  @override
  String get reminderReliabilityStrongAlarmFallbackChannelTitle =>
      'Strong alarm fallback sound';

  @override
  String get reminderReliabilityStrongAlarmFallbackChannelMessage =>
      'Controls the audible notification fallback used if the native strong alarm service path fails.';

  @override
  String get reminderReliabilityChannelsTitle => 'Reminder channels';

  @override
  String get reminderReliabilityChannelsMessage =>
      'Keeps gentle and silent reminder notification channels available.';

  @override
  String get reminderReliabilityGentleChannelTitle => 'Gentle reminder sound';

  @override
  String get reminderReliabilityGentleChannelMessage =>
      'Controls sound and vibration for general reminder notifications.';

  @override
  String get reminderReliabilityPrayerChannelTitle => 'Prayer alert sound';

  @override
  String get reminderReliabilityPrayerChannelMessage =>
      'Controls sound and vibration for prayer reminder notifications.';

  @override
  String get reminderReliabilityAzkarChannelTitle => 'Azkar alert sound';

  @override
  String get reminderReliabilityAzkarChannelMessage =>
      'Controls sound and vibration for azkar and dhikr reminder notifications.';

  @override
  String get reminderReliabilityJamaahChannelTitle => 'Jamaah alert sound';

  @override
  String get reminderReliabilityJamaahChannelMessage =>
      'Controls sound and vibration for jamaah reminder notifications.';

  @override
  String get reminderReliabilitySilentChannelTitle => 'Silent reminders';

  @override
  String get reminderReliabilitySilentChannelMessage =>
      'Keeps visible vibrating reminders available without sound.';

  @override
  String get reminderReliabilityChannelMissing =>
      'The Android notification channel is missing.';

  @override
  String get reminderReliabilityChannelImportanceLow =>
      'Its notification priority is too low.';

  @override
  String get reminderReliabilityChannelSoundMissing => 'Its sound is disabled.';

  @override
  String get reminderReliabilitySilentChannelSoundEnabled =>
      'Its sound should be off for Silent reminders.';

  @override
  String get reminderReliabilityChannelVibrationDisabled =>
      'Its vibration is disabled.';

  @override
  String get reminderReliabilityOptionalChannelMessage =>
      'No enabled reminders currently depend on this channel.';

  @override
  String get reminderReliabilityBackgroundTitle => 'Background activity';

  @override
  String get reminderReliabilityBackgroundMessage =>
      'Some phones may need auto-start or unrestricted background activity for reliable alarms.';

  @override
  String get reminderReliabilityDoNotDisturbTitle => 'Do Not Disturb';

  @override
  String get reminderReliabilityDoNotDisturbMessage =>
      'Do Not Disturb may silence reminder sounds on this device.';

  @override
  String get reminderReliabilityNativeBridgeTitle => 'Native alarm bridge';

  @override
  String get reminderReliabilityNativeBridgeMessage =>
      'The Android alarm bridge did not respond, so strong alarms may not be available.';

  @override
  String get reminderReliabilityOpenSettings => 'Open settings';

  @override
  String get reminderReliabilityRequestPermission => 'Allow';

  @override
  String get testSilentReminder => 'Silent reminder test';

  @override
  String get testSilentReminderBody => 'Test passed — silent reminders work.';

  @override
  String get testGentleReminder => 'Gentle reminder test';

  @override
  String get testGentleReminderBody => 'Test passed — gentle reminders work.';

  @override
  String get testStrongAlarm => 'Test Strong Alarm';

  @override
  String get testSilentReminderScheduled =>
      'Silent test reminder scheduled for 20 seconds from now.';

  @override
  String get testGentleReminderScheduled =>
      'Gentle test reminder scheduled for 20 seconds from now.';

  @override
  String get reminderReliabilityTestAlarm => 'Test strong alarm in 30 seconds';

  @override
  String get reminderReliabilityCancelTestAlarm => 'Cancel test alarm';

  @override
  String get reminderReliabilityTestTitle => 'Reminder reliability test';

  @override
  String get reminderReliabilityTestBody =>
      'This test alarm confirms strong alarms can ring on this device.';

  @override
  String get reminderReliabilityTestScheduled =>
      'Test alarm scheduled for 30 seconds from now.';

  @override
  String get reminderReliabilityTestFailed =>
      'Unable to schedule the test alarm.';

  @override
  String get reminderReliabilityWakeHelperWarning =>
      'Notification was scheduled, but lock-screen wake could not be verified on this device.';

  @override
  String get reminderReliabilityExactAlarmTestDelayWarning =>
      'Exact alarm permission is off, so locked-screen test reminders may be delayed.';

  @override
  String get reminderReliabilityTestCancelled => 'Test alarm cancelled.';

  @override
  String get reminderReliabilityTestCancelFailed =>
      'Unable to cancel the test alarm.';

  @override
  String get reminderReliabilityDuplicatesTitle => 'Duplicate reminders';

  @override
  String get reminderReliabilityDuplicatesMessageNone => 'None';

  @override
  String get reminderReliabilityDuplicatesMessageFound => 'Duplicates found';

  @override
  String get reminderReliabilityPendingAlarmsTitle => 'Pending native alarms';

  @override
  String reminderReliabilityPendingAlarmsMessage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString native alarm(s) currently pending';
  }

  @override
  String get reminderReliabilityLastTestTitle => 'Last test';

  @override
  String get reminderReliabilityLastTestPassed => 'Passed';

  @override
  String get reminderReliabilityLastTestFailed => 'Failed';

  @override
  String get reminderReliabilityLastTestNotTested => 'Not tested';

  @override
  String get reminderReliabilityRepairDuplicates => 'Repair';

  @override
  String get reminderHubTitle => 'Reminder Hub';

  @override
  String get reminderHubSubtitle =>
      'Your prayer, dhikr, and amal reminders for today.';

  @override
  String get reminderTabToday => 'Today';

  @override
  String get reminderTabReminders => 'Reminders';

  @override
  String get reminderTabSetup => 'Setup';

  @override
  String get addCustomReminder => 'Custom Reminder';

  @override
  String get todaysRemindersTitle => 'Today\'s Reminders';

  @override
  String get reminderUpcomingSectionTitle => 'Upcoming';

  @override
  String get reminderEarlierSectionTitle => 'Earlier Today';

  @override
  String get reminderCompatibleSourceNote =>
      'Using the existing upcoming reminder source until daily completion tracking is ready.';

  @override
  String get reminderNoUpcomingToday => 'No upcoming reminders left today.';

  @override
  String get reminderNoEarlierToday => 'No earlier reminders today.';

  @override
  String get reminderNoNextReminderToday => 'No upcoming reminders today.';

  @override
  String get reminderPrayerLocationWarning =>
      'Prayer-relative reminders need prayer location settings before exact times can be shown.';

  @override
  String get reminderRuleDaily => 'Daily';

  @override
  String get reminderRuleWeekly => 'Weekly';

  @override
  String get reminderTimeNow => 'now';

  @override
  String reminderTimeIn(String time) {
    return 'in $time';
  }

  @override
  String reminderTimeTriggeredAgo(String time) {
    return 'triggered $time ago';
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

    return '${minutesString}m';
  }

  @override
  String reminderTimeHours(int hours) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    return '${hoursString}h';
  }

  @override
  String reminderTimeHoursMinutes(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '${hoursString}h ${minutesString}m';
  }

  @override
  String get reminderStatusUpcoming => 'Upcoming';

  @override
  String get reminderStatusTriggered => 'Triggered';

  @override
  String get reminderStatusMissed => 'Missed';

  @override
  String get reminderStatusDismissed => 'Dismissed';

  @override
  String get reminderStatusSnoozed => 'Snoozed';

  @override
  String get reminderStatusCompleted => 'Completed';

  @override
  String reminderNextSummary(String time, String remaining) {
    return 'Next: $time · $remaining';
  }

  @override
  String reminderRingsIn(String remaining) {
    return 'Rings $remaining';
  }

  @override
  String get reminderPreviewTomorrow => 'Tomorrow';

  @override
  String get reminderPreviewLoading => 'Loading the exact reminder time…';

  @override
  String get reminderPrayerPreviewUnavailable =>
      'Exact prayer time is temporarily unavailable. Check your connection and prayer settings.';

  @override
  String get reminderBasicSetupTitle => 'Basic setup';

  @override
  String get reminderBasicSetupDescription =>
      'Start with these three basic permissions. Most phones work correctly after these are enabled.';

  @override
  String get reminderAdvancedTroubleshootingTitle => 'Advanced troubleshooting';

  @override
  String get reminderAdvancedTroubleshootingDescription =>
      'If reminders still do not work after the basic setup, check battery optimization and auto-start/background activity settings.';

  @override
  String get reminderAdvancedDiagnosticsTitle => 'Advanced diagnostics';

  @override
  String get reminderAdvancedDiagnosticsDescription =>
      'Technical notification channels and native alarm checks for deeper troubleshooting.';

  @override
  String get remindersCustomGroupTitle => 'Custom Reminders';

  @override
  String get remindersHeaderTitle => 'Reminders';

  @override
  String get remindersHeaderSubtitle =>
      'Set gentle notifications or strong alarms for prayer, amal, dhikr, and daily routines.';

  @override
  String get remindersQuickCreateTitle => 'Quick Create';

  @override
  String get reminderQuickActionPrayer => 'Prayer';

  @override
  String get reminderQuickActionDaily => 'Daily';

  @override
  String get reminderQuickActionWeekly => 'Weekly';

  @override
  String get reminderQuickActionCustom => 'Custom';

  @override
  String get reminderQuickActionStrongAlarm => 'Strong Alarm';

  @override
  String get remindersPrayerReminderTitle => 'Prayer Reminder';

  @override
  String get remindersPrayerReminderSubtitle =>
      'Follow prayer times automatically.';

  @override
  String get remindersDailyReminderTitle => 'Daily Reminder';

  @override
  String get remindersDailyReminderSubtitle => 'Set a fixed time every day.';

  @override
  String get remindersWeeklyReminderTitle => 'Weekly Reminder';

  @override
  String get remindersWeeklyReminderSubtitle => 'Repeat on selected weekdays.';

  @override
  String get remindersUpcomingTitle => 'Upcoming Reminders';

  @override
  String get remindersNoUpcomingTitle =>
      'No upcoming reminders yet. Create your first reminder to stay consistent.';

  @override
  String get remindersPrayerGroupTitle => 'Prayer Reminders';

  @override
  String get remindersDailyGroupTitle => 'Daily Reminders';

  @override
  String get remindersWeeklyGroupTitle => 'Weekly Reminders';

  @override
  String get remindersOtherGroupTitle => 'Other Reminders';

  @override
  String get upcomingPrayerRemindersTitle => 'Upcoming Prayers';

  @override
  String get upcomingAmalRemindersTitle => 'Upcoming Amal Reminders';

  @override
  String get upcomingCustomRemindersTitle => 'Upcoming Custom Reminders';

  @override
  String get upcomingPrayersAndAmalsTitle => 'Upcoming Prayers & Amals';

  @override
  String get prayerAndAmalRemindersTitle => 'Prayer & Amal Reminders';

  @override
  String get prayerAndAmalRemindersSubtitle =>
      'Manage the 5 prayers and 3 daily Amal reminders.';

  @override
  String get customRemindersTitle => 'Custom Reminders';

  @override
  String get customRemindersSubtitle => 'Your personal reminders.';

  @override
  String get noCustomRemindersYet => 'No custom reminders yet.';

  @override
  String get newCustomReminderTitle => 'New Custom Reminder';

  @override
  String get editCustomReminderTitle => 'Edit Custom Reminder';

  @override
  String get reminderDeliverySilentTitle => 'Silent';

  @override
  String get reminderDeliverySilentDescription =>
      'Notification only, no sound.';

  @override
  String get reminderDeliveryGentleTitle => 'Gentle';

  @override
  String get reminderDeliveryGentleDescription => 'Default notification sound.';

  @override
  String get reminderDeliveryFullScreenOptionTitle =>
      'Show as a full-screen alert';

  @override
  String get reminderDeliveryFullScreenOptionDesc =>
      'Shows over the lock screen. Whether the screen turns on is set in Settings.';

  @override
  String reminderDeliveryFullScreenLabel(String style) {
    return '$style · Full screen';
  }

  @override
  String get reminderFullScreenSilentDescription =>
      'Shows over the lock screen without sound or vibration.';

  @override
  String get reminderFullScreenGentleDescription =>
      'Shows over the lock screen with one short sound.';

  @override
  String get reminderFullScreenPermissionWarning =>
      'Full-screen alert permission is off. A normal notification will be shown instead.';

  @override
  String get reminderFullScreenTestButton =>
      'Try on the lock screen (in 20 seconds)';

  @override
  String get reminderFullScreenPreviewButton => 'See full-screen preview';

  @override
  String get reminderFullScreenPreviewFailed =>
      'The preview could not be opened.';

  @override
  String reminderSameMinuteWarning(String names) {
    return 'Another reminder is set for this time: $names. Only one of them will make a sound.';
  }

  @override
  String get reminderSameMinuteMoveFive => '5 min later';

  @override
  String get reminderFullScreenTestScheduled =>
      'Test set for 20 seconds from now. Lock the phone and turn the screen off.';

  @override
  String get reminderFullScreenTestFailed =>
      'The full-screen test could not be set. Check notification permission.';

  @override
  String get reminderFullScreenSnoozeAction => 'Remind in 10 minutes';

  @override
  String get reminderFullScreenOpenAppAction => 'Open app';

  @override
  String get fullScreenReminderSettingsTitle => 'Full-screen reminders';

  @override
  String get fullScreenReminderSettingsSubtitle =>
      'How Silent/Gentle full-screen reminders appear on the lock screen.';

  @override
  String get fullScreenWakeScreenOnTitle => 'Turn the screen on';

  @override
  String get fullScreenWakeScreenOnDesc =>
      'At reminder time the screen turns on by itself and shows the reminder over the lock screen.';

  @override
  String get fullScreenWakeScreenOffTitle => 'Keep the screen off';

  @override
  String get fullScreenWakeScreenOffDesc =>
      'The screen stays off. The reminder is waiting the next time you turn the screen on.';

  @override
  String get fullScreenPermissionOff =>
      'Full-screen permission is off. Reminders will come as normal notifications.';

  @override
  String get fullScreenPermissionOpenSettings => 'Allow';

  @override
  String get fullScreenTestReminderTitle => 'Test reminder';

  @override
  String get fullScreenTestReminderBody =>
      'This is how a full-screen reminder looks.';

  @override
  String get reminderDeliveryStrongTitle => 'Strong Alarm';

  @override
  String get reminderDeliveryStrongDescription =>
      'Rings with vibration and alarm screen.';

  @override
  String get reminderStrongReliabilityWarning =>
      'Some settings need attention for reliable strong alarms.';

  @override
  String get reminderReviewReliability => 'Review';

  @override
  String get reminderPreviewTitle => 'Preview';

  @override
  String get reminderCreateTitle => 'New Reminder';

  @override
  String get reminderEditTitle => 'Edit Reminder';

  @override
  String get reminderCreateButton => 'Create Reminder';

  @override
  String get reminderSaveChangesButton => 'Save Changes';

  @override
  String get r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'Recommended settings need attention';

  @override
  String get reminderTypeLockedTitle => 'Type locked';

  @override
  String get reminderTypeLockedMessage =>
      'Reminder type cannot be changed while editing. Create a new reminder for a different type.';

  @override
  String get reminderPrayerTimingTitle => 'Prayer timing';

  @override
  String get reminderOffsetMinutesTitle => 'Offset minutes';

  @override
  String reminderSnoozeMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return 'Snooze $minutesString min';
  }

  @override
  String get reminderSnoozeDurationTitle => 'Snooze duration';

  @override
  String get reminderRingtoneTitle => 'Ringtone';

  @override
  String get ringtoneDefault => 'Default';

  @override
  String get ringtoneBeep => 'Beep Beep';

  @override
  String get ringtoneAzan => 'Azan';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get resetPasswordTitle => 'Reset Password';

  @override
  String get resetPasswordSubtitle =>
      'Enter your email address and we\'ll send you a link to reset your password.';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get resetLinkSentTitle => 'Check Your Inbox';

  @override
  String get resetLinkSentSubtitle =>
      'We have sent a password reset link to your email address. Please check your inbox and spam folder.';

  @override
  String get updatePasswordTitle => 'Create New Password';

  @override
  String get updatePasswordSubtitle =>
      'Your new password must be different from previous used passwords.';

  @override
  String get newPassword => 'New Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get updatePasswordBtn => 'Update Password';

  @override
  String get passwordUpdatedTitle => 'Password Updated';

  @override
  String get passwordUpdatedSubtitle =>
      'Your password has been changed successfully.';

  @override
  String get authErrorPasswordsDoNotMatch => 'Passwords do not match.';

  @override
  String get reminderAlarmFallbackTitle => 'Reminder';

  @override
  String get reminderAlarmFallbackMessage => 'It\'s time for a reminder.';

  @override
  String get reminderAlarmDismiss => 'Dismiss Alarm';

  @override
  String get reminderAlarmSnooze => 'Snooze Alarm';

  @override
  String get widgetFardCompactAction => 'I prayed';

  @override
  String get widgetFardCompactCompleted => 'Fard ✓';

  @override
  String get widgetOpenPrayerCompact => 'Open Prayer';

  @override
  String get widgetNextCompact => 'Next';

  @override
  String get widgetRowFard => 'FARD:';

  @override
  String get routineWidgetTitle => 'Today\'s routine';

  @override
  String get routineWidgetNow => 'Now';

  @override
  String get routineWidgetEmpty => 'Nothing in today\'s routine';

  @override
  String get widgetRowExtra => 'EXTRA:';

  @override
  String get widgetRowMissed => 'MISSED:';

  @override
  String get widgetFardJamaahShort => 'J';

  @override
  String get widgetFardAwalShort => 'A';

  @override
  String get widgetFardLateShort => 'L';

  @override
  String get widgetMarkFard => 'Mark Fard';

  @override
  String get widgetFardDone => 'Fard Done ✓';

  @override
  String get widgetBeforeShort => 'Before';

  @override
  String get widgetAfterShort => 'After';

  @override
  String get widgetWitrShort => 'Witr';

  @override
  String widgetTimeRemaining(String time) {
    return 'Remaining $time';
  }

  @override
  String get widgetTimeRemainingPrefix => 'Remaining';

  @override
  String homeSmartPrayerEndingTitle(String prayerName) {
    return '$prayerName time is almost ending';
  }

  @override
  String get homeSmartPrayerEndingSubtitle =>
      'Mark your prayer before the time ends.';

  @override
  String get homeSmartPrayerEndingReason =>
      'This appears because the current prayer window is close to ending.';

  @override
  String homeSmartPrayerWindowRoutineTitle(String routineSlotLabel) {
    return 'Complete your $routineSlotLabel routine';
  }

  @override
  String homeSmartPrayerWindowRoutineSubtitle(String itemName) {
    return '$itemName is still pending.';
  }

  @override
  String get homeSmar9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8 =>
      'This appears because this routine matches the current prayer time.';

  @override
  String get homeSmartPostPrayerTitle => 'Continue after your prayer';

  @override
  String homeSmartPostPrayerSubtitle(String itemName) {
    return '$itemName is still pending.';
  }

  @override
  String homeSmartPostPrayerReason(String prayerName) {
    return 'This appears because you recently completed $prayerName.';
  }

  @override
  String homeSmartRoutineSlotTitle(String routineSlotLabel) {
    return 'Your $routineSlotLabel routine is pending';
  }

  @override
  String homeSmartRoutineSlotSubtitle(String itemName) {
    return '$itemName is still incomplete.';
  }

  @override
  String get homeSmartRoutineSlotReason =>
      'This appears because this routine fits the current time.';

  @override
  String get homeSmartDayEndingTitle => 'One small step before the day ends';

  @override
  String homeSmartDayEndingSubtitle(String itemName) {
    return '$itemName is still pending.';
  }

  @override
  String get homeSmartDayEndingReason =>
      'This appears because the day is close to ending.';

  @override
  String get homeSmartCompleteNowAction => 'Complete now';

  @override
  String get homeSmartLowEffortTitle => 'Start with one small action';

  @override
  String homeSmartLowEffortSubtitle(String itemName) {
    return '$itemName can keep today moving.';
  }

  @override
  String get homeSmartLowEffortReason =>
      'This appears because several items are pending and this one is easy to start.';

  @override
  String get homeSmartAdaptiveTitle => 'Your next best action';

  @override
  String homeSmartAdaptiveSubtitle(String itemName) {
    return '$itemName is still pending.';
  }

  @override
  String get homeSmartAdaptiveReason =>
      'This appears based on today\'s current progress.';

  @override
  String get homeSmartSilentSuccessTitle =>
      'Your main routine is complete today';

  @override
  String get homeSmartSilentSuccessSubtitle => 'You are on track for today.';

  @override
  String get homeSmartSilentSuccessReason =>
      'This appears because your main tracked items are completed.';

  @override
  String get routineSlotAfterIsha => 'After Isha';

  @override
  String get routineSlotCustom => 'Custom';

  @override
  String get reminderChannelSoftName => 'Soft Reminders';

  @override
  String get reminderChannelSoftDescription =>
      'Quiet reminder notifications without sound.';

  @override
  String get reminderChannelGentleName => 'Gentle Reminders';

  @override
  String get reminderChannelGentleDescription =>
      'Daily reminders with the device notification sound.';

  @override
  String get reminderChannelFullScreenSilentName =>
      'Silent Full-Screen Reminders';

  @override
  String get reminderChannelFullScreenSilentDescription =>
      'Lock-screen reminders without sound or vibration.';

  @override
  String get reminderChannelFullScreenGentleName =>
      'Gentle Full-Screen Reminders';

  @override
  String get reminderChannelFullScreenGentleDescription =>
      'Lock-screen reminders with one short sound.';

  @override
  String get reminderChannelPrayerName => 'Prayer Alerts';

  @override
  String get reminderChannelPrayerDescription =>
      'Prayer-time reminder notifications with the device notification sound.';

  @override
  String get reminderChannelStrongServiceName => 'Strong Alarm Service';

  @override
  String get reminderChannelStrongServiceDescription =>
      'Keeps the full-screen strong alarm visible while the alarm service plays sound.';

  @override
  String get reminderChannelStrongFallbackName => 'Strong Alarm Fallback';

  @override
  String get reminderChannelStrongFallbackDescription =>
      'Audible fallback notifications if native strong alarm scheduling cannot be used.';

  @override
  String get reminderChannelAzkarName => 'Azkar Reminders';

  @override
  String get reminderChannelAzkarDescription =>
      'Azkar reminder notifications with the device notification sound.';

  @override
  String get reminderChannelJamaahName => 'Jamaah Alerts';

  @override
  String get reminderChannelJamaahDescription =>
      'Jamaah reminder notifications with the device notification sound.';

  @override
  String get cloudBackupAndSync => 'Cloud Backup & Sync';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Sign Up';

  @override
  String get signOut => 'Sign Out';

  @override
  String get email => 'Email Address';

  @override
  String get password => 'Password';

  @override
  String get displayName => 'Display Name';

  @override
  String get displayNameHint => 'Your name';

  @override
  String get accountMismatch => 'Account Mismatch';

  @override
  String get continueLocalOnly => 'Continue local-only';

  @override
  String get deviceAlreadyLinked =>
      'This device is already linked to a different cloud account.';

  @override
  String get authErrorTooManyAttempts =>
      'Too many email attempts. Please wait before trying again.';

  @override
  String get authErrorEmailNotConfirmed =>
      'Please verify your email before signing in.';

  @override
  String get authErrorOtpExpired =>
      'This verification link has expired. Please request a new email.';

  @override
  String get authErrorInvalidCredentials =>
      'The email and password don\'t match an account.';

  @override
  String get authErrorUserAlreadyExists =>
      'An account with this email already exists. Please sign in instead.';

  @override
  String get authErrorNetworkFailure =>
      'No internet connection. Please check your connection and try again.';

  @override
  String get authErrorMissingConfig =>
      'Cloud sign-in is not configured for this build.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orUseEmailInstead => 'or use email';

  @override
  String get authErrorGoogleUnavailable =>
      'Google sign-in isn\'t available right now. Please use email instead.';

  @override
  String get authErrorGoogleFailed =>
      'Couldn\'t sign in with Google. Check your internet and try again.';

  @override
  String get authErrorInvalidConfig =>
      'Cloud sign-in configuration is invalid. Please contact support.';

  @override
  String get authErrorLocalSetupFailure =>
      'Something went wrong with local account setup. Please restart the app or contact support.';

  @override
  String get authErrorUnknown =>
      'An unexpected error occurred. Please try again later.';

  @override
  String get authErrorCloudUnavailable =>
      'Could not reach cloud service. Please try again later.';

  @override
  String get authErrorTimeout =>
      'Could not reach cloud service. Please try again later.';

  @override
  String get authErrorTooManyRequests =>
      'Too many attempts. Please try again later.';

  @override
  String get authErrorWeakPassword =>
      'Password is too weak. Use at least 8 characters with lowercase, uppercase, a number, and a symbol.';

  @override
  String get authErrorSamePassword =>
      'New password should be different from the old password.';

  @override
  String get signUpEmailConfirmationRequired =>
      'Account created. Please check your email and confirm it before signing in.';

  @override
  String get validationNameEmpty => 'Enter your display name.';

  @override
  String get validationEmailEmpty => 'Enter an email address.';

  @override
  String get validationEmailInvalid => 'Enter a valid email address.';

  @override
  String get validationPasswordEmpty => 'Enter a password.';

  @override
  String get validationPasswordLength =>
      'Password must be at least 12 characters';

  @override
  String get validationPasswordLetter =>
      'Password must contain at least one letter';

  @override
  String get validationPasswordLowercase =>
      'Password must contain at least one lowercase letter';

  @override
  String get validationPasswordUppercase =>
      'Password must contain at least one uppercase letter';

  @override
  String get validationPasswordDigit =>
      'Password must contain at least one digit';

  @override
  String get validationPasswordSymbol =>
      'Password must contain at least one symbol';

  @override
  String get passwordRuleLength => '12+ characters';

  @override
  String get passwordRuleLetter => 'Contains a letter';

  @override
  String get passwordRuleLowercase => 'Contains a lowercase letter';

  @override
  String get passwordRuleUppercase => 'Contains an uppercase letter';

  @override
  String get passwordRuleNumber => 'Contains a number';

  @override
  String get passwordRuleSymbol => 'Contains a symbol';

  @override
  String get todayAmal => 'Today\'s Amal';

  @override
  String itemsPlannedToday(int total) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString items planned today',
      one: '1 item planned today',
    );
    return '$_temp0';
  }

  @override
  String get streak => 'Streak';

  @override
  String get homeShowcaseTodayPrayerTitle => 'Today’s Prayer';

  @override
  String get homeShowcaseTodayPrayerDescription =>
      'See the current prayer and next prayer time.';

  @override
  String get homeShowcaseNextBestActionTitle => 'Next Best Action';

  @override
  String get homeShowcaseNextBestActionDescription =>
      'This card suggests what to do next based on your prayer time, reminders, and daily progress.';

  @override
  String get homeShowcaseTodayProgressTitle => 'Today’s Progress';

  @override
  String get homeShowcaseTodayProgressDescription =>
      'Track your daily amal, dhikr, and prayer completion at a glance.';

  @override
  String get homeShowcaseQuickActionsTitle => 'Quick Actions';

  @override
  String get homeShowcaseQuickActionsDescription =>
      'Jump quickly to the most important tracking sections from here.';

  @override
  String get showcaseSkip => 'Skip';

  @override
  String get showcasePrevious => 'Previous';

  @override
  String get showcaseNext => 'Next';

  @override
  String get showcaseDone => 'Done';

  @override
  String get showcaseClose => 'Close';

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

    return '$currentStepString of $totalStepsString';
  }

  @override
  String get settingsAppGuideTitle => 'App Guide';

  @override
  String get settingsAppGuideSubtitle => 'Replay helpful walkthroughs anytime.';

  @override
  String get settingsReplayHomeGuide => 'Replay Home guide';

  @override
  String get settingsResetAllGuides => 'Reset all guides';

  @override
  String get settingsGuidesResetMessage => 'All guides have been reset.';

  @override
  String get settingsHomeGuideReplayQueued =>
      'Home guide will replay when you return to Home.';

  @override
  String get prayerShowcasePrayerTimesTitle => 'Prayer Times';

  @override
  String get prayerShowcasePrayerTimesDesc =>
      'See today’s prayer times, current waqt, and upcoming prayer from here.';

  @override
  String get prayerShowcaseTrackPrayerTitle => 'Track Prayer';

  @override
  String get prayerShowcaseTrackPrayerDesc =>
      'Mark your prayer status such as prayed, jamaah, early, late, or missed.';

  @override
  String get prayerShowcaseMissedPrayersTitle => 'Missed Prayers';

  @override
  String get prayerShowcaseMissedPrayersDesc =>
      'Review and manage missed prayers so your kaza tracking stays organized.';

  @override
  String get prayerShowcasePrayerSettingsTitle => 'Prayer Settings';

  @override
  String get prayerShowcasePrayerSettingsDesc =>
      'Update location, calculation method, madhhab, and prayer time preferences.';

  @override
  String get showcaseKazaWelcomeTitle => 'Welcome to Kaza Manager';

  @override
  String get showcaseKazaWelcomeDesc =>
      'Track your missed prayers and lifetime kaza here.';

  @override
  String get showcaseKazaTabsTitle => 'Recent vs Lifetime';

  @override
  String get showcaseKazaTabsDesc =>
      'Switch between recent missed prayers and your lifetime kaza.';

  @override
  String get showcaseKazaSummaryTitle => 'Kaza Summary';

  @override
  String get showcaseKazaSummaryDesc =>
      'View your overall progress and remaining Kazas.';

  @override
  String get showcaseKazaCalendarTitle => 'Monthly Kaza Calendar';

  @override
  String get showcaseKazaCalendarDesc =>
      'Tap on any past date to mark prayers as Kaza or completed.';

  @override
  String get showcaseKazaLifetimeTitle => 'Lifetime Kaza';

  @override
  String get showcaseKazaLifetimeDesc =>
      'Switch to this tab to manage older Kazas that you missed years ago.';

  @override
  String get prayerShowcaseScoringInfoTitle => 'Scoring System';

  @override
  String get prayerShowcaseScoringInfoDesc =>
      'Tap here to see how points are calculated for Jamaah, Awal, and Kaza.';

  @override
  String get settingsReplayPrayerGuide => 'Replay Prayer guide';

  @override
  String get settingsPrayerGuideReplayQueued =>
      'Prayer guide will replay when you return to Prayer.';

  @override
  String get amalShowcaseProgressTitle => 'Amal Progress';

  @override
  String get amalShowcaseProgressDesc =>
      'Track your daily Islamic habits and see your completion rate.';

  @override
  String get amalShowcaseCategoryTitle => 'Category Filters';

  @override
  String get amalShowcaseCategoryDesc =>
      'Filter your list by category, like Nafl prayer, Quran or Dua.';

  @override
  String get amalShowcaseFabTitle => 'Add Custom Amal';

  @override
  String get amalShowcaseFabDesc =>
      'Create new daily habits or pick from our curated presets.';

  @override
  String get amalShowcasePresetAmalsTitle => 'Everyday Amals Filled';

  @override
  String get amalShowcasePresetAmalsDesc =>
      'The amals of the template you picked are already here, each at its routine time. Change or remove them any time.';

  @override
  String get amalShowcaseInitialProgressTitle => 'Mark an amal done';

  @override
  String get amalShowcaseInitialProgressDesc =>
      'Tap the tick on a card to mark an amal done; today\'s progress goes up at once.';

  @override
  String get amalShowcaseRoutineLinkedTitle => 'Linked to Routines';

  @override
  String get amalShowcaseRoutineLinkedDesc =>
      'The time chips on a card (like After Fajr) show where the amal sits in your routine; the Routine page shows it there too.';

  @override
  String get amalShowcaseSilentRemindersTitle => 'Reminders';

  @override
  String get amalShowcaseSilentRemindersDesc =>
      'To be reminded of an amal, pick \"Reminder\" from the card\'s ⋮ menu.';

  @override
  String get settingsReplayAmalGuide => 'Replay Amal guide';

  @override
  String get settingsAmalGuideReplayQueued =>
      'Amal guide will replay when you return to Amal.';

  @override
  String get dhikrShowcaseProgressTitle => 'Dhikr Progress';

  @override
  String get dhikrShowcaseProgressDesc =>
      'Track your overall Dhikr completions and targets.';

  @override
  String get dhikrShowcaseTasbihTitle => 'Tasbih Counter';

  @override
  String get dhikrShowcaseTasbihDesc =>
      'Tap the big counter to count. With a time picked, it shows that time\'s count (like \"of 33 this time\"), with today\'s total below.';

  @override
  String get dhikrShowcaseFabTitle => 'Add New Dhikr';

  @override
  String get dhikrShowcaseFabDesc =>
      'Create a custom Dhikr or choose from presets.';

  @override
  String get dhikrShowcasePresetDhikrsTitle => 'Everyday Dhikr Pre-filled';

  @override
  String get dhikrShowcasePresetDhikrsDesc =>
      'We pre-filled your list with essential Dhikr items. You can swipe left and right to browse all items, and tap on any card to select it and update the active counter below!';

  @override
  String get dhikrShowcaseInitialProgressTitle => 'Where a count goes';

  @override
  String get dhikrShowcaseInitialProgressDesc =>
      'For a dhikr in your routine, \"+\" counts into the time running now. When that time is full the app tells you; nothing spills into another time. Pick a time from the chips above to count there.';

  @override
  String get dhikrShowcaseRoutineLinkedTitle => 'Linked to Routines';

  @override
  String get dhikrShowcaseRoutineLinkedDesc =>
      'The time chips on a card (like After Fajr, After Asr) show which routine times the dhikr is in; the Routine page shows it there too.';

  @override
  String get dhikrShowcaseSilentRemindersTitle => 'Dhikr Reminders';

  @override
  String get dhikrShowcaseSilentRemindersDesc =>
      '\"Recited\" on a Durood or Istighfar reminder is counted here by itself. For other dhikr, set a reminder from the card\'s ⋮ menu.';

  @override
  String get settingsReplayDhikrGuide => 'Replay Dhikr guide';

  @override
  String get settingsDhikrGuideReplayQueued =>
      'Dhikr guide will replay when you return to Dhikr.';

  @override
  String get readingShowcaseProgressTitle => 'Reading Focus';

  @override
  String get readingShowcaseProgressDesc =>
      'Monitor your Quran, Hadith, and Islamic book reading progress.';

  @override
  String get readingShowcaseFabTitle => 'Add Reading Plan';

  @override
  String get readingShowcaseFabDesc =>
      'Set up new daily reading targets and milestones.';

  @override
  String get readingShowcasePresetReadingsTitle =>
      'Everyday Reading Pre-filled';

  @override
  String get readingShowcasePresetReadingsDesc =>
      'We pre-filled your list with Quran, Hadith, and Tafsir study goals to keep you connected with Islamic knowledge daily.';

  @override
  String get readingShowcaseInitialProgressTitle => 'Track Study Progress';

  @override
  String get readingShowcaseInitialProgressDesc =>
      'To show how progress tracking works, we pre-marked Tafsir as 10/10 min Completed, and Quran as 5/10 min Completed today!';

  @override
  String get readingShowcaseRoutineLinkedTitle => 'Linked to Routines';

  @override
  String get readingShowcaseRoutineLinkedDesc =>
      'These reading goals are mapped to specific routine slots (e.g. Fajr, Asr, Sleep) and will show up in your Routines tab.';

  @override
  String get readingShowcaseSilentRemindersTitle => 'Reading Reminders';

  @override
  String get readingShowcaseSilentRemindersDesc =>
      'We scheduled silent, non-intrusive reminders (like Quran at 6:30 AM) to prompt you to read daily.';

  @override
  String get settingsReplayReadingGuide => 'Replay Reading guide';

  @override
  String get settingsReadingGuideReplayQueued =>
      'Reading guide will replay when you return to Reading.';

  @override
  String get duaShowcaseSearchTitle => 'Dua Library Search';

  @override
  String get duaShowcaseSearchDesc =>
      'Search across all collections or use quick emotional tags to find what you need instantly.';

  @override
  String get duaShowcaseLibraryTitle => 'Dua Collections';

  @override
  String get duaShowcaseLibraryDesc =>
      'Browse through comprehensive, authentic dua books and collections like Hisnul Muslim.';

  @override
  String get settingsReplayDuaGuide => 'Replay Dua guide';

  @override
  String get settingsDuaGuideReplayQueued =>
      'Dua guide will replay when you return to Dua.';

  @override
  String get remindersShowcaseTabsTitle => 'Reminder Hub Tabs';

  @override
  String get remindersShowcaseTabsDesc =>
      'Navigate between Today\'s schedule, Manage your reminder alarms & presets, and Setup permissions.';

  @override
  String get remindersShowcaseTimelineTitle => 'Today\'s Schedule & Focus';

  @override
  String get remindersShowcaseTimelineDesc =>
      'Stay focused on your immediate next reminder and track your completed and upcoming alerts for today.';

  @override
  String get remindersShowcasePresetsTitle => 'Recommended Presets';

  @override
  String get remindersShowcasePresetsDesc =>
      'Easily activate 1-tap presets for Tahajjud, Surah Waqiah, Surah Yasin, Surah Mulk, and daily routines.';

  @override
  String get remindersShowcaseCoreTitle => 'Default Core Reminders';

  @override
  String get remindersShowcaseCoreDesc =>
      '8 essential reminders are turned ON by default. Tap any reminder to customize its schedule or turn it off as you wish.';

  @override
  String get remindersShowcaseStrongAlarmTitle => 'Reminder Delivery Modes';

  @override
  String get remindersShowcaseStrongAlarmDesc =>
      'Open a reminder group to review its reminders and choose the appropriate delivery mode, including Strong Alarm where supported.';

  @override
  String get remindersShowcaseCustomTitle => 'Create Custom Reminder';

  @override
  String get remindersShowcaseCustomDesc =>
      'Create personalized reminders with custom sound, schedule, and repetition rules for any personal goal.';

  @override
  String get remindersShowcasePermissionsTitle => 'Mandatory Setup Permissions';

  @override
  String get remindersShowcasePermissionsDesc =>
      'You MUST enable all 3 core permissions (Notifications, Exact Alarms, Full-Screen Intent) for reliable background alarms.';

  @override
  String get remindersShowcaseTestTitle => 'Test & Troubleshooting';

  @override
  String get remindersShowcaseTestDesc =>
      'Test alarm delivery anytime or configure battery optimization exceptions for uninterrupted notifications.';

  @override
  String get settingsReplayRemindersGuide => 'Replay Reminders guide';

  @override
  String get settingsRemindersGuideReplayQueued =>
      'Reminders guide will replay when you return to Reminders.';

  @override
  String get statsShowcasePeriodTitle => 'Time Periods';

  @override
  String get statsShowcasePeriodDesc =>
      'Toggle between Today, Weekly, Monthly, or Calendar views to analyze your progress over time.';

  @override
  String get statsShowcaseHeroTitle => 'Progress Summary';

  @override
  String get statsShowcaseHeroDesc =>
      'Get a quick snapshot of how you are doing in the selected time period.';

  @override
  String get statsShowcaseInsightTitle => 'Smart Insights';

  @override
  String get statsShowcaseInsightDesc =>
      'Receive dynamic analysis to help you see where you\'re strongest and where to start small.';

  @override
  String get settingsReplayStatsGuide => 'Replay Stats guide';

  @override
  String get settingsStatsGuideReplayQueued =>
      'Stats guide will replay when you return to Stats.';

  @override
  String get settingsShowcaseProfileTitle => 'Your Profile & Goals';

  @override
  String get settingsShowcaseProfileDesc =>
      'Manage your profile, adjust your Islamic goals, and configure accountability sharing.';

  @override
  String get settingsShowcaseAppGuideTitle => 'App Guides';

  @override
  String get settingsShowcaseAppGuideDesc =>
      'Ever need a refresher? You can replay any of the interactive guides right here.';

  @override
  String get settingsReplaySettingsGuide => 'Replay Settings guide';

  @override
  String get settingsSettingsGuideReplayQueued =>
      'Settings guide will replay shortly.';

  @override
  String get cloudBackupAndSyncSubtitle =>
      'Keep your daily prayers, habits, reflection journals, and dhikr logs safely backed up and synced.';

  @override
  String get cloudLinkedAccount => 'Linked Cloud Account';

  @override
  String get cloudStatusRestoring => 'Status: Restoring cloud backup';

  @override
  String get cloudStatusRestoreComplete => 'Status: Restore complete';

  @override
  String get cloudStatusConnected => 'Status: Connected';

  @override
  String get cloudStatusSyncFailed => 'Signed in, but the latest sync failed';

  @override
  String get cloudStatusRestorePending => 'Status: Restore pending offline';

  @override
  String get cloudStatusRestoreFailed => 'Signed in, but restore failed';

  @override
  String get cloudStatusRestoreBlocked => 'Status: Restore blocked';

  @override
  String get cloudRetryBtn => 'Retry';

  @override
  String get cloudAccountMismatchSubtitle =>
      'Cloud binding blocked to protect local data.';

  @override
  String get cloudBackupInactive => 'Cloud Backup Inactive';

  @override
  String get cloudBackupInactiveSubtitle =>
      'Sign in to sync your local data safely.';

  @override
  String get friendSharingLabel => 'Friend Sharing';

  @override
  String get friendSharingSubtitle =>
      'Share summary stats with one accepted friend.';

  @override
  String get friendSharingDesc =>
      'Share summary stats with friends you approve.';

  @override
  String get friendSharingNoConnected => 'No connected friend yet.';

  @override
  String get friendSharingEmailLabel => 'Friend email';

  @override
  String get friendSharingSearchBtn => 'Search';

  @override
  String get friendSharingSendReqBtn => 'Send request';

  @override
  String get friendSharingFoundPrefix => 'Found: ';

  @override
  String get friendSharingDisconnectBtn => 'Disconnect';

  @override
  String get friendSharingIncomingTitle => 'Incoming requests';

  @override
  String get friendSharingAcceptBtn => 'Accept';

  @override
  String get friendSharingDeclineBtn => 'Decline';

  @override
  String get friendSharingOutgoingTitle => 'Outgoing request';

  @override
  String get friendSharingPending => 'Pending';

  @override
  String get friendSharingRefreshBtn => 'Refresh';

  @override
  String get statsViewingPartnerStats => 'Viewing partner stats';

  @override
  String statsUpdatedAt(String date) {
    return 'Updated at: $date';
  }

  @override
  String get statsRefreshPartnerStats => 'Refresh partner stats';

  @override
  String get statsWaktLateAlone => 'Late / Alone';

  @override
  String get statsWaktKaza => 'Kaza Completed';

  @override
  String get statsLateKazaMiss => 'Late / Kaza / Miss';

  @override
  String get statsTodayInfoTooltip =>
      'This section summarizes today\'s progress across prayers, habits, and reflections, while highlighting areas for improvement like late or missed prayers.';

  @override
  String get statsWeeklyInfoTooltip =>
      'This section provides an analysis of your weekly consistency, showing the breakdown of congregation vs alone prayers, punctuality statistics, and overall habits completion.';

  @override
  String get statsLegendBad => 'Bad (<34%)';

  @override
  String get statsLegendGood => 'Good (34-59%)';

  @override
  String get statsLegendBetter => 'Better (60-84%)';

  @override
  String get statsLegendBest => 'Best (>84%)';

  @override
  String get statsLabelBest => 'Best';

  @override
  String get statsActivityInfoTitle => 'Daily Activity Progress';

  @override
  String get statsActivityInfoContent =>
      'This strip shows your overall daily progress across all tracked prayers and amals for each day of the month.\n\nProgress calculation (monochromatic intensity):\n• Bad: Very light accent (< 34% completed)\n• Good: Light-medium accent (34% - 59% completed)\n• Better: Medium-dark accent (60% - 84% completed)\n• Best: Strong accent (> 84% completed with gold highlight)\n\nGrey dots represent untracked days or days with no records.';

  @override
  String get statsShowcaseTodayTitle => 'Today\'s Breakdown';

  @override
  String get statsShowcaseTodayDesc =>
      'See a detailed summary of your daily progress without swiping.';

  @override
  String get statsShowcaseOwnerTitle => 'Self & Friend Stats';

  @override
  String get statsShowcaseOwnerDesc =>
      'Switch between viewing your own personal statistics and your connected partner\'s progress.';

  @override
  String get statsShowcaseComparisonTitle => 'Period Comparison';

  @override
  String get statsShowcaseComparisonDesc =>
      'See how your progress compares directly against yesterday or previous time periods.';

  @override
  String get statsShowcaseWeeklyTrendTitle => 'Weekly Progress Trend';

  @override
  String get statsShowcaseWeeklyTrendDesc =>
      'Observe your daily completion percentages across the entire week at a glance.';

  @override
  String get statsShowcaseWeeklyConsistencyTitle => 'Category Consistency';

  @override
  String get statsShowcaseWeeklyConsistencyDesc =>
      'Track how consistently you maintained each category (Prayer, Dhikr, Quran, Amal) day by day.';

  @override
  String get statsShowcaseMonthlyCalendarTitle => 'Monthly Activity Calendar';

  @override
  String get statsShowcaseMonthlyCalendarDesc =>
      'A color-coded heatmap calendar showing your activity intensity for every day of the month.';

  @override
  String get statsShowcaseMonthlyPrayerTitle => 'Monthly Prayer Breakdown';

  @override
  String get statsShowcaseMonthlyPrayerDesc =>
      'Detailed stats on your prayer habits this month, including Jamaat, on-time performance, and kaza.';

  @override
  String get statsShowcaseDayDetailSheetTitle => 'Day Detail Sheet';

  @override
  String get statsShowcaseDayDetailSheetDesc =>
      'Tap any date on the calendar or navigator to open a comprehensive bottom sheet with that day\'s exact logs.';

  @override
  String get statsWeeklyProgressTrend => 'Weekly Progress Trend';

  @override
  String get statsWeeklyProgressTrendSubtitle =>
      'Your total completion across each day';

  @override
  String get statsWeeklyConsistencyCategory => 'Consistency by Category';

  @override
  String get statsWeeklyConsistencyCategorySubtitle =>
      'See which areas stayed active each day';

  @override
  String get exitAppTitle => 'Exit App?';

  @override
  String get exitAppMessage => 'Do you really want to exit the app?';

  @override
  String get exitAppCancel => 'Cancel';

  @override
  String get exitAppConfirm => 'Exit';

  @override
  String get scoringSystemTitle => 'Scoring System';

  @override
  String get scoringSystemDescription =>
      'Your daily prayer progress is calculated based on how you performed your prayers. Each prayer is worth up to 20% of your daily goal (1.0 points).';

  @override
  String get scoringJamaah => 'Jamaah / Congregation';

  @override
  String get scoringAwalAlone => 'Awal / Late (Alone)';

  @override
  String get scoringKaza => 'Kaza';

  @override
  String get scoringGotIt => 'Got it';

  @override
  String get dhikrManualInputHint => 'Input (ex: 50)';

  @override
  String get moodPeaceful => 'Peaceful';

  @override
  String get moodGrateful => 'Grateful';

  @override
  String get moodStruggling => 'Struggling';

  @override
  String get moodGuilty => 'Guilty';

  @override
  String get moodMotivated => 'Motivated';

  @override
  String get moodTired => 'Tired';

  @override
  String get moodHopeful => 'Hopeful';

  @override
  String get moodCustom => 'Custom';

  @override
  String get intentionFajr => 'Fajr on time';

  @override
  String get intentionQuran => 'Quran recitation';

  @override
  String get intentionAnger => 'Control anger';

  @override
  String get intentionTime => 'Avoid wasting time';

  @override
  String get intentionDhikr => 'Dhikr focus';

  @override
  String get intentionPatient => 'Be patient';

  @override
  String get mistakeAnger => 'Anger';

  @override
  String get mistakeBackbiting => 'Backbiting';

  @override
  String get mistakeLie => 'Lie';

  @override
  String get mistakeTime => 'Wasted time';

  @override
  String get mistakePrayer => 'Missed prayer';

  @override
  String get mistakeDelayed => 'Delayed prayer';

  @override
  String get mistakeHabit => 'Bad habit';

  @override
  String get mistakeDisrespect => 'Disrespect';

  @override
  String get mistakeJealousy => 'Jealousy';

  @override
  String get actionIstighfar => 'Istighfar';

  @override
  String get actionNafl => 'Nafl Salah';

  @override
  String get actionCharity => 'Charity';

  @override
  String get actionQuran => 'Quran';

  @override
  String get actionDhikr => 'Dhikr';

  @override
  String get actionApology => 'Apology';

  @override
  String get actionHelp => 'Help Someone';

  @override
  String get actionFasting => 'Fasting';

  @override
  String get customMoodLabel => 'Enter Custom Mood';

  @override
  String get customMoodHint => 'How are you feeling?';

  @override
  String get shortNoteHint => 'Summarize today\'s state of mind...';

  @override
  String get intentionDetailsLabel => 'Intention details';

  @override
  String get gratitudeLabel => 'Gratitude / Alhamdulillah for';

  @override
  String get gratitudeHint => 'What are you grateful for today?';

  @override
  String get lessonsHint => 'What did you learn today?';

  @override
  String get goodDeedsHint => 'Any special good deeds?';

  @override
  String get mistakesHint => 'Mistakes observed to correct';

  @override
  String get privateNoteHint => 'Additional private note...';

  @override
  String get unknownMood => 'Unknown Mood';

  @override
  String get noNote => 'No note';

  @override
  String get correctionActionPresetLabel => 'Correction Action Plan Preset';

  @override
  String get statusPlanned => 'Planned';

  @override
  String get statusDone => 'Done';

  @override
  String get statusSkipped => 'Skipped';

  @override
  String get unknownMistake => 'Unknown Mistake';

  @override
  String get mistakePresetLabel => 'Log Mistake / Sin Preset';

  @override
  String get mistakeWhatHappenedHint =>
      'What happened? (e.g. Anger, Backbiting...)';

  @override
  String get actionPlanHint => 'Action plan (e.g. Istighfar, Apology...)';

  @override
  String get triggerContextHint => 'Trigger context or what happened...';

  @override
  String get whyHappenedHint => 'Why did it happen?';

  @override
  String get preventionPlanHint => 'How to avoid this sin in the future?';

  @override
  String get noRecentDailyReflections => 'No recent daily reflections.';

  @override
  String get noPendingSelfCorrections =>
      'No pending self-corrections. Mashallah!';

  @override
  String get noRecentSelfCorrections => 'No recent self-correction logs.';

  @override
  String get intentionPrefix => 'Intention: ';

  @override
  String get actionPrefix => 'Action: ';

  @override
  String get manageTabLabel => 'Manage';

  @override
  String get upcomingToday => 'Upcoming Today';

  @override
  String get completedToday => 'Completed Today';

  @override
  String get recommendedPresets => 'Recommended Presets';

  @override
  String get recommendedPresetsDesc =>
      'One-tap presets for common islamic habits.';

  @override
  String get presetTahajjud => 'Tahajjud Reminder';

  @override
  String get presetSurahMulk => 'Surah Mulk Reminder';

  @override
  String get presetEndDayIstighfar => 'End Day Istighfar';

  @override
  String get presetDailySadaqah => 'Daily Sadaqah Reminder';

  @override
  String get coreRemindersDesc =>
      'Always active. You can customize timing and alarm style.';

  @override
  String get prayerReminders => 'Prayer Reminders';

  @override
  String get prayerRemindersDesc => 'Fajr, Dhuhr, Asr, Maghrib, Isha';

  @override
  String get dhikrRemindersTitle => 'Dhikr Reminders';

  @override
  String get dhikrRemindersDesc => 'Morning Dhikr, Evening Dhikr';

  @override
  String get nightAmalTitle => 'Night Amal';

  @override
  String get nightAmalDesc => 'Daily night accountability';

  @override
  String get customReminders => 'Custom Reminders';

  @override
  String get customRemindersDesc => 'Optional reminders created by you.';

  @override
  String get basicSetup => 'Basic Setup';

  @override
  String get testReminderDelivery => 'Test Reminder Delivery';

  @override
  String get testReminderDesc =>
      'Check how each reminder style behaves on this device.';

  @override
  String get silentTest => 'Silent Test';

  @override
  String get notificationOnly => 'Notification only';

  @override
  String get gentleTest => 'Gentle Test';

  @override
  String get soundVibration => 'Sound + vibration';

  @override
  String get strongAlarmTest => 'Strong Alarm Test';

  @override
  String get fullScreenAlarm30s => 'Full-screen alarm in 30 seconds';

  @override
  String get cancelTest => 'Cancel Test';

  @override
  String get stopAnyTestAlarm => 'Stop any test alarm';

  @override
  String get presetNoteTahajjud => 'Wake up for Tahajjud prayers.';

  @override
  String get presetNoteSurahWaqiah => 'Recite Surah Waqiah after Maghrib.';

  @override
  String get presetNoteSurahYasin => 'Recite Surah Yasin for blessings.';

  @override
  String get presetNoteSurahMulk => 'Recite Surah Mulk before sleeping.';

  @override
  String get presetNoteIstighfar =>
      'End the day with istighfar and reflection.';

  @override
  String get presetNoteSadaqah => 'Give sadaqah, even a small amount.';

  @override
  String get settingsGroupAccountBackup => 'Account & Backup';

  @override
  String get settingsProfileTitle => 'Profile';

  @override
  String get settingsProfileSubtitleLoggedOut =>
      'Sign in to sync and back up your tracker data.';

  @override
  String settingsProfileSubtitleLoggedIn(String name) {
    return 'Logged in as $name';
  }

  @override
  String get settingsCloudSyncTitle => 'Cloud Backup & Sync';

  @override
  String get settingsCloudSyncSubtitle =>
      'Sign in, backup, restore, and sync your tracker data.';

  @override
  String get settingsCloudSyncBadgeSynced => 'Synced';

  @override
  String get settingsGroupPersonalization => 'Personalization';

  @override
  String get settingsThemeAppearanceTitle => 'Theme & Appearance';

  @override
  String get settingsThemeAppearanceSubtitle =>
      'Choose your app theme and visual style.';

  @override
  String get settingsLanguageSubtitle =>
      'Select app language and text preference.';

  @override
  String get settingsTimeStyleTitle => 'Time Selection Style';

  @override
  String get settingsTimeStyleSubtitle =>
      'Choose analog or digital time picker style.';

  @override
  String get settingsGroupPrayerReminders => 'Prayer & Reminders';

  @override
  String get settingsPrayerTimeTitle => 'Prayer Time Settings';

  @override
  String get settingsPrayerTimeSubtitle =>
      'Manage location and prayer calculation settings.';

  @override
  String get settingsRemindersSubtitle =>
      'Manage notifications and alarm reliability.';

  @override
  String get settingsStrongAlarmTitle => 'Strong Alarm';

  @override
  String get settingsStrongAlarmSubtitle =>
      'Reliable alarm even in silent mode.';

  @override
  String get settingsGroupPrivacyData => 'Privacy & Data';

  @override
  String get settingsPrivacyTitle => 'Privacy Settings';

  @override
  String get settingsPrivacySubtitle =>
      'Review local-first storage and privacy information.';

  @override
  String get settingsFriendSharingTitle => 'Friend Sharing';

  @override
  String get settingsFriendSharingSubtitle =>
      'Manage your connected friends and shared data.';

  @override
  String get settingsComingSoon => 'Coming soon!';

  @override
  String get settingsDataManagementTitle => 'Data Management';

  @override
  String get settingsDataManagementSubtitle =>
      'Export, import, and manage your local data.';

  @override
  String get settingsGroupHelpApp => 'Help & App';

  @override
  String get settingsAboutAppTitle => 'About App';

  @override
  String get settingsAboutAppSubtitle => 'Version info, updates, and credits.';

  @override
  String get settingsDetailProfileSubtitle =>
      'Manage your profile details and sync account.';

  @override
  String get settingsDetailProfileNotSignedIn => 'Not Signed In';

  @override
  String get settingsDetailProfileSyncInfo =>
      'Sign in to synchronize your prayer times, daily habits, reading logs, and reflection journal with the cloud.';

  @override
  String get settingsDetailProfileSignInBtn => 'Sign In / Sign Up';

  @override
  String get settingsDetailProfileName => 'Name';

  @override
  String get settingsDetailProfileNameNotSet => 'Not set';

  @override
  String get settingsDetailProfileEmail => 'Email';

  @override
  String get settingsDetailProfileSyncStatus => 'Sync Status';

  @override
  String get settingsDetailProfileLogOut => 'Log Out';

  @override
  String get settingsSyncRestoring => 'Restoring cloud backup';

  @override
  String get settingsSyncComplete => 'Restore complete';

  @override
  String get settingsSyncConnected => 'Connected & Synced';

  @override
  String get settingsSyncPendingOffline => 'Pending offline restore';

  @override
  String get settingsSyncFailed => 'Restore failed';

  @override
  String get settingsSyncBlocked => 'Restore blocked';

  @override
  String get partnerTrustedCircleTitle => 'Trusted Circle';

  @override
  String get partnerTrustedCircleSubtitle =>
      'Share your progress summary only with people you approve.';

  @override
  String get partnerPrivateByDefault => 'Private by default';

  @override
  String get partnerConnectedFriends => 'Connected\nFriends';

  @override
  String get partnerPendingRequests => 'Pending\nRequests';

  @override
  String get partnerSummaryOnly => 'Summary\nOnly';

  @override
  String get partnerSharingMode => 'Sharing Mode';

  @override
  String get partnerSecurityBanner =>
      'Only approved friends can see summary stats. Private notes, reflection details, and personal logs are never shared.';

  @override
  String get partnerTabConnected => 'Connected';

  @override
  String get partnerTabRequests => 'Requests';

  @override
  String get partnerTabAddFriend => 'Add Friend';

  @override
  String get partnerNoConnectedFriends => 'No connected friends yet.';

  @override
  String get partnerStatusConnected => 'Connected';

  @override
  String get partnerDisconnect => 'Disconnect';

  @override
  String get partnerDisconnectConfirmTitle => 'Disconnect Friend?';

  @override
  String get partnerDisconnectConfirmMessage =>
      'Are you sure you want to disconnect this friend? You will no longer share stats with them.';

  @override
  String get partnerNoPendingRequests => 'No pending requests.';

  @override
  String get partnerRequestsToYou => 'Trust Requests to You';

  @override
  String get partnerYourRequests => 'Your Trust Requests';

  @override
  String get partnerDecline => 'Decline';

  @override
  String get partnerAcceptTrust => 'Accept Trust';

  @override
  String get partnerRequestPending => 'Trust Request Pending';

  @override
  String get partnerAddTrustedFriend => 'Add a trusted friend';

  @override
  String get partnerAddFriendSubtitle =>
      'Enter an account email to send a private trust request.';

  @override
  String get partnerEmailHint => 'friend@example.com';

  @override
  String get partnerFindFriendBtn => 'Find Friend';

  @override
  String get partnerSearchResult => 'Search result';

  @override
  String get partnerSendRequestBtn => 'Send Trust Request';

  @override
  String get statsDialogInfoTitle => 'Info';

  @override
  String get statsDialogOkBtn => 'OK';

  @override
  String get partnerStatsNoInternet => 'Friend stats need internet connection.';

  @override
  String get partnerStatsNotAvailable =>
      'No friend stats available yet. Ask your friend to open/sync their Stats page.';

  @override
  String get partnerStatsNoFriend => 'No connected friend yet.';

  @override
  String get partnerStatsGenericError => 'Friend sharing request failed.';

  @override
  String get partnerErrorSignIn => 'Please sign in to use friend sharing.';

  @override
  String get partnerErrorNoInternet =>
      'Friend sharing needs internet connection.';

  @override
  String get partnerErrorNoFriend => 'No accepted friend connection was found.';

  @override
  String get partnerErrorPending => 'A friend request is already pending.';

  @override
  String get partnerErrorAlreadyConnected =>
      'You are already connected with this friend.';

  @override
  String get partnerErrorUserNotFound => 'No user was found for that email.';

  @override
  String get partnerErrorSnapshotRejected =>
      'The stats snapshot could not be shared.';

  @override
  String get partnerErrorInvalidResponse =>
      'Friend sharing returned an unexpected response.';

  @override
  String get partnerErrorInvalidEmail => 'Please enter a valid email address.';

  @override
  String get statsOwnerMyStats => 'My Stats';

  @override
  String get statsOwnerPartnerStats => 'Partner Stats';

  @override
  String get statsActivityNone => 'None';

  @override
  String get statsActivityLow => 'Low';

  @override
  String get statsActivityGood => 'Good';

  @override
  String get statsActivityBetter => 'Better';

  @override
  String get statsActivityBest => 'Best';

  @override
  String get statsCompletedSuffix => ' completed';

  @override
  String get statsPrayedSuffix => ' prayed';

  @override
  String get statsMonthlyCalendarTitle => 'Monthly Activity Calendar';

  @override
  String get statsMonthlyTrendTitle => 'Monthly Progress Trend';

  @override
  String get statsMonthlyTrendSubtitle => 'Average completion by week';

  @override
  String statsWeekNumber(String number) {
    return 'Week $number';
  }

  @override
  String get arabicFontSettingsTitle => 'Arabic Reading Settings';

  @override
  String get arabicFontSettingsDescription =>
      'Customize how Arabic text appears throughout the app.';

  @override
  String get fontSize => 'Font Size';

  @override
  String get fontFace => 'Font Script';

  @override
  String get preview => 'Preview';

  @override
  String get fontFamily => 'Font Family';

  @override
  String get systemDefault => 'System Default';

  @override
  String get kazaMonthlySummaryTitle => 'Monthly Kaza Summary';

  @override
  String get kazaMonthlySummarySubtitle =>
      'A quick overview of your kaza for the selected month';

  @override
  String get kazaMonthlySummaryDesc =>
      'Complete overview of your kaza for the selected month';

  @override
  String get kazaMissedThisMonth => 'Missed this month';

  @override
  String kazaNewKazaInMonth(String month) {
    return 'New kaza in $month';
  }

  @override
  String get kazaMadeUpThisMonth => 'Made up this month';

  @override
  String kazaCompletedInMonth(String month) {
    return 'Completed in $month';
  }

  @override
  String get kazaPendingFromMonth => 'Pending from this month';

  @override
  String get kazaFromThisMonth => 'From this month';

  @override
  String get kazaOlderBacklogReduced => 'Older kaza reduced';

  @override
  String get kazaCompletedFromOlder => 'Completed from older balance';

  @override
  String get kazaNoDataTitle => 'No Data Yet';

  @override
  String get kazaNoDataSubtitle => 'Start tracking your prayers this month.';

  @override
  String get kazaGreatProgressTitle => 'Great progress!';

  @override
  String kazaGreatProgressSubtitle(String count) {
    return 'You completed $count prayers this month.\nKeep it up and stay consistent.';
  }

  @override
  String get kazaNeedsAttentionTitle => 'Needs attention';

  @override
  String kazaNeedsAttentionSubtitle(String missed, String madeUp) {
    return 'You missed more prayers ($missed) than you made up ($madeUp).\nTry to cover your pending kazas.';
  }

  @override
  String get kazaPrayerBreakdown => 'Prayer-wise breakdown';

  @override
  String get kazaBreakdownMissed => 'Missed\nthis month';

  @override
  String get kazaBreakdownMadeUp => 'Made up\nthis month';

  @override
  String get kazaBreakdownPending => 'Still pending\nfrom month';

  @override
  String get kazaBreakdownOlder => 'Older kaza\nreduced';

  @override
  String get kazaInsightsTitle => 'Insights';

  @override
  String kazaInsightsCompleted(String count) {
    return 'You completed $count prayers this month.';
  }

  @override
  String kazaInsightsOlderBacklog(String count) {
    return '$count of them were from older kaza.';
  }

  @override
  String kazaInsightsPending(String count) {
    return '$count prayers from this month are still pending.';
  }

  @override
  String get kazaChartFromThisMonth => 'From this month';

  @override
  String get kazaChartFromOlder => 'From older balance';

  @override
  String get kazaChartMadeUp => 'Made up\nthis month';

  @override
  String get kazaRecentMissed => 'Recent Missed';

  @override
  String get kazaPrayersCount => 'prayers';

  @override
  String get kazaDoneThisMonth => 'Done This Month';

  @override
  String get kazaRecentKazas => 'Recent Kazas';

  @override
  String get kazaLifetimeBacklogTab => 'Lifetime Kaza';

  @override
  String get kazaCalendarInfo =>
      'Calendar shows only the current month.\nOlder kazas are automatically moved to Lifetime Kaza.';

  @override
  String get kazaMixed => 'Mixed';

  @override
  String get kazaCompleteAction => 'Complete';

  @override
  String get kazaTotalOlderPending => 'Total older pending';

  @override
  String get kazaCompletedOlderThisMonth => 'Completed this month (from older)';

  @override
  String get kazaOlderTrackerSubtitle =>
      'Use this section to track bulk missed prayers';

  @override
  String get kazaOlderTrackerEditBalance => 'Edit Initial Balance';

  @override
  String get kazaMarkOneDone => 'Mark 1 as\ndone';

  @override
  String get deviceAlarmSettingsRequired => 'Required';

  @override
  String deviceAlarmSettingsTitle(String brandName) {
    return '$brandName Setup';
  }

  @override
  String get deviceAlarmSettingsIntro =>
      'To ensure alarms ring even when the app is closed, please check these specific settings on your phone:';

  @override
  String get deviceGuideXiaomiAutoStartTitle => 'Auto-start (most important)';

  @override
  String get deviceGuideXiaomiAutoStartDesc =>
      'Settings → Apps → Permissions → Autostart / Background autostart\n• IAM = ON';

  @override
  String get deviceGuideXiaomiAutoStartAction => 'Open Auto-start Settings';

  @override
  String get deviceGuideXiaomiOtherPermissionsTitle =>
      'Other Permissions (Lock screen)';

  @override
  String get deviceGuideXiaomiOtherPermissionsDesc =>
      'Xiaomi blocks alarms over the lock screen by default.\n\nPlease allow:\n• Show on Lock screen\n• Open new windows while running in the background\n• Display pop-up windows';

  @override
  String get deviceGuideXiaomiOtherPermissionsAction =>
      'Open Other Permissions';

  @override
  String get deviceGuideXiaomiBatteryTitle => 'Battery Settings';

  @override
  String get deviceGuideXiaomiBatteryDesc =>
      'Settings → Apps → Manage apps → IAM → Battery\n• Select \"No restrictions\" / \"Unrestricted\"\n• Allow background activity = ON';

  @override
  String get deviceGuideXiaomiBatteryAction => 'Open Battery Settings';

  @override
  String get deviceGuideRealmeAutoLaunchTitle => 'Auto-launch / Startup';

  @override
  String get deviceGuideRealmeAutoLaunchDesc =>
      'Settings → Apps → Special app access → Auto-launch / Startup manager\n• IAM = Enable\n• Secondary launch / Background launch = Allow';

  @override
  String get deviceGuideRealmeAutoLaunchAction => 'Open Auto-launch';

  @override
  String get deviceGuideRealmeBatteryTitle => 'Battery Optimization';

  @override
  String get deviceGuideRealmeBatteryDesc =>
      'Settings → Battery → Battery optimization\n• IAM → Don\'t optimize';

  @override
  String get deviceGuideRealmeBatteryAction => 'Open Battery Settings';

  @override
  String get deviceGuideVivoAutoStartTitle => 'Auto-start';

  @override
  String get deviceGuideVivoAutoStartDesc =>
      'Settings → Apps and Notifications → App manager → IAM\n• Turn ON \"Auto-start\"';

  @override
  String get deviceGuideVivoAutoStartAction => 'Open Auto-start';

  @override
  String get deviceGuideVivoBatteryTitle => 'Battery Optimization';

  @override
  String get deviceGuideVivoBatteryDesc =>
      'Settings → Battery → Battery optimization\n• Select \"Don\'t optimize\" for IAM';

  @override
  String get deviceGuideVivoBatteryAction => 'Open Battery Settings';

  @override
  String get deviceGuideSamsungSleepTitle => 'Sleeping Apps';

  @override
  String get deviceGuideSamsungSleepDesc =>
      'Settings → Battery → Background usage limits\n• Remove IAM from \"Sleeping apps\" and \"Deep sleeping apps\"\n• Add IAM to \"Never sleeping apps\"';

  @override
  String get deviceGuideSamsungSleepAction => 'Open Battery Limits';

  @override
  String get deviceGuideSamsungBatteryTitle => 'Battery Optimization';

  @override
  String get deviceGuideSamsungBatteryDesc =>
      'Settings → Apps → IAM → Battery\n• Select \"Unrestricted\"';

  @override
  String get deviceGuideSamsungBatteryAction => 'Open App Info';

  @override
  String get deviceGuideGenericBackgroundTitle => 'Allow Background Activity';

  @override
  String get deviceGuideGenericBackgroundDesc =>
      'Go to Settings → Apps → IAM\n• Enable Auto-start / Allow background activity';

  @override
  String get deviceGuideGenericBackgroundAction => 'Open Auto-start';

  @override
  String get deviceGuideGenericBatteryTitle => 'Battery Optimization';

  @override
  String get deviceGuideGenericBatteryDesc =>
      'Go to Battery settings for IAM\n• Set to \"Unrestricted\" or \"Don\'t optimize\"';

  @override
  String get deviceGuideGenericBatteryAction => 'Open App Settings';

  @override
  String get statsPrayerMonthlySummary => 'Monthly Prayer Summary';

  @override
  String get statsPrayerWeeklySummary => 'Weekly Prayer Summary';

  @override
  String get statsWaqtRead => 'Waqt Read';

  @override
  String get statsWaqt => 'Waqt';

  @override
  String get statsFardRakatLabel => 'Fard Rakat';

  @override
  String get statsSunnahRakatLabel => 'Sunnah Rakat';

  @override
  String get statsWaqtStatus => 'Waqt Status';

  @override
  String get statsOtherProgress => 'Other Progress';

  @override
  String get statsTimesRead => 'times read';

  @override
  String get statsSectionReflectionAndKaffarah => 'Reflection & Kaffarah';

  @override
  String get settingsGroupGeneral => 'General';

  @override
  String get settingsGroupIbadahTime => 'Ibadah & Time';

  @override
  String get settingsGroupDeviceData => 'Device & Data';

  @override
  String get settingsTileAppearanceLanguage => 'Appearance & Language';

  @override
  String get settingsTileAppearanceLanguageSubtitle =>
      'Theme, language, numbers & time format';

  @override
  String get settingsTileTextReading => 'Text & Reading';

  @override
  String get settingsTileTextReadingSubtitle =>
      'Fonts, text size & Arabic text';

  @override
  String get settingsTilePrayerCalendar => 'Prayer & Location';

  @override
  String get settingsTilePrayerCalendarSubtitle =>
      'Location and calculation methods';

  @override
  String get settingsTileRemindersAlarms => 'Reminders & Alarms';

  @override
  String get settingsTileRemindersAlarmsSubtitle =>
      'Sounds, snooze & alarm behavior';

  @override
  String get settingsTileDevicePermissions => 'Device Permissions';

  @override
  String settingsTileDevicePermissionsSubtitleDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString of $totalString completed';
  }

  @override
  String get settingsTileDataBackupSync => 'Data, Backup & Sync';

  @override
  String settingsTileDataBackupSyncSubtitleSynced(String time) {
    return 'Last sync: Today $time';
  }

  @override
  String get settingsTilePrivacySecurity => 'Privacy & Security';

  @override
  String get settingsTilePrivacySecuritySubtitle =>
      'Sharing, app lock & personal data';

  @override
  String get appGuideFeatureCategoryHomeTitle => 'Today & Daily Progress';

  @override
  String get appGuideFeatureCategoryHomeDesc =>
      'Learn about today\'s dashboard, daily progress, and Next Best Action.';

  @override
  String get appGuideFeatureCategoryPrayerTitle => 'Prayer';

  @override
  String get appGuideFeatureCategoryPrayerDesc =>
      'Learn about prayer tracking, kaza, times, and statistics.';

  @override
  String get appGuideFeatureCategoryAmalTitle => 'Amal';

  @override
  String get appGuideFeatureCategoryAmalDesc =>
      'Track daily amals, categories, and progress.';

  @override
  String get appGuideFeatureCategoryStatsTitle => 'Statistics';

  @override
  String get appGuideFeatureCategoryStatsDesc =>
      'View daily, weekly, and monthly reports and calendar history.';

  @override
  String get appGuideFeatureCategoryRemindersTitle => 'Reminders & Alarms';

  @override
  String get appGuideFeatureCategoryRemindersDesc =>
      'Learn to create reminders, use strong alarms, and device settings.';

  @override
  String get appGuideFeatureCategorySettingsTitle => 'Backup & Sync';

  @override
  String get appGuideFeatureCategorySettingsDesc =>
      'Learn about cloud sync, backup, restore, and data management.';

  @override
  String get appGuideFeatureDetailDesc =>
      'Through this feature, you can track your daily amal more easily.';

  @override
  String get appGuideFeatureDetailCap1 =>
      'Use the main dashboard of the feature';

  @override
  String get appGuideFeatureDetailCap2 => 'Add new entries';

  @override
  String get appGuideFeatureDetailCap3 => 'View previous records';

  @override
  String get appGuideFeatureDetailCap4 => 'Progress tracking and reports';

  @override
  String get appGuideFeatureDetailNav1 => 'Bottom Menu';

  @override
  String get appGuideFeatureDetailNav3 => 'Dashboard';

  @override
  String get appGuideFeatureDetailStep1 => 'Open Page';

  @override
  String get appGuideFeatureDetailStep2 => 'Select Option';

  @override
  String get appGuideFeatureDetailStep3 => 'Provide Info';

  @override
  String get appGuideFeatureDetailStep4 => 'Save It';

  @override
  String get appGuideFeatureDetailFaqQ1 => 'Why is data not saving?';

  @override
  String get appGuideFeatureDetailFaqA1 =>
      'Please check your internet connection or restart the app.';

  @override
  String get appGuideFeatureDetailFaqQ2 => 'How to change wrong info?';

  @override
  String get appGuideFeatureDetailFaqA2 =>
      'Tap on the record and use the edit option to change it.';

  @override
  String get appGuideTutorialHomeTitle => 'App Overview & Usage';

  @override
  String get appGuideTutorialPrayerTitle => 'Prayer Tracking & Kaza Record';

  @override
  String get appGuideTutorialAmalTitle => 'Daily Amal Setup';

  @override
  String get appGuideTutorialRemindersTitle => 'Reminders & Alarm Setup';

  @override
  String get appGuideTutorialStatsTitle => 'Statistics & Reports';

  @override
  String get appGuideTutorialSettingsTitle => 'How to Backup & Sync';

  @override
  String get appGuideLearnAppUsage => 'Learn to Use the App';

  @override
  String get appGuideLearnAppUsageDesc =>
      'Easily learn how every feature of the app works and where to find them.';

  @override
  String appGuideProgressText(int viewed, int total) {
    final intl.NumberFormat viewedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String viewedString = viewedNumberFormat.format(viewed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$viewedString out of $totalString guides viewed';
  }

  @override
  String get appGuideSearchHint => 'Which feature do you want to learn about?';

  @override
  String get appGuideFilter => 'Filter';

  @override
  String get appGuideDetails => 'Details';

  @override
  String get appGuideTabFeatureGuide => 'Feature Guide';

  @override
  String get appGuideTabTutorials => 'Tutorials';

  @override
  String get appGuideFilterAll => 'All';

  @override
  String get appGuideFilterStart => 'Start Here';

  @override
  String get appGuideFilterPrayer => 'Prayer';

  @override
  String get appGuideFilterAmal => 'Amal';

  @override
  String get appGuideFilterReminders => 'Reminders';

  @override
  String get appGuideFilterMore => 'More';

  @override
  String get appGuideBadgeNew => 'NEW';

  @override
  String appGuideDurationStr(String time) {
    return 'Time: $time';
  }

  @override
  String get appGuideViewInApp => 'View in App';

  @override
  String get appGuideComingSoon => 'Coming Soon!';

  @override
  String get appGuideWatchVideo => 'Watch Video';

  @override
  String get appGuideStartingGuide => 'Starting guide...';

  @override
  String get appGuideUnknown => 'Unknown';

  @override
  String get appGuideDetailsNotFound => 'Detailed info not found';

  @override
  String get appGuideViewed => 'Guide Viewed';

  @override
  String get appGuideTabDescription => 'Description';

  @override
  String get appGuideTabWhatToDo => 'What to do';

  @override
  String get appGuideTabIfProblem => 'If there is a problem';

  @override
  String get appGuideWhatYouCanDo => 'Here is what you can do';

  @override
  String get appGuideWhereToFind => 'Where to find it';

  @override
  String get appGuideBriefSteps => 'Brief steps';

  @override
  String get appGuideWatchTutorial => 'Watch Tutorial';

  @override
  String get appGuideWatchTutorialDesc =>
      'Learn this feature through a Walkthrough or video.';

  @override
  String get appGuideFeatureCategoryDuaTitle => 'Dua';

  @override
  String get appGuideFeatureCategoryDuaDesc =>
      'Explore Quranic duas, masnoon duas, and dua collections.';

  @override
  String get appGuideTutorialDuaTitle => 'Dua Tracking Usage';

  @override
  String get appGuideFeatureCategoryKazaTitle => 'Kaza';

  @override
  String get appGuideFeatureCategoryKazaDesc =>
      'Learn about missed prayers management.';

  @override
  String get appGuideTutorialKazaTitle => 'Kaza Management Usage';

  @override
  String get appGuideFeatureCategoryRoutineTitle => 'Routine';

  @override
  String get appGuideFeatureCategoryRoutineDesc =>
      'Learn about smart routines.';

  @override
  String get appGuideTutorialRoutineTitle => 'Routine Setup Usage';

  @override
  String get appGuideFeatureCategoryDhikrTitle => 'Dhikir';

  @override
  String get appGuideFeatureCategoryDhikrDesc => 'Learn about dhikr tracking.';

  @override
  String get appGuideTutorialDhikrTitle => 'Dhikr Usage';

  @override
  String get appGuideFeatureCategoryReadingTitle => 'Reading';

  @override
  String get appGuideFeatureCategoryReadingDesc =>
      'Learn about reading quran and books.';

  @override
  String get appGuideTutorialReadingTitle => 'Reading Usage';

  @override
  String get appGuideFeatureCategoryReflectionTitle => 'Reflection';

  @override
  String get appGuideFeatureCategoryReflectionDesc =>
      'Learn about personal reflection.';

  @override
  String get appGuideTutorialReflectionTitle => 'Reflection Usage';

  @override
  String get appGuideFeatureCategorySharingTitle => 'Friend Sharing';

  @override
  String get appGuideFeatureCategorySharingDesc =>
      'Learn about friend sharing.';

  @override
  String get appGuideTutorialSharingTitle => 'Sharing Usage';

  @override
  String get appGuideDetail_home_desc =>
      'The Home Dashboard gives you an overview of your daily progress, quick tools access, and next best actions.';

  @override
  String get appGuideDetail_home_cap1 => 'View Today\'s Progress';

  @override
  String get appGuideDetail_home_cap2 => 'Check Next Best Action';

  @override
  String get appGuideDetail_home_cap3 => 'Quick Access to Tools';

  @override
  String get appGuideDetail_home_cap4 => 'Daily Inspiration';

  @override
  String get appGuideDetail_home_nav1 => 'App Open';

  @override
  String get appGuideDetail_home_nav2 => 'Home Tab';

  @override
  String get appGuideDetail_home_nav3 => 'Dashboard';

  @override
  String get appGuideDetail_home_step1 => 'Open the app';

  @override
  String get appGuideDetail_home_step2 => 'View the top progress card';

  @override
  String get appGuideDetail_home_step3 => 'Check the next prayer/amal';

  @override
  String get appGuideDetail_home_step4 => 'Complete the suggested action';

  @override
  String get appGuideDetail_home_faqQ1 => 'What is Next Best Action?';

  @override
  String get appGuideDetail_home_faqA1 =>
      'It suggests the most important task you should do right now.';

  @override
  String get appGuideDetail_home_faqQ2 => 'How is progress calculated?';

  @override
  String get appGuideDetail_home_faqA2 =>
      'Based on your completed prayers, amals, and routines for today.';

  @override
  String get appGuideDetail_prayer_desc =>
      'Track your 5 daily prayers, view accurate prayer times, and build a consistent prayer habit.';

  @override
  String get appGuideDetail_prayer_cap1 => 'Log Daily Prayers';

  @override
  String get appGuideDetail_prayer_cap2 => 'View Prayer Times';

  @override
  String get appGuideDetail_prayer_cap3 => 'Track Jamaat vs Alone';

  @override
  String get appGuideDetail_prayer_cap4 => 'Prayer Statistics';

  @override
  String get appGuideDetail_prayer_nav1 => 'Home';

  @override
  String get appGuideDetail_prayer_nav2 => 'Prayer Tab';

  @override
  String get appGuideDetail_prayer_nav3 => 'Tracker';

  @override
  String get appGuideDetail_prayer_step1 => 'Go to Prayer Tab';

  @override
  String get appGuideDetail_prayer_step2 => 'Select the current prayer';

  @override
  String get appGuideDetail_prayer_step3 =>
      'Choose how you prayed (Jamaat/Alone)';

  @override
  String get appGuideDetail_prayer_step4 => 'Save to update your progress';

  @override
  String get appGuideDetail_prayer_faqQ1 => 'How to edit a logged prayer?';

  @override
  String get appGuideDetail_prayer_faqA1 =>
      'Tap on the logged prayer again to change its status.';

  @override
  String get appGuideDetail_prayer_faqQ2 => 'Are the prayer times accurate?';

  @override
  String get appGuideDetail_prayer_faqA2 =>
      'Yes, they are calculated based on your device location.';

  @override
  String get appGuideDetail_kaza_desc =>
      'Manage your missed prayers (Kaza) efficiently and track your journey to complete them.';

  @override
  String get appGuideDetail_kaza_cap1 => 'Log Missed Prayers';

  @override
  String get appGuideDetail_kaza_cap2 => 'Track Kaza Completion';

  @override
  String get appGuideDetail_kaza_cap3 => 'View Remaining Kaza';

  @override
  String get appGuideDetail_kaza_cap4 => 'Kaza History';

  @override
  String get appGuideDetail_kaza_nav1 => 'Prayer Tab';

  @override
  String get appGuideDetail_kaza_nav2 => 'Kaza Section';

  @override
  String get appGuideDetail_kaza_nav3 => 'Manage Kaza';

  @override
  String get appGuideDetail_kaza_step1 => 'Navigate to Kaza section';

  @override
  String get appGuideDetail_kaza_step2 => 'Add total missed prayers';

  @override
  String get appGuideDetail_kaza_step3 => 'Perform a Kaza prayer';

  @override
  String get appGuideDetail_kaza_step4 => 'Log it to decrease the count';

  @override
  String get appGuideDetail_kaza_faqQ1 => 'How do I add old Kaza?';

  @override
  String get appGuideDetail_kaza_faqA1 =>
      'Use the \'Add Kaza\' button to input your estimated missed prayers.';

  @override
  String get appGuideDetail_kaza_faqQ2 =>
      'Can I track Kaza for specific prayers?';

  @override
  String get appGuideDetail_kaza_faqA2 =>
      'Yes, you can manage Kaza for each of the 5 daily prayers separately.';

  @override
  String get appGuideDetail_amal_desc =>
      'Keep track of your daily Islamic habits and tasks with the Amal tracker.';

  @override
  String get appGuideDetail_amal_cap1 => 'Track Daily Habits';

  @override
  String get appGuideDetail_amal_cap2 => 'Custom Amal List';

  @override
  String get appGuideDetail_amal_cap3 => 'Daily Streaks';

  @override
  String get appGuideDetail_amal_cap4 => 'Amal History';

  @override
  String get appGuideDetail_amal_nav1 => 'Home';

  @override
  String get appGuideDetail_amal_nav2 => 'Amal Tab';

  @override
  String get appGuideDetail_amal_nav3 => 'Daily Tasks';

  @override
  String get appGuideDetail_amal_step1 => 'Open the Amal Tab';

  @override
  String get appGuideDetail_amal_step2 => 'View your daily tasks';

  @override
  String get appGuideDetail_amal_step3 => 'Tap to mark a task as done';

  @override
  String get appGuideDetail_amal_step4 => 'Build a daily streak';

  @override
  String get appGuideDetail_amal_faqQ1 => 'Can I add custom Amal?';

  @override
  String get appGuideDetail_amal_faqA1 =>
      'Yes, you can create and add your own custom tasks.';

  @override
  String get appGuideDetail_amal_faqQ2 => 'What happens if I miss a day?';

  @override
  String get appGuideDetail_amal_faqA2 =>
      'Your streak will reset, but your history is safely kept.';

  @override
  String get appGuideDetail_dhikr_desc =>
      'A digital Tasbih counter to help you perform Dhikr and track your daily targets.';

  @override
  String get appGuideDetail_dhikr_cap1 => 'Digital Counter';

  @override
  String get appGuideDetail_dhikr_cap2 => 'Set Daily Targets';

  @override
  String get appGuideDetail_dhikr_cap3 => 'Multiple Dhikr Types';

  @override
  String get appGuideDetail_dhikr_cap4 => 'Vibration Feedback';

  @override
  String get appGuideDetail_dhikr_nav1 => 'Tools';

  @override
  String get appGuideDetail_dhikr_nav2 => 'Dhikr';

  @override
  String get appGuideDetail_dhikr_nav3 => 'Tasbih';

  @override
  String get appGuideDetail_dhikr_step1 => 'Select a Dhikr from the list';

  @override
  String get appGuideDetail_dhikr_step2 => 'Set a target count';

  @override
  String get appGuideDetail_dhikr_step3 => 'Tap the screen to count';

  @override
  String get appGuideDetail_dhikr_step4 => 'Complete the target';

  @override
  String get appGuideDetail_dhikr_faqQ1 => 'How do I reset the counter?';

  @override
  String get appGuideDetail_dhikr_faqA1 =>
      'Tap the reset icon located near the counter.';

  @override
  String get appGuideDetail_dhikr_faqQ2 => 'Does it work with screen off?';

  @override
  String get appGuideDetail_dhikr_faqA2 =>
      'Yes, you can use the volume buttons to count without looking.';

  @override
  String get appGuideDetail_reading_desc =>
      'Read the Quran and Islamic books with tracking for your daily reading goals.';

  @override
  String get appGuideDetail_reading_cap1 => 'Quran Reading';

  @override
  String get appGuideDetail_reading_cap2 => 'Bookmark Pages';

  @override
  String get appGuideDetail_reading_cap3 => 'Track Reading Time';

  @override
  String get appGuideDetail_reading_cap4 => 'Set Reading Goals';

  @override
  String get appGuideDetail_reading_nav1 => 'Home';

  @override
  String get appGuideDetail_reading_nav2 => 'Reading';

  @override
  String get appGuideDetail_reading_nav3 => 'Library';

  @override
  String get appGuideDetail_reading_step1 => 'Open the Reading section';

  @override
  String get appGuideDetail_reading_step2 => 'Select a Surah or Book';

  @override
  String get appGuideDetail_reading_step3 => 'Read and add bookmarks';

  @override
  String get appGuideDetail_reading_step4 => 'Log your daily reading';

  @override
  String get appGuideDetail_reading_faqQ1 => 'Can I save my reading position?';

  @override
  String get appGuideDetail_reading_faqA1 =>
      'Yes, the app automatically saves your last read position.';

  @override
  String get appGuideDetail_reading_faqQ2 =>
      'Are there translations available?';

  @override
  String get appGuideDetail_reading_faqA2 =>
      'Yes, multiple translations are available in the settings.';

  @override
  String get appGuideDetail_reminders_desc =>
      'Set custom reminders and strong alarms for prayers and daily Islamic habits.';

  @override
  String get appGuideDetail_reminders_cap1 => 'Prayer Alarms';

  @override
  String get appGuideDetail_reminders_cap2 => 'Custom Reminders';

  @override
  String get appGuideDetail_reminders_cap3 => 'Strong Alarm Mode';

  @override
  String get appGuideDetail_reminders_cap4 => 'Snooze Options';

  @override
  String get appGuideDetail_reminders_nav1 => 'Settings';

  @override
  String get appGuideDetail_reminders_nav2 => 'Reminders';

  @override
  String get appGuideDetail_reminders_nav3 => 'Manage Alarms';

  @override
  String get appGuideDetail_reminders_step1 => 'Go to Reminders';

  @override
  String get appGuideDetail_reminders_step2 => 'Tap Add Reminder';

  @override
  String get appGuideDetail_reminders_step3 => 'Set time and frequency';

  @override
  String get appGuideDetail_reminders_step4 => 'Save the alarm';

  @override
  String get appGuideDetail_reminders_faqQ1 => 'Why didn\'t my alarm ring?';

  @override
  String get appGuideDetail_reminders_faqA1 =>
      'Please ensure the app has notification and alarm permissions.';

  @override
  String get appGuideDetail_reminders_faqQ2 => 'What is Strong Alarm?';

  @override
  String get appGuideDetail_reminders_faqA2 =>
      'It requires you to solve a task or confirm to turn it off.';

  @override
  String get appGuideDetail_routine_desc =>
      'Create smart routines to group multiple tasks and amals for specific times of the day.';

  @override
  String get appGuideDetail_routine_cap1 => 'Morning/Evening Routines';

  @override
  String get appGuideDetail_routine_cap2 => 'Grouped Tasks';

  @override
  String get appGuideDetail_routine_cap3 => 'Routine Reminders';

  @override
  String get appGuideDetail_routine_cap4 => 'Progress Tracking';

  @override
  String get appGuideDetail_routine_nav1 => 'Amal Tab';

  @override
  String get appGuideDetail_routine_nav2 => 'Routines';

  @override
  String get appGuideDetail_routine_nav3 => 'My Routines';

  @override
  String get appGuideDetail_routine_step1 => 'Create a new Routine';

  @override
  String get appGuideDetail_routine_step2 => 'Add tasks to the routine';

  @override
  String get appGuideDetail_routine_step3 => 'Set a specific time';

  @override
  String get appGuideDetail_routine_step4 => 'Complete tasks together';

  @override
  String get appGuideDetail_routine_faqQ1 => 'Can I share my routine?';

  @override
  String get appGuideDetail_routine_faqA1 =>
      'Currently, routines are private to your device.';

  @override
  String get appGuideDetail_routine_faqQ2 => 'How is routine progress tracked?';

  @override
  String get appGuideDetail_routine_faqA2 =>
      'It completes when all tasks inside it are checked.';

  @override
  String get appGuideDetail_dua_desc =>
      'Access a vast collection of Quranic and Masnoon Duas for every occasion.';

  @override
  String get appGuideDetail_dua_cap1 => 'Categorized Duas';

  @override
  String get appGuideDetail_dua_cap2 => 'Arabic, Translation & Transliteration';

  @override
  String get appGuideDetail_dua_cap3 => 'Favorite Duas';

  @override
  String get appGuideDetail_dua_cap4 => 'Search Functionality';

  @override
  String get appGuideDetail_dua_nav1 => 'Tools';

  @override
  String get appGuideDetail_dua_nav2 => 'Dua';

  @override
  String get appGuideDetail_dua_nav3 => 'Collection';

  @override
  String get appGuideDetail_dua_step1 => 'Open Dua section';

  @override
  String get appGuideDetail_dua_step2 => 'Browse by category';

  @override
  String get appGuideDetail_dua_step3 => 'Read the Dua';

  @override
  String get appGuideDetail_dua_step4 => 'Tap heart to favorite';

  @override
  String get appGuideDetail_dua_faqQ1 => 'Are audio recitations available?';

  @override
  String get appGuideDetail_dua_faqA1 =>
      'Yes, many Duas have audio recitations you can play.';

  @override
  String get appGuideDetail_dua_faqQ2 => 'Can I copy the text?';

  @override
  String get appGuideDetail_dua_faqA2 =>
      'Yes, long press on the Dua to copy its text.';

  @override
  String get appGuideDetail_stats_desc =>
      'Visualize your religious progress over time with detailed charts and statistics.';

  @override
  String get appGuideDetail_stats_cap1 => 'Weekly/Monthly Charts';

  @override
  String get appGuideDetail_stats_cap2 => 'Prayer Consistency';

  @override
  String get appGuideDetail_stats_cap3 => 'Amal Completion Rate';

  @override
  String get appGuideDetail_stats_cap4 => 'Export Data';

  @override
  String get appGuideDetail_stats_nav1 => 'Home';

  @override
  String get appGuideDetail_stats_nav2 => 'Stats';

  @override
  String get appGuideDetail_stats_nav3 => 'Reports';

  @override
  String get appGuideDetail_stats_step1 => 'Navigate to Stats tab';

  @override
  String get appGuideDetail_stats_step2 => 'Select time period';

  @override
  String get appGuideDetail_stats_step3 => 'View your progress charts';

  @override
  String get appGuideDetail_stats_step4 => 'Analyze your habits';

  @override
  String get appGuideDetail_stats_faqQ1 => 'How far back can I see my stats?';

  @override
  String get appGuideDetail_stats_faqA1 =>
      'You can view your data since the day you started using the app.';

  @override
  String get appGuideDetail_stats_faqQ2 => 'Can I export my report?';

  @override
  String get appGuideDetail_stats_faqA2 =>
      'Yes, you can export your monthly summary from the settings.';

  @override
  String get appGuideDetail_reflection_desc =>
      'A personal journal to write down your thoughts, gratitude, and daily Islamic reflections.';

  @override
  String get appGuideDetail_reflection_cap1 => 'Daily Journaling';

  @override
  String get appGuideDetail_reflection_cap2 => 'Gratitude Prompts';

  @override
  String get appGuideDetail_reflection_cap3 => 'Private & Secure';

  @override
  String get appGuideDetail_reflection_cap4 => 'Reflection History';

  @override
  String get appGuideDetail_reflection_nav1 => 'Tools';

  @override
  String get appGuideDetail_reflection_nav2 => 'Reflection';

  @override
  String get appGuideDetail_reflection_nav3 => 'Journal';

  @override
  String get appGuideDetail_reflection_step1 => 'Open Reflection';

  @override
  String get appGuideDetail_reflection_step2 => 'Tap \'New Entry\'';

  @override
  String get appGuideDetail_reflection_step3 => 'Write your thoughts';

  @override
  String get appGuideDetail_reflection_step4 => 'Save your reflection';

  @override
  String get appGuideDetail_reflection_faqQ1 => 'Is my journal private?';

  @override
  String get appGuideDetail_reflection_faqA1 =>
      'Yes, your reflections are stored securely on your device.';

  @override
  String get appGuideDetail_reflection_faqQ2 =>
      'Can I lock the reflection section?';

  @override
  String get appGuideDetail_reflection_faqA2 =>
      'You can enable app-lock from the security settings.';

  @override
  String get appGuideDetail_sharing_desc =>
      'Connect with friends to share your progress and motivate each other.';

  @override
  String get appGuideDetail_sharing_cap1 => 'Add Friends';

  @override
  String get appGuideDetail_sharing_cap2 => 'Share Milestones';

  @override
  String get appGuideDetail_sharing_cap3 => 'Motivation Board';

  @override
  String get appGuideDetail_sharing_cap4 => 'Privacy Controls';

  @override
  String get appGuideDetail_sharing_nav1 => 'Profile';

  @override
  String get appGuideDetail_sharing_nav2 => 'Friends';

  @override
  String get appGuideDetail_sharing_nav3 => 'Community';

  @override
  String get appGuideDetail_sharing_step1 => 'Go to Friends section';

  @override
  String get appGuideDetail_sharing_step2 => 'Send a friend request';

  @override
  String get appGuideDetail_sharing_step3 => 'Share your daily progress';

  @override
  String get appGuideDetail_sharing_step4 => 'Motivate your friends';

  @override
  String get appGuideDetail_sharing_faqQ1 => 'What data is shared?';

  @override
  String get appGuideDetail_sharing_faqA1 =>
      'Only the milestones you explicitly choose to share.';

  @override
  String get appGuideDetail_sharing_faqQ2 => 'Can I remove a friend?';

  @override
  String get appGuideDetail_sharing_faqA2 =>
      'Yes, you can manage your friends list at any time.';

  @override
  String get appGuideNew => 'NEW';

  @override
  String get locationMethodTitle => 'How do you want to set your location?';

  @override
  String get locationMethodGps => 'Detect via GPS (Auto)';

  @override
  String get locationMethodGpsSubtitle =>
      'Automatically find your current city';

  @override
  String get locationMethodManual => 'Select Manually';

  @override
  String get locationMethodManualSubtitle => 'Choose your district from a list';

  @override
  String get locationSettingsUpdateBtn => 'Update Location';

  @override
  String get showcaseKazaLifetimeEditTitle => 'Edit Lifetime Balance';

  @override
  String get showcaseKazaLifetimeEditDesc =>
      'Manually update your total pending kazas if you calculated them externally.';

  @override
  String get showcaseKazaLifetimeStatsTitle => 'Lifetime Statistics';

  @override
  String get showcaseKazaLifetimeStatsDesc =>
      'Track your overall pending kazas and see how many you\'ve completed this month.';

  @override
  String get showcaseKazaLifetimeListTitle => 'Prayer-by-Prayer Tracker';

  @override
  String get showcaseKazaLifetimeListDesc =>
      'View and manage pending kazas for each specific prayer.';

  @override
  String get showcaseKazaMonthlySummaryTitle => 'Monthly Summary';

  @override
  String get showcaseKazaMonthlySummaryDesc =>
      'Get a quick overview of your kaza performance for the selected month.';

  @override
  String get showcaseKazaMonthlyProgressTitle => 'Monthly Progress';

  @override
  String get showcaseKazaMonthlyProgressDesc =>
      'See how many new kazas you missed versus how many older ones you made up.';

  @override
  String get showcaseKazaMonthlyBreakdownTitle => 'Progress Breakdown';

  @override
  String get showcaseKazaMonthlyBreakdownDesc =>
      'A detailed breakdown of all the kazas completed during this month.';

  @override
  String get showcaseKazaMonthlyInsightsTitle => 'Monthly Insights';

  @override
  String get showcaseKazaMonthlyInsightsDesc =>
      'Helpful tips and insights based on your kaza tracking habits.';

  @override
  String get showcaseKazaRecentTabTitle => 'Recent Kazas';

  @override
  String get showcaseKazaRecentTabDesc =>
      'View and manage kazas from the current and previous months.';

  @override
  String get showcaseKazaDayDetailsTitle => 'Day Details';

  @override
  String get showcaseKazaDayDetailsDesc =>
      'View exactly which prayers were missed on this specific day.';

  @override
  String get showcaseReflectionDateSwitcherTitle => 'Select Date';

  @override
  String get showcaseReflectionDateSwitcherDesc =>
      'Switch between today and the previous 6 days to view or edit reflections.';

  @override
  String get showcaseReflectionDailyTabTitle => 'Daily Muhasabah';

  @override
  String get showcaseReflectionDailyTabDesc =>
      'Take account of your day at its end. There is one muhasabah a day; saving again updates it.';

  @override
  String get showcaseReflectionMoodTitle => 'Today\'s mood';

  @override
  String get showcaseReflectionMoodDesc =>
      'Tap a chip for how your heart is today.';

  @override
  String get showcaseReflectionShortNoteTitle => 'Short Note';

  @override
  String get showcaseReflectionShortNoteDesc =>
      'Write down anything special about today if you like. It\'s optional.';

  @override
  String get showcaseReflectionIntentionTitle => 'Tomorrow\'s intention';

  @override
  String get showcaseReflectionIntentionDesc =>
      'Pick an intention for tomorrow from the chips or write your own.';

  @override
  String get showcaseReflectionDeeperTitle => 'Deeper Reflection';

  @override
  String get showcaseReflectionDeeperDesc =>
      'Review your gratitude, mistakes, and good deeds in detail.';

  @override
  String get showcaseReflectionSelfTabTitle => 'Self-Correction';

  @override
  String get showcaseReflectionSelfTabDesc =>
      'Write down a mistake and decide how you\'ll correct it. Add as many as you need in a day.';

  @override
  String get showcaseReflectionMistakesTitle => 'Mistake and correction';

  @override
  String get showcaseReflectionMistakesDesc =>
      'Pick the mistake and the correction from the chips or write your own, then save privately.';

  @override
  String get showcaseReflectionOngoingTitle => 'Pending corrections';

  @override
  String get showcaseReflectionOngoingDesc =>
      'Corrections still to do. Tap \"Done\" when you\'ve finished one.';

  @override
  String get showcaseReflectionHistoryTitle => 'Recent History';

  @override
  String get showcaseReflectionHistoryDesc =>
      'Your earlier entries. Tap one to see it, edit it or delete it.';

  @override
  String get showcaseRoutineSummaryTitle => 'Today\'s Routine';

  @override
  String get showcaseRoutineSummaryDesc =>
      'Track your overall daily routine progress or view empty state status here.';

  @override
  String get showcaseRoutineSlotSelectorTitle => 'Slot Filter';

  @override
  String get showcaseRoutineSlotSelectorDesc =>
      'Jump between your routine times, from Tahajjud, After Fajr and Duha to Before sleep.';

  @override
  String get showcaseRoutineSlotHeaderTitle => 'Time-based Slots';

  @override
  String get showcaseRoutineSlotHeaderDesc =>
      'Your routine follows the prayer times and parts of the day (like After Fajr, Duha, Before sleep), so each task comes up at its time.';

  @override
  String get showcaseRoutineTaskListTitle => 'Routine Tasks';

  @override
  String get showcaseRoutineTaskListDesc =>
      'This is your all-in-one control center. Direct actions are supported for all items: mark Amals as Done, increment Dhikr counters with one tap, update Reading progress, and tap Duas to read them instantly! You can also drag the handle on the right to reorder.';

  @override
  String get routineShowcaseAmalTitle => 'Mark Amal Done';

  @override
  String get routineShowcaseAmalDesc =>
      'Tick an amal done right from the routine, no need to open the Amal page.';

  @override
  String get routineShowcaseDhikrTitle => 'Log Dhikr Counter';

  @override
  String get routineShowcaseDhikrDesc =>
      'Tap \"+\" to count this time\'s dhikr right from the routine; the count shows on the Dhikr page too.';

  @override
  String get routineShowcaseReadingTitle => 'Update Reading';

  @override
  String get routineShowcaseReadingDesc =>
      'Tap the update button to note how many pages or minutes you read today.';

  @override
  String get routineShowcaseDuaTitle => 'Read Duas Directly';

  @override
  String get routineShowcaseDuaDesc =>
      'Simply tap on any Dua card to open and read the full Arabic, meaning, and translation immediately!';

  @override
  String get showcaseRoutineAddTaskTitle => 'Add Task';

  @override
  String get showcaseRoutineAddTaskDesc =>
      'Assign your existing amals, dhikrs, or custom habits into this specific time slot.';

  @override
  String get showcaseSharingHeaderTitle => 'Trusted Circle';

  @override
  String get showcaseSharingHeaderDesc =>
      'Welcome to mutual accountability. Share your progress summary with people you trust while keeping personal logs completely private.';

  @override
  String get showcaseSharingSummaryTitle => 'Sharing Status';

  @override
  String get showcaseSharingSummaryDesc =>
      'View your current connection status and sharing mode summary here.';

  @override
  String get showcaseSharingConnectedTitle => 'Connected Friends';

  @override
  String get showcaseSharingConnectedDesc =>
      'View the list of all accepted friends currently connected to your mutual accountability circle.';

  @override
  String get showcaseSharingPendingTitle => 'Pending Connections';

  @override
  String get showcaseSharingPendingDesc =>
      'Manage incoming friend requests or check the status of invitations you have sent.';

  @override
  String get showcaseSharingAddTitle => 'Add Friend';

  @override
  String get showcaseSharingAddDesc =>
      'Switch to this tab to search for friends by their email address and invite them to your trusted circle.';

  @override
  String get showcaseSharingDisconnectTitle => 'Disconnect Anytime';

  @override
  String get showcaseSharingDisconnectDesc =>
      'Use the menu next to your friend\'s name to stop sharing or remove the connection at any time.';

  @override
  String get showcaseAppGuideFeatureTabTitle => 'Feature Guides Tab';

  @override
  String get showcaseAppGuideFeatureTabDesc =>
      'Explore comprehensive guides and descriptions for every feature available in the Islamic Amal Tracker app.';

  @override
  String get showcaseAppGuideTutorialsTabTitle => 'Tutorials Tab';

  @override
  String get showcaseAppGuideTutorialsTabDesc =>
      'Switch to this tab to watch interactive walkthroughs and video demonstrations of app functionalities.';

  @override
  String get showcaseAppGuideSearchTitle => 'Search Feature Guides';

  @override
  String get showcaseAppGuideSearchDesc =>
      'Type keywords here to quickly find guides for specific tools like Prayer, Kaza, or Dhikr.';

  @override
  String get showcaseAppGuideProgressTitle => 'Viewed Features Progress';

  @override
  String get showcaseAppGuideProgressDesc =>
      'Track how many feature guides you have read and completed to master all app features.';

  @override
  String get showcaseAppGuideReplayTitle => 'Replay Interactive Tour';

  @override
  String get showcaseAppGuideReplayDesc =>
      'Click \'View In App\' on any feature tutorial to launch its on-screen interactive walkthrough directly on that screen.';

  @override
  String get showcaseAppGuideVideoTitle => 'Video Tutorials Section';

  @override
  String get showcaseAppGuideVideoDesc =>
      'Watch step-by-step video demonstrations to understand best practices and advanced features.';

  @override
  String get showcaseDuaBookHeaderTitle => 'Book Information';

  @override
  String get showcaseDuaBookHeaderDesc =>
      'View the book title, summary description, and the total count of duas available in this collection.';

  @override
  String get showcaseDuaBookProgressTitle => 'Favorite Duas Progress';

  @override
  String get showcaseDuaBookProgressDesc =>
      'Keep track of how many duas from this specific book you have bookmarked or saved to your favorites.';

  @override
  String get showcaseDuaBookSearchTitle => 'Search Within Book';

  @override
  String get showcaseDuaBookSearchDesc =>
      'Easily search for specific duas in this book using keywords in Bangla, English, or Arabic.';

  @override
  String get showcaseDuaBookSearchScopeTitle => 'Search Scope Selection';

  @override
  String get showcaseDuaBookSearchScopeDesc =>
      'Filter your search specifically by title, Arabic text, translation, or transliteration for exact results.';

  @override
  String get showcaseDuaBookSurahFilterTitle => 'Surah & Ayah Filter';

  @override
  String get showcaseDuaBookSurahFilterDesc =>
      'For Quranic duas, filter directly by selecting a specific Surah or ayah range.';

  @override
  String get showcaseDuaBookCategoryFilterTitle => 'Category Filter';

  @override
  String get showcaseDuaBookCategoryFilterDesc =>
      'Narrow down the list by choosing specific sub-categories or themes.';

  @override
  String get showcaseDuaBookExpandableTitle => 'Expandable Chapters';

  @override
  String get showcaseDuaBookExpandableDesc =>
      'Duas are organized into chapters. Tap any chapter header to expand or collapse its list of duas.';

  @override
  String get showcaseDuaBookItemTitle => 'Dua Selection';

  @override
  String get showcaseDuaBookItemDesc =>
      'Tap on any dua card to open the full detailed view with Arabic, pronunciation, meaning, and audio.';

  @override
  String get homeNotificationPermissionTitle => 'Reminder Permission Off';

  @override
  String get homeNotificationPermissionDesc =>
      'Enable permission to receive prayer and amal updates.';

  @override
  String get homeNotificationPermissionEnable => 'Enable';

  @override
  String get homeTutorialTitle => 'App Tutorial';

  @override
  String get homeTutorialDesc => 'Learn how to use the app.';

  @override
  String get homeTutorialWatch => 'Watch';

  @override
  String get kazaEditLifetimeBacklogTitle => 'Edit Initial Balance';

  @override
  String get kazaEditLifetimeBacklogDesc =>
      'Set the total number of missed prayers you had before starting to use this app.';

  @override
  String get commonSomethingWentWrong =>
      'Something went wrong. Please try again.';

  @override
  String get locationGpsFetchFailedManualFallback =>
      'Could not get your GPS location. Please try again or select your location manually.';

  @override
  String get alarmWakeUpDuaTitle => 'Dua Upon Waking Up';

  @override
  String get reminderMissionDhikrTextLabel => 'Dhikr Text';

  @override
  String get reminderMissionTapCountLabel => 'Tap Count';

  @override
  String get reminderTestAlarmScreenUi => 'Test Alarm Screen UI';

  @override
  String get reminderScheduleLabel => 'Schedule';

  @override
  String get reminderTimeLabel => 'Time';

  @override
  String husnaMissionProgress(String current, String total) {
    return 'Asmaul Husna Mission ($current/$total)';
  }

  @override
  String get husnaMissionPrompt =>
      'Select the correct meaning of this Name to dismiss the alarm:';

  @override
  String get typingMissionInputHint => 'Type here...';

  @override
  String get typingMissionIncorrectHint =>
      'Incorrect — delete the mistake and try again';

  @override
  String reminderDefaultDelivery(String delivery) {
    return 'Default: $delivery';
  }

  @override
  String reminderActiveCount(String count) {
    return '$count active';
  }

  @override
  String reminderWeeklyOnDay(String day) {
    return 'Weekly on $day';
  }

  @override
  String statsViewingPartnerNamed(String name) {
    return 'Viewing: $name';
  }

  @override
  String statsJamaatVersusAlone(String jamaat, String alone) {
    return '$jamaat vs $alone';
  }

  @override
  String routineAddToSlot(String slot) {
    return 'Add to $slot';
  }

  @override
  String get routineSelectItemToAdd =>
      'Select an item to add to this routine slot';

  @override
  String get routineAllCaughtUp => 'All caught up!';

  @override
  String get routineAllItemsAlreadyInSlot =>
      'All your items are already in this slot.';

  @override
  String routineSessionProgress(String progress) {
    return 'Session: $progress';
  }

  @override
  String routineOverallProgress(String progress) {
    return 'Overall: $progress';
  }

  @override
  String get arabicScriptUthmani => 'Uthmani Script';

  @override
  String get arabicScriptIndoPak => 'Indo-Pak Script';

  @override
  String get arabicFontNooreHuda => 'Noore Huda';

  @override
  String get arabicFontNotoNaskh => 'Noto Naskh';

  @override
  String get arabicFontAmiriQuran => 'Amiri Quran';

  @override
  String get arabicFontScheherazade => 'Scheherazade';

  @override
  String get replayOnboardingTitle => 'Replay App Introduction';

  @override
  String get replayOnboardingDesc => 'View the introductory app setup again.';

  @override
  String get replayOnboardingConfirmTitle => 'Watch app introduction again?';

  @override
  String get replayOnboardingConfirmBody =>
      'This will not delete your tracking data, settings, or account.\nIt will only replay the introductory onboarding.';

  @override
  String get replayOnboardingConfirmAction => 'Replay';

  @override
  String get replayOnboardingError =>
      'Could not restart onboarding. Please try again.';

  @override
  String get onboardingExitConfirmTitle => 'Exit introduction?';

  @override
  String get onboardingExitConfirmBody =>
      'This will return you to the main app.';

  @override
  String get onboardingExitConfirmAction => 'Exit';

  @override
  String get onboardingExitConfirmCancel => 'Continue';

  @override
  String get splashAppTitle => 'Islamic Amal Tracker';

  @override
  String get splashTagline => 'Elevate your daily worship';

  @override
  String get splashCreateAccount => 'Create Account';

  @override
  String get splashAlreadyHaveAccount => 'Already have an account?';

  @override
  String get splashSignIn => 'Sign In';

  @override
  String get splashContinueOfflinePrompt => 'Continue in offline mode';

  @override
  String get splashStartOffline => 'Start Offline';

  @override
  String get reliabilityPromptTitle => 'Keep prayer times on time';

  @override
  String get reliabilityPromptBody =>
      'To save battery, your phone can delay the widget and prayer reminders while the app is closed. Turn these on once and everything stays on time.';

  @override
  String get reliabilityPromptExactTitle => 'Alarms & reminders';

  @override
  String get reliabilityPromptExactDesc =>
      'The widget changes the moment a prayer time starts.';

  @override
  String get reliabilityPromptBatteryTitle => 'No battery restriction';

  @override
  String get reliabilityPromptBatteryDesc =>
      'Keeps the phone from pausing the app in the background.';

  @override
  String get reliabilityPromptFullScreenTitle => 'Full-screen reminders';

  @override
  String get reliabilityPromptFullScreenDesc =>
      'Lets prayer reminders show over the lock screen.';

  @override
  String get reliabilityPromptAutoStartTitle => 'Auto-start';

  @override
  String reliabilityPromptAutoStartDesc(String brand) {
    return 'On $brand phones, also allow Auto-start / background activity for this app.';
  }

  @override
  String get reliabilityPromptEnable => 'Turn on';

  @override
  String get reliabilityPromptAllow => 'Allow';

  @override
  String get reliabilityPromptOpen => 'Open';

  @override
  String get reliabilityPromptDoneIt => 'Done';

  @override
  String get reliabilityPromptAllSet => 'All set';

  @override
  String get reliabilityPromptClose => 'Close';

  @override
  String get reliabilityPromptLater => 'Later';

  @override
  String get reliabilityPromptNeverAgain => 'Don\'t show again';

  @override
  String get widgetReliabilityStatusTitle => 'On-time updates';

  @override
  String get widgetReliabilityStatusOk =>
      'Set up — the widget updates on time.';

  @override
  String get widgetReliabilityStatusFix =>
      'Needs setup — tap to fix late updates.';

  @override
  String get dhikrIntervalSettingsTitle => 'Durood & Istighfar';

  @override
  String get dhikrIntervalSettingsSubtitle =>
      'Reminders every so often from Fajr until bedtime';

  @override
  String get dhikrIntervalKindDurood => 'Durood';

  @override
  String get dhikrIntervalKindIstighfar => 'Istighfar';

  @override
  String get dhikrIntervalStatusOff => 'Off';

  @override
  String dhikrIntervalStatusOn(String interval, String time) {
    return 'Every $interval, until $time';
  }

  @override
  String get dhikrIntervalEvery => 'Remind every';

  @override
  String get dhikrIntervalCustom => 'Custom';

  @override
  String get dhikrIntervalCustomTitle => 'Every how many minutes? (15–240)';

  @override
  String get dhikrIntervalCustomInvalid => 'Enter a number from 15 to 240';

  @override
  String get dhikrIntervalSave => 'Save';

  @override
  String get dhikrIntervalCancel => 'Cancel';

  @override
  String get dhikrIntervalUntil => 'Until (bedtime)';

  @override
  String get dhikrIntervalStartsAfterFajr =>
      'Starts after Fajr begins. Nothing rings within 10 minutes of a prayer\'s start.';

  @override
  String get dhikrIntervalNoLocation =>
      'No location is set, so Fajr is taken as 5:00 AM.';

  @override
  String get dhikrIntervalSound => 'Sound';

  @override
  String get dhikrIntervalSoundAudio => 'With sound';

  @override
  String get dhikrIntervalSoundSilent => 'Silent';

  @override
  String get dhikrIntervalQuietSlots => 'Times you don\'t want reminders';

  @override
  String get dhikrIntervalQuietSlotsHint => 'Up to 3, e.g. work or a nap.';

  @override
  String get dhikrIntervalAddQuietSlot => 'Add a time';

  @override
  String dhikrIntervalQuietSlotRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get dhikrIntervalQuietSlotStart => 'From';

  @override
  String get dhikrIntervalQuietSlotEnd => 'To';

  @override
  String get dhikrIntervalCountPerTap => 'Count added by \"Recited\"';

  @override
  String dhikrIntervalNext(String time) {
    return 'Next reminder: $time';
  }

  @override
  String dhikrIntervalNextTomorrow(String time) {
    return 'Next reminder: tomorrow $time';
  }

  @override
  String dhikrIntervalPausedToday(String names) {
    return '$names: off for today (\"Not today\" was tapped).';
  }

  @override
  String get dhikrIntervalResumeToday => 'Turn on again today';

  @override
  String get dhikrIntervalPreview => 'Try it';

  @override
  String get dhikrIntervalPreviewFailed =>
      'Couldn\'t show it. Check notification permission.';

  @override
  String get dhikrIntervalNotifDuroodTitle => 'Durood';

  @override
  String get dhikrIntervalNotifDuroodBody =>
      'Send durood upon the Prophet ﷺ: Allahumma salli \'ala Muhammad';

  @override
  String get dhikrIntervalNotifIstighfarTitle => 'Istighfar';

  @override
  String get dhikrIntervalNotifIstighfarBody =>
      'Astaghfirullah. Take a moment to seek forgiveness.';

  @override
  String get dhikrIntervalNotifBothTitle => 'Durood & Istighfar';

  @override
  String get dhikrIntervalNotifBothBody => 'Time for durood and istighfar';

  @override
  String dhikrIntervalNotifDuroodDone(String count) {
    return 'Durood recited (+$count)';
  }

  @override
  String dhikrIntervalNotifIstighfarDone(String count) {
    return 'Istighfar recited (+$count)';
  }

  @override
  String get dhikrIntervalNotifNotToday => 'Not today';

  @override
  String dhikrIntervalDayPlan(String reminders, String count, String total) {
    return '$reminders reminders a day × $count = $total';
  }

  @override
  String dhikrIntervalTodayTarget(String target) {
    return 'today: $target';
  }

  @override
  String dhikrReminderCountNote(String done, String target) {
    return 'From reminders: $done/$target';
  }

  @override
  String dhikrIntervalNotifRecitedShort(String count) {
    return 'Recited (+$count)';
  }

  @override
  String get dhikrIntervalNotifDuroodShort => 'Durood ✓';

  @override
  String get dhikrIntervalNotifIstighfarShort => 'Istighfar ✓';

  @override
  String dhikrIntervalNotifDuroodAdded(String count) {
    return 'Added $count durood';
  }

  @override
  String dhikrIntervalNotifIstighfarAdded(String count) {
    return 'Added $count istighfar';
  }

  @override
  String get dhikrIntervalChannelSilent => 'Durood & Istighfar (silent)';

  @override
  String get dhikrIntervalChannelDurood => 'Durood reminders';

  @override
  String get dhikrIntervalChannelIstighfar => 'Istighfar reminders';

  @override
  String get dhikrIntervalChannelDescription =>
      'Reminders for durood and istighfar during the day';

  @override
  String get dhikrIntervalCountInvalid => 'Enter a number from 1 to 1000';

  @override
  String get dhikrIntervalFullScreen => 'Full screen on the lock screen';

  @override
  String get dhikrIntervalFullScreenDesc =>
      'When the phone is locked it covers the screen. While you use the phone it appears as a banner at the top.';

  @override
  String get dhikrIntervalNotifClose => 'Close';

  @override
  String get dhikrIntervalPreviewBoth => 'Show both together (in 1 minute)';

  @override
  String get dhikrIntervalPreviewBothScheduled =>
      'It will come in 1 minute. You can lock the phone now to see the full screen.';

  @override
  String get signOutPendingChanges => 'Some changes haven\'t synced yet.';

  @override
  String get signOutCouldNotFinish =>
      'Sign out could not finish. Please try again.';

  @override
  String get signOutSyncNow => 'Sync now';

  @override
  String get signOutUnsyncableTitle =>
      'Some changes can\'t be saved to the cloud';

  @override
  String signOutUnsyncableBody(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString changes',
      one: '1 change',
    );
    return 'The server keeps refusing $_temp0, so they can\'t be saved to the cloud. If you sign out, they will also be removed from this phone.';
  }

  @override
  String get signOutUnsyncableCancel => 'Cancel';

  @override
  String get signOutUnsyncableConfirm => 'Sign out anyway';

  @override
  String get myDay => 'My Day';

  @override
  String get myDaySubtitle => 'Plan your whole day around the prayers.';

  @override
  String get plannerTimeline => 'Timeline';

  @override
  String get plannerNowRunning => 'Routine now';

  @override
  String plannerTasksLeft(String count) {
    return '$count to do';
  }

  @override
  String get plannerTasksDone => 'All done in this routine';

  @override
  String plannerLeft(String duration) {
    return '$duration left';
  }

  @override
  String plannerDurationHm(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String plannerDurationH(String hours) {
    return '$hours h';
  }

  @override
  String plannerDurationM(String minutes) {
    return '$minutes min';
  }

  @override
  String get plannerNoLocation =>
      'No prayer location is set, so prayer times here are estimates. Set a location on the Prayer screen.';

  @override
  String get plannerEmptyTitle => 'No blocks yet';

  @override
  String get plannerEmptyBody =>
      'Add study, work, exercise, sleep or anything else in your day as time blocks. Tie a block to a prayer and it moves with the prayer times every day.';

  @override
  String get plannerAddBlock => 'Add block';

  @override
  String get plannerEditBlock => 'Edit block';

  @override
  String get plannerBlockTitle => 'Title';

  @override
  String get plannerBlockTitleHint => 'e.g. Math';

  @override
  String get plannerBlockTitleRequired => 'Enter a title';

  @override
  String get plannerNote => 'Note (optional)';

  @override
  String get plannerCategory => 'Category';

  @override
  String get plannerNewCategory => 'New category';

  @override
  String get plannerEditCategory => 'Edit category';

  @override
  String get plannerCategoryName => 'Category name';

  @override
  String get plannerCategoryIcon => 'Icon';

  @override
  String get plannerCategoryColor => 'Colour';

  @override
  String get plannerRemoveCategory => 'Remove category';

  @override
  String get plannerRemoveCategoryBody =>
      'It disappears from the list. Blocks that use it keep it.';

  @override
  String get plannerStart => 'Start';

  @override
  String get plannerEnd => 'End';

  @override
  String get plannerFixedTime => 'Fixed time';

  @override
  String get plannerWithPrayer => 'With a prayer';

  @override
  String plannerOffsetAfter(String prayer, String minutes) {
    return '$minutes min after $prayer';
  }

  @override
  String plannerOffsetBefore(String prayer, String minutes) {
    return '$minutes min before $prayer';
  }

  @override
  String plannerOffsetAt(String prayer) {
    return 'At $prayer';
  }

  @override
  String get plannerRepeat => 'Repeat';

  @override
  String get plannerEveryDay => 'Every day';

  @override
  String get plannerExceptFriday => 'Except Friday';

  @override
  String get plannerPickDays => 'Pick days';

  @override
  String get plannerOnce => 'Once';

  @override
  String get plannerWeekdaysShort => 'Mon,Tue,Wed,Thu,Fri,Sat,Sun';

  @override
  String get plannerPickAtLeastOneDay => 'Pick at least one day';

  @override
  String plannerPreview(String day, String range) {
    return '$day: $range';
  }

  @override
  String get plannerNextDay => 'next day';

  @override
  String plannerOverlapWarning(String prayers) {
    return 'This runs into $prayers.';
  }

  @override
  String get plannerDeleteTitle => 'Delete this block?';

  @override
  String get plannerDeleteBody => 'Days already marked keep their record.';

  @override
  String get plannerStatusDone => 'Done';

  @override
  String get plannerStatusPartial => 'Partly';

  @override
  String get plannerStatusSkipped => 'Skipped';

  @override
  String get plannerStatusClear => 'Clear mark';

  @override
  String get plannerFromLastNight => 'From last night';

  @override
  String plannerRoutineAmal(String items) {
    return 'Routine amal: $items';
  }

  @override
  String get plannerCatIbadah => 'Ibadah';

  @override
  String get plannerCatStudy => 'Study';

  @override
  String get plannerCatSkill => 'Skill';

  @override
  String get plannerCatWork => 'Work';

  @override
  String get plannerCatHealth => 'Health';

  @override
  String get plannerCatFamily => 'Family';

  @override
  String get plannerCatRest => 'Rest';

  @override
  String get plannerCatSleep => 'Sleep';

  @override
  String plannerNowAt(String time) {
    return 'Now · $time';
  }

  @override
  String get plannerTemplates => 'Templates';

  @override
  String get plannerUseTemplate => 'Start from a template';

  @override
  String get plannerTemplatePickTitle => 'Pick a template';

  @override
  String get plannerTemplatePickBody =>
      'You can change every block afterwards.';

  @override
  String plannerTemplateBlockCount(String count) {
    return '$count blocks';
  }

  @override
  String get plannerTemplateReviewBody =>
      'Untick what you don\'t need. Your existing blocks stay as they are.';

  @override
  String get plannerTemplateAlreadyAdded => 'Already in your day';

  @override
  String plannerTemplateAdd(String count) {
    return 'Add $count blocks';
  }

  @override
  String plannerTemplateAdded(String count) {
    return '$count blocks added';
  }

  @override
  String get plannerNextBlock => 'Next routine';

  @override
  String plannerStartsIn(String duration) {
    return 'in $duration';
  }

  @override
  String plannerThenAt(String title, String time) {
    return 'Then $title at $time';
  }

  @override
  String get plannerReminder => 'Reminder';

  @override
  String get plannerReminderAdd => 'Add a reminder';

  @override
  String get plannerReminderSaveAndAdd => 'Save and add a reminder';

  @override
  String get plannerReminderAtStart => 'When the block starts';

  @override
  String plannerReminderBefore(String minutes) {
    return '$minutes min before the start';
  }

  @override
  String plannerReminderAfter(String minutes) {
    return '$minutes min after the start';
  }

  @override
  String get plannerReminderOwnTime => 'At its own time';

  @override
  String get plannerReminderOff => 'Turned off';

  @override
  String get plannerReminderEdit => 'Change reminder';

  @override
  String get plannerReminderRemove => 'Remove reminder';

  @override
  String get plannerReminderFollows =>
      'If you move the block, the reminder moves with it.';

  @override
  String get plannerReminderDailyNote =>
      'Reminders tied to a prayer ring every day.';

  @override
  String get plannerReminderNoOnce => 'One-off blocks can\'t have a reminder.';

  @override
  String amalSunDone(String done, String total) {
    return '$done/$total amal done';
  }

  @override
  String get amalSunAll => 'All amal';

  @override
  String get amalSunAnytime => 'Any time';

  @override
  String get amalSunNow => 'Now';

  @override
  String amalSunDotSemantics(String prayer, String done, String total) {
    return '$prayer: $done of $total amal done';
  }

  @override
  String get amalWhenLabel => 'When';

  @override
  String get routineNewTime => 'New time';

  @override
  String get routineNewTimeTitle => 'Add a time';

  @override
  String get routineNewTimeBody => 'Pick a ready-made time, or make your own.';

  @override
  String get routineBuiltinTimes => 'Ready-made times';

  @override
  String get routineBuiltinTimesHint =>
      'Ticked ones are in your routine. Tap to add or remove.';

  @override
  String get routineMakeOwnTime => 'Make your own time';

  @override
  String get routineFromTemplate => 'Start from a full-day template';

  @override
  String get routineTimeHasItems =>
      'This time has items, so it stays in your routine. Move them first to remove it.';

  @override
  String get routineBadgeBuiltin => 'Ready-made';

  @override
  String get routineTimeMenu => 'Time options';

  @override
  String get routineRemoveTime => 'Remove this time from the routine';

  @override
  String get routineTimeEmpty =>
      'Nothing here yet. Use the button below to add.';

  @override
  String routineTimeRunning(String range) {
    return '$range · now';
  }

  @override
  String get routineOtherDayNote =>
      'Other days are view-only; ticks and counts are for today.';

  @override
  String get showcaseRoutineNewTimeTitle => 'New time';

  @override
  String get showcaseRoutineNewTimeDesc =>
      'Keep a ready-made time (like After Fajr) in your routine, or make your own, like study or work.';

  @override
  String get routineEditTime => 'Change time';

  @override
  String routineEditTimeTitle(String name) {
    return '$name: change time';
  }

  @override
  String get routineResetTime => 'Back to default';

  @override
  String routineDeleteTimeItemsMove(String count) {
    return '$count items are in this time. They won\'t be deleted: they move to \"Any time\", or stay in their other times.';
  }

  @override
  String routineTimeChangedWindow(String window) {
    return '$window · changed';
  }

  @override
  String get routineBadgeOwn => 'Your time';

  @override
  String get routineTimeReminder => 'Reminder';

  @override
  String get routineTimeReminderOn => 'Reminder on';

  @override
  String routineNudgeStartTitle(String time, String minutes) {
    return '$time in $minutes min';
  }

  @override
  String routineNudgeEndTitle(String time, String minutes) {
    return '$time ends in $minutes min';
  }

  @override
  String routineNudgeMore(String count) {
    return '$count more';
  }

  @override
  String routineNudgeEmptyStart(String time) {
    return '$time is about to start';
  }

  @override
  String get routineNudgeSnooze => 'In 10 minutes';

  @override
  String get routineNudgeSkip => 'Skip today';

  @override
  String get routineNudgeCardTitle => 'Turn on routine reminders?';

  @override
  String get routineNudgeCardBody =>
      '10 minutes before each time starts you get what is in it, and 10 minutes before it ends once more if anything is left. Nothing comes when all is done. No setup per time.';

  @override
  String get routineNudgeTurnOn => 'Turn on';

  @override
  String get routineNudgeNotNow => 'Not now';

  @override
  String get routineNudgeOnLabel => 'Automatic routine reminders';

  @override
  String get routineNudgeOnHint =>
      '10 minutes before each time starts and ends';

  @override
  String get routineNudgeTimeOff =>
      'Turn off automatic reminders for this time';

  @override
  String get routineNudgeTimeOn => 'Turn on automatic reminders for this time';

  @override
  String get showcaseRoutineNudgeTitle => 'Routine reminders';

  @override
  String get showcaseRoutineNudgeDesc =>
      'Turn this on for a gentle notification 10 minutes before each time starts and ends, naming what is left. No setup per time.';

  @override
  String get goalsTabToday => 'Today';

  @override
  String get goalsTabGoals => 'Goals';

  @override
  String get goalsNewGoal => 'New goal';

  @override
  String get goalsEdit => 'Edit goal';

  @override
  String get goalsNewTask => 'New task';

  @override
  String get goalsTemplates => 'Ready-made goals';

  @override
  String get goalsTemplateSheetTitle => 'Start from a ready-made goal';

  @override
  String get goalsTemplateHint =>
      'These are only suggestions: change or remove anything before you save.';

  @override
  String goalsTemplateSteps(String count) {
    return '$count steps';
  }

  @override
  String goalsTemplateDays(String count) {
    return '$count days';
  }

  @override
  String get goalsEmptyTitle => 'No goals yet';

  @override
  String get goalsEmptyBody =>
      'Add a goal, such as learning a skill or finishing the Qur\'an, split it into steps and put its tasks on your days and routine times.';

  @override
  String get goalsSectionActive => 'Goals';

  @override
  String get goalsSectionUpcoming => 'Coming up';

  @override
  String get goalsSectionNoDate => 'Other tasks';

  @override
  String goalsSectionReached(String count) {
    return 'Reached ($count)';
  }

  @override
  String get goalsTodayTasks => 'Today\'s tasks';

  @override
  String get goalsDayTasks => 'Tasks of the day';

  @override
  String get goalsOverdueTasks => 'Left from earlier days';

  @override
  String get goalsMoveToToday => 'Today';

  @override
  String get goalsTitleLabel => 'Goal';

  @override
  String get goalsTitleHint => 'e.g. Learn Flutter';

  @override
  String get goalsTitleRequired => 'Write the goal';

  @override
  String get goalsNoCategory => 'None';

  @override
  String get goalsTargetDate => 'Target date';

  @override
  String get goalsNoDate => 'No date';

  @override
  String get goalsPickDate => 'Pick a date';

  @override
  String get goalsMilestones => 'Steps (optional)';

  @override
  String get goalsMilestonesTitle => 'Steps';

  @override
  String goalsMilestoneHint(String number) {
    return 'Step $number';
  }

  @override
  String get goalsAddMilestone => 'Add a step';

  @override
  String get goalsRemoveStep => 'Remove this step';

  @override
  String goalsStepTaskCount(String count) {
    return '$count tasks';
  }

  @override
  String goalsStepsProgress(String done, String total) {
    return '$done/$total steps';
  }

  @override
  String goalsTasksProgress(String done, String total) {
    return '$done/$total tasks';
  }

  @override
  String goalsDaysLeft(String count) {
    return '$count days left';
  }

  @override
  String get goalsDueToday => 'Due today';

  @override
  String goalsDaysLate(String count) {
    return '$count days past';
  }

  @override
  String goalsNextTask(String title) {
    return 'Next: $title';
  }

  @override
  String get goalsTasks => 'Tasks';

  @override
  String get goalsNoTasksYet => 'No tasks yet';

  @override
  String goalsDoneTasks(String count) {
    return 'Done ($count)';
  }

  @override
  String get goalsMarkReached => 'Mark as reached';

  @override
  String get goalsReopen => 'Open again';

  @override
  String get goalsDeleteTitle => 'Delete this goal?';

  @override
  String get goalsDeleteBodyNoTasks => 'Its steps are deleted too.';

  @override
  String goalsDeleteBody(String count) {
    return 'Its steps are deleted too. What should happen to its $count tasks?';
  }

  @override
  String get goalsDeleteWithTasks => 'Delete them too';

  @override
  String get goalsDeleteKeepTasks => 'Keep the tasks';

  @override
  String get taskEdit => 'Edit task';

  @override
  String get taskTitleLabel => 'Task';

  @override
  String get taskTitleHint => 'e.g. Chapter 3 exercises';

  @override
  String get taskTitleRequired => 'Write the task';

  @override
  String get taskDay => 'Day';

  @override
  String get taskToday => 'Today';

  @override
  String get taskTomorrow => 'Tomorrow';

  @override
  String get taskTime => 'Routine time';

  @override
  String get taskAnyTime => 'Any time';

  @override
  String get taskGoal => 'Goal';

  @override
  String get taskNoGoal => 'No goal';

  @override
  String get taskMilestone => 'Step';

  @override
  String get taskNoMilestone => 'No step';

  @override
  String get taskEstimate => 'How long it takes';

  @override
  String get taskNoEstimate => 'Not set';

  @override
  String get taskDeleteTitle => 'Delete this task?';

  @override
  String get weeklyReviewNotificationTitle => 'Time for your weekly review';

  @override
  String get weeklyReviewNotificationBody =>
      'Look back at this week\'s tasks and goals, then plan the next week.';

  @override
  String get weeklyReviewButton => 'Weekly review';

  @override
  String get weeklyReviewCardTitle => 'This week\'s review';

  @override
  String get weeklyReviewCardBody =>
      'A few minutes: see how the week went, move what is left, pick next week\'s focus.';

  @override
  String get weeklyReviewStart => 'Start';

  @override
  String get weeklyReviewNotThisWeek => 'Not this week';

  @override
  String weeklyReviewWeekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get weeklyReviewStepSummary => 'How it went';

  @override
  String get weeklyReviewStepLeftover => 'What is left';

  @override
  String get weeklyReviewStepFocus => 'Focus';

  @override
  String get weeklyReviewStepNotes => 'Notes';

  @override
  String weeklyReviewStepOf(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get weeklyReviewNext => 'Next';

  @override
  String get weeklyReviewBack => 'Back';

  @override
  String get weeklyReviewFinish => 'Finish';

  @override
  String get weeklyReviewSaved => 'Review saved';

  @override
  String get weeklyReviewTasksDone => 'Tasks done';

  @override
  String weeklyReviewTasksPlanned(String count) {
    return '$count planned for this week';
  }

  @override
  String get weeklyReviewLeftoverCount => 'Left';

  @override
  String get weeklyReviewGoalsReached => 'Goals reached';

  @override
  String get weeklyReviewBlocks => 'My day';

  @override
  String weeklyReviewBlocksValue(String done, String partial, String skipped) {
    return '$done done · $partial partly · $skipped skipped';
  }

  @override
  String get weeklyReviewGoalsTitle => 'Goals';

  @override
  String weeklyReviewGoalDoneThisWeek(String count) {
    return '+$count this week';
  }

  @override
  String get weeklyReviewGoalReached => 'Reached this week';

  @override
  String get weeklyReviewGoalDueSoon => 'Due soon';

  @override
  String get weeklyReviewGoalLate => 'Past its date';

  @override
  String get weeklyReviewEmptyWeek =>
      'Nothing was planned or done this week. That is fine; next week is a fresh start.';

  @override
  String get weeklyReviewLeftoverHint =>
      'Choose for each task. A task you do not change stays as it is.';

  @override
  String get weeklyReviewLeftoverEmpty => 'Nothing left over. Well done!';

  @override
  String get weeklyReviewKeep => 'Keep';

  @override
  String get weeklyReviewNoDate => 'No date';

  @override
  String get weeklyReviewDrop => 'Remove';

  @override
  String get weeklyReviewMoveTo => 'Move to';

  @override
  String weeklyReviewAllTo(String day) {
    return 'All to $day';
  }

  @override
  String get weeklyReviewAllKeep => 'Keep all';

  @override
  String weeklyReviewFocusHint(String max) {
    return 'Pick up to $max goals to put first next week. Optional.';
  }

  @override
  String weeklyReviewFocusCount(String count, String max) {
    return '$count of $max chosen';
  }

  @override
  String get weeklyReviewFocusEmpty =>
      'No active goals. You can add one from the Goals tab any time.';

  @override
  String get weeklyReviewWentWell => 'What went well?';

  @override
  String get weeklyReviewToChange => 'What will I change?';

  @override
  String get weeklyReviewNotesHint => 'Both are optional.';

  @override
  String get weeklyReviewFocusSection => 'This week\'s focus';

  @override
  String get weeklyReviewStatusDone => 'Done';

  @override
  String get weeklyReviewStatusSkipped => 'Skipped this week';

  @override
  String get weeklyReviewStatusOpen => 'Not done yet';

  @override
  String get weeklyReviewEdit => 'View or edit';

  @override
  String get weeklyReviewPast => 'Earlier reviews';

  @override
  String get weeklyReviewSettingsTitle => 'Settings';

  @override
  String get weeklyReviewSettingDay => 'Review day';

  @override
  String get weeklyReviewSettingDayHint => 'The week ends on this day.';

  @override
  String get weeklyReviewSettingNotify => 'Remind me on the review day';

  @override
  String get weeklyReviewSettingTime => 'Reminder time';

  @override
  String get weeklyReviewDelete => 'Delete review';

  @override
  String get weeklyReviewDeleteConfirm =>
      'Delete this review? Tasks and goals stay as they are.';

  @override
  String get weeklyReviewSkipStep => 'Skip';

  @override
  String get focusTitle => 'Focus';

  @override
  String get focusPhaseWork => 'Focus time';

  @override
  String get focusPhaseShortBreak => 'Short break';

  @override
  String get focusPhaseLongBreak => 'Long break';

  @override
  String get focusPaused => 'Paused';

  @override
  String get focusFinishedNotice =>
      'Focus finished. It is added when you open the app.';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusResume => 'Resume';

  @override
  String get focusStop => 'Finish';

  @override
  String get focusStart => 'Start';

  @override
  String get focusStartFocus => 'Start focus';

  @override
  String get focusModeLabel => 'How';

  @override
  String get focusModePomodoro => 'Pomodoro';

  @override
  String get focusModeCountdown => 'Set time';

  @override
  String get focusModeStopwatch => 'Stopwatch';

  @override
  String get focusModeBlock => 'Until the routine time ends';

  @override
  String get focusLength => 'Length';

  @override
  String get focusCustom => 'Custom';

  @override
  String get focusWorkLength => 'Focus (min)';

  @override
  String get focusShortBreakLength => 'Short break (min)';

  @override
  String get focusLongBreakLength => 'Long break (min)';

  @override
  String get focusLongBreakEvery => 'Long break after (rounds)';

  @override
  String get focusRounds => 'Rounds';

  @override
  String focusBlockUntil(String time) {
    return 'Until $time';
  }

  @override
  String get focusStopwatchHint => 'Counts up until you finish it.';

  @override
  String get focusNoLink => 'Nothing in particular';

  @override
  String get focusCategory => 'Category';

  @override
  String get focusRunning => 'Focus is running';

  @override
  String get focusNoneRunning => 'No focus is running.';

  @override
  String get focusDiscard => 'Discard';

  @override
  String get focusDiscardConfirm =>
      'Discard this session? Its time will not be saved.';

  @override
  String get focusStopConfirm => 'Finish and save this session?';

  @override
  String focusSaved(String time) {
    return 'Saved $time of focus';
  }

  @override
  String get focusTooShort => 'Less than a minute, so it was not saved.';

  @override
  String focusToday(String time) {
    return 'Today: $time';
  }

  @override
  String get focusLog => 'Focus log';

  @override
  String get focusAddManual => 'Add time';

  @override
  String get focusManualTitle => 'Add focus time';

  @override
  String get focusEditManual => 'Edit focus time';

  @override
  String get focusManualHint =>
      'Forgot the timer? Write it here. The last 7 days can be changed.';

  @override
  String get focusDay => 'Day';

  @override
  String get focusHours => 'Hours';

  @override
  String get focusMinutesField => 'Minutes';

  @override
  String get focusNote => 'Note (optional)';

  @override
  String get focusSave => 'Save';

  @override
  String get focusDurationRequired => 'Enter a time above zero.';

  @override
  String get focusLogEmpty => 'No focus in the last 7 days yet.';

  @override
  String get focusDeleteConfirm => 'Delete this entry?';

  @override
  String get focusSourceManual => 'Written';

  @override
  String get focusAlreadyRunning =>
      'A focus is running. Starting a new one finishes and saves it.';

  @override
  String get focusGoal => 'Goal';

  @override
  String get focusNoGoal => 'No goal';

  @override
  String focusRoundOf(String round, String total) {
    return 'Round $round of $total';
  }

  @override
  String get focusElapsed => 'Focused';

  @override
  String get focusRemaining => 'Left';

  @override
  String get timeTab => 'Time';

  @override
  String get timePeriodDay => 'Day';

  @override
  String get timePeriodWeek => 'Week';

  @override
  String get timePeriodMonth => 'Month';

  @override
  String get timeFocused => 'Focused';

  @override
  String timePlannedValue(String time) {
    return 'Planned $time';
  }

  @override
  String timeTargetValue(String time) {
    return 'Target $time';
  }

  @override
  String get timeStreak => 'Focus streak';

  @override
  String timeStreakDays(String count) {
    return '$count days';
  }

  @override
  String timeBestHour(String time) {
    return 'Best around $time';
  }

  @override
  String get timeRoutineScore => 'Routine and time';

  @override
  String get timeRoutineScoreHint =>
      'Own blocks done and time against the plan';

  @override
  String get timeRoutineScoreNone => 'Nothing planned for this day';

  @override
  String get timeByCategory => 'By category';

  @override
  String get timeTargets => 'Daily targets';

  @override
  String get timeTargetsHint =>
      'Optional: how long you want to give each category a day. Leave it at zero for none.';

  @override
  String get timeNoTarget => 'none';

  @override
  String get timeEmptyTitle => 'No time yet';

  @override
  String get timeEmptyBody =>
      'Start a focus or write down time, and it shows here by category.';

  @override
  String get timeMonthNoPlan =>
      'A month shows focused time only; plans and targets are on the day and week views.';

  @override
  String reflectionFocusLine(String time) {
    return 'Focus this day: $time';
  }

  @override
  String reflectionFocusOfPlan(String time, String plan, String percent) {
    return 'Focus: $time of $plan planned ($percent%)';
  }

  @override
  String get screenTimeTitle => 'Phone time';

  @override
  String get screenTimeAskTitle => 'See how much time goes on your phone?';

  @override
  String get screenTimeAskBody =>
      'With Android\'s usage access the app can show time on time-wasting apps, phone time during your study and work blocks and prayer times, and how often you unlock. It is only read, stays on this phone and is never synced or shared.';

  @override
  String get screenTimeAllow => 'Allow in settings';

  @override
  String get screenTimeNotNeeded => 'Not needed';

  @override
  String get screenTimeShowCard => 'Phone time';

  @override
  String get screenTimeWaste => 'Time-wasting apps';

  @override
  String screenTimeMostly(String app) {
    return 'Mostly $app';
  }

  @override
  String get screenTimeUnlocks => 'Unlocks';

  @override
  String screenTimeTotal(String time) {
    return 'Phone total $time';
  }

  @override
  String get screenTimeInBlocks => 'In focus blocks';

  @override
  String get screenTimeInPrayer => 'In prayer times';

  @override
  String get screenTimeChangeKind => 'Change kind';

  @override
  String get screenTimeKindWork => 'Work';

  @override
  String get screenTimeKindNeutral => 'Ordinary';

  @override
  String get screenTimeKindWaste => 'Time-wasting';

  @override
  String get screenTimeShowAll => 'Show all apps';

  @override
  String get screenTimeShowLess => 'Show fewer';

  @override
  String get screenTimePrivacy => 'These numbers stay on this phone only.';

  @override
  String screenTimeLineWaste(String time) {
    return 'Time-wasting apps: $time';
  }

  @override
  String screenTimeLineWasteMostly(String time, String app) {
    return 'Time-wasting apps: $time, mostly $app';
  }

  @override
  String screenTimeLineBlocks(String time) {
    return '$time during study and work blocks';
  }

  @override
  String get salahLockTitle => 'Salah lock';

  @override
  String get salahLockSubtitle => 'Time-wasting apps locked at prayer times';

  @override
  String get salahLockIntro =>
      'At each prayer you choose, the chosen apps are covered by a lock screen for a while. Pray and tap \"I have prayed\", and the lock ends at once.';

  @override
  String get salahLockMasterSwitch => 'Turn on salah lock';

  @override
  String get salahLockPermissionsTitle => 'Needed on this phone';

  @override
  String get salahLockPermUsage => 'Usage access (to see which app is open)';

  @override
  String get salahLockPermOverlay =>
      'Display over other apps (to show the lock screen)';

  @override
  String get salahLockAllow => 'Allow';

  @override
  String get salahLockAllowed => 'Allowed';

  @override
  String get salahLockNeedsPermission =>
      'Permission missing: the lock cannot work yet';

  @override
  String get salahLockPrayersTitle => 'Which prayers, and when';

  @override
  String get salahLockFromStart => 'Prayer start';

  @override
  String get salahLockFromJamaah => 'Jamaat';

  @override
  String get salahLockStarts => 'Starts';

  @override
  String get salahLockLength => 'For';

  @override
  String salahLockOffsetAfter(String minutes) {
    return '$minutes min after';
  }

  @override
  String salahLockOffsetBefore(String minutes) {
    return '$minutes min before';
  }

  @override
  String get salahLockOffsetAt => 'Right then';

  @override
  String salahLockMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String salahLockTodayRange(String start, String end) {
    return 'Today $start – $end';
  }

  @override
  String get salahLockNoJamaah =>
      'No jamaat time set; the prayer start is used.';

  @override
  String get salahLockAppsTitle => 'Apps that are locked';

  @override
  String salahLockAppsCount(String count) {
    return '$count apps';
  }

  @override
  String get salahLockAppsEdit => 'Change';

  @override
  String get salahLockAppsHint =>
      'Time-wasting apps are chosen already. Phone, SMS and this app are never locked.';

  @override
  String get salahLockAppsEmpty => 'No apps found on this phone.';

  @override
  String get salahLockAppsSearch => 'Search apps';

  @override
  String get salahLockUnlockRule =>
      'If it is urgent: type a sentence, wait 30 seconds, and the app opens for 10 minutes, up to 3 times a day.';

  @override
  String get salahLockPhoneOnly =>
      'The app list stays on this phone; the prayer times you set go to all your phones.';

  @override
  String get salahLockCardOff => 'Off · lock time-wasting apps at prayer times';

  @override
  String salahLockCardNext(String time) {
    return 'On · next lock $time';
  }

  @override
  String get salahLockCardOn => 'On';

  @override
  String get salahLockSentence =>
      'I am opening this app at prayer time knowingly';

  @override
  String salahLockScreenTitle(String prayer) {
    return 'Time for $prayer';
  }

  @override
  String salahLockScreenUntil(String time) {
    return 'This app is locked until $time';
  }

  @override
  String get salahLockPrayed => 'I have prayed';

  @override
  String get salahLockOpenAnyway => 'Open anyway';

  @override
  String get salahLockGoBack => 'Go back';

  @override
  String get salahLockTypeSentence => 'To open it, type this sentence exactly';

  @override
  String salahLockWait(String seconds) {
    return 'Wait… $seconds s';
  }

  @override
  String salahLockUnlocksLeft(String count) {
    return '$count left today';
  }

  @override
  String get salahLockNoUnlocksLeft => 'No more unlocks today';

  @override
  String salahLockNotificationBody(String prayer, String time) {
    return '$prayer: time-wasting apps locked until $time';
  }

  @override
  String get strictLockChannel => 'App lock';

  @override
  String get salahLockPause => 'Pause for a few days';

  @override
  String get salahLockPauseToday => 'Today only';

  @override
  String salahLockPauseDays(String days) {
    return '$days days';
  }

  @override
  String salahLockPausedUntil(String date) {
    return 'Paused until $date';
  }

  @override
  String get salahLockResume => 'Turn back on';

  @override
  String get salahLockExcusedHint =>
      'A prayer marked as excused is not locked either.';

  @override
  String get focusLockTitle => 'Focus lock';

  @override
  String get focusLockSubtitle =>
      'Distracting apps locked while you study or work';

  @override
  String get focusLockIntro =>
      'While a focus timer runs, or during the routine times you pick, the chosen apps are covered by a lock screen.';

  @override
  String get focusLockMasterSwitch => 'Turn on focus lock';

  @override
  String get focusLockWhenTitle => 'When';

  @override
  String get focusLockTimer => 'While a focus timer runs';

  @override
  String get focusLockTimerHint =>
      'Work rounds only; breaks and a paused timer stay free.';

  @override
  String get focusLockTimesHint =>
      'And during these routine times, timer or not:';

  @override
  String get focusLockNoTimes => 'No routine times yet. Add one on My Day.';

  @override
  String get focusLockDifficultyTitle => 'If you need to open an app';

  @override
  String get focusLockSoft => 'Soft';

  @override
  String get focusLockMedium => 'Medium';

  @override
  String get focusLockSoftRule =>
      'A question and a 10 second wait; then the app opens for 5 minutes.';

  @override
  String get focusLockMediumRule =>
      'Type a sentence and wait 30 seconds; then the app opens for 10 minutes, up to 3 times a day.';

  @override
  String get focusLockPhoneOnly =>
      'The app list stays on this phone; the times and the difficulty go to all your phones.';

  @override
  String get focusLockCardOff => 'Off · lock distracting apps while you focus';

  @override
  String focusLockCardRunning(String time) {
    return 'Locked now · until $time';
  }

  @override
  String get focusLockInThisTime => 'Focus lock in this time';

  @override
  String get focusLockInThisTimeHint =>
      'Chosen apps are locked for the whole time.';

  @override
  String get focusLockTurnOnFirst =>
      'Turning this on also turns on the focus lock.';

  @override
  String get focusLockDefaultTitle => 'focus';

  @override
  String get focusLockSentence => 'I am leaving my focus time knowingly';

  @override
  String focusLockScreenTitle(String title) {
    return 'Time for $title';
  }

  @override
  String get focusLockSoftQuestion =>
      'Do you really want to open it now? Your focus time is running.';

  @override
  String focusLockNotificationBody(String title, String time) {
    return '$title: apps locked until $time';
  }

  @override
  String get strictDndTitle => 'Do Not Disturb during the lock';

  @override
  String get strictDndHint =>
      'Calls and notifications stay quiet; alarms still ring. Your earlier mode comes back afterwards.';

  @override
  String get strictDndNeedsAccess => 'Needs \"Do Not Disturb access\"';

  @override
  String get sleepLockTitle => 'Sleep lock';

  @override
  String get sleepLockSubtitle => 'Apps locked at night until Fajr';

  @override
  String get sleepLockIntro =>
      'From the time you set at night until Fajr, the chosen apps are covered by a lock screen, so you sleep on time and wake for Fajr.';

  @override
  String get sleepLockMasterSwitch => 'Turn on sleep lock';

  @override
  String get sleepLockStart => 'Starts at';

  @override
  String get sleepLockEnd => 'Ends at';

  @override
  String get sleepLockEndFajr => 'Fajr';

  @override
  String get sleepLockEndFixed => 'A set time';

  @override
  String sleepLockRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get sleepLockCardOff => 'Off · lock apps at night until Fajr';

  @override
  String get sleepLockSentence =>
      'I am staying up knowingly instead of sleeping';

  @override
  String get sleepLockScreenTitle => 'Time to sleep';

  @override
  String get sleepLockSoftQuestion =>
      'Do you really want to open it now? It is time to sleep.';

  @override
  String sleepLockNotificationBody(String time) {
    return 'Apps locked until $time';
  }

  @override
  String get dailyLimitTitle => 'Daily limits';

  @override
  String get dailyLimitSubtitle => 'A daily time limit for apps';

  @override
  String get dailyLimitIntro =>
      'Set how long an app may be used each day. You get a warning 5 minutes before the end; when the time is used up, the app is locked until midnight.';

  @override
  String get dailyLimitMasterSwitch => 'Turn on daily limits';

  @override
  String get dailyLimitTotalTitle => 'All time-wasting apps together';

  @override
  String get dailyLimitTotalSwitch => 'One limit for all of them';

  @override
  String get dailyLimitTotalHint =>
      'Apps marked as time-wasting on the phone time list.';

  @override
  String dailyLimitUsedLeft(String used, String left) {
    return 'Used today $used · $left left';
  }

  @override
  String get dailyLimitAppsTitle => 'Limit per app';

  @override
  String get dailyLimitRemove => 'Remove limit';

  @override
  String get dailyLimitAddApp => 'Add an app';

  @override
  String get dailyLimitAddHint =>
      'Most used today first. A new limit starts at 30 minutes.';

  @override
  String dailyLimitUsedToday(String time) {
    return 'Today $time';
  }

  @override
  String get dailyLimitPerDay => 'Per day';

  @override
  String get dailyLimitHowItWorks =>
      'A notification 5 minutes before the end; after that the app stays locked until midnight. A new day starts fresh.';

  @override
  String get dailyLimitPhoneOnly =>
      'The limits go to all your phones; the time is counted on each phone separately.';

  @override
  String get dailyLimitCardOff => 'Off · set a daily time for apps';

  @override
  String dailyLimitCardOn(String count) {
    return 'On · $count limits';
  }

  @override
  String get dailyLimitTotalName => 'Time-wasting apps';

  @override
  String dailyLimitWarnTitle(String title, String minutes) {
    return '$title: $minutes min left today';
  }

  @override
  String get dailyLimitWarnBody => 'Then it is locked until midnight.';

  @override
  String get dailyLimitSentence => 'I am going over my daily limit knowingly';

  @override
  String dailyLimitScreenTitle(String title) {
    return '$title: today\'s time is used up';
  }

  @override
  String get dailyLimitSoftQuestion =>
      'Today\'s time is used up. Open it anyway?';

  @override
  String get dailyLimitNotificationBody => 'Keeping an eye on today\'s limits';

  @override
  String get mentorTitle => 'Mentor';

  @override
  String get mentorSubtitle =>
      'Share your own progress with a teacher, ustadh or parent';

  @override
  String get mentorPrinciple =>
      'You share a daily summary of your own progress yourself. Nobody can see your phone, apps or notes. You choose what goes and can stop at any time.';

  @override
  String get mentorScopeRoutine => 'Routine and goals';

  @override
  String get mentorScopeTime => 'Time and focus';

  @override
  String get mentorScopeWaste => 'Total time-wasting';

  @override
  String get mentorScopeLocks => 'Locks';

  @override
  String get mentorScopeIbadah => 'Amal and prayers';

  @override
  String get mentorNeedSignIn => 'Sign in to use mentor mode';

  @override
  String get mentorNeedSignInBody =>
      'Sharing goes through your account. Sign in from Settings, then come back here.';

  @override
  String get mentorNoInternet => 'Needs an internet connection';

  @override
  String get mentorCodeNotFound => 'No mentor has this code';

  @override
  String get mentorOwnCode => 'That is your own code';

  @override
  String get mentorFailed => 'Something went wrong, try again';

  @override
  String get mentorRemoveTitle => 'End sharing?';

  @override
  String mentorRemoveStudentSide(String name) {
    return '$name will no longer see your progress. Your shared summaries are deleted when you share with nobody.';
  }

  @override
  String mentorRemoveMentorSide(String name) {
    return 'You will no longer see $name\'s progress.';
  }

  @override
  String get mentorRemove => 'End';

  @override
  String get mentorMyMentors => 'My mentors';

  @override
  String get mentorAddTitle => 'Add a mentor';

  @override
  String get mentorCodeField => 'Mentor\'s code (8 letters)';

  @override
  String get mentorWhatShared => 'What is shared:';

  @override
  String get mentorConsent =>
      'Only a daily summary goes, never app names, notes or what you wrote. The mentor sees it after accepting.';

  @override
  String get mentorCodeShape => 'A mentor code has 8 letters and digits';

  @override
  String get mentorRequestSent =>
      'Request sent. Sharing starts when the mentor accepts.';

  @override
  String get mentorSendRequest => 'Send request';

  @override
  String get mentorIAmMentor => 'I am a mentor';

  @override
  String get mentorNoStudents =>
      'No students yet. Give your code to a student.';

  @override
  String get mentorStatusAccepted => 'Sharing';

  @override
  String get mentorStatusPending => 'Waiting for the mentor';

  @override
  String get mentorStopSharing => 'Stop sharing';

  @override
  String get mentorWantsToShare => 'Wants to share their progress with you';

  @override
  String get mentorNoSummaryYet => 'No summary yet';

  @override
  String get mentorDecline => 'Decline';

  @override
  String get mentorAccept => 'Accept';

  @override
  String mentorLineRoutine(String value) {
    return 'Routine $value%';
  }

  @override
  String mentorLineStudy(String value) {
    return 'Study $value min';
  }

  @override
  String mentorLineFocus(String value) {
    return 'Focus $value min';
  }

  @override
  String mentorLineWaste(String value) {
    return 'Time-wasting $value min';
  }

  @override
  String mentorLinePrayers(String value) {
    return 'Prayers $value';
  }

  @override
  String mentorLineUnlocks(String value) {
    return 'Opened anyway $value times';
  }

  @override
  String get mentorWeekSubtitle => 'The last 7 days, only what they share';

  @override
  String get mentorMyCode => 'My mentor code';

  @override
  String get mentorCopyCode => 'Copy code';

  @override
  String get mentorCodeCopied => 'Code copied';

  @override
  String get mentorMyCodeHint =>
      'A student enters this code to share their progress with you. You accept each request.';

  @override
  String mentorCardSharing(String count) {
    return 'You share your progress with $count mentors';
  }

  @override
  String mentorCardStudents(String count) {
    return '$count students share with you';
  }

  @override
  String get mentorCardOff => 'Share your progress with a teacher or ustadh';

  @override
  String get mentorDashboardTitle => 'My students';

  @override
  String get mentorDashboardSubtitle =>
      'How each student is doing, from what they share';

  @override
  String get mentorDashboardStudents => 'Students';

  @override
  String get mentorDashboardNeedAttention => 'Need attention';

  @override
  String mentorDashboardCardLine(String count, String attention) {
    return '$count students · $attention need attention';
  }

  @override
  String get mentorDashboardNote =>
      'Alerts only come from the parts a student shares. A student may stop sharing at any time.';

  @override
  String get mentorGroups => 'Groups';

  @override
  String get mentorGroupsHint =>
      'Your own groups, such as a class or a halaqa. Students do not see them.';

  @override
  String get mentorGroupsEmpty => 'No groups yet.';

  @override
  String get mentorManageGroups => 'Edit groups';

  @override
  String get mentorNewGroup => 'New group';

  @override
  String get mentorRenameGroup => 'Rename group';

  @override
  String get mentorGroupNameHint => 'e.g. Class 9, Hifz batch';

  @override
  String get mentorPutInGroup => 'Put in a group';

  @override
  String get mentorNoGroup => 'No group';

  @override
  String get mentorAllStudents => 'All';

  @override
  String get mentorSortBy => 'Sort:';

  @override
  String get mentorSortAlerts => 'Attention first';

  @override
  String get mentorSortRoutine => 'Routine';

  @override
  String get mentorSortName => 'Name';

  @override
  String mentorAlertNoSummary(String days) {
    return 'No summary for $days days';
  }

  @override
  String mentorAlertLowRoutine(String days) {
    return 'Routine under 50% for $days days';
  }

  @override
  String mentorAlertNoStudy(String days) {
    return 'No study time for $days days';
  }

  @override
  String get mentorAlertLockOff => 'A lock was turned off';

  @override
  String get mentorAlertNoPermission =>
      'Locks are on, but their permission is missing';

  @override
  String mentorAlertManyUnlocks(String count) {
    return 'Opened anyway $count times';
  }

  @override
  String mentorAlertHighWaste(String time) {
    return 'Time-wasting $time';
  }

  @override
  String get mentorSendTitle => 'Send something';

  @override
  String get mentorKindTask => 'A task';

  @override
  String get mentorKindTarget => 'Daily time';

  @override
  String get mentorKindBlock => 'Routine time';

  @override
  String get mentorAssignTitle => 'Title';

  @override
  String get mentorAssignNote => 'Note (optional)';

  @override
  String get mentorAssignNoDue => 'No due date';

  @override
  String get mentorTargetPerDay => 'Every day';

  @override
  String get mentorAssignHint =>
      'It joins the student\'s plan only when they accept it.';

  @override
  String get mentorSendButton => 'Send';

  @override
  String get mentorAssignIncomplete => 'Fill in what it needs first';

  @override
  String get mentorAssignSentToast => 'Sent. It waits for the student.';

  @override
  String get mentorEveryDay => 'every day';

  @override
  String mentorTaskLine(String title) {
    return 'Task: $title';
  }

  @override
  String mentorTaskDueLine(String title, String date) {
    return 'Task: $title · by $date';
  }

  @override
  String mentorTargetLine(String category, String time) {
    return '$category $time a day';
  }

  @override
  String mentorBlockLine(String title, String start, String end, String days) {
    return 'Routine: $title, $start–$end, $days';
  }

  @override
  String get mentorAssignSent => 'Waiting for an answer';

  @override
  String get mentorAssignAccepted => 'Accepted';

  @override
  String get mentorAssignDeclined => 'Declined';

  @override
  String get mentorAssignDone => 'Done';

  @override
  String get mentorAssignCancelled => 'Cancelled';

  @override
  String get mentorAssignAddedToPlan => 'Added to your plan';

  @override
  String get mentorMarkDone => 'Done';

  @override
  String get mentorAssignCancel => 'Cancel';

  @override
  String get mentorComments => 'Comments';

  @override
  String get mentorNoComments => 'No comments yet.';

  @override
  String get mentorCommentHint => 'A short comment';

  @override
  String get hardLevel => 'Hard (mentor\'s code)';

  @override
  String get hardRule =>
      'Only your mentor\'s 6-digit code opens an app, for 10 minutes. The code works without internet.';

  @override
  String get hardNeedsMentor =>
      'Hard needs a mentor: add one on the Mentor page.';

  @override
  String get hardInactive =>
      'No mentor\'s code on this phone yet, so it works as medium for now.';

  @override
  String get hardLeaveTitle => 'Leave hard mode?';

  @override
  String hardLeaveWait(String time) {
    return 'Take a moment to think. You can confirm in $time. Your mentor will see that hard mode was turned off.';
  }

  @override
  String get hardLeaveReady =>
      'You can confirm now. Your mentor will see that hard mode was turned off.';

  @override
  String get hardLeaveKeep => 'Keep it';

  @override
  String get hardLeaveConfirm => 'Leave';

  @override
  String get hardCodeTitle => 'Unlock code';

  @override
  String get hardCodeShow => 'Show';

  @override
  String hardCodeChangesIn(String time) {
    return 'Changes in $time';
  }

  @override
  String get hardCodeHint =>
      'If the student\'s locks are in hard mode, this code opens an app for 10 minutes. Tell it only when it is needed.';

  @override
  String get hardEnterCode => 'Enter the 6-digit code from your mentor';

  @override
  String get hardWrongCode => 'That code does not match';

  @override
  String get hardNoCode =>
      'Your mentor\'s code is not on this phone yet. Open the app once with internet.';

  @override
  String get mentorAlertHardOff => 'Hard mode was turned off';

  @override
  String get reminderIosStrongNote =>
      'On iPhone this reminder comes as a notification with a long alarm sound; it makes no sound while the phone is on silent. The full-screen alarm, missions and snooze work on Android only for now.';

  @override
  String get reminderIosFullScreenNote =>
      'On iPhone this reminder comes as a normal notification. Showing it full screen on the lock screen works on Android only for now.';

  @override
  String get dhikrIntervalIosNote =>
      'On iPhone these come as notifications, at most 14 a day: a shorter interval is spread out to fit. \"Recited\" is a button on the notification; the count is added when the app is next opened.';

  @override
  String get jamaahTimesTitle => 'Jamaat times';

  @override
  String get jamaahTimesSubtitle =>
      'Your mosque\'s jamaat times and jamaat reminders';

  @override
  String get jamaahTimesIntro =>
      'Set when each prayer\'s jamaat is held at your mosque. Then:';

  @override
  String get jamaahTimesUseReminder =>
      'the prayer\'s main reminder rings a few minutes before the jamaat';

  @override
  String get jamaahTimesUseLock => 'the salah lock can follow the jamaat time';

  @override
  String get jamaahTimesUseText =>
      'any reminder can be set before or after the jamaat';

  @override
  String get jamaahTimesHowTo =>
      'Tap a prayer and set its regular time. If the jamaat is at another time on some day, set a time for today only.';

  @override
  String get jamaahTimesSetButton => 'Set jamaat times';

  @override
  String get jamaahClearTime => 'Clear time';

  @override
  String get jamaahCoreLeadLabel => 'Main reminder, minutes before the jamaat';

  @override
  String get jamaahCoreHint =>
      'With a jamaat time, this prayer\'s main reminder rings before the jamaat instead of at its own time. Clear the time and it goes back.';

  @override
  String get jamaahCoreHintNoTime =>
      'Set a jamaat time and this prayer\'s main reminder will ring before the jamaat.';

  @override
  String get jamaahJumuahFollowsDhuhr =>
      'On Fridays, Dhuhr\'s main reminder rings before the Jumu\'ah jamaat.';

  @override
  String dhikrSunDone(String done, String total) {
    return '$done/$total dhikr complete';
  }

  @override
  String get dhikrSunAll => 'All dhikr';

  @override
  String readingSunDone(String done, String total) {
    return '$done/$total readings complete';
  }

  @override
  String get readingSunAll => 'All reading';

  @override
  String timeSunDotSemantics(String prayer, String done, String total) {
    return '$prayer: $done of $total complete';
  }

  @override
  String timeAnytimeMore(String count) {
    return '$count more for any time';
  }

  @override
  String get timeAnytimeMoreAction => 'Show';

  @override
  String get timeGroupEmpty => 'Nothing set for this time yet';

  @override
  String get timeGroupEmptyBody =>
      'Use \"Add to routine\" on an item to put it here.';

  @override
  String timeOwnCount(String done, String target) {
    return 'This time: $done/$target';
  }

  @override
  String get arabicEnlargeHint => 'Show it big';

  @override
  String get arabicSmaller => 'Smaller Arabic';

  @override
  String get arabicBigger => 'Bigger Arabic';

  @override
  String get routineOrderNotSaved =>
      'The new order was not saved. Please try again.';

  @override
  String get readingAppTextSizeTitle => 'App text size';

  @override
  String get readingAppTextSizeHint =>
      'Makes text across the app smaller or bigger. Works together with your phone\'s own text size.';

  @override
  String get textSizeSmall => 'Small';

  @override
  String get textSizeNormal => 'Normal';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeExtraLarge => 'Extra large';

  @override
  String get readingPreviewSample => 'Today\'s amal · 3 left after Fajr';

  @override
  String get arabicScriptTitle => 'Script';

  @override
  String get arabicScriptIndoPakDesi => 'IndoPak (South Asian)';

  @override
  String get arabicScriptUthmaniMadina => 'Uthmani (Madinah)';

  @override
  String get arabicScriptHint =>
      'With IndoPak, Quran verses use the script of the South Asian (Hafezi) mushaf where that text is available.';

  @override
  String get arabicFontTitle => 'Font';

  @override
  String get arabicSizeTitle => 'Arabic size';

  @override
  String get arabicBoldTitle => 'Bold text';

  @override
  String get fontNoorehuda => 'Noorehuda';

  @override
  String get fontNoorehudaHint => 'South Asian style, familiar';

  @override
  String get fontHafs => 'Mushaf (Hafs)';

  @override
  String get fontHafsHint => 'Like the Madinah print';

  @override
  String get fontScheherazade => 'Scheherazade';

  @override
  String get fontScheherazadeHint => 'Clear, large letters';

  @override
  String get fontNotoNaskh => 'Noto Naskh';

  @override
  String get fontNotoNaskhHint => 'Like an ordinary book, easy';

  @override
  String get fontAmiriQuran => 'Amiri Quran';

  @override
  String get fontAmiriQuranHint => 'Calligraphic';

  @override
  String get fontAmiriColored => 'Amiri (coloured marks)';

  @override
  String get fontAmiriColoredHint =>
      'Vowel and madd marks in colour, good for learning';

  @override
  String get fontIndoPakMushaf => 'IndoPak mushaf';

  @override
  String get lineSpacingTitle => 'Line spacing';

  @override
  String get lineSpacingCompact => 'Tight';

  @override
  String get lineSpacingNormal => 'Normal';

  @override
  String get lineSpacingWide => 'Wide';

  @override
  String get banglaReadingTitle => 'Meaning and pronunciation';

  @override
  String get banglaReadingHint =>
      'Text size of a dua\'s meaning and pronunciation.';

  @override
  String get banglaSizeTitle => 'Text size';

  @override
  String get banglaReadingSample =>
      'There is no god but Allah, alone, without partner.';

  @override
  String get easyReadingTitle => 'Easy reading mode';

  @override
  String get easyReadingHint =>
      'One tap makes Arabic and its meaning big, bold and widely spaced. Turn it off and your own settings come back.';

  @override
  String get easyReadingOnSnack => 'Easy reading mode on';

  @override
  String get easyReadingOffSnack => 'Easy reading mode off';

  @override
  String textReadingSummary(String size, String font) {
    return 'Text: $size · Arabic: $font';
  }

  @override
  String get settingsSearchHint => 'Search settings (e.g. Arabic, alarm)';

  @override
  String get settingsSearchEmpty => 'No setting matches';

  @override
  String get settingsSearchResults => 'Results';

  @override
  String get settingsSearchClear => 'Clear search';

  @override
  String get settingsGroupDisplay => 'Display';

  @override
  String get settingsGroupPrayer => 'Prayer';

  @override
  String get settingsGroupReminders => 'Reminders & alarms';

  @override
  String get settingsGroupFocus => 'Focus & protection';

  @override
  String get settingsGroupHelp => 'Help';

  @override
  String get settingsGroupAccount => 'Account';

  @override
  String get settingsAccountSignedOut =>
      'Sign in to turn on cloud backup and sync';

  @override
  String get settingsSyncOk => 'Synced';

  @override
  String get settingsSyncProblem => 'Sync problem';

  @override
  String settingsAppearanceSummary(String theme, String language) {
    return '$theme · $language';
  }

  @override
  String get settingsWidgetsTitle => 'Home screen widgets';

  @override
  String get settingsWidgetsSubtitle => 'Prayer, amal and dhikr widgets';

  @override
  String settingsJamaahSummary(String count) {
    return 'Set for $count prayers';
  }

  @override
  String get settingsReliabilityTitle => 'Keep reminders from being blocked';

  @override
  String get settingsReliabilitySubtitle =>
      'Alarms, notifications, battery and auto-start';

  @override
  String settingsReliabilityBadge(String count) {
    return '$count to fix';
  }

  @override
  String get settingsLocksTitle => 'Locks & daily limits';

  @override
  String get settingsLocksSubtitle =>
      'Salah, focus and sleep locks, daily limits';

  @override
  String settingsLocksOnCount(String count) {
    return '$count on';
  }

  @override
  String get lockStatusOn => 'On';

  @override
  String get lockStatusOff => 'Off';

  @override
  String get settingsLocksPermissionsTitle => 'Permissions needed';

  @override
  String get settingsLocksPermissionsSubtitle =>
      'What the locks need to show and to see app use';

  @override
  String get settingsFaqTitle => 'FAQ';

  @override
  String get settingsFaqSubtitle => 'Answers to common questions';

  @override
  String get settingsContactTitle => 'Contact & feedback';

  @override
  String get settingsContactSubtitle => 'Report a problem, send a suggestion';

  @override
  String get settingsSupportAppTitle => 'Support the app';

  @override
  String get settingsSupportAppSubtitle => 'Share it and leave a rating';

  @override
  String get settingsAboutTitle => 'About & policies';

  @override
  String get settingsAboutSubtitle =>
      'Version, developer, privacy and licences';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmBody =>
      'Your data leaves this phone. What is synced stays in the cloud and comes back when you sign in again.';

  @override
  String settingsWidgetsCount(String count) {
    return '$count added';
  }

  @override
  String settingsDuroodEvery(String minutes) {
    return 'Durood: every $minutes min';
  }

  @override
  String get settingsFullScreenOn => 'full screen on';

  @override
  String lockOnNamed(String name) {
    return '$name on';
  }

  @override
  String settingsDailyLimitCount(String count) {
    return 'Daily limit: $count';
  }

  @override
  String dailyLimitAppsCount(String count) {
    return 'On $count apps';
  }

  @override
  String get settingsHelpContactTitle => 'FAQ & contact';

  @override
  String get settingsHelpContactSubtitle =>
      'Report a problem, send a suggestion';

  @override
  String get settingsProfileAndSync => 'Profile & sync';

  @override
  String settingsVersionLine(String version) {
    return 'Amal Tracker · $version';
  }

  @override
  String get madhabShortStandard => 'Shafi';

  @override
  String get textSizeFollowPhone => 'Follow the phone\'s setting';

  @override
  String get textSizeFollowPhoneShort => 'Like the phone';

  @override
  String get readingPreviewNote => 'This is how the whole app will look';

  @override
  String get showTransliterationTitle => 'Show pronunciation';

  @override
  String get arabicScriptIndoPakShort => 'IndoPak';

  @override
  String get arabicScriptUthmaniShort => 'Uthmani';

  @override
  String get sleepUntilFajr => 'until Fajr';

  @override
  String get locksHubHint =>
      'Tap a switch to turn it on or off, tap a name for its page.';

  @override
  String get permissionGiven => 'Given';

  @override
  String get permissionGive => 'Give';

  @override
  String get usageAccessTitle => 'Usage access';

  @override
  String get usageAccessNeeded => 'Needed to know which app runs how long';

  @override
  String get overlayTitle => 'Display over other apps';

  @override
  String get overlayNeeded => 'Needed to show the lock';

  @override
  String get settingsPickTitle => 'Choose';

  @override
  String get indopakFontShort => 'IndoPak font';

  @override
  String get indopakFontDialogTitle => 'IndoPak script font';

  @override
  String indopakFontDialogBody(String font) {
    return 'Some marks of the IndoPak script show correctly only in the IndoPak font, so this ayah keeps that font. Your chosen font ($font) is used for the other duas.\n\nTo read this ayah in another font, choose the Uthmani script.';
  }

  @override
  String get indopakFontShowUthmani => 'Show in Uthmani';

  @override
  String get indopakFontOk => 'OK';

  @override
  String get indopakFontSettingsNote =>
      'With the IndoPak script, Quran ayahs always use the IndoPak font, because its marks don\'t exist in other fonts. The font you pick is used for the other duas and Arabic text.';

  @override
  String get routineChipNow => 'now';

  @override
  String get routineChipLastNight => 'last night';

  @override
  String get routineChipWholeDay => 'Whole day';

  @override
  String get routineChipWholeDayDetail => 'all times';

  @override
  String get routineFilterAll => 'All';

  @override
  String get routineTimeAllDone => 'MashaAllah, everything here is done';

  @override
  String routineDoneFolded(String count) {
    return '$count done · show';
  }

  @override
  String get routineHideDone => 'Hide the done ones';

  @override
  String get routineReadAllDuas => 'Read all the duas';

  @override
  String routineReadRestDuas(String count) {
    return 'Read the $count left';
  }

  @override
  String get routineReadDuasAgain => 'Read the duas again';

  @override
  String get routineReadDuasShort => 'Read';

  @override
  String duaReaderTitle(String time) {
    return '$time · duas';
  }

  @override
  String get duaReaderMissing => 'This dua was not found.';

  @override
  String get duaReaderReadNext => 'Read, next';

  @override
  String get duaReaderRead => 'Read';

  @override
  String get duaReaderNext => 'Next';

  @override
  String get duaReaderFinish => 'Finish';

  @override
  String get duaReaderMarkedRead => 'Read';

  @override
  String get duaReaderUndo => 'Undo';

  @override
  String duaReaderUpNext(String title) {
    return 'Next: $title';
  }

  @override
  String get duaReaderPrevious => 'Previous dua';

  @override
  String get duaReaderNextTooltip => 'Next dua';

  @override
  String get duaReaderAllReadTitle => 'MashaAllah!';

  @override
  String get duaReaderSomeLeft => 'Some are left';

  @override
  String duaReaderReadCount(String read, String total) {
    return '$read of $total duas read today';
  }

  @override
  String get duaReaderReadRest => 'Read the ones left';

  @override
  String get duaReaderBack => 'Back to the routine';

  @override
  String get routineStartDhikr => 'Start the dhikr';

  @override
  String routineDhikrRest(String count) {
    return 'Continue: $count left';
  }

  @override
  String get routineDhikrAgain => 'Do the dhikr again';

  @override
  String get routineDhikrShort => 'Start';

  @override
  String dhikrSessionTitle(String time) {
    return '$time · dhikr';
  }

  @override
  String get dhikrSessionAutoNext => 'At the target it moves on by itself';

  @override
  String get dhikrSessionPrevious => 'Previous dhikr';

  @override
  String get dhikrSessionNext => 'Next dhikr';

  @override
  String get dhikrSessionSomeLeft => 'Some are left';

  @override
  String dhikrSessionDoneCount(String done, String total) {
    return '$done of $total dhikr finished today';
  }

  @override
  String get dhikrSessionRest => 'Finish the ones left';

  @override
  String get widgetsPageStatusCheckFailed =>
      'Could not check widget status. Use manual setup instead.';

  @override
  String get widgetsPageRefreshed =>
      'Widget data and status have been refreshed.';

  @override
  String get widgetsPageRefreshFailed =>
      'Could not refresh widgets. Please try again.';

  @override
  String get widgetsPagePinGuideTitle => 'Widget Pinning Guide';

  @override
  String get widgetsPageNoDialogTitle => 'Don’t see a confirmation dialog?';

  @override
  String get widgetsPageNoDialogBody =>
      'Due to OEM launcher restrictions on Xiaomi, POCO, Vivo, Realme, or Samsung devices, the direct dialog may be blocked.';

  @override
  String get widgetsPageGrantPopup => 'Grant Pop-up Permission in App Settings';

  @override
  String get widgetsPageOrManual => 'OR Add Manually (Easiest)';

  @override
  String get widgetsPageGuideStep1 =>
      'Long-press an empty space on your phone home screen.';

  @override
  String get widgetsPageGuideStep2 =>
      'Tap Widgets and find \"Islamic Amal Tracker\".';

  @override
  String widgetsPageGuideStep3(String title) {
    return 'Drag $title onto your home screen.';
  }

  @override
  String get widgetsPageGotIt => 'Got It';

  @override
  String get widgetsPageDirectAddUnsupported =>
      'Direct add is not supported by this launcher. Use the manual setup below.';

  @override
  String get widgetsPagePinRequestFailed =>
      'Could not send the widget add request. Use manual setup instead.';

  @override
  String get widgetsPageAddFailed =>
      'Could not add the widget. Please try again.';

  @override
  String get widgetsPagePrayerDescription =>
      'Shows the current and next prayer times.';

  @override
  String get widgetsPageAmalDescription =>
      'Shows today’s pending Amal and supports quick completion.';

  @override
  String get widgetsPageDhikrDescription =>
      'Shows Dhikr progress and supports counting from the home screen.';

  @override
  String get widgetsPageSubtitle =>
      'Add Prayer, Amal and Dhikr widgets directly to the Home Screen';

  @override
  String get widgetsPageCheckingSupport => 'Checking direct add support';

  @override
  String get widgetsPageOneTap => 'Add widgets in one tap';

  @override
  String get widgetsPageManualNeeded => 'Manual setup required';

  @override
  String get widgetsPageCheckingDescription =>
      'Checking launcher support and current widget status.';

  @override
  String get widgetsPageOneTapDescription =>
      'Tap an Add button to open Android’s confirmation dialog, then confirm Add.';

  @override
  String get widgetsPageManualDescription =>
      'This phone launcher does not support direct widget pinning. Use the manual setup below.';

  @override
  String get widgetsPageAvailableDescription =>
      'Check the added status or add the required widget directly.';

  @override
  String widgetsPageBrandSetupTitle(String brand) {
    return '$brand Special Widget Permission Setup';
  }

  @override
  String widgetsPageBrandSetupDescription(String brand) {
    return 'Required device settings for background popups and direct widget addition on your $brand phone.';
  }

  @override
  String get widgetsPageManualSetupDescription =>
      'Use this method if direct add does not work or the launcher does not support it.';

  @override
  String get widgetsPageManualStep1 =>
      'Long-press an empty area of the phone home screen.';

  @override
  String get widgetsPageManualStep2 => 'Open Widgets or Add widgets.';

  @override
  String get widgetsPageManualStep3 =>
      'Choose Islamic Amal Tracker and drag the required widget.';

  @override
  String get widgetsPageManualStep4 =>
      'Use the Refresh button below if the data appears outdated.';

  @override
  String get widgetsPageRefreshButton => 'Refresh Widget Data and Status';

  @override
  String get settingsCheckingStatus => 'Checking…';

  @override
  String get widgetsPageAdded => 'Added';

  @override
  String get widgetsPageNotAdded => 'Not added';

  @override
  String get widgetsPageUseManual => 'Use Manual Setup';

  @override
  String get widgetsPageAddAnother => 'Add Another';

  @override
  String get widgetsPageAddToHome => 'Add to Home Screen';

  @override
  String get permissionsPageLocationOff => 'Location off';

  @override
  String get permissionsPageAllowFromSettings => 'Allow from settings';

  @override
  String get permissionsPagePermissionNeeded => 'Permission required';

  @override
  String get permissionsPageSubtitle =>
      'Check alarm, notification, background and location access';

  @override
  String get permissionsPageAlarmDescription =>
      'Android settings required for reliable Strong Alarm and reminder delivery.';

  @override
  String permissionsPageBrandGuideTitle(String brand) {
    return '$brand Device Specific Guide';
  }

  @override
  String permissionsPageBrandGuideDescription(String brand) {
    return 'Device-specific guide for background popups, auto-start and battery settings on $brand phones.';
  }

  @override
  String get permissionsPageLocationDescription =>
      'Location service and permission are required for accurate prayer times.';

  @override
  String get permissionsPageTurnOnLocation => 'Turn On Location';

  @override
  String get permissionsPageAllow => 'Allow';

  @override
  String get permissionsPageSeparateTitle => 'Feature settings remain separate';

  @override
  String get permissionsPageSeparateDescription =>
      'This page only shows phone permissions and reliability. Use the Reminders page to create or edit reminders.';

  @override
  String get faqPageSubtitle => 'Frequently Asked Questions (FAQ)';

  @override
  String contactOpenFailedCopied(String link) {
    return 'Could not open app directly. Copied to clipboard: $link';
  }

  @override
  String get contactPageSubtitle => 'Bug reports, feedback and direct contact';

  @override
  String get contactReportIssue => 'Report an Issue';

  @override
  String get contactReportIssueSubtitle =>
      'Report issues via WhatsApp, Facebook or Email';

  @override
  String get contactSendFeedback => 'Send Feedback';

  @override
  String get contactSendFeedbackSubtitle =>
      'Share ideas via FB Group, Page or Email';

  @override
  String get contactUs => 'Contact Us';

  @override
  String get contactReportIssuePageSubtitle =>
      'Report any issue or bug directly to us';

  @override
  String get contactReportIssueBody =>
      'We value your feedback and strive to provide you with the best user experience. If you encounter any issue or bug while using our app, please report it in detail along with screenshots or videos. This will help us quickly identify and resolve the issue.\n\nThank you for helping us improve our app. Jazakallah Khair!';

  @override
  String get webGuideTitle => 'How to use (full guide)';

  @override
  String get webGuideSubtitle =>
      'Step by step with pictures, on our website · PDF too';

  @override
  String get homeWebGuideTitle => 'The full guide is on our website';

  @override
  String get homeWebGuideDesc =>
      'Every page step by step with pictures, PDF too';

  @override
  String get homeWebGuideOpen => 'Open guide';

  @override
  String get homeWebGuideLater => 'Later';

  @override
  String get contactWhatsAppTitle => 'WhatsApp';

  @override
  String get contactWhatsAppNumber => '+880 1730-814853';

  @override
  String get contactFacebookPageTitle => 'Facebook page';

  @override
  String get contactInstagramTitle => 'Instagram';

  @override
  String get contactFacebookGroupTitle => 'Facebook group';

  @override
  String get contactEmailTitle => 'Email';

  @override
  String get aboutWebsiteTitle => 'Website';

  @override
  String get aboutPrivacyPolicyTitle => 'Privacy policy (full)';

  @override
  String get aboutPrivacyPolicySubtitle =>
      'Read the full policy on our website';

  @override
  String get contactWhatsApp => 'Chat on WhatsApp';

  @override
  String get contactFacebookChat => 'Chat With Us';

  @override
  String get contactEmail => 'Write a Mail to Us';

  @override
  String get contactIssueEmailPrompt =>
      'Issue description:\n\nSteps to reproduce:\n\nExpected result:\n\nActual result:';

  @override
  String get contactSendFeedbackPageSubtitle =>
      'Share your ideas and suggestions to improve the app';

  @override
  String get contactSendFeedbackBody =>
      'Any constructive suggestions or new feature ideas will help us make the app even better. Please share your valuable thoughts with us.\n\nThank you for helping us improve our app. Jazakallah Khair!';

  @override
  String get contactJoinFacebookGroup => 'Join Facebook Group';

  @override
  String get contactMessageFacebookPage => 'Message Facebook Page';

  @override
  String get contactFeedbackEmailPrompt => 'Your suggestion or feedback:\n';

  @override
  String supportShareText(String url) {
    return 'Track Prayer, Daily Amal, Dhikr, Reading and Islamic routines with Islamic Amal Tracker.\n$url';
  }

  @override
  String get supportLinkCopied => 'Play Store link copied.';

  @override
  String get supportStoreOpenFailed => 'Could not open the Play Store.';

  @override
  String get supportPageSubtitle =>
      'Share the app and rate it on the Play Store';

  @override
  String get supportMattersTitle => 'Your support matters';

  @override
  String get supportMattersDescription =>
      'Sharing the app and leaving an honest rating helps it reach more users.';

  @override
  String get supportShareSubtitle => 'Share the app with family and friends';

  @override
  String get supportRateSubtitle => 'Leave an honest rating on the Play Store';

  @override
  String get aboutPrivacyOverviewBody =>
      '• Tracking data is stored on your device first.\n\n• When you sign in, supported data may sync with the cloud.\n\n• Partner Sharing sends only the designated summary data to your connected partner.\n\n• Sensitive Reflection content remains local-first unless a specific sync policy clearly states otherwise.';

  @override
  String get aboutDeveloperName => 'Salek Bin Hossain';

  @override
  String get aboutPrivacyInfoSubtitle =>
      'Local storage, cloud sync and Partner Sharing';

  @override
  String get aboutLicensesSubtitle =>
      'View software packages and licenses used by the app';

  @override
  String supportEmailCopied(String email) {
    return 'Could not open mail app. Email address copied: $email';
  }

  @override
  String get faqQ1 => 'Can I use the app without signing in?';

  @override
  String get faqA1 =>
      'Yes. The app is offline-first, so core tracking works without signing in. Signing in enables supported cloud sync and device recovery.';

  @override
  String get faqQ2 => 'Where is my data stored?';

  @override
  String get faqA2 =>
      'Tracking data is stored in the device’s local database first. Supported data for signed-in users may then sync with the cloud.';

  @override
  String get faqQ3 => 'What should I do if alarms or reminders do not work?';

  @override
  String get faqA3 =>
      'Open Settings → Device Permissions and check Notification, Exact Alarm, Full-screen and Battery/Auto-start status. Create or edit reminder times from the Reminders page.';

  @override
  String get faqQ4 => 'Why is location permission needed?';

  @override
  String get faqA4 =>
      'Location is used to calculate accurate prayer times for your area. Prayer settings support automatic or manual location selection.';

  @override
  String get faqQ5 => 'How far back can tracking data be edited?';

  @override
  String get faqA5 =>
      'Daily Amal, Dhikr, Reading and Reflection can be edited for the latest 7 days including today. Future dates and older records cannot be edited.';

  @override
  String get faqQ6 =>
      'What should I do if a home screen widget does not update?';

  @override
  String get faqA6 =>
      'Use Widget Data Refresh under Settings → Home Screen Widgets. If the issue remains, check battery restrictions and background access.';

  @override
  String get faqQ7 => 'What is shared through Partner Sharing?';

  @override
  String get faqA7 =>
      'Only the summary/stat data designated for the feature is shared with a connected partner. Sensitive Reflection content is not made public by default.';

  @override
  String get widgetsPagePrayerWidget => 'Prayer Widget';

  @override
  String get widgetsPageAmalWidget => 'Daily Amal Widget';

  @override
  String get widgetsPageDhikrWidget => 'Dhikr Widget';

  @override
  String get widgetsPageAvailable => 'Available Widgets';

  @override
  String get settingsDeviceFallback => 'Device';

  @override
  String get widgetsPageManualSetupTitle => 'Manual Widget Setup';

  @override
  String get permissionsPageReady => 'Ready';

  @override
  String get permissionsPageAlarmTitle => 'Alarm & Notification Reliability';

  @override
  String get permissionsPagePrayerLocation => 'Prayer Location';

  @override
  String get permissionsPageLocationAccess => 'Location Access';

  @override
  String get faqSectionTitle => 'Frequently Asked Questions';

  @override
  String get supportActionsTitle => 'Support Actions';

  @override
  String get supportShareTitle => 'Share Islamic Amal Tracker';

  @override
  String get supportRateTitle => 'Rate the App';

  @override
  String get supportCopyLinkTitle => 'Copy App Link';

  @override
  String get aboutPrivacyOverviewTitle => 'Privacy Overview';

  @override
  String get aboutApplicationTitle => 'Application';

  @override
  String get aboutDeveloperTitle => 'Developer';

  @override
  String get aboutContactDeveloper => 'Contact Developer';

  @override
  String get aboutPrivacyLegalTitle => 'Privacy & Legal';

  @override
  String get aboutPrivacyInfoTitle => 'Privacy Information';

  @override
  String get aboutLicensesTitle => 'Open-source Licenses';

  @override
  String get settingsShowcaseAppearanceTitle => 'Appearance & Language';

  @override
  String get settingsShowcaseAppearanceDesc =>
      'Customize app color theme, dark mode, and language options.';

  @override
  String get settingsShowcaseWidgetsTitle => 'Widgets & Device Permissions';

  @override
  String get settingsShowcaseWidgetsDesc =>
      'Add Prayer, Amal and Dhikr widgets to home screen and check device permissions.';

  @override
  String get widgetsPageRoutineWidget => 'Today\'s Routine Widget';

  @override
  String get widgetsPageRoutineDescription =>
      'Shows today\'s prayers and routine times with their amal and dhikr; tick them from the home screen.';

  @override
  String get phoneCheckIntro =>
      'So reminders, alarms and widgets run on time even while the app is closed, your phone needs these settings. Tap the button next to anything still missing.';

  @override
  String get phoneCheckAllReadyTitle => 'All set';

  @override
  String get phoneCheckAllReadyBody =>
      'Reminders and widgets will run on time.';

  @override
  String phoneCheckMissingTitle(String count) {
    return '$count settings to fix';
  }

  @override
  String get phoneCheckMissingBody =>
      'Turn on the ones with a button next to them below.';

  @override
  String get phoneCheckGroupAlerts => 'Reminders and alarms';

  @override
  String get phoneCheckGroupBackground => 'While the app is closed';

  @override
  String get phoneCheckGroupLocks => 'For the locks';

  @override
  String get phoneCheckGroupOther => 'Other';

  @override
  String get phoneCheckGroupMore => 'More';

  @override
  String get phoneCheckNotificationsTitle => 'Notifications';

  @override
  String get phoneCheckNotificationsNeed => 'Needed to show reminders';

  @override
  String get phoneCheckExactTitle => 'Alarms on the minute';

  @override
  String get phoneCheckExactNeed =>
      'So reminders ring and the prayer widget changes on time';

  @override
  String get phoneCheckFullScreenTitle => 'Full screen on the lock screen';

  @override
  String get phoneCheckFullScreenNeed =>
      'To show alarms and full-screen reminders while the phone is locked';

  @override
  String get phoneCheckAlarmChannelTitle => 'Urgent alarm notifications';

  @override
  String get phoneCheckAlarmChannelNeed =>
      'So the strong alarm\'s notification does not arrive silently';

  @override
  String get phoneCheckAutoStartDone => 'You said it is on';

  @override
  String get phoneCheckLocationNeed =>
      'To take prayer times from where you are; not needed if you picked a city';

  @override
  String phoneCheckBrandGuide(String brand) {
    return 'Step by step on $brand phones';
  }

  @override
  String get phoneCheckReadFailed => 'Couldn\'t read the phone\'s settings.';

  @override
  String get phoneCheckSeeAll => 'See all settings';

  @override
  String get profileSyncBackupTitle => 'Sync and backup';

  @override
  String get profileSyncBackupSubtitle =>
      'Sync now, or try again when it is stuck';

  @override
  String get syncNowButton => 'Sync now';

  @override
  String get syncNowDone => 'Sync finished';

  @override
  String get syncNowFailed =>
      'Sync didn\'t finish. Check the internet and try again.';

  @override
  String cloudSyncErrorLabel(String message) {
    return 'Problem: $message';
  }

  @override
  String get onboardingStepGender => 'You';

  @override
  String get prayerGenderTitle => 'Brother or sister?';

  @override
  String get prayerGenderSubtitle =>
      'The prayer page and the widgets fit your answer. You can change it later in Settings > Prayer.';

  @override
  String get prayerGenderMale => 'Brother';

  @override
  String get prayerGenderMaleDescription =>
      'Full points in congregation, half alone. No \"excused\".';

  @override
  String get prayerGenderFemale => 'Sister';

  @override
  String get prayerGenderFemaleDescription =>
      'Full points for praying at the start of the time. No congregation or Jumu\'ah; \"excused\" is there.';

  @override
  String get prayerGenderLater => 'Later';

  @override
  String get prayerGenderNotSet => 'Not set';

  @override
  String get profilePrayerGenderTitle => 'Prayer tracking (brother / sister)';

  @override
  String get scoringAwalOnTime => 'At the start of the time';

  @override
  String get scoringLate => 'Late, within the time';

  @override
  String get fardTakbirUla => 'Takbir-e-ula';

  @override
  String get fardMasbuq => 'Masbuq';

  @override
  String get fardJamaatSplitHint =>
      'Takbir-e-ula: from the first takbir, or no rakat missed · Masbuq: at least one rakat missed';

  @override
  String get jamaatSplitTitle => 'Split jamaat into takbir-e-ula and masbuq';

  @override
  String get jamaatSplitDescription =>
      'Takbir-e-ula (no rakat missed) 1 point, masbuq (a rakat missed) 0.8. Widget buttons: takbir-e-ula, masbuq, awal.';

  @override
  String get excusedPeriodTitle => 'Excused days (no prayers)';

  @override
  String get excusedPeriodDescription =>
      'Turn on during your period or postnatal bleeding: the five prayer reminders stay quiet and the prayers count as excused. Turns off by itself after 10 days.';

  @override
  String excusedPeriodOn(String days) {
    return 'On, $days more days. Turn it off when they end, or it turns off by itself.';
  }

  @override
  String get widgetFardTakbirUlaShort => 'T';

  @override
  String get widgetFardMasbuqShort => 'M';

  @override
  String takbirUlaCardTitle(String days, String goal) {
    return 'Takbir-e-ula: $days/$goal days';
  }

  @override
  String takbirUlaCardDone(String days) {
    return 'Alhamdulillah! $days days in a row with takbir-e-ula';
  }

  @override
  String takbirUlaCardToday(String count, String total) {
    return 'Today: $count/$total prayers with takbir-e-ula';
  }

  @override
  String get takbirUlaCardRule =>
      'A day counts when all five prayers have takbir-e-ula; one day without it starts again.';

  @override
  String get takbirUlaCardHadith =>
      '\"Whoever prays for Allah\'s sake for forty days in congregation, catching the first takbir, two freedoms are written for him: freedom from the Fire and freedom from hypocrisy.\" (Tirmidhi 241)';

  @override
  String get dhikrResetDone => 'Count reset to 0';

  @override
  String get dhikrResetUndo => 'Undo';

  @override
  String routineKindAllDone(String kind) {
    return 'All $kind of this time done';
  }

  @override
  String get arabicEasyModeMinNote =>
      'Easy reading is on: the text stays at least this big';

  @override
  String get routinePickTimesHint => 'You can pick more than one time';

  @override
  String get routineKindHabit => 'Habits';

  @override
  String get routineKindReflection => 'Self-review';

  @override
  String get routineNewHabit => 'New habit';

  @override
  String get routineNewHabitHint =>
      'Walking, exercise, meals: shows only in the routine';

  @override
  String get routineHabitName => 'Habit name';

  @override
  String get routineRenameItem => 'Rename';

  @override
  String get routineChangeTimes => 'Change times';

  @override
  String get routineMoveToHabit => 'Move to habits';

  @override
  String get routineMoveToAmal => 'Move back to amal';

  @override
  String get routineMovedToHabit =>
      'Moved to habits: it now shows only in the routine';

  @override
  String get routineMovedToAmal => 'Back in amal';

  @override
  String get routineDeleteHabit => 'Delete habit';

  @override
  String routineDeleteHabitBody(String name) {
    return 'Delete $name? It leaves every routine time.';
  }

  @override
  String dhikrDayTotal(String done, String target) {
    return 'Today in all: $done/$target';
  }

  @override
  String dhikrTapTimeFull(String time) {
    return '$time: this time\'s count is done';
  }

  @override
  String dhikrTapTimeFullNext(String time, String next, String clock) {
    return '$time: this time\'s count is done · next: $next at $clock';
  }

  @override
  String dhikrTapNotStarted(String time, String clock) {
    return '$time has not started yet · it starts at $clock';
  }

  @override
  String dhikrTapCountedLastNight(String time) {
    return 'Counted in last night\'s $time';
  }

  @override
  String get dhikrTapAllDone => 'Every time of this dhikr is done today';

  @override
  String dhikrDayTotalNoTarget(String done) {
    return 'Today in all: $done';
  }

  @override
  String get reminderOwnMessageTitle => 'Your own message (optional)';

  @override
  String get reminderOwnMessageHelp =>
      'Shown in the notification and on the full screen. Leave it empty for the app\'s message.';

  @override
  String get reminderOwnMessageHint => 'Write it your way';

  @override
  String get reminderOwnMessageReset => 'Use the app\'s message';

  @override
  String get dhikrIntervalOwnMessage => 'Your own message';

  @override
  String get dhikrIntervalOwnMessageApp => 'App\'s message';

  @override
  String get dhikrIntervalOwnMessageMine => 'Your text';

  @override
  String get routineSlotDuha => 'Duha';

  @override
  String get plannerNightLastThird => 'Last third of the night';

  @override
  String get sleepTimeQuestion => 'When do you usually sleep?';

  @override
  String get sleepTimeBody =>
      '\"Before sleep\" will be the 30 minutes before it. You can change it later on the routine page.';

  @override
  String get sleepTimeOther => 'Other time';

  @override
  String get presetSunnahDhikrPack => 'Morning & evening sunnah dhikr';

  @override
  String get presetSunnahDhikrPackDescription =>
      'After Fajr and Maghrib: refuge from the Fire 7 times, Sayyidul Istighfar, tahlil 10 times; after Fajr SubhanAllahi wa bihamdihi 100 times';

  @override
  String get presetSayyidulIstighfar =>
      'Sayyidul Istighfar · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ';

  @override
  String get presetSubhanAllahiWaBihamdihi =>
      'SubhanAllahi wa bihamdihi · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';

  @override
  String get presetLaIlahaIllallahWahdahu =>
      'La ilaha illallahu wahdahu · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ';

  @override
  String get presetDaySunnahPack => 'Sunnah amal of the day and night';

  @override
  String get presetDaySunnahPackDescription =>
      'Duha prayer, the last 2 ayat of Al-Baqarah after Isha, Surah As-Sajdah before sleep';

  @override
  String get presetDuhaPrayer => 'Duha prayer';

  @override
  String get presetBaqarahLastTwo => 'Last 2 ayat of Al-Baqarah';

  @override
  String get presetSurahSajdah => 'Surah As-Sajdah';

  @override
  String get presetAllahummaAjirni =>
      'Allahumma ajirni minan-nar · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ';

  @override
  String get presetAllahummaAjirniNote =>
      'Allahumma ajirni minan-nar.\nO Allah, protect me from the Fire.\nSeven times after Fajr and Maghrib (Abu Dawud 5079).';

  @override
  String get presetSayyidulIstighfarNote =>
      'Allahumma anta rabbi, la ilaha illa anta, khalaqtani wa ana \'abduka, wa ana \'ala \'ahdika wa wa\'dika mastata\'tu, a\'udhu bika min sharri ma sana\'tu, abu\'u laka bini\'matika \'alayya, wa abu\'u laka bidhanbi, faghfir li, fa innahu la yaghfirudh-dhunuba illa anta.\nO Allah, You are my Lord, there is no god but You. You created me and I am Your servant, and I keep Your covenant and promise as much as I can. I seek refuge in You from the evil of what I have done. I acknowledge Your blessings upon me and I admit my sins, so forgive me, for none forgives sins but You.\nMorning and evening (Bukhari 6306).';

  @override
  String get presetLaIlahaIllallahWahdahuNote =>
      'La ilaha illallahu wahdahu la sharika lahu, lahul-mulku wa lahul-hamdu, wa huwa \'ala kulli shay\'in qadir.\nNone has the right to be worshipped but Allah alone, without partner. His is the dominion and His is the praise, and He is able to do all things.\nTen times after Fajr and Maghrib.';

  @override
  String get presetSubhanAllahiWaBihamdihiNote =>
      'SubhanAllahi wa bihamdihi.\nGlory be to Allah, and praise be to Him.\nA hundred times a day (Bukhari 6405).';

  @override
  String get presetTahajjudTwoRakah => 'Tahajjud 2 rakah';

  @override
  String get plannerTemplateAmalTitle => 'These amal come with it';

  @override
  String get plannerTemplateAmalBody =>
      'Each goes into its routine time. Ones you already have are not added again; only their missing times are added.';

  @override
  String get plannerTemplateAmalAddTimes =>
      'Already there · its times will be added';

  @override
  String plannerTemplateAddAll(String count) {
    return 'Add $count';
  }

  @override
  String plannerTemplateAddedAll(String count) {
    return '$count added';
  }

  @override
  String get duaIsDhikrCountThere =>
      'This is on the Dhikr page; count it there.';

  @override
  String duaIsDhikrTimesSet(String times) {
    return 'Already on the Dhikr page; its times there: $times';
  }

  @override
  String duaIsAmalTimesSet(String times) {
    return 'Already on the Amal page; its times there: $times';
  }

  @override
  String get presetAllAlreadyAdded => 'All already added';

  @override
  String routineMoreTimes(String count) {
    return 'More times ($count)';
  }

  @override
  String get routineFewerTimes => 'Show fewer';

  @override
  String get dhikrCountEachTime => 'Count each time';

  @override
  String get dhikrCountPerDay => 'Count per day';

  @override
  String dhikrDayTotalTimesFormula(String times, String count, String total) {
    return '$times times × $count = $total a day';
  }

  @override
  String dhikrDayTotalFromTimes(String total) {
    return '$total a day in all';
  }

  @override
  String get dhikrOwnCountTitle => 'A different count at a time (optional)';

  @override
  String get dhikrOwnCountField => 'If different';

  @override
  String onboardingStarterPresetShort(String count) {
    return '$count amal, each at its time';
  }

  @override
  String get onboardingStarterManualShort => 'An empty tracker';

  @override
  String get onboardingPresetDayTitle => 'Your day will look like this';

  @override
  String onboardingPresetDaySummary(String items, String times) {
    return '$items · at $times times';
  }

  @override
  String get onboardingPresetPerTimeNote => 'The counts are for each time.';

  @override
  String onboardingSleepBeforeNote(String items, String from, String to) {
    return '\"Before sleep\" ($items) will be $from to $to.';
  }

  @override
  String get onboardingSettingsTitle => 'Your settings';

  @override
  String get onboardingSettingsLater => 'You can change these later';

  @override
  String duaInRoutine(String times) {
    return 'In the routine: $times';
  }

  @override
  String get authResendEmail => 'Resend email';

  @override
  String authResendIn(String seconds) {
    return 'You can resend in $seconds s';
  }

  @override
  String get authResendSent => 'Sent again. Check your inbox and spam folder.';

  @override
  String authConfirmEmailSentTo(String email) {
    return 'We sent a confirmation link to $email. Tap the link, then sign in.';
  }

  @override
  String get authConfirmedSignIn => 'I\'ve confirmed, sign in';

  @override
  String get authEmailNotConfirmedResendHint =>
      'Didn\'t get the confirmation email? Send it again.';

  @override
  String get resetLinkSameDeviceNote =>
      'Open the link on this same phone. If you get more than one email, only the latest link works.';

  @override
  String get authNoAccountPrompt => 'Don\'t have an account?';

  @override
  String get authInvalidCredentialsHint =>
      'If you never made an account with this email, make one now. If you did, check the password or reset it.';

  @override
  String get authCreateAccountWithEmail => 'Make an account with this email';

  @override
  String get authHaveAccountPrompt => 'Already have an account?';

  @override
  String get passwordUpdatedSignedIn =>
      'You\'re now signed in with your new password.';

  @override
  String get signingOut => 'Signing out…';

  @override
  String get signOutRecoveryTitle => 'Sign out didn\'t finish';

  @override
  String get signOutRecoveryBody =>
      'The last sign out stopped halfway. Finish it first to keep your data safe.';

  @override
  String get signOutRecoveryRetry => 'Finish sign out';

  @override
  String get signOutRecoveryRecoverHint =>
      'If some changes didn\'t sync, sign in to the previous account again to keep them.';

  @override
  String get signOutRecoveryRecoverButton => 'Sign in to the previous account';

  @override
  String get signOutRecoveryStillPending =>
      'Some changes still belong to the previous account. Sign in to it below.';

  @override
  String get signOutRecoveryWrongAccount =>
      'Sign in with the previous account.';

  @override
  String get signOutRecoveryCheckFailed =>
      'Couldn\'t check the sign-out state.';

  @override
  String get signOutRecoveryCheckAgain => 'Check again';

  @override
  String get signOutSyncingFirst => 'Syncing the last changes before sign out…';

  @override
  String get easyReadingLocksNote =>
      'Easy reading is on, so the text stays bold with wide line spacing. Turn it off to change these.';

  @override
  String get showcaseGoalsTabsTitle => 'Three parts of Routine';

  @override
  String get showcaseGoalsTabsDesc =>
      '\"Today\" has the day\'s routine, \"Goals\" your goals and tasks, \"Time\" where your time went.';

  @override
  String get showcaseGoalsFocusTitle => 'Focus timer';

  @override
  String get showcaseGoalsFocusDesc =>
      '\"Start focus\" runs a timer and counts the time toward a task or goal. \"Focus log\" lists past sessions.';

  @override
  String get showcaseGoalsActionsTitle => 'Add goals and tasks';

  @override
  String get showcaseGoalsActionsDesc =>
      'Make a goal or pick a ready one, split it into tasks and tie them to days and routine times. Look back in \"Weekly review\" at the end of the week.';

  @override
  String get showcaseTimePeriodTitle => 'Day, week, month';

  @override
  String get showcaseTimePeriodDesc =>
      'Pick the span to look at; the arrows move to earlier days or weeks.';

  @override
  String get showcaseTimeTilesTitle => 'Focus time and streak';

  @override
  String get showcaseTimeTilesDesc =>
      'How long you focused in this span, against your plan, and how many days in a row.';

  @override
  String get showcaseTimeScoreTitle => 'Routine and time';

  @override
  String get showcaseTimeScoreDesc =>
      'How much of today\'s routine is done and how its times went, at a glance.';

  @override
  String get showcaseTimeCategoriesTitle => 'Time by category';

  @override
  String get showcaseTimeCategoriesDesc =>
      'Time spent per category, like study, work or worship. Set a daily target per category in \"Daily targets\".';

  @override
  String get showcaseDhikrRemSwitchTitle => 'Durood reminder';

  @override
  String get showcaseDhikrRemSwitchDesc =>
      'When on, it reminds you to send durood every so often from Fajr until bedtime. Istighfar below has its own reminder just like it.';

  @override
  String get showcaseDhikrRemBothTitle => 'Try both together';

  @override
  String get showcaseDhikrRemBothDesc =>
      'Durood and Istighfar arrive together in a minute. Lock the phone to see the full screen too.';

  @override
  String get showcaseDhikrRemEveryTitle => 'How often';

  @override
  String get showcaseDhikrRemEveryDesc =>
      'Pick how often, or type your own minutes. No reminder comes within 10 minutes of a prayer\'s start.';

  @override
  String get showcaseDhikrRemUntilTitle => 'Until when';

  @override
  String get showcaseDhikrRemUntilDesc =>
      'After this time at night no reminder comes, usually your bedtime.';

  @override
  String get showcaseDhikrRemQuietTitle => 'Quiet times';

  @override
  String get showcaseDhikrRemQuietDesc =>
      'Add times like office, class or a nap; reminders stay quiet then.';

  @override
  String get showcaseDhikrRemCountTitle => '\"Recited\" and the day\'s count';

  @override
  String get showcaseDhikrRemCountDesc =>
      'How many \"Recited\" adds. Below is the day\'s plan: reminders × count; the Dhikr page counts Durood toward it.';

  @override
  String get showcaseDhikrRemPreviewTitle => 'Preview';

  @override
  String get showcaseDhikrRemPreviewDesc =>
      'Shows one Durood reminder now, so you know what it looks like.';

  @override
  String get showcaseSalahLockIntroDesc =>
      'For a while at each chosen prayer, the apps you pick open to a lock screen, so you pray first. Turn it on here.';

  @override
  String get showcaseSalahLockWhenDesc =>
      'Which prayers lock, and from when (the prayer\'s start or before jamaah) for how long.';

  @override
  String get showcaseFocusLockIntroDesc =>
      'While you study or work, distracting apps stay locked. Turn it on here.';

  @override
  String get showcaseFocusLockWhenDesc =>
      'While the focus timer runs, and, if you like, in chosen routine times whether or not it runs.';

  @override
  String get showcaseSleepLockIntroDesc =>
      'From your chosen time at night until Fajr the apps you pick stay locked, so you sleep on time and wake for Fajr.';

  @override
  String get showcaseSleepLockWhenDesc =>
      'When the lock starts, and whether it lasts until Fajr or a set time.';

  @override
  String get showcaseDailyLimitIntroDesc =>
      'Set how long an app may run each day. You\'re told 5 minutes before the end; then it opens to a lock screen.';

  @override
  String get showcaseDailyLimitTotalDesc =>
      'One limit for all time-wasting apps together each day.';

  @override
  String get showcaseDailyLimitAppsDesc =>
      'Add a limit of its own for single apps.';

  @override
  String get showcaseStrictPermissionsDesc =>
      'Locks need two phone permissions: seeing which app is open, and showing the lock screen over it. Give any that are missing here.';

  @override
  String get showcaseStrictDifficultyDesc =>
      'How hard it is to open the lock in a pinch: soft, medium or hard. With hard, turning it off makes you wait a while.';

  @override
  String get showcaseStrictAppsDesc =>
      'Pick which apps lock; time-wasting apps come picked already.';

  @override
  String get showcaseLocksSalahDesc =>
      'Locks chosen apps at prayer times. The switch turns it on or off; tap the name for details.';

  @override
  String get showcaseLocksFocusDesc =>
      'Locks distracting apps while you study or work, with the focus timer.';

  @override
  String get showcaseLocksSleepDesc => 'Locks apps from bedtime until Fajr.';

  @override
  String get showcaseLocksDailyDesc => 'A daily time limit for apps.';

  @override
  String get showcaseLocksPermissionsDesc =>
      'Every lock needs these permissions. A green tick means given; otherwise tap \"Give\".';

  @override
  String get appGuideTourRoutineGoals => 'Routine: Goals';

  @override
  String get appGuideTourRoutineTime => 'Routine: Time and focus';

  @override
  String get appGuideTourDhikrReminders => 'Durood and Istighfar reminders';

  @override
  String get appGuideReadGuide => 'Read guide';

  @override
  String get reflectionMoodRequired => 'Pick today\'s mood';

  @override
  String get reflectionMistakeRequired => 'Write the mistake or sin';

  @override
  String get reflectionSaved => 'Saved';

  @override
  String get reflectionDeleted => 'Deleted';

  @override
  String get reflectionShowMore => 'Show more';

  @override
  String get reflectionSaveChanges => 'Save changes';

  @override
  String get reflectionEditingEntry => 'Editing a saved entry';

  @override
  String get reflectionShortNoteOptional => 'Short note (optional)';

  @override
  String get reflectionTooOldToChange =>
      'Older than 7 days, so it can only be deleted.';

  @override
  String get reflectionChangeFailed =>
      'Not saved. Only entries from the last 7 days can be changed.';

  @override
  String get reflectionDaySavedNote =>
      'This day\'s muhasabah is saved. Change it and save again to update it.';

  @override
  String get reflectionUpdateMuhasabah => 'Update muhasabah';

  @override
  String get homeSignInTitle => 'Back up your record';

  @override
  String get homeSignInDesc =>
      'Sign in and your amal record stays safe when you change phones or reinstall';

  @override
  String get homeSignInAction => 'Sign in';

  @override
  String get batteryUnrestrictedHint =>
      'So reminders ring on time, set this app\'s battery use to Unrestricted, or turn off battery optimization for it.';

  @override
  String routineStickyTitle(String time, String range) {
    return 'Now: $time ($range)';
  }

  @override
  String routineStickyLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString left';
  }

  @override
  String get routineStickyEmpty => 'Keep going with this time';

  @override
  String get routineStickyChannel => 'Routine running';

  @override
  String get routineStickyChannelDescription =>
      'Stays while a routine time runs, for the times you turned it on for';

  @override
  String get routineStickyTimeOn => 'Keep a notification while this time runs';

  @override
  String get routineStickyTimeOff =>
      'Stop the notification while this time runs';

  @override
  String get routineSupportTitle => 'Routine support';

  @override
  String get routineSupportHint =>
      'A notification when each time starts, kept while it runs, with a Done button; missed times come together to re-plan';

  @override
  String get routineSupportDone => 'Done ✓';

  @override
  String routineSupportMissedTitle(String count) {
    return '$count left undone';
  }

  @override
  String get routineSupportReplan => 'Re-plan';

  @override
  String get routineSupportSkipAll => 'Skip all today';

  @override
  String routineSupportSummaryTitle(String done, String total) {
    return '$done of $total done today';
  }

  @override
  String get routineSupportSummaryAllDone =>
      'MashaAllah! The whole routine is done today';

  @override
  String get routineSupportLater => 'The rest tomorrow';

  @override
  String routineSupportSummaryLabel(String time) {
    return 'Day summary: $time';
  }

  @override
  String get routineSupportSummaryHint =>
      'How the day went, the rest to tomorrow';

  @override
  String get routineSupportSummaryChange => 'Change the summary time';

  @override
  String get routineSupportReplanTitle => 'Re-plan what is left';

  @override
  String get routineSupportAllNow => 'Start now, one after another';

  @override
  String get routineSupportFreeSlots => 'Later today, in free time';

  @override
  String get routineSupportAllTomorrow => 'All tomorrow';

  @override
  String get routineSupportDidIt => 'Did it ✓';

  @override
  String get routineSupportDoNow => 'Do it now';

  @override
  String get routineSupportSkipToday => 'Skip today';

  @override
  String get routineSupportNoRoom => 'no room today';

  @override
  String get routineSupportConfirm => 'Plan it like this';

  @override
  String get routineSupportNothingLeft => 'All set, nothing left';

  @override
  String get presetThreeQuls => 'Three Quls (Ikhlas, Falaq, Nas)';

  @override
  String get presetThreeQulsNote =>
      'Surah Ikhlas, Falaq and Nas read together count once.\nThree times in the morning and evening (Abu Dawud 5082).';

  @override
  String get presetBismillahilladhi =>
      'Bismillahilladhi la yadurru · بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ';

  @override
  String get presetBismillahilladhiNote =>
      'Bismillahilladhi la yadurru ma\'asmihi shay\'un fil-ardi wa la fis-sama\'i wa huwas-sami\'ul-\'alim.\nIn the name of Allah, with whose name nothing on earth or in the heaven can harm, and He is the All-Hearing, the All-Knowing.\nThree times in the morning and evening (Tirmidhi 3388).';

  @override
  String get presetHasbiyallahu =>
      'Hasbiyallahu la ilaha illa huwa · حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ';

  @override
  String get presetHasbiyallahuNote =>
      'Hasbiyallahu la ilaha illa huwa, \'alayhi tawakkaltu wa huwa rabbul-\'arshil-\'azim.\nAllah is sufficient for me; there is no god but Him; in Him I trust, and He is the Lord of the Mighty Throne.\nSeven times in the morning and evening (Abu Dawud 5081).';

  @override
  String get challengeNiyamahWeek1 => 'Niyamah Amal Challenge · Week 1';

  @override
  String challengeStartsOn(String date) {
    return 'Starts $date. You can begin the amal now.';
  }

  @override
  String get challengeEndedNote =>
      'The challenge is over. JazakAllahu khayran for taking part.';

  @override
  String get challengeJoin => 'Join';

  @override
  String get challengeSignInToJoin => 'Sign in to join';

  @override
  String get challengeIntro =>
      'Istighfar and Durood at least 100 times a day (any time, as many as you like), and the three Quls and 3 duas morning and evening, for 5 days.';

  @override
  String get challengeJoinTitle => 'Join the challenge';

  @override
  String get challengeJoinBody =>
      'The dhikr go to your Dhikr page and miswak to your Amal page. One you already have is not made twice; its target only goes up if it is lower.';

  @override
  String get challengeConsent =>
      'By joining, everyone can see this name and your Istighfar, Durood and morning and evening amal counts for the challenge days on the leaderboard. Your email is not shown.';

  @override
  String get challengeItemPresent => 'Already there';

  @override
  String get challengeItemAdd => 'Will be added';

  @override
  String get challengeJoined => 'You joined the challenge';

  @override
  String challengeDaysDone(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$doneString of $totalString days complete';
  }

  @override
  String get challengeTodayLeft => 'Left today';

  @override
  String get challengeTodayDone => 'Today is complete, alhamdulillah';

  @override
  String challengeDayShort(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'D$dayString';
  }

  @override
  String get challengeJoinFailed => 'Couldn\'t join. Please try again.';

  @override
  String get challengeDetailTitle => 'Challenge record';

  @override
  String get challengeSeeDetails => 'See all days';

  @override
  String get challengeDhikrHeading => 'Dhikr';

  @override
  String get challengeNotStarted => 'The challenge has not started yet.';

  @override
  String get challengeDhikrTargetHeading => 'Dhikr (day target)';

  @override
  String get challengeDayCompleteRow => 'Day complete';

  @override
  String get challengeRunningShort => 'now';

  @override
  String get challengeTodayShort => 'today';

  @override
  String challengeDayRunning(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'day $dayString running';
  }

  @override
  String get challengeShortIstighfar => 'Istighfar';

  @override
  String get challengeShortDurood => 'Durood';

  @override
  String get challengeShortThreeQuls => '3 Quls';

  @override
  String get challengeShortAjirni => 'Ajirni';

  @override
  String get challengeShortBismillah => 'Bismillah';

  @override
  String get challengeShortHasbiyallah => 'Hasbiyallah';

  @override
  String challengePerDay(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'at least $countString times a day, as many as you like';
  }

  @override
  String challengePerMorningEvening(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString times morning and evening';
  }

  @override
  String get challengeAfterFivePrayers => 'After the five daily prayers';

  @override
  String get challengeHandleLabel => 'Your name on the leaderboard';

  @override
  String get challengeHandleHelper =>
      '3-20 characters: letters, digits, _ and . (not your email)';

  @override
  String get challengeHandleEmpty => 'Write a name';

  @override
  String get challengeHandleInvalid =>
      'Use 3 to 20 characters: letters, digits, _ and . only';

  @override
  String get challengeHandleTaken =>
      'Someone already has this name. Names must be unique, try another one.';

  @override
  String get challengeHandleOffline =>
      'Checking the name needs the internet. Check your connection and try again.';

  @override
  String get challengeTabMine => 'My record';

  @override
  String get challengeTabLeaderboard => 'Leaderboard';

  @override
  String get challengeLeaderboardTitle => 'Amal Challenge Week 1';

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

    return '$doneString/$daysString days complete · $totalString dhikr in all';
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
  String get challengeLeaderboardYou => 'you';

  @override
  String challengeLeaderboardYourRank(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return 'Your place: #$rankString';
  }

  @override
  String get challengeLeaderboardEmpty => 'No one here yet.';

  @override
  String get challengeLeaderboardError =>
      'Couldn\'t load the leaderboard. Check your internet and try again.';

  @override
  String get challengeLeaderboardRetry => 'Try again';

  @override
  String get challengeLeaderboardNote =>
      'Ranked by complete days, then by all dhikr. Counts reach it a few seconds after you count; pull down to refresh.';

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

    return 'Day $dayString today · $leftString days left';
  }

  @override
  String get challengeLbLastDay => 'Last day today';

  @override
  String challengeLbStartsOn(String date) {
    return 'Starts $date';
  }

  @override
  String get challengeLbEnded => 'The challenge is over';

  @override
  String get challengeLbPeople => 'taking part';

  @override
  String get challengeLbNoMissPeople => 'missed no day';

  @override
  String get challengeLbTotalDhikr => 'dhikr in all';

  @override
  String challengeLbFilterAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Everyone · $countString';
  }

  @override
  String get challengeLbFilterNoMiss => 'No day missed';

  @override
  String get challengeLbSearch => 'Search a name';

  @override
  String get challengeLbSearchClear => 'Close search';

  @override
  String get challengeLbNoMatch => 'No one found';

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

    return '$doneString/$daysString days';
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

    return '$fromString–$toString of $totalString';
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

    return 'Page $pageString';
  }

  @override
  String get challengeLbPrevious => 'Previous page';

  @override
  String get challengeLbNext => 'Next page';

  @override
  String get challengeLbOrderNote =>
      'More complete days first; on a tie, more dhikr. Pull down to refresh.';

  @override
  String challengeLbMeTitle(String handle) {
    return 'You · $handle';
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

    return '$doneString/$daysString days · $totalString dhikr';
  }

  @override
  String challengeLbMeHint(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return '~#$rankString if you complete today';
  }

  @override
  String get challengeLbShowMe => 'Show me';

  @override
  String challengeLbRank(int rank) {
    final intl.NumberFormat rankNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String rankString = rankNumberFormat.format(rank);

    return '#$rankString';
  }

  @override
  String get dhikrTapTimeOver => 'This dhikr\'s times are over today';

  @override
  String dhikrGateFrom(String clock) {
    return 'Counts from $clock';
  }

  @override
  String dhikrGateOver(String done, String target) {
    return 'Time over · $done/$target';
  }

  @override
  String get dhikrGateOverShort => 'Time over';

  @override
  String get dhikrGateAllDone => 'All of today\'s times done';

  @override
  String get dhikrMarkDone => 'I did it';

  @override
  String get dhikrMarkDoneHint =>
      'Read it without the phone? Mark the whole count at once.';

  @override
  String dhikrSessionNotYet(String time, String clock) {
    return '$time starts at $clock. You can count then; for now you can read.';
  }

  @override
  String dhikrSessionOver(String time) {
    return '$time is over. Read it without the phone? Tap “I did it”.';
  }

  @override
  String dhikrSessionClosed(String time) {
    return '$time is over; it can no longer be changed.';
  }

  @override
  String get dhikrRulesTooltip => 'How dhikr is counted';

  @override
  String get dhikrRulesTitle => 'How dhikr is counted';

  @override
  String get dhikrRulesIntro =>
      'One rule everywhere: the Dhikr page, the routine and the widget. Wherever you count, it adds to the same count.';

  @override
  String get dhikrRuleTimedTitle => 'Dhikr of a time';

  @override
  String get dhikrRuleTimedBody =>
      'A dhikr set for a time (after Fajr, after Maghrib…) is counted only while that time runs. Its card shows only that time\'s count, e.g. 3/7.';

  @override
  String get dhikrRuleEarlyTitle => 'Before its time';

  @override
  String get dhikrRuleEarlyBody =>
      'The + button stays grey and says when counting opens, e.g. “Counts from 5:41 PM”.';

  @override
  String get dhikrRuleLateTitle => 'After its time';

  @override
  String get dhikrRuleLateBody =>
      'It is no longer counted. If you read it without the phone at hand, tap “I did it” on its card until midnight that day: the whole count is marked at once.';

  @override
  String get dhikrRuleAnytimeTitle => 'Anytime dhikr';

  @override
  String get dhikrRuleAnytimeBody =>
      'Durood, Istighfar or any dhikr without a time can be counted all day. To count a dhikr all day, edit it and remove its times.';

  @override
  String get dhikrRulePastTitle => 'Earlier days';

  @override
  String get dhikrRulePastBody =>
      'A time\'s dhikr of an earlier day can no longer be changed.';

  @override
  String get dhikrRuleReminderTitle => 'Durood & Istighfar reminders';

  @override
  String get dhikrRuleReminderBody =>
      'Durood and Istighfar reminders are on from the start, every 30 minutes. Tap \"Recited\" on the notification or \"+\" on the card: both count on the same card, all day. How often, how many and until when can all be changed from \"Reminder\" in the card\'s menu, or in Settings. So there is no need to make your own dhikr for these two.';

  @override
  String dhikrReminderScheduleNote(String interval, String count) {
    return 'Every $interval, $count each';
  }

  @override
  String get dhikrAddDuroodHint =>
      'No need to add Durood or Istighfar yourself. Their reminders are on from the start (every 30 minutes), and the first \"Recited\" puts their card on the Dhikr page. How often and how many can be changed.';

  @override
  String get dhikrAddDuroodHintAction => 'Reminder settings';

  @override
  String get challengeRulesTooltip => 'Challenge rules';

  @override
  String get challengeRulesTitle => 'Challenge rules';

  @override
  String challengeRulesIntro(String days) {
    return 'Complete each day\'s amal, $days days in a row.';
  }

  @override
  String get challengeRuleDatesTitle => 'When';

  @override
  String challengeRuleDatesBody(String from, String to, String days) {
    return '$from to $to, $days days in a row. You can do the amal before it starts too, to get used to it; the challenge record and the leaderboard start on $from.';
  }

  @override
  String get challengeRuleDailyTitle => 'Each day\'s amal';

  @override
  String get challengeRuleCompleteTitle => 'A complete day';

  @override
  String get challengeRuleCompleteBody =>
      'A day is complete when every dhikr reaches its target: the “Day complete” row gets a tick. If even one is left, the day is not complete.';

  @override
  String get challengeRuleTimesTitle => 'Morning and evening dhikr';

  @override
  String get challengeRuleTimesBody =>
      'These are counted only within their time, after Fajr and after Maghrib, not before or after it. Read them without the phone at hand? Tap “I did it” on the card until midnight that day to mark the whole count. Istighfar and Durood count at any time of the day.';

  @override
  String get challengeRuleBoardTitle => 'Leaderboard';

  @override
  String get challengeRuleBoardBody =>
      'More complete days come first; on a tie, the total dhikr decides. Counts reach the leaderboard a few seconds after you count; this needs the internet.';

  @override
  String get challengeRuleNameTitle => 'Your name';

  @override
  String get challengeRuleNameBody =>
      'Everyone sees the name you chose and your counts on the leaderboard. Nobody sees your email.';

  @override
  String get challengeRuleHonestyTitle => 'Intention';

  @override
  String get challengeRuleHonestyBody =>
      'The app only keeps what you count; it cannot check what was read. Count honestly, for the pleasure of Allah.';

  @override
  String get challengeCardBadge => 'Amal challenge';

  @override
  String get challengeCardLocked =>
      'This is an amal challenge card. Its count and times can\'t be changed until the challenge ends.';

  @override
  String get challengeCardNoRemove =>
      'This is an amal challenge card. You can remove it after the challenge ends on 16 December.';

  @override
  String get challengeTodayDhikrButton => 'Today\'s dhikr';

  @override
  String get challengeTodayDhikrTitle => 'Today\'s challenge dhikr';

  @override
  String get challengeTodayDhikrHint =>
      'The 4 morning/evening dhikr count only in the times after Fajr and after Maghrib. Once a time is over, tap \"I did it\" until midnight. Istighfar and Durood: all day, as many as you like.';

  @override
  String get challengeTodayDhikrEmpty =>
      'The challenge\'s cards aren\'t here yet. Open this again in a moment.';

  @override
  String get challengeRuleCardsTitle => 'Which cards count';

  @override
  String get challengeRuleCardsBody =>
      'Only the 6 cards added when you joined count; they say \"Amal challenge\". Other cards you made yourself are not counted.\n• Istighfar and Durood: 100 completes the day, and you can keep counting as many as you like. \"Recited\" on the Durood/Istighfar reminder adds to these cards too.\n• The 4 morning and evening dhikr: each time has a fixed count (20 in the morning, 20 in the evening); more is not counted.';

  @override
  String get appUpdateTitle => 'A new update is here';

  @override
  String get appUpdateBody =>
      'A new version of the app is available. Update now so everything works as it should.';

  @override
  String get appUpdateNow => 'Update';

  @override
  String get appUpdateLater => 'Later';

  @override
  String get alarmGuardSection => 'Alarm';

  @override
  String get alarmGuardTitle => 'Strict alarm';

  @override
  String get alarmGuardSwitch => 'Strict alarm protection';

  @override
  String get alarmGuardSubtitle =>
      'A ringing alarm can\'t be escaped before its mission is done';

  @override
  String get alarmGuardWhatTitle => 'While an alarm with a mission rings';

  @override
  String get alarmGuardWhatReboot =>
      'Turning the phone off or restarting it doesn\'t help: the alarm rings again as soon as the phone is on and unlocked (up to 3 hours late).';

  @override
  String get alarmGuardWhatVolume =>
      'The volume can\'t be turned down. The alarm stays at least at 80 % and your volume comes back afterwards.';

  @override
  String get alarmGuardWhatPower =>
      'The power menu closes at once, so the phone can\'t be turned off from it (needs the accessibility permission).';

  @override
  String get alarmGuardWhatUninstall =>
      'The app can\'t be uninstalled or force stopped, and its pages in Settings close (needs device admin and accessibility).';

  @override
  String get alarmGuardLimits =>
      'Only alarms with a mission are protected, and at most for 30 minutes after one starts. No app can stop a forced restart (holding power and volume) or safe mode; the alarm then rings again when the phone is back on. Emergency calls always work from the lock screen.';

  @override
  String get alarmGuardAccessibilityTitle => 'Power menu and settings guard';

  @override
  String get alarmGuardAccessibilityNeed =>
      'Turn on “Amal Tracker strict alarm and content filter” under Accessibility';

  @override
  String get alarmGuardAdminTitle => 'Block uninstall';

  @override
  String get alarmGuardAdminNeed => 'Optional: turn on device admin';

  @override
  String get alarmGuardAdminRemove => 'Turn off';

  @override
  String alarmGuardMissingCount(String count) {
    return '$count permission(s) missing';
  }

  @override
  String get alarmGuardDisclosureTitle => 'Accessibility for strict alarm';

  @override
  String get alarmGuardDisclosureBody =>
      'Amal Tracker uses Android\'s accessibility service only for strict alarm protection, and only while an alarm with a mission is ringing (at most 30 minutes).\n\nThen it:\n• closes the power menu,\n• closes this app\'s pages in Settings (app info, force stop, uninstall), any uninstall dialog for this app and the screen lock prompt for turning off its device admin,\n• ignores the volume keys,\nand shows the alarm again.\n\nTo recognise those screens it reads only the titles and button texts of the power menu, Settings, the package installer and the home screen\'s dialogs. For this it does not read other apps, and nothing is saved or sent anywhere. (The content filter uses the same service only if you turn it on, and explains it there.)\n\nYou can turn it off any time here or in Android\'s Accessibility settings.';

  @override
  String get alarmGuardDisclosureAgree => 'Agree and continue';

  @override
  String get alarmGuardDisclosureDecline => 'Not now';

  @override
  String get contentFilterSection => 'Protection';

  @override
  String get contentFilterTitle => 'Content filter';

  @override
  String get contentFilterSubtitle =>
      'Blocks adult sites, forces SafeSearch, limits short videos';

  @override
  String get contentFilterIntro =>
      'Free, and it runs on your phone. Only website names (DNS) go through the filter: a family DNS service (Cloudflare for Families, with CleanBrowsing as a backup) blocks adult and harmful sites, and Google, Bing and YouTube are kept in their safe modes. All your other internet traffic goes out as before, so nothing gets slower.';

  @override
  String get contentFilterDnsSwitch => 'Block adult sites';

  @override
  String get contentFilterDnsHint => 'Works in every browser and app';

  @override
  String get contentFilterSafeSearch =>
      'SafeSearch on Google, Bing and DuckDuckGo';

  @override
  String get contentFilterYoutubeTitle => 'YouTube Restricted Mode';

  @override
  String get contentFilterYoutubeOff => 'Off';

  @override
  String get contentFilterYoutubeModerate => 'Moderate';

  @override
  String get contentFilterYoutubeStrict => 'Strict';

  @override
  String get contentFilterYoutubeHint =>
      'Moderate hides most mature videos; lectures and lessons still play. Strict hides much more, also many ordinary videos.';

  @override
  String get contentFilterShortsTitle => 'Short videos';

  @override
  String get contentFilterShortsHint =>
      'YouTube Shorts, Instagram Reels, TikTok, Likee, Snack Video';

  @override
  String get contentFilterShortsOff => 'Allowed';

  @override
  String get contentFilterShortsBlock => 'Block';

  @override
  String get contentFilterShortsLimit => 'Daily limit';

  @override
  String contentFilterShortsMinutes(String minutes) {
    return '$minutes min a day';
  }

  @override
  String contentFilterShortsToday(String minutes) {
    return 'Today: $minutes min';
  }

  @override
  String get contentFilterKeywords => 'Block searches with bad words';

  @override
  String get contentFilterKeywordsHint =>
      'In Chrome, Samsung Internet, Firefox, Opera, Edge, Brave and others, in Bangla and English';

  @override
  String get contentFilterNeedsAccessibility =>
      'Short videos and searches need the accessibility permission below.';

  @override
  String get contentFilterAccessibilityTitle => 'Accessibility';

  @override
  String get contentFilterAccessibilityNeed =>
      'Turn on “Amal Tracker strict alarm and content filter” under Accessibility';

  @override
  String get contentFilterStatusTitle => 'Status';

  @override
  String get contentFilterRunning => 'The filter is running';

  @override
  String get contentFilterStopped =>
      'The filter is not running. Tap to start it again.';

  @override
  String get contentFilterOtherVpn =>
      'Another VPN is on, so the filter stopped. Only one VPN can run at a time.';

  @override
  String get contentFilterSelfTestFailed =>
      'The filter stopped by itself: the internet did not work with it on this phone. Tap to try again.';

  @override
  String get contentFilterSelfTestToast =>
      'Content filter stopped: the internet did not work with it on this phone.';

  @override
  String contentFilterBlockedToday(String count) {
    return 'Blocked today: $count';
  }

  @override
  String get contentFilterAlwaysOnTitle => 'Keep it on after a restart';

  @override
  String get contentFilterAlwaysOnBody =>
      'In Android\'s VPN settings, tap the gear next to Amal Tracker and turn on “Always-on VPN”. Then Android starts the filter by itself.';

  @override
  String get contentFilterOpenVpnSettings => 'Open VPN settings';

  @override
  String get contentFilterPrivateDnsTitle => 'Extra layer: Private DNS';

  @override
  String get contentFilterPrivateDnsBody =>
      'Android can filter by itself too, even without this app. In Settings → Network & internet (on Samsung: Connections → More connection settings) → Private DNS, choose “Private DNS provider hostname” and enter:';

  @override
  String get contentFilterPrivateDnsCopy => 'Copy';

  @override
  String get contentFilterPrivateDnsCopied => 'Copied';

  @override
  String get contentFilterPrivateDnsOpen => 'Open settings';

  @override
  String get contentFilterPrivateDnsFamily =>
      'Private DNS: a family filter is set';

  @override
  String contentFilterPrivateDnsOther(String host) {
    return 'Private DNS is set to another server ($host). It is used instead of the filter; enter the host above or set Private DNS to Automatic.';
  }

  @override
  String get contentFilterHardHint =>
      'Hard (with a mentor): this app\'s pages in Settings, its uninstall and other VPN prompts stay closed. Turning anything off waits 5 minutes first, and your mentor sees it.';

  @override
  String get contentFilterLimits =>
      'No filter catches everything, and a determined person can still get around it (safe mode, another phone). It is a strong help, not a guarantee.';

  @override
  String get contentFilterVpnDisclosureTitle => 'About the VPN';

  @override
  String get contentFilterVpnDisclosureBody =>
      'Android will ask you to let Amal Tracker set up a VPN. It is a filter on this phone, not a server: only website names (DNS questions) go through it, on to a family DNS service (Cloudflare for Families, CleanBrowsing). The rest of your traffic is not touched, read or sent anywhere, and no ads are blocked or changed. Only a count of blocked names per day stays on the phone.\n\nOnly one VPN can run at a time.';

  @override
  String get contentFilterA11yDisclosureTitle =>
      'Accessibility for the content filter';

  @override
  String get contentFilterA11yDisclosureBody =>
      'To close short videos and blocked searches, Amal Tracker uses Android\'s accessibility service (the same one as strict alarm). It then:\n• looks for the short video screen (by its id) in YouTube, Instagram and TikTok-like apps, and closes it or counts its minutes,\n• reads the address bar of browsers and closes a page whose address or search has a blocked word,\n• in hard mode with a mentor, closes this app\'s pages in Settings and other VPN prompts.\n\nIt reads nothing else. It keeps only today\'s short video minutes and a count of blocked pages on the phone, and sends nothing anywhere. You can turn it off any time here or in Android\'s Accessibility settings.';

  @override
  String get contentFilterVpnDenied =>
      'The VPN was not allowed, so the filter stays off.';

  @override
  String get contentFilterChannel => 'Content filter';

  @override
  String get contentFilterNotificationTitle => 'Content filter is on';

  @override
  String get contentFilterNotificationBody =>
      'Adult sites are blocked and SafeSearch is on.';

  @override
  String get contentFilterSessionName => 'Amal Tracker filter';

  @override
  String get contentFilterShortsBlockedToast =>
      'Short videos are off in Amal Tracker.';

  @override
  String get contentFilterShortsLimitToast =>
      'Today\'s short video time is used up.';

  @override
  String get contentFilterKeywordToast =>
      'The content filter blocked this search.';

  @override
  String get mentorAlertFilterOff => 'Turned the content filter off';

  @override
  String get settingsPrayerTrackingSubtitle =>
      'The prayer page, widgets and reminders follow this';

  @override
  String get settingsHowToUseTitle => 'How to use';

  @override
  String get settingsHowToUseSubtitle =>
      'Video guides and the full guide on our website';

  @override
  String get locksPermissionsAllGiven => 'Both permissions are given';

  @override
  String get reminderMoreOptions => 'More options';

  @override
  String get reminderMoreOptionsAlarmHint =>
      'Snooze, ringtone, mission, your own message';

  @override
  String get reminderMoreOptionsAlarmOnlyHint => 'Snooze, ringtone, mission';

  @override
  String get reminderMoreOptionsMessageHint => 'Your own message';

  @override
  String get quickActionsArrange => 'Arrange';

  @override
  String get quickActionsArrangeTitle => 'Arrange quick actions';

  @override
  String get quickActionsArrangeHint =>
      'Turn each one on or off, drag to change the order.';

  @override
  String get quickActionsArrangeReset => 'Reset';

  @override
  String get quickActionsArrangeDone => 'Done';

  @override
  String get quickFocusLabel => 'Focus timer';

  @override
  String get quickKazaLabel => 'Kaza';

  @override
  String get quickJamaatLabel => 'Jamaat times';

  @override
  String get quickReadingLabel => 'Quran & reading';

  @override
  String quickStatusLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString left';
  }

  @override
  String get quickStatusAllDone => 'All done';

  @override
  String get quickStatusNothing => 'Nothing yet';

  @override
  String quickStatusOn(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString on';
  }

  @override
  String get quickStatusWritten => 'Written today';

  @override
  String get quickStatusNotWritten => 'Not yet today';

  @override
  String quickStatusToday(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Today $percentString%';
  }

  @override
  String get quickStatusRunning => 'Running';

  @override
  String quickStatusMinutes(int minutes) {
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    return '$minutesString min today';
  }

  @override
  String get quickStatusStart => 'Start';

  @override
  String get quickStatusKaza => 'Missed prayers';

  @override
  String quickStatusJamaatSet(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString set';
  }

  @override
  String get quickStatusJamaatNone => 'Set times';

  @override
  String get quickStatusDua => 'Daily duas';

  @override
  String get quickStatusFriends => 'Together';

  @override
  String get dhikrCardTitle => 'Durood & Istighfar';

  @override
  String dhikrCardToday(int count, int target) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return 'Today $countString/$targetString';
  }

  @override
  String dhikrCardTodayCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Today $countString';
  }

  @override
  String get dhikrCardOff => 'Reminders off';

  @override
  String get dhikrCardPausedToday => 'Off for today';

  @override
  String dhikrCardDurood(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Durood +$countString';
  }

  @override
  String dhikrCardIstighfar(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Istighfar +$countString';
  }

  @override
  String dhikrCardAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '+$countString added';
  }

  @override
  String get dhikrCardNotAdded => 'Could not add';

  @override
  String get dhikrCardSwitch => 'Durood & Istighfar reminders';

  @override
  String get morePageSubtitle => 'Every part of the app in one place';

  @override
  String get moreGroupWorship => 'Worship';

  @override
  String get moreGroupDay => 'Plan the day';

  @override
  String get moreGroupProgress => 'Progress & friends';

  @override
  String get moreGuestName => 'Guest';

  @override
  String get moreGuestHint => 'Sign in to keep a backup';

  @override
  String get moreProfileHint => 'Profile & sync';

  @override
  String get quickStatusReading => 'Today\'s reading';

  @override
  String get quickFriendsLabel => 'With friends';

  @override
  String statsTakbirUlaStreak(String days, String goal) {
    return '$days/$goal days in a row';
  }

  @override
  String statsTakbirUlaPrayers(String count, String total) {
    return '$count/$total prayers with takbir-e-ula';
  }

  @override
  String statsTakbirUlaFullDays(String days, String total) {
    return 'All five on $days of $total days';
  }

  @override
  String get quranSurahsTab => 'Surahs';

  @override
  String get quranJuzTab => 'Juz';

  @override
  String get quranBookmarksTab => 'Bookmarks';

  @override
  String get quranSearchHint =>
      'Surah, 2:255, page 302, an Arabic word or words of the meaning (e.g. patience)';

  @override
  String get quranContinueReading => 'Continue reading';

  @override
  String get quranStartReading => 'Start reading the Quran';

  @override
  String get quranStartReadingHint =>
      'Start from Al-Fatihah. Next time it opens where you stopped.';

  @override
  String quranSurahAyah(String surah, String ayah) {
    return '$surah, ayah $ayah';
  }

  @override
  String quranSurahName(String name) {
    return 'Surah $name';
  }

  @override
  String quranAyahCount(String count) {
    return '$count ayahs';
  }

  @override
  String get quranMakki => 'Makki';

  @override
  String get quranMadani => 'Madani';

  @override
  String quranJuzNumber(String number) {
    return 'Juz $number';
  }

  @override
  String quranPageNumber(String number) {
    return 'Page $number';
  }

  @override
  String quranHizbNumber(String number) {
    return 'Hizb $number';
  }

  @override
  String quranHizbQuarter(String number, String fraction) {
    return 'Hizb $number, $fraction';
  }

  @override
  String quranJuzStart(String surah, String ayah) {
    return 'Starts at $surah $ayah';
  }

  @override
  String get quranGoToPage => 'Go to page';

  @override
  String get quranGoToPageHint => '1 to 604';

  @override
  String get quranOpen => 'Open';

  @override
  String get quranInvalidPage => 'Enter a page from 1 to 604.';

  @override
  String get quranSajdaHint => 'Sajda ayah';

  @override
  String get quranBookmarkAdd => 'Bookmark';

  @override
  String get quranBookmarkRemove => 'Remove bookmark';

  @override
  String get quranBookmarkAdded => 'Bookmarked';

  @override
  String get quranBookmarkRemoved => 'Bookmark removed';

  @override
  String get quranBookmarkEdit => 'Name and colour';

  @override
  String get quranBookmarkLabelHint => 'Name (optional)';

  @override
  String get quranBookmarksEmpty =>
      'No bookmarks yet. Long-press an ayah to bookmark it.';

  @override
  String get quranCopyAyah => 'Copy';

  @override
  String get quranCopied => 'Ayah copied';

  @override
  String get quranCopySource => 'Source: Tanzil.net';

  @override
  String get quranReaderSettings => 'Reading settings';

  @override
  String get quranReaderFontNote =>
      'These apply to the Quran only. Dua pages follow Settings, Text & reading.';

  @override
  String get quranPreviousSurah => 'Previous surah';

  @override
  String get quranNextSurah => 'Next surah';

  @override
  String get quranAcknowledgements => 'Acknowledgements';

  @override
  String get quranAcknowledgementsSubtitle =>
      'Where the Quran text and fonts come from';

  @override
  String get quranAckTextTitle => 'Quran text: Tanzil Project';

  @override
  String get quranAckTextBody =>
      'The Arabic text (Uthmani) and its data (surahs, juz, hizb, ruku, the 604 pages of the Madani mushaf and the sajdas) are from the Tanzil Project. The text is kept exactly as published; nothing in it has been changed.';

  @override
  String get quranAckOpenTanzil => 'Open tanzil.net';

  @override
  String get quranAckNoticeTitle => 'Tanzil\'s notice, as in the file';

  @override
  String get quranAckDisplayNote =>
      'Each font is given the text in the form it draws correctly (for example the standing fatha on the letter). Only what is drawn changes; the stored text stays exactly as Tanzil\'s.';

  @override
  String get quranAckFontsTitle => 'Fonts';

  @override
  String get quranAckFontHafs =>
      'KFGQPC Hafs: King Fahd Glorious Quran Printing Complex. Free to use, copy and share; not to be sold or changed.';

  @override
  String get quranAckFontOfl =>
      'Amiri Quran, Scheherazade New and Noto Naskh Arabic: SIL Open Font License.';

  @override
  String get quranAckFontNoorehuda =>
      'Noorehuda: noorehidayat.org, free to share with the app.';

  @override
  String get quranNoResults => 'Nothing found';

  @override
  String quranSearchAyahs(String count) {
    return 'Ayahs with this word ($count)';
  }

  @override
  String quranSearchShowingFirst(String count) {
    return 'Showing the first $count.';
  }

  @override
  String quranSearchOpenAyah(String ref) {
    return 'Open $ref';
  }

  @override
  String get quranLoadError => 'The Quran text could not be opened.';

  @override
  String get quranTryAgain => 'Try again';

  @override
  String quranJuzPage(String juz, String page) {
    return 'Juz $juz · Page $page';
  }

  @override
  String quranAyahNumberLabel(String number) {
    return 'Ayah $number';
  }

  @override
  String get quranFractionQuarter => '¼';

  @override
  String get quranFractionHalf => '½';

  @override
  String get quranFractionThreeQuarters => '¾';

  @override
  String quranRangeLabel(String surah, String from, String to) {
    return '$surah, ayahs $from–$to';
  }

  @override
  String quranSearchOpenRange(String range) {
    return 'Read $range';
  }

  @override
  String get quranRangeDone => 'You have read this part';

  @override
  String get quranRangeContinue => 'Keep reading from the next ayah';

  @override
  String get quranRangeWholeSurah => 'Read the whole surah';

  @override
  String get quranHomeSubtitle => 'Read the whole Quran in Arabic';

  @override
  String get quranFontKitab => 'Kitab';

  @override
  String get quranAckFontKitab =>
      'Kitab: Quran Academy (github.com/quranacademy/kitab-font), based on SIL\'s Scheherazade. SIL Open Font License 1.1.';

  @override
  String get quranStoryMode => 'Story mode';

  @override
  String quranSearchStoryRange(String range) {
    return 'Read $range one ayah at a time';
  }

  @override
  String get quranStoryHint => 'Swipe up or tap for the next ayah';

  @override
  String get quranStoryPrevious => 'Previous ayah';

  @override
  String get quranStoryNext => 'Next ayah';

  @override
  String quranStoryNextSurah(String surah) {
    return 'Next: $surah';
  }

  @override
  String get quranStoryAgain => 'Start again';

  @override
  String get quranStoryClose => 'Close';

  @override
  String duaStoryTitle(String query) {
    return 'Search: $query';
  }

  @override
  String get duaStoryHint => 'Swipe up for the next dua';

  @override
  String get duaStoryDone => 'You have seen every dua found';

  @override
  String get duaStoryBack => 'Back to search';

  @override
  String get quranPageMode => 'Page view';

  @override
  String get quranAyahByAyah => 'Ayah by ayah';

  @override
  String quranPageOf(String page, String total) {
    return 'Page $page of $total';
  }

  @override
  String get quranFocusLine => 'Mark the ayah I\'m reading';

  @override
  String get quranFocusLineHint =>
      'A light tint on the ayah at the top, so you don\'t lose your place.';

  @override
  String get quranKeepScreenOn => 'Keep the screen on';

  @override
  String get quranKeepScreenOnHint =>
      'The screen won\'t turn off while the Quran is open.';

  @override
  String get quranShareImage => 'Share as picture';

  @override
  String get quranShare => 'Share';

  @override
  String get quranShareFailed =>
      'Couldn\'t make the picture. Please try again.';

  @override
  String quranShareFooter(String app) {
    return 'Quran text: Tanzil.net · $app';
  }

  @override
  String quranTimeLeftSurah(String minutes) {
    return 'Surah: about $minutes min left';
  }

  @override
  String quranTimeLeftJuz(String minutes) {
    return 'juz: about $minutes min';
  }

  @override
  String quranTimeLeftRange(String minutes) {
    return 'About $minutes min to the end of this part';
  }

  @override
  String quranGoBack(String place) {
    return 'Back to $place';
  }

  @override
  String partnerAccessWhatSees(String name) {
    return 'What will $name see of you?';
  }

  @override
  String partnerAccessWhatYouShow(String name) {
    return 'What will you show $name?';
  }

  @override
  String get partnerAccessSummary => 'Summary';

  @override
  String get partnerAccessSummaryHint => 'Like now: %, streak, calendar';

  @override
  String get partnerAccessFull => 'Full';

  @override
  String get partnerAccessFullHint => 'Day by day, the parts you choose';

  @override
  String get partnerAccessPartsTitle => 'Which parts';

  @override
  String get partnerAccessSelectAll => 'Select all';

  @override
  String get partnerScopePrayer => 'Prayer (each waqt)';

  @override
  String get partnerScopeJamaat => 'Jamaat and takbir-e-ula';

  @override
  String get partnerScopeSunnah => 'Sunnah and witr';

  @override
  String get partnerScopeAmal => 'Daily amal';

  @override
  String get partnerScopeDhikr => 'Dhikr';

  @override
  String get partnerScopeReading => 'Quran and reading';

  @override
  String get partnerScopeKaza => 'Kaza';

  @override
  String get partnerScopeRoutine => 'Planner and routine';

  @override
  String get partnerScopeGoals => 'Goals and focus';

  @override
  String get partnerAccessPrivateTitle => 'Private';

  @override
  String get partnerScopeMood => 'Muhasabah mood and tomorrow\'s niyyah';

  @override
  String get partnerScopeMoodHint => 'Asks once more when turned on';

  @override
  String get partnerAccessMoodConfirmTitle => 'Show mood and niyyah?';

  @override
  String partnerAccessMoodConfirmBody(String name) {
    return '$name will see your muhasabah mood and tomorrow\'s niyyah. Your notes are never shared.';
  }

  @override
  String get partnerAccessMoodConfirmYes => 'Show';

  @override
  String get partnerAccessNever =>
      'Never shared: gunah record · muhasabah notes · location · settings · lock codes';

  @override
  String get partnerAccessOldDays => 'Earlier days';

  @override
  String get partnerAccessFromToday => 'From today';

  @override
  String get partnerAccessAllPast => 'Earlier too';

  @override
  String get partnerAccessHowLong => 'How long';

  @override
  String get partnerAccess7Days => '7 days';

  @override
  String get partnerAccess30Days => '30 days';

  @override
  String get partnerAccessUntilStopped => 'Until I stop it';

  @override
  String get partnerAccessPickParts => 'Choose at least one part';

  @override
  String get partnerAccessDefaultNote =>
      '\"Summary\" is picked to start with. \"Full\" opens the list of parts, all unticked.';

  @override
  String partnerAccessConfirmTitle(String name) {
    return 'Send the request to $name?';
  }

  @override
  String partnerAccessConfirmAcceptTitle(String name) {
    return 'Accept $name\'s request?';
  }

  @override
  String partnerAccessConfirmChangeTitle(String name) {
    return 'Change what $name sees?';
  }

  @override
  String partnerAccessConfirmLead(String name) {
    return '$name will see these, day by day:';
  }

  @override
  String partnerAccessConfirmLeadOnAccept(String name) {
    return 'Once $name accepts, they will see these, day by day:';
  }

  @override
  String partnerAccessConfirmFromDay(String date) {
    return 'From today ($date), not earlier days';
  }

  @override
  String get partnerAccessConfirmAllDays => 'Earlier days too';

  @override
  String get partnerAccessConfirmUntil => 'Until you stop it';

  @override
  String partnerAccessConfirmForDays(String days) {
    return 'For $days days, then summary again';
  }

  @override
  String get partnerAccessConfirmMoodOn => 'Muhasabah mood and niyyah: shown';

  @override
  String get partnerAccessConfirmMoodOff =>
      'Muhasabah mood and niyyah: not shown';

  @override
  String partnerAccessConfirmSummary(String name) {
    return '$name will see only the summary: %, streak, calendar.';
  }

  @override
  String get partnerAccessConfirmFoot =>
      'Never: gunah record · muhasabah notes · location · settings · lock codes. You can stop it any time; it works at once.';

  @override
  String get partnerAccessBack => 'Back';

  @override
  String get partnerAccessSend => 'Send';

  @override
  String get partnerAccessSave => 'Save';

  @override
  String get partnerAccessAccept => 'Accept';

  @override
  String get partnerAccessSendRequest => 'Send request';

  @override
  String partnerAccessAddTitle(String name) {
    return 'Request to $name';
  }

  @override
  String get partnerAccessFullSubtitle => 'Full access: what they will see';

  @override
  String partnerAccessSeesAll(String count) {
    return 'Sees all · $count parts';
  }

  @override
  String partnerAccessSeesSome(String count) {
    return 'Sees $count parts';
  }

  @override
  String get partnerAccessSeesNothing => 'Sees nothing';

  @override
  String get partnerAccessOffered => 'Offered: full';

  @override
  String partnerAccessLastSeen(String time) {
    return 'Last seen: $time';
  }

  @override
  String partnerAccessYouShow(String level) {
    return 'You show: $level';
  }

  @override
  String get partnerAccessShowsYouAll => 'Shows you everything';

  @override
  String partnerAccessShowsYouParts(String count) {
    return 'Shows you $count parts';
  }

  @override
  String get partnerAccessBothSummary => 'You both share a summary';

  @override
  String partnerAccessSeeDay(String name) {
    return 'See $name\'s day';
  }

  @override
  String get partnerAccessSeeStats => 'See stats';

  @override
  String get partnerAccessMenu => 'Access';

  @override
  String partnerAccessSheetTitle(String name) {
    return '$name\'s access';
  }

  @override
  String get partnerAccessRowSees => 'Sees';

  @override
  String get partnerAccessRowLastSeen => 'Last seen';

  @override
  String get partnerAccessNeverSeen => 'Not yet';

  @override
  String get partnerAccessRowParts => 'Parts';

  @override
  String partnerAccessPartsCount(String count) {
    return '$count of 9';
  }

  @override
  String get partnerAccessRowMood => 'Muhasabah mood and niyyah';

  @override
  String get partnerAccessShown => 'Shown';

  @override
  String get partnerAccessNotShown => 'Not shown';

  @override
  String get partnerAccessRowFrom => 'Earlier days';

  @override
  String partnerAccessFromDate(String date) {
    return 'From $date';
  }

  @override
  String get partnerAccessAllDays => 'All days';

  @override
  String get partnerAccessRowExpiry => 'Expiry';

  @override
  String partnerAccessExpiresOn(String date) {
    return 'Until $date';
  }

  @override
  String get partnerAccessChange => 'Change';

  @override
  String get partnerAccessHistory => 'History';

  @override
  String get partnerAccessPreview => 'Preview';

  @override
  String get partnerAccessToSummary => 'Back to summary';

  @override
  String get partnerAccessStop => 'Stop access';

  @override
  String partnerAccessStopNote(String name) {
    return 'Works at once. $name stays connected but sees nothing. To remove them fully, use \"Disconnect\" in the ⋮ menu.';
  }

  @override
  String partnerAccessStopConfirmTitle(String name) {
    return 'Stop $name\'s access?';
  }

  @override
  String partnerAccessSummaryConfirmTitle(String name) {
    return 'Show $name only the summary?';
  }

  @override
  String partnerAccessSummaryConfirmBody(String name) {
    return 'The day details close at once. $name keeps seeing %, streak and calendar.';
  }

  @override
  String get partnerAccessGiveSummary => 'Show the summary again';

  @override
  String get partnerAccessGiveFull => 'Give full access';

  @override
  String get partnerAccessSaved => 'Saved';

  @override
  String get partnerAccessHistoryTitle => 'View history';

  @override
  String partnerAccessHistorySubtitle(String name) {
    return 'When $name opened what';
  }

  @override
  String partnerAccessHistoryDay(String date) {
    return 'Day of $date';
  }

  @override
  String partnerAccessHistoryRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String get partnerAccessHistoryGranted => 'Full access given';

  @override
  String get partnerAccessHistoryChanged => 'Access changed';

  @override
  String get partnerAccessHistorySummary => 'Back to summary';

  @override
  String get partnerAccessHistoryBlocked => 'Access stopped';

  @override
  String get partnerAccessHistoryEmpty => 'Nothing opened yet';

  @override
  String get partnerAccessHistoryToday => 'Today';

  @override
  String get partnerAccessHistoryYesterday => 'Yesterday';

  @override
  String partnerAccessHistoryFoot(String name) {
    return 'Only the time and which day or week was opened are kept, for the last 30 days. Your data is not stored on $name\'s phone.';
  }

  @override
  String partnerAccessOffersDay(String name) {
    return '$name wants to show you their day';
  }

  @override
  String get partnerAccessOfferUntilStopped => 'until they stop it';

  @override
  String partnerAccessOfferForDays(String days) {
    return 'for $days days';
  }

  @override
  String partnerAccessAcceptNote(String name) {
    return 'Accepting is the consent; no separate card comes. What you show is separate: even if $name gives full, you can keep the summary.';
  }

  @override
  String partnerAccessDayTitle(String name) {
    return '$name\'s day';
  }

  @override
  String partnerAccessReadOnly(String ago) {
    return 'View only, can\'t be changed · updated $ago';
  }

  @override
  String get partnerAccessReadOnlyNoTime => 'View only, can\'t be changed';

  @override
  String get partnerAccessTabDay => 'Day';

  @override
  String get partnerAccessTabWeek => 'Week & month';

  @override
  String get partnerAccessTileQuran => 'Quran';

  @override
  String partnerAccessMinutes(String count) {
    return '$count min';
  }

  @override
  String get partnerAccessNotCounted => 'Not counted';

  @override
  String partnerAccessSunnahLine(String done, String total) {
    return 'Sunnah $done/$total rakat';
  }

  @override
  String get partnerAccessWitrDone => 'Witr prayed';

  @override
  String get partnerAccessWitrNotDone => 'Witr not prayed';

  @override
  String get partnerAccessLateMadeUp => 'Made up later';

  @override
  String get partnerAccessOnTimeAlone => 'Alone, on time';

  @override
  String get partnerAccessHabits => 'Habits';

  @override
  String get partnerAccessSkipped => 'Skipped';

  @override
  String partnerAccessFocusMinutes(String count) {
    return 'Focus $count min';
  }

  @override
  String partnerAccessGoalTasks(String done, String total) {
    return '$done/$total tasks';
  }

  @override
  String get partnerAccessTodayTasks => 'Tasks of the day';

  @override
  String partnerAccessKazaLeft(String count) {
    return 'Kaza left: $count waqt';
  }

  @override
  String partnerAccessKazaToday(String count) {
    return 'Made up this day: $count';
  }

  @override
  String get partnerAccessMoodTitle => 'Muhasabah';

  @override
  String partnerAccessMoodLabel(String mood) {
    return 'Mood: $mood';
  }

  @override
  String partnerAccessIntentionLabel(String text) {
    return 'Tomorrow\'s niyyah: $text';
  }

  @override
  String partnerAccessMoodNotShared(String name) {
    return 'Muhasabah: $name doesn\'t share it. If turned on, only the mood and tomorrow\'s niyyah show here, never notes.';
  }

  @override
  String partnerAccessLockedDay(String date, String name, String from) {
    return '$date isn\'t shared. $name shares from $from.';
  }

  @override
  String partnerAccessRevoked(String name) {
    return '$name no longer shows their day in detail.';
  }

  @override
  String get partnerAccessOffline => 'You\'ll see it when you\'re online.';

  @override
  String get partnerAccessLoadError => 'Couldn\'t load. Try again.';

  @override
  String get partnerAccessRetry => 'Try again';

  @override
  String get partnerAccessWeekPrayers => 'This week\'s prayers';

  @override
  String get partnerAccessMonthTitle => 'Day by day this month';

  @override
  String get partnerAccessLegendNotShared => 'Not shared';

  @override
  String get partnerAccessThisWeek => 'This week';

  @override
  String get partnerAccessInARow => 'In a row';

  @override
  String partnerAccessDays(String count) {
    return '$count days';
  }

  @override
  String get partnerAccessInJamaat => 'In jamaat';

  @override
  String partnerAccessPreviewTitle(String name) {
    return 'Preview: $name sees it like this';
  }

  @override
  String get partnerAccessNotSharing =>
      'This friend is not sharing their day in detail.';

  @override
  String get partnerAccessBlockedError =>
      'This friend is not sharing anything with you now.';

  @override
  String get partnerAccessNothingRecorded => 'Nothing recorded';

  @override
  String get partnerAccessModeFull => 'Full / summary';

  @override
  String get quranHomeTitle => 'The Quran';

  @override
  String quranHomeStats(String surahs, String juz, String pages) {
    return '$surahs surahs · $juz juz · $pages pages';
  }

  @override
  String get quranWhereYouStopped => 'Where you stopped';

  @override
  String get quranStartHere => 'Start here';

  @override
  String quranSurahPercentRead(String percent) {
    return '$percent% of the surah read';
  }

  @override
  String quranMinutesToFinish(String minutes) {
    return 'About $minutes min to finish';
  }

  @override
  String get quranStartNow => 'Start reading';

  @override
  String get quranDailySurahs => 'Daily surahs';

  @override
  String get quranWhenFriday => 'Friday';

  @override
  String get quranWhenBeforeSleep => 'Before sleep';

  @override
  String get quranWhenAfterPrayer => 'After prayer';

  @override
  String get quranWhenAnyTime => 'Any time';

  @override
  String get quranAyatulKursi => 'Ayat al-Kursi';

  @override
  String get quranPagesTab => 'Pages';

  @override
  String get quranReadingNow => 'Reading';

  @override
  String get quranSearch => 'Search';

  @override
  String quranStartsFrom(String place) {
    return 'From $place';
  }

  @override
  String get quranBack => 'Back';

  @override
  String quranRukuCount(String count) {
    return '$count rukus';
  }

  @override
  String quranAyahOfTotal(String ayah, String total) {
    return 'Ayah $ayah of $total';
  }

  @override
  String get quranKeep => 'Save';

  @override
  String get quranKept => 'Saved';

  @override
  String get quranPicture => 'Picture';

  @override
  String get quranCopyShort => 'Copy';

  @override
  String get quranMore => 'More';

  @override
  String get quranThemeNote =>
      'Colours come from the app\'s theme. To change them: Settings › Display.';

  @override
  String get quranBookmarksEmptyTitle => 'No saved ayahs yet';

  @override
  String get quranBookmarksEmptyBody =>
      'While reading, tap an ayah and press Save. It will be kept here.';

  @override
  String get quranLoadErrorHint =>
      'Try again. If it still doesn\'t open, close the app once and open it again.';

  @override
  String get quranSearchGoTo => 'Go straight to the ayah';

  @override
  String get quranSearchReadPart => 'Read this part';

  @override
  String get quranReadIt => 'Read';

  @override
  String get quranSeeInStory => 'Open in story';

  @override
  String get quranMoreMatches => 'More matches';

  @override
  String get quranSearchTryThese => 'You can also search like this';

  @override
  String get quranSearchExamples => 'Ya-Sin|18:1-10|juz 30|patience|الملك';

  @override
  String get quranPageSwipeHint => 'Swipe sideways to turn the page';

  @override
  String get quranArabicFont => 'Arabic font';

  @override
  String get quranTextSize => 'Text size';

  @override
  String get quranTranslationsTitle => 'Translation';

  @override
  String get quranTranslationsHint =>
      'Shown under each ayah. Turn all off to read the Arabic only.';

  @override
  String quranTranslationFrom(String source) {
    return 'From $source';
  }

  @override
  String get quranAckTranslationsTitle => 'Translations';

  @override
  String get quranAckTranslationKhan =>
      'Bangla translation of the meanings by Muhiuddin Khan, from Tanzil (tanzil.net, bn.bengali, last updated 30 April 2011). It is shown exactly as Tanzil publishes it.';

  @override
  String get quranFootnotes => 'Footnotes';

  @override
  String get quranAckTranslationZakaria =>
      'Bangla translation of the meanings by Dr. Abu Bakr Muhammad Zakaria, with his footnotes, from QuranEnc.com (version 1.1.1). It is shown exactly as QuranEnc publishes it.';

  @override
  String get quranWordMeanings => 'Word by word';

  @override
  String get quranWordMeaningsSource =>
      'Word meanings: QUL (Quranic Universal Library).';

  @override
  String get quranWordByWordMode => 'Word by word';

  @override
  String get quranWordByWordModeHint =>
      'Shows each word with its Bangla meaning under it.';

  @override
  String get quranAckWordMeanings =>
      'Bangla word-by-word meanings from QUL, the Quranic Universal Library by Tarteel (qul.tarteel.ai), shown as published. Where the source has no Bangla for a word, none is shown.';

  @override
  String get quranDownloads => 'Downloads';

  @override
  String get quranDownloadsHint =>
      'Internet is needed only while downloading. After that it opens without internet.';

  @override
  String get quranDownloadsTafsir => 'Tafsir';

  @override
  String quranVersion(String version) {
    return 'version $version';
  }

  @override
  String quranDownloadSize(String size) {
    return '$size MB';
  }

  @override
  String get quranDownload => 'Download';

  @override
  String quranDownloading(String percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get quranDownloaded => 'On this phone';

  @override
  String get quranDownloadDelete => 'Remove';

  @override
  String quranDownloadDeleteTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get quranDownloadDeleteBody =>
      'It leaves this phone. You can download it again any time.';

  @override
  String get quranDownloadFailedOffline =>
      'Couldn\'t download: no internet. Try again when you\'re connected.';

  @override
  String get quranDownloadFailedDamaged =>
      'The file didn\'t arrive whole. Try again.';

  @override
  String get quranDownloadFailedServer =>
      'Couldn\'t download right now. Try again a little later.';

  @override
  String get quranTafsir => 'Tafsir';

  @override
  String get quranTafsirNoneTitle => 'No tafsir on this phone yet';

  @override
  String get quranTafsirNoneBody =>
      'Download one once; after that it opens without internet.';

  @override
  String get quranTafsirLoadError =>
      'This tafsir couldn\'t be opened. Remove it and download it again.';

  @override
  String get quranAckTafsirMukhtasar =>
      'Tafsir: the Bangla translation of Al-Mukhtasar fi Tafsir al-Quran, from QuranEnc.com. It is downloaded as QuranEnc publishes it, unchanged.';

  @override
  String get quranDownloadsSettingHint => 'Tafsir to read without internet';

  @override
  String quranTafsirGroup(String from, String to) {
    return 'Ayahs $from–$to, explained together';
  }

  @override
  String get quranAckTafsirIbnKathir =>
      'Tafsir Ibn Kathir in Bangla (Tafsir Publication Committee), from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged; where QUL\'s file has \"(আরবি)\" in place of the Arabic, that is shown too.';

  @override
  String get quranAckTafsirAhsanulBayaan =>
      'Tafsir Ahsanul Bayaan in Bangla (Hafiz Salahuddin Yusuf), from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged.';

  @override
  String get quranAckTafsirZakaria =>
      'Tafsir of Dr. Abu Bakr Muhammad Zakaria in Bangla, from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged.';

  @override
  String get quranDownloadsTranslations => 'Translations';

  @override
  String get quranDownloadsHintTranslation =>
      'Once downloaded, it shows up in the reader\'s settings with the other translations.';

  @override
  String get quranAckTranslationMoreBn =>
      'Four more Bangla translations (downloaded): Taisirul Quran, Sheikh Mujibur Rahman and Rawai al-Bayan from QUL by Tarteel (qul.tarteel.ai); Dr. Zohurul Hoque\'s translation from Tanzil, through fawazahmed0\'s quran-api. All four are taken from the deen-room-databases collection (gitlab.com/deen-room-databases) and downloaded unchanged.';

  @override
  String get quranAckTranslationSaheeh =>
      'English translation (downloaded): Saheeh International, from Tanzil (tanzil.net/trans), version of 24 April 2011, unchanged and with its notice.';

  @override
  String quranSearchMeaning(String count) {
    return 'Found in the translation ($count)';
  }

  @override
  String get quranShareTranslation => 'Translation in the picture';

  @override
  String get quranShareArabicOnly => 'Arabic only';

  @override
  String quranShareTranslator(String name) {
    return 'Translation: $name';
  }

  @override
  String get quranReadingMode => 'Reading style';

  @override
  String get quranReadingModeHint =>
      'How a surah opens from the Quran\'s home and lists.';

  @override
  String get quranReadingModeList => 'Ayah list';

  @override
  String get quranReadingModePage => 'Pages';

  @override
  String get quranReadingModeStory => 'Story';

  @override
  String get quranRecentSearches => 'Recent searches';

  @override
  String get quranRecentSearchesClear => 'Clear';

  @override
  String get quranDailyRecitation => 'Daily recitation';

  @override
  String get quranArrange => 'Arrange';

  @override
  String get quranArrangeTitle => 'Arrange daily recitation';

  @override
  String get quranArrangeHint => 'Drag to change the order, ✕ to remove.';

  @override
  String get quranArrangeAdd => 'Add';

  @override
  String get quranArrangeOtherSurah => 'Another surah…';

  @override
  String get quranArrangeReset => 'Back to default';

  @override
  String get quranArrangeEmpty => 'Nothing chosen yet. Add from below.';

  @override
  String get quranArrangeSave => 'Save';

  @override
  String quranRemoveItem(String name) {
    return 'Remove $name';
  }

  @override
  String get quranBaqarahLastTwo => 'End of Al-Baqarah';

  @override
  String get quranWhenAfterIsha => 'After Isha';

  @override
  String get quranWhenNight => 'At night';

  @override
  String quranJuzPages(String from, String to) {
    return 'Pages $from–$to';
  }

  @override
  String get quranPageNumberField => 'Page number';

  @override
  String get quranGo => 'Go';

  @override
  String get quranJuzField => 'Para';

  @override
  String quranLastPage(String page) {
    return 'Last page $page';
  }

  @override
  String get quranSavedAyahs => 'Saved ayahs';

  @override
  String quranSavedOn(String date) {
    return 'Saved: $date';
  }

  @override
  String get quranPickRangeTitle => 'Pick ayahs to read';

  @override
  String get quranFilterReset => 'Reset';

  @override
  String get quranSurahLabel => 'Surah';

  @override
  String get quranPickSurah => 'Pick a surah';

  @override
  String get quranAyahFrom => 'From ayah';

  @override
  String get quranAyahTo => 'To ayah';

  @override
  String get quranWholeSurah => 'Whole surah';

  @override
  String quranFirstN(String count) {
    return 'First $count';
  }

  @override
  String quranLastN(String count) {
    return 'Last $count';
  }

  @override
  String get quranRangeIncludes =>
      'Arabic, your translation, word meanings and tafsir come together.';

  @override
  String get quranTopicsTitle => 'Ayahs by topic';

  @override
  String quranTopicsSubtitle(String count) {
    return 'From the $count topic ayahs of Quranic duas';
  }

  @override
  String get quranAllTopics => 'All topics';

  @override
  String get quranKindAll => 'All';

  @override
  String get quranKindDua => 'Duas';

  @override
  String get quranKindMessage => 'Messages';

  @override
  String quranTopicCount(String count) {
    return '$count ayahs by topic';
  }

  @override
  String quranTopicCountIn(String place, String count) {
    return '$count topic ayahs in $place';
  }

  @override
  String get quranTopicNone => 'No ayah on this topic here';

  @override
  String quranShowMore(String count) {
    return 'Show $count more';
  }

  @override
  String get quranSurahPickerSearch => 'Name or number';

  @override
  String quranAllSurahs(String count) {
    return 'All $count';
  }

  @override
  String quranAyahPickerTitle(String surah) {
    return '$surah: pick ayahs';
  }

  @override
  String get quranAyahPickStart => 'Tap the first ayah';

  @override
  String get quranAyahPickEnd => 'Now tap the last ayah';

  @override
  String get quranAyahPickDone => 'Picked. Tap again to start over.';

  @override
  String quranAyahPickConfirm(String count) {
    return 'Done · $count ayahs';
  }

  @override
  String get quranAyahPickClear => 'Clear';

  @override
  String quranAyahN(String number) {
    return 'Ayah $number';
  }

  @override
  String get quranOneAyah => '1 ayah';

  @override
  String get quranFindTitle => 'Search the Quran';

  @override
  String get quranFindByWord => 'Search by word';

  @override
  String get quranFindByAyah => 'Select ayahs';

  @override
  String get quranFindHint => 'Surah name or a word of the meaning';

  @override
  String get quranFindFilter => 'Search filter';

  @override
  String get quranFindClear => 'Clear';

  @override
  String get quranFindRecent => 'Recent searches';

  @override
  String get quranFindClearAll => 'Clear all';

  @override
  String quranFindRemoveRecent(String query) {
    return 'Remove $query';
  }

  @override
  String get quranFindHistoryCleared => 'Recent searches cleared';

  @override
  String get quranFindUndo => 'Undo';

  @override
  String get quranFindShowAll => 'Show all';

  @override
  String get quranFindShowLess => 'Show less';

  @override
  String get quranFindQuick => 'Quick search';

  @override
  String get quranFindQuickWords =>
      'Patience|Repentance|Provision|Forgiveness|Prayer|Paradise|Mercy|Dua|Faith|Taqwa';

  @override
  String get quranFindSurahMatches => 'Surah names';

  @override
  String get quranFindArabicMatches => 'In the Arabic ayahs';

  @override
  String get quranFindTranslationMatches => 'In the translation';

  @override
  String get quranFindDirect => 'Go straight there';

  @override
  String quranFindCount(String count) {
    return '$count';
  }

  @override
  String quranFindCountOf(String shown, String count) {
    return 'First $shown of $count';
  }

  @override
  String quranFindAyahTitle(String surah, String ayah) {
    return '$surah · Ayah $ayah';
  }

  @override
  String get quranFindReadWhole => 'Read the whole ayah';

  @override
  String get quranFindNoResults => 'No results found';

  @override
  String get quranFindNoResultsBody => 'Try searching with another word.';

  @override
  String get quranFindRemoveFilters => 'Remove filters';

  @override
  String get quranFindLoading => 'Getting the translation ready…';

  @override
  String get quranFindError => 'The search could not run. Please try again.';

  @override
  String get quranFindRetry => 'Try again';

  @override
  String get quranFindMissingTranslation =>
      'This translation is not on the phone. Download it to search in it.';

  @override
  String get quranFindOpenDownloads => 'Go to downloads';

  @override
  String get quranFindSurahField => 'Surah';

  @override
  String get quranFindJuzField => 'Para';

  @override
  String get quranFindTranslatorField => 'Translator';

  @override
  String get quranFindAllSurahs => 'All surahs';

  @override
  String get quranFindAllJuz => 'All paras';

  @override
  String get quranFindExact => 'Match whole words only';

  @override
  String get quranFindExactChip => 'Exact match';

  @override
  String get quranFindApply => 'Apply';

  @override
  String get quranFindReset => 'Reset';

  @override
  String quranFindNoOverlap(String surah, String juz) {
    return '$surah is not in para $juz. Pick another surah or para.';
  }

  @override
  String get quranFindMoreTranslations => 'Download more translations';

  @override
  String quranFindRemoveFilter(String name) {
    return 'Remove filter $name';
  }

  @override
  String get quranFindFiltersOn => 'Filters are on';

  @override
  String get quranFindPickSurah => 'Choose a surah';

  @override
  String get quranFindPickerHint => 'Type a name or number';

  @override
  String get quranFindSelectSurah => 'Choose a surah';

  @override
  String get quranFindNoSurah => 'Tap to choose a surah';

  @override
  String get quranFindStartAyah => 'First ayah';

  @override
  String get quranFindEndAyah => 'Last ayah';

  @override
  String get quranFindEndHint => 'Leave the last box empty to read one ayah.';

  @override
  String get quranFindNeedSurah => 'Choose a surah first.';

  @override
  String get quranFindNeedStart => 'Enter the first ayah number.';

  @override
  String quranFindTooBig(String count) {
    return 'This surah has $count ayahs.';
  }

  @override
  String get quranFindZero => 'The ayah number must be 1 or more.';

  @override
  String get quranFindEndBeforeStart =>
      'The last ayah cannot be before the first.';

  @override
  String quranFindPreviewOne(String ayah) {
    return 'Ayah $ayah';
  }

  @override
  String quranFindPreviewRange(String from, String to) {
    return 'Ayahs $from to $to';
  }

  @override
  String quranFindPreviewTotal(String count) {
    return '$count ayahs in all';
  }

  @override
  String get quranFindReadOne => 'Read this ayah';

  @override
  String get quranFindReadMany => 'Read these ayahs';

  @override
  String get quranFindRecentRanges => 'Recently viewed';

  @override
  String quranFindRangeShort(String ayah) {
    return 'Ayah $ayah';
  }

  @override
  String quranFindRangeShortMany(String from, String to) {
    return 'Ayahs $from–$to';
  }

  @override
  String get quranFindSelected => 'Selected';

  @override
  String get quranPickSurahOrAyah => 'Change surah or ayah';

  @override
  String get quranPrevAyah => 'Previous ayah';

  @override
  String get quranNextAyah => 'Next ayah';

  @override
  String get quranGoToAyah => 'Go to an ayah';

  @override
  String get quranBookmark => 'Bookmark';

  @override
  String quranFootnotesShow(String count) {
    return 'Notes ($count)';
  }

  @override
  String quranSourceVersion(String version) {
    return 'Version $version';
  }

  @override
  String get quranSourceQuranEnc => 'Source: QuranEnc.com';

  @override
  String get quranMakeImage => 'Make image';

  @override
  String get quranCopyWhat => 'What to copy';

  @override
  String get quranCopyArabic => 'Arabic only';

  @override
  String get quranCopyMeaning => 'Meaning only';

  @override
  String get quranCopyBoth => 'Arabic and meaning';

  @override
  String get quranOtherTranslations => 'Other translations';

  @override
  String get quranOtherTranslationsHint =>
      'Only for this ayah; your reading settings stay as they are.';

  @override
  String get quranReadTafsir => 'Read tafsir';

  @override
  String get quranTafsirPick => 'Choose tafsir';

  @override
  String get quranTafsirReadFull => 'Read full tafsir';

  @override
  String get quranAyahAndMeaning => 'Ayah and meaning';

  @override
  String get quranTafsirTextSettings => 'Tafsir text';

  @override
  String get quranLineSpacing => 'Line spacing';

  @override
  String get quranArabicLineSpacing => 'Arabic line spacing';

  @override
  String get quranTranslationSize => 'Translation text size';

  @override
  String get quranShowTranslations => 'Show translations';

  @override
  String get quranPrimaryTranslation => 'Primary';

  @override
  String get quranMakePrimary => 'Make primary';

  @override
  String get quranTranslationsOrderHint =>
      'Drag to change the order. The first one is the primary translation.';

  @override
  String quranTafsirDownloadAndOpen(String size) {
    return 'Download ($size)';
  }

  @override
  String get quranTafsirNotDownloadedBody =>
      'Download it once to read it here, even without internet.';

  @override
  String quranTafsirOf(String name) {
    return 'Tafsir: $name';
  }

  @override
  String get quranResetDefault => 'Reset';

  @override
  String get quranTapToShowControls =>
      'Tap an empty space to show the controls';

  @override
  String quranFootnotesCount(String count) {
    return 'Footnotes ($count)';
  }

  @override
  String quranFootnoteN(String n) {
    return 'Note $n';
  }

  @override
  String get quranReadFullScreen => 'Read full screen';

  @override
  String get quranPrevNote => 'Previous note';

  @override
  String get quranNextNote => 'Next note';

  @override
  String get quranTranslationInfo => 'About the translation';

  @override
  String get quranInfoTranslator => 'Translator';

  @override
  String get quranInfoLanguage => 'Language';

  @override
  String get quranInfoVersion => 'Version';

  @override
  String get quranInfoSource => 'Source';

  @override
  String get quranInfoCredit => 'Copyright and credit';

  @override
  String get quranInfoAuthorSource => 'Author and about';

  @override
  String get quranOpenSource => 'View original source';

  @override
  String get quranLanguageBn => 'Bangla';

  @override
  String get quranLanguageEn => 'English';

  @override
  String get quranLongTextSettings => 'Tafsir and notes text';

  @override
  String get quranTafsirDownloadedSection => 'Downloaded';

  @override
  String get quranTafsirDownloadSection => 'Download';

  @override
  String get quranTafsirSelected => 'Selected';

  @override
  String get quranTafsirOffline => 'Read offline';

  @override
  String quranTafsirDownloadingShort(String percent) {
    return 'Downloading • $percent%';
  }

  @override
  String get quranNeedInternet => 'Internet connection needed';

  @override
  String get quranTafsirAboutSource => 'About and source';

  @override
  String get quranTafsirDeleteDownload => 'Delete download';

  @override
  String get quranAyahAndTranslationShow => 'Show ayah and translation';

  @override
  String get quranStyleArabic => 'Arabic only';

  @override
  String get quranStyleTranslation => 'With meaning';

  @override
  String get quranStyleWordByWord => 'Word by word';

  @override
  String get quranSizeArabic => 'Arabic';

  @override
  String get quranSizeTranslation => 'Translation';

  @override
  String get quranSizeWordMeaning => 'Word meaning';

  @override
  String get quranTranslationPick => 'Translations';

  @override
  String quranTranslationCount(Object count) {
    return '$count';
  }

  @override
  String get quranWordSettings => 'Word meaning settings';

  @override
  String get quranMoreSettings => 'More settings';

  @override
  String get quranResetDefaults => 'Reset to default';

  @override
  String get quranResetTitle => 'Reset reading settings?';

  @override
  String get quranResetBody =>
      'Font, text sizes, reading style, word meanings and more settings go back to the start. Your picked translations, their order and downloads stay. Nothing is saved until you tap Done.';

  @override
  String get quranSettingsDone => 'Done';

  @override
  String get quranSettingsApply => 'Apply';

  @override
  String get quranArabicTextSize => 'Arabic text size';

  @override
  String quranSelectedTranslations(Object count) {
    return 'Selected translations ($count)';
  }

  @override
  String get quranDragToReorder => 'Drag to reorder';

  @override
  String get quranFilterAll => 'All';

  @override
  String get quranTranslationDownloaded => 'Downloaded';

  @override
  String get quranTranslationInApp => 'In the app';

  @override
  String get quranKeepOneTranslation => 'Keep at least one translation.';

  @override
  String get quranNoOtherTranslations =>
      'No more translations in this language.';

  @override
  String get quranDownloadFailedShort => 'Download failed';

  @override
  String get quranWordShowHow => 'How to show word meanings?';

  @override
  String get quranWordAlways => 'Always';

  @override
  String get quranWordOnTap => 'On tap';

  @override
  String get quranWordOnTapHint =>
      'Tap an Arabic word to show its meaning; tap again to hide it.';

  @override
  String get quranWordLanguage => 'Word meaning language';

  @override
  String get quranWordLanguageOnly =>
      'Only Bangla word meanings are available for now.';

  @override
  String get quranWordSize => 'Word meaning size';

  @override
  String get quranWordSpacing => 'Word spacing';

  @override
  String get quranSpacingCompact => 'Less';

  @override
  String get quranSpacingMedium => 'Medium';

  @override
  String get quranSpacingRelaxed => 'More';

  @override
  String get quranWordFullTranslation => 'Show full translation';

  @override
  String get quranAyahInfoSection => 'Ayah info';

  @override
  String get quranShowAyahNumbers => 'Ayah numbers';

  @override
  String get quranShowJuzPage => 'Juz and page numbers';

  @override
  String get quranAyahDividers => 'Dividers between ayahs';

  @override
  String get quranWhileReadingSection => 'While reading';

  @override
  String get quranHideBarsOnScroll => 'Hide header while scrolling';

  @override
  String get quranHideBarsOnScrollHint =>
      'Scrolling down hides it; scrolling up brings it back.';

  @override
  String get quranKeepScreenAwake => 'Keep screen awake';

  @override
  String get quranKeepScreenAwakeHint =>
      'The screen won\'t turn off while you recite. It goes back to normal when you leave the reader.';

  @override
  String get quranOtherSection => 'Other';

  @override
  String get quranOpenSurahAs => 'Open surahs as';

  @override
  String get quranPreview => 'Preview';

  @override
  String get quranPreviewExpand => 'Full screen preview';

  @override
  String get quranPreviewCollapse => 'Collapse preview';

  @override
  String get quranBackToSettings => 'Back to settings';

  @override
  String get quranAddToCollection => 'Add to collection';

  @override
  String get quranChangeCollections => 'Change collections';

  @override
  String get quranBookmarkRemoveTitle => 'Remove the bookmark?';

  @override
  String quranBookmarkRemoveBody(String ayah) {
    return '$ayah will leave your bookmarks.';
  }

  @override
  String quranBookmarkRemoveCollections(String count) {
    return 'It will also leave $count collection(s).';
  }

  @override
  String get quranRemove => 'Remove';

  @override
  String get quranNewCollection => 'New collection';

  @override
  String get quranMyCollections => 'My collections';

  @override
  String quranCollectionAyahCount(String count) {
    return '$count ayahs';
  }

  @override
  String quranCollectionsSelected(String count) {
    return '$count selected';
  }

  @override
  String get quranSaveChoice => 'Save';

  @override
  String quranSavedToCollections(String count) {
    return 'Saved to $count collection(s)';
  }

  @override
  String get quranSavedInBookmarksOnly => 'Kept in bookmarks, in no collection';

  @override
  String get quranSuggestedCollectionsHint =>
      'Pick a few to start with. Only the ones you tick are made.';

  @override
  String get quranSuggestFavourite => 'Favourite ayahs';

  @override
  String get quranSuggestMemorize => 'To memorize';

  @override
  String get quranSuggestDuas => 'Ayahs of dua';

  @override
  String get quranSuggestReadAgain => 'Read again';

  @override
  String get quranSuggestInspiration => 'Inspiration';

  @override
  String get quranSearchCollections => 'Search collections';

  @override
  String get quranNoCollectionMatch => 'No collection by that name';

  @override
  String get quranEditCollection => 'Edit collection';

  @override
  String get quranCollectionName => 'Collection name';

  @override
  String get quranCollectionNameHint => 'For example: Favourite ayahs';

  @override
  String get quranCollectionNameTaken =>
      'A collection with this name already exists';

  @override
  String get quranCollectionIcon => 'Icon';

  @override
  String get quranCollectionColor => 'Colour';

  @override
  String get quranCreate => 'Create';

  @override
  String get quranClearText => 'Clear';

  @override
  String get quranIconFolder => 'Folder';

  @override
  String get quranIconHeart => 'Heart';

  @override
  String get quranIconStar => 'Star';

  @override
  String get quranIconQuran => 'Quran';

  @override
  String get quranIconCrescent => 'Crescent';

  @override
  String get quranIconLeaf => 'Leaf';

  @override
  String get quranIconBookmark => 'Bookmark';

  @override
  String get quranColorGold => 'Gold';

  @override
  String get quranColorTeal => 'Teal';

  @override
  String get quranColorBlue => 'Blue';

  @override
  String get quranColorPurple => 'Purple';

  @override
  String get quranColorPink => 'Pink';

  @override
  String get quranColorOrange => 'Orange';

  @override
  String get quranSavedSearchHint => 'Search saved ayahs';

  @override
  String get quranSavedFilter => 'Filter';

  @override
  String get quranSavedFilterTitle => 'Show only';

  @override
  String get quranSavedFilterCollection => 'Collection';

  @override
  String get quranSavedFilterAll => 'All';

  @override
  String get quranSavedFilterClear => 'Clear filter';

  @override
  String get quranCollectionsCard => 'Collections';

  @override
  String quranCountShort(String count) {
    return '$count';
  }

  @override
  String get quranBookmarkedAyahs => 'Bookmarked ayahs';

  @override
  String get quranSortLabel => 'Sort';

  @override
  String get quranSortNewest => 'Recently saved';

  @override
  String get quranSortOldest => 'Oldest first';

  @override
  String get quranSortMushaf => 'In surah order';

  @override
  String get quranSortRecentlyAdded => 'Recently added';

  @override
  String get quranSortUpdated => 'Recently updated';

  @override
  String get quranSortName => 'By name';

  @override
  String get quranSortMostAyahs => 'Most ayahs';

  @override
  String get quranSortCustom => 'My own order';

  @override
  String get quranSavedNoMatch => 'No saved ayah matches';

  @override
  String quranMoreCount(String count) {
    return '+$count';
  }

  @override
  String quranCollectionsCount(String count) {
    return '$count collections';
  }

  @override
  String quranLastAdded(String ayah) {
    return 'Last added • $ayah';
  }

  @override
  String get quranCollectionEmpty => 'No ayah added yet';

  @override
  String get quranPinTop => 'Pin to top';

  @override
  String get quranUnpin => 'Unpin';

  @override
  String get quranEditAction => 'Edit';

  @override
  String get quranReorderAction => 'Change order';

  @override
  String get quranDeleteAction => 'Delete';

  @override
  String quranDeleteCollectionTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get quranDeleteCollectionBody =>
      'Only the collection goes. Its ayahs stay in your bookmarks.';

  @override
  String get quranCollectionDeleted => 'Collection deleted';

  @override
  String get quranReorderHint => 'Drag to change the order';

  @override
  String get quranNoCollectionsTitle => 'No collection yet';

  @override
  String get quranNoCollectionsBody =>
      'Make a collection to keep ayahs together.';

  @override
  String get quranPinned => 'Pinned';

  @override
  String get quranSearchInCollection => 'Search in this collection';

  @override
  String get quranAddAyahs => 'Add ayahs';

  @override
  String get quranReadAyah => 'Read';

  @override
  String get quranAddFromBookmarks => 'From your bookmarks';

  @override
  String get quranAddFromSurah => 'Pick a surah and ayahs';

  @override
  String get quranAddFromSearch => 'From Quran search';

  @override
  String quranAddedToCollection(String count) {
    return '$count ayah(s) added';
  }

  @override
  String get quranAlreadyInCollection => 'Already in this collection';

  @override
  String quranAddSelected(String count) {
    return 'Add $count';
  }

  @override
  String get quranAllBookmarksIn =>
      'All your bookmarks are already in this collection';

  @override
  String get quranCopyToCollection => 'Add to another collection';

  @override
  String get quranMoveToCollection => 'Move to another collection';

  @override
  String get quranRemoveFromCollection => 'Remove from this collection';

  @override
  String get quranRemovedFromCollection => 'Removed from the collection';

  @override
  String quranMovedTo(String name) {
    return 'Moved to “$name”';
  }

  @override
  String quranAddedTo(String name) {
    return 'Added to “$name”';
  }

  @override
  String get quranPickCollection => 'Pick a collection';

  @override
  String get quranNoOtherCollection => 'There is no other collection yet';

  @override
  String get quranCollectionGone => 'This collection is no longer here';

  @override
  String quranAddToNamed(String name) {
    return 'Add to “$name”';
  }

  @override
  String get quranInCollection => 'In the collection';

  @override
  String quranCollectionCreated(String name) {
    return 'Collection “$name” created';
  }

  @override
  String quranPickedAyahs(String count) {
    return '$count ayahs picked';
  }

  @override
  String get quranCollectionManage => 'Manage collection';

  @override
  String get quranHighlight => 'Highlight';

  @override
  String get quranHighlightPickColor => 'Pick a colour';

  @override
  String get quranHighlightRemove => 'Remove highlight';

  @override
  String get quranHighlightSaved => 'Highlighted';

  @override
  String get quranHighlightRemoved => 'Highlight removed';

  @override
  String get quranHighlightAction => 'Highlight';

  @override
  String get quranChangeHighlightColor => 'Change colour';

  @override
  String get quranColorYellow => 'Yellow';

  @override
  String get quranColorGreen => 'Green';

  @override
  String get quranNoteTitle => 'Personal note';

  @override
  String get quranMyNote => 'My note';

  @override
  String get quranNoteHint =>
      'Write what this ayah teaches you, what you understood or how you will live by it…';

  @override
  String get quranNotePrivate => 'Only you can see this note.';

  @override
  String get quranNoteSaved => 'Note saved';

  @override
  String get quranNoteDeleted => 'Note deleted';

  @override
  String get quranWriteNote => 'Write a note';

  @override
  String get quranEditNote => 'Edit note';

  @override
  String get quranDeleteNoteTitle => 'Delete the note?';

  @override
  String get quranDeleteNoteBody =>
      'Your private note on this ayah will be deleted.';

  @override
  String get quranDraftRestored => 'Your unsaved draft is back';

  @override
  String get quranShowAyahText => 'Show the ayah';

  @override
  String get quranHideAyahText => 'Hide the ayah';

  @override
  String get quranNoteCopy => 'Copy note';

  @override
  String get quranNoteCopied => 'Note copied';

  @override
  String get quranMyNotes => 'My notes';

  @override
  String quranNotesCount(String count) {
    return '$count private notes';
  }

  @override
  String get quranNotesSearchHint => 'Search notes or surah names';

  @override
  String get quranSeeAyah => 'See ayah';

  @override
  String get quranToday => 'Today';

  @override
  String get quranYesterday => 'Yesterday';

  @override
  String get quranNotesEmptyTitle => 'No note yet';

  @override
  String get quranNotesEmptyBody =>
      'While reading, tap an ayah\'s ⋯ and pick \"Write a note\".';

  @override
  String get quranSortRecentlyEdited => 'Recently edited';

  @override
  String get quranMyHighlights => 'My highlights';

  @override
  String get quranHighlightsSearchHint => 'Search surahs or ayahs';

  @override
  String get quranSortRecentlyHighlighted => 'Recently highlighted';

  @override
  String get quranHighlightsEmptyTitle => 'No highlight yet';

  @override
  String get quranHighlightsEmptyBody =>
      'While reading, tap an ayah\'s ⋯ and pick \"Highlight\".';

  @override
  String get quranHighlightsNoMatch => 'No highlighted ayah matches';

  @override
  String get quranNotesCard => 'Notes';

  @override
  String get quranHighlightsCard => 'Highlights';

  @override
  String get quranSavedFilterHighlight => 'Highlight colour';

  @override
  String get quranSetReminder => 'Set a reminder';

  @override
  String get quranReminderWhen => 'When should I remind you?';

  @override
  String get quranReminderTomorrow => 'Tomorrow';

  @override
  String quranReminderInDays(String count) {
    return 'In $count days';
  }

  @override
  String get quranReminderPickDate => 'Pick a date';

  @override
  String get quranReminderTime => 'At what time?';

  @override
  String get quranReminderOnce => 'Only once';

  @override
  String get quranReminderSet => 'Set reminder';

  @override
  String get quranReminderUpdate => 'Change reminder';

  @override
  String get quranReminderCancel => 'Cancel reminder';

  @override
  String quranReminderSetDone(String when) {
    return 'Reminder set for $when';
  }

  @override
  String get quranReminderCancelled => 'Reminder cancelled';

  @override
  String quranReminderActive(String when) {
    return 'Reminder on: $when';
  }

  @override
  String get quranReminderPast => 'This time has passed. Pick a later time.';

  @override
  String get quranReminderNoPermission =>
      'Notifications are off for the app, so the reminder can\'t ring. Turn them on in the phone\'s settings.';

  @override
  String get quranReminderFailed =>
      'The reminder couldn\'t be set. Please try again.';

  @override
  String get quranReminderNotificationTitle => '📖 Time to read the ayah again';

  @override
  String quranReminderNotificationRef(String surah, String ayah) {
    return '$surah · Ayah $ayah';
  }

  @override
  String get quranReminderNotificationBody =>
      'Take a few moments to read the ayah again.';

  @override
  String get quranAyahReminders => 'Quran ayah reminders';

  @override
  String get quranReminderEdit => 'Change';

  @override
  String get quranOpenAyah => 'Open ayah';

  @override
  String get quranSaveFailed =>
      'Couldn\'t save. What you wrote is kept on this phone.';

  @override
  String get quranHighlightChangeColor => 'Change colour';

  @override
  String get quranListenTitle => 'Listen to recitation';

  @override
  String get quranListenEntryHint => 'Choose a surah and ayahs';

  @override
  String get quranListenLastSession => 'Last listened';

  @override
  String get quranListenNowPlaying => 'Listening now';

  @override
  String get quranListenFinished => 'Finished';

  @override
  String get quranListenResume => 'Resume';

  @override
  String get quranListenPause => 'Pause';

  @override
  String get quranListenPlay => 'Play';

  @override
  String get quranListenBismillah => 'Bismillah';

  @override
  String get quranListenNew => 'New recitation';

  @override
  String get quranListenSurah => 'Surah';

  @override
  String get quranListenWholeSurah => 'Whole surah';

  @override
  String get quranListenAyahRange => 'Specific ayahs';

  @override
  String get quranListenFromAyah => 'First ayah';

  @override
  String get quranListenToAyah => 'Last ayah';

  @override
  String quranListenRangeSummary(String count, String minutes) {
    return '$count ayahs in all · about $minutes min';
  }

  @override
  String get quranListenNeedBoth => 'Enter the first and last ayah';

  @override
  String quranListenAyahLimits(String count) {
    return 'Ayah numbers go from 1 to $count';
  }

  @override
  String get quranListenOrder => 'The first ayah can\'t come after the last';

  @override
  String get quranListenReciter => 'Reciter';

  @override
  String get quranListenStart => 'Start listening';

  @override
  String get quranListenDownloaded => 'Downloaded recitations';

  @override
  String get quranListenCouldNotStart =>
      'Couldn\'t start the recitation. Try again.';

  @override
  String get quranAudioPickSurah => 'Choose a surah';

  @override
  String get quranAudioSurahSearchHint => 'Type a surah name or number';

  @override
  String get quranAudioFilterAll => 'All surahs';

  @override
  String get quranAudioFilterDownloaded => 'Downloaded';

  @override
  String get quranAudioSurahComplete => 'Download complete';

  @override
  String quranAudioSurahPartial(String done, String total) {
    return '$done/$total ayahs saved';
  }

  @override
  String get quranAudioNoDownloads =>
      'Nothing is downloaded yet for this reciter and quality.';

  @override
  String quranAudioKbps(String kbps) {
    return '$kbps kbps';
  }

  @override
  String get quranAudioReciterTitle => 'Reciter and audio quality';

  @override
  String get quranAudioPickReciter => 'Choose a reciter';

  @override
  String get quranAudioSample => 'Sample';

  @override
  String quranAudioSampleOf(String reciter) {
    return 'Play a sample of $reciter';
  }

  @override
  String get quranAudioSampleStop => 'Stop the sample';

  @override
  String get quranAudioSampleFailed =>
      'Couldn\'t play the sample. Check the internet.';

  @override
  String get quranAudioQuality => 'Audio quality';

  @override
  String get quranAudioQualityLow => 'Less data';

  @override
  String get quranAudioQualityHigh => 'Better sound';

  @override
  String quranAudioOfflineAll(String count) {
    return 'All $count ayahs are offline';
  }

  @override
  String quranAudioOfflineSome(String done, String count) {
    return '$done of $count ayahs are downloaded';
  }

  @override
  String get quranAudioOfflineNone => 'Needs the internet to listen';

  @override
  String get quranAudioConfirm => 'Confirm';

  @override
  String get quranPlayerPlaying => 'Reciting';

  @override
  String get quranPlayerPaused => 'Paused';

  @override
  String get quranPlayerLoading => 'Loading…';

  @override
  String get quranPlayerBuffering => 'Fetching from the internet…';

  @override
  String get quranPlayerEnded => 'Recitation finished';

  @override
  String get quranPlayerError => 'Couldn\'t play';

  @override
  String get quranPlayerNothing => 'Nothing is playing now.';

  @override
  String get quranPlayerMinimize => 'Minimize';

  @override
  String get quranPlayerDownload => 'Download this range';

  @override
  String get quranPlayerChangeReciter => 'Change reciter';

  @override
  String quranPlayerPositionOf(String position, String count) {
    return '$position of $count';
  }

  @override
  String get quranPlayerPrevious => 'Previous ayah';

  @override
  String get quranPlayerNext => 'Next ayah';

  @override
  String get quranPlayerRepeat => 'Repeat';

  @override
  String get quranPlayerSpeed => 'Speed';

  @override
  String get quranPlayerTimer => 'Timer';

  @override
  String get quranPlayerAyahs => 'Ayahs';

  @override
  String quranPlayerSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String get quranPlayerEndOfRange => 'End of range';

  @override
  String get quranPlayerSeek => 'Position in the ayah';

  @override
  String get quranPlayerReciterFailed =>
      'That recording can\'t be played. The reciter wasn\'t changed.';

  @override
  String get quranPlayerRetry => 'Try again';

  @override
  String get quranPlayerSkip => 'Skip this ayah';

  @override
  String quranPlayerErrorAyah(String ayah) {
    return 'Ayah $ayah couldn\'t be played.';
  }

  @override
  String get quranQueueTitle => 'Ayah list';

  @override
  String get quranQueueHeard => 'Heard';

  @override
  String get quranQueuePlaying => 'Playing';

  @override
  String get quranQueuePaused => 'Paused';

  @override
  String get quranQueueLeft => 'Left';

  @override
  String get quranQueueSkipped => 'Skipped';

  @override
  String get quranQueueNotOffline => 'Not offline';

  @override
  String get quranQueueFind => 'Find an ayah number';

  @override
  String quranQueueNotInRange(String ayah) {
    return 'Ayah $ayah isn\'t in this range';
  }

  @override
  String quranQueuePlayAyah(String ayah) {
    return 'Play ayah $ayah';
  }

  @override
  String get quranMiniOpen => 'Open the player';

  @override
  String get quranMiniClose => 'Stop the recitation';

  @override
  String get quranRepeatTitle => 'Repeat and pause';

  @override
  String get quranRepeatAyahQuestion => 'How many times should each ayah play?';

  @override
  String get quranRepeatRangeQuestion =>
      'How many times should the whole range play?';

  @override
  String get quranRepeatGapQuestion => 'Pause after each recitation';

  @override
  String get quranRepeatGapOff => 'None';

  @override
  String quranRepeatGapSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get quranRepeatGapAdaptive => 'As long as the ayah';

  @override
  String get quranRepeatGapAdaptiveHint =>
      'Pause for as long as the ayah took to recite, at the speed you chose. Good for reciting it back.';

  @override
  String get quranRepeatForever => 'Without end';

  @override
  String quranRepeatTimes(String count) {
    return '$count times';
  }

  @override
  String get quranRepeatAyahForeverHint =>
      'Each ayah plays until you press Next. Range repeat is off with this.';

  @override
  String get quranRepeatRangeForeverHint =>
      'The range starts again after its last ayah until you stop it.';

  @override
  String quranRepeatSummary(String ayah, String range) {
    return 'Each ayah $ayah · whole range $range';
  }

  @override
  String quranRepeatTotal(
    String ayahs,
    String ayahPlays,
    String rangePlays,
    String total,
  ) {
    return '$ayahs × $ayahPlays × $rangePlays = $total recitations';
  }

  @override
  String get quranRepeatApply => 'Apply';

  @override
  String get quranRepeatReset => 'Reset';

  @override
  String get quranPracticeTitle => 'Memorising practice';

  @override
  String quranPracticeHeard(String done, String total) {
    return 'Heard $done/$total times';
  }

  @override
  String quranPracticeRange(String done, String total) {
    return 'Range $done/$total';
  }

  @override
  String get quranPracticeYourTurn => 'Now you recite';

  @override
  String quranPracticeNext(String ayah, String play) {
    return 'Next: ayah $ayah · $play time';
  }

  @override
  String get quranPracticeSeconds => 'seconds';

  @override
  String quranPracticeSecondsLeft(String seconds) {
    return '$seconds seconds left';
  }

  @override
  String get quranPracticePause => 'Pause';

  @override
  String get quranPracticeResume => 'Go on';

  @override
  String get quranPracticeSkip => 'Skip the pause';

  @override
  String get quranSpeedTitle => 'Recitation speed';

  @override
  String get quranSpeed075 => 'For learning slowly';

  @override
  String get quranSpeed085 => 'A little slower';

  @override
  String get quranSpeed100 => 'Normal speed';

  @override
  String get quranSpeed115 => 'A little faster';

  @override
  String get quranSpeed125 => 'For quick repetition';

  @override
  String get quranSpeed150 => 'Faster still';

  @override
  String get quranSpeedReset => 'Back to normal speed';

  @override
  String get quranSpeedPitch => 'The voice keeps its natural pitch.';

  @override
  String get quranSleepTitle => 'Sleep timer';

  @override
  String quranSleepMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get quranSleepCustom => 'Set my own time';

  @override
  String get quranSleepHours => 'Hours';

  @override
  String get quranSleepMins => 'Minutes';

  @override
  String get quranSleepCustomInvalid => 'Choose a time longer than 0 minutes';

  @override
  String get quranSleepEndOfRange => 'At the end of this range';

  @override
  String get quranSleepEndOfRangeHint =>
      'Stops after the last ayah of this pass, without starting another.';

  @override
  String get quranSleepEndOfRangeOff =>
      'Not with an ayah that repeats without end';

  @override
  String get quranSleepFinishAyah => 'Finish the ayah before stopping';

  @override
  String get quranSleepFinishAyahHint =>
      'Off: stops the moment the time is up.';

  @override
  String quranSleepStartMinutes(String time) {
    return 'Stop after $time';
  }

  @override
  String get quranSleepStartEnd => 'Stop at the end of the range';

  @override
  String quranSleepDuration(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get quranSleepActiveTitle => 'Sleep timer is on';

  @override
  String get quranSleepLeft => 'left';

  @override
  String get quranSleepWillFinishAyah => 'Finishes the ayah before stopping';

  @override
  String get quranSleepWillStopAtOnce => 'Stops as soon as the time is up';

  @override
  String quranSleepAdd(String minutes) {
    return '+ $minutes min';
  }

  @override
  String get quranSleepChange => 'Change the time';

  @override
  String get quranSleepCancel => 'Cancel the timer';

  @override
  String get quranSleepTimeUp =>
      'Time is up. The recitation stops after this ayah.';

  @override
  String get quranSleepAtRangeEnd => 'Stops after the last ayah of this range.';

  @override
  String get quranDlSetupTitle => 'Download recitation';

  @override
  String quranDlOnlyAyah(String ayah) {
    return 'Only ayah $ayah';
  }

  @override
  String quranDlThisRange(String from, String to) {
    return 'Ayahs $from–$to';
  }

  @override
  String quranDlWholeSurah(String surah) {
    return 'Whole surah $surah';
  }

  @override
  String get quranDlWholeQuran => 'Whole Quran';

  @override
  String quranDlSurahCount(String count) {
    return '$count surahs';
  }

  @override
  String quranDlAyahs(String count) {
    return '$count ayahs';
  }

  @override
  String get quranDlCounting => 'Checking what is already on this phone…';

  @override
  String quranDlHaveNew(String have, String fresh) {
    return 'Already here $have · new $fresh';
  }

  @override
  String quranDlAboutSize(String size) {
    return 'About $size needed (an estimate)';
  }

  @override
  String get quranDlAllHere => 'All of it is already on this phone';

  @override
  String get quranDlLarge => 'This is a large download. Wi-Fi is better.';

  @override
  String get quranDlWifiOnly =>
      'Downloads wait for Wi-Fi (you can change this in storage).';

  @override
  String quranDlStart(String count) {
    return 'Download $count ayahs';
  }

  @override
  String get quranDlPlayOffline => 'Listen offline';

  @override
  String get quranDlStarted => 'Download started. See it in Downloads.';

  @override
  String get quranDlSeeDownloads => 'Downloads';

  @override
  String get quranDlFailed => 'Couldn\'t start the download. Try again.';

  @override
  String get quranDlNoStorage =>
      'The phone\'s audio folder can\'t be opened, so downloads aren\'t available.';

  @override
  String get quranDlQuranConfirmTitle => 'Download the whole Quran?';

  @override
  String quranDlQuranConfirmBody(String count, String size) {
    return '$count files, about $size (an estimate). It can take a long time and needs that much free space.';
  }

  @override
  String get quranDlConfirm => 'Download';

  @override
  String get quranDlCancel => 'Cancel';

  @override
  String quranDlMb(String size) {
    return '$size MB';
  }

  @override
  String quranDlGb(String size) {
    return '$size GB';
  }

  @override
  String get quranDlPageTitle => 'Downloads';

  @override
  String get quranDlTabActive => 'In progress';

  @override
  String get quranDlTabSaved => 'Saved';

  @override
  String quranDlReady(String done, String total) {
    return '$done of $total ready';
  }

  @override
  String get quranDlPause => 'Pause';

  @override
  String get quranDlResume => 'Resume';

  @override
  String get quranDlRetry => 'Try again';

  @override
  String get quranDlWaiting => 'Waiting';

  @override
  String get quranDlPaused => 'Paused';

  @override
  String quranDlFailedSome(String count) {
    return '$count files failed';
  }

  @override
  String get quranDlDone => 'Done';

  @override
  String get quranDlClearDone => 'Clear finished';

  @override
  String get quranDlOffline => 'No internet. Downloads go on when it\'s back.';

  @override
  String get quranDlWaitWifi => 'Waiting for Wi-Fi.';

  @override
  String get quranDlStorageFull =>
      'The phone is full. Free some space, then resume.';

  @override
  String get quranDlAppClosed =>
      'Downloads stop if the app is fully closed. They go on when you open the audio pages again.';

  @override
  String get quranDlNoActive => 'Nothing is downloading.';

  @override
  String get quranDlStorageRow => 'Audio storage';

  @override
  String get quranDlSearch => 'Type a surah name or number';

  @override
  String get quranDlNoSaved =>
      'Nothing saved yet. Download a surah or ayahs to listen without the internet.';

  @override
  String get quranDlChooseToListen => 'Choose what to listen to';

  @override
  String get quranDlOfflineFooter => 'You can listen without the internet';

  @override
  String quranDlSavedPartial(String have, String total) {
    return '$have/$total ayahs saved';
  }

  @override
  String get quranDlWholeSurahShort => 'Whole surah';

  @override
  String get quranDlReadyOffline => 'Ready offline';

  @override
  String quranDlPartOffline(String have, String total) {
    return '$have of $total offline';
  }

  @override
  String quranDlStartFrom(String ayah) {
    return 'Starts from ayah $ayah';
  }

  @override
  String get quranDlPickStart => 'Start from';

  @override
  String get quranDlDelete => 'Delete download';

  @override
  String get quranDlDeleteTitle => 'Delete this download?';

  @override
  String quranDlDeleteFiles(String count) {
    return '$count files will be deleted';
  }

  @override
  String quranDlDeleteKeep(String keep, String count) {
    return '$keep ayahs stay, another saved range needs them. $count files go.';
  }

  @override
  String get quranDlDeleteNothing =>
      'Every file here is needed by another saved range, so nothing is deleted from the phone; only this entry goes.';

  @override
  String quranDlFrees(String size) {
    return 'Frees about $size';
  }

  @override
  String get quranDlDeleteYes => 'Delete';

  @override
  String get quranDlDeleted => 'Deleted';

  @override
  String get quranDlDeleteFailed =>
      'Some files couldn\'t be deleted. Try again.';

  @override
  String get quranStorageTitle => 'Audio storage';

  @override
  String get quranStorageTotal => 'In all';

  @override
  String get quranStorageDownloads => 'Downloads';

  @override
  String get quranStorageCache => 'Temporary cache';

  @override
  String get quranStorageUnknown => 'Size unknown';

  @override
  String get quranStorageFree => 'Free up space';

  @override
  String get quranStorageClearCache => 'Clear cache';

  @override
  String get quranStorageClearCacheHint => 'Downloads stay';

  @override
  String get quranStorageCleared => 'Cache cleared';

  @override
  String get quranStorageManage => 'See downloads';

  @override
  String get quranStorageWifiOnly => 'Download on Wi-Fi only';

  @override
  String get quranStorageCacheLimit => 'Cache limit';

  @override
  String get quranStorageEmpty => 'No recitation is stored on this phone.';

  @override
  String get quranDlDeletePlaying =>
      'Part of it is playing now. Deleting stops the recitation.';

  @override
  String quranDlSavedRow(String reciter, String quality) {
    return '$reciter · $quality';
  }

  @override
  String quranDlPickAyah(String ayah) {
    return 'Ayah $ayah';
  }

  @override
  String get quranDlNoMatch => 'No saved recitation matches.';

  @override
  String get quranDlLoading => 'Loading…';

  @override
  String get quranDlCouldNotPlay => 'Couldn\'t start it. Try again.';

  @override
  String quranDlQueued(String count) {
    return '$count more waiting';
  }

  @override
  String get quranDlSettings => 'Storage settings';

  @override
  String get quranDlCancelJob => 'Cancel download';

  @override
  String get quranDlCancelKeeps => 'Files already downloaded stay.';

  @override
  String get quranStorageCacheHelp =>
      'Recitation streamed recently, kept for a while. It goes by itself.';

  @override
  String get quranStorageDownloadsHelp =>
      'What you downloaded to listen offline.';

  @override
  String quranRecoverTitle(String ayah) {
    return '$ayah can\'t be played';
  }

  @override
  String quranRecoverWhere(String surah, String range) {
    return '$surah · $range';
  }

  @override
  String get quranRecoverOffline =>
      'There\'s no internet and this ayah isn\'t on the phone.';

  @override
  String get quranRecoverLocal =>
      'The downloaded file for this ayah is missing or can\'t be opened.';

  @override
  String get quranRecoverNetwork => 'The connection broke while loading.';

  @override
  String get quranRecoverServer =>
      'The recitation server isn\'t answering right now.';

  @override
  String get quranRecoverMissing =>
      'This reciter\'s recording of this ayah wasn\'t found.';

  @override
  String get quranRecoverCorrupt => 'The audio file is damaged.';

  @override
  String get quranRecoverUnsupported =>
      'This phone can\'t play this audio file.';

  @override
  String get quranRecoverOther => 'Something went wrong while playing.';

  @override
  String get quranRecoverTried =>
      'I tried every source for this ayah. Nothing was skipped.';

  @override
  String get quranRecoverRetry => 'Try again';

  @override
  String quranRecoverSkipTo(String ayah) {
    return 'Play from $ayah';
  }

  @override
  String get quranRecoverStop => 'Stop here';

  @override
  String get quranRecoverSkipNote => 'The skipped ayah won\'t count as heard.';

  @override
  String get quranDoneTitle => 'Listening complete';

  @override
  String get quranDonePartialTitle => 'Part of the range was heard';

  @override
  String quranDoneHeard(String count) {
    return 'You heard $count ayahs';
  }

  @override
  String quranDonePartial(String heard, String total, String left) {
    return '$heard of $total ayahs heard · $left left';
  }

  @override
  String get quranDoneAgain => 'Listen again';

  @override
  String quranDoneNext(String count, String from, String to) {
    return 'Next $count ayahs ($from–$to)';
  }

  @override
  String get quranDoneOther => 'Choose another range';

  @override
  String quranDoneRemaining(String count) {
    return 'Listen to the remaining $count ayahs';
  }

  @override
  String get quranDoneClose => 'Close';

  @override
  String get quranListenThisSurah => 'Listen to this surah';

  @override
  String get quranListenThisRange => 'Listen to this range';

  @override
  String get quranListenFromHere => 'Listen from here';

  @override
  String get quranListenAyahOnly => 'Listen to this ayah';

  @override
  String get quranDlPlaylist => 'Playlist';

  @override
  String get quranPlaylistsTitle => 'My playlists';

  @override
  String quranPlaylistsCount(String count) {
    return '$count playlists';
  }

  @override
  String get quranPlaylistsOpenHint => 'Your own order of surahs and ayahs';

  @override
  String get quranPlaylistNew => 'New playlist';

  @override
  String get quranPlaylistsEmptyTitle => 'No playlists yet';

  @override
  String get quranPlaylistsEmptyBody =>
      'Put surahs and ayahs in your own order and listen with one tap.';

  @override
  String quranPlaylistMeta(String entries, String ayahs) {
    return '$entries items · $ayahs ayahs';
  }

  @override
  String quranPlaylistMinutes(String minutes) {
    return 'about $minutes min';
  }

  @override
  String get quranPlaylistNoItems => 'No items yet';

  @override
  String get quranPlaylistNoItemsBody =>
      'Add a surah, an ayah or a range of ayahs.';

  @override
  String get quranPlaylistPlay => 'Listen to the playlist';

  @override
  String quranPlaylistContinueFrom(String item) {
    return 'Continue from item $item';
  }

  @override
  String get quranPlaylistPlayingNow => 'Playing now';

  @override
  String get quranPlaylistItems => 'Items';

  @override
  String get quranPlaylistAddItem => 'Add item';

  @override
  String get quranPlaylistEditItem => 'Change item';

  @override
  String get quranPlaylistAddButton => 'Add';

  @override
  String quranPlaylistItemAdded(String name) {
    return 'Added to “$name”';
  }

  @override
  String get quranPlaylistItemRemoved => 'Item removed';

  @override
  String get quranPlaylistRemoveItem => 'Remove from playlist';

  @override
  String get quranPlaylistPlayFromHere => 'Listen from here';

  @override
  String get quranPlaylistRename => 'Rename';

  @override
  String get quranPlaylistDuplicate => 'Make a copy';

  @override
  String get quranPlaylistDelete => 'Delete playlist';

  @override
  String get quranPlaylistManage => 'Playlist options';

  @override
  String quranPlaylistDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get quranPlaylistDeleteBody =>
      'Only the playlist goes. Downloaded recitations, bookmarks and collections stay.';

  @override
  String get quranPlaylistDeleted => 'Playlist deleted';

  @override
  String quranPlaylistCreated(String name) {
    return '“$name” created';
  }

  @override
  String get quranPlaylistNameTitle => 'Playlist name';

  @override
  String get quranPlaylistNameHint => 'e.g. Before sleeping';

  @override
  String get quranPlaylistErrNameEmpty => 'Give the playlist a name';

  @override
  String get quranPlaylistErrNameTaken => 'Another playlist has this name';

  @override
  String get quranPlaylistErrNewer =>
      'Saved by a newer version of the app. Update the app to change it.';

  @override
  String get quranPlaylistErrAccount =>
      'Your account changed, so nothing was saved.';

  @override
  String get quranPlaylistErrGeneric => 'Couldn’t save. Please try again.';

  @override
  String get quranPlaylistPlayEmpty => 'Add an item first';

  @override
  String get quranPlaylistPlayNoSource =>
      'This reciter’s recitation couldn’t be found';

  @override
  String get quranPlaylistPlayFailed =>
      'The player didn’t start. Please try again.';

  @override
  String get quranPlaylistSettings => 'Listening settings';

  @override
  String get quranPlaylistSettingsHint =>
      'Used by itself every time this playlist plays.';

  @override
  String get quranPlaylistSettingsNone =>
      'Plays with the player’s settings, once, from the beginning';

  @override
  String get quranPlaylistEachAyah => 'Each ayah';

  @override
  String get quranPlaylistGap => 'Pause after each ayah';

  @override
  String get quranPlaylistWhole => 'The whole playlist';

  @override
  String get quranPlaylistSpeed => 'Speed';

  @override
  String get quranPlaylistSpeedPlayer => 'As the player';

  @override
  String get quranPlaylistStart => 'Starts from';

  @override
  String get quranPlaylistStartBeginning => 'The beginning';

  @override
  String get quranPlaylistStartLast => 'Where it stopped';

  @override
  String get quranPlaylistReciter => 'Reciter';

  @override
  String get quranPlaylistReciterUsual => 'Your usual reciter';

  @override
  String get quranPlaylistReciterOwn => 'This playlist’s own reciter';

  @override
  String get quranPlaylistUseUsualReciter => 'Use my usual reciter';

  @override
  String get quranPlaylistSettingsSave => 'Save settings';

  @override
  String get quranPlaylistSettingsReset => 'Use the player’s settings';

  @override
  String get quranPlaylistSettingsSaved => 'Listening settings saved';

  @override
  String quranPlaylistChipAyah(String count) {
    return 'Each ayah $count';
  }

  @override
  String quranPlaylistChipWhole(String count) {
    return 'Playlist $count';
  }

  @override
  String quranPlaylistChipGap(String gap) {
    return 'Pause: $gap';
  }

  @override
  String quranPlaylistChipSpeed(String speed) {
    return 'Speed ${speed}x';
  }

  @override
  String get quranPlaylistChipResume => 'Starts where it stopped';

  @override
  String get quranPlaylistOffline => 'Listen offline';

  @override
  String get quranPlaylistDlNot =>
      'Not downloaded yet. It plays over the internet.';

  @override
  String quranPlaylistDlPartial(String present, String total) {
    return '$present of $total files are on the phone';
  }

  @override
  String get quranPlaylistDlReady => 'Ready to play without internet';

  @override
  String get quranPlaylistDlQueued => 'Waiting to download';

  @override
  String quranPlaylistDlDownloading(String done, String total) {
    return 'Downloading: $done of $total';
  }

  @override
  String get quranPlaylistDlPaused => 'Download paused';

  @override
  String quranPlaylistDlMissingNew(String count) {
    return '$count new files still to download';
  }

  @override
  String get quranPlaylistDlFailed => 'Some files didn’t download';

  @override
  String quranPlaylistDlOnPhone(String size) {
    return '$size on the phone';
  }

  @override
  String get quranPlaylistDlShared =>
      'Files already downloaded for other recitations are used, never copied.';

  @override
  String quranPlaylistDlDownload(String size) {
    return 'Download (about $size)';
  }

  @override
  String quranPlaylistDlDownloadRest(String size) {
    return 'Download the rest (about $size)';
  }

  @override
  String get quranPlaylistDlRemoveTitle => 'Remove this playlist’s download?';

  @override
  String quranPlaylistDlRemoveBody(String remove, String size) {
    return '$remove files will be removed, freeing about $size.';
  }

  @override
  String quranPlaylistDlRemoveKeep(String keep) {
    return '$keep files stay, because other recitations or playlists use them.';
  }

  @override
  String get quranPlaylistDlRemoveNothing =>
      'Every file is used by something else, so nothing will be removed.';

  @override
  String get quranPlaylistDlRemoved => 'Download removed. The playlist stays.';

  @override
  String get quranPlaylistDlNoStorage => 'The phone’s storage couldn’t be read';

  @override
  String get quranPlaylistAddTo => 'Add to a playlist';

  @override
  String get quranPlaylistOpen => 'Open';

  @override
  String get quranPlaylistAddSurah => 'Add this surah to a playlist';

  @override
  String get quranPlaylistAddRange => 'Add these ayahs to a playlist';

  @override
  String get quranPlaylistListenAll => 'Listen to all';

  @override
  String get quranPlaylistAddShort => 'Add to playlist';

  @override
  String quranPlaylistLeftOut(String count) {
    return '$count left out (not an ayah, or no longer here)';
  }

  @override
  String quranPlayerPlaylistItem(String item, String total) {
    return 'Item $item of $total';
  }

  @override
  String get quranPlayerPreviousItem => 'Previous item';

  @override
  String get quranPlayerNextItem => 'Next item';

  @override
  String get quranPlayerItemsTitle => 'The items';

  @override
  String get quranPlayerFromCollection => 'A collection';

  @override
  String get quranPlayerFromBookmarks => 'Bookmarks';

  @override
  String get quranPlayerOpenPlaylist => 'Open the playlist';
}
