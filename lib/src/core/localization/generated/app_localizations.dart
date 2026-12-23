import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Amal Tracker'**
  String get appTitle;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @prayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayer;

  /// No description provided for @prayerHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track your daily salah with consistency'**
  String get prayerHeaderSubtitle;

  /// No description provided for @activeNow.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE NOW'**
  String get activeNow;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'UPCOMING'**
  String get upcoming;

  /// No description provided for @amal.
  ///
  /// In en, this message translates to:
  /// **'Amal'**
  String get amal;

  /// No description provided for @dhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get dhikr;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reading;

  /// No description provided for @dua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get dua;

  /// No description provided for @reflection.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get reflection;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @todaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track today\'s prayers, routines, and progress.'**
  String get todaySubtitle;

  /// No description provided for @localDatabaseError.
  ///
  /// In en, this message translates to:
  /// **'Local database error'**
  String get localDatabaseError;

  /// No description provided for @preparingOfflineData.
  ///
  /// In en, this message translates to:
  /// **'Preparing offline data'**
  String get preparingOfflineData;

  /// No description provided for @creatingTodayOfflineData.
  ///
  /// In en, this message translates to:
  /// **'Creating today prayer logs and default categories'**
  String get creatingTodayOfflineData;

  /// No description provided for @todayPrayerLogs.
  ///
  /// In en, this message translates to:
  /// **'Today prayer logs'**
  String get todayPrayerLogs;

  /// No description provided for @fixedPrayersReady.
  ///
  /// In en, this message translates to:
  /// **'{count} fixed prayers ready'**
  String fixedPrayersReady(int count);

  /// No description provided for @dailyAmalCategories.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal categories'**
  String get dailyAmalCategories;

  /// No description provided for @defaultCategoriesReady.
  ///
  /// In en, this message translates to:
  /// **'{count} default categories'**
  String defaultCategoriesReady(int count);

  /// No description provided for @dhikrCategories.
  ///
  /// In en, this message translates to:
  /// **'Dhikr categories'**
  String get dhikrCategories;

  /// No description provided for @counterGroupsReady.
  ///
  /// In en, this message translates to:
  /// **'{count} counter groups'**
  String counterGroupsReady(int count);

  /// No description provided for @readingCategories.
  ///
  /// In en, this message translates to:
  /// **'Reading categories'**
  String get readingCategories;

  /// No description provided for @progressGroupsReady.
  ///
  /// In en, this message translates to:
  /// **'{count} progress groups'**
  String progressGroupsReady(int count);

  /// No description provided for @privateReflectionCategories.
  ///
  /// In en, this message translates to:
  /// **'Private reflection categories'**
  String get privateReflectionCategories;

  /// No description provided for @positiveTrackingGroupsReady.
  ///
  /// In en, this message translates to:
  /// **'{count} positive tracking groups'**
  String positiveTrackingGroupsReady(int count);

  /// No description provided for @loadingFromLocalDatabase.
  ///
  /// In en, this message translates to:
  /// **'Loading from local database'**
  String get loadingFromLocalDatabase;

  /// No description provided for @prayerSetup.
  ///
  /// In en, this message translates to:
  /// **'Prayer setup'**
  String get prayerSetup;

  /// No description provided for @todayPrayerSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} - {rakat} fard rakat'**
  String todayPrayerSetupTitle(String prayerName, int rakat);

  /// No description provided for @todayPrayerSetupDetails.
  ///
  /// In en, this message translates to:
  /// **'Fard: {fardStatus} | Sunnah before: {sunnahBefore} | Sunnah after: {sunnahAfter}'**
  String todayPrayerSetupDetails(
    String fardStatus,
    int sunnahBefore,
    int sunnahAfter,
  );

  /// No description provided for @prayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record fard, sunnah, jamaat, late, missed, and kaza states.'**
  String get prayerSubtitle;

  /// No description provided for @amalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create fully custom daily amal items and routines.'**
  String get amalSubtitle;

  /// No description provided for @dhikrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count dhikr, durood, miswak, and other repeatable targets.'**
  String get dhikrSubtitle;

  /// No description provided for @readingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track Quran, hadith, tafsir, and Islamic reading progress.'**
  String get readingSubtitle;

  /// No description provided for @duaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse curated duas and attach them to routines.'**
  String get duaSubtitle;

  /// No description provided for @reflectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Private self-review and daily improvement'**
  String get reflectionSubtitle;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review progress with gentle consistency and comeback streaks.'**
  String get reportsSubtitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage language, theme, prayer settings, reminders, and privacy.'**
  String get settingsSubtitle;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Begin with clarity'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'Set up a calm, private space for prayer, daily amal, dhikr, reading, dua, and reflection.'**
  String get onboardingWelcomeDescription;

  /// No description provided for @onboardingWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build your daily prayer, dhikr, reading and amal routine with clarity.'**
  String get onboardingWelcomeSubtitle;

  /// No description provided for @onboardingPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data stays local'**
  String get onboardingPrivateTitle;

  /// No description provided for @onboardingPrivateDescription.
  ///
  /// In en, this message translates to:
  /// **'Your tracking and reflection notes stay on this device unless you choose otherwise later.'**
  String get onboardingPrivateDescription;

  /// No description provided for @onboardingPrayerTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times need your location'**
  String get onboardingPrayerTimesTitle;

  /// No description provided for @onboardingPrayerTimesDescription.
  ///
  /// In en, this message translates to:
  /// **'Use current location or enter coordinates manually. If you skip this, no location is saved and prayer times stay hidden until you configure them.'**
  String get onboardingPrayerTimesDescription;

  /// No description provided for @onboardingReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start gently'**
  String get onboardingReadyTitle;

  /// No description provided for @onboardingReadyDescription.
  ///
  /// In en, this message translates to:
  /// **'Your starter trackers are ready. Begin with one small action and let consistency grow at a human pace.'**
  String get onboardingReadyDescription;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingContinueManually.
  ///
  /// In en, this message translates to:
  /// **'Continue manually'**
  String get onboardingContinueManually;

  /// No description provided for @onboardingSkipForNow.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get onboardingSkipForNow;

  /// No description provided for @onboardingSetLocation.
  ///
  /// In en, this message translates to:
  /// **'Set location'**
  String get onboardingSetLocation;

  /// No description provided for @onboardingStartTracking.
  ///
  /// In en, this message translates to:
  /// **'Start tracking'**
  String get onboardingStartTracking;

  /// No description provided for @onboardingStartUsingApp.
  ///
  /// In en, this message translates to:
  /// **'Start using Amal Tracker'**
  String get onboardingStartUsingApp;

  /// No description provided for @onboardingLocationSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional. Save a real location now, or leave it empty and configure it later.'**
  String get onboardingLocationSheetSubtitle;

  /// No description provided for @resetOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset onboarding'**
  String get resetOnboardingTitle;

  /// No description provided for @resetOnboardingDescription.
  ///
  /// In en, this message translates to:
  /// **'Show the first-time setup flow again on the next app start.'**
  String get resetOnboardingDescription;

  /// No description provided for @resetOnboardingDone.
  ///
  /// In en, this message translates to:
  /// **'Onboarding has been reset.'**
  String get resetOnboardingDone;

  /// No description provided for @onboardingStepWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingStepWelcome;

  /// No description provided for @onboardingStepLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardingStepLanguage;

  /// No description provided for @onboardingStepTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get onboardingStepTheme;

  /// No description provided for @onboardingStepLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get onboardingStepLocation;

  /// No description provided for @onboardingStepPrayerRules.
  ///
  /// In en, this message translates to:
  /// **'Prayer rules'**
  String get onboardingStepPrayerRules;

  /// No description provided for @onboardingStepNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get onboardingStepNotifications;

  /// No description provided for @onboardingStepFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onboardingStepFinish;

  /// No description provided for @onboardingLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get onboardingLanguageTitle;

  /// No description provided for @onboardingLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change this later from Settings.'**
  String get onboardingLanguageSubtitle;

  /// No description provided for @onboardingUseSystemLanguage.
  ///
  /// In en, this message translates to:
  /// **'Use system language'**
  String get onboardingUseSystemLanguage;

  /// No description provided for @onboardingUseSystemLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow your device language when the app starts.'**
  String get onboardingUseSystemLanguageDescription;

  /// No description provided for @onboardingEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get onboardingEnglish;

  /// No description provided for @onboardingEnglishDescription.
  ///
  /// In en, this message translates to:
  /// **'Use English for the app interface.'**
  String get onboardingEnglishDescription;

  /// No description provided for @onboardingBangla.
  ///
  /// In en, this message translates to:
  /// **'বাংলা'**
  String get onboardingBangla;

  /// No description provided for @onboardingBanglaDescription.
  ///
  /// In en, this message translates to:
  /// **'Use Bangla for the app interface.'**
  String get onboardingBanglaDescription;

  /// No description provided for @onboardingThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your theme'**
  String get onboardingThemeTitle;

  /// No description provided for @onboardingThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the look that feels calm and comfortable for daily use.'**
  String get onboardingThemeSubtitle;

  /// No description provided for @onboardingThemeChoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Preview the app with this calm visual mood.'**
  String get onboardingThemeChoiceDescription;

  /// No description provided for @onboardingUseCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get onboardingUseCurrentLocation;

  /// No description provided for @onboardingUseCurrentLocationDescription.
  ///
  /// In en, this message translates to:
  /// **'Grant permission and save your real location for prayer times.'**
  String get onboardingUseCurrentLocationDescription;

  /// No description provided for @onboardingManualLocation.
  ///
  /// In en, this message translates to:
  /// **'Set location manually'**
  String get onboardingManualLocation;

  /// No description provided for @onboardingManualLocationDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter coordinates yourself without using device location.'**
  String get onboardingManualLocationDescription;

  /// No description provided for @onboardingSkipLocation.
  ///
  /// In en, this message translates to:
  /// **'Skip location'**
  String get onboardingSkipLocation;

  /// No description provided for @onboardingSkipLocationDescription.
  ///
  /// In en, this message translates to:
  /// **'No location will be saved. Prayer times can be configured later.'**
  String get onboardingSkipLocationDescription;

  /// No description provided for @onboardingLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your prayer time location'**
  String get onboardingLocationTitle;

  /// No description provided for @onboardingLocationBoldMessage.
  ///
  /// In en, this message translates to:
  /// **'Your location is needed only to calculate accurate local prayer times.'**
  String get onboardingLocationBoldMessage;

  /// No description provided for @onboardingLocationTrackingInfo.
  ///
  /// In en, this message translates to:
  /// **'Amal Tracker does not need your location for daily amal, dhikr, reading, dua or reflection tracking. These features work fully without location.'**
  String get onboardingLocationTrackingInfo;

  /// No description provided for @onboardingLocationDisabledWarning.
  ///
  /// In en, this message translates to:
  /// **'If location is not turned on, prayer times and prayer-time-based reminders will stay disabled until you set a location.'**
  String get onboardingLocationDisabledWarning;

  /// No description provided for @onboardingLocationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Location set successfully.'**
  String get onboardingLocationSuccess;

  /// No description provided for @onboardingLocationDeniedManual.
  ///
  /// In en, this message translates to:
  /// **'Location was not enabled. You can still use the app manually.'**
  String get onboardingLocationDeniedManual;

  /// No description provided for @onboardingLocationTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get onboardingLocationTryAgain;

  /// No description provided for @onboardingManualLocationHelper.
  ///
  /// In en, this message translates to:
  /// **'You can enter coordinates manually if location permission is not available.'**
  String get onboardingManualLocationHelper;

  /// No description provided for @onboardingLocationNameLabel.
  ///
  /// In en, this message translates to:
  /// **'City / area name'**
  String get onboardingLocationNameLabel;

  /// No description provided for @onboardingSaveManualLocation.
  ///
  /// In en, this message translates to:
  /// **'Save location'**
  String get onboardingSaveManualLocation;

  /// No description provided for @onboardingPrayerRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer time rules'**
  String get onboardingPrayerRulesTitle;

  /// No description provided for @onboardingPrayerRulesDescription.
  ///
  /// In en, this message translates to:
  /// **'These rules help calculate prayer times more accurately for your location.'**
  String get onboardingPrayerRulesDescription;

  /// No description provided for @onboardingPrayerRulesNoLocationInfo.
  ///
  /// In en, this message translates to:
  /// **'Prayer time rules are saved, but prayer times will appear after you set a location.'**
  String get onboardingPrayerRulesNoLocationInfo;

  /// No description provided for @onboardingMadhhabSection.
  ///
  /// In en, this message translates to:
  /// **'Madhhab'**
  String get onboardingMadhhabSection;

  /// No description provided for @onboardingMadhhabHanafiDescription.
  ///
  /// In en, this message translates to:
  /// **'Use Hanafi Asr timing.'**
  String get onboardingMadhhabHanafiDescription;

  /// No description provided for @onboardingMadhhabStandardDescription.
  ///
  /// In en, this message translates to:
  /// **'Use Shafi, Maliki, and Hanbali Asr timing.'**
  String get onboardingMadhhabStandardDescription;

  /// No description provided for @onboardingAdjustPrayerRules.
  ///
  /// In en, this message translates to:
  /// **'Adjust prayer rules'**
  String get onboardingAdjustPrayerRules;

  /// No description provided for @onboardingSetupModeTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you want to begin?'**
  String get onboardingSetupModeTitle;

  /// No description provided for @onboardingSetupModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can start simple and customize everything later.'**
  String get onboardingSetupModeSubtitle;

  /// No description provided for @onboardingManualMode.
  ///
  /// In en, this message translates to:
  /// **'Full Manual Mode'**
  String get onboardingManualMode;

  /// No description provided for @onboardingManualModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty flexible setup. You will create your own daily amal, dhikr, reading and reflection items.'**
  String get onboardingManualModeDescription;

  /// No description provided for @onboardingPresetMode.
  ///
  /// In en, this message translates to:
  /// **'Preset mode'**
  String get onboardingPresetMode;

  /// No description provided for @onboardingPresetModeDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose a gentle starter direction. Presets are not applied until you confirm them later.'**
  String get onboardingPresetModeDescription;

  /// No description provided for @onboardingPresetGentle.
  ///
  /// In en, this message translates to:
  /// **'Gentle'**
  String get onboardingPresetGentle;

  /// No description provided for @onboardingPresetGentleDescription.
  ///
  /// In en, this message translates to:
  /// **'A light start for one or two daily habits.'**
  String get onboardingPresetGentleDescription;

  /// No description provided for @onboardingPresetBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced Starter Preset'**
  String get onboardingPresetBalanced;

  /// No description provided for @onboardingPresetBalancedDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with a small balanced routine for prayer, dhikr, reading and daily amal.'**
  String get onboardingPresetBalancedDescription;

  /// No description provided for @onboardingPresetFocused.
  ///
  /// In en, this message translates to:
  /// **'Focused'**
  String get onboardingPresetFocused;

  /// No description provided for @onboardingPresetFocusedDescription.
  ///
  /// In en, this message translates to:
  /// **'A stronger setup for users who already have a daily rhythm.'**
  String get onboardingPresetFocusedDescription;

  /// No description provided for @onboardingPresetPrayerFocused.
  ///
  /// In en, this message translates to:
  /// **'Prayer-Focused Preset'**
  String get onboardingPresetPrayerFocused;

  /// No description provided for @onboardingPresetPrayerFocusedDescription.
  ///
  /// In en, this message translates to:
  /// **'Focus first on prayer consistency, sunnah and kaza tracking.'**
  String get onboardingPresetPrayerFocusedDescription;

  /// No description provided for @onboardingPresetDhikrQuran.
  ///
  /// In en, this message translates to:
  /// **'Everyday amal'**
  String get onboardingPresetDhikrQuran;

  /// No description provided for @onboardingPresetDhikrQuranDescription.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening azkar, tasbih after prayers, sunnah dhikr, Quran, Duha, Tahajjud and a few surahs, each at its own time.'**
  String get onboardingPresetDhikrQuranDescription;

  /// No description provided for @onboardingItemSubhanallah.
  ///
  /// In en, this message translates to:
  /// **'SubhanAllah'**
  String get onboardingItemSubhanallah;

  /// No description provided for @onboardingItemAlhamdulillah.
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah'**
  String get onboardingItemAlhamdulillah;

  /// No description provided for @onboardingItemAllahuAkbar.
  ///
  /// In en, this message translates to:
  /// **'Allahu Akbar'**
  String get onboardingItemAllahuAkbar;

  /// No description provided for @onboardingItemAstaghfirullah.
  ///
  /// In en, this message translates to:
  /// **'Astaghfirullah'**
  String get onboardingItemAstaghfirullah;

  /// No description provided for @onboardingItemDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood'**
  String get onboardingItemDurood;

  /// No description provided for @onboardingItemQuran10.
  ///
  /// In en, this message translates to:
  /// **'Quran 10 minutes'**
  String get onboardingItemQuran10;

  /// No description provided for @onboardingItemHadith.
  ///
  /// In en, this message translates to:
  /// **'Hadith 1–2'**
  String get onboardingItemHadith;

  /// No description provided for @onboardingItemTafsir10.
  ///
  /// In en, this message translates to:
  /// **'Tafsir 10 minutes'**
  String get onboardingItemTafsir10;

  /// No description provided for @onboardingStarterChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you want to start?'**
  String get onboardingStarterChoiceTitle;

  /// No description provided for @onboardingStarterManualTitle.
  ///
  /// In en, this message translates to:
  /// **'I\'ll set it up myself'**
  String get onboardingStarterManualTitle;

  /// No description provided for @onboardingStarterManualDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty tracker and add your own amal later.'**
  String get onboardingStarterManualDescription;

  /// No description provided for @onboardingPresetPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'This preset adds'**
  String get onboardingPresetPreviewTitle;

  /// No description provided for @onboardingPresetGroupDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get onboardingPresetGroupDhikr;

  /// No description provided for @onboardingPresetGroupReading.
  ///
  /// In en, this message translates to:
  /// **'Quran & reading'**
  String get onboardingPresetGroupReading;

  /// No description provided for @onboardingPresetGroupSurah.
  ///
  /// In en, this message translates to:
  /// **'Amal & surahs'**
  String get onboardingPresetGroupSurah;

  /// No description provided for @onboardingPresetTimes.
  ///
  /// In en, this message translates to:
  /// **'{count} times'**
  String onboardingPresetTimes(String count);

  /// No description provided for @onboardingPresetNoReminders.
  ///
  /// In en, this message translates to:
  /// **'No extra reminders are added. You can turn one on for any amal later.'**
  String get onboardingPresetNoReminders;

  /// No description provided for @onboardingPresetStudentBusy.
  ///
  /// In en, this message translates to:
  /// **'Student / Busy Routine'**
  String get onboardingPresetStudentBusy;

  /// No description provided for @onboardingPresetStudentBusyDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with a light routine that is easy to maintain.'**
  String get onboardingPresetStudentBusyDescription;

  /// No description provided for @onboardingNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders stay under your control'**
  String get onboardingNotificationsTitle;

  /// No description provided for @onboardingNotificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'Enable reminders only when you want them. Prayer-relative reminders wait until prayer settings exist.'**
  String get onboardingNotificationsDescription;

  /// No description provided for @onboardingNotificationsSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable gentle reminders?'**
  String get onboardingNotificationsSetupTitle;

  /// No description provided for @onboardingNotificationsSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders can help you stay consistent without pressure.'**
  String get onboardingNotificationsSetupSubtitle;

  /// No description provided for @onboardingNotificationsOptionalInfo.
  ///
  /// In en, this message translates to:
  /// **'Notifications are optional. You can use Amal Tracker fully without them.'**
  String get onboardingNotificationsOptionalInfo;

  /// No description provided for @onboardingEnableReminders.
  ///
  /// In en, this message translates to:
  /// **'Enable reminders'**
  String get onboardingEnableReminders;

  /// No description provided for @onboardingEnableRemindersDescription.
  ///
  /// In en, this message translates to:
  /// **'Ask permission and prepare eligible reminders for your setup.'**
  String get onboardingEnableRemindersDescription;

  /// No description provided for @onboardingNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get onboardingNotNow;

  /// No description provided for @onboardingNotNowDescription.
  ///
  /// In en, this message translates to:
  /// **'No permission will be requested. You can enable reminders later.'**
  String get onboardingNotNowDescription;

  /// No description provided for @onboardingPrayerRemindersNeedLocation.
  ///
  /// In en, this message translates to:
  /// **'Prayer-time reminders will become available after you set your location.'**
  String get onboardingPrayerRemindersNeedLocation;

  /// No description provided for @onboardingNotificationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications were not enabled. You can turn them on later.'**
  String get onboardingNotificationPermissionDenied;

  /// No description provided for @onboardingEnableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Prepare reminders'**
  String get onboardingEnableNotifications;

  /// No description provided for @onboardingEnableNotificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep notification setup in mind for reminders you create later.'**
  String get onboardingEnableNotificationsDescription;

  /// No description provided for @onboardingSkipNotifications.
  ///
  /// In en, this message translates to:
  /// **'Skip reminders'**
  String get onboardingSkipNotifications;

  /// No description provided for @onboardingSkipNotificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'You can turn reminders on from any tracker when you need them.'**
  String get onboardingSkipNotificationsDescription;

  /// No description provided for @onboardingFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'Your space is ready'**
  String get onboardingFinishTitle;

  /// No description provided for @onboardingFinishDescription.
  ///
  /// In en, this message translates to:
  /// **'Begin with one sincere action. The app will grow with your routine.'**
  String get onboardingFinishDescription;

  /// No description provided for @onboardingFinishReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'You are ready to begin'**
  String get onboardingFinishReadyTitle;

  /// No description provided for @onboardingFinishStartSmallMessage.
  ///
  /// In en, this message translates to:
  /// **'Start small. Consistency matters more than perfection.'**
  String get onboardingFinishStartSmallMessage;

  /// No description provided for @onboardingSummaryLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardingSummaryLanguage;

  /// No description provided for @onboardingSummaryTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get onboardingSummaryTheme;

  /// No description provided for @onboardingSummaryLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get onboardingSummaryLocation;

  /// No description provided for @onboardingSummaryPrayerRules.
  ///
  /// In en, this message translates to:
  /// **'Prayer rules'**
  String get onboardingSummaryPrayerRules;

  /// No description provided for @onboardingSummarySetupMode.
  ///
  /// In en, this message translates to:
  /// **'Setup mode'**
  String get onboardingSummarySetupMode;

  /// No description provided for @onboardingSummaryNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get onboardingSummaryNotifications;

  /// No description provided for @onboardingSummaryNotificationsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get onboardingSummaryNotificationsEnabled;

  /// No description provided for @onboardingSummaryManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get onboardingSummaryManual;

  /// No description provided for @onboardingSummarySystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get onboardingSummarySystemDefault;

  /// No description provided for @onboardingNotSetYet.
  ///
  /// In en, this message translates to:
  /// **'Not set yet'**
  String get onboardingNotSetYet;

  /// No description provided for @onboardingFinishSummaryPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Private tracking stays local.'**
  String get onboardingFinishSummaryPrivacy;

  /// No description provided for @onboardingFinishSummaryPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times appear only after a real location is saved.'**
  String get onboardingFinishSummaryPrayerTimes;

  /// No description provided for @onboardingFinishSummaryRoutine.
  ///
  /// In en, this message translates to:
  /// **'Starter presets are optional and never forced.'**
  String get onboardingFinishSummaryRoutine;

  /// No description provided for @foundationStatus.
  ///
  /// In en, this message translates to:
  /// **'Foundation ready'**
  String get foundationStatus;

  /// No description provided for @foundationDescription.
  ///
  /// In en, this message translates to:
  /// **'The app shell, routes, theme tokens, and localization are in place. Feature modules can now be added on top of this structure.'**
  String get foundationDescription;

  /// No description provided for @offlineFirst.
  ///
  /// In en, this message translates to:
  /// **'Offline-first'**
  String get offlineFirst;

  /// No description provided for @offlineFirstDescription.
  ///
  /// In en, this message translates to:
  /// **'Local data will be the source of truth so tracking works without internet.'**
  String get offlineFirstDescription;

  /// No description provided for @dynamicEngine.
  ///
  /// In en, this message translates to:
  /// **'Dynamic tracker engine'**
  String get dynamicEngine;

  /// No description provided for @dynamicEngineDescription.
  ///
  /// In en, this message translates to:
  /// **'Prayer, amal, dhikr, reading, dua, and reflection will share one flexible foundation.'**
  String get dynamicEngineDescription;

  /// No description provided for @privacyFirst.
  ///
  /// In en, this message translates to:
  /// **'Privacy-first'**
  String get privacyFirst;

  /// No description provided for @privacyFirstDescription.
  ///
  /// In en, this message translates to:
  /// **'Sensitive reflection data should stay local unless the user explicitly enables sync.'**
  String get privacyFirstDescription;

  /// No description provided for @themeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeSectionTitle;

  /// No description provided for @themeSectionDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose a calm Islamic visual mood for the app foundation.'**
  String get themeSectionDescription;

  /// No description provided for @themeMinimalWhite.
  ///
  /// In en, this message translates to:
  /// **'Minimal White'**
  String get themeMinimalWhite;

  /// No description provided for @themeSoftGreen.
  ///
  /// In en, this message translates to:
  /// **'Soft Green'**
  String get themeSoftGreen;

  /// No description provided for @themeIvoryGold.
  ///
  /// In en, this message translates to:
  /// **'Ivory Gold'**
  String get themeIvoryGold;

  /// No description provided for @themeBlackGold.
  ///
  /// In en, this message translates to:
  /// **'Black Gold'**
  String get themeBlackGold;

  /// No description provided for @themeRamadanEmber.
  ///
  /// In en, this message translates to:
  /// **'Ramadan Ember'**
  String get themeRamadanEmber;

  /// No description provided for @themeMosqueAqua.
  ///
  /// In en, this message translates to:
  /// **'Mosque Aqua'**
  String get themeMosqueAqua;

  /// No description provided for @themeEmeraldEmber.
  ///
  /// In en, this message translates to:
  /// **'Emerald Ember'**
  String get themeEmeraldEmber;

  /// No description provided for @themeDeepTealNight.
  ///
  /// In en, this message translates to:
  /// **'Deep Teal Night'**
  String get themeDeepTealNight;

  /// No description provided for @themeManuscriptSepia.
  ///
  /// In en, this message translates to:
  /// **'Manuscript Sepia'**
  String get themeManuscriptSepia;

  /// No description provided for @themeLanternGold.
  ///
  /// In en, this message translates to:
  /// **'Lantern Gold'**
  String get themeLanternGold;

  /// No description provided for @themeIamLight.
  ///
  /// In en, this message translates to:
  /// **'IAM Light'**
  String get themeIamLight;

  /// No description provided for @themeIamDark.
  ///
  /// In en, this message translates to:
  /// **'IAM Dark'**
  String get themeIamDark;

  /// No description provided for @addDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Add Amal'**
  String get addDailyAmal;

  /// No description provided for @editDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Edit Amal'**
  String get editDailyAmal;

  /// No description provided for @noDailyAmalItems.
  ///
  /// In en, this message translates to:
  /// **'No daily amal items yet'**
  String get noDailyAmalItems;

  /// No description provided for @addFirstAmal.
  ///
  /// In en, this message translates to:
  /// **'Create your first daily amal and it will appear here for today\'s checklist.'**
  String get addFirstAmal;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @itemNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an item name'**
  String get itemNameRequired;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @categoryMiswak.
  ///
  /// In en, this message translates to:
  /// **'Miswak'**
  String get categoryMiswak;

  /// No description provided for @categoryNaflPrayer.
  ///
  /// In en, this message translates to:
  /// **'Nafl Prayer'**
  String get categoryNaflPrayer;

  /// No description provided for @categoryQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get categoryQuran;

  /// No description provided for @categoryDua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get categoryDua;

  /// No description provided for @categoryMasnunAmal.
  ///
  /// In en, this message translates to:
  /// **'Masnun Amal'**
  String get categoryMasnunAmal;

  /// No description provided for @categoryCharity.
  ///
  /// In en, this message translates to:
  /// **'Charity'**
  String get categoryCharity;

  /// No description provided for @categoryParents.
  ///
  /// In en, this message translates to:
  /// **'Parents'**
  String get categoryParents;

  /// No description provided for @categoryGoodCharacter.
  ///
  /// In en, this message translates to:
  /// **'Good Character'**
  String get categoryGoodCharacter;

  /// No description provided for @categoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get categoryCustom;

  /// No description provided for @manageCategories.
  ///
  /// In en, this message translates to:
  /// **'Manage categories'**
  String get manageCategories;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'New Category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category Name'**
  String get categoryName;

  /// No description provided for @categoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Category name is required'**
  String get categoryNameRequired;

  /// No description provided for @defaultCategory.
  ///
  /// In en, this message translates to:
  /// **'Default category'**
  String get defaultCategory;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get archive;

  /// No description provided for @archiveItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove amal?'**
  String get archiveItemTitle;

  /// No description provided for @archiveItemMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {itemName} from the checklist? Old history will stay safe.'**
  String archiveItemMessage(String itemName);

  /// No description provided for @archiveCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove category?'**
  String get archiveCategoryTitle;

  /// No description provided for @archiveCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {categoryName}? Items in this category will be hidden, but old history will stay safe.'**
  String archiveCategoryMessage(String categoryName);

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @todaysProgress.
  ///
  /// In en, this message translates to:
  /// **'Today\'s progress'**
  String get todaysProgress;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get completed;

  /// No description provided for @categoryProgress.
  ///
  /// In en, this message translates to:
  /// **'Category progress'**
  String get categoryProgress;

  /// No description provided for @dailyChecklist.
  ///
  /// In en, this message translates to:
  /// **'Daily checklist'**
  String get dailyChecklist;

  /// No description provided for @noItemsInCategory.
  ///
  /// In en, this message translates to:
  /// **'No items in this category yet.'**
  String get noItemsInCategory;

  /// No description provided for @addFromPresets.
  ///
  /// In en, this message translates to:
  /// **'Add from presets'**
  String get addFromPresets;

  /// No description provided for @presets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presets;

  /// No description provided for @presetAdded.
  ///
  /// In en, this message translates to:
  /// **'Preset added to your checklist'**
  String get presetAdded;

  /// No description provided for @presetAddedWithReminderFailures.
  ///
  /// In en, this message translates to:
  /// **'Preset added, but some reminders could not be created.'**
  String get presetAddedWithReminderFailures;

  /// No description provided for @presetBasicReading.
  ///
  /// In en, this message translates to:
  /// **'Basic Reading Routine'**
  String get presetBasicReading;

  /// No description provided for @presetBasicReadingDescription.
  ///
  /// In en, this message translates to:
  /// **'Establish a daily habit of 10 min Quran, 1-2 Hadith, and 10 min Tafsir.'**
  String get presetBasicReadingDescription;

  /// No description provided for @presetDailyQuran10Min.
  ///
  /// In en, this message translates to:
  /// **'Quran 10 minutes'**
  String get presetDailyQuran10Min;

  /// No description provided for @presetHadith1_2.
  ///
  /// In en, this message translates to:
  /// **'Hadith 1-2'**
  String get presetHadith1_2;

  /// No description provided for @presetTafsir10Min.
  ///
  /// In en, this message translates to:
  /// **'Tafsir 10 minutes'**
  String get presetTafsir10Min;

  /// No description provided for @selectItemsToAdd.
  ///
  /// In en, this message translates to:
  /// **'Select items to add to your routine'**
  String get selectItemsToAdd;

  /// No description provided for @alreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'Already added'**
  String get alreadyAdded;

  /// No description provided for @reflectionStatusRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a reflection status'**
  String get reflectionStatusRequired;

  /// No description provided for @privateNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Private note saved'**
  String get privateNoteSaved;

  /// No description provided for @presetMiswakStarter.
  ///
  /// In en, this message translates to:
  /// **'Miswak Starter'**
  String get presetMiswakStarter;

  /// No description provided for @presetMiswakStarterDescription.
  ///
  /// In en, this message translates to:
  /// **'Sunnah of miswak with the five prayers, one amal in all five times.'**
  String get presetMiswakStarterDescription;

  /// No description provided for @presetAyatulKursiStarter.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi Starter'**
  String get presetAyatulKursiStarter;

  /// No description provided for @presetAyatulKursiStarterDescription.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi after every obligatory prayer, one amal in all five times.'**
  String get presetAyatulKursiStarterDescription;

  /// No description provided for @presetQuranStarter.
  ///
  /// In en, this message translates to:
  /// **'Quran Starter'**
  String get presetQuranStarter;

  /// No description provided for @presetQuranStarterDescription.
  ///
  /// In en, this message translates to:
  /// **'Surah Yasin, Waqiah, and Mulk with reminders.'**
  String get presetQuranStarterDescription;

  /// No description provided for @presetBasicDailyStarter.
  ///
  /// In en, this message translates to:
  /// **'Basic Daily Starter'**
  String get presetBasicDailyStarter;

  /// No description provided for @presetBasicDailyStarterDescription.
  ///
  /// In en, this message translates to:
  /// **'Essential daily habits like charity and helping others.'**
  String get presetBasicDailyStarterDescription;

  /// No description provided for @presetMiswakFajr.
  ///
  /// In en, this message translates to:
  /// **'Miswak (Fajr)'**
  String get presetMiswakFajr;

  /// No description provided for @presetMiswakDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Miswak (Dhuhr)'**
  String get presetMiswakDhuhr;

  /// No description provided for @presetMiswakAsr.
  ///
  /// In en, this message translates to:
  /// **'Miswak (Asr)'**
  String get presetMiswakAsr;

  /// No description provided for @presetMiswakMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Miswak (Maghrib)'**
  String get presetMiswakMaghrib;

  /// No description provided for @presetMiswakIsha.
  ///
  /// In en, this message translates to:
  /// **'Miswak (Isha)'**
  String get presetMiswakIsha;

  /// No description provided for @presetAyatulKursiFajr.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi (Fajr)'**
  String get presetAyatulKursiFajr;

  /// No description provided for @presetAyatulKursiDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi (Dhuhr)'**
  String get presetAyatulKursiDhuhr;

  /// No description provided for @presetAyatulKursiAsr.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi (Asr)'**
  String get presetAyatulKursiAsr;

  /// No description provided for @presetAyatulKursiMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi (Maghrib)'**
  String get presetAyatulKursiMaghrib;

  /// No description provided for @presetAyatulKursiIsha.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi (Isha)'**
  String get presetAyatulKursiIsha;

  /// No description provided for @presetSurahYasin.
  ///
  /// In en, this message translates to:
  /// **'Surah Yasin'**
  String get presetSurahYasin;

  /// No description provided for @presetSurahWaqiah.
  ///
  /// In en, this message translates to:
  /// **'Surah Waqiah'**
  String get presetSurahWaqiah;

  /// No description provided for @presetGiveCharity.
  ///
  /// In en, this message translates to:
  /// **'Give Charity'**
  String get presetGiveCharity;

  /// No description provided for @presetHelpSomeone.
  ///
  /// In en, this message translates to:
  /// **'Help Someone'**
  String get presetHelpSomeone;

  /// No description provided for @presetUseMiswak.
  ///
  /// In en, this message translates to:
  /// **'Use miswak'**
  String get presetUseMiswak;

  /// No description provided for @presetAyatulKursi.
  ///
  /// In en, this message translates to:
  /// **'Ayatul Kursi'**
  String get presetAyatulKursi;

  /// No description provided for @onboardingPresetAfterEveryPrayer.
  ///
  /// In en, this message translates to:
  /// **'after every prayer'**
  String get onboardingPresetAfterEveryPrayer;

  /// No description provided for @presetCategoryMiswak.
  ///
  /// In en, this message translates to:
  /// **'Miswak'**
  String get presetCategoryMiswak;

  /// No description provided for @presetReadSurahMulk.
  ///
  /// In en, this message translates to:
  /// **'Surah Mulk'**
  String get presetReadSurahMulk;

  /// No description provided for @presetCategoryQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get presetCategoryQuran;

  /// No description provided for @presetMakeDuaForParents.
  ///
  /// In en, this message translates to:
  /// **'Make dua for parents'**
  String get presetMakeDuaForParents;

  /// No description provided for @presetCategoryDua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get presetCategoryDua;

  /// No description provided for @presetMorningAzkar.
  ///
  /// In en, this message translates to:
  /// **'Morning azkar'**
  String get presetMorningAzkar;

  /// No description provided for @presetEveningAzkar.
  ///
  /// In en, this message translates to:
  /// **'Evening azkar'**
  String get presetEveningAzkar;

  /// No description provided for @presetCategoryMasnunAmal.
  ///
  /// In en, this message translates to:
  /// **'Masnun Amal'**
  String get presetCategoryMasnunAmal;

  /// No description provided for @presetTwoRakahNafl.
  ///
  /// In en, this message translates to:
  /// **'Two rakah nafl'**
  String get presetTwoRakahNafl;

  /// No description provided for @presetCategoryNaflPrayer.
  ///
  /// In en, this message translates to:
  /// **'Nafl Prayer'**
  String get presetCategoryNaflPrayer;

  /// No description provided for @presetReadOnePageQuran.
  ///
  /// In en, this message translates to:
  /// **'Read one page Quran'**
  String get presetReadOnePageQuran;

  /// No description provided for @presetReviewShortSurah.
  ///
  /// In en, this message translates to:
  /// **'Review a short surah'**
  String get presetReviewShortSurah;

  /// No description provided for @presetListenQuranRecitation.
  ///
  /// In en, this message translates to:
  /// **'Listen to Quran recitation'**
  String get presetListenQuranRecitation;

  /// No description provided for @presetBeginnerDhikr.
  ///
  /// In en, this message translates to:
  /// **'Beginner Dhikr'**
  String get presetBeginnerDhikr;

  /// No description provided for @presetBeginnerDhikrDescription.
  ///
  /// In en, this message translates to:
  /// **'A simple daily dhikr counter for SubhanAllah, Alhamdulillah, Allahu Akbar.'**
  String get presetBeginnerDhikrDescription;

  /// No description provided for @presetSubhanAllah.
  ///
  /// In en, this message translates to:
  /// **'SubhanAllah'**
  String get presetSubhanAllah;

  /// No description provided for @presetAlhamdulillah.
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah'**
  String get presetAlhamdulillah;

  /// No description provided for @presetAllahuAkbar.
  ///
  /// In en, this message translates to:
  /// **'Allahu Akbar'**
  String get presetAllahuAkbar;

  /// No description provided for @presetCategoryPraise.
  ///
  /// In en, this message translates to:
  /// **'Praise'**
  String get presetCategoryPraise;

  /// No description provided for @presetDuroodShareef.
  ///
  /// In en, this message translates to:
  /// **'Durood Shareef'**
  String get presetDuroodShareef;

  /// No description provided for @presetAstaghfirullah.
  ///
  /// In en, this message translates to:
  /// **'Astaghfirullah'**
  String get presetAstaghfirullah;

  /// No description provided for @presetCategorySeekingForgiveness.
  ///
  /// In en, this message translates to:
  /// **'Seeking Forgiveness'**
  String get presetCategorySeekingForgiveness;

  /// No description provided for @presetMorningEveningDhikr.
  ///
  /// In en, this message translates to:
  /// **'Morning & Evening Dhikr'**
  String get presetMorningEveningDhikr;

  /// No description provided for @presetMorningEveningDhikrDescription.
  ///
  /// In en, this message translates to:
  /// **'Essential daily remembrance.'**
  String get presetMorningEveningDhikrDescription;

  /// No description provided for @categoryProgressValue.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} complete • {percent}%'**
  String categoryProgressValue(int completed, int total, int percent);

  /// No description provided for @addNewAmal.
  ///
  /// In en, this message translates to:
  /// **'Add new amal'**
  String get addNewAmal;

  /// No description provided for @addAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Amal'**
  String get addAmalTitle;

  /// No description provided for @addAmalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to add a new amal'**
  String get addAmalSubtitle;

  /// No description provided for @createCustomAmal.
  ///
  /// In en, this message translates to:
  /// **'Create custom amal'**
  String get createCustomAmal;

  /// No description provided for @createCustomAmalDesc.
  ///
  /// In en, this message translates to:
  /// **'Add your own daily task and schedule'**
  String get createCustomAmalDesc;

  /// No description provided for @addFromPresetsDescAmal.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud, Yasin, Mulk, Istighfar...'**
  String get addFromPresetsDescAmal;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @onPathOfPleasure.
  ///
  /// In en, this message translates to:
  /// **'On the path of Allah\'s pleasure'**
  String get onPathOfPleasure;

  /// No description provided for @amongTotalAmal.
  ///
  /// In en, this message translates to:
  /// **'Among {total} amal today'**
  String amongTotalAmal(int total);

  /// No description provided for @previousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get previousDay;

  /// No description provided for @nextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get nextDay;

  /// No description provided for @goToToday.
  ///
  /// In en, this message translates to:
  /// **'Go to today'**
  String get goToToday;

  /// No description provided for @prayerProgress.
  ///
  /// In en, this message translates to:
  /// **'Prayer progress'**
  String get prayerProgress;

  /// No description provided for @fardComplete.
  ///
  /// In en, this message translates to:
  /// **'fard complete'**
  String get fardComplete;

  /// No description provided for @prayerChecklist.
  ///
  /// In en, this message translates to:
  /// **'Prayer checklist'**
  String get prayerChecklist;

  /// No description provided for @fard.
  ///
  /// In en, this message translates to:
  /// **'Fard'**
  String get fard;

  /// No description provided for @fardRakat.
  ///
  /// In en, this message translates to:
  /// **'{count} fard rakat'**
  String fardRakat(int count);

  /// No description provided for @sunnahBeforeRakat.
  ///
  /// In en, this message translates to:
  /// **'Sunnah before: {count} rakat'**
  String sunnahBeforeRakat(int count);

  /// No description provided for @sunnahAfterRakat.
  ///
  /// In en, this message translates to:
  /// **'Sunnah after: {count} rakat'**
  String sunnahAfterRakat(int count);

  /// No description provided for @witrRakat.
  ///
  /// In en, this message translates to:
  /// **'Witr: {count} rakat'**
  String witrRakat(int count);

  /// No description provided for @onTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get onTime;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get late;

  /// No description provided for @kaza.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get kaza;

  /// No description provided for @missed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get missed;

  /// No description provided for @excused.
  ///
  /// In en, this message translates to:
  /// **'Excused'**
  String get excused;

  /// No description provided for @prayerDayExcusedTitle.
  ///
  /// In en, this message translates to:
  /// **'Excused all day'**
  String get prayerDayExcusedTitle;

  /// No description provided for @prayerDayExcusedHint.
  ///
  /// In en, this message translates to:
  /// **'Unprayed fard of this day become excused.'**
  String get prayerDayExcusedHint;

  /// No description provided for @congregation.
  ///
  /// In en, this message translates to:
  /// **'Congregation'**
  String get congregation;

  /// No description provided for @alone.
  ///
  /// In en, this message translates to:
  /// **'Alone'**
  String get alone;

  /// No description provided for @prayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed'**
  String get prayed;

  /// No description provided for @notApplicable.
  ///
  /// In en, this message translates to:
  /// **'N/A'**
  String get notApplicable;

  /// No description provided for @jamaah.
  ///
  /// In en, this message translates to:
  /// **'Jamaah'**
  String get jamaah;

  /// No description provided for @fardPrayerTime.
  ///
  /// In en, this message translates to:
  /// **'Fard prayer time'**
  String get fardPrayerTime;

  /// No description provided for @naflPrayerTime.
  ///
  /// In en, this message translates to:
  /// **'Nafl prayer time'**
  String get naflPrayerTime;

  /// No description provided for @forbiddenTime.
  ///
  /// In en, this message translates to:
  /// **'Forbidden time'**
  String get forbiddenTime;

  /// No description provided for @tahajjudTime.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud time'**
  String get tahajjudTime;

  /// No description provided for @prayerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer settings'**
  String get prayerSettingsTitle;

  /// No description provided for @jumuah.
  ///
  /// In en, this message translates to:
  /// **'Jumuah'**
  String get jumuah;

  /// No description provided for @jumuahMode.
  ///
  /// In en, this message translates to:
  /// **'Friday Jumuah mode'**
  String get jumuahMode;

  /// No description provided for @jumuahTracking.
  ///
  /// In en, this message translates to:
  /// **'Use Jumuah on Fridays'**
  String get jumuahTracking;

  /// No description provided for @jumuahTrackingDescription.
  ///
  /// In en, this message translates to:
  /// **'When enabled, Friday Dhuhr becomes Jumuah with Jumuah, Dhuhr instead, missed, and excused options.'**
  String get jumuahTrackingDescription;

  /// No description provided for @jumuahWithCongregation.
  ///
  /// In en, this message translates to:
  /// **'Jumuah with congregation'**
  String get jumuahWithCongregation;

  /// No description provided for @dhuhrPrayedInstead.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr prayed instead'**
  String get dhuhrPrayedInstead;

  /// No description provided for @prayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimes;

  /// No description provided for @prayerTimesNotConfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are not set up yet. Set your location.'**
  String get prayerTimesNotConfiguredTitle;

  /// No description provided for @prayerTimesNotConfiguredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on location or set your location manually to see accurate prayer times.'**
  String get prayerTimesNotConfiguredSubtitle;

  /// No description provided for @prayerTimesSetLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Set location'**
  String get prayerTimesSetLocationButton;

  /// No description provided for @prayerTimesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times need a location'**
  String get prayerTimesUnavailable;

  /// No description provided for @prayerTimesUnavailableDescription.
  ///
  /// In en, this message translates to:
  /// **'Turn on location or set your location manually to see prayer times.'**
  String get prayerTimesUnavailableDescription;

  /// No description provided for @prayerTimeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer time settings'**
  String get prayerTimeSettingsTitle;

  /// No description provided for @prayerTimeSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your calculation rule and Asr rule.'**
  String get prayerTimeSettingsDescription;

  /// No description provided for @prayerTimeSettingsDefaultConcept.
  ///
  /// In en, this message translates to:
  /// **'If you are unsure about these calculation methods, it is perfectly fine to leave them on their default settings.'**
  String get prayerTimeSettingsDefaultConcept;

  /// No description provided for @prayerTimeSettingsAccuracyNote.
  ///
  /// In en, this message translates to:
  /// **'We are continuously working to make the prayer time calculations more accurate and reliable.'**
  String get prayerTimeSettingsAccuracyNote;

  /// No description provided for @prayerLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location label'**
  String get prayerLocationLabel;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @latitudeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a latitude from -90 to 90'**
  String get latitudeInvalid;

  /// No description provided for @longitudeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a longitude from -180 to 180'**
  String get longitudeInvalid;

  /// No description provided for @calculationMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation rule'**
  String get calculationMethod;

  /// No description provided for @asrRule.
  ///
  /// In en, this message translates to:
  /// **'Asr rule'**
  String get asrRule;

  /// No description provided for @highLatitudeRule.
  ///
  /// In en, this message translates to:
  /// **'High-latitude rule'**
  String get highLatitudeRule;

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get useCurrentLocation;

  /// No description provided for @savePrayerTimeSettings.
  ///
  /// In en, this message translates to:
  /// **'Save times'**
  String get savePrayerTimeSettings;

  /// No description provided for @prayerTimeSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Prayer time settings saved'**
  String get prayerTimeSettingsSaved;

  /// No description provided for @prayerSettingsSavedReminderUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Settings saved, but reminders could not be updated. Please try again.'**
  String get prayerSettingsSavedReminderUpdateFailed;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get locationServicesDisabled;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Please enable it in app settings.'**
  String get locationPermissionDeniedForever;

  /// No description provided for @locationTimeout.
  ///
  /// In en, this message translates to:
  /// **'Location request timed out. Please try again.'**
  String get locationTimeout;

  /// No description provided for @locationError.
  ///
  /// In en, this message translates to:
  /// **'Could not fetch location.'**
  String get locationError;

  /// No description provided for @fetchingLocation.
  ///
  /// In en, this message translates to:
  /// **'Fetching location…'**
  String get fetchingLocation;

  /// No description provided for @prayerTimeOffsetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Time adjustment (precaution)'**
  String get prayerTimeOffsetsTitle;

  /// No description provided for @prayerSettingsErrorInvalidLocation.
  ///
  /// In en, this message translates to:
  /// **'Prayer times could not be calculated for this location. Please choose a valid location.'**
  String get prayerSettingsErrorInvalidLocation;

  /// No description provided for @prayerTimeOffsetsDescription.
  ///
  /// In en, this message translates to:
  /// **'Minutes added to each calculated time. The Bangladesh preset matches the Islamic Foundation timetable.'**
  String get prayerTimeOffsetsDescription;

  /// No description provided for @prayerOffsetPresetBangladesh.
  ///
  /// In en, this message translates to:
  /// **'Bangladesh (Islamic Foundation)'**
  String get prayerOffsetPresetBangladesh;

  /// No description provided for @prayerOffsetPresetNone.
  ///
  /// In en, this message translates to:
  /// **'No adjustment'**
  String get prayerOffsetPresetNone;

  /// No description provided for @prayerOffsetMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String prayerOffsetMinutes(String minutes);

  /// No description provided for @prayerOffsetSunriseHint.
  ///
  /// In en, this message translates to:
  /// **'Sunrise ends Fajr, so keeping it earlier is the safer side.'**
  String get prayerOffsetSunriseHint;

  /// No description provided for @prayerOffsetDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get prayerOffsetDecrease;

  /// No description provided for @prayerOffsetIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get prayerOffsetIncrease;

  /// No description provided for @prayerReminderWindowExpiringTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep prayer reminders on'**
  String get prayerReminderWindowExpiringTitle;

  /// No description provided for @prayerReminderWindowExpiringBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app once so the next days\' prayer reminders can be scheduled.'**
  String get prayerReminderWindowExpiringBody;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @prayerNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} note'**
  String prayerNoteTitle(String prayerName);

  /// No description provided for @fajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get fajr;

  /// No description provided for @dhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get dhuhr;

  /// No description provided for @asr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asr;

  /// No description provided for @maghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get maghrib;

  /// No description provided for @isha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get isha;

  /// No description provided for @addDhikr.
  ///
  /// In en, this message translates to:
  /// **'Add Dhikr'**
  String get addDhikr;

  /// No description provided for @editDhikr.
  ///
  /// In en, this message translates to:
  /// **'Edit Dhikr'**
  String get editDhikr;

  /// No description provided for @dhikrName.
  ///
  /// In en, this message translates to:
  /// **'Dhikr name'**
  String get dhikrName;

  /// No description provided for @dhikrNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a dhikr name'**
  String get dhikrNameRequired;

  /// No description provided for @optionalTarget.
  ///
  /// In en, this message translates to:
  /// **'Target count'**
  String get optionalTarget;

  /// No description provided for @dhikrSessionTargetOptional.
  ///
  /// In en, this message translates to:
  /// **'Session Target (Optional)'**
  String get dhikrSessionTargetOptional;

  /// No description provided for @targetCount.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get targetCount;

  /// No description provided for @targetCountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive target count'**
  String get targetCountInvalid;

  /// No description provided for @dhikrProgress.
  ///
  /// In en, this message translates to:
  /// **'Dhikr progress'**
  String get dhikrProgress;

  /// No description provided for @totalDhikrToday.
  ///
  /// In en, this message translates to:
  /// **'Total dhikr today'**
  String get totalDhikrToday;

  /// No description provided for @dhikrList.
  ///
  /// In en, this message translates to:
  /// **'Dhikr list'**
  String get dhikrList;

  /// No description provided for @dhikrCounter.
  ///
  /// In en, this message translates to:
  /// **'Dhikr counter'**
  String get dhikrCounter;

  /// No description provided for @addNewDhikr.
  ///
  /// In en, this message translates to:
  /// **'Add new dhikr'**
  String get addNewDhikr;

  /// No description provided for @addDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Dhikr'**
  String get addDhikrTitle;

  /// No description provided for @addDhikrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to add a new dhikr'**
  String get addDhikrSubtitle;

  /// No description provided for @createCustomDhikr.
  ///
  /// In en, this message translates to:
  /// **'Create custom dhikr'**
  String get createCustomDhikr;

  /// No description provided for @createCustomDhikrDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a custom dhikr to track daily'**
  String get createCustomDhikrDesc;

  /// No description provided for @addFromPresetsDescDhikr.
  ///
  /// In en, this message translates to:
  /// **'Morning, Evening, After Prayer Adhkar...'**
  String get addFromPresetsDescDhikr;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @plusOne.
  ///
  /// In en, this message translates to:
  /// **'+1'**
  String get plusOne;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @noTarget.
  ///
  /// In en, this message translates to:
  /// **'No target'**
  String get noTarget;

  /// No description provided for @ofTarget.
  ///
  /// In en, this message translates to:
  /// **'of {target}'**
  String ofTarget(int target);

  /// No description provided for @ofTargetThisTime.
  ///
  /// In en, this message translates to:
  /// **'of {target} this time'**
  String ofTargetThisTime(String target);

  /// No description provided for @noDhikrItems.
  ///
  /// In en, this message translates to:
  /// **'No dhikr items yet'**
  String get noDhikrItems;

  /// No description provided for @addFirstDhikr.
  ///
  /// In en, this message translates to:
  /// **'Add a dhikr with a target count, then count it from here every day.'**
  String get addFirstDhikr;

  /// No description provided for @startFirstRemembrance.
  ///
  /// In en, this message translates to:
  /// **'Start your first remembrance'**
  String get startFirstRemembrance;

  /// No description provided for @addDhikrTargetBegin.
  ///
  /// In en, this message translates to:
  /// **'Add a Dhikr target and begin with a calm heart.'**
  String get addDhikrTargetBegin;

  /// No description provided for @addFirstDhikrButton.
  ///
  /// In en, this message translates to:
  /// **'Add First Dhikr'**
  String get addFirstDhikrButton;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @dhikrCategoryTasbih.
  ///
  /// In en, this message translates to:
  /// **'Tasbih'**
  String get dhikrCategoryTasbih;

  /// No description provided for @dhikrCategoryIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get dhikrCategoryIstighfar;

  /// No description provided for @dhikrCategoryDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood'**
  String get dhikrCategoryDurood;

  /// No description provided for @dhikrCategoryMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning Dhikr'**
  String get dhikrCategoryMorning;

  /// No description provided for @dhikrCategoryEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening Dhikr'**
  String get dhikrCategoryEvening;

  /// No description provided for @removeDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove dhikr?'**
  String get removeDhikrTitle;

  /// No description provided for @removeDhikrMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {dhikrName} from your dhikr list? Old history will stay safe.'**
  String removeDhikrMessage(String dhikrName);

  /// No description provided for @duaLibrary.
  ///
  /// In en, this message translates to:
  /// **'Dua library'**
  String get duaLibrary;

  /// No description provided for @duaSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search dua, meaning, source...'**
  String get duaSearchHint;

  /// No description provided for @allDuas.
  ///
  /// In en, this message translates to:
  /// **'All duas'**
  String get allDuas;

  /// No description provided for @favoriteDuas.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoriteDuas;

  /// No description provided for @duasAvailable.
  ///
  /// In en, this message translates to:
  /// **'Duas'**
  String get duasAvailable;

  /// No description provided for @savedDuas.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedDuas;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @transliteration.
  ///
  /// In en, this message translates to:
  /// **'Transliteration'**
  String get transliteration;

  /// No description provided for @meaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get meaning;

  /// No description provided for @banglaMeaning.
  ///
  /// In en, this message translates to:
  /// **'Bangla meaning'**
  String get banglaMeaning;

  /// No description provided for @personalNote.
  ///
  /// In en, this message translates to:
  /// **'Personal note'**
  String get personalNote;

  /// No description provided for @addPersonalNote.
  ///
  /// In en, this message translates to:
  /// **'Add your own note'**
  String get addPersonalNote;

  /// No description provided for @saveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get saveNote;

  /// No description provided for @noDuasFound.
  ///
  /// In en, this message translates to:
  /// **'No duas found'**
  String get noDuasFound;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Save dua'**
  String get favorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove saved dua'**
  String get removeFavorite;

  /// No description provided for @addDuaToDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Add to Daily Amal'**
  String get addDuaToDailyAmal;

  /// No description provided for @duaAddedToDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Added to Daily Amal'**
  String get duaAddedToDailyAmal;

  /// No description provided for @duaMarkedCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'Marked done in Daily Amal for today'**
  String get duaMarkedCompletedToday;

  /// No description provided for @duaAlreadyInDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Already in Daily Amal'**
  String get duaAlreadyInDailyAmal;

  /// No description provided for @addReading.
  ///
  /// In en, this message translates to:
  /// **'Add Reading'**
  String get addReading;

  /// No description provided for @editReading.
  ///
  /// In en, this message translates to:
  /// **'Edit Reading'**
  String get editReading;

  /// No description provided for @readingPlanName.
  ///
  /// In en, this message translates to:
  /// **'Reading plan name'**
  String get readingPlanName;

  /// No description provided for @readingPlanNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reading plan name'**
  String get readingPlanNameRequired;

  /// No description provided for @readingProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading progress'**
  String get readingProgress;

  /// No description provided for @readingHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track your Quran, hadith, tafsir, and Islamic book progress.'**
  String get readingHeaderSubtitle;

  /// No description provided for @readingFocusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Knowledge is light.'**
  String get readingFocusSubtitle;

  /// No description provided for @nextReading.
  ///
  /// In en, this message translates to:
  /// **'Next Reading'**
  String get nextReading;

  /// No description provided for @plansCompleted.
  ///
  /// In en, this message translates to:
  /// **'Plans Completed'**
  String get plansCompleted;

  /// No description provided for @dailyReadingFocus.
  ///
  /// In en, this message translates to:
  /// **'Daily Reading Focus'**
  String get dailyReadingFocus;

  /// No description provided for @totalReadingToday.
  ///
  /// In en, this message translates to:
  /// **'Total reading today'**
  String get totalReadingToday;

  /// No description provided for @readingList.
  ///
  /// In en, this message translates to:
  /// **'Reading list'**
  String get readingList;

  /// No description provided for @addNewReading.
  ///
  /// In en, this message translates to:
  /// **'Add new reading'**
  String get addNewReading;

  /// No description provided for @addReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Reading'**
  String get addReadingTitle;

  /// No description provided for @addReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to track your reading'**
  String get addReadingSubtitle;

  /// No description provided for @createCustomReading.
  ///
  /// In en, this message translates to:
  /// **'Create custom reading'**
  String get createCustomReading;

  /// No description provided for @createCustomReadingDesc.
  ///
  /// In en, this message translates to:
  /// **'Track any Islamic book or material'**
  String get createCustomReadingDesc;

  /// No description provided for @addFromPresetsDescReading.
  ///
  /// In en, this message translates to:
  /// **'Quran, Hadith, Seerah, Tafsir...'**
  String get addFromPresetsDescReading;

  /// No description provided for @pagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pagesCount(int count);

  /// No description provided for @noReadingItems.
  ///
  /// In en, this message translates to:
  /// **'No reading plans yet'**
  String get noReadingItems;

  /// No description provided for @addFirstReading.
  ///
  /// In en, this message translates to:
  /// **'Add a Quran, hadith, tafsir, or book reading plan and track daily progress here.'**
  String get addFirstReading;

  /// No description provided for @completedValue.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completedValue;

  /// No description provided for @completedValueRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid completed value'**
  String get completedValueRequired;

  /// No description provided for @targetValueInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid target value'**
  String get targetValueInvalid;

  /// No description provided for @targetValue.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get targetValue;

  /// No description provided for @readingUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get readingUnit;

  /// No description provided for @readingType.
  ///
  /// In en, this message translates to:
  /// **'Reading type'**
  String get readingType;

  /// No description provided for @sourceName.
  ///
  /// In en, this message translates to:
  /// **'Source name'**
  String get sourceName;

  /// No description provided for @startReference.
  ///
  /// In en, this message translates to:
  /// **'Start reference'**
  String get startReference;

  /// No description provided for @endReference.
  ///
  /// In en, this message translates to:
  /// **'End reference'**
  String get endReference;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Duration minutes'**
  String get durationMinutes;

  /// No description provided for @readingNote.
  ///
  /// In en, this message translates to:
  /// **'Reading note'**
  String get readingNote;

  /// No description provided for @logReading.
  ///
  /// In en, this message translates to:
  /// **'Log reading'**
  String get logReading;

  /// No description provided for @updateProgress.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateProgress;

  /// No description provided for @removeReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove reading plan?'**
  String get removeReadingTitle;

  /// No description provided for @removeReadingMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {readingName} from your reading list? Old history will stay safe.'**
  String removeReadingMessage(String readingName);

  /// No description provided for @defaultTargetWithUnit.
  ///
  /// In en, this message translates to:
  /// **'Default target: {value} {unit}'**
  String defaultTargetWithUnit(String value, String unit);

  /// No description provided for @optionalNote.
  ///
  /// In en, this message translates to:
  /// **'Note (Optional)'**
  String get optionalNote;

  /// No description provided for @sourceNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Al Quran, Tafsir Ibn Kathir'**
  String get sourceNameHint;

  /// No description provided for @startReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Surah Al-Baqarah 1, Page 35'**
  String get startReferenceHint;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pages;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// No description provided for @ayah.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get ayah;

  /// No description provided for @surah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get surah;

  /// No description provided for @juz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juz;

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chapters;

  /// No description provided for @hadithCount.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get hadithCount;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @quran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get quran;

  /// No description provided for @hadith.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get hadith;

  /// No description provided for @tafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsir;

  /// No description provided for @seerah.
  ///
  /// In en, this message translates to:
  /// **'Seerah'**
  String get seerah;

  /// No description provided for @islamicBook.
  ///
  /// In en, this message translates to:
  /// **'Islamic book'**
  String get islamicBook;

  /// No description provided for @addReflection.
  ///
  /// In en, this message translates to:
  /// **'Add Reflection'**
  String get addReflection;

  /// No description provided for @editReflection.
  ///
  /// In en, this message translates to:
  /// **'Edit Reflection'**
  String get editReflection;

  /// No description provided for @reflectionName.
  ///
  /// In en, this message translates to:
  /// **'Reflection item name'**
  String get reflectionName;

  /// No description provided for @reflectionNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reflection item name'**
  String get reflectionNameRequired;

  /// No description provided for @reflectionMode.
  ///
  /// In en, this message translates to:
  /// **'Reflection mode'**
  String get reflectionMode;

  /// No description provided for @reflectionModeSelfControl.
  ///
  /// In en, this message translates to:
  /// **'Self-control'**
  String get reflectionModeSelfControl;

  /// No description provided for @reflectionModeHabitResistance.
  ///
  /// In en, this message translates to:
  /// **'Habit resistance'**
  String get reflectionModeHabitResistance;

  /// No description provided for @reflectionModeRepentance.
  ///
  /// In en, this message translates to:
  /// **'Repentance'**
  String get reflectionModeRepentance;

  /// No description provided for @reflectionModeGratitude.
  ///
  /// In en, this message translates to:
  /// **'Gratitude'**
  String get reflectionModeGratitude;

  /// No description provided for @reflectionModeDailyReview.
  ///
  /// In en, this message translates to:
  /// **'Daily review'**
  String get reflectionModeDailyReview;

  /// No description provided for @reflectionModeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reflectionModeCustom;

  /// No description provided for @reflectionIntention.
  ///
  /// In en, this message translates to:
  /// **'Intention'**
  String get reflectionIntention;

  /// No description provided for @reflectionIntentionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Control anger before speaking'**
  String get reflectionIntentionHint;

  /// No description provided for @defaultReflectionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Default reflection prompt'**
  String get defaultReflectionPrompt;

  /// No description provided for @defaultReflectionPromptHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., What triggered me today?'**
  String get defaultReflectionPromptHint;

  /// No description provided for @reflectionRoutineSlot.
  ///
  /// In en, this message translates to:
  /// **'Routine slot'**
  String get reflectionRoutineSlot;

  /// No description provided for @reflectionSetupHint.
  ///
  /// In en, this message translates to:
  /// **'Use item menu to add a reminder'**
  String get reflectionSetupHint;

  /// No description provided for @privateByDefault.
  ///
  /// In en, this message translates to:
  /// **'Private by default'**
  String get privateByDefault;

  /// No description provided for @reflectionEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start your journey of self-improvement and daily reflection.'**
  String get reflectionEmptySubtitle;

  /// No description provided for @reflectionTrigger.
  ///
  /// In en, this message translates to:
  /// **'What triggered it?'**
  String get reflectionTrigger;

  /// No description provided for @reflectionTriggerHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Boredom, stress, argument'**
  String get reflectionTriggerHint;

  /// No description provided for @reflectionResponse.
  ///
  /// In en, this message translates to:
  /// **'How did you respond?'**
  String get reflectionResponse;

  /// No description provided for @reflectionResponseHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Felt urge but walked away'**
  String get reflectionResponseHint;

  /// No description provided for @reflectionRepentance.
  ///
  /// In en, this message translates to:
  /// **'Repentance or dua'**
  String get reflectionRepentance;

  /// No description provided for @reflectionRepentanceHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Astaghfirullah, seeking strength'**
  String get reflectionRepentanceHint;

  /// No description provided for @reflectionNextPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan for next time'**
  String get reflectionNextPlan;

  /// No description provided for @reflectionNextPlanHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Put phone away when feeling stressed'**
  String get reflectionNextPlanHint;

  /// No description provided for @additionalPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Additional private note'**
  String get additionalPrivateNote;

  /// No description provided for @statusRequired.
  ///
  /// In en, this message translates to:
  /// **'Status is required'**
  String get statusRequired;

  /// No description provided for @reflectionProgress.
  ///
  /// In en, this message translates to:
  /// **'Reflection progress'**
  String get reflectionProgress;

  /// No description provided for @supportiveReflectionToday.
  ///
  /// In en, this message translates to:
  /// **'Supportive reflections today'**
  String get supportiveReflectionToday;

  /// No description provided for @supportiveReflectionCount.
  ///
  /// In en, this message translates to:
  /// **'{value}/{total} supportive reflections today'**
  String supportiveReflectionCount(int value, int total);

  /// No description provided for @reflectionList.
  ///
  /// In en, this message translates to:
  /// **'Reflection list'**
  String get reflectionList;

  /// No description provided for @noReflectionItems.
  ///
  /// In en, this message translates to:
  /// **'No reflection items yet'**
  String get noReflectionItems;

  /// No description provided for @addFirstReflection.
  ///
  /// In en, this message translates to:
  /// **'Add a private growth area and track it with mercy-focused notes.'**
  String get addFirstReflection;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @logReflection.
  ///
  /// In en, this message translates to:
  /// **'Log reflection'**
  String get logReflection;

  /// No description provided for @privateReflectionHint.
  ///
  /// In en, this message translates to:
  /// **'This is private local-first reflection data. Keep notes practical and mercy-focused.'**
  String get privateReflectionHint;

  /// No description provided for @reflectionStatus.
  ///
  /// In en, this message translates to:
  /// **'Reflection status'**
  String get reflectionStatus;

  /// No description provided for @resistanceCount.
  ///
  /// In en, this message translates to:
  /// **'Times resisted'**
  String get resistanceCount;

  /// No description provided for @privateNote.
  ///
  /// In en, this message translates to:
  /// **'Private note'**
  String get privateNote;

  /// No description provided for @removeReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove reflection item?'**
  String get removeReflectionTitle;

  /// No description provided for @removeReflectionMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove {reflectionName} from your reflection list? Old history will stay safe.'**
  String removeReflectionMessage(String reflectionName);

  /// No description provided for @muhasabahStrugglesTab.
  ///
  /// In en, this message translates to:
  /// **'Struggles'**
  String get muhasabahStrugglesTab;

  /// No description provided for @muhasabahGratitudeTab.
  ///
  /// In en, this message translates to:
  /// **'Gratitude / Blessings'**
  String get muhasabahGratitudeTab;

  /// No description provided for @muhasabahDailyReflectionTab.
  ///
  /// In en, this message translates to:
  /// **'Daily Reflection'**
  String get muhasabahDailyReflectionTab;

  /// No description provided for @muhasabahSelfCorrectionTab.
  ///
  /// In en, this message translates to:
  /// **'Self-Correction'**
  String get muhasabahSelfCorrectionTab;

  /// No description provided for @muhasabahMood.
  ///
  /// In en, this message translates to:
  /// **'Mood / Spiritual State'**
  String get muhasabahMood;

  /// No description provided for @muhasabahShortNote.
  ///
  /// In en, this message translates to:
  /// **'Short Reflection Note'**
  String get muhasabahShortNote;

  /// No description provided for @muhasabahSaveReflection.
  ///
  /// In en, this message translates to:
  /// **'Save Reflection'**
  String get muhasabahSaveReflection;

  /// No description provided for @muhasabahDeeperReflection.
  ///
  /// In en, this message translates to:
  /// **'Add deeper reflection'**
  String get muhasabahDeeperReflection;

  /// No description provided for @muhasabahLessonsLearned.
  ///
  /// In en, this message translates to:
  /// **'Lessons Learned'**
  String get muhasabahLessonsLearned;

  /// No description provided for @muhasabahGoodDeeds.
  ///
  /// In en, this message translates to:
  /// **'Good Deeds'**
  String get muhasabahGoodDeeds;

  /// No description provided for @muhasabahMistakesNoticed.
  ///
  /// In en, this message translates to:
  /// **'Mistakes Noticed'**
  String get muhasabahMistakesNoticed;

  /// No description provided for @muhasabahPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Private Note'**
  String get muhasabahPrivateNote;

  /// No description provided for @muhasabahMistakeOrSin.
  ///
  /// In en, this message translates to:
  /// **'Mistake / Sin'**
  String get muhasabahMistakeOrSin;

  /// No description provided for @muhasabahCorrectionAction.
  ///
  /// In en, this message translates to:
  /// **'Correction Action'**
  String get muhasabahCorrectionAction;

  /// No description provided for @muhasabahSavePrivately.
  ///
  /// In en, this message translates to:
  /// **'Save Privately'**
  String get muhasabahSavePrivately;

  /// No description provided for @muhasabahMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'Add more details'**
  String get muhasabahMoreDetails;

  /// No description provided for @muhasabahWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get muhasabahWhatHappened;

  /// No description provided for @muhasabahWhyHappened.
  ///
  /// In en, this message translates to:
  /// **'Why did it happen?'**
  String get muhasabahWhyHappened;

  /// No description provided for @muhasabahTargetAmount.
  ///
  /// In en, this message translates to:
  /// **'Target amount'**
  String get muhasabahTargetAmount;

  /// No description provided for @muhasabahCompletedAmount.
  ///
  /// In en, this message translates to:
  /// **'Completed amount'**
  String get muhasabahCompletedAmount;

  /// No description provided for @muhasabahPreventionPlan.
  ///
  /// In en, this message translates to:
  /// **'Prevention plan'**
  String get muhasabahPreventionPlan;

  /// No description provided for @muhasabahPendingCorrections.
  ///
  /// In en, this message translates to:
  /// **'Pending Corrections'**
  String get muhasabahPendingCorrections;

  /// No description provided for @muhasabahRecentHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent History'**
  String get muhasabahRecentHistory;

  /// No description provided for @muhasabahMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark Done'**
  String get muhasabahMarkDone;

  /// No description provided for @muhasabahPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get muhasabahPlanned;

  /// No description provided for @muhasabahDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get muhasabahDone;

  /// No description provided for @muhasabahSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get muhasabahSkipped;

  /// No description provided for @logGratitude.
  ///
  /// In en, this message translates to:
  /// **'Log Gratitude'**
  String get logGratitude;

  /// No description provided for @gratitudeProgress.
  ///
  /// In en, this message translates to:
  /// **'Gratitude progress'**
  String get gratitudeProgress;

  /// No description provided for @gratitudeLoggedCount.
  ///
  /// In en, this message translates to:
  /// **'{value}/{total} blessings logged today'**
  String gratitudeLoggedCount(int value, int total);

  /// No description provided for @logged.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get logged;

  /// No description provided for @whatGratefulFor.
  ///
  /// In en, this message translates to:
  /// **'What are you grateful for today?'**
  String get whatGratefulFor;

  /// No description provided for @howExpressedGratitude.
  ///
  /// In en, this message translates to:
  /// **'How did you express gratitude?'**
  String get howExpressedGratitude;

  /// No description provided for @howExpressedHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Said Alhamdulillah, did a good deed'**
  String get howExpressedHint;

  /// No description provided for @blessingsRealized.
  ///
  /// In en, this message translates to:
  /// **'Lessons or blessings realized'**
  String get blessingsRealized;

  /// No description provided for @blessingsRealizedHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., Felt content, noticed peace'**
  String get blessingsRealizedHint;

  /// No description provided for @gratitudeNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write down a blessing or gratitude note...'**
  String get gratitudeNoteHint;

  /// No description provided for @notMarked.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get notMarked;

  /// No description provided for @cleanDay.
  ///
  /// In en, this message translates to:
  /// **'Clean day'**
  String get cleanDay;

  /// No description provided for @resisted.
  ///
  /// In en, this message translates to:
  /// **'Resisted'**
  String get resisted;

  /// No description provided for @struggled.
  ///
  /// In en, this message translates to:
  /// **'Struggled'**
  String get struggled;

  /// No description provided for @repented.
  ///
  /// In en, this message translates to:
  /// **'Repented'**
  String get repented;

  /// No description provided for @needsReflection.
  ///
  /// In en, this message translates to:
  /// **'Needs reflection'**
  String get needsReflection;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @snoozeFiveMins.
  ///
  /// In en, this message translates to:
  /// **'Snooze (5 mins)'**
  String get snoozeFiveMins;

  /// No description provided for @snoozeTenMins.
  ///
  /// In en, this message translates to:
  /// **'Snooze (10 mins)'**
  String get snoozeTenMins;

  /// No description provided for @dismissAlarm.
  ///
  /// In en, this message translates to:
  /// **'Dismiss Alarm'**
  String get dismissAlarm;

  /// No description provided for @snoozeAction.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snoozeAction;

  /// No description provided for @dismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissAction;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @removeReminder.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get removeReminder;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @repeatDays.
  ///
  /// In en, this message translates to:
  /// **'Repeat days'**
  String get repeatDays;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @reminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved'**
  String get reminderSaved;

  /// No description provided for @reminderRemoved.
  ///
  /// In en, this message translates to:
  /// **'Reminder removed'**
  String get reminderRemoved;

  /// No description provided for @reminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are not allowed yet.'**
  String get reminderBlocked;

  /// No description provided for @reminderType.
  ///
  /// In en, this message translates to:
  /// **'Reminder type'**
  String get reminderType;

  /// No description provided for @fixedTime.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get fixedTime;

  /// No description provided for @beforePrayer.
  ///
  /// In en, this message translates to:
  /// **'Before prayer'**
  String get beforePrayer;

  /// No description provided for @afterPrayer.
  ///
  /// In en, this message translates to:
  /// **'After prayer'**
  String get afterPrayer;

  /// No description provided for @prayerAnchor.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayerAnchor;

  /// No description provided for @offsetMinutes.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String offsetMinutes(int n);

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @prayerNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times not available. Reminder will activate once prayer times are set up.'**
  String get prayerNotAvailable;

  /// No description provided for @reminderPreviewTime.
  ///
  /// In en, this message translates to:
  /// **'~{time} today'**
  String reminderPreviewTime(String time);

  /// No description provided for @reminderNoLocationPreview.
  ///
  /// In en, this message translates to:
  /// **'Turn on location or set your location manually to preview accurate prayer-time reminders.'**
  String get reminderNoLocationPreview;

  /// No description provided for @mercyProgress.
  ///
  /// In en, this message translates to:
  /// **'Mercy-based progress'**
  String get mercyProgress;

  /// No description provided for @reportsMercyNote.
  ///
  /// In en, this message translates to:
  /// **'These reports are for personal consistency, not spiritual judgment.'**
  String get reportsMercyNote;

  /// No description provided for @consistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get consistency;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get thisWeek;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @activeDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get activeDays;

  /// No description provided for @bestStretch.
  ///
  /// In en, this message translates to:
  /// **'Best stretch'**
  String get bestStretch;

  /// No description provided for @comebackStreak.
  ///
  /// In en, this message translates to:
  /// **'Comeback streak'**
  String get comebackStreak;

  /// No description provided for @noReportTarget.
  ///
  /// In en, this message translates to:
  /// **'No active target yet'**
  String get noReportTarget;

  /// No description provided for @reportMetricValue.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total}'**
  String reportMetricValue(String completed, String total);

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String daysCount(int count);

  /// No description provided for @bestStretchValue.
  ///
  /// In en, this message translates to:
  /// **'Best stretch: {count} days'**
  String bestStretchValue(int count);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @failedToSavePrayer.
  ///
  /// In en, this message translates to:
  /// **'Failed to save prayer data'**
  String get failedToSavePrayer;

  /// No description provided for @dhikrCountSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The count was not saved. Earlier days can only be changed for 7 days.'**
  String get dhikrCountSaveFailed;

  /// No description provided for @typingMissionVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'Verification failed.'**
  String get typingMissionVerificationFailed;

  /// No description provided for @typingMissionRetryVerification.
  ///
  /// In en, this message translates to:
  /// **'Retry verification'**
  String get typingMissionRetryVerification;

  /// No description provided for @typingMissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Typing Mission'**
  String get typingMissionTitle;

  /// No description provided for @typingMissionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type the exact text below to dismiss the alarm:'**
  String get typingMissionPrompt;

  /// No description provided for @kazaManager.
  ///
  /// In en, this message translates to:
  /// **'Kaza Manager'**
  String get kazaManager;

  /// No description provided for @kazaManagerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track and make up your missed prayers step by step.'**
  String get kazaManagerSubtitle;

  /// No description provided for @kazaTotalPending.
  ///
  /// In en, this message translates to:
  /// **'Total pending'**
  String get kazaTotalPending;

  /// No description provided for @kazaPendingPrayers.
  ///
  /// In en, this message translates to:
  /// **'{count} prayers'**
  String kazaPendingPrayers(int count);

  /// No description provided for @kazaAllClear.
  ///
  /// In en, this message translates to:
  /// **'All clear'**
  String get kazaAllClear;

  /// No description provided for @kazaAllClearSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No pending kaza prayers recorded.'**
  String get kazaAllClearSubtitle;

  /// No description provided for @kazaTodayMakeup.
  ///
  /// In en, this message translates to:
  /// **'Today\'s makeup'**
  String get kazaTodayMakeup;

  /// No description provided for @kazaDateMakeup.
  ///
  /// In en, this message translates to:
  /// **'Kaza for this date'**
  String get kazaDateMakeup;

  /// No description provided for @kazaPendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get kazaPendingLabel;

  /// No description provided for @kazaCompletedLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed total'**
  String get kazaCompletedLabel;

  /// No description provided for @kazaTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get kazaTodayLabel;

  /// No description provided for @kazaDailyTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get kazaDailyTarget;

  /// No description provided for @kazaNoDailyTarget.
  ///
  /// In en, this message translates to:
  /// **'No target set'**
  String get kazaNoDailyTarget;

  /// No description provided for @kazaEditPending.
  ///
  /// In en, this message translates to:
  /// **'Edit pending count'**
  String get kazaEditPending;

  /// No description provided for @kazaEditTarget.
  ///
  /// In en, this message translates to:
  /// **'Edit daily target'**
  String get kazaEditTarget;

  /// No description provided for @kazaPendingCount.
  ///
  /// In en, this message translates to:
  /// **'Pending prayers owed'**
  String get kazaPendingCount;

  /// No description provided for @kazaDailyTargetHint.
  ///
  /// In en, this message translates to:
  /// **'How many kaza per day (optional)'**
  String get kazaDailyTargetHint;

  /// No description provided for @kazaEstimate.
  ///
  /// In en, this message translates to:
  /// **'Progress estimate'**
  String get kazaEstimate;

  /// No description provided for @kazaEstimateDays.
  ///
  /// In en, this message translates to:
  /// **'~{days} days at current target'**
  String kazaEstimateDays(int days);

  /// No description provided for @kazaEstimateNoTarget.
  ///
  /// In en, this message translates to:
  /// **'Set a daily target to see estimate'**
  String get kazaEstimateNoTarget;

  /// No description provided for @kazaEncouragement.
  ///
  /// In en, this message translates to:
  /// **'Every kaza prayer completed is a step toward peace. Take it one prayer at a time.'**
  String get kazaEncouragement;

  /// No description provided for @kazaCountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 or a positive number'**
  String get kazaCountInvalid;

  /// No description provided for @kazaTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive number or leave blank'**
  String get kazaTargetInvalid;

  /// No description provided for @kazaNoPrayersTitle.
  ///
  /// In en, this message translates to:
  /// **'No kaza prayers for this date'**
  String get kazaNoPrayersTitle;

  /// No description provided for @kazaNoPrayersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah. No missed prayers need makeup on this date.'**
  String get kazaNoPrayersSubtitle;

  /// No description provided for @kazaSelectedDay.
  ///
  /// In en, this message translates to:
  /// **'Selected day'**
  String get kazaSelectedDay;

  /// No description provided for @kazaLifetime.
  ///
  /// In en, this message translates to:
  /// **'Lifetime'**
  String get kazaLifetime;

  /// No description provided for @kazaRemaining.
  ///
  /// In en, this message translates to:
  /// **'Need to do'**
  String get kazaRemaining;

  /// No description provided for @kazaDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kazaDone;

  /// No description provided for @kazaMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark kaza done'**
  String get kazaMarkDone;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'All your scheduled notifications in one place.'**
  String get remindersSubtitle;

  /// No description provided for @noRemindersYet.
  ///
  /// In en, this message translates to:
  /// **'No reminders set'**
  String get noRemindersYet;

  /// No description provided for @noRemindersDescription.
  ///
  /// In en, this message translates to:
  /// **'Add reminders from any amal, dhikr, reading, or dua item.'**
  String get noRemindersDescription;

  /// No description provided for @routines.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get routines;

  /// No description provided for @routinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organize your amal, dhikr, reading, and reflection by time of day.'**
  String get routinesSubtitle;

  /// No description provided for @noRoutinesYet.
  ///
  /// In en, this message translates to:
  /// **'No items in any routine'**
  String get noRoutinesYet;

  /// No description provided for @noRoutinesDescription.
  ///
  /// In en, this message translates to:
  /// **'Open any amal, dhikr, reading, or reflection item and assign it to a routine slot.'**
  String get noRoutinesDescription;

  /// No description provided for @routineSlotLabel.
  ///
  /// In en, this message translates to:
  /// **'Routine slot'**
  String get routineSlotLabel;

  /// No description provided for @routineSlotNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get routineSlotNone;

  /// No description provided for @routineSlotAfterFajr.
  ///
  /// In en, this message translates to:
  /// **'After Fajr'**
  String get routineSlotAfterFajr;

  /// No description provided for @routineSlotMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get routineSlotMorning;

  /// No description provided for @routineSlotAfterAsr.
  ///
  /// In en, this message translates to:
  /// **'After Asr'**
  String get routineSlotAfterAsr;

  /// No description provided for @routineSlotAfterMaghrib.
  ///
  /// In en, this message translates to:
  /// **'After Maghrib'**
  String get routineSlotAfterMaghrib;

  /// No description provided for @routineSlotBeforeSleep.
  ///
  /// In en, this message translates to:
  /// **'Before Sleep'**
  String get routineSlotBeforeSleep;

  /// No description provided for @routineSlotFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get routineSlotFriday;

  /// No description provided for @routineSlotTahajjud.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud'**
  String get routineSlotTahajjud;

  /// No description provided for @routineSlotAfterJumuah.
  ///
  /// In en, this message translates to:
  /// **'After Jumu\'ah'**
  String get routineSlotAfterJumuah;

  /// No description provided for @routineSlotAfterDhuhr.
  ///
  /// In en, this message translates to:
  /// **'After Dhuhr'**
  String get routineSlotAfterDhuhr;

  /// No description provided for @assignToRoutine.
  ///
  /// In en, this message translates to:
  /// **'Assign to routine'**
  String get assignToRoutine;

  /// No description provided for @routineCurrentlyIn.
  ///
  /// In en, this message translates to:
  /// **'Currently in {slots}'**
  String routineCurrentlyIn(String slots);

  /// No description provided for @routineSlotAssigned.
  ///
  /// In en, this message translates to:
  /// **'Added to {slot}'**
  String routineSlotAssigned(String slot);

  /// No description provided for @routineSlotRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from routine'**
  String get routineSlotRemoved;

  /// No description provided for @removeFromRoutine.
  ///
  /// In en, this message translates to:
  /// **'Remove from routine'**
  String get removeFromRoutine;

  /// No description provided for @removeFromRoutineConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove this item from your routine?'**
  String get removeFromRoutineConfirm;

  /// No description provided for @noItemsInRoutineSlot.
  ///
  /// In en, this message translates to:
  /// **'No items in this slot yet'**
  String get noItemsInRoutineSlot;

  /// No description provided for @assignRoutineSlotHint.
  ///
  /// In en, this message translates to:
  /// **'Assign items from Amal, Dhikr, Reading, or Reflection'**
  String get assignRoutineSlotHint;

  /// No description provided for @todaysRoutine.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Routine'**
  String get todaysRoutine;

  /// No description provided for @routineFocusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Small consistent steps build the day.'**
  String get routineFocusSubtitle;

  /// No description provided for @routineCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} completed'**
  String routineCompletedCount(String completed, String total);

  /// No description provided for @routineSlotDoneCount.
  ///
  /// In en, this message translates to:
  /// **'{completed}/{total} done'**
  String routineSlotDoneCount(String completed, String total);

  /// No description provided for @routineTimeline.
  ///
  /// In en, this message translates to:
  /// **'Routine Timeline'**
  String get routineTimeline;

  /// No description provided for @routineItemPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get routineItemPending;

  /// No description provided for @routineItemDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get routineItemDone;

  /// No description provided for @routineSlotProgress.
  ///
  /// In en, this message translates to:
  /// **'{percent}% done'**
  String routineSlotProgress(String percent);

  /// No description provided for @routineProgress.
  ///
  /// In en, this message translates to:
  /// **'Routine progress'**
  String get routineProgress;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @routineActionUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get routineActionUpdate;

  /// No description provided for @routineActionLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get routineActionLog;

  /// No description provided for @routineActionCount.
  ///
  /// In en, this message translates to:
  /// **'+1'**
  String get routineActionCount;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsAppearanceDescription.
  ///
  /// In en, this message translates to:
  /// **'Customize your visual preference.'**
  String get settingsAppearanceDescription;

  /// No description provided for @settingsThemeLightTitle.
  ///
  /// In en, this message translates to:
  /// **'IAM Light'**
  String get settingsThemeLightTitle;

  /// No description provided for @settingsThemeLightDescription.
  ///
  /// In en, this message translates to:
  /// **'Clean, light design with warm accents.'**
  String get settingsThemeLightDescription;

  /// No description provided for @settingsThemeDarkTitle.
  ///
  /// In en, this message translates to:
  /// **'IAM Dark'**
  String get settingsThemeDarkTitle;

  /// No description provided for @settingsThemeDarkDescription.
  ///
  /// In en, this message translates to:
  /// **'Premium, distraction-free dark experience.'**
  String get settingsThemeDarkDescription;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageDescription.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred application language.'**
  String get settingsLanguageDescription;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageSystemDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow device settings.'**
  String get settingsLanguageSystemDescription;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageEnglishDescription.
  ///
  /// In en, this message translates to:
  /// **'Standard English layout.'**
  String get settingsLanguageEnglishDescription;

  /// No description provided for @settingsLanguageBangla.
  ///
  /// In en, this message translates to:
  /// **'Bangla'**
  String get settingsLanguageBangla;

  /// No description provided for @settingsLanguageBanglaDescription.
  ///
  /// In en, this message translates to:
  /// **'বাংলা ভাষায় ট্র্যাক করুন।'**
  String get settingsLanguageBanglaDescription;

  /// No description provided for @settingsPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer time settings'**
  String get settingsPrayerTitle;

  /// No description provided for @settingsPrayerDescription.
  ///
  /// In en, this message translates to:
  /// **'Manage your location and calculation parameters.'**
  String get settingsPrayerDescription;

  /// No description provided for @settingsPrayerManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get settingsPrayerManage;

  /// No description provided for @settingsPrayerLocationNotSet.
  ///
  /// In en, this message translates to:
  /// **'Location not set'**
  String get settingsPrayerLocationNotSet;

  /// No description provided for @hijriAdjustTitle.
  ///
  /// In en, this message translates to:
  /// **'Hijri date'**
  String get hijriAdjustTitle;

  /// No description provided for @hijriAdjustDescription.
  ///
  /// In en, this message translates to:
  /// **'Set automatically by your location\'s moon sighting. If it doesn\'t match the date announced where you live, move it by a day.'**
  String get hijriAdjustDescription;

  /// No description provided for @hijriAdjustAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic (by location)'**
  String get hijriAdjustAuto;

  /// No description provided for @hijriAdjustPlus1.
  ///
  /// In en, this message translates to:
  /// **'Moved 1 day forward'**
  String get hijriAdjustPlus1;

  /// No description provided for @hijriAdjustPlus2.
  ///
  /// In en, this message translates to:
  /// **'Moved 2 days forward'**
  String get hijriAdjustPlus2;

  /// No description provided for @hijriAdjustMinus1.
  ///
  /// In en, this message translates to:
  /// **'Moved 1 day back'**
  String get hijriAdjustMinus1;

  /// No description provided for @hijriAdjustMinus2.
  ///
  /// In en, this message translates to:
  /// **'Moved 2 days back'**
  String get hijriAdjustMinus2;

  /// No description provided for @hijriAdjustEarlierTooltip.
  ///
  /// In en, this message translates to:
  /// **'One day back'**
  String get hijriAdjustEarlierTooltip;

  /// No description provided for @hijriAdjustLaterTooltip.
  ///
  /// In en, this message translates to:
  /// **'One day forward'**
  String get hijriAdjustLaterTooltip;

  /// No description provided for @hijriAdjustReset.
  ///
  /// In en, this message translates to:
  /// **'Back to automatic'**
  String get hijriAdjustReset;

  /// No description provided for @settingsRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Settings'**
  String get settingsRemindersTitle;

  /// No description provided for @settingsDuroodIstighfarTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar reminders'**
  String get settingsDuroodIstighfarTitle;

  /// No description provided for @settingsRemindersDescription.
  ///
  /// In en, this message translates to:
  /// **'Manage prayer, amal, dhikr, dua, and custom reminders.'**
  String get settingsRemindersDescription;

  /// No description provided for @settingsRemindersManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage reminders'**
  String get settingsRemindersManageTitle;

  /// No description provided for @settingsPrivacyDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Data'**
  String get settingsPrivacyDataTitle;

  /// No description provided for @settingsPrivacyDataDescription.
  ///
  /// In en, this message translates to:
  /// **'Learn how your private information is handled.'**
  String get settingsPrivacyDataDescription;

  /// No description provided for @settingsLocalFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'Local-first data storage'**
  String get settingsLocalFirstTitle;

  /// No description provided for @settingsLocalFirstDescription.
  ///
  /// In en, this message translates to:
  /// **'Your personal tracking data and reflection logs stay on this device. Prayer time setup may use your location only for calculation and scheduling.'**
  String get settingsLocalFirstDescription;

  /// No description provided for @settingsDangerZoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Danger Zone'**
  String get settingsDangerZoneTitle;

  /// No description provided for @settingsResetOnboardingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Onboarding?'**
  String get settingsResetOnboardingConfirmTitle;

  /// No description provided for @settingsResetOnboardingConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will show the first-time setup flow again. Your existing logs and items will be preserved, but you will go through onboarding again.'**
  String get settingsResetOnboardingConfirmMessage;

  /// No description provided for @settingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// No description provided for @settingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsReset;

  /// No description provided for @timePicker_selectTime.
  ///
  /// In en, this message translates to:
  /// **'Select Time'**
  String get timePicker_selectTime;

  /// No description provided for @timePicker_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get timePicker_cancel;

  /// No description provided for @timePicker_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get timePicker_confirm;

  /// No description provided for @timePicker_analog.
  ///
  /// In en, this message translates to:
  /// **'Analog'**
  String get timePicker_analog;

  /// No description provided for @timePicker_digital.
  ///
  /// In en, this message translates to:
  /// **'Digital'**
  String get timePicker_digital;

  /// No description provided for @timePicker_analogTitle.
  ///
  /// In en, this message translates to:
  /// **'Analog Watch'**
  String get timePicker_analogTitle;

  /// No description provided for @timePicker_digitalTitle.
  ///
  /// In en, this message translates to:
  /// **'Digital Clock'**
  String get timePicker_digitalTitle;

  /// No description provided for @timePicker_analogDescription.
  ///
  /// In en, this message translates to:
  /// **'Classic circular watch-style time selector.'**
  String get timePicker_analogDescription;

  /// No description provided for @timePicker_digitalDescription.
  ///
  /// In en, this message translates to:
  /// **'Modern wheel-based digital time selector.'**
  String get timePicker_digitalDescription;

  /// No description provided for @timePicker_chooseStyle.
  ///
  /// In en, this message translates to:
  /// **'Time Selection Style'**
  String get timePicker_chooseStyle;

  /// No description provided for @timePicker_chooseStyleDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to select time across the app.'**
  String get timePicker_chooseStyleDescription;

  /// No description provided for @timePicker_preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get timePicker_preview;

  /// No description provided for @timePicker_demo.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get timePicker_demo;

  /// No description provided for @timePicker_selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get timePicker_selected;

  /// No description provided for @timePicker_select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get timePicker_select;

  /// No description provided for @timePicker_currentPreference.
  ///
  /// In en, this message translates to:
  /// **'Current preference'**
  String get timePicker_currentPreference;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @moreSections.
  ///
  /// In en, this message translates to:
  /// **'More sections'**
  String get moreSections;

  /// No description provided for @moreSectionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quickly jump to other parts of your tracker.'**
  String get moreSectionsSubtitle;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @statsLabel.
  ///
  /// In en, this message translates to:
  /// **'Stats & Progress'**
  String get statsLabel;

  /// No description provided for @statsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily, weekly, monthly and calendar insights'**
  String get statsSubtitle;

  /// No description provided for @statsModeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statsModeToday;

  /// No description provided for @statsModeWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statsModeWeek;

  /// No description provided for @statsModeMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statsModeMonth;

  /// No description provided for @statsModeCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get statsModeCalendar;

  /// No description provided for @statsCalendarProgress.
  ///
  /// In en, this message translates to:
  /// **'Calendar Progress'**
  String get statsCalendarProgress;

  /// No description provided for @statsCalendarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a day to reflect on it'**
  String get statsCalendarSubtitle;

  /// No description provided for @statsMonthlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'A calm monthly consistency view'**
  String get statsMonthlySubtitle;

  /// No description provided for @statsOverallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall Progress'**
  String get statsOverallProgress;

  /// No description provided for @statsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statsCompleted;

  /// No description provided for @statsPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get statsPartial;

  /// No description provided for @statsMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get statsMissed;

  /// No description provided for @statsNotMarked.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get statsNotMarked;

  /// No description provided for @statsLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get statsLogged;

  /// No description provided for @statsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get statsEmpty;

  /// No description provided for @statsPerfectDay.
  ///
  /// In en, this message translates to:
  /// **'Perfect day'**
  String get statsPerfectDay;

  /// No description provided for @statsProductiveDay.
  ///
  /// In en, this message translates to:
  /// **'Productive day'**
  String get statsProductiveDay;

  /// No description provided for @statsPartialDay.
  ///
  /// In en, this message translates to:
  /// **'Partial day'**
  String get statsPartialDay;

  /// No description provided for @statsLoggedDay.
  ///
  /// In en, this message translates to:
  /// **'Logged day'**
  String get statsLoggedDay;

  /// No description provided for @statsEmptyDay.
  ///
  /// In en, this message translates to:
  /// **'Empty day'**
  String get statsEmptyDay;

  /// No description provided for @statsNoRecordsForDay.
  ///
  /// In en, this message translates to:
  /// **'No records for this day'**
  String get statsNoRecordsForDay;

  /// No description provided for @statsCalendarGrowthHint.
  ///
  /// In en, this message translates to:
  /// **'Your calendar will grow as you track your daily amal'**
  String get statsCalendarGrowthHint;

  /// No description provided for @statsEmptyStateMessage.
  ///
  /// In en, this message translates to:
  /// **'Your progress will appear after you start tracking Prayer, Amal, Dhikr, Reading, or Reflection.'**
  String get statsEmptyStateMessage;

  /// No description provided for @statsHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track your prayer, amal, dhikr, reading and reflection journey · {date}'**
  String statsHeaderSubtitle(String date);

  /// No description provided for @statsHeroTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Amal Journey Today'**
  String get statsHeroTodayTitle;

  /// No description provided for @statsHeroWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'This Week\'s Consistency'**
  String get statsHeroWeekTitle;

  /// No description provided for @statsHeroMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Progress'**
  String get statsHeroMonthTitle;

  /// No description provided for @statsTargetsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {target} targets completed'**
  String statsTargetsCompleted(int completed, int target);

  /// No description provided for @statsActiveDaysOutOf.
  ///
  /// In en, this message translates to:
  /// **'{active} active days out of {total}'**
  String statsActiveDaysOutOf(int active, int total);

  /// No description provided for @statsActiveDaysThisMonth.
  ///
  /// In en, this message translates to:
  /// **'{active, plural, =1{1 active day this month} other{{active} active days this month}}'**
  String statsActiveDaysThisMonth(int active);

  /// No description provided for @statsProgressCompletedPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% completed. {message}'**
  String statsProgressCompletedPercent(int percent, String message);

  /// No description provided for @statsCurrentStreakDays.
  ///
  /// In en, this message translates to:
  /// **'Current streak: {count, plural, =1{1 day} other{{count} days}}. {message}'**
  String statsCurrentStreakDays(int count, String message);

  /// No description provided for @statsBestStreakDays.
  ///
  /// In en, this message translates to:
  /// **'Best streak: {count, plural, =1{1 day} other{{count} days}}. {message}'**
  String statsBestStreakDays(int count, String message);

  /// No description provided for @statsDaysCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String statsDaysCount(int count);

  /// No description provided for @statsStrongestSection.
  ///
  /// In en, this message translates to:
  /// **'Your strongest section {period} was {section}.'**
  String statsStrongestSection(String period, String section);

  /// No description provided for @statsProgressDays.
  ///
  /// In en, this message translates to:
  /// **'You made progress on {activeDays, plural, =1{1 day} other{{activeDays} days}} {period}.'**
  String statsProgressDays(int activeDays, String period);

  /// No description provided for @statsPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get statsPeriodToday;

  /// No description provided for @statsPeriodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'this week'**
  String get statsPeriodThisWeek;

  /// No description provided for @statsPeriodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'this month'**
  String get statsPeriodThisMonth;

  /// No description provided for @statsPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get statsPreviousDay;

  /// No description provided for @statsPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get statsPreviousWeek;

  /// No description provided for @statsPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get statsPreviousMonth;

  /// No description provided for @statsNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get statsNextDay;

  /// No description provided for @statsNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get statsNextWeek;

  /// No description provided for @statsNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get statsNextMonth;

  /// No description provided for @statsGentleDayLook.
  ///
  /// In en, this message translates to:
  /// **'A gentle look at this day'**
  String get statsGentleDayLook;

  /// No description provided for @statsWeeklyRhythm.
  ///
  /// In en, this message translates to:
  /// **'Your rhythm across the week'**
  String get statsWeeklyRhythm;

  /// No description provided for @statsEncouragementPerfect.
  ///
  /// In en, this message translates to:
  /// **'A full day of steady care. May it continue.'**
  String get statsEncouragementPerfect;

  /// No description provided for @statsEncouragementStrong.
  ///
  /// In en, this message translates to:
  /// **'A strong rhythm is forming. Keep it gentle.'**
  String get statsEncouragementStrong;

  /// No description provided for @statsEncouragementPartial.
  ///
  /// In en, this message translates to:
  /// **'Every marked step counts. Continue with ease.'**
  String get statsEncouragementPartial;

  /// No description provided for @statsEncouragementStartSmall.
  ///
  /// In en, this message translates to:
  /// **'Begin with one small amal. The day is still open.'**
  String get statsEncouragementStartSmall;

  /// No description provided for @statsStartSmallToday.
  ///
  /// In en, this message translates to:
  /// **'Start with one small amal today.'**
  String get statsStartSmallToday;

  /// No description provided for @statsOpenTarget.
  ///
  /// In en, this message translates to:
  /// **'Open target'**
  String get statsOpenTarget;

  /// No description provided for @statsTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get statsTarget;

  /// No description provided for @statsSelectedDayDetail.
  ///
  /// In en, this message translates to:
  /// **'Selected day detail'**
  String get statsSelectedDayDetail;

  /// No description provided for @statsPrivateReflectionHidden.
  ///
  /// In en, this message translates to:
  /// **'Private reflection notes are not shown here.'**
  String get statsPrivateReflectionHidden;

  /// No description provided for @statsNoKazaRecordForDay.
  ///
  /// In en, this message translates to:
  /// **'No kaza record for this day.'**
  String get statsNoKazaRecordForDay;

  /// No description provided for @statsNothingTargetedForDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing targeted for this day.'**
  String get statsNothingTargetedForDay;

  /// No description provided for @statsLoadingYourData.
  ///
  /// In en, this message translates to:
  /// **'Loading your data…'**
  String get statsLoadingYourData;

  /// No description provided for @statsSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get statsSomethingWentWrong;

  /// No description provided for @statsCompletedLowercase.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get statsCompletedLowercase;

  /// No description provided for @statsCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get statsCurrentStreak;

  /// No description provided for @statsBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best Streak'**
  String get statsBestStreak;

  /// No description provided for @statsCompletedOfTarget.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {target} completed'**
  String statsCompletedOfTarget(int completed, int target);

  /// No description provided for @statsSectionPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get statsSectionPrayer;

  /// No description provided for @statsSectionDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal'**
  String get statsSectionDailyAmal;

  /// No description provided for @statsSectionDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get statsSectionDhikr;

  /// No description provided for @statsSectionReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get statsSectionReading;

  /// No description provided for @statsSectionReflection.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get statsSectionReflection;

  /// No description provided for @statsSectionKaza.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get statsSectionKaza;

  /// No description provided for @statsSeparate.
  ///
  /// In en, this message translates to:
  /// **'Separate'**
  String get statsSeparate;

  /// No description provided for @statsDailyActivity.
  ///
  /// In en, this message translates to:
  /// **'Daily Activity'**
  String get statsDailyActivity;

  /// No description provided for @statsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get statsThisWeek;

  /// No description provided for @statsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get statsNone;

  /// No description provided for @statsFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get statsFull;

  /// No description provided for @statsFard.
  ///
  /// In en, this message translates to:
  /// **'Fard'**
  String get statsFard;

  /// No description provided for @statsPunctuality.
  ///
  /// In en, this message translates to:
  /// **'Punctuality'**
  String get statsPunctuality;

  /// No description provided for @statsJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get statsJamaat;

  /// No description provided for @statsSunnah.
  ///
  /// In en, this message translates to:
  /// **'Sunnah'**
  String get statsSunnah;

  /// No description provided for @statsBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get statsBefore;

  /// No description provided for @statsAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get statsAfter;

  /// No description provided for @statsWitr.
  ///
  /// In en, this message translates to:
  /// **'Witr'**
  String get statsWitr;

  /// No description provided for @statsStatusWithLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}: {status}'**
  String statsStatusWithLabel(String label, String status);

  /// No description provided for @statsPrivateReflection.
  ///
  /// In en, this message translates to:
  /// **'Private reflection'**
  String get statsPrivateReflection;

  /// No description provided for @statsReflectionCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Reflection check-in'**
  String get statsReflectionCheckIn;

  /// No description provided for @statsIntensityOutOfFive.
  ///
  /// In en, this message translates to:
  /// **'Intensity: {intensity}/5'**
  String statsIntensityOutOfFive(int intensity);

  /// No description provided for @statsResistanceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 resistance} other{{count} resistances}}'**
  String statsResistanceCount(int count);

  /// No description provided for @statsDetailsArePrivate.
  ///
  /// In en, this message translates to:
  /// **'Details are private'**
  String get statsDetailsArePrivate;

  /// No description provided for @statsSessionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String statsSessionsCount(int count);

  /// No description provided for @statsPagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String statsPagesCount(int count);

  /// No description provided for @statsMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String statsMinutesShort(int count);

  /// No description provided for @statsGunahKaza.
  ///
  /// In en, this message translates to:
  /// **'Gunah / Kaza'**
  String get statsGunahKaza;

  /// No description provided for @statsPrayersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 prayer} other{{count} prayers}}'**
  String statsPrayersCount(int count);

  /// No description provided for @statsTimesUnit.
  ///
  /// In en, this message translates to:
  /// **'times'**
  String get statsTimesUnit;

  /// No description provided for @statsOvercome.
  ///
  /// In en, this message translates to:
  /// **'Overcome'**
  String get statsOvercome;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Assalamu Alaikum'**
  String get homeGreeting;

  /// No description provided for @homeArabicGreeting.
  ///
  /// In en, this message translates to:
  /// **'السَّلَامُ عَلَيْكُمْ'**
  String get homeArabicGreeting;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get homeGreetingEvening;

  /// No description provided for @homeGreetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good Night'**
  String get homeGreetingNight;

  /// No description provided for @homeSubtitleMorning.
  ///
  /// In en, this message translates to:
  /// **'Let today begin with sincerity.'**
  String get homeSubtitleMorning;

  /// No description provided for @homeSubtitleAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Keep the momentum going.'**
  String get homeSubtitleAfternoon;

  /// No description provided for @homeSubtitleEvening.
  ///
  /// In en, this message translates to:
  /// **'Reflect and be grateful.'**
  String get homeSubtitleEvening;

  /// No description provided for @homeSubtitleNight.
  ///
  /// In en, this message translates to:
  /// **'End your day with remembrance.'**
  String get homeSubtitleNight;

  /// No description provided for @homeTodayJourneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Journey'**
  String get homeTodayJourneyTitle;

  /// No description provided for @homeTodayProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Progress'**
  String get homeTodayProgressTitle;

  /// No description provided for @homeProgressOverallPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% overall'**
  String homeProgressOverallPercent(int percent);

  /// No description provided for @homeProgressStepsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 step completed today} other{{count} steps completed today}}'**
  String homeProgressStepsCompleted(int count);

  /// No description provided for @homePrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get homePrayerTitle;

  /// No description provided for @homeDailyAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal'**
  String get homeDailyAmalTitle;

  /// No description provided for @homeDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get homeDhikrTitle;

  /// No description provided for @homeReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get homeReadingTitle;

  /// No description provided for @homeReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get homeReflectionTitle;

  /// No description provided for @homeDuaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get homeDuaTitle;

  /// No description provided for @homeKazaTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get homeKazaTitle;

  /// No description provided for @homeQuickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Access'**
  String get homeQuickActionsTitle;

  /// No description provided for @homeContinueTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue Today'**
  String get homeContinueTodayTitle;

  /// No description provided for @homeContinueCompletePrayer.
  ///
  /// In en, this message translates to:
  /// **'Complete {prayerName} prayer'**
  String homeContinueCompletePrayer(String prayerName);

  /// No description provided for @homeContinueCompleteItem.
  ///
  /// In en, this message translates to:
  /// **'Complete {itemTitle}'**
  String homeContinueCompleteItem(String itemTitle);

  /// No description provided for @homeContinueItem.
  ///
  /// In en, this message translates to:
  /// **'Continue {itemTitle}'**
  String homeContinueItem(String itemTitle);

  /// No description provided for @homeContinuePrayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You still have time. Make it count.'**
  String get homeContinuePrayerSubtitle;

  /// No description provided for @homeContinueAmalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep building your daily habits.'**
  String get homeContinueAmalSubtitle;

  /// No description provided for @homeContinueDhikrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reconnect with mindful remembrance.'**
  String get homeContinueDhikrSubtitle;

  /// No description provided for @homeContinueDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'You are doing well today'**
  String get homeContinueDoneTitle;

  /// No description provided for @homeContinueDoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your rhythm gentle.'**
  String get homeContinueDoneSubtitle;

  /// No description provided for @homeSmartGuidanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Next best action'**
  String get homeSmartGuidanceTitle;

  /// No description provided for @homeSmartGuidanceDescription.
  ///
  /// In en, this message translates to:
  /// **'One timely next step, chosen from your prayer window and today’s activity.'**
  String get homeSmartGuidanceDescription;

  /// No description provided for @homeSmartWhyThisSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get homeSmartWhyThisSuggestion;

  /// No description provided for @homeSmartUpdatesToday.
  ///
  /// In en, this message translates to:
  /// **'Updates today'**
  String get homeSmartUpdatesToday;

  /// No description provided for @homeSmartCompletePrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your {prayerName} prayer'**
  String homeSmartCompletePrayerTitle(String prayerName);

  /// No description provided for @homeSmartCompletePrayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This prayer window is active. Record it when you are ready.'**
  String get homeSmartCompletePrayerSubtitle;

  /// No description provided for @homeSmartCompletePrayerReason.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} is the most timely action for your day right now.'**
  String homeSmartCompletePrayerReason(String prayerName);

  /// No description provided for @homeSmartMissedPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} needs a gentle recovery plan'**
  String homeSmartMissedPrayerTitle(String prayerName);

  /// No description provided for @homeSmartMissedPrayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add the missed prayer to your kaza plan and continue without guilt.'**
  String get homeSmartMissedPrayerSubtitle;

  /// No description provided for @homeSmartMissedPrayerReason.
  ///
  /// In en, this message translates to:
  /// **'A missed prayer is waiting for one clear, practical next step.'**
  String get homeSmartMissedPrayerReason;

  /// No description provided for @homeSmartMissedJumuahTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your missed Jumu\'ah'**
  String get homeSmartMissedJumuahTitle;

  /// No description provided for @homeSmartMissedJumuahSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer Tracker to review the appropriate Dhuhr follow-up.'**
  String get homeSmartMissedJumuahSubtitle;

  /// No description provided for @homeSmartMissedJumuahReason.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah needs a clear follow-up in your prayer record rather than the regular kaza list.'**
  String get homeSmartMissedJumuahReason;

  /// No description provided for @homeSmartUpcomingPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} is coming in {countdown}'**
  String homeSmartUpcomingPrayerTitle(String prayerName, String countdown);

  /// No description provided for @homeSmartUpcomingPrayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A calm reminder to prepare before the prayer window begins.'**
  String get homeSmartUpcomingPrayerSubtitle;

  /// No description provided for @homeSmartUpcomingPrayerReason.
  ///
  /// In en, this message translates to:
  /// **'Your next prayer begins within the hour, so a little preparation may help.'**
  String get homeSmartUpcomingPrayerReason;

  /// No description provided for @homeSmartContinueDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue {itemTitle}?'**
  String homeSmartContinueDhikrTitle(String itemTitle);

  /// No description provided for @homeSmartContinueDhikrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have already started. A short return can keep your remembrance rhythm.'**
  String get homeSmartContinueDhikrSubtitle;

  /// No description provided for @homeSmartContinueDhikrReason.
  ///
  /// In en, this message translates to:
  /// **'An in-progress dhikr is often easier to complete with one focused return.'**
  String get homeSmartContinueDhikrReason;

  /// No description provided for @homeSmartContinueAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue {itemTitle}'**
  String homeSmartContinueAmalTitle(String itemTitle);

  /// No description provided for @homeSmartStartAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Begin {itemTitle}'**
  String homeSmartStartAmalTitle(String itemTitle);

  /// No description provided for @homeSmartAmalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A small daily deed can gently move your day forward.'**
  String get homeSmartAmalSubtitle;

  /// No description provided for @homeSmartAmalReason.
  ///
  /// In en, this message translates to:
  /// **'This is an available daily amal you can complete in a focused moment.'**
  String get homeSmartAmalReason;

  /// No description provided for @homeSmartStartDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Begin {itemTitle}'**
  String homeSmartStartDhikrTitle(String itemTitle);

  /// No description provided for @homeSmartStartDhikrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start with a short moment of mindful remembrance.'**
  String get homeSmartStartDhikrSubtitle;

  /// No description provided for @homeSmartStartDhikrReason.
  ///
  /// In en, this message translates to:
  /// **'A configured dhikr target is ready whenever you have a quiet moment.'**
  String get homeSmartStartDhikrReason;

  /// No description provided for @homeSmartDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your tracked priorities are complete'**
  String get homeSmartDoneTitle;

  /// No description provided for @homeSmartDoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Take a quiet moment for gratitude, reflection, or rest.'**
  String get homeSmartDoneSubtitle;

  /// No description provided for @homeSmartDoneReason.
  ///
  /// In en, this message translates to:
  /// **'There is no urgent tracked action waiting for you right now.'**
  String get homeSmartDoneReason;

  /// No description provided for @homeSmartReviewTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Review today\'s tracker'**
  String get homeSmartReviewTodayTitle;

  /// No description provided for @homeSmartReviewTodaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'A tracked item still needs attention, but there is no time-sensitive suggestion right now.'**
  String get homeSmartReviewTodaySubtitle;

  /// No description provided for @homeSmartReviewTodayReason.
  ///
  /// In en, this message translates to:
  /// **'A quick review will help you choose the next step that fits your day.'**
  String get homeSmartReviewTodayReason;

  /// No description provided for @homeSmartSetPrayerTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your local prayer times'**
  String get homeSmartSetPrayerTimesTitle;

  /// No description provided for @homeSmartSetPrayerTimesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your location to receive timely prayer-focused guidance.'**
  String get homeSmartSetPrayerTimesSubtitle;

  /// No description provided for @homeSmartSetPrayerTimesReason.
  ///
  /// In en, this message translates to:
  /// **'Prayer times help this section choose a more useful next step for your day.'**
  String get homeSmartSetPrayerTimesReason;

  /// No description provided for @homeSmartLoadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing your next step'**
  String get homeSmartLoadingTitle;

  /// No description provided for @homeSmartLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Checking today’s prayer, amal, and dhikr progress.'**
  String get homeSmartLoadingSubtitle;

  /// No description provided for @homeSmartLoadingReason.
  ///
  /// In en, this message translates to:
  /// **'This section waits for today\'s records so it does not recommend the wrong action.'**
  String get homeSmartLoadingReason;

  /// No description provided for @homeSmartErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t prepare your next step'**
  String get homeSmartErrorTitle;

  /// No description provided for @homeSmartErrorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open the tracker sections to review today’s progress.'**
  String get homeSmartErrorSubtitle;

  /// No description provided for @homeSmartUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Guidance will return shortly'**
  String get homeSmartUnavailableTitle;

  /// No description provided for @homeSmartUnavailableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your trackers could not be read right now. Your saved data is still on this device.'**
  String get homeSmartUnavailableSubtitle;

  /// No description provided for @homeSmartUnavailableReason.
  ///
  /// In en, this message translates to:
  /// **'The section pauses recommendations when today\'s records are temporarily unavailable.'**
  String get homeSmartUnavailableReason;

  /// No description provided for @homeSmartOpenPrayerAction.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer'**
  String get homeSmartOpenPrayerAction;

  /// No description provided for @homeSmartOpenKazaAction.
  ///
  /// In en, this message translates to:
  /// **'Open kaza plan'**
  String get homeSmartOpenKazaAction;

  /// No description provided for @homeSmartSetPrayerTimesAction.
  ///
  /// In en, this message translates to:
  /// **'Set prayer times'**
  String get homeSmartSetPrayerTimesAction;

  /// No description provided for @homeSmartUpdatingAction.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get homeSmartUpdatingAction;

  /// No description provided for @homeSmartUnavailableAction.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get homeSmartUnavailableAction;

  /// No description provided for @homeSmartPrepareAction.
  ///
  /// In en, this message translates to:
  /// **'Prepare'**
  String get homeSmartPrepareAction;

  /// No description provided for @homeSmartContinueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get homeSmartContinueAction;

  /// No description provided for @homeSmartStartAction.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get homeSmartStartAction;

  /// No description provided for @homeSmartReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review tracker'**
  String get homeSmartReviewAction;

  /// No description provided for @homeSmartViewProgressAction.
  ///
  /// In en, this message translates to:
  /// **'View progress'**
  String get homeSmartViewProgressAction;

  /// No description provided for @homeOpenPrayer.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer Tracker'**
  String get homeOpenPrayer;

  /// No description provided for @homeOpenDailyAmal.
  ///
  /// In en, this message translates to:
  /// **'Open Daily Amal'**
  String get homeOpenDailyAmal;

  /// No description provided for @homeOpenDhikr.
  ///
  /// In en, this message translates to:
  /// **'Open Dhikr'**
  String get homeOpenDhikr;

  /// No description provided for @homeSetLocation.
  ///
  /// In en, this message translates to:
  /// **'Set location'**
  String get homeSetLocation;

  /// No description provided for @homePrayerTimesNotConfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are not set up yet'**
  String get homePrayerTimesNotConfiguredTitle;

  /// No description provided for @homePrayerTimesNotConfiguredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your location to see accurate local prayer times.'**
  String get homePrayerTimesNotConfiguredSubtitle;

  /// No description provided for @homeAddFirstAmal.
  ///
  /// In en, this message translates to:
  /// **'Add Daily Amal'**
  String get homeAddFirstAmal;

  /// No description provided for @homeAddFirstDhikr.
  ///
  /// In en, this message translates to:
  /// **'Add Dhikr'**
  String get homeAddFirstDhikr;

  /// No description provided for @homeStatsShortcut.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get homeStatsShortcut;

  /// No description provided for @homeCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get homeCurrentStreak;

  /// No description provided for @homeBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get homeBestStreak;

  /// No description provided for @homeCompletedTargets.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get homeCompletedTargets;

  /// No description provided for @homePendingItems.
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get homePendingItems;

  /// No description provided for @homeNextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next Prayer'**
  String get homeNextPrayer;

  /// No description provided for @homeStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in'**
  String get homeStartsIn;

  /// No description provided for @homeNoDataYet.
  ///
  /// In en, this message translates to:
  /// **'Set up your daily amal to begin.'**
  String get homeNoDataYet;

  /// No description provided for @homeSmallStepMessage.
  ///
  /// In en, this message translates to:
  /// **'A gentle step forward is still progress.'**
  String get homeSmallStepMessage;

  /// No description provided for @homeAllPrayersCompleted.
  ///
  /// In en, this message translates to:
  /// **'All prayers completed today. May Allah accept them.'**
  String get homeAllPrayersCompleted;

  /// No description provided for @homeAllPrayersListedToday.
  ///
  /// In en, this message translates to:
  /// **'All prayers for today are listed.'**
  String get homeAllPrayersListedToday;

  /// No description provided for @homeDateLabelBangla.
  ///
  /// In en, this message translates to:
  /// **'Bangla'**
  String get homeDateLabelBangla;

  /// No description provided for @homeDateLabelEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get homeDateLabelEnglish;

  /// No description provided for @homeDateLabelHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get homeDateLabelHijri;

  /// No description provided for @homeJumuahBadge.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah Mubarak'**
  String get homeJumuahBadge;

  /// No description provided for @homeProgressLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get homeProgressLoading;

  /// No description provided for @homeProgressError.
  ///
  /// In en, this message translates to:
  /// **'Progress could not be loaded.'**
  String get homeProgressError;

  /// No description provided for @homePrayerTimesFetchingToday.
  ///
  /// In en, this message translates to:
  /// **'Fetching today’s prayer times…'**
  String get homePrayerTimesFetchingToday;

  /// No description provided for @homePrayerTimesUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load prayer times right now.'**
  String get homePrayerTimesUnableToLoad;

  /// No description provided for @homePrayerTimesCheckConnectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Check your prayer location and settings.'**
  String get homePrayerTimesCheckConnectionSettings;

  /// No description provided for @homePrayerTimesRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get homePrayerTimesRetry;

  /// No description provided for @homePrayerSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Prayer settings'**
  String get homePrayerSettingsButton;

  /// No description provided for @homeTodaysPrayers.
  ///
  /// In en, this message translates to:
  /// **'Today’s prayers'**
  String get homeTodaysPrayers;

  /// No description provided for @homeProgressNoTargets.
  ///
  /// In en, this message translates to:
  /// **'Set up Prayer, Amal, or Dhikr to see your daily progress.'**
  String get homeProgressNoTargets;

  /// No description provided for @homeProgressFromYesterday.
  ///
  /// In en, this message translates to:
  /// **'from yesterday'**
  String get homeProgressFromYesterday;

  /// No description provided for @homePriorityTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Priority Today'**
  String get homePriorityTodayTitle;

  /// No description provided for @homeOtherSectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Other Sections'**
  String get homeOtherSectionsTitle;

  /// No description provided for @homeReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get homeReportsTitle;

  /// No description provided for @homeRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get homeRemindersTitle;

  /// No description provided for @homeStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String homeStreakDays(int count);

  /// No description provided for @homeAllDhikrCompleted.
  ///
  /// In en, this message translates to:
  /// **'All dhikr completed for today. Alhamdulillah!'**
  String get homeAllDhikrCompleted;

  /// No description provided for @homeDhikrTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'target'**
  String get homeDhikrTargetLabel;

  /// No description provided for @homeDhikrEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start your first dhikr target to build a consistent remembrance habit.'**
  String get homeDhikrEmptySubtitle;

  /// No description provided for @homeNoDhikrConfigured.
  ///
  /// In en, this message translates to:
  /// **'No dhikr configured yet.'**
  String get homeNoDhikrConfigured;

  /// No description provided for @homeAmalEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first amal item to begin tracking your daily deeds.'**
  String get homeAmalEmptySubtitle;

  /// No description provided for @homeNoAmalConfigured.
  ///
  /// In en, this message translates to:
  /// **'No daily amal configured yet.'**
  String get homeNoAmalConfigured;

  /// No description provided for @homeAmalPartialLabel.
  ///
  /// In en, this message translates to:
  /// **'partial'**
  String get homeAmalPartialLabel;

  /// No description provided for @homeMorePendingCount.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more pending'**
  String homeMorePendingCount(int count);

  /// No description provided for @homeMoreItemsCount.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more'**
  String homeMoreItemsCount(int count);

  /// No description provided for @homeTapToView.
  ///
  /// In en, this message translates to:
  /// **'Tap to view'**
  String get homeTapToView;

  /// No description provided for @homeTapToReflect.
  ///
  /// In en, this message translates to:
  /// **'Tap to reflect'**
  String get homeTapToReflect;

  /// No description provided for @homeAllClearLabel.
  ///
  /// In en, this message translates to:
  /// **'All clear'**
  String get homeAllClearLabel;

  /// No description provided for @homeViewProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'View progress'**
  String get homeViewProgressLabel;

  /// No description provided for @homeReadingGroupsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} group} other{{count} groups}}'**
  String homeReadingGroupsCount(int count);

  /// No description provided for @homeDuaCategoriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} category} other{{count} categories}}'**
  String homeDuaCategoriesCount(int count);

  /// No description provided for @homeReflectionEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} entry} other{{count} entries}}'**
  String homeReflectionEntriesCount(int count);

  /// No description provided for @homeReflectionGroupsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} group} other{{count} groups}}'**
  String homeReflectionGroupsCount(int count);

  /// No description provided for @homeTargetsProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total}'**
  String homeTargetsProgressCount(int completed, int total);

  /// No description provided for @homeCountdownStartingNow.
  ///
  /// In en, this message translates to:
  /// **'Starting now'**
  String get homeCountdownStartingNow;

  /// No description provided for @homeCountdownHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'in {hours}h {minutes}m'**
  String homeCountdownHoursMinutes(int hours, int minutes);

  /// No description provided for @homeCountdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'in {minutes}m'**
  String homeCountdownMinutes(int minutes);

  /// No description provided for @homeCountdownCompactHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String homeCountdownCompactHoursMinutes(int hours, int minutes);

  /// No description provided for @homeCountdownCompactMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String homeCountdownCompactMinutes(int minutes);

  /// No description provided for @newReminder.
  ///
  /// In en, this message translates to:
  /// **'New Reminder'**
  String get newReminder;

  /// No description provided for @notificationsReady.
  ///
  /// In en, this message translates to:
  /// **'Notifications are ready'**
  String get notificationsReady;

  /// No description provided for @notificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked'**
  String get notificationsBlocked;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get enableNotifications;

  /// No description provided for @activeReminders.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeReminders;

  /// No description provided for @scheduledToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get scheduledToday;

  /// No description provided for @prayerLinked.
  ///
  /// In en, this message translates to:
  /// **'Prayer Linked'**
  String get prayerLinked;

  /// No description provided for @nextReminder.
  ///
  /// In en, this message translates to:
  /// **'Next Reminder'**
  String get nextReminder;

  /// No description provided for @noNextReminder.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminder'**
  String get noNextReminder;

  /// No description provided for @createFirstReminder.
  ///
  /// In en, this message translates to:
  /// **'Create first reminder'**
  String get createFirstReminder;

  /// No description provided for @allFilter.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allFilter;

  /// No description provided for @trackerFilter.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get trackerFilter;

  /// No description provided for @prayerFilter.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayerFilter;

  /// No description provided for @duaFilter.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get duaFilter;

  /// No description provided for @todayFilter.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayFilter;

  /// No description provided for @morningAmal.
  ///
  /// In en, this message translates to:
  /// **'Morning Amal'**
  String get morningAmal;

  /// No description provided for @quranReading.
  ///
  /// In en, this message translates to:
  /// **'Quran Reading'**
  String get quranReading;

  /// No description provided for @duaAfterMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Dua after Maghrib'**
  String get duaAfterMaghrib;

  /// No description provided for @chooseReminderTarget.
  ///
  /// In en, this message translates to:
  /// **'Choose Target'**
  String get chooseReminderTarget;

  /// No description provided for @searchTrackerOrDua.
  ///
  /// In en, this message translates to:
  /// **'Search items...'**
  String get searchTrackerOrDua;

  /// No description provided for @noItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No items found'**
  String get noItemsFound;

  /// No description provided for @step1TargetType.
  ///
  /// In en, this message translates to:
  /// **'Select Category'**
  String get step1TargetType;

  /// No description provided for @step2SelectTarget.
  ///
  /// In en, this message translates to:
  /// **'Select Item'**
  String get step2SelectTarget;

  /// No description provided for @typePrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get typePrayer;

  /// No description provided for @typeTracker.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get typeTracker;

  /// No description provided for @typeDua.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get typeDua;

  /// No description provided for @prayerTimeWarning.
  ///
  /// In en, this message translates to:
  /// **'Prayer-time reminders need prayer time settings.'**
  String get prayerTimeWarning;

  /// No description provided for @prayerRelativeReminderLocationWarning.
  ///
  /// In en, this message translates to:
  /// **'Prayer-relative reminders need prayer location settings before they can be scheduled.'**
  String get prayerRelativeReminderLocationWarning;

  /// No description provided for @prayerSettings.
  ///
  /// In en, this message translates to:
  /// **'Prayer Settings'**
  String get prayerSettings;

  /// No description provided for @deleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete Reminder'**
  String get deleteReminder;

  /// No description provided for @deleteReminderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this reminder?'**
  String get deleteReminderConfirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @errorLoadingReminders.
  ///
  /// In en, this message translates to:
  /// **'Could not load reminders. Please try again.'**
  String get errorLoadingReminders;

  /// No description provided for @customFilter.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customFilter;

  /// No description provided for @personal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personal;

  /// No description provided for @worship.
  ///
  /// In en, this message translates to:
  /// **'Worship'**
  String get worship;

  /// No description provided for @study.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get study;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @finance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get finance;

  /// No description provided for @health.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get health;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @customReminder.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminder'**
  String get customReminder;

  /// No description provided for @createCustomReminder.
  ///
  /// In en, this message translates to:
  /// **'Create Custom Reminder'**
  String get createCustomReminder;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Title'**
  String get reminderTitle;

  /// No description provided for @reminderNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (Optional)'**
  String get reminderNoteOptional;

  /// No description provided for @reminderCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get reminderCategory;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New Category'**
  String get newCategory;

  /// No description provided for @noCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No categories yet'**
  String get noCategoriesYet;

  /// No description provided for @continueToSchedule.
  ///
  /// In en, this message translates to:
  /// **'Continue to Schedule'**
  String get continueToSchedule;

  /// No description provided for @chooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Please select a category'**
  String get chooseCategory;

  /// No description provided for @quickPresets.
  ///
  /// In en, this message translates to:
  /// **'Quick Presets'**
  String get quickPresets;

  /// No description provided for @morePresets.
  ///
  /// In en, this message translates to:
  /// **'More Presets'**
  String get morePresets;

  /// No description provided for @createManually.
  ///
  /// In en, this message translates to:
  /// **'Create Manually'**
  String get createManually;

  /// No description provided for @presetReminder.
  ///
  /// In en, this message translates to:
  /// **'Preset Reminder'**
  String get presetReminder;

  /// No description provided for @presetReminderPreview.
  ///
  /// In en, this message translates to:
  /// **'Preset Preview'**
  String get presetReminderPreview;

  /// No description provided for @editSchedule.
  ///
  /// In en, this message translates to:
  /// **'Edit Schedule'**
  String get editSchedule;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save Reminder'**
  String get saveReminder;

  /// No description provided for @reminderSavedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved successfully'**
  String get reminderSavedSuccess;

  /// No description provided for @tahajjudReminder.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud Reminder'**
  String get tahajjudReminder;

  /// No description provided for @tahajjudReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Night prayer reminder'**
  String get tahajjudReminderSubtitle;

  /// No description provided for @tahajjudReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Wake gently, make wudu, and pray Tahajjud.'**
  String get tahajjudReminderNote;

  /// No description provided for @chashtDuhaReminder.
  ///
  /// In en, this message translates to:
  /// **'Chasht / Duha'**
  String get chashtDuhaReminder;

  /// No description provided for @chashtDuhaReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mid-morning prayer reminder'**
  String get chashtDuhaReminderSubtitle;

  /// No description provided for @chashtDuhaReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Pray Chasht/Duha after sunrise when the sun has risen.'**
  String get chashtDuhaReminderNote;

  /// No description provided for @suhurReminder.
  ///
  /// In en, this message translates to:
  /// **'Suhur Reminder'**
  String get suhurReminder;

  /// No description provided for @suhurReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-dawn meal reminder'**
  String get suhurReminderSubtitle;

  /// No description provided for @suhurReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Prepare for suhur before Fajr.'**
  String get suhurReminderNote;

  /// No description provided for @morningAzkarReminder.
  ///
  /// In en, this message translates to:
  /// **'Morning Azkar'**
  String get morningAzkarReminder;

  /// No description provided for @morningAzkarReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Post-Fajr daily morning remembrance'**
  String get morningAzkarReminderSubtitle;

  /// No description provided for @morningAzkarReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Recite morning adhkar after Fajr.'**
  String get morningAzkarReminderNote;

  /// No description provided for @eveningAzkarReminder.
  ///
  /// In en, this message translates to:
  /// **'Evening Azkar'**
  String get eveningAzkarReminder;

  /// No description provided for @eveningAzkarReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Post-Asr remembrance'**
  String get eveningAzkarReminderSubtitle;

  /// No description provided for @eveningAzkarReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Recite evening adhkar after Asr.'**
  String get eveningAzkarReminderNote;

  /// No description provided for @fridaySurahKahfReminder.
  ///
  /// In en, this message translates to:
  /// **'Friday Surah Al-Kahf'**
  String get fridaySurahKahfReminder;

  /// No description provided for @fridaySurahKahfReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Friday recitation'**
  String get fridaySurahKahfReminderSubtitle;

  /// No description provided for @fridaySurahKahfReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Read Surah Al-Kahf on Friday.'**
  String get fridaySurahKahfReminderNote;

  /// No description provided for @dailyQuranReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily Quran Reading'**
  String get dailyQuranReminder;

  /// No description provided for @dailyQuranReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read a portion of Quran daily'**
  String get dailyQuranReminderSubtitle;

  /// No description provided for @dailyQuranReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Read a portion of the Quran today.'**
  String get dailyQuranReminderNote;

  /// No description provided for @istighfarReminder.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get istighfarReminder;

  /// No description provided for @istighfarReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Seek daily forgiveness'**
  String get istighfarReminderSubtitle;

  /// No description provided for @istighfarReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to say Astaghfirullah.'**
  String get istighfarReminderNote;

  /// No description provided for @salawatReminder.
  ///
  /// In en, this message translates to:
  /// **'Salawat'**
  String get salawatReminder;

  /// No description provided for @salawatReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send blessings upon the Prophet ﷺ'**
  String get salawatReminderSubtitle;

  /// No description provided for @salawatReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Send salawat upon the Prophet ﷺ.'**
  String get salawatReminderNote;

  /// No description provided for @sadaqahReminder.
  ///
  /// In en, this message translates to:
  /// **'Sadaqah'**
  String get sadaqahReminder;

  /// No description provided for @sadaqahReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly charity reminder'**
  String get sadaqahReminderSubtitle;

  /// No description provided for @sadaqahReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Give charity, even if small.'**
  String get sadaqahReminderNote;

  /// No description provided for @nightAndEarlyMorning.
  ///
  /// In en, this message translates to:
  /// **'Night & Early Morning'**
  String get nightAndEarlyMorning;

  /// No description provided for @prayerAdjacent.
  ///
  /// In en, this message translates to:
  /// **'Prayer-adjacent'**
  String get prayerAdjacent;

  /// No description provided for @quranAndDhikr.
  ///
  /// In en, this message translates to:
  /// **'Quran & Dhikr'**
  String get quranAndDhikr;

  /// No description provided for @goodDeeds.
  ///
  /// In en, this message translates to:
  /// **'Good Deeds'**
  String get goodDeeds;

  /// No description provided for @suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestions;

  /// No description provided for @allReminders.
  ///
  /// In en, this message translates to:
  /// **'All Reminders'**
  String get allReminders;

  /// No description provided for @customAndPersonal.
  ///
  /// In en, this message translates to:
  /// **'Custom & Personal'**
  String get customAndPersonal;

  /// No description provided for @otherReminders.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get otherReminders;

  /// No description provided for @noorReminderHub.
  ///
  /// In en, this message translates to:
  /// **'Your gentle nudges for today'**
  String get noorReminderHub;

  /// No description provided for @remindersActiveToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder active today} other{{count} reminders active today}}'**
  String remindersActiveToday(int count);

  /// No description provided for @prayerWindowTahajjudBest.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud (Best Time)'**
  String get prayerWindowTahajjudBest;

  /// No description provided for @prayerWindowTahajjudNight.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud'**
  String get prayerWindowTahajjudNight;

  /// No description provided for @prayerWindowForbiddenSunrise.
  ///
  /// In en, this message translates to:
  /// **'Forbidden Sunrise'**
  String get prayerWindowForbiddenSunrise;

  /// No description provided for @prayerWindowIshraq.
  ///
  /// In en, this message translates to:
  /// **'Ishraq / Nafl'**
  String get prayerWindowIshraq;

  /// No description provided for @prayerWindowChasht.
  ///
  /// In en, this message translates to:
  /// **'Chasht / Duha'**
  String get prayerWindowChasht;

  /// No description provided for @prayerWindowForbiddenZawal.
  ///
  /// In en, this message translates to:
  /// **'Forbidden Zawal'**
  String get prayerWindowForbiddenZawal;

  /// No description provided for @prayerWindowForbiddenSunset.
  ///
  /// In en, this message translates to:
  /// **'Forbidden Sunset'**
  String get prayerWindowForbiddenSunset;

  /// No description provided for @prayerForbiddenSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerForbiddenSunrise;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @sunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get sunset;

  /// No description provided for @prayerForbiddenZawal.
  ///
  /// In en, this message translates to:
  /// **'Zawal'**
  String get prayerForbiddenZawal;

  /// No description provided for @awal.
  ///
  /// In en, this message translates to:
  /// **'Awal'**
  String get awal;

  /// No description provided for @prayerForbiddenSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get prayerForbiddenSunset;

  /// No description provided for @prayerForbiddenTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'FORBIDDEN TIMES'**
  String get prayerForbiddenTimesTitle;

  /// No description provided for @prayerNow.
  ///
  /// In en, this message translates to:
  /// **'NOW'**
  String get prayerNow;

  /// No description provided for @prayerNextIn.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayerName} in'**
  String prayerNextIn(Object prayerName);

  /// No description provided for @homeDefaultDisplayName.
  ///
  /// In en, this message translates to:
  /// **'O Servant of Allah'**
  String get homeDefaultDisplayName;

  /// No description provided for @homeQuickActionDuaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily supplications'**
  String get homeQuickActionDuaSubtitle;

  /// No description provided for @homeQuickActionReflectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Write thoughts'**
  String get homeQuickActionReflectionSubtitle;

  /// No description provided for @homeQuickActionReportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly & monthly'**
  String get homeQuickActionReportsSubtitle;

  /// No description provided for @homeQuickActionStatsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track progress'**
  String get homeQuickActionStatsSubtitle;

  /// No description provided for @homeQuickActionRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Never miss habits'**
  String get homeQuickActionRemindersSubtitle;

  /// No description provided for @homeQuickActionRoutinesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your day'**
  String get homeQuickActionRoutinesSubtitle;

  /// No description provided for @homePrayerTimesLocationGPSPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please turn on device location (GPS) and retry.'**
  String get homePrayerTimesLocationGPSPrompt;

  /// No description provided for @homePrayerTimesGPSRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry GPS'**
  String get homePrayerTimesGPSRetry;

  /// No description provided for @homePrayerTimesOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get homePrayerTimesOpenSettings;

  /// No description provided for @homePrayerTimesPermissionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Allow location permission to view dynamic prayer times.'**
  String get homePrayerTimesPermissionPrompt;

  /// No description provided for @homePrayerTimesPermissionGrant.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get homePrayerTimesPermissionGrant;

  /// No description provided for @homePrayerTimesNoInternetTitle.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get homePrayerTimesNoInternetTitle;

  /// No description provided for @prayerTimesErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Could not load prayer times. Please try again.'**
  String get prayerTimesErrorGeneric;

  /// No description provided for @prayerLocationUpdatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Location updated successfully'**
  String get prayerLocationUpdatedSuccessfully;

  /// No description provided for @homePrayerTimesNoInternetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the network while finding your location. Check your connection and try again.'**
  String get homePrayerTimesNoInternetSubtitle;

  /// No description provided for @homePrayerTimesNoInternetRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry Connection'**
  String get homePrayerTimesNoInternetRetry;

  /// No description provided for @division.
  ///
  /// In en, this message translates to:
  /// **'Division'**
  String get division;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @cityUpazila.
  ///
  /// In en, this message translates to:
  /// **'City / Upazila'**
  String get cityUpazila;

  /// No description provided for @confirmLocation.
  ///
  /// In en, this message translates to:
  /// **'Confirm Location'**
  String get confirmLocation;

  /// No description provided for @selectLocationOffline.
  ///
  /// In en, this message translates to:
  /// **'Select Location Offline'**
  String get selectLocationOffline;

  /// No description provided for @selectLocationOfflineDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose your division, district, and city to calculate offline prayer times.'**
  String get selectLocationOfflineDescription;

  /// No description provided for @settingUpLocationFeedback.
  ///
  /// In en, this message translates to:
  /// **'Setting up location…'**
  String get settingUpLocationFeedback;

  /// No description provided for @homePrayerTimesUpdateLocation.
  ///
  /// In en, this message translates to:
  /// **'Update Location'**
  String get homePrayerTimesUpdateLocation;

  /// No description provided for @prayerSeeAllTimes.
  ///
  /// In en, this message translates to:
  /// **'See all prayer times'**
  String get prayerSeeAllTimes;

  /// No description provided for @prayerMethodKarachi.
  ///
  /// In en, this message translates to:
  /// **'University of Islamic Sciences, Karachi'**
  String get prayerMethodKarachi;

  /// No description provided for @prayerMethodIsna.
  ///
  /// In en, this message translates to:
  /// **'Islamic Society of North America'**
  String get prayerMethodIsna;

  /// No description provided for @prayerMethodMuslimWorldLeague.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get prayerMethodMuslimWorldLeague;

  /// No description provided for @prayerMethodUmmAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura, Makkah'**
  String get prayerMethodUmmAlQura;

  /// No description provided for @prayerMethodEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority'**
  String get prayerMethodEgyptian;

  /// No description provided for @prayerMethodGulf.
  ///
  /// In en, this message translates to:
  /// **'Gulf Region'**
  String get prayerMethodGulf;

  /// No description provided for @prayerMethodKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get prayerMethodKuwait;

  /// No description provided for @prayerMethodQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get prayerMethodQatar;

  /// No description provided for @prayerMethodSingapore.
  ///
  /// In en, this message translates to:
  /// **'Singapore'**
  String get prayerMethodSingapore;

  /// No description provided for @prayerMethodTurkey.
  ///
  /// In en, this message translates to:
  /// **'Diyanet, Turkey'**
  String get prayerMethodTurkey;

  /// No description provided for @prayerMethodDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get prayerMethodDubai;

  /// No description provided for @prayerMadhabStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard (Shafi, Maliki, Hanbali)'**
  String get prayerMadhabStandard;

  /// No description provided for @prayerMadhabHanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get prayerMadhabHanafi;

  /// No description provided for @prayerRuleMiddleOfNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of the night'**
  String get prayerRuleMiddleOfNight;

  /// No description provided for @prayerRuleOneSeventh.
  ///
  /// In en, this message translates to:
  /// **'One seventh of the night'**
  String get prayerRuleOneSeventh;

  /// No description provided for @prayerRuleAngleBased.
  ///
  /// In en, this message translates to:
  /// **'Angle based'**
  String get prayerRuleAngleBased;

  /// No description provided for @quickReport.
  ///
  /// In en, this message translates to:
  /// **'Quick Report'**
  String get quickReport;

  /// No description provided for @quickReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A fast summary of today’s progress, consistency, and comeback streaks.'**
  String get quickReportSubtitle;

  /// No description provided for @viewDetailsStats.
  ///
  /// In en, this message translates to:
  /// **'View Details Stats'**
  String get viewDetailsStats;

  /// No description provided for @quickReportTodaySnapshot.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Snapshot'**
  String get quickReportTodaySnapshot;

  /// No description provided for @quickReportConsistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get quickReportConsistency;

  /// No description provided for @todaySnapshot.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Snapshot'**
  String get todaySnapshot;

  /// No description provided for @sectionProgress.
  ///
  /// In en, this message translates to:
  /// **'Section Progress'**
  String get sectionProgress;

  /// No description provided for @monthToDate.
  ///
  /// In en, this message translates to:
  /// **'Month to Date'**
  String get monthToDate;

  /// No description provided for @weekToDate.
  ///
  /// In en, this message translates to:
  /// **'Week to Date'**
  String get weekToDate;

  /// No description provided for @supportiveCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{completed} / {total} supportive'**
  String supportiveCountLabel(String completed, String total);

  /// No description provided for @readingPlansCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{completed} / {total} plans'**
  String readingPlansCountLabel(String completed, String total);

  /// No description provided for @statsPeriodYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get statsPeriodYesterday;

  /// No description provided for @statsPeriodPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'last week'**
  String get statsPeriodPreviousWeek;

  /// No description provided for @statsPeriodPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'last month'**
  String get statsPeriodPreviousMonth;

  /// No description provided for @statsCompareImprovement.
  ///
  /// In en, this message translates to:
  /// **'{percent}% increase compared to {period}'**
  String statsCompareImprovement(String percent, String period);

  /// No description provided for @statsCompareDecline.
  ///
  /// In en, this message translates to:
  /// **'{percent}% decrease compared to {period}'**
  String statsCompareDecline(String percent, String period);

  /// No description provided for @statsCompareSoFar.
  ///
  /// In en, this message translates to:
  /// **'So far {current}% today · {period}: {previous}%'**
  String statsCompareSoFar(String current, String previous, String period);

  /// No description provided for @statsCompareEqual.
  ///
  /// In en, this message translates to:
  /// **'Same progress as {period}'**
  String statsCompareEqual(String period);

  /// No description provided for @statsHighlightBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best Day'**
  String get statsHighlightBestDay;

  /// No description provided for @statsHighlightWeakestDay.
  ///
  /// In en, this message translates to:
  /// **'Needs Focus'**
  String get statsHighlightWeakestDay;

  /// No description provided for @statsWeeklyHighsLows.
  ///
  /// In en, this message translates to:
  /// **'Weekly Highlights'**
  String get statsWeeklyHighsLows;

  /// No description provided for @statsAccordionPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer Details'**
  String get statsAccordionPrayer;

  /// No description provided for @statsAccordionAmal.
  ///
  /// In en, this message translates to:
  /// **'Amal Details'**
  String get statsAccordionAmal;

  /// No description provided for @statsAccordionDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr & Istighfar'**
  String get statsAccordionDhikr;

  /// No description provided for @statsAccordionReading.
  ///
  /// In en, this message translates to:
  /// **'Reading Progress'**
  String get statsAccordionReading;

  /// No description provided for @statsAccordionReflection.
  ///
  /// In en, this message translates to:
  /// **'Reflection & Logs'**
  String get statsAccordionReflection;

  /// No description provided for @exactAlarmPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Precise Alarms Disabled'**
  String get exactAlarmPermissionTitle;

  /// No description provided for @exactAlarmPermissionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For perfectly timed prayer and azkar alerts, please allow exact alarms in settings.'**
  String get exactAlarmPermissionSubtitle;

  /// No description provided for @exactAlarmPermissionGrant.
  ///
  /// In en, this message translates to:
  /// **'Allow Precise Alarms'**
  String get exactAlarmPermissionGrant;

  /// No description provided for @core_reminder_fajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr Prayer'**
  String get core_reminder_fajr;

  /// No description provided for @core_reminder_dhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr Prayer'**
  String get core_reminder_dhuhr;

  /// No description provided for @core_reminder_asr.
  ///
  /// In en, this message translates to:
  /// **'Asr Prayer'**
  String get core_reminder_asr;

  /// No description provided for @core_reminder_maghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib Prayer'**
  String get core_reminder_maghrib;

  /// No description provided for @core_reminder_isha.
  ///
  /// In en, this message translates to:
  /// **'Isha Prayer'**
  String get core_reminder_isha;

  /// No description provided for @core_reminder_morning_azkar.
  ///
  /// In en, this message translates to:
  /// **'Morning Azkar'**
  String get core_reminder_morning_azkar;

  /// No description provided for @core_reminder_evening_azkar.
  ///
  /// In en, this message translates to:
  /// **'Evening Azkar'**
  String get core_reminder_evening_azkar;

  /// No description provided for @core_reminder_night_amal.
  ///
  /// In en, this message translates to:
  /// **'Before Sleep'**
  String get core_reminder_night_amal;

  /// No description provided for @core_reminder_fajr_body.
  ///
  /// In en, this message translates to:
  /// **'Pray Fajr now. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String core_reminder_fajr_body(String remaining);

  /// No description provided for @core_reminder_dhuhr_body.
  ///
  /// In en, this message translates to:
  /// **'Pray Dhuhr now. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String core_reminder_dhuhr_body(String remaining);

  /// No description provided for @core_reminder_asr_body.
  ///
  /// In en, this message translates to:
  /// **'Pray Asr now. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String core_reminder_asr_body(String remaining);

  /// No description provided for @core_reminder_maghrib_body.
  ///
  /// In en, this message translates to:
  /// **'Pray Maghrib now. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String core_reminder_maghrib_body(String remaining);

  /// No description provided for @core_reminder_isha_body.
  ///
  /// In en, this message translates to:
  /// **'Pray Isha now. Don\'t forget miswak during wudu.'**
  String get core_reminder_isha_body;

  /// No description provided for @core_reminder_morning_azkar_body.
  ///
  /// In en, this message translates to:
  /// **'Read the masnun dhikr and duas after Fajr.'**
  String get core_reminder_morning_azkar_body;

  /// No description provided for @core_reminder_evening_azkar_body.
  ///
  /// In en, this message translates to:
  /// **'Read the masnun dhikr and duas after Maghrib.'**
  String get core_reminder_evening_azkar_body;

  /// No description provided for @core_reminder_night_amal_body.
  ///
  /// In en, this message translates to:
  /// **'Log today\'s amal in the tracker before sleeping. Make wudu with miswak and read the bedtime azkar.'**
  String get core_reminder_night_amal_body;

  /// No description provided for @coreReminderAwalBody.
  ///
  /// In en, this message translates to:
  /// **'Pray early in its time. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String coreReminderAwalBody(String remaining);

  /// No description provided for @coreReminderAwalBodyPlain.
  ///
  /// In en, this message translates to:
  /// **'Pray early in its time. Don\'t forget miswak during wudu.'**
  String get coreReminderAwalBodyPlain;

  /// No description provided for @coreReminderJamaatBody.
  ///
  /// In en, this message translates to:
  /// **'Try to pray with the jama\'ah in the mosque. Don\'t forget miswak during wudu. Time left in this prayer: {remaining}.'**
  String coreReminderJamaatBody(String remaining);

  /// No description provided for @coreReminderJamaatBodyPlain.
  ///
  /// In en, this message translates to:
  /// **'Try to pray with the jama\'ah in the mosque. Don\'t forget miswak during wudu.'**
  String get coreReminderJamaatBodyPlain;

  /// No description provided for @coreReminderJumuahTitle.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah Prayer'**
  String get coreReminderJumuahTitle;

  /// No description provided for @coreReminderJumuahBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s Jumu\'ah. Take a ghusl, go to the mosque early and listen to the khutbah.'**
  String get coreReminderJumuahBody;

  /// No description provided for @core_reminder_fajr_body_plain.
  ///
  /// In en, this message translates to:
  /// **'Pray Fajr now. Don\'t forget miswak during wudu.'**
  String get core_reminder_fajr_body_plain;

  /// No description provided for @core_reminder_dhuhr_body_plain.
  ///
  /// In en, this message translates to:
  /// **'Pray Dhuhr now. Don\'t forget miswak during wudu.'**
  String get core_reminder_dhuhr_body_plain;

  /// No description provided for @core_reminder_asr_body_plain.
  ///
  /// In en, this message translates to:
  /// **'Pray Asr now. Don\'t forget miswak during wudu.'**
  String get core_reminder_asr_body_plain;

  /// No description provided for @core_reminder_maghrib_body_plain.
  ///
  /// In en, this message translates to:
  /// **'Pray Maghrib now. Don\'t forget miswak during wudu.'**
  String get core_reminder_maghrib_body_plain;

  /// No description provided for @reminderDefaultBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s time. Mark it in the tracker when done.'**
  String get reminderDefaultBody;

  /// No description provided for @jamaahReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Jama\'ah at {time}, get ready.'**
  String jamaahReminderBody(String time);

  /// No description provided for @snoozeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder again: {title}'**
  String snoozeReminderTitle(String title);

  /// No description provided for @alarmMissionLabel.
  ///
  /// In en, this message translates to:
  /// **'Mission'**
  String get alarmMissionLabel;

  /// No description provided for @reminderMissionOptional.
  ///
  /// In en, this message translates to:
  /// **'Mission (optional)'**
  String get reminderMissionOptional;

  /// No description provided for @reminderMissionDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get reminderMissionDhikr;

  /// No description provided for @reminderMissionTyping.
  ///
  /// In en, this message translates to:
  /// **'Typing'**
  String get reminderMissionTyping;

  /// No description provided for @reminderMissionHusna.
  ///
  /// In en, this message translates to:
  /// **'Asma ul Husna'**
  String get reminderMissionHusna;

  /// No description provided for @reminderMissionDhikrDefault.
  ///
  /// In en, this message translates to:
  /// **'Subhanallah'**
  String get reminderMissionDhikrDefault;

  /// No description provided for @presetSurahYasinNote.
  ///
  /// In en, this message translates to:
  /// **'Read Surah Yasin this morning.'**
  String get presetSurahYasinNote;

  /// No description provided for @presetSurahWaqiahNote.
  ///
  /// In en, this message translates to:
  /// **'Read Surah Waqiah.'**
  String get presetSurahWaqiahNote;

  /// No description provided for @presetSurahMulkNote.
  ///
  /// In en, this message translates to:
  /// **'Read Surah Mulk before sleeping.'**
  String get presetSurahMulkNote;

  /// No description provided for @reminderRemainingHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String reminderRemainingHoursMinutes(String hours, String minutes);

  /// No description provided for @reminderRemainingHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String reminderRemainingHours(String hours);

  /// No description provided for @reminderRemainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String reminderRemainingMinutes(String minutes);

  /// No description provided for @jumuahPrepReminder.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah Preparation'**
  String get jumuahPrepReminder;

  /// No description provided for @jumuahPrepReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prepare for Friday prayer'**
  String get jumuahPrepReminderSubtitle;

  /// No description provided for @jumuahPrepReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Perform ghusl, wear clean clothes, apply attar, and walk early to the mosque.'**
  String get jumuahPrepReminderNote;

  /// No description provided for @sleepReminder.
  ///
  /// In en, this message translates to:
  /// **'Sleep Wind-down'**
  String get sleepReminder;

  /// No description provided for @sleepReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prepare for restful sleep'**
  String get sleepReminderSubtitle;

  /// No description provided for @sleepReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Recite Surah Al-Mulk, make wudu, and follow the sleep sunnahs.'**
  String get sleepReminderNote;

  /// No description provided for @streakRescueReminder.
  ///
  /// In en, this message translates to:
  /// **'Streak Rescue'**
  String get streakRescueReminder;

  /// No description provided for @streakRescueReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Rescue your daily tracking streak'**
  String get streakRescueReminderSubtitle;

  /// No description provided for @streakRescueReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Log today\'s salah and routines to keep your comeback streak alive.'**
  String get streakRescueReminderNote;

  /// No description provided for @coreFilter.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get coreFilter;

  /// No description provided for @azkarFilter.
  ///
  /// In en, this message translates to:
  /// **'Azkar'**
  String get azkarFilter;

  /// No description provided for @alarmFilter.
  ///
  /// In en, this message translates to:
  /// **'Alarms'**
  String get alarmFilter;

  /// No description provided for @coreReminders.
  ///
  /// In en, this message translates to:
  /// **'Core Reminders'**
  String get coreReminders;

  /// No description provided for @coreBadge.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get coreBadge;

  /// No description provided for @jamaahReminders.
  ///
  /// In en, this message translates to:
  /// **'Jama‘ah Reminders'**
  String get jamaahReminders;

  /// No description provided for @beforeJamaahOffset.
  ///
  /// In en, this message translates to:
  /// **'Reminder offset'**
  String get beforeJamaahOffset;

  /// No description provided for @deliveryMode.
  ///
  /// In en, this message translates to:
  /// **'Alert style'**
  String get deliveryMode;

  /// No description provided for @todayOverride.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Override'**
  String get todayOverride;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @tahajjudWakeupPreset.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud'**
  String get tahajjudWakeupPreset;

  /// No description provided for @tahajjudWakeupPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'End of night wake-up call'**
  String get tahajjudWakeupPresetSubtitle;

  /// No description provided for @tahajjudWakeupPresetNote.
  ///
  /// In en, this message translates to:
  /// **'Wake up gently, make wudu, and pray Tahajjud before Fajr.'**
  String get tahajjudWakeupPresetNote;

  /// No description provided for @suhurReminderPreset.
  ///
  /// In en, this message translates to:
  /// **'Suhur'**
  String get suhurReminderPreset;

  /// No description provided for @suhurReminderPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-dawn meal wake-up'**
  String get suhurReminderPresetSubtitle;

  /// No description provided for @suhurReminderPresetNote.
  ///
  /// In en, this message translates to:
  /// **'Eat Suhur to prepare for the fast with blessings.'**
  String get suhurReminderPresetNote;

  /// No description provided for @surahKahfFridayPreset.
  ///
  /// In en, this message translates to:
  /// **'Surah Kahf'**
  String get surahKahfFridayPreset;

  /// No description provided for @surahKahfFridayPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Friday recitation'**
  String get surahKahfFridayPresetSubtitle;

  /// No description provided for @surahKahfFridayPresetNote.
  ///
  /// In en, this message translates to:
  /// **'It\'s Jumu\'ah, read Surah Kahf.'**
  String get surahKahfFridayPresetNote;

  /// No description provided for @jumuahPrepPreset.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah Prep'**
  String get jumuahPrepPreset;

  /// No description provided for @jumuahPrepPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Friday congregational prayer prep'**
  String get jumuahPrepPresetSubtitle;

  /// No description provided for @jumuahPrepPresetNote.
  ///
  /// In en, this message translates to:
  /// **'Take ghusl, wear clean clothes and go to the mosque early.'**
  String get jumuahPrepPresetNote;

  /// No description provided for @sleepReminderFajrPreset.
  ///
  /// In en, this message translates to:
  /// **'Sleep for Fajr'**
  String get sleepReminderFajrPreset;

  /// No description provided for @sleepReminderFajrPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wind down early for Fajr'**
  String get sleepReminderFajrPresetSubtitle;

  /// No description provided for @sleepReminderFajrPresetNote.
  ///
  /// In en, this message translates to:
  /// **'Wind down now to wake up easily for Fajr prayer.'**
  String get sleepReminderFajrPresetNote;

  /// No description provided for @streakProtectionPreset.
  ///
  /// In en, this message translates to:
  /// **'Streak Protection'**
  String get streakProtectionPreset;

  /// No description provided for @streakProtectionPresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Night rescue checklist reminder'**
  String get streakProtectionPresetSubtitle;

  /// No description provided for @streakProtectionPresetNote.
  ///
  /// In en, this message translates to:
  /// **'Make sure to record today\'s salah and habits before sleeping.'**
  String get streakProtectionPresetNote;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @remindLater.
  ///
  /// In en, this message translates to:
  /// **'Remind Later'**
  String get remindLater;

  /// No description provided for @suggestionMissedFajrTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore Fajr Consistency?'**
  String get suggestionMissedFajrTitle;

  /// No description provided for @suggestionMissedFajrDesc.
  ///
  /// In en, this message translates to:
  /// **'You missed or delayed Fajr 3 times this week. Setting a sleep wind-down reminder can help you wake up early.'**
  String get suggestionMissedFajrDesc;

  /// No description provided for @suggestionLateCompletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Optimize Reminder Time?'**
  String get suggestionLateCompletionTitle;

  /// No description provided for @suggestionLateCompletionDesc.
  ///
  /// In en, this message translates to:
  /// **'You usually complete this habit later than scheduled. Move it to match your actual daily rhythm?'**
  String get suggestionLateCompletionDesc;

  /// No description provided for @suggestionBundlingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reduce Notification Fatigue?'**
  String get suggestionBundlingTitle;

  /// No description provided for @suggestionBundlingDesc.
  ///
  /// In en, this message translates to:
  /// **'You have 3+ reminders scheduled close to each other. Group them together into a single slot for a calmer routine?'**
  String get suggestionBundlingDesc;

  /// No description provided for @suggestionLowProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect Your Streak?'**
  String get suggestionLowProgressTitle;

  /// No description provided for @suggestionLowProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Your daily progress is lower than usual tonight. Let\'s set a night rescue reminder to save today\'s habits.'**
  String get suggestionLowProgressDesc;

  /// No description provided for @suggestionFridayTitle.
  ///
  /// In en, this message translates to:
  /// **'Blessed Friday Routine'**
  String get suggestionFridayTitle;

  /// No description provided for @suggestionFridayDesc.
  ///
  /// In en, this message translates to:
  /// **'Friday is here. Enable the Surah Al-Kahf and Jumu‘ah preparation reminders for your blessed routine?'**
  String get suggestionFridayDesc;

  /// No description provided for @suggestionRamadanTitle.
  ///
  /// In en, this message translates to:
  /// **'Ramadan Blessings Hub'**
  String get suggestionRamadanTitle;

  /// No description provided for @suggestionRamadanDesc.
  ///
  /// In en, this message translates to:
  /// **'Ramadan Mubarak! Enable precise pre-dawn Suhur alerts and Iftar reflection reminders for this holy month?'**
  String get suggestionRamadanDesc;

  /// No description provided for @jamaahReminderHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Jama‘ah Reminders'**
  String get jamaahReminderHubTitle;

  /// No description provided for @jamaahReminderHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure manual congregation times and custom alerts for jama‘ah.'**
  String get jamaahReminderHubSubtitle;

  /// No description provided for @regularJamaahTime.
  ///
  /// In en, this message translates to:
  /// **'Regular Jama‘ah Time'**
  String get regularJamaahTime;

  /// No description provided for @jamaahLabel.
  ///
  /// In en, this message translates to:
  /// **'Jama‘ah:'**
  String get jamaahLabel;

  /// No description provided for @todayJamaahLabel.
  ///
  /// In en, this message translates to:
  /// **'Today:'**
  String get todayJamaahLabel;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @minuteShort.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minuteShort;

  /// No description provided for @minutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{n} min before'**
  String minutesBefore(int n);

  /// No description provided for @silentNotification.
  ///
  /// In en, this message translates to:
  /// **'Silent notification'**
  String get silentNotification;

  /// No description provided for @strongAlarm.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm'**
  String get strongAlarm;

  /// No description provided for @jamaahReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} Jama‘ah'**
  String jamaahReminderTitle(String prayerName);

  /// No description provided for @beforePrayerStart.
  ///
  /// In en, this message translates to:
  /// **'Before prayer start'**
  String get beforePrayerStart;

  /// No description provided for @afterPrayerStart.
  ///
  /// In en, this message translates to:
  /// **'After prayer start'**
  String get afterPrayerStart;

  /// No description provided for @beforePrayerEnd.
  ///
  /// In en, this message translates to:
  /// **'Before prayer end'**
  String get beforePrayerEnd;

  /// No description provided for @beforeJamaah.
  ///
  /// In en, this message translates to:
  /// **'Before Jama‘ah'**
  String get beforeJamaah;

  /// No description provided for @afterJamaah.
  ///
  /// In en, this message translates to:
  /// **'After Jama‘ah'**
  String get afterJamaah;

  /// No description provided for @silentLabel.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get silentLabel;

  /// No description provided for @alarmLabel.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get alarmLabel;

  /// No description provided for @silentDesc.
  ///
  /// In en, this message translates to:
  /// **'Shows notification only.'**
  String get silentDesc;

  /// No description provided for @alarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Stronger alert with alarm screen when permission allows.'**
  String get alarmDesc;

  /// No description provided for @noorReminderHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Noor Reminder Hub'**
  String get noorReminderHubTitle;

  /// No description provided for @noorReminderHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sustain your daily worship with personalized alerts'**
  String get noorReminderHubSubtitle;

  /// No description provided for @jamaahTimeNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Configure regular Jama‘ah time first to preview this reminder.'**
  String get jamaahTimeNotConfigured;

  /// No description provided for @alarmsPrecise.
  ///
  /// In en, this message translates to:
  /// **'Alarms Precise'**
  String get alarmsPrecise;

  /// No description provided for @alarmsInexact.
  ///
  /// In en, this message translates to:
  /// **'Alarms Inexact'**
  String get alarmsInexact;

  /// No description provided for @nextAtTime.
  ///
  /// In en, this message translates to:
  /// **'Next at {time}'**
  String nextAtTime(String time);

  /// No description provided for @tomorrowAtTime.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow at {time}'**
  String tomorrowAtTime(String time);

  /// No description provided for @notScheduled.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get notScheduled;

  /// No description provided for @smartSuggestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Suggestions'**
  String get smartSuggestionsTitle;

  /// No description provided for @suggestionDismissed.
  ///
  /// In en, this message translates to:
  /// **'Suggestion dismissed'**
  String get suggestionDismissed;

  /// No description provided for @suggestionRemindLater.
  ///
  /// In en, this message translates to:
  /// **'Snoozed for 24h'**
  String get suggestionRemindLater;

  /// No description provided for @suggestionApplied.
  ///
  /// In en, this message translates to:
  /// **'Preset enabled successfully'**
  String get suggestionApplied;

  /// No description provided for @beforeStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Before start'**
  String get beforeStartLabel;

  /// No description provided for @afterStartLabel.
  ///
  /// In en, this message translates to:
  /// **'After start'**
  String get afterStartLabel;

  /// No description provided for @beforeEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Before end'**
  String get beforeEndLabel;

  /// No description provided for @beforeJamaahLabel.
  ///
  /// In en, this message translates to:
  /// **'Before Jama‘ah'**
  String get beforeJamaahLabel;

  /// No description provided for @afterJamaahLabel.
  ///
  /// In en, this message translates to:
  /// **'After Jama‘ah'**
  String get afterJamaahLabel;

  /// No description provided for @reminderTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Enter reminder title'**
  String get reminderTitleHint;

  /// No description provided for @reminderTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Reminder title is required'**
  String get reminderTitleRequired;

  /// No description provided for @reminderNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Enter details or notes'**
  String get reminderNoteHint;

  /// No description provided for @categoryNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter category name'**
  String get categoryNameHint;

  /// No description provided for @lateCompletionSuggestionDescription.
  ///
  /// In en, this message translates to:
  /// **'You usually complete this reminder late. Move scheduled time to {time} to match your natural routine?'**
  String lateCompletionSuggestionDescription(String time);

  /// No description provided for @bundlingSuggestionDescription.
  ///
  /// In en, this message translates to:
  /// **'You have multiple reminders scheduled close to each other. Group them at {time} for a calmer flow?'**
  String bundlingSuggestionDescription(String time);

  /// No description provided for @categoryExists.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists.'**
  String get categoryExists;

  /// No description provided for @selectIcon.
  ///
  /// In en, this message translates to:
  /// **'Select Icon'**
  String get selectIcon;

  /// No description provided for @selectColorAccent.
  ///
  /// In en, this message translates to:
  /// **'Select Color Accent'**
  String get selectColorAccent;

  /// No description provided for @beforeWord.
  ///
  /// In en, this message translates to:
  /// **'before'**
  String get beforeWord;

  /// No description provided for @afterWord.
  ///
  /// In en, this message translates to:
  /// **'after'**
  String get afterWord;

  /// No description provided for @minutesBeforeLabel.
  ///
  /// In en, this message translates to:
  /// **'{offset} min {label} {prayer}'**
  String minutesBeforeLabel(String offset, String label, String prayer);

  /// No description provided for @minutesAfterLabel.
  ///
  /// In en, this message translates to:
  /// **'{offset} min {label} {prayer}'**
  String minutesAfterLabel(String offset, String label, String prayer);

  /// No description provided for @scheduledAtTime.
  ///
  /// In en, this message translates to:
  /// **'{day} at {time}'**
  String scheduledAtTime(String day, String time);

  /// No description provided for @shortMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get shortMon;

  /// No description provided for @shortTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get shortTue;

  /// No description provided for @shortWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get shortWed;

  /// No description provided for @shortThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get shortThu;

  /// No description provided for @shortFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get shortFri;

  /// No description provided for @shortSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get shortSat;

  /// No description provided for @shortSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get shortSun;

  /// No description provided for @fullScreenIntentPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Full-Screen Alerts Disabled'**
  String get fullScreenIntentPermissionTitle;

  /// No description provided for @fullScreenIntentPermissionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'To see the alarm screen immediately when your phone is locked, please allow full-screen notifications.'**
  String get fullScreenIntentPermissionSubtitle;

  /// No description provided for @fullScreenIntentPermissionGrant.
  ///
  /// In en, this message translates to:
  /// **'Allow Full-Screen Alerts'**
  String get fullScreenIntentPermissionGrant;

  /// No description provided for @strongAlarm_readinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Readiness'**
  String get strongAlarm_readinessTitle;

  /// No description provided for @strongAlarm_readinessDescription.
  ///
  /// In en, this message translates to:
  /// **'Your alarm can ring with sound, vibration, and full-screen alert when Android allows it.'**
  String get strongAlarm_readinessDescription;

  /// No description provided for @strongAlarm_reliabilitySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Reliability'**
  String get strongAlarm_reliabilitySettingsTitle;

  /// No description provided for @strongAlarm_reliabilitySettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Check the permissions and device settings used for accurate alarm reminders.'**
  String get strongAlarm_reliabilitySettingsDescription;

  /// No description provided for @strongAlarm_ready.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm is ready'**
  String get strongAlarm_ready;

  /// No description provided for @strongAlarm_setupNeeded.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm setup needed'**
  String get strongAlarm_setupNeeded;

  /// No description provided for @strongAlarm_setupNeededDescription.
  ///
  /// In en, this message translates to:
  /// **'To ring reliably, please allow the required alarm permissions.'**
  String get strongAlarm_setupNeededDescription;

  /// No description provided for @strongAlarm_required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get strongAlarm_required;

  /// No description provided for @strongAlarm_recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get strongAlarm_recommended;

  /// No description provided for @strongAlarm_notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get strongAlarm_notifications;

  /// No description provided for @strongAlarm_compactReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm is ready'**
  String get strongAlarm_compactReadyTitle;

  /// No description provided for @strongAlarm_compactReadyDescription.
  ///
  /// In en, this message translates to:
  /// **'Your alarm will ring with sound and vibration. When your phone is locked, it can open full-screen.'**
  String get strongAlarm_compactReadyDescription;

  /// No description provided for @strongAlarm_compactReadyWithTipsDescription.
  ///
  /// In en, this message translates to:
  /// **'Required permissions are allowed. Optional battery or background settings may improve reliability on some phones.'**
  String get strongAlarm_compactReadyWithTipsDescription;

  /// No description provided for @strongAlarm_compactReadyScreenOnNote.
  ///
  /// In en, this message translates to:
  /// **'When your screen is already on, Android may show a high-priority notification.'**
  String get strongAlarm_compactReadyScreenOnNote;

  /// No description provided for @strongAlarm_compactSetupNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm setup needed'**
  String get strongAlarm_compactSetupNeededTitle;

  /// No description provided for @strongAlarm_compactSetupNeededDescription.
  ///
  /// In en, this message translates to:
  /// **'Allow the required permissions for accurate alarm reminders.'**
  String get strongAlarm_compactSetupNeededDescription;

  /// No description provided for @strongAlarm_reliabilitySettings.
  ///
  /// In en, this message translates to:
  /// **'Reliability settings'**
  String get strongAlarm_reliabilitySettings;

  /// No description provided for @strongAlarm_fixNow.
  ///
  /// In en, this message translates to:
  /// **'Fix now'**
  String get strongAlarm_fixNow;

  /// No description provided for @strongAlarm_viewTips.
  ///
  /// In en, this message translates to:
  /// **'View tips'**
  String get strongAlarm_viewTips;

  /// No description provided for @strongAlarm_notificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'Allows Android to show alarm alerts and action buttons.'**
  String get strongAlarm_notificationsDescription;

  /// No description provided for @strongAlarm_exactAlarm.
  ///
  /// In en, this message translates to:
  /// **'Exact Alarm'**
  String get strongAlarm_exactAlarm;

  /// No description provided for @strongAlarm_exactAlarmDescription.
  ///
  /// In en, this message translates to:
  /// **'Allows reminders to fire at the scheduled time.'**
  String get strongAlarm_exactAlarmDescription;

  /// No description provided for @strongAlarm_fullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full-screen when locked'**
  String get strongAlarm_fullScreen;

  /// No description provided for @strongAlarm_fullScreenWhenLocked.
  ///
  /// In en, this message translates to:
  /// **'Full-screen when locked'**
  String get strongAlarm_fullScreenWhenLocked;

  /// No description provided for @strongAlarm_fullScreenDescription.
  ///
  /// In en, this message translates to:
  /// **'Allows Android to show the alarm screen when your phone is locked or the screen is off.'**
  String get strongAlarm_fullScreenDescription;

  /// No description provided for @strongAlarm_channelPriority.
  ///
  /// In en, this message translates to:
  /// **'Alarm notification priority'**
  String get strongAlarm_channelPriority;

  /// No description provided for @strongAlarm_alarmNotificationPriorityTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarm notification priority'**
  String get strongAlarm_alarmNotificationPriorityTitle;

  /// No description provided for @strongAlarm_channelPriorityDescription.
  ///
  /// In en, this message translates to:
  /// **'Keeps alarm notifications visible and urgent.'**
  String get strongAlarm_channelPriorityDescription;

  /// No description provided for @strongAlarm_batteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get strongAlarm_batteryOptimization;

  /// No description provided for @strongAlarm_batteryOptimizationDescription.
  ///
  /// In en, this message translates to:
  /// **'Recommended for better delivery on phones with aggressive battery saving.'**
  String get strongAlarm_batteryOptimizationDescription;

  /// No description provided for @strongAlarm_autoStart.
  ///
  /// In en, this message translates to:
  /// **'Auto-start & Background Activity'**
  String get strongAlarm_autoStart;

  /// No description provided for @strongAlarm_autoStartBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-start & Background Activity'**
  String get strongAlarm_autoStartBackgroundTitle;

  /// No description provided for @strongAlarm_autoStartDescription.
  ///
  /// In en, this message translates to:
  /// **'Recommended on some phones so alarms can run after restart or while the app is in the background.'**
  String get strongAlarm_autoStartDescription;

  /// No description provided for @strongAlarm_allowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get strongAlarm_allowed;

  /// No description provided for @strongAlarm_missing.
  ///
  /// In en, this message translates to:
  /// **'Needs permission'**
  String get strongAlarm_missing;

  /// No description provided for @strongAlarm_high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get strongAlarm_high;

  /// No description provided for @strongAlarm_notOptimized.
  ///
  /// In en, this message translates to:
  /// **'Not optimized'**
  String get strongAlarm_notOptimized;

  /// No description provided for @strongAlarm_optimized.
  ///
  /// In en, this message translates to:
  /// **'Optimized'**
  String get strongAlarm_optimized;

  /// No description provided for @strongAlarm_openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get strongAlarm_openSettings;

  /// No description provided for @strongAlarm_allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get strongAlarm_allow;

  /// No description provided for @strongAlarm_disableOptimization.
  ///
  /// In en, this message translates to:
  /// **'Disable optimization'**
  String get strongAlarm_disableOptimization;

  /// No description provided for @strongAlarm_manualCheck.
  ///
  /// In en, this message translates to:
  /// **'Manual check'**
  String get strongAlarm_manualCheck;

  /// No description provided for @strongAlarm_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get strongAlarm_refresh;

  /// No description provided for @strongAlarm_screenOnNotice.
  ///
  /// In en, this message translates to:
  /// **'Screen-on behavior'**
  String get strongAlarm_screenOnNotice;

  /// No description provided for @strongAlarm_screenOnNoticeDescription.
  ///
  /// In en, this message translates to:
  /// **'When your phone screen is already on, Android may show the alarm as a high-priority notification instead of opening full-screen. Sound and vibration will still run.'**
  String get strongAlarm_screenOnNoticeDescription;

  /// No description provided for @strongAlarm_screenOnBehaviorTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen-on behavior'**
  String get strongAlarm_screenOnBehaviorTitle;

  /// No description provided for @strongAlarm_screenOnBehaviorDescription.
  ///
  /// In en, this message translates to:
  /// **'When your phone screen is already on, Android may show the alarm as a high-priority notification instead of opening full-screen. Sound and vibration will still run.'**
  String get strongAlarm_screenOnBehaviorDescription;

  /// No description provided for @strongAlarm_oemXiaomiGuidance.
  ///
  /// In en, this message translates to:
  /// **'Check Auto-start and set Battery saver to No restrictions.'**
  String get strongAlarm_oemXiaomiGuidance;

  /// No description provided for @strongAlarm_oemOppoGuidance.
  ///
  /// In en, this message translates to:
  /// **'Check Auto launch, Background activity, and Battery optimization: Don\'t optimize.'**
  String get strongAlarm_oemOppoGuidance;

  /// No description provided for @strongAlarm_oemVivoGuidance.
  ///
  /// In en, this message translates to:
  /// **'Check Auto-start and allow Background power consumption.'**
  String get strongAlarm_oemVivoGuidance;

  /// No description provided for @strongAlarm_oemSamsungGuidance.
  ///
  /// In en, this message translates to:
  /// **'Set Battery to Unrestricted and remove the app from Sleeping apps or Deep sleeping apps.'**
  String get strongAlarm_oemSamsungGuidance;

  /// No description provided for @strongAlarm_oemHuaweiGuidance.
  ///
  /// In en, this message translates to:
  /// **'Open App launch, manage manually, and allow auto-launch, secondary launch, and background running.'**
  String get strongAlarm_oemHuaweiGuidance;

  /// No description provided for @strongAlarm_oemTranssionGuidance.
  ///
  /// In en, this message translates to:
  /// **'Check Auto-start management and allow background activity in battery optimization.'**
  String get strongAlarm_oemTranssionGuidance;

  /// No description provided for @strongAlarm_advancedReliabilityGuidance.
  ///
  /// In en, this message translates to:
  /// **'Advanced reliability guidance'**
  String get strongAlarm_advancedReliabilityGuidance;

  /// No description provided for @strongAlarm_showBatteryOptimizationGuidance.
  ///
  /// In en, this message translates to:
  /// **'Show battery optimization guidance'**
  String get strongAlarm_showBatteryOptimizationGuidance;

  /// No description provided for @strongAlarm_showBatteryOptimizationGuidanceDescription.
  ///
  /// In en, this message translates to:
  /// **'Show tips to disable battery optimization for more reliable alarm delivery.'**
  String get strongAlarm_showBatteryOptimizationGuidanceDescription;

  /// No description provided for @strongAlarm_showAutoStartGuidance.
  ///
  /// In en, this message translates to:
  /// **'Show auto-start/background activity guidance'**
  String get strongAlarm_showAutoStartGuidance;

  /// No description provided for @strongAlarm_showAutoStartGuidanceDescription.
  ///
  /// In en, this message translates to:
  /// **'Show manufacturer-specific guidance for allowing background activity.'**
  String get strongAlarm_showAutoStartGuidanceDescription;

  /// No description provided for @strongAlarm_strictReliabilityWarnings.
  ///
  /// In en, this message translates to:
  /// **'Strict reliability warnings'**
  String get strongAlarm_strictReliabilityWarnings;

  /// No description provided for @strongAlarm_strictReliabilityWarningsDescription.
  ///
  /// In en, this message translates to:
  /// **'Show an extra warning before saving if recommended reliability settings are not handled.'**
  String get strongAlarm_strictReliabilityWarningsDescription;

  /// No description provided for @strongAlarm_r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8.
  ///
  /// In en, this message translates to:
  /// **'Recommended settings need attention'**
  String get strongAlarm_r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8;

  /// No description provided for @strongAlarm_recommendedSettingsMissingDescription.
  ///
  /// In en, this message translates to:
  /// **'Some optional reliability settings are not handled yet. You can fix them now or save the alarm anyway.'**
  String get strongAlarm_recommendedSettingsMissingDescription;

  /// No description provided for @strongAlarm_fixSettings.
  ///
  /// In en, this message translates to:
  /// **'Fix settings'**
  String get strongAlarm_fixSettings;

  /// No description provided for @strongAlarm_saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get strongAlarm_saveAnyway;

  /// No description provided for @reminderReliabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Reliability'**
  String get reminderReliabilityTitle;

  /// No description provided for @reminderReliabilityReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get reminderReliabilityReady;

  /// No description provided for @reminderReliabilityNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get reminderReliabilityNeedsAttention;

  /// No description provided for @reminderReliabilityReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reminderReliabilityReview;

  /// No description provided for @reminderReliabilityChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking reminder settings...'**
  String get reminderReliabilityChecking;

  /// No description provided for @reminderReliabilityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unable to check reminder reliability right now.'**
  String get reminderReliabilityUnknown;

  /// No description provided for @reminderReliabilityAllReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'Reminders and strong alarms are ready on this device.'**
  String get reminderReliabilityAllReadyMessage;

  /// No description provided for @reminderReliabilityItemsNeedAttention.
  ///
  /// In en, this message translates to:
  /// **'items need attention for strong alarms'**
  String get reminderReliabilityItemsNeedAttention;

  /// No description provided for @reminderReliabilityDescription.
  ///
  /// In en, this message translates to:
  /// **'Check the phone settings that affect notification reminders and full-screen strong alarms.'**
  String get reminderReliabilityDescription;

  /// No description provided for @reminderReliabilityNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get reminderReliabilityNotificationsTitle;

  /// No description provided for @reminderReliabilityNotificationsMessage.
  ///
  /// In en, this message translates to:
  /// **'Allows Android to show reminder alerts and action buttons.'**
  String get reminderReliabilityNotificationsMessage;

  /// No description provided for @reminderReliabilityExactAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Exact alarms'**
  String get reminderReliabilityExactAlarmTitle;

  /// No description provided for @reminderReliabilityExactAlarmMessage.
  ///
  /// In en, this message translates to:
  /// **'Allows reminders to fire at the scheduled time.'**
  String get reminderReliabilityExactAlarmMessage;

  /// No description provided for @reminderReliabilityBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Background Auto Start'**
  String get reminderReliabilityBatteryTitle;

  /// No description provided for @reminderReliabilityBatteryMessage.
  ///
  /// In en, this message translates to:
  /// **'Optional: Required on devices like Xiaomi/Realme to allow alarms to ring properly.'**
  String get reminderReliabilityBatteryMessage;

  /// No description provided for @reminderReliabilityFullScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alarms'**
  String get reminderReliabilityFullScreenTitle;

  /// No description provided for @reminderReliabilityFullScreenMessage.
  ///
  /// In en, this message translates to:
  /// **'Allows strong alarms to open the alarm screen when the phone is locked.'**
  String get reminderReliabilityFullScreenMessage;

  /// No description provided for @reminderReliabilityStrongChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm service channel'**
  String get reminderReliabilityStrongChannelTitle;

  /// No description provided for @reminderReliabilityStrongChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Keeps the full-screen strong alarm visible while the alarm service plays sound.'**
  String get reminderReliabilityStrongChannelMessage;

  /// No description provided for @reminderReliabilityStrongAlarmFallbackChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong alarm fallback sound'**
  String get reminderReliabilityStrongAlarmFallbackChannelTitle;

  /// No description provided for @reminderReliabilityStrongAlarmFallbackChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls the audible notification fallback used if the native strong alarm service path fails.'**
  String get reminderReliabilityStrongAlarmFallbackChannelMessage;

  /// No description provided for @reminderReliabilityChannelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder channels'**
  String get reminderReliabilityChannelsTitle;

  /// No description provided for @reminderReliabilityChannelsMessage.
  ///
  /// In en, this message translates to:
  /// **'Keeps gentle and silent reminder notification channels available.'**
  String get reminderReliabilityChannelsMessage;

  /// No description provided for @reminderReliabilityGentleChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Gentle reminder sound'**
  String get reminderReliabilityGentleChannelTitle;

  /// No description provided for @reminderReliabilityGentleChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls sound and vibration for general reminder notifications.'**
  String get reminderReliabilityGentleChannelMessage;

  /// No description provided for @reminderReliabilityPrayerChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer alert sound'**
  String get reminderReliabilityPrayerChannelTitle;

  /// No description provided for @reminderReliabilityPrayerChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls sound and vibration for prayer reminder notifications.'**
  String get reminderReliabilityPrayerChannelMessage;

  /// No description provided for @reminderReliabilityAzkarChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Azkar alert sound'**
  String get reminderReliabilityAzkarChannelTitle;

  /// No description provided for @reminderReliabilityAzkarChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls sound and vibration for azkar and dhikr reminder notifications.'**
  String get reminderReliabilityAzkarChannelMessage;

  /// No description provided for @reminderReliabilityJamaahChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Jamaah alert sound'**
  String get reminderReliabilityJamaahChannelTitle;

  /// No description provided for @reminderReliabilityJamaahChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls sound and vibration for jamaah reminder notifications.'**
  String get reminderReliabilityJamaahChannelMessage;

  /// No description provided for @reminderReliabilitySilentChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Silent reminders'**
  String get reminderReliabilitySilentChannelTitle;

  /// No description provided for @reminderReliabilitySilentChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'Keeps visible vibrating reminders available without sound.'**
  String get reminderReliabilitySilentChannelMessage;

  /// No description provided for @reminderReliabilityChannelMissing.
  ///
  /// In en, this message translates to:
  /// **'The Android notification channel is missing.'**
  String get reminderReliabilityChannelMissing;

  /// No description provided for @reminderReliabilityChannelImportanceLow.
  ///
  /// In en, this message translates to:
  /// **'Its notification priority is too low.'**
  String get reminderReliabilityChannelImportanceLow;

  /// No description provided for @reminderReliabilityChannelSoundMissing.
  ///
  /// In en, this message translates to:
  /// **'Its sound is disabled.'**
  String get reminderReliabilityChannelSoundMissing;

  /// No description provided for @reminderReliabilitySilentChannelSoundEnabled.
  ///
  /// In en, this message translates to:
  /// **'Its sound should be off for Silent reminders.'**
  String get reminderReliabilitySilentChannelSoundEnabled;

  /// No description provided for @reminderReliabilityChannelVibrationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Its vibration is disabled.'**
  String get reminderReliabilityChannelVibrationDisabled;

  /// No description provided for @reminderReliabilityOptionalChannelMessage.
  ///
  /// In en, this message translates to:
  /// **'No enabled reminders currently depend on this channel.'**
  String get reminderReliabilityOptionalChannelMessage;

  /// No description provided for @reminderReliabilityBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Background activity'**
  String get reminderReliabilityBackgroundTitle;

  /// No description provided for @reminderReliabilityBackgroundMessage.
  ///
  /// In en, this message translates to:
  /// **'Some phones may need auto-start or unrestricted background activity for reliable alarms.'**
  String get reminderReliabilityBackgroundMessage;

  /// No description provided for @reminderReliabilityDoNotDisturbTitle.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb'**
  String get reminderReliabilityDoNotDisturbTitle;

  /// No description provided for @reminderReliabilityDoNotDisturbMessage.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb may silence reminder sounds on this device.'**
  String get reminderReliabilityDoNotDisturbMessage;

  /// No description provided for @reminderReliabilityNativeBridgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Native alarm bridge'**
  String get reminderReliabilityNativeBridgeTitle;

  /// No description provided for @reminderReliabilityNativeBridgeMessage.
  ///
  /// In en, this message translates to:
  /// **'The Android alarm bridge did not respond, so strong alarms may not be available.'**
  String get reminderReliabilityNativeBridgeMessage;

  /// No description provided for @reminderReliabilityOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get reminderReliabilityOpenSettings;

  /// No description provided for @reminderReliabilityRequestPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get reminderReliabilityRequestPermission;

  /// No description provided for @testSilentReminder.
  ///
  /// In en, this message translates to:
  /// **'Silent reminder test'**
  String get testSilentReminder;

  /// No description provided for @testSilentReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Test passed — silent reminders work.'**
  String get testSilentReminderBody;

  /// No description provided for @testGentleReminder.
  ///
  /// In en, this message translates to:
  /// **'Gentle reminder test'**
  String get testGentleReminder;

  /// No description provided for @testGentleReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Test passed — gentle reminders work.'**
  String get testGentleReminderBody;

  /// No description provided for @testStrongAlarm.
  ///
  /// In en, this message translates to:
  /// **'Test Strong Alarm'**
  String get testStrongAlarm;

  /// No description provided for @testSilentReminderScheduled.
  ///
  /// In en, this message translates to:
  /// **'Silent test reminder scheduled for 20 seconds from now.'**
  String get testSilentReminderScheduled;

  /// No description provided for @testGentleReminderScheduled.
  ///
  /// In en, this message translates to:
  /// **'Gentle test reminder scheduled for 20 seconds from now.'**
  String get testGentleReminderScheduled;

  /// No description provided for @reminderReliabilityTestAlarm.
  ///
  /// In en, this message translates to:
  /// **'Test strong alarm in 30 seconds'**
  String get reminderReliabilityTestAlarm;

  /// No description provided for @reminderReliabilityCancelTestAlarm.
  ///
  /// In en, this message translates to:
  /// **'Cancel test alarm'**
  String get reminderReliabilityCancelTestAlarm;

  /// No description provided for @reminderReliabilityTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder reliability test'**
  String get reminderReliabilityTestTitle;

  /// No description provided for @reminderReliabilityTestBody.
  ///
  /// In en, this message translates to:
  /// **'This test alarm confirms strong alarms can ring on this device.'**
  String get reminderReliabilityTestBody;

  /// No description provided for @reminderReliabilityTestScheduled.
  ///
  /// In en, this message translates to:
  /// **'Test alarm scheduled for 30 seconds from now.'**
  String get reminderReliabilityTestScheduled;

  /// No description provided for @reminderReliabilityTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to schedule the test alarm.'**
  String get reminderReliabilityTestFailed;

  /// No description provided for @reminderReliabilityWakeHelperWarning.
  ///
  /// In en, this message translates to:
  /// **'Notification was scheduled, but lock-screen wake could not be verified on this device.'**
  String get reminderReliabilityWakeHelperWarning;

  /// No description provided for @reminderReliabilityExactAlarmTestDelayWarning.
  ///
  /// In en, this message translates to:
  /// **'Exact alarm permission is off, so locked-screen test reminders may be delayed.'**
  String get reminderReliabilityExactAlarmTestDelayWarning;

  /// No description provided for @reminderReliabilityTestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Test alarm cancelled.'**
  String get reminderReliabilityTestCancelled;

  /// No description provided for @reminderReliabilityTestCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to cancel the test alarm.'**
  String get reminderReliabilityTestCancelFailed;

  /// No description provided for @reminderReliabilityDuplicatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate reminders'**
  String get reminderReliabilityDuplicatesTitle;

  /// No description provided for @reminderReliabilityDuplicatesMessageNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get reminderReliabilityDuplicatesMessageNone;

  /// No description provided for @reminderReliabilityDuplicatesMessageFound.
  ///
  /// In en, this message translates to:
  /// **'Duplicates found'**
  String get reminderReliabilityDuplicatesMessageFound;

  /// No description provided for @reminderReliabilityPendingAlarmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending native alarms'**
  String get reminderReliabilityPendingAlarmsTitle;

  /// No description provided for @reminderReliabilityPendingAlarmsMessage.
  ///
  /// In en, this message translates to:
  /// **'{count} native alarm(s) currently pending'**
  String reminderReliabilityPendingAlarmsMessage(int count);

  /// No description provided for @reminderReliabilityLastTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Last test'**
  String get reminderReliabilityLastTestTitle;

  /// No description provided for @reminderReliabilityLastTestPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get reminderReliabilityLastTestPassed;

  /// No description provided for @reminderReliabilityLastTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get reminderReliabilityLastTestFailed;

  /// No description provided for @reminderReliabilityLastTestNotTested.
  ///
  /// In en, this message translates to:
  /// **'Not tested'**
  String get reminderReliabilityLastTestNotTested;

  /// No description provided for @reminderReliabilityRepairDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get reminderReliabilityRepairDuplicates;

  /// No description provided for @reminderHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Hub'**
  String get reminderHubTitle;

  /// No description provided for @reminderHubSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your prayer, dhikr, and amal reminders for today.'**
  String get reminderHubSubtitle;

  /// No description provided for @reminderTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reminderTabToday;

  /// No description provided for @reminderTabReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderTabReminders;

  /// No description provided for @reminderTabSetup.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get reminderTabSetup;

  /// No description provided for @addCustomReminder.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminder'**
  String get addCustomReminder;

  /// No description provided for @todaysRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Reminders'**
  String get todaysRemindersTitle;

  /// No description provided for @reminderUpcomingSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get reminderUpcomingSectionTitle;

  /// No description provided for @reminderEarlierSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Earlier Today'**
  String get reminderEarlierSectionTitle;

  /// No description provided for @reminderCompatibleSourceNote.
  ///
  /// In en, this message translates to:
  /// **'Using the existing upcoming reminder source until daily completion tracking is ready.'**
  String get reminderCompatibleSourceNote;

  /// No description provided for @reminderNoUpcomingToday.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminders left today.'**
  String get reminderNoUpcomingToday;

  /// No description provided for @reminderNoEarlierToday.
  ///
  /// In en, this message translates to:
  /// **'No earlier reminders today.'**
  String get reminderNoEarlierToday;

  /// No description provided for @reminderNoNextReminderToday.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminders today.'**
  String get reminderNoNextReminderToday;

  /// No description provided for @reminderPrayerLocationWarning.
  ///
  /// In en, this message translates to:
  /// **'Prayer-relative reminders need prayer location settings before exact times can be shown.'**
  String get reminderPrayerLocationWarning;

  /// No description provided for @reminderRuleDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get reminderRuleDaily;

  /// No description provided for @reminderRuleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get reminderRuleWeekly;

  /// No description provided for @reminderTimeNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get reminderTimeNow;

  /// No description provided for @reminderTimeIn.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String reminderTimeIn(String time);

  /// No description provided for @reminderTimeTriggeredAgo.
  ///
  /// In en, this message translates to:
  /// **'triggered {time} ago'**
  String reminderTimeTriggeredAgo(String time);

  /// No description provided for @reminderTimeWithRemaining.
  ///
  /// In en, this message translates to:
  /// **'{time} · {remaining}'**
  String reminderTimeWithRemaining(String time, String remaining);

  /// No description provided for @reminderRuleWithDelivery.
  ///
  /// In en, this message translates to:
  /// **'{summary} · {delivery}'**
  String reminderRuleWithDelivery(String summary, String delivery);

  /// No description provided for @reminderTimeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String reminderTimeMinutes(int minutes);

  /// No description provided for @reminderTimeHours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String reminderTimeHours(int hours);

  /// No description provided for @reminderTimeHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String reminderTimeHoursMinutes(int hours, int minutes);

  /// No description provided for @reminderStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get reminderStatusUpcoming;

  /// No description provided for @reminderStatusTriggered.
  ///
  /// In en, this message translates to:
  /// **'Triggered'**
  String get reminderStatusTriggered;

  /// No description provided for @reminderStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get reminderStatusMissed;

  /// No description provided for @reminderStatusDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get reminderStatusDismissed;

  /// No description provided for @reminderStatusSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Snoozed'**
  String get reminderStatusSnoozed;

  /// No description provided for @reminderStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get reminderStatusCompleted;

  /// No description provided for @reminderNextSummary.
  ///
  /// In en, this message translates to:
  /// **'Next: {time} · {remaining}'**
  String reminderNextSummary(String time, String remaining);

  /// No description provided for @reminderRingsIn.
  ///
  /// In en, this message translates to:
  /// **'Rings {remaining}'**
  String reminderRingsIn(String remaining);

  /// No description provided for @reminderPreviewTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get reminderPreviewTomorrow;

  /// No description provided for @reminderPreviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the exact reminder time…'**
  String get reminderPreviewLoading;

  /// No description provided for @reminderPrayerPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Exact prayer time is temporarily unavailable. Check your connection and prayer settings.'**
  String get reminderPrayerPreviewUnavailable;

  /// No description provided for @reminderBasicSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Basic setup'**
  String get reminderBasicSetupTitle;

  /// No description provided for @reminderBasicSetupDescription.
  ///
  /// In en, this message translates to:
  /// **'Start with these three basic permissions. Most phones work correctly after these are enabled.'**
  String get reminderBasicSetupDescription;

  /// No description provided for @reminderAdvancedTroubleshootingTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced troubleshooting'**
  String get reminderAdvancedTroubleshootingTitle;

  /// No description provided for @reminderAdvancedTroubleshootingDescription.
  ///
  /// In en, this message translates to:
  /// **'If reminders still do not work after the basic setup, check battery optimization and auto-start/background activity settings.'**
  String get reminderAdvancedTroubleshootingDescription;

  /// No description provided for @reminderAdvancedDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced diagnostics'**
  String get reminderAdvancedDiagnosticsTitle;

  /// No description provided for @reminderAdvancedDiagnosticsDescription.
  ///
  /// In en, this message translates to:
  /// **'Technical notification channels and native alarm checks for deeper troubleshooting.'**
  String get reminderAdvancedDiagnosticsDescription;

  /// No description provided for @remindersCustomGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminders'**
  String get remindersCustomGroupTitle;

  /// No description provided for @remindersHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersHeaderTitle;

  /// No description provided for @remindersHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set gentle notifications or strong alarms for prayer, amal, dhikr, and daily routines.'**
  String get remindersHeaderSubtitle;

  /// No description provided for @remindersQuickCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Create'**
  String get remindersQuickCreateTitle;

  /// No description provided for @reminderQuickActionPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get reminderQuickActionPrayer;

  /// No description provided for @reminderQuickActionDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get reminderQuickActionDaily;

  /// No description provided for @reminderQuickActionWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get reminderQuickActionWeekly;

  /// No description provided for @reminderQuickActionCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get reminderQuickActionCustom;

  /// No description provided for @reminderQuickActionStrongAlarm.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm'**
  String get reminderQuickActionStrongAlarm;

  /// No description provided for @remindersPrayerReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Reminder'**
  String get remindersPrayerReminderTitle;

  /// No description provided for @remindersPrayerReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow prayer times automatically.'**
  String get remindersPrayerReminderSubtitle;

  /// No description provided for @remindersDailyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Reminder'**
  String get remindersDailyReminderTitle;

  /// No description provided for @remindersDailyReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set a fixed time every day.'**
  String get remindersDailyReminderSubtitle;

  /// No description provided for @remindersWeeklyReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Reminder'**
  String get remindersWeeklyReminderTitle;

  /// No description provided for @remindersWeeklyReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat on selected weekdays.'**
  String get remindersWeeklyReminderSubtitle;

  /// No description provided for @remindersUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Reminders'**
  String get remindersUpcomingTitle;

  /// No description provided for @remindersNoUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'No upcoming reminders yet. Create your first reminder to stay consistent.'**
  String get remindersNoUpcomingTitle;

  /// No description provided for @remindersPrayerGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Reminders'**
  String get remindersPrayerGroupTitle;

  /// No description provided for @remindersDailyGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Reminders'**
  String get remindersDailyGroupTitle;

  /// No description provided for @remindersWeeklyGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Reminders'**
  String get remindersWeeklyGroupTitle;

  /// No description provided for @remindersOtherGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Other Reminders'**
  String get remindersOtherGroupTitle;

  /// No description provided for @upcomingPrayerRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Prayers'**
  String get upcomingPrayerRemindersTitle;

  /// No description provided for @upcomingAmalRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Amal Reminders'**
  String get upcomingAmalRemindersTitle;

  /// No description provided for @upcomingCustomRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Custom Reminders'**
  String get upcomingCustomRemindersTitle;

  /// No description provided for @upcomingPrayersAndAmalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Prayers & Amals'**
  String get upcomingPrayersAndAmalsTitle;

  /// No description provided for @prayerAndAmalRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer & Amal Reminders'**
  String get prayerAndAmalRemindersTitle;

  /// No description provided for @prayerAndAmalRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage the 5 prayers and 3 daily Amal reminders.'**
  String get prayerAndAmalRemindersSubtitle;

  /// No description provided for @customRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminders'**
  String get customRemindersTitle;

  /// No description provided for @customRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your personal reminders.'**
  String get customRemindersSubtitle;

  /// No description provided for @noCustomRemindersYet.
  ///
  /// In en, this message translates to:
  /// **'No custom reminders yet.'**
  String get noCustomRemindersYet;

  /// No description provided for @newCustomReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'New Custom Reminder'**
  String get newCustomReminderTitle;

  /// No description provided for @editCustomReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Custom Reminder'**
  String get editCustomReminderTitle;

  /// No description provided for @reminderDeliverySilentTitle.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get reminderDeliverySilentTitle;

  /// No description provided for @reminderDeliverySilentDescription.
  ///
  /// In en, this message translates to:
  /// **'Notification only, no sound.'**
  String get reminderDeliverySilentDescription;

  /// No description provided for @reminderDeliveryGentleTitle.
  ///
  /// In en, this message translates to:
  /// **'Gentle'**
  String get reminderDeliveryGentleTitle;

  /// No description provided for @reminderDeliveryGentleDescription.
  ///
  /// In en, this message translates to:
  /// **'Default notification sound.'**
  String get reminderDeliveryGentleDescription;

  /// No description provided for @reminderDeliveryFullScreenOptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Show as a full-screen alert'**
  String get reminderDeliveryFullScreenOptionTitle;

  /// No description provided for @reminderDeliveryFullScreenOptionDesc.
  ///
  /// In en, this message translates to:
  /// **'Shows over the lock screen. Whether the screen turns on is set in Settings.'**
  String get reminderDeliveryFullScreenOptionDesc;

  /// No description provided for @reminderDeliveryFullScreenLabel.
  ///
  /// In en, this message translates to:
  /// **'{style} · Full screen'**
  String reminderDeliveryFullScreenLabel(String style);

  /// No description provided for @reminderFullScreenSilentDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows over the lock screen without sound or vibration.'**
  String get reminderFullScreenSilentDescription;

  /// No description provided for @reminderFullScreenGentleDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows over the lock screen with one short sound.'**
  String get reminderFullScreenGentleDescription;

  /// No description provided for @reminderFullScreenPermissionWarning.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alert permission is off. A normal notification will be shown instead.'**
  String get reminderFullScreenPermissionWarning;

  /// No description provided for @reminderFullScreenTestButton.
  ///
  /// In en, this message translates to:
  /// **'Try on the lock screen (in 20 seconds)'**
  String get reminderFullScreenTestButton;

  /// No description provided for @reminderFullScreenPreviewButton.
  ///
  /// In en, this message translates to:
  /// **'See full-screen preview'**
  String get reminderFullScreenPreviewButton;

  /// No description provided for @reminderFullScreenPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview could not be opened.'**
  String get reminderFullScreenPreviewFailed;

  /// No description provided for @reminderSameMinuteWarning.
  ///
  /// In en, this message translates to:
  /// **'Another reminder is set for this time: {names}. Only one of them will make a sound.'**
  String reminderSameMinuteWarning(String names);

  /// No description provided for @reminderSameMinuteMoveFive.
  ///
  /// In en, this message translates to:
  /// **'5 min later'**
  String get reminderSameMinuteMoveFive;

  /// No description provided for @reminderFullScreenTestScheduled.
  ///
  /// In en, this message translates to:
  /// **'Test set for 20 seconds from now. Lock the phone and turn the screen off.'**
  String get reminderFullScreenTestScheduled;

  /// No description provided for @reminderFullScreenTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The full-screen test could not be set. Check notification permission.'**
  String get reminderFullScreenTestFailed;

  /// No description provided for @reminderFullScreenSnoozeAction.
  ///
  /// In en, this message translates to:
  /// **'Remind in 10 minutes'**
  String get reminderFullScreenSnoozeAction;

  /// No description provided for @reminderFullScreenOpenAppAction.
  ///
  /// In en, this message translates to:
  /// **'Open app'**
  String get reminderFullScreenOpenAppAction;

  /// No description provided for @fullScreenReminderSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Full-screen reminders'**
  String get fullScreenReminderSettingsTitle;

  /// No description provided for @fullScreenReminderSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How Silent/Gentle full-screen reminders appear on the lock screen.'**
  String get fullScreenReminderSettingsSubtitle;

  /// No description provided for @fullScreenWakeScreenOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn the screen on'**
  String get fullScreenWakeScreenOnTitle;

  /// No description provided for @fullScreenWakeScreenOnDesc.
  ///
  /// In en, this message translates to:
  /// **'At reminder time the screen turns on by itself and shows the reminder over the lock screen.'**
  String get fullScreenWakeScreenOnDesc;

  /// No description provided for @fullScreenWakeScreenOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen off'**
  String get fullScreenWakeScreenOffTitle;

  /// No description provided for @fullScreenWakeScreenOffDesc.
  ///
  /// In en, this message translates to:
  /// **'The screen stays off. The reminder is waiting the next time you turn the screen on.'**
  String get fullScreenWakeScreenOffDesc;

  /// No description provided for @fullScreenPermissionOff.
  ///
  /// In en, this message translates to:
  /// **'Full-screen permission is off. Reminders will come as normal notifications.'**
  String get fullScreenPermissionOff;

  /// No description provided for @fullScreenPermissionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get fullScreenPermissionOpenSettings;

  /// No description provided for @fullScreenTestReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Test reminder'**
  String get fullScreenTestReminderTitle;

  /// No description provided for @fullScreenTestReminderBody.
  ///
  /// In en, this message translates to:
  /// **'This is how a full-screen reminder looks.'**
  String get fullScreenTestReminderBody;

  /// No description provided for @reminderDeliveryStrongTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm'**
  String get reminderDeliveryStrongTitle;

  /// No description provided for @reminderDeliveryStrongDescription.
  ///
  /// In en, this message translates to:
  /// **'Rings with vibration and alarm screen.'**
  String get reminderDeliveryStrongDescription;

  /// No description provided for @reminderStrongReliabilityWarning.
  ///
  /// In en, this message translates to:
  /// **'Some settings need attention for reliable strong alarms.'**
  String get reminderStrongReliabilityWarning;

  /// No description provided for @reminderReviewReliability.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reminderReviewReliability;

  /// No description provided for @reminderPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get reminderPreviewTitle;

  /// No description provided for @reminderCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Reminder'**
  String get reminderCreateTitle;

  /// No description provided for @reminderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Reminder'**
  String get reminderEditTitle;

  /// No description provided for @reminderCreateButton.
  ///
  /// In en, this message translates to:
  /// **'Create Reminder'**
  String get reminderCreateButton;

  /// No description provided for @reminderSaveChangesButton.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get reminderSaveChangesButton;

  /// No description provided for @r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8.
  ///
  /// In en, this message translates to:
  /// **'Recommended settings need attention'**
  String get r9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8;

  /// No description provided for @reminderTypeLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Type locked'**
  String get reminderTypeLockedTitle;

  /// No description provided for @reminderTypeLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Reminder type cannot be changed while editing. Create a new reminder for a different type.'**
  String get reminderTypeLockedMessage;

  /// No description provided for @reminderPrayerTimingTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer timing'**
  String get reminderPrayerTimingTitle;

  /// No description provided for @reminderOffsetMinutesTitle.
  ///
  /// In en, this message translates to:
  /// **'Offset minutes'**
  String get reminderOffsetMinutesTitle;

  /// No description provided for @reminderSnoozeMinutes.
  ///
  /// In en, this message translates to:
  /// **'Snooze {minutes} min'**
  String reminderSnoozeMinutes(int minutes);

  /// No description provided for @reminderSnoozeDurationTitle.
  ///
  /// In en, this message translates to:
  /// **'Snooze duration'**
  String get reminderSnoozeDurationTitle;

  /// No description provided for @reminderRingtoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Ringtone'**
  String get reminderRingtoneTitle;

  /// No description provided for @ringtoneDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get ringtoneDefault;

  /// No description provided for @ringtoneBeep.
  ///
  /// In en, this message translates to:
  /// **'Beep Beep'**
  String get ringtoneBeep;

  /// No description provided for @ringtoneAzan.
  ///
  /// In en, this message translates to:
  /// **'Azan'**
  String get ringtoneAzan;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address and we\'ll send you a link to reset your password.'**
  String get resetPasswordSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check Your Inbox'**
  String get resetLinkSentTitle;

  /// No description provided for @resetLinkSentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We have sent a password reset link to your email address. Please check your inbox and spam folder.'**
  String get resetLinkSentSubtitle;

  /// No description provided for @updatePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Create New Password'**
  String get updatePasswordTitle;

  /// No description provided for @updatePasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your new password must be different from previous used passwords.'**
  String get updatePasswordSubtitle;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @updatePasswordBtn.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePasswordBtn;

  /// No description provided for @passwordUpdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Password Updated'**
  String get passwordUpdatedTitle;

  /// No description provided for @passwordUpdatedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed successfully.'**
  String get passwordUpdatedSubtitle;

  /// No description provided for @authErrorPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authErrorPasswordsDoNotMatch;

  /// No description provided for @reminderAlarmFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminderAlarmFallbackTitle;

  /// No description provided for @reminderAlarmFallbackMessage.
  ///
  /// In en, this message translates to:
  /// **'It\'s time for a reminder.'**
  String get reminderAlarmFallbackMessage;

  /// No description provided for @reminderAlarmDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss Alarm'**
  String get reminderAlarmDismiss;

  /// No description provided for @reminderAlarmSnooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze Alarm'**
  String get reminderAlarmSnooze;

  /// No description provided for @widgetFardCompactAction.
  ///
  /// In en, this message translates to:
  /// **'I prayed'**
  String get widgetFardCompactAction;

  /// No description provided for @widgetFardCompactCompleted.
  ///
  /// In en, this message translates to:
  /// **'Fard ✓'**
  String get widgetFardCompactCompleted;

  /// No description provided for @widgetOpenPrayerCompact.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer'**
  String get widgetOpenPrayerCompact;

  /// No description provided for @widgetNextCompact.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get widgetNextCompact;

  /// No description provided for @widgetRowFard.
  ///
  /// In en, this message translates to:
  /// **'FARD:'**
  String get widgetRowFard;

  /// No description provided for @routineWidgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s routine'**
  String get routineWidgetTitle;

  /// No description provided for @routineWidgetNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get routineWidgetNow;

  /// No description provided for @routineWidgetEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in today\'s routine'**
  String get routineWidgetEmpty;

  /// No description provided for @widgetRowExtra.
  ///
  /// In en, this message translates to:
  /// **'EXTRA:'**
  String get widgetRowExtra;

  /// No description provided for @widgetRowMissed.
  ///
  /// In en, this message translates to:
  /// **'MISSED:'**
  String get widgetRowMissed;

  /// No description provided for @widgetFardJamaahShort.
  ///
  /// In en, this message translates to:
  /// **'J'**
  String get widgetFardJamaahShort;

  /// No description provided for @widgetFardAwalShort.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get widgetFardAwalShort;

  /// No description provided for @widgetFardLateShort.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get widgetFardLateShort;

  /// No description provided for @widgetMarkFard.
  ///
  /// In en, this message translates to:
  /// **'Mark Fard'**
  String get widgetMarkFard;

  /// No description provided for @widgetFardDone.
  ///
  /// In en, this message translates to:
  /// **'Fard Done ✓'**
  String get widgetFardDone;

  /// No description provided for @widgetBeforeShort.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get widgetBeforeShort;

  /// No description provided for @widgetAfterShort.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get widgetAfterShort;

  /// No description provided for @widgetWitrShort.
  ///
  /// In en, this message translates to:
  /// **'Witr'**
  String get widgetWitrShort;

  /// No description provided for @widgetTimeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining {time}'**
  String widgetTimeRemaining(String time);

  /// No description provided for @widgetTimeRemainingPrefix.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get widgetTimeRemainingPrefix;

  /// No description provided for @homeSmartPrayerEndingTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayerName} time is almost ending'**
  String homeSmartPrayerEndingTitle(String prayerName);

  /// No description provided for @homeSmartPrayerEndingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark your prayer before the time ends.'**
  String get homeSmartPrayerEndingSubtitle;

  /// No description provided for @homeSmartPrayerEndingReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because the current prayer window is close to ending.'**
  String get homeSmartPrayerEndingReason;

  /// No description provided for @homeSmartPrayerWindowRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your {routineSlotLabel} routine'**
  String homeSmartPrayerWindowRoutineTitle(String routineSlotLabel);

  /// No description provided for @homeSmartPrayerWindowRoutineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} is still pending.'**
  String homeSmartPrayerWindowRoutineSubtitle(String itemName);

  /// No description provided for @homeSmar9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8.
  ///
  /// In en, this message translates to:
  /// **'This appears because this routine matches the current prayer time.'**
  String get homeSmar9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8;

  /// No description provided for @homeSmartPostPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue after your prayer'**
  String get homeSmartPostPrayerTitle;

  /// No description provided for @homeSmartPostPrayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} is still pending.'**
  String homeSmartPostPrayerSubtitle(String itemName);

  /// No description provided for @homeSmartPostPrayerReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because you recently completed {prayerName}.'**
  String homeSmartPostPrayerReason(String prayerName);

  /// No description provided for @homeSmartRoutineSlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Your {routineSlotLabel} routine is pending'**
  String homeSmartRoutineSlotTitle(String routineSlotLabel);

  /// No description provided for @homeSmartRoutineSlotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} is still incomplete.'**
  String homeSmartRoutineSlotSubtitle(String itemName);

  /// No description provided for @homeSmartRoutineSlotReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because this routine fits the current time.'**
  String get homeSmartRoutineSlotReason;

  /// No description provided for @homeSmartDayEndingTitle.
  ///
  /// In en, this message translates to:
  /// **'One small step before the day ends'**
  String get homeSmartDayEndingTitle;

  /// No description provided for @homeSmartDayEndingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} is still pending.'**
  String homeSmartDayEndingSubtitle(String itemName);

  /// No description provided for @homeSmartDayEndingReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because the day is close to ending.'**
  String get homeSmartDayEndingReason;

  /// No description provided for @homeSmartCompleteNowAction.
  ///
  /// In en, this message translates to:
  /// **'Complete now'**
  String get homeSmartCompleteNowAction;

  /// No description provided for @homeSmartLowEffortTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with one small action'**
  String get homeSmartLowEffortTitle;

  /// No description provided for @homeSmartLowEffortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} can keep today moving.'**
  String homeSmartLowEffortSubtitle(String itemName);

  /// No description provided for @homeSmartLowEffortReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because several items are pending and this one is easy to start.'**
  String get homeSmartLowEffortReason;

  /// No description provided for @homeSmartAdaptiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Your next best action'**
  String get homeSmartAdaptiveTitle;

  /// No description provided for @homeSmartAdaptiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{itemName} is still pending.'**
  String homeSmartAdaptiveSubtitle(String itemName);

  /// No description provided for @homeSmartAdaptiveReason.
  ///
  /// In en, this message translates to:
  /// **'This appears based on today\'s current progress.'**
  String get homeSmartAdaptiveReason;

  /// No description provided for @homeSmartSilentSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Your main routine is complete today'**
  String get homeSmartSilentSuccessTitle;

  /// No description provided for @homeSmartSilentSuccessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You are on track for today.'**
  String get homeSmartSilentSuccessSubtitle;

  /// No description provided for @homeSmartSilentSuccessReason.
  ///
  /// In en, this message translates to:
  /// **'This appears because your main tracked items are completed.'**
  String get homeSmartSilentSuccessReason;

  /// No description provided for @routineSlotAfterIsha.
  ///
  /// In en, this message translates to:
  /// **'After Isha'**
  String get routineSlotAfterIsha;

  /// No description provided for @routineSlotCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get routineSlotCustom;

  /// No description provided for @reminderChannelSoftName.
  ///
  /// In en, this message translates to:
  /// **'Soft Reminders'**
  String get reminderChannelSoftName;

  /// No description provided for @reminderChannelSoftDescription.
  ///
  /// In en, this message translates to:
  /// **'Quiet reminder notifications without sound.'**
  String get reminderChannelSoftDescription;

  /// No description provided for @reminderChannelGentleName.
  ///
  /// In en, this message translates to:
  /// **'Gentle Reminders'**
  String get reminderChannelGentleName;

  /// No description provided for @reminderChannelGentleDescription.
  ///
  /// In en, this message translates to:
  /// **'Daily reminders with the device notification sound.'**
  String get reminderChannelGentleDescription;

  /// No description provided for @reminderChannelFullScreenSilentName.
  ///
  /// In en, this message translates to:
  /// **'Silent Full-Screen Reminders'**
  String get reminderChannelFullScreenSilentName;

  /// No description provided for @reminderChannelFullScreenSilentDescription.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen reminders without sound or vibration.'**
  String get reminderChannelFullScreenSilentDescription;

  /// No description provided for @reminderChannelFullScreenGentleName.
  ///
  /// In en, this message translates to:
  /// **'Gentle Full-Screen Reminders'**
  String get reminderChannelFullScreenGentleName;

  /// No description provided for @reminderChannelFullScreenGentleDescription.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen reminders with one short sound.'**
  String get reminderChannelFullScreenGentleDescription;

  /// No description provided for @reminderChannelPrayerName.
  ///
  /// In en, this message translates to:
  /// **'Prayer Alerts'**
  String get reminderChannelPrayerName;

  /// No description provided for @reminderChannelPrayerDescription.
  ///
  /// In en, this message translates to:
  /// **'Prayer-time reminder notifications with the device notification sound.'**
  String get reminderChannelPrayerDescription;

  /// No description provided for @reminderChannelStrongServiceName.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Service'**
  String get reminderChannelStrongServiceName;

  /// No description provided for @reminderChannelStrongServiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Keeps the full-screen strong alarm visible while the alarm service plays sound.'**
  String get reminderChannelStrongServiceDescription;

  /// No description provided for @reminderChannelStrongFallbackName.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Fallback'**
  String get reminderChannelStrongFallbackName;

  /// No description provided for @reminderChannelStrongFallbackDescription.
  ///
  /// In en, this message translates to:
  /// **'Audible fallback notifications if native strong alarm scheduling cannot be used.'**
  String get reminderChannelStrongFallbackDescription;

  /// No description provided for @reminderChannelAzkarName.
  ///
  /// In en, this message translates to:
  /// **'Azkar Reminders'**
  String get reminderChannelAzkarName;

  /// No description provided for @reminderChannelAzkarDescription.
  ///
  /// In en, this message translates to:
  /// **'Azkar reminder notifications with the device notification sound.'**
  String get reminderChannelAzkarDescription;

  /// No description provided for @reminderChannelJamaahName.
  ///
  /// In en, this message translates to:
  /// **'Jamaah Alerts'**
  String get reminderChannelJamaahName;

  /// No description provided for @reminderChannelJamaahDescription.
  ///
  /// In en, this message translates to:
  /// **'Jamaah reminder notifications with the device notification sound.'**
  String get reminderChannelJamaahDescription;

  /// No description provided for @cloudBackupAndSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup & Sync'**
  String get cloudBackupAndSync;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get displayName;

  /// No description provided for @displayNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get displayNameHint;

  /// No description provided for @accountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Account Mismatch'**
  String get accountMismatch;

  /// No description provided for @continueLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Continue local-only'**
  String get continueLocalOnly;

  /// No description provided for @deviceAlreadyLinked.
  ///
  /// In en, this message translates to:
  /// **'This device is already linked to a different cloud account.'**
  String get deviceAlreadyLinked;

  /// No description provided for @authErrorTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many email attempts. Please wait before trying again.'**
  String get authErrorTooManyAttempts;

  /// No description provided for @authErrorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Please verify your email before signing in.'**
  String get authErrorEmailNotConfirmed;

  /// No description provided for @authErrorOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'This verification link has expired. Please request a new email.'**
  String get authErrorOtpExpired;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'The email and password don\'t match an account.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorUserAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists. Please sign in instead.'**
  String get authErrorUserAlreadyExists;

  /// No description provided for @authErrorNetworkFailure.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your connection and try again.'**
  String get authErrorNetworkFailure;

  /// No description provided for @authErrorMissingConfig.
  ///
  /// In en, this message translates to:
  /// **'Cloud sign-in is not configured for this build.'**
  String get authErrorMissingConfig;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orUseEmailInstead.
  ///
  /// In en, this message translates to:
  /// **'or use email'**
  String get orUseEmailInstead;

  /// No description provided for @authErrorGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in isn\'t available right now. Please use email instead.'**
  String get authErrorGoogleUnavailable;

  /// No description provided for @authErrorGoogleFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in with Google. Check your internet and try again.'**
  String get authErrorGoogleFailed;

  /// No description provided for @authErrorInvalidConfig.
  ///
  /// In en, this message translates to:
  /// **'Cloud sign-in configuration is invalid. Please contact support.'**
  String get authErrorInvalidConfig;

  /// No description provided for @authErrorLocalSetupFailure.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong with local account setup. Please restart the app or contact support.'**
  String get authErrorLocalSetupFailure;

  /// No description provided for @authErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again later.'**
  String get authErrorUnknown;

  /// No description provided for @authErrorCloudUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach cloud service. Please try again later.'**
  String get authErrorCloudUnavailable;

  /// No description provided for @authErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'Could not reach cloud service. Please try again later.'**
  String get authErrorTimeout;

  /// No description provided for @authErrorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please try again later.'**
  String get authErrorTooManyRequests;

  /// No description provided for @authErrorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak. Use at least 8 characters with lowercase, uppercase, a number, and a symbol.'**
  String get authErrorWeakPassword;

  /// No description provided for @authErrorSamePassword.
  ///
  /// In en, this message translates to:
  /// **'New password should be different from the old password.'**
  String get authErrorSamePassword;

  /// No description provided for @signUpEmailConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'Account created. Please check your email and confirm it before signing in.'**
  String get signUpEmailConfirmationRequired;

  /// No description provided for @validationNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter your display name.'**
  String get validationNameEmpty;

  /// No description provided for @validationEmailEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an email address.'**
  String get validationEmailEmpty;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password.'**
  String get validationPasswordEmpty;

  /// No description provided for @validationPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 12 characters'**
  String get validationPasswordLength;

  /// No description provided for @validationPasswordLetter.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one letter'**
  String get validationPasswordLetter;

  /// No description provided for @validationPasswordLowercase.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one lowercase letter'**
  String get validationPasswordLowercase;

  /// No description provided for @validationPasswordUppercase.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one uppercase letter'**
  String get validationPasswordUppercase;

  /// No description provided for @validationPasswordDigit.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one digit'**
  String get validationPasswordDigit;

  /// No description provided for @validationPasswordSymbol.
  ///
  /// In en, this message translates to:
  /// **'Password must contain at least one symbol'**
  String get validationPasswordSymbol;

  /// No description provided for @passwordRuleLength.
  ///
  /// In en, this message translates to:
  /// **'12+ characters'**
  String get passwordRuleLength;

  /// No description provided for @passwordRuleLetter.
  ///
  /// In en, this message translates to:
  /// **'Contains a letter'**
  String get passwordRuleLetter;

  /// No description provided for @passwordRuleLowercase.
  ///
  /// In en, this message translates to:
  /// **'Contains a lowercase letter'**
  String get passwordRuleLowercase;

  /// No description provided for @passwordRuleUppercase.
  ///
  /// In en, this message translates to:
  /// **'Contains an uppercase letter'**
  String get passwordRuleUppercase;

  /// No description provided for @passwordRuleNumber.
  ///
  /// In en, this message translates to:
  /// **'Contains a number'**
  String get passwordRuleNumber;

  /// No description provided for @passwordRuleSymbol.
  ///
  /// In en, this message translates to:
  /// **'Contains a symbol'**
  String get passwordRuleSymbol;

  /// No description provided for @todayAmal.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Amal'**
  String get todayAmal;

  /// No description provided for @itemsPlannedToday.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 item planned today} other{{total} items planned today}}'**
  String itemsPlannedToday(int total);

  /// No description provided for @streak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streak;

  /// No description provided for @homeShowcaseTodayPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s Prayer'**
  String get homeShowcaseTodayPrayerTitle;

  /// No description provided for @homeShowcaseTodayPrayerDescription.
  ///
  /// In en, this message translates to:
  /// **'See the current prayer and next prayer time.'**
  String get homeShowcaseTodayPrayerDescription;

  /// No description provided for @homeShowcaseNextBestActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Next Best Action'**
  String get homeShowcaseNextBestActionTitle;

  /// No description provided for @homeShowcaseNextBestActionDescription.
  ///
  /// In en, this message translates to:
  /// **'This card suggests what to do next based on your prayer time, reminders, and daily progress.'**
  String get homeShowcaseNextBestActionDescription;

  /// No description provided for @homeShowcaseTodayProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s Progress'**
  String get homeShowcaseTodayProgressTitle;

  /// No description provided for @homeShowcaseTodayProgressDescription.
  ///
  /// In en, this message translates to:
  /// **'Track your daily amal, dhikr, and prayer completion at a glance.'**
  String get homeShowcaseTodayProgressDescription;

  /// No description provided for @homeShowcaseQuickActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get homeShowcaseQuickActionsTitle;

  /// No description provided for @homeShowcaseQuickActionsDescription.
  ///
  /// In en, this message translates to:
  /// **'Jump quickly to the most important tracking sections from here.'**
  String get homeShowcaseQuickActionsDescription;

  /// No description provided for @showcaseSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get showcaseSkip;

  /// No description provided for @showcasePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get showcasePrevious;

  /// No description provided for @showcaseNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get showcaseNext;

  /// No description provided for @showcaseDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get showcaseDone;

  /// No description provided for @showcaseClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get showcaseClose;

  /// No description provided for @showcaseProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{currentStep} of {totalSteps}'**
  String showcaseProgressLabel(int currentStep, int totalSteps);

  /// No description provided for @settingsAppGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'App Guide'**
  String get settingsAppGuideTitle;

  /// No description provided for @settingsAppGuideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replay helpful walkthroughs anytime.'**
  String get settingsAppGuideSubtitle;

  /// No description provided for @settingsReplayHomeGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Home guide'**
  String get settingsReplayHomeGuide;

  /// No description provided for @settingsResetAllGuides.
  ///
  /// In en, this message translates to:
  /// **'Reset all guides'**
  String get settingsResetAllGuides;

  /// No description provided for @settingsGuidesResetMessage.
  ///
  /// In en, this message translates to:
  /// **'All guides have been reset.'**
  String get settingsGuidesResetMessage;

  /// No description provided for @settingsHomeGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Home guide will replay when you return to Home.'**
  String get settingsHomeGuideReplayQueued;

  /// No description provided for @prayerShowcasePrayerTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Times'**
  String get prayerShowcasePrayerTimesTitle;

  /// No description provided for @prayerShowcasePrayerTimesDesc.
  ///
  /// In en, this message translates to:
  /// **'See today’s prayer times, current waqt, and upcoming prayer from here.'**
  String get prayerShowcasePrayerTimesDesc;

  /// No description provided for @prayerShowcaseTrackPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Track Prayer'**
  String get prayerShowcaseTrackPrayerTitle;

  /// No description provided for @prayerShowcaseTrackPrayerDesc.
  ///
  /// In en, this message translates to:
  /// **'Mark your prayer status such as prayed, jamaah, early, late, or missed.'**
  String get prayerShowcaseTrackPrayerDesc;

  /// No description provided for @prayerShowcaseMissedPrayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Missed Prayers'**
  String get prayerShowcaseMissedPrayersTitle;

  /// No description provided for @prayerShowcaseMissedPrayersDesc.
  ///
  /// In en, this message translates to:
  /// **'Review and manage missed prayers so your kaza tracking stays organized.'**
  String get prayerShowcaseMissedPrayersDesc;

  /// No description provided for @prayerShowcasePrayerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Settings'**
  String get prayerShowcasePrayerSettingsTitle;

  /// No description provided for @prayerShowcasePrayerSettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Update location, calculation method, madhhab, and prayer time preferences.'**
  String get prayerShowcasePrayerSettingsDesc;

  /// No description provided for @showcaseKazaWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Kaza Manager'**
  String get showcaseKazaWelcomeTitle;

  /// No description provided for @showcaseKazaWelcomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your missed prayers and lifetime kaza here.'**
  String get showcaseKazaWelcomeDesc;

  /// No description provided for @showcaseKazaTabsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent vs Lifetime'**
  String get showcaseKazaTabsTitle;

  /// No description provided for @showcaseKazaTabsDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch between recent missed prayers and your lifetime kaza.'**
  String get showcaseKazaTabsDesc;

  /// No description provided for @showcaseKazaSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaza Summary'**
  String get showcaseKazaSummaryTitle;

  /// No description provided for @showcaseKazaSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'View your overall progress and remaining Kazas.'**
  String get showcaseKazaSummaryDesc;

  /// No description provided for @showcaseKazaCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Kaza Calendar'**
  String get showcaseKazaCalendarTitle;

  /// No description provided for @showcaseKazaCalendarDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap on any past date to mark prayers as Kaza or completed.'**
  String get showcaseKazaCalendarDesc;

  /// No description provided for @showcaseKazaLifetimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Lifetime Kaza'**
  String get showcaseKazaLifetimeTitle;

  /// No description provided for @showcaseKazaLifetimeDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch to this tab to manage older Kazas that you missed years ago.'**
  String get showcaseKazaLifetimeDesc;

  /// No description provided for @prayerShowcaseScoringInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Scoring System'**
  String get prayerShowcaseScoringInfoTitle;

  /// No description provided for @prayerShowcaseScoringInfoDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap here to see how points are calculated for Jamaah, Awal, and Kaza.'**
  String get prayerShowcaseScoringInfoDesc;

  /// No description provided for @settingsReplayPrayerGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Prayer guide'**
  String get settingsReplayPrayerGuide;

  /// No description provided for @settingsPrayerGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Prayer guide will replay when you return to Prayer.'**
  String get settingsPrayerGuideReplayQueued;

  /// No description provided for @amalShowcaseProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Amal Progress'**
  String get amalShowcaseProgressTitle;

  /// No description provided for @amalShowcaseProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your daily Islamic habits and see your completion rate.'**
  String get amalShowcaseProgressDesc;

  /// No description provided for @amalShowcaseCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Category Filters'**
  String get amalShowcaseCategoryTitle;

  /// No description provided for @amalShowcaseCategoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Filter your list by category, like Nafl prayer, Quran or Dua.'**
  String get amalShowcaseCategoryDesc;

  /// No description provided for @amalShowcaseFabTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Custom Amal'**
  String get amalShowcaseFabTitle;

  /// No description provided for @amalShowcaseFabDesc.
  ///
  /// In en, this message translates to:
  /// **'Create new daily habits or pick from our curated presets.'**
  String get amalShowcaseFabDesc;

  /// No description provided for @amalShowcasePresetAmalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Everyday Amals Filled'**
  String get amalShowcasePresetAmalsTitle;

  /// No description provided for @amalShowcasePresetAmalsDesc.
  ///
  /// In en, this message translates to:
  /// **'The amals of the template you picked are already here, each at its routine time. Change or remove them any time.'**
  String get amalShowcasePresetAmalsDesc;

  /// No description provided for @amalShowcaseInitialProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark an amal done'**
  String get amalShowcaseInitialProgressTitle;

  /// No description provided for @amalShowcaseInitialProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap the tick on a card to mark an amal done; today\'s progress goes up at once.'**
  String get amalShowcaseInitialProgressDesc;

  /// No description provided for @amalShowcaseRoutineLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked to Routines'**
  String get amalShowcaseRoutineLinkedTitle;

  /// No description provided for @amalShowcaseRoutineLinkedDesc.
  ///
  /// In en, this message translates to:
  /// **'The time chips on a card (like After Fajr) show where the amal sits in your routine; the Routine page shows it there too.'**
  String get amalShowcaseRoutineLinkedDesc;

  /// No description provided for @amalShowcaseSilentRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get amalShowcaseSilentRemindersTitle;

  /// No description provided for @amalShowcaseSilentRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'To be reminded of an amal, pick \"Reminder\" from the card\'s ⋮ menu.'**
  String get amalShowcaseSilentRemindersDesc;

  /// No description provided for @settingsReplayAmalGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Amal guide'**
  String get settingsReplayAmalGuide;

  /// No description provided for @settingsAmalGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Amal guide will replay when you return to Amal.'**
  String get settingsAmalGuideReplayQueued;

  /// No description provided for @dhikrShowcaseProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Progress'**
  String get dhikrShowcaseProgressTitle;

  /// No description provided for @dhikrShowcaseProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your overall Dhikr completions and targets.'**
  String get dhikrShowcaseProgressDesc;

  /// No description provided for @dhikrShowcaseTasbihTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasbih Counter'**
  String get dhikrShowcaseTasbihTitle;

  /// No description provided for @dhikrShowcaseTasbihDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap the big counter to count. With a time picked, it shows that time\'s count (like \"of 33 this time\"), with today\'s total below.'**
  String get dhikrShowcaseTasbihDesc;

  /// No description provided for @dhikrShowcaseFabTitle.
  ///
  /// In en, this message translates to:
  /// **'Add New Dhikr'**
  String get dhikrShowcaseFabTitle;

  /// No description provided for @dhikrShowcaseFabDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a custom Dhikr or choose from presets.'**
  String get dhikrShowcaseFabDesc;

  /// No description provided for @dhikrShowcasePresetDhikrsTitle.
  ///
  /// In en, this message translates to:
  /// **'Everyday Dhikr Pre-filled'**
  String get dhikrShowcasePresetDhikrsTitle;

  /// No description provided for @dhikrShowcasePresetDhikrsDesc.
  ///
  /// In en, this message translates to:
  /// **'We pre-filled your list with essential Dhikr items. You can swipe left and right to browse all items, and tap on any card to select it and update the active counter below!'**
  String get dhikrShowcasePresetDhikrsDesc;

  /// No description provided for @dhikrShowcaseInitialProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Where a count goes'**
  String get dhikrShowcaseInitialProgressTitle;

  /// No description provided for @dhikrShowcaseInitialProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'For a dhikr in your routine, \"+\" counts into the time running now. When that time is full the app tells you; nothing spills into another time. Pick a time from the chips above to count there.'**
  String get dhikrShowcaseInitialProgressDesc;

  /// No description provided for @dhikrShowcaseRoutineLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked to Routines'**
  String get dhikrShowcaseRoutineLinkedTitle;

  /// No description provided for @dhikrShowcaseRoutineLinkedDesc.
  ///
  /// In en, this message translates to:
  /// **'The time chips on a card (like After Fajr, After Asr) show which routine times the dhikr is in; the Routine page shows it there too.'**
  String get dhikrShowcaseRoutineLinkedDesc;

  /// No description provided for @dhikrShowcaseSilentRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Reminders'**
  String get dhikrShowcaseSilentRemindersTitle;

  /// No description provided for @dhikrShowcaseSilentRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'\"Recited\" on a Durood or Istighfar reminder is counted here by itself. For other dhikr, set a reminder from the card\'s ⋮ menu.'**
  String get dhikrShowcaseSilentRemindersDesc;

  /// No description provided for @settingsReplayDhikrGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Dhikr guide'**
  String get settingsReplayDhikrGuide;

  /// No description provided for @settingsDhikrGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Dhikr guide will replay when you return to Dhikr.'**
  String get settingsDhikrGuideReplayQueued;

  /// No description provided for @readingShowcaseProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Focus'**
  String get readingShowcaseProgressTitle;

  /// No description provided for @readingShowcaseProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Monitor your Quran, Hadith, and Islamic book reading progress.'**
  String get readingShowcaseProgressDesc;

  /// No description provided for @readingShowcaseFabTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Reading Plan'**
  String get readingShowcaseFabTitle;

  /// No description provided for @readingShowcaseFabDesc.
  ///
  /// In en, this message translates to:
  /// **'Set up new daily reading targets and milestones.'**
  String get readingShowcaseFabDesc;

  /// No description provided for @readingShowcasePresetReadingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Everyday Reading Pre-filled'**
  String get readingShowcasePresetReadingsTitle;

  /// No description provided for @readingShowcasePresetReadingsDesc.
  ///
  /// In en, this message translates to:
  /// **'We pre-filled your list with Quran, Hadith, and Tafsir study goals to keep you connected with Islamic knowledge daily.'**
  String get readingShowcasePresetReadingsDesc;

  /// No description provided for @readingShowcaseInitialProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Track Study Progress'**
  String get readingShowcaseInitialProgressTitle;

  /// No description provided for @readingShowcaseInitialProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'To show how progress tracking works, we pre-marked Tafsir as 10/10 min Completed, and Quran as 5/10 min Completed today!'**
  String get readingShowcaseInitialProgressDesc;

  /// No description provided for @readingShowcaseRoutineLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked to Routines'**
  String get readingShowcaseRoutineLinkedTitle;

  /// No description provided for @readingShowcaseRoutineLinkedDesc.
  ///
  /// In en, this message translates to:
  /// **'These reading goals are mapped to specific routine slots (e.g. Fajr, Asr, Sleep) and will show up in your Routines tab.'**
  String get readingShowcaseRoutineLinkedDesc;

  /// No description provided for @readingShowcaseSilentRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Reminders'**
  String get readingShowcaseSilentRemindersTitle;

  /// No description provided for @readingShowcaseSilentRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'We scheduled silent, non-intrusive reminders (like Quran at 6:30 AM) to prompt you to read daily.'**
  String get readingShowcaseSilentRemindersDesc;

  /// No description provided for @settingsReplayReadingGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Reading guide'**
  String get settingsReplayReadingGuide;

  /// No description provided for @settingsReadingGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Reading guide will replay when you return to Reading.'**
  String get settingsReadingGuideReplayQueued;

  /// No description provided for @duaShowcaseSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua Library Search'**
  String get duaShowcaseSearchTitle;

  /// No description provided for @duaShowcaseSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Search across all collections or use quick emotional tags to find what you need instantly.'**
  String get duaShowcaseSearchDesc;

  /// No description provided for @duaShowcaseLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua Collections'**
  String get duaShowcaseLibraryTitle;

  /// No description provided for @duaShowcaseLibraryDesc.
  ///
  /// In en, this message translates to:
  /// **'Browse through comprehensive, authentic dua books and collections like Hisnul Muslim.'**
  String get duaShowcaseLibraryDesc;

  /// No description provided for @settingsReplayDuaGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Dua guide'**
  String get settingsReplayDuaGuide;

  /// No description provided for @settingsDuaGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Dua guide will replay when you return to Dua.'**
  String get settingsDuaGuideReplayQueued;

  /// No description provided for @remindersShowcaseTabsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Hub Tabs'**
  String get remindersShowcaseTabsTitle;

  /// No description provided for @remindersShowcaseTabsDesc.
  ///
  /// In en, this message translates to:
  /// **'Navigate between Today\'s schedule, Manage your reminder alarms & presets, and Setup permissions.'**
  String get remindersShowcaseTabsDesc;

  /// No description provided for @remindersShowcaseTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Schedule & Focus'**
  String get remindersShowcaseTimelineTitle;

  /// No description provided for @remindersShowcaseTimelineDesc.
  ///
  /// In en, this message translates to:
  /// **'Stay focused on your immediate next reminder and track your completed and upcoming alerts for today.'**
  String get remindersShowcaseTimelineDesc;

  /// No description provided for @remindersShowcasePresetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended Presets'**
  String get remindersShowcasePresetsTitle;

  /// No description provided for @remindersShowcasePresetsDesc.
  ///
  /// In en, this message translates to:
  /// **'Easily activate 1-tap presets for Tahajjud, Surah Waqiah, Surah Yasin, Surah Mulk, and daily routines.'**
  String get remindersShowcasePresetsDesc;

  /// No description provided for @remindersShowcaseCoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Default Core Reminders'**
  String get remindersShowcaseCoreTitle;

  /// No description provided for @remindersShowcaseCoreDesc.
  ///
  /// In en, this message translates to:
  /// **'8 essential reminders are turned ON by default. Tap any reminder to customize its schedule or turn it off as you wish.'**
  String get remindersShowcaseCoreDesc;

  /// No description provided for @remindersShowcaseStrongAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Delivery Modes'**
  String get remindersShowcaseStrongAlarmTitle;

  /// No description provided for @remindersShowcaseStrongAlarmDesc.
  ///
  /// In en, this message translates to:
  /// **'Open a reminder group to review its reminders and choose the appropriate delivery mode, including Strong Alarm where supported.'**
  String get remindersShowcaseStrongAlarmDesc;

  /// No description provided for @remindersShowcaseCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Custom Reminder'**
  String get remindersShowcaseCustomTitle;

  /// No description provided for @remindersShowcaseCustomDesc.
  ///
  /// In en, this message translates to:
  /// **'Create personalized reminders with custom sound, schedule, and repetition rules for any personal goal.'**
  String get remindersShowcaseCustomDesc;

  /// No description provided for @remindersShowcasePermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Mandatory Setup Permissions'**
  String get remindersShowcasePermissionsTitle;

  /// No description provided for @remindersShowcasePermissionsDesc.
  ///
  /// In en, this message translates to:
  /// **'You MUST enable all 3 core permissions (Notifications, Exact Alarms, Full-Screen Intent) for reliable background alarms.'**
  String get remindersShowcasePermissionsDesc;

  /// No description provided for @remindersShowcaseTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Test & Troubleshooting'**
  String get remindersShowcaseTestTitle;

  /// No description provided for @remindersShowcaseTestDesc.
  ///
  /// In en, this message translates to:
  /// **'Test alarm delivery anytime or configure battery optimization exceptions for uninterrupted notifications.'**
  String get remindersShowcaseTestDesc;

  /// No description provided for @settingsReplayRemindersGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Reminders guide'**
  String get settingsReplayRemindersGuide;

  /// No description provided for @settingsRemindersGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Reminders guide will replay when you return to Reminders.'**
  String get settingsRemindersGuideReplayQueued;

  /// No description provided for @statsShowcasePeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Time Periods'**
  String get statsShowcasePeriodTitle;

  /// No description provided for @statsShowcasePeriodDesc.
  ///
  /// In en, this message translates to:
  /// **'Toggle between Today, Weekly, Monthly, or Calendar views to analyze your progress over time.'**
  String get statsShowcasePeriodDesc;

  /// No description provided for @statsShowcaseHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress Summary'**
  String get statsShowcaseHeroTitle;

  /// No description provided for @statsShowcaseHeroDesc.
  ///
  /// In en, this message translates to:
  /// **'Get a quick snapshot of how you are doing in the selected time period.'**
  String get statsShowcaseHeroDesc;

  /// No description provided for @statsShowcaseInsightTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Insights'**
  String get statsShowcaseInsightTitle;

  /// No description provided for @statsShowcaseInsightDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive dynamic analysis to help you see where you\'re strongest and where to start small.'**
  String get statsShowcaseInsightDesc;

  /// No description provided for @settingsReplayStatsGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Stats guide'**
  String get settingsReplayStatsGuide;

  /// No description provided for @settingsStatsGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Stats guide will replay when you return to Stats.'**
  String get settingsStatsGuideReplayQueued;

  /// No description provided for @settingsShowcaseProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Profile & Goals'**
  String get settingsShowcaseProfileTitle;

  /// No description provided for @settingsShowcaseProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your profile, adjust your Islamic goals, and configure accountability sharing.'**
  String get settingsShowcaseProfileDesc;

  /// No description provided for @settingsShowcaseAppGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'App Guides'**
  String get settingsShowcaseAppGuideTitle;

  /// No description provided for @settingsShowcaseAppGuideDesc.
  ///
  /// In en, this message translates to:
  /// **'Ever need a refresher? You can replay any of the interactive guides right here.'**
  String get settingsShowcaseAppGuideDesc;

  /// No description provided for @settingsReplaySettingsGuide.
  ///
  /// In en, this message translates to:
  /// **'Replay Settings guide'**
  String get settingsReplaySettingsGuide;

  /// No description provided for @settingsSettingsGuideReplayQueued.
  ///
  /// In en, this message translates to:
  /// **'Settings guide will replay shortly.'**
  String get settingsSettingsGuideReplayQueued;

  /// No description provided for @cloudBackupAndSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your daily prayers, habits, reflection journals, and dhikr logs safely backed up and synced.'**
  String get cloudBackupAndSyncSubtitle;

  /// No description provided for @cloudLinkedAccount.
  ///
  /// In en, this message translates to:
  /// **'Linked Cloud Account'**
  String get cloudLinkedAccount;

  /// No description provided for @cloudStatusRestoring.
  ///
  /// In en, this message translates to:
  /// **'Status: Restoring cloud backup'**
  String get cloudStatusRestoring;

  /// No description provided for @cloudStatusRestoreComplete.
  ///
  /// In en, this message translates to:
  /// **'Status: Restore complete'**
  String get cloudStatusRestoreComplete;

  /// No description provided for @cloudStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'Status: Connected'**
  String get cloudStatusConnected;

  /// No description provided for @cloudStatusSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Signed in, but the latest sync failed'**
  String get cloudStatusSyncFailed;

  /// No description provided for @cloudStatusRestorePending.
  ///
  /// In en, this message translates to:
  /// **'Status: Restore pending offline'**
  String get cloudStatusRestorePending;

  /// No description provided for @cloudStatusRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Signed in, but restore failed'**
  String get cloudStatusRestoreFailed;

  /// No description provided for @cloudStatusRestoreBlocked.
  ///
  /// In en, this message translates to:
  /// **'Status: Restore blocked'**
  String get cloudStatusRestoreBlocked;

  /// No description provided for @cloudRetryBtn.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get cloudRetryBtn;

  /// No description provided for @cloudAccountMismatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud binding blocked to protect local data.'**
  String get cloudAccountMismatchSubtitle;

  /// No description provided for @cloudBackupInactive.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup Inactive'**
  String get cloudBackupInactive;

  /// No description provided for @cloudBackupInactiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync your local data safely.'**
  String get cloudBackupInactiveSubtitle;

  /// No description provided for @friendSharingLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend Sharing'**
  String get friendSharingLabel;

  /// No description provided for @friendSharingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share summary stats with one accepted friend.'**
  String get friendSharingSubtitle;

  /// No description provided for @friendSharingDesc.
  ///
  /// In en, this message translates to:
  /// **'Share summary stats with friends you approve.'**
  String get friendSharingDesc;

  /// No description provided for @friendSharingNoConnected.
  ///
  /// In en, this message translates to:
  /// **'No connected friend yet.'**
  String get friendSharingNoConnected;

  /// No description provided for @friendSharingEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Friend email'**
  String get friendSharingEmailLabel;

  /// No description provided for @friendSharingSearchBtn.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get friendSharingSearchBtn;

  /// No description provided for @friendSharingSendReqBtn.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get friendSharingSendReqBtn;

  /// No description provided for @friendSharingFoundPrefix.
  ///
  /// In en, this message translates to:
  /// **'Found: '**
  String get friendSharingFoundPrefix;

  /// No description provided for @friendSharingDisconnectBtn.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get friendSharingDisconnectBtn;

  /// No description provided for @friendSharingIncomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Incoming requests'**
  String get friendSharingIncomingTitle;

  /// No description provided for @friendSharingAcceptBtn.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get friendSharingAcceptBtn;

  /// No description provided for @friendSharingDeclineBtn.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get friendSharingDeclineBtn;

  /// No description provided for @friendSharingOutgoingTitle.
  ///
  /// In en, this message translates to:
  /// **'Outgoing request'**
  String get friendSharingOutgoingTitle;

  /// No description provided for @friendSharingPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get friendSharingPending;

  /// No description provided for @friendSharingRefreshBtn.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get friendSharingRefreshBtn;

  /// No description provided for @statsViewingPartnerStats.
  ///
  /// In en, this message translates to:
  /// **'Viewing partner stats'**
  String get statsViewingPartnerStats;

  /// No description provided for @statsUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'Updated at: {date}'**
  String statsUpdatedAt(String date);

  /// No description provided for @statsRefreshPartnerStats.
  ///
  /// In en, this message translates to:
  /// **'Refresh partner stats'**
  String get statsRefreshPartnerStats;

  /// No description provided for @statsWaktLateAlone.
  ///
  /// In en, this message translates to:
  /// **'Late / Alone'**
  String get statsWaktLateAlone;

  /// No description provided for @statsWaktKaza.
  ///
  /// In en, this message translates to:
  /// **'Kaza Completed'**
  String get statsWaktKaza;

  /// No description provided for @statsLateKazaMiss.
  ///
  /// In en, this message translates to:
  /// **'Late / Kaza / Miss'**
  String get statsLateKazaMiss;

  /// No description provided for @statsTodayInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'This section summarizes today\'s progress across prayers, habits, and reflections, while highlighting areas for improvement like late or missed prayers.'**
  String get statsTodayInfoTooltip;

  /// No description provided for @statsWeeklyInfoTooltip.
  ///
  /// In en, this message translates to:
  /// **'This section provides an analysis of your weekly consistency, showing the breakdown of congregation vs alone prayers, punctuality statistics, and overall habits completion.'**
  String get statsWeeklyInfoTooltip;

  /// No description provided for @statsLegendBad.
  ///
  /// In en, this message translates to:
  /// **'Bad (<34%)'**
  String get statsLegendBad;

  /// No description provided for @statsLegendGood.
  ///
  /// In en, this message translates to:
  /// **'Good (34-59%)'**
  String get statsLegendGood;

  /// No description provided for @statsLegendBetter.
  ///
  /// In en, this message translates to:
  /// **'Better (60-84%)'**
  String get statsLegendBetter;

  /// No description provided for @statsLegendBest.
  ///
  /// In en, this message translates to:
  /// **'Best (>84%)'**
  String get statsLegendBest;

  /// No description provided for @statsLabelBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get statsLabelBest;

  /// No description provided for @statsActivityInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Activity Progress'**
  String get statsActivityInfoTitle;

  /// No description provided for @statsActivityInfoContent.
  ///
  /// In en, this message translates to:
  /// **'This strip shows your overall daily progress across all tracked prayers and amals for each day of the month.\n\nProgress calculation (monochromatic intensity):\n• Bad: Very light accent (< 34% completed)\n• Good: Light-medium accent (34% - 59% completed)\n• Better: Medium-dark accent (60% - 84% completed)\n• Best: Strong accent (> 84% completed with gold highlight)\n\nGrey dots represent untracked days or days with no records.'**
  String get statsActivityInfoContent;

  /// No description provided for @statsShowcaseTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Breakdown'**
  String get statsShowcaseTodayTitle;

  /// No description provided for @statsShowcaseTodayDesc.
  ///
  /// In en, this message translates to:
  /// **'See a detailed summary of your daily progress without swiping.'**
  String get statsShowcaseTodayDesc;

  /// No description provided for @statsShowcaseOwnerTitle.
  ///
  /// In en, this message translates to:
  /// **'Self & Friend Stats'**
  String get statsShowcaseOwnerTitle;

  /// No description provided for @statsShowcaseOwnerDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch between viewing your own personal statistics and your connected partner\'s progress.'**
  String get statsShowcaseOwnerDesc;

  /// No description provided for @statsShowcaseComparisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Period Comparison'**
  String get statsShowcaseComparisonTitle;

  /// No description provided for @statsShowcaseComparisonDesc.
  ///
  /// In en, this message translates to:
  /// **'See how your progress compares directly against yesterday or previous time periods.'**
  String get statsShowcaseComparisonDesc;

  /// No description provided for @statsShowcaseWeeklyTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly Progress Trend'**
  String get statsShowcaseWeeklyTrendTitle;

  /// No description provided for @statsShowcaseWeeklyTrendDesc.
  ///
  /// In en, this message translates to:
  /// **'Observe your daily completion percentages across the entire week at a glance.'**
  String get statsShowcaseWeeklyTrendDesc;

  /// No description provided for @statsShowcaseWeeklyConsistencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Category Consistency'**
  String get statsShowcaseWeeklyConsistencyTitle;

  /// No description provided for @statsShowcaseWeeklyConsistencyDesc.
  ///
  /// In en, this message translates to:
  /// **'Track how consistently you maintained each category (Prayer, Dhikr, Quran, Amal) day by day.'**
  String get statsShowcaseWeeklyConsistencyDesc;

  /// No description provided for @statsShowcaseMonthlyCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Activity Calendar'**
  String get statsShowcaseMonthlyCalendarTitle;

  /// No description provided for @statsShowcaseMonthlyCalendarDesc.
  ///
  /// In en, this message translates to:
  /// **'A color-coded heatmap calendar showing your activity intensity for every day of the month.'**
  String get statsShowcaseMonthlyCalendarDesc;

  /// No description provided for @statsShowcaseMonthlyPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Prayer Breakdown'**
  String get statsShowcaseMonthlyPrayerTitle;

  /// No description provided for @statsShowcaseMonthlyPrayerDesc.
  ///
  /// In en, this message translates to:
  /// **'Detailed stats on your prayer habits this month, including Jamaat, on-time performance, and kaza.'**
  String get statsShowcaseMonthlyPrayerDesc;

  /// No description provided for @statsShowcaseDayDetailSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Day Detail Sheet'**
  String get statsShowcaseDayDetailSheetTitle;

  /// No description provided for @statsShowcaseDayDetailSheetDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap any date on the calendar or navigator to open a comprehensive bottom sheet with that day\'s exact logs.'**
  String get statsShowcaseDayDetailSheetDesc;

  /// No description provided for @statsWeeklyProgressTrend.
  ///
  /// In en, this message translates to:
  /// **'Weekly Progress Trend'**
  String get statsWeeklyProgressTrend;

  /// No description provided for @statsWeeklyProgressTrendSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your total completion across each day'**
  String get statsWeeklyProgressTrendSubtitle;

  /// No description provided for @statsWeeklyConsistencyCategory.
  ///
  /// In en, this message translates to:
  /// **'Consistency by Category'**
  String get statsWeeklyConsistencyCategory;

  /// No description provided for @statsWeeklyConsistencyCategorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'See which areas stayed active each day'**
  String get statsWeeklyConsistencyCategorySubtitle;

  /// No description provided for @exitAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit App?'**
  String get exitAppTitle;

  /// No description provided for @exitAppMessage.
  ///
  /// In en, this message translates to:
  /// **'Do you really want to exit the app?'**
  String get exitAppMessage;

  /// No description provided for @exitAppCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get exitAppCancel;

  /// No description provided for @exitAppConfirm.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitAppConfirm;

  /// No description provided for @scoringSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'Scoring System'**
  String get scoringSystemTitle;

  /// No description provided for @scoringSystemDescription.
  ///
  /// In en, this message translates to:
  /// **'Your daily prayer progress is calculated based on how you performed your prayers. Each prayer is worth up to 20% of your daily goal (1.0 points).'**
  String get scoringSystemDescription;

  /// No description provided for @scoringJamaah.
  ///
  /// In en, this message translates to:
  /// **'Jamaah / Congregation'**
  String get scoringJamaah;

  /// No description provided for @scoringAwalAlone.
  ///
  /// In en, this message translates to:
  /// **'Awal / Late (Alone)'**
  String get scoringAwalAlone;

  /// No description provided for @scoringKaza.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get scoringKaza;

  /// No description provided for @scoringGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get scoringGotIt;

  /// No description provided for @dhikrManualInputHint.
  ///
  /// In en, this message translates to:
  /// **'Input (ex: 50)'**
  String get dhikrManualInputHint;

  /// No description provided for @moodPeaceful.
  ///
  /// In en, this message translates to:
  /// **'Peaceful'**
  String get moodPeaceful;

  /// No description provided for @moodGrateful.
  ///
  /// In en, this message translates to:
  /// **'Grateful'**
  String get moodGrateful;

  /// No description provided for @moodStruggling.
  ///
  /// In en, this message translates to:
  /// **'Struggling'**
  String get moodStruggling;

  /// No description provided for @moodGuilty.
  ///
  /// In en, this message translates to:
  /// **'Guilty'**
  String get moodGuilty;

  /// No description provided for @moodMotivated.
  ///
  /// In en, this message translates to:
  /// **'Motivated'**
  String get moodMotivated;

  /// No description provided for @moodTired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get moodTired;

  /// No description provided for @moodHopeful.
  ///
  /// In en, this message translates to:
  /// **'Hopeful'**
  String get moodHopeful;

  /// No description provided for @moodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get moodCustom;

  /// No description provided for @intentionFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr on time'**
  String get intentionFajr;

  /// No description provided for @intentionQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran recitation'**
  String get intentionQuran;

  /// No description provided for @intentionAnger.
  ///
  /// In en, this message translates to:
  /// **'Control anger'**
  String get intentionAnger;

  /// No description provided for @intentionTime.
  ///
  /// In en, this message translates to:
  /// **'Avoid wasting time'**
  String get intentionTime;

  /// No description provided for @intentionDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr focus'**
  String get intentionDhikr;

  /// No description provided for @intentionPatient.
  ///
  /// In en, this message translates to:
  /// **'Be patient'**
  String get intentionPatient;

  /// No description provided for @mistakeAnger.
  ///
  /// In en, this message translates to:
  /// **'Anger'**
  String get mistakeAnger;

  /// No description provided for @mistakeBackbiting.
  ///
  /// In en, this message translates to:
  /// **'Backbiting'**
  String get mistakeBackbiting;

  /// No description provided for @mistakeLie.
  ///
  /// In en, this message translates to:
  /// **'Lie'**
  String get mistakeLie;

  /// No description provided for @mistakeTime.
  ///
  /// In en, this message translates to:
  /// **'Wasted time'**
  String get mistakeTime;

  /// No description provided for @mistakePrayer.
  ///
  /// In en, this message translates to:
  /// **'Missed prayer'**
  String get mistakePrayer;

  /// No description provided for @mistakeDelayed.
  ///
  /// In en, this message translates to:
  /// **'Delayed prayer'**
  String get mistakeDelayed;

  /// No description provided for @mistakeHabit.
  ///
  /// In en, this message translates to:
  /// **'Bad habit'**
  String get mistakeHabit;

  /// No description provided for @mistakeDisrespect.
  ///
  /// In en, this message translates to:
  /// **'Disrespect'**
  String get mistakeDisrespect;

  /// No description provided for @mistakeJealousy.
  ///
  /// In en, this message translates to:
  /// **'Jealousy'**
  String get mistakeJealousy;

  /// No description provided for @actionIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get actionIstighfar;

  /// No description provided for @actionNafl.
  ///
  /// In en, this message translates to:
  /// **'Nafl Salah'**
  String get actionNafl;

  /// No description provided for @actionCharity.
  ///
  /// In en, this message translates to:
  /// **'Charity'**
  String get actionCharity;

  /// No description provided for @actionQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get actionQuran;

  /// No description provided for @actionDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get actionDhikr;

  /// No description provided for @actionApology.
  ///
  /// In en, this message translates to:
  /// **'Apology'**
  String get actionApology;

  /// No description provided for @actionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help Someone'**
  String get actionHelp;

  /// No description provided for @actionFasting.
  ///
  /// In en, this message translates to:
  /// **'Fasting'**
  String get actionFasting;

  /// No description provided for @customMoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter Custom Mood'**
  String get customMoodLabel;

  /// No description provided for @customMoodHint.
  ///
  /// In en, this message translates to:
  /// **'How are you feeling?'**
  String get customMoodHint;

  /// No description provided for @shortNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Summarize today\'s state of mind...'**
  String get shortNoteHint;

  /// No description provided for @intentionDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Intention details'**
  String get intentionDetailsLabel;

  /// No description provided for @gratitudeLabel.
  ///
  /// In en, this message translates to:
  /// **'Gratitude / Alhamdulillah for'**
  String get gratitudeLabel;

  /// No description provided for @gratitudeHint.
  ///
  /// In en, this message translates to:
  /// **'What are you grateful for today?'**
  String get gratitudeHint;

  /// No description provided for @lessonsHint.
  ///
  /// In en, this message translates to:
  /// **'What did you learn today?'**
  String get lessonsHint;

  /// No description provided for @goodDeedsHint.
  ///
  /// In en, this message translates to:
  /// **'Any special good deeds?'**
  String get goodDeedsHint;

  /// No description provided for @mistakesHint.
  ///
  /// In en, this message translates to:
  /// **'Mistakes observed to correct'**
  String get mistakesHint;

  /// No description provided for @privateNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Additional private note...'**
  String get privateNoteHint;

  /// No description provided for @unknownMood.
  ///
  /// In en, this message translates to:
  /// **'Unknown Mood'**
  String get unknownMood;

  /// No description provided for @noNote.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get noNote;

  /// No description provided for @correctionActionPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Correction Action Plan Preset'**
  String get correctionActionPresetLabel;

  /// No description provided for @statusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get statusPlanned;

  /// No description provided for @statusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get statusDone;

  /// No description provided for @statusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get statusSkipped;

  /// No description provided for @unknownMistake.
  ///
  /// In en, this message translates to:
  /// **'Unknown Mistake'**
  String get unknownMistake;

  /// No description provided for @mistakePresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Log Mistake / Sin Preset'**
  String get mistakePresetLabel;

  /// No description provided for @mistakeWhatHappenedHint.
  ///
  /// In en, this message translates to:
  /// **'What happened? (e.g. Anger, Backbiting...)'**
  String get mistakeWhatHappenedHint;

  /// No description provided for @actionPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Action plan (e.g. Istighfar, Apology...)'**
  String get actionPlanHint;

  /// No description provided for @triggerContextHint.
  ///
  /// In en, this message translates to:
  /// **'Trigger context or what happened...'**
  String get triggerContextHint;

  /// No description provided for @whyHappenedHint.
  ///
  /// In en, this message translates to:
  /// **'Why did it happen?'**
  String get whyHappenedHint;

  /// No description provided for @preventionPlanHint.
  ///
  /// In en, this message translates to:
  /// **'How to avoid this sin in the future?'**
  String get preventionPlanHint;

  /// No description provided for @noRecentDailyReflections.
  ///
  /// In en, this message translates to:
  /// **'No recent daily reflections.'**
  String get noRecentDailyReflections;

  /// No description provided for @noPendingSelfCorrections.
  ///
  /// In en, this message translates to:
  /// **'No pending self-corrections. Mashallah!'**
  String get noPendingSelfCorrections;

  /// No description provided for @noRecentSelfCorrections.
  ///
  /// In en, this message translates to:
  /// **'No recent self-correction logs.'**
  String get noRecentSelfCorrections;

  /// No description provided for @intentionPrefix.
  ///
  /// In en, this message translates to:
  /// **'Intention: '**
  String get intentionPrefix;

  /// No description provided for @actionPrefix.
  ///
  /// In en, this message translates to:
  /// **'Action: '**
  String get actionPrefix;

  /// No description provided for @manageTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageTabLabel;

  /// No description provided for @upcomingToday.
  ///
  /// In en, this message translates to:
  /// **'Upcoming Today'**
  String get upcomingToday;

  /// No description provided for @completedToday.
  ///
  /// In en, this message translates to:
  /// **'Completed Today'**
  String get completedToday;

  /// No description provided for @recommendedPresets.
  ///
  /// In en, this message translates to:
  /// **'Recommended Presets'**
  String get recommendedPresets;

  /// No description provided for @recommendedPresetsDesc.
  ///
  /// In en, this message translates to:
  /// **'One-tap presets for common islamic habits.'**
  String get recommendedPresetsDesc;

  /// No description provided for @presetTahajjud.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud Reminder'**
  String get presetTahajjud;

  /// No description provided for @presetSurahMulk.
  ///
  /// In en, this message translates to:
  /// **'Surah Mulk Reminder'**
  String get presetSurahMulk;

  /// No description provided for @presetEndDayIstighfar.
  ///
  /// In en, this message translates to:
  /// **'End Day Istighfar'**
  String get presetEndDayIstighfar;

  /// No description provided for @presetDailySadaqah.
  ///
  /// In en, this message translates to:
  /// **'Daily Sadaqah Reminder'**
  String get presetDailySadaqah;

  /// No description provided for @coreRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'Always active. You can customize timing and alarm style.'**
  String get coreRemindersDesc;

  /// No description provided for @prayerReminders.
  ///
  /// In en, this message translates to:
  /// **'Prayer Reminders'**
  String get prayerReminders;

  /// No description provided for @prayerRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'Fajr, Dhuhr, Asr, Maghrib, Isha'**
  String get prayerRemindersDesc;

  /// No description provided for @dhikrRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Reminders'**
  String get dhikrRemindersTitle;

  /// No description provided for @dhikrRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'Morning Dhikr, Evening Dhikr'**
  String get dhikrRemindersDesc;

  /// No description provided for @nightAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Night Amal'**
  String get nightAmalTitle;

  /// No description provided for @nightAmalDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily night accountability'**
  String get nightAmalDesc;

  /// No description provided for @customReminders.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminders'**
  String get customReminders;

  /// No description provided for @customRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'Optional reminders created by you.'**
  String get customRemindersDesc;

  /// No description provided for @basicSetup.
  ///
  /// In en, this message translates to:
  /// **'Basic Setup'**
  String get basicSetup;

  /// No description provided for @testReminderDelivery.
  ///
  /// In en, this message translates to:
  /// **'Test Reminder Delivery'**
  String get testReminderDelivery;

  /// No description provided for @testReminderDesc.
  ///
  /// In en, this message translates to:
  /// **'Check how each reminder style behaves on this device.'**
  String get testReminderDesc;

  /// No description provided for @silentTest.
  ///
  /// In en, this message translates to:
  /// **'Silent Test'**
  String get silentTest;

  /// No description provided for @notificationOnly.
  ///
  /// In en, this message translates to:
  /// **'Notification only'**
  String get notificationOnly;

  /// No description provided for @gentleTest.
  ///
  /// In en, this message translates to:
  /// **'Gentle Test'**
  String get gentleTest;

  /// No description provided for @soundVibration.
  ///
  /// In en, this message translates to:
  /// **'Sound + vibration'**
  String get soundVibration;

  /// No description provided for @strongAlarmTest.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Test'**
  String get strongAlarmTest;

  /// No description provided for @fullScreenAlarm30s.
  ///
  /// In en, this message translates to:
  /// **'Full-screen alarm in 30 seconds'**
  String get fullScreenAlarm30s;

  /// No description provided for @cancelTest.
  ///
  /// In en, this message translates to:
  /// **'Cancel Test'**
  String get cancelTest;

  /// No description provided for @stopAnyTestAlarm.
  ///
  /// In en, this message translates to:
  /// **'Stop any test alarm'**
  String get stopAnyTestAlarm;

  /// No description provided for @presetNoteTahajjud.
  ///
  /// In en, this message translates to:
  /// **'Wake up for Tahajjud prayers.'**
  String get presetNoteTahajjud;

  /// No description provided for @presetNoteSurahWaqiah.
  ///
  /// In en, this message translates to:
  /// **'Recite Surah Waqiah after Maghrib.'**
  String get presetNoteSurahWaqiah;

  /// No description provided for @presetNoteSurahYasin.
  ///
  /// In en, this message translates to:
  /// **'Recite Surah Yasin for blessings.'**
  String get presetNoteSurahYasin;

  /// No description provided for @presetNoteSurahMulk.
  ///
  /// In en, this message translates to:
  /// **'Recite Surah Mulk before sleeping.'**
  String get presetNoteSurahMulk;

  /// No description provided for @presetNoteIstighfar.
  ///
  /// In en, this message translates to:
  /// **'End the day with istighfar and reflection.'**
  String get presetNoteIstighfar;

  /// No description provided for @presetNoteSadaqah.
  ///
  /// In en, this message translates to:
  /// **'Give sadaqah, even a small amount.'**
  String get presetNoteSadaqah;

  /// No description provided for @settingsGroupAccountBackup.
  ///
  /// In en, this message translates to:
  /// **'Account & Backup'**
  String get settingsGroupAccountBackup;

  /// No description provided for @settingsProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfileTitle;

  /// No description provided for @settingsProfileSubtitleLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync and back up your tracker data.'**
  String get settingsProfileSubtitleLoggedOut;

  /// No description provided for @settingsProfileSubtitleLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'Logged in as {name}'**
  String settingsProfileSubtitleLoggedIn(String name);

  /// No description provided for @settingsCloudSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup & Sync'**
  String get settingsCloudSyncTitle;

  /// No description provided for @settingsCloudSyncSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in, backup, restore, and sync your tracker data.'**
  String get settingsCloudSyncSubtitle;

  /// No description provided for @settingsCloudSyncBadgeSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get settingsCloudSyncBadgeSynced;

  /// No description provided for @settingsGroupPersonalization.
  ///
  /// In en, this message translates to:
  /// **'Personalization'**
  String get settingsGroupPersonalization;

  /// No description provided for @settingsThemeAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme & Appearance'**
  String get settingsThemeAppearanceTitle;

  /// No description provided for @settingsThemeAppearanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your app theme and visual style.'**
  String get settingsThemeAppearanceSubtitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select app language and text preference.'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsTimeStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'Time Selection Style'**
  String get settingsTimeStyleTitle;

  /// No description provided for @settingsTimeStyleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose analog or digital time picker style.'**
  String get settingsTimeStyleSubtitle;

  /// No description provided for @settingsGroupPrayerReminders.
  ///
  /// In en, this message translates to:
  /// **'Prayer & Reminders'**
  String get settingsGroupPrayerReminders;

  /// No description provided for @settingsPrayerTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Time Settings'**
  String get settingsPrayerTimeTitle;

  /// No description provided for @settingsPrayerTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage location and prayer calculation settings.'**
  String get settingsPrayerTimeSubtitle;

  /// No description provided for @settingsRemindersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage notifications and alarm reliability.'**
  String get settingsRemindersSubtitle;

  /// No description provided for @settingsStrongAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm'**
  String get settingsStrongAlarmTitle;

  /// No description provided for @settingsStrongAlarmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reliable alarm even in silent mode.'**
  String get settingsStrongAlarmSubtitle;

  /// No description provided for @settingsGroupPrivacyData.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Data'**
  String get settingsGroupPrivacyData;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Settings'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review local-first storage and privacy information.'**
  String get settingsPrivacySubtitle;

  /// No description provided for @settingsFriendSharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend Sharing'**
  String get settingsFriendSharingTitle;

  /// No description provided for @settingsFriendSharingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your connected friends and shared data.'**
  String get settingsFriendSharingSubtitle;

  /// No description provided for @settingsComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon!'**
  String get settingsComingSoon;

  /// No description provided for @settingsDataManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Data Management'**
  String get settingsDataManagementTitle;

  /// No description provided for @settingsDataManagementSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export, import, and manage your local data.'**
  String get settingsDataManagementSubtitle;

  /// No description provided for @settingsGroupHelpApp.
  ///
  /// In en, this message translates to:
  /// **'Help & App'**
  String get settingsGroupHelpApp;

  /// No description provided for @settingsAboutAppTitle.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get settingsAboutAppTitle;

  /// No description provided for @settingsAboutAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version info, updates, and credits.'**
  String get settingsAboutAppSubtitle;

  /// No description provided for @settingsDetailProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your profile details and sync account.'**
  String get settingsDetailProfileSubtitle;

  /// No description provided for @settingsDetailProfileNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not Signed In'**
  String get settingsDetailProfileNotSignedIn;

  /// No description provided for @settingsDetailProfileSyncInfo.
  ///
  /// In en, this message translates to:
  /// **'Sign in to synchronize your prayer times, daily habits, reading logs, and reflection journal with the cloud.'**
  String get settingsDetailProfileSyncInfo;

  /// No description provided for @settingsDetailProfileSignInBtn.
  ///
  /// In en, this message translates to:
  /// **'Sign In / Sign Up'**
  String get settingsDetailProfileSignInBtn;

  /// No description provided for @settingsDetailProfileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get settingsDetailProfileName;

  /// No description provided for @settingsDetailProfileNameNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get settingsDetailProfileNameNotSet;

  /// No description provided for @settingsDetailProfileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get settingsDetailProfileEmail;

  /// No description provided for @settingsDetailProfileSyncStatus.
  ///
  /// In en, this message translates to:
  /// **'Sync Status'**
  String get settingsDetailProfileSyncStatus;

  /// No description provided for @settingsDetailProfileLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get settingsDetailProfileLogOut;

  /// No description provided for @settingsSyncRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring cloud backup'**
  String get settingsSyncRestoring;

  /// No description provided for @settingsSyncComplete.
  ///
  /// In en, this message translates to:
  /// **'Restore complete'**
  String get settingsSyncComplete;

  /// No description provided for @settingsSyncConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected & Synced'**
  String get settingsSyncConnected;

  /// No description provided for @settingsSyncPendingOffline.
  ///
  /// In en, this message translates to:
  /// **'Pending offline restore'**
  String get settingsSyncPendingOffline;

  /// No description provided for @settingsSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get settingsSyncFailed;

  /// No description provided for @settingsSyncBlocked.
  ///
  /// In en, this message translates to:
  /// **'Restore blocked'**
  String get settingsSyncBlocked;

  /// No description provided for @partnerTrustedCircleTitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted Circle'**
  String get partnerTrustedCircleTitle;

  /// No description provided for @partnerTrustedCircleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share your progress summary only with people you approve.'**
  String get partnerTrustedCircleSubtitle;

  /// No description provided for @partnerPrivateByDefault.
  ///
  /// In en, this message translates to:
  /// **'Private by default'**
  String get partnerPrivateByDefault;

  /// No description provided for @partnerConnectedFriends.
  ///
  /// In en, this message translates to:
  /// **'Connected\nFriends'**
  String get partnerConnectedFriends;

  /// No description provided for @partnerPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'Pending\nRequests'**
  String get partnerPendingRequests;

  /// No description provided for @partnerSummaryOnly.
  ///
  /// In en, this message translates to:
  /// **'Summary\nOnly'**
  String get partnerSummaryOnly;

  /// No description provided for @partnerSharingMode.
  ///
  /// In en, this message translates to:
  /// **'Sharing Mode'**
  String get partnerSharingMode;

  /// No description provided for @partnerSecurityBanner.
  ///
  /// In en, this message translates to:
  /// **'Only approved friends can see summary stats. Private notes, reflection details, and personal logs are never shared.'**
  String get partnerSecurityBanner;

  /// No description provided for @partnerTabConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get partnerTabConnected;

  /// No description provided for @partnerTabRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get partnerTabRequests;

  /// No description provided for @partnerTabAddFriend.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get partnerTabAddFriend;

  /// No description provided for @partnerNoConnectedFriends.
  ///
  /// In en, this message translates to:
  /// **'No connected friends yet.'**
  String get partnerNoConnectedFriends;

  /// No description provided for @partnerStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get partnerStatusConnected;

  /// No description provided for @partnerDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get partnerDisconnect;

  /// No description provided for @partnerDisconnectConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Friend?'**
  String get partnerDisconnectConfirmTitle;

  /// No description provided for @partnerDisconnectConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to disconnect this friend? You will no longer share stats with them.'**
  String get partnerDisconnectConfirmMessage;

  /// No description provided for @partnerNoPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No pending requests.'**
  String get partnerNoPendingRequests;

  /// No description provided for @partnerRequestsToYou.
  ///
  /// In en, this message translates to:
  /// **'Trust Requests to You'**
  String get partnerRequestsToYou;

  /// No description provided for @partnerYourRequests.
  ///
  /// In en, this message translates to:
  /// **'Your Trust Requests'**
  String get partnerYourRequests;

  /// No description provided for @partnerDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get partnerDecline;

  /// No description provided for @partnerAcceptTrust.
  ///
  /// In en, this message translates to:
  /// **'Accept Trust'**
  String get partnerAcceptTrust;

  /// No description provided for @partnerRequestPending.
  ///
  /// In en, this message translates to:
  /// **'Trust Request Pending'**
  String get partnerRequestPending;

  /// No description provided for @partnerAddTrustedFriend.
  ///
  /// In en, this message translates to:
  /// **'Add a trusted friend'**
  String get partnerAddTrustedFriend;

  /// No description provided for @partnerAddFriendSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter an account email to send a private trust request.'**
  String get partnerAddFriendSubtitle;

  /// No description provided for @partnerEmailHint.
  ///
  /// In en, this message translates to:
  /// **'friend@example.com'**
  String get partnerEmailHint;

  /// No description provided for @partnerFindFriendBtn.
  ///
  /// In en, this message translates to:
  /// **'Find Friend'**
  String get partnerFindFriendBtn;

  /// No description provided for @partnerSearchResult.
  ///
  /// In en, this message translates to:
  /// **'Search result'**
  String get partnerSearchResult;

  /// No description provided for @partnerSendRequestBtn.
  ///
  /// In en, this message translates to:
  /// **'Send Trust Request'**
  String get partnerSendRequestBtn;

  /// No description provided for @statsDialogInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get statsDialogInfoTitle;

  /// No description provided for @statsDialogOkBtn.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get statsDialogOkBtn;

  /// No description provided for @partnerStatsNoInternet.
  ///
  /// In en, this message translates to:
  /// **'Friend stats need internet connection.'**
  String get partnerStatsNoInternet;

  /// No description provided for @partnerStatsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'No friend stats available yet. Ask your friend to open/sync their Stats page.'**
  String get partnerStatsNotAvailable;

  /// No description provided for @partnerStatsNoFriend.
  ///
  /// In en, this message translates to:
  /// **'No connected friend yet.'**
  String get partnerStatsNoFriend;

  /// No description provided for @partnerStatsGenericError.
  ///
  /// In en, this message translates to:
  /// **'Friend sharing request failed.'**
  String get partnerStatsGenericError;

  /// No description provided for @partnerErrorSignIn.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to use friend sharing.'**
  String get partnerErrorSignIn;

  /// No description provided for @partnerErrorNoInternet.
  ///
  /// In en, this message translates to:
  /// **'Friend sharing needs internet connection.'**
  String get partnerErrorNoInternet;

  /// No description provided for @partnerErrorNoFriend.
  ///
  /// In en, this message translates to:
  /// **'No accepted friend connection was found.'**
  String get partnerErrorNoFriend;

  /// No description provided for @partnerErrorPending.
  ///
  /// In en, this message translates to:
  /// **'A friend request is already pending.'**
  String get partnerErrorPending;

  /// No description provided for @partnerErrorAlreadyConnected.
  ///
  /// In en, this message translates to:
  /// **'You are already connected with this friend.'**
  String get partnerErrorAlreadyConnected;

  /// No description provided for @partnerErrorUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'No user was found for that email.'**
  String get partnerErrorUserNotFound;

  /// No description provided for @partnerErrorSnapshotRejected.
  ///
  /// In en, this message translates to:
  /// **'The stats snapshot could not be shared.'**
  String get partnerErrorSnapshotRejected;

  /// No description provided for @partnerErrorInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'Friend sharing returned an unexpected response.'**
  String get partnerErrorInvalidResponse;

  /// No description provided for @partnerErrorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get partnerErrorInvalidEmail;

  /// No description provided for @statsOwnerMyStats.
  ///
  /// In en, this message translates to:
  /// **'My Stats'**
  String get statsOwnerMyStats;

  /// No description provided for @statsOwnerPartnerStats.
  ///
  /// In en, this message translates to:
  /// **'Partner Stats'**
  String get statsOwnerPartnerStats;

  /// No description provided for @statsActivityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get statsActivityNone;

  /// No description provided for @statsActivityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get statsActivityLow;

  /// No description provided for @statsActivityGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get statsActivityGood;

  /// No description provided for @statsActivityBetter.
  ///
  /// In en, this message translates to:
  /// **'Better'**
  String get statsActivityBetter;

  /// No description provided for @statsActivityBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get statsActivityBest;

  /// No description provided for @statsCompletedSuffix.
  ///
  /// In en, this message translates to:
  /// **' completed'**
  String get statsCompletedSuffix;

  /// No description provided for @statsPrayedSuffix.
  ///
  /// In en, this message translates to:
  /// **' prayed'**
  String get statsPrayedSuffix;

  /// No description provided for @statsMonthlyCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Activity Calendar'**
  String get statsMonthlyCalendarTitle;

  /// No description provided for @statsMonthlyTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Progress Trend'**
  String get statsMonthlyTrendTitle;

  /// No description provided for @statsMonthlyTrendSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Average completion by week'**
  String get statsMonthlyTrendSubtitle;

  /// No description provided for @statsWeekNumber.
  ///
  /// In en, this message translates to:
  /// **'Week {number}'**
  String statsWeekNumber(String number);

  /// No description provided for @arabicFontSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Arabic Reading Settings'**
  String get arabicFontSettingsTitle;

  /// No description provided for @arabicFontSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Customize how Arabic text appears throughout the app.'**
  String get arabicFontSettingsDescription;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get fontSize;

  /// No description provided for @fontFace.
  ///
  /// In en, this message translates to:
  /// **'Font Script'**
  String get fontFace;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @fontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font Family'**
  String get fontFamily;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get systemDefault;

  /// No description provided for @kazaMonthlySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Kaza Summary'**
  String get kazaMonthlySummaryTitle;

  /// No description provided for @kazaMonthlySummarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'A quick overview of your kaza for the selected month'**
  String get kazaMonthlySummarySubtitle;

  /// No description provided for @kazaMonthlySummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete overview of your kaza for the selected month'**
  String get kazaMonthlySummaryDesc;

  /// No description provided for @kazaMissedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Missed this month'**
  String get kazaMissedThisMonth;

  /// No description provided for @kazaNewKazaInMonth.
  ///
  /// In en, this message translates to:
  /// **'New kaza in {month}'**
  String kazaNewKazaInMonth(String month);

  /// No description provided for @kazaMadeUpThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Made up this month'**
  String get kazaMadeUpThisMonth;

  /// No description provided for @kazaCompletedInMonth.
  ///
  /// In en, this message translates to:
  /// **'Completed in {month}'**
  String kazaCompletedInMonth(String month);

  /// No description provided for @kazaPendingFromMonth.
  ///
  /// In en, this message translates to:
  /// **'Pending from this month'**
  String get kazaPendingFromMonth;

  /// No description provided for @kazaFromThisMonth.
  ///
  /// In en, this message translates to:
  /// **'From this month'**
  String get kazaFromThisMonth;

  /// No description provided for @kazaOlderBacklogReduced.
  ///
  /// In en, this message translates to:
  /// **'Older kaza reduced'**
  String get kazaOlderBacklogReduced;

  /// No description provided for @kazaCompletedFromOlder.
  ///
  /// In en, this message translates to:
  /// **'Completed from older balance'**
  String get kazaCompletedFromOlder;

  /// No description provided for @kazaNoDataTitle.
  ///
  /// In en, this message translates to:
  /// **'No Data Yet'**
  String get kazaNoDataTitle;

  /// No description provided for @kazaNoDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start tracking your prayers this month.'**
  String get kazaNoDataSubtitle;

  /// No description provided for @kazaGreatProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Great progress!'**
  String get kazaGreatProgressTitle;

  /// No description provided for @kazaGreatProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You completed {count} prayers this month.\nKeep it up and stay consistent.'**
  String kazaGreatProgressSubtitle(String count);

  /// No description provided for @kazaNeedsAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get kazaNeedsAttentionTitle;

  /// No description provided for @kazaNeedsAttentionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You missed more prayers ({missed}) than you made up ({madeUp}).\nTry to cover your pending kazas.'**
  String kazaNeedsAttentionSubtitle(String missed, String madeUp);

  /// No description provided for @kazaPrayerBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Prayer-wise breakdown'**
  String get kazaPrayerBreakdown;

  /// No description provided for @kazaBreakdownMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed\nthis month'**
  String get kazaBreakdownMissed;

  /// No description provided for @kazaBreakdownMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Made up\nthis month'**
  String get kazaBreakdownMadeUp;

  /// No description provided for @kazaBreakdownPending.
  ///
  /// In en, this message translates to:
  /// **'Still pending\nfrom month'**
  String get kazaBreakdownPending;

  /// No description provided for @kazaBreakdownOlder.
  ///
  /// In en, this message translates to:
  /// **'Older kaza\nreduced'**
  String get kazaBreakdownOlder;

  /// No description provided for @kazaInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get kazaInsightsTitle;

  /// No description provided for @kazaInsightsCompleted.
  ///
  /// In en, this message translates to:
  /// **'You completed {count} prayers this month.'**
  String kazaInsightsCompleted(String count);

  /// No description provided for @kazaInsightsOlderBacklog.
  ///
  /// In en, this message translates to:
  /// **'{count} of them were from older kaza.'**
  String kazaInsightsOlderBacklog(String count);

  /// No description provided for @kazaInsightsPending.
  ///
  /// In en, this message translates to:
  /// **'{count} prayers from this month are still pending.'**
  String kazaInsightsPending(String count);

  /// No description provided for @kazaChartFromThisMonth.
  ///
  /// In en, this message translates to:
  /// **'From this month'**
  String get kazaChartFromThisMonth;

  /// No description provided for @kazaChartFromOlder.
  ///
  /// In en, this message translates to:
  /// **'From older balance'**
  String get kazaChartFromOlder;

  /// No description provided for @kazaChartMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Made up\nthis month'**
  String get kazaChartMadeUp;

  /// No description provided for @kazaRecentMissed.
  ///
  /// In en, this message translates to:
  /// **'Recent Missed'**
  String get kazaRecentMissed;

  /// No description provided for @kazaPrayersCount.
  ///
  /// In en, this message translates to:
  /// **'prayers'**
  String get kazaPrayersCount;

  /// No description provided for @kazaDoneThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Done This Month'**
  String get kazaDoneThisMonth;

  /// No description provided for @kazaRecentKazas.
  ///
  /// In en, this message translates to:
  /// **'Recent Kazas'**
  String get kazaRecentKazas;

  /// No description provided for @kazaLifetimeBacklogTab.
  ///
  /// In en, this message translates to:
  /// **'Lifetime Kaza'**
  String get kazaLifetimeBacklogTab;

  /// No description provided for @kazaCalendarInfo.
  ///
  /// In en, this message translates to:
  /// **'Calendar shows only the current month.\nOlder kazas are automatically moved to Lifetime Kaza.'**
  String get kazaCalendarInfo;

  /// No description provided for @kazaMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get kazaMixed;

  /// No description provided for @kazaCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get kazaCompleteAction;

  /// No description provided for @kazaTotalOlderPending.
  ///
  /// In en, this message translates to:
  /// **'Total older pending'**
  String get kazaTotalOlderPending;

  /// No description provided for @kazaCompletedOlderThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Completed this month (from older)'**
  String get kazaCompletedOlderThisMonth;

  /// No description provided for @kazaOlderTrackerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use this section to track bulk missed prayers'**
  String get kazaOlderTrackerSubtitle;

  /// No description provided for @kazaOlderTrackerEditBalance.
  ///
  /// In en, this message translates to:
  /// **'Edit Initial Balance'**
  String get kazaOlderTrackerEditBalance;

  /// No description provided for @kazaMarkOneDone.
  ///
  /// In en, this message translates to:
  /// **'Mark 1 as\ndone'**
  String get kazaMarkOneDone;

  /// No description provided for @deviceAlarmSettingsRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get deviceAlarmSettingsRequired;

  /// No description provided for @deviceAlarmSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'{brandName} Setup'**
  String deviceAlarmSettingsTitle(String brandName);

  /// No description provided for @deviceAlarmSettingsIntro.
  ///
  /// In en, this message translates to:
  /// **'To ensure alarms ring even when the app is closed, please check these specific settings on your phone:'**
  String get deviceAlarmSettingsIntro;

  /// No description provided for @deviceGuideXiaomiAutoStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-start (most important)'**
  String get deviceGuideXiaomiAutoStartTitle;

  /// No description provided for @deviceGuideXiaomiAutoStartDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Permissions → Autostart / Background autostart\n• IAM = ON'**
  String get deviceGuideXiaomiAutoStartDesc;

  /// No description provided for @deviceGuideXiaomiAutoStartAction.
  ///
  /// In en, this message translates to:
  /// **'Open Auto-start Settings'**
  String get deviceGuideXiaomiAutoStartAction;

  /// No description provided for @deviceGuideXiaomiOtherPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Other Permissions (Lock screen)'**
  String get deviceGuideXiaomiOtherPermissionsTitle;

  /// No description provided for @deviceGuideXiaomiOtherPermissionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi blocks alarms over the lock screen by default.\n\nPlease allow:\n• Show on Lock screen\n• Open new windows while running in the background\n• Display pop-up windows'**
  String get deviceGuideXiaomiOtherPermissionsDesc;

  /// No description provided for @deviceGuideXiaomiOtherPermissionsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Other Permissions'**
  String get deviceGuideXiaomiOtherPermissionsAction;

  /// No description provided for @deviceGuideXiaomiBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery Settings'**
  String get deviceGuideXiaomiBatteryTitle;

  /// No description provided for @deviceGuideXiaomiBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Manage apps → IAM → Battery\n• Select \"No restrictions\" / \"Unrestricted\"\n• Allow background activity = ON'**
  String get deviceGuideXiaomiBatteryDesc;

  /// No description provided for @deviceGuideXiaomiBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open Battery Settings'**
  String get deviceGuideXiaomiBatteryAction;

  /// No description provided for @deviceGuideRealmeAutoLaunchTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-launch / Startup'**
  String get deviceGuideRealmeAutoLaunchTitle;

  /// No description provided for @deviceGuideRealmeAutoLaunchDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → Special app access → Auto-launch / Startup manager\n• IAM = Enable\n• Secondary launch / Background launch = Allow'**
  String get deviceGuideRealmeAutoLaunchDesc;

  /// No description provided for @deviceGuideRealmeAutoLaunchAction.
  ///
  /// In en, this message translates to:
  /// **'Open Auto-launch'**
  String get deviceGuideRealmeAutoLaunchAction;

  /// No description provided for @deviceGuideRealmeBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get deviceGuideRealmeBatteryTitle;

  /// No description provided for @deviceGuideRealmeBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Battery optimization\n• IAM → Don\'t optimize'**
  String get deviceGuideRealmeBatteryDesc;

  /// No description provided for @deviceGuideRealmeBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open Battery Settings'**
  String get deviceGuideRealmeBatteryAction;

  /// No description provided for @deviceGuideVivoAutoStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-start'**
  String get deviceGuideVivoAutoStartTitle;

  /// No description provided for @deviceGuideVivoAutoStartDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps and Notifications → App manager → IAM\n• Turn ON \"Auto-start\"'**
  String get deviceGuideVivoAutoStartDesc;

  /// No description provided for @deviceGuideVivoAutoStartAction.
  ///
  /// In en, this message translates to:
  /// **'Open Auto-start'**
  String get deviceGuideVivoAutoStartAction;

  /// No description provided for @deviceGuideVivoBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get deviceGuideVivoBatteryTitle;

  /// No description provided for @deviceGuideVivoBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Battery optimization\n• Select \"Don\'t optimize\" for IAM'**
  String get deviceGuideVivoBatteryDesc;

  /// No description provided for @deviceGuideVivoBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open Battery Settings'**
  String get deviceGuideVivoBatteryAction;

  /// No description provided for @deviceGuideSamsungSleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleeping Apps'**
  String get deviceGuideSamsungSleepTitle;

  /// No description provided for @deviceGuideSamsungSleepDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Battery → Background usage limits\n• Remove IAM from \"Sleeping apps\" and \"Deep sleeping apps\"\n• Add IAM to \"Never sleeping apps\"'**
  String get deviceGuideSamsungSleepDesc;

  /// No description provided for @deviceGuideSamsungSleepAction.
  ///
  /// In en, this message translates to:
  /// **'Open Battery Limits'**
  String get deviceGuideSamsungSleepAction;

  /// No description provided for @deviceGuideSamsungBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get deviceGuideSamsungBatteryTitle;

  /// No description provided for @deviceGuideSamsungBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Settings → Apps → IAM → Battery\n• Select \"Unrestricted\"'**
  String get deviceGuideSamsungBatteryDesc;

  /// No description provided for @deviceGuideSamsungBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open App Info'**
  String get deviceGuideSamsungBatteryAction;

  /// No description provided for @deviceGuideGenericBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow Background Activity'**
  String get deviceGuideGenericBackgroundTitle;

  /// No description provided for @deviceGuideGenericBackgroundDesc.
  ///
  /// In en, this message translates to:
  /// **'Go to Settings → Apps → IAM\n• Enable Auto-start / Allow background activity'**
  String get deviceGuideGenericBackgroundDesc;

  /// No description provided for @deviceGuideGenericBackgroundAction.
  ///
  /// In en, this message translates to:
  /// **'Open Auto-start'**
  String get deviceGuideGenericBackgroundAction;

  /// No description provided for @deviceGuideGenericBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get deviceGuideGenericBatteryTitle;

  /// No description provided for @deviceGuideGenericBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Go to Battery settings for IAM\n• Set to \"Unrestricted\" or \"Don\'t optimize\"'**
  String get deviceGuideGenericBatteryDesc;

  /// No description provided for @deviceGuideGenericBatteryAction.
  ///
  /// In en, this message translates to:
  /// **'Open App Settings'**
  String get deviceGuideGenericBatteryAction;

  /// No description provided for @statsPrayerMonthlySummary.
  ///
  /// In en, this message translates to:
  /// **'Monthly Prayer Summary'**
  String get statsPrayerMonthlySummary;

  /// No description provided for @statsPrayerWeeklySummary.
  ///
  /// In en, this message translates to:
  /// **'Weekly Prayer Summary'**
  String get statsPrayerWeeklySummary;

  /// No description provided for @statsWaqtRead.
  ///
  /// In en, this message translates to:
  /// **'Waqt Read'**
  String get statsWaqtRead;

  /// No description provided for @statsWaqt.
  ///
  /// In en, this message translates to:
  /// **'Waqt'**
  String get statsWaqt;

  /// No description provided for @statsFardRakatLabel.
  ///
  /// In en, this message translates to:
  /// **'Fard Rakat'**
  String get statsFardRakatLabel;

  /// No description provided for @statsSunnahRakatLabel.
  ///
  /// In en, this message translates to:
  /// **'Sunnah Rakat'**
  String get statsSunnahRakatLabel;

  /// No description provided for @statsWaqtStatus.
  ///
  /// In en, this message translates to:
  /// **'Waqt Status'**
  String get statsWaqtStatus;

  /// No description provided for @statsOtherProgress.
  ///
  /// In en, this message translates to:
  /// **'Other Progress'**
  String get statsOtherProgress;

  /// No description provided for @statsTimesRead.
  ///
  /// In en, this message translates to:
  /// **'times read'**
  String get statsTimesRead;

  /// No description provided for @statsSectionReflectionAndKaffarah.
  ///
  /// In en, this message translates to:
  /// **'Reflection & Kaffarah'**
  String get statsSectionReflectionAndKaffarah;

  /// No description provided for @settingsGroupGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGroupGeneral;

  /// No description provided for @settingsGroupIbadahTime.
  ///
  /// In en, this message translates to:
  /// **'Ibadah & Time'**
  String get settingsGroupIbadahTime;

  /// No description provided for @settingsGroupDeviceData.
  ///
  /// In en, this message translates to:
  /// **'Device & Data'**
  String get settingsGroupDeviceData;

  /// No description provided for @settingsTileAppearanceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsTileAppearanceLanguage;

  /// No description provided for @settingsTileAppearanceLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme, language, numbers & time format'**
  String get settingsTileAppearanceLanguageSubtitle;

  /// No description provided for @settingsTileTextReading.
  ///
  /// In en, this message translates to:
  /// **'Text & Reading'**
  String get settingsTileTextReading;

  /// No description provided for @settingsTileTextReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fonts, text size & Arabic text'**
  String get settingsTileTextReadingSubtitle;

  /// No description provided for @settingsTilePrayerCalendar.
  ///
  /// In en, this message translates to:
  /// **'Prayer & Location'**
  String get settingsTilePrayerCalendar;

  /// No description provided for @settingsTilePrayerCalendarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Location and calculation methods'**
  String get settingsTilePrayerCalendarSubtitle;

  /// No description provided for @settingsTileRemindersAlarms.
  ///
  /// In en, this message translates to:
  /// **'Reminders & Alarms'**
  String get settingsTileRemindersAlarms;

  /// No description provided for @settingsTileRemindersAlarmsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sounds, snooze & alarm behavior'**
  String get settingsTileRemindersAlarmsSubtitle;

  /// No description provided for @settingsTileDevicePermissions.
  ///
  /// In en, this message translates to:
  /// **'Device Permissions'**
  String get settingsTileDevicePermissions;

  /// No description provided for @settingsTileDevicePermissionsSubtitleDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} completed'**
  String settingsTileDevicePermissionsSubtitleDone(int done, int total);

  /// No description provided for @settingsTileDataBackupSync.
  ///
  /// In en, this message translates to:
  /// **'Data, Backup & Sync'**
  String get settingsTileDataBackupSync;

  /// No description provided for @settingsTileDataBackupSyncSubtitleSynced.
  ///
  /// In en, this message translates to:
  /// **'Last sync: Today {time}'**
  String settingsTileDataBackupSyncSubtitleSynced(String time);

  /// No description provided for @settingsTilePrivacySecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Security'**
  String get settingsTilePrivacySecurity;

  /// No description provided for @settingsTilePrivacySecuritySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing, app lock & personal data'**
  String get settingsTilePrivacySecuritySubtitle;

  /// No description provided for @appGuideFeatureCategoryHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Today & Daily Progress'**
  String get appGuideFeatureCategoryHomeTitle;

  /// No description provided for @appGuideFeatureCategoryHomeDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about today\'s dashboard, daily progress, and Next Best Action.'**
  String get appGuideFeatureCategoryHomeDesc;

  /// No description provided for @appGuideFeatureCategoryPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get appGuideFeatureCategoryPrayerTitle;

  /// No description provided for @appGuideFeatureCategoryPrayerDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about prayer tracking, kaza, times, and statistics.'**
  String get appGuideFeatureCategoryPrayerDesc;

  /// No description provided for @appGuideFeatureCategoryAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Amal'**
  String get appGuideFeatureCategoryAmalTitle;

  /// No description provided for @appGuideFeatureCategoryAmalDesc.
  ///
  /// In en, this message translates to:
  /// **'Track daily amals, categories, and progress.'**
  String get appGuideFeatureCategoryAmalDesc;

  /// No description provided for @appGuideFeatureCategoryStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get appGuideFeatureCategoryStatsTitle;

  /// No description provided for @appGuideFeatureCategoryStatsDesc.
  ///
  /// In en, this message translates to:
  /// **'View daily, weekly, and monthly reports and calendar history.'**
  String get appGuideFeatureCategoryStatsDesc;

  /// No description provided for @appGuideFeatureCategoryRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders & Alarms'**
  String get appGuideFeatureCategoryRemindersTitle;

  /// No description provided for @appGuideFeatureCategoryRemindersDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn to create reminders, use strong alarms, and device settings.'**
  String get appGuideFeatureCategoryRemindersDesc;

  /// No description provided for @appGuideFeatureCategorySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Sync'**
  String get appGuideFeatureCategorySettingsTitle;

  /// No description provided for @appGuideFeatureCategorySettingsDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about cloud sync, backup, restore, and data management.'**
  String get appGuideFeatureCategorySettingsDesc;

  /// No description provided for @appGuideFeatureDetailDesc.
  ///
  /// In en, this message translates to:
  /// **'Through this feature, you can track your daily amal more easily.'**
  String get appGuideFeatureDetailDesc;

  /// No description provided for @appGuideFeatureDetailCap1.
  ///
  /// In en, this message translates to:
  /// **'Use the main dashboard of the feature'**
  String get appGuideFeatureDetailCap1;

  /// No description provided for @appGuideFeatureDetailCap2.
  ///
  /// In en, this message translates to:
  /// **'Add new entries'**
  String get appGuideFeatureDetailCap2;

  /// No description provided for @appGuideFeatureDetailCap3.
  ///
  /// In en, this message translates to:
  /// **'View previous records'**
  String get appGuideFeatureDetailCap3;

  /// No description provided for @appGuideFeatureDetailCap4.
  ///
  /// In en, this message translates to:
  /// **'Progress tracking and reports'**
  String get appGuideFeatureDetailCap4;

  /// No description provided for @appGuideFeatureDetailNav1.
  ///
  /// In en, this message translates to:
  /// **'Bottom Menu'**
  String get appGuideFeatureDetailNav1;

  /// No description provided for @appGuideFeatureDetailNav3.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get appGuideFeatureDetailNav3;

  /// No description provided for @appGuideFeatureDetailStep1.
  ///
  /// In en, this message translates to:
  /// **'Open Page'**
  String get appGuideFeatureDetailStep1;

  /// No description provided for @appGuideFeatureDetailStep2.
  ///
  /// In en, this message translates to:
  /// **'Select Option'**
  String get appGuideFeatureDetailStep2;

  /// No description provided for @appGuideFeatureDetailStep3.
  ///
  /// In en, this message translates to:
  /// **'Provide Info'**
  String get appGuideFeatureDetailStep3;

  /// No description provided for @appGuideFeatureDetailStep4.
  ///
  /// In en, this message translates to:
  /// **'Save It'**
  String get appGuideFeatureDetailStep4;

  /// No description provided for @appGuideFeatureDetailFaqQ1.
  ///
  /// In en, this message translates to:
  /// **'Why is data not saving?'**
  String get appGuideFeatureDetailFaqQ1;

  /// No description provided for @appGuideFeatureDetailFaqA1.
  ///
  /// In en, this message translates to:
  /// **'Please check your internet connection or restart the app.'**
  String get appGuideFeatureDetailFaqA1;

  /// No description provided for @appGuideFeatureDetailFaqQ2.
  ///
  /// In en, this message translates to:
  /// **'How to change wrong info?'**
  String get appGuideFeatureDetailFaqQ2;

  /// No description provided for @appGuideFeatureDetailFaqA2.
  ///
  /// In en, this message translates to:
  /// **'Tap on the record and use the edit option to change it.'**
  String get appGuideFeatureDetailFaqA2;

  /// No description provided for @appGuideTutorialHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'App Overview & Usage'**
  String get appGuideTutorialHomeTitle;

  /// No description provided for @appGuideTutorialPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer Tracking & Kaza Record'**
  String get appGuideTutorialPrayerTitle;

  /// No description provided for @appGuideTutorialAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal Setup'**
  String get appGuideTutorialAmalTitle;

  /// No description provided for @appGuideTutorialRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders & Alarm Setup'**
  String get appGuideTutorialRemindersTitle;

  /// No description provided for @appGuideTutorialStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics & Reports'**
  String get appGuideTutorialStatsTitle;

  /// No description provided for @appGuideTutorialSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Backup & Sync'**
  String get appGuideTutorialSettingsTitle;

  /// No description provided for @appGuideLearnAppUsage.
  ///
  /// In en, this message translates to:
  /// **'Learn to Use the App'**
  String get appGuideLearnAppUsage;

  /// No description provided for @appGuideLearnAppUsageDesc.
  ///
  /// In en, this message translates to:
  /// **'Easily learn how every feature of the app works and where to find them.'**
  String get appGuideLearnAppUsageDesc;

  /// No description provided for @appGuideProgressText.
  ///
  /// In en, this message translates to:
  /// **'{viewed} out of {total} guides viewed'**
  String appGuideProgressText(int viewed, int total);

  /// No description provided for @appGuideSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Which feature do you want to learn about?'**
  String get appGuideSearchHint;

  /// No description provided for @appGuideFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get appGuideFilter;

  /// No description provided for @appGuideDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get appGuideDetails;

  /// No description provided for @appGuideTabFeatureGuide.
  ///
  /// In en, this message translates to:
  /// **'Feature Guide'**
  String get appGuideTabFeatureGuide;

  /// No description provided for @appGuideTabTutorials.
  ///
  /// In en, this message translates to:
  /// **'Tutorials'**
  String get appGuideTabTutorials;

  /// No description provided for @appGuideFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get appGuideFilterAll;

  /// No description provided for @appGuideFilterStart.
  ///
  /// In en, this message translates to:
  /// **'Start Here'**
  String get appGuideFilterStart;

  /// No description provided for @appGuideFilterPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get appGuideFilterPrayer;

  /// No description provided for @appGuideFilterAmal.
  ///
  /// In en, this message translates to:
  /// **'Amal'**
  String get appGuideFilterAmal;

  /// No description provided for @appGuideFilterReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get appGuideFilterReminders;

  /// No description provided for @appGuideFilterMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get appGuideFilterMore;

  /// No description provided for @appGuideBadgeNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get appGuideBadgeNew;

  /// No description provided for @appGuideDurationStr.
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String appGuideDurationStr(String time);

  /// No description provided for @appGuideViewInApp.
  ///
  /// In en, this message translates to:
  /// **'View in App'**
  String get appGuideViewInApp;

  /// No description provided for @appGuideComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon!'**
  String get appGuideComingSoon;

  /// No description provided for @appGuideWatchVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch Video'**
  String get appGuideWatchVideo;

  /// No description provided for @appGuideStartingGuide.
  ///
  /// In en, this message translates to:
  /// **'Starting guide...'**
  String get appGuideStartingGuide;

  /// No description provided for @appGuideUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get appGuideUnknown;

  /// No description provided for @appGuideDetailsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Detailed info not found'**
  String get appGuideDetailsNotFound;

  /// No description provided for @appGuideViewed.
  ///
  /// In en, this message translates to:
  /// **'Guide Viewed'**
  String get appGuideViewed;

  /// No description provided for @appGuideTabDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get appGuideTabDescription;

  /// No description provided for @appGuideTabWhatToDo.
  ///
  /// In en, this message translates to:
  /// **'What to do'**
  String get appGuideTabWhatToDo;

  /// No description provided for @appGuideTabIfProblem.
  ///
  /// In en, this message translates to:
  /// **'If there is a problem'**
  String get appGuideTabIfProblem;

  /// No description provided for @appGuideWhatYouCanDo.
  ///
  /// In en, this message translates to:
  /// **'Here is what you can do'**
  String get appGuideWhatYouCanDo;

  /// No description provided for @appGuideWhereToFind.
  ///
  /// In en, this message translates to:
  /// **'Where to find it'**
  String get appGuideWhereToFind;

  /// No description provided for @appGuideBriefSteps.
  ///
  /// In en, this message translates to:
  /// **'Brief steps'**
  String get appGuideBriefSteps;

  /// No description provided for @appGuideWatchTutorial.
  ///
  /// In en, this message translates to:
  /// **'Watch Tutorial'**
  String get appGuideWatchTutorial;

  /// No description provided for @appGuideWatchTutorialDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn this feature through a Walkthrough or video.'**
  String get appGuideWatchTutorialDesc;

  /// No description provided for @appGuideFeatureCategoryDuaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get appGuideFeatureCategoryDuaTitle;

  /// No description provided for @appGuideFeatureCategoryDuaDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore Quranic duas, masnoon duas, and dua collections.'**
  String get appGuideFeatureCategoryDuaDesc;

  /// No description provided for @appGuideTutorialDuaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua Tracking Usage'**
  String get appGuideTutorialDuaTitle;

  /// No description provided for @appGuideFeatureCategoryKazaTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get appGuideFeatureCategoryKazaTitle;

  /// No description provided for @appGuideFeatureCategoryKazaDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about missed prayers management.'**
  String get appGuideFeatureCategoryKazaDesc;

  /// No description provided for @appGuideTutorialKazaTitle.
  ///
  /// In en, this message translates to:
  /// **'Kaza Management Usage'**
  String get appGuideTutorialKazaTitle;

  /// No description provided for @appGuideFeatureCategoryRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get appGuideFeatureCategoryRoutineTitle;

  /// No description provided for @appGuideFeatureCategoryRoutineDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about smart routines.'**
  String get appGuideFeatureCategoryRoutineDesc;

  /// No description provided for @appGuideTutorialRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine Setup Usage'**
  String get appGuideTutorialRoutineTitle;

  /// No description provided for @appGuideFeatureCategoryDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikir'**
  String get appGuideFeatureCategoryDhikrTitle;

  /// No description provided for @appGuideFeatureCategoryDhikrDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about dhikr tracking.'**
  String get appGuideFeatureCategoryDhikrDesc;

  /// No description provided for @appGuideTutorialDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Usage'**
  String get appGuideTutorialDhikrTitle;

  /// No description provided for @appGuideFeatureCategoryReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get appGuideFeatureCategoryReadingTitle;

  /// No description provided for @appGuideFeatureCategoryReadingDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about reading quran and books.'**
  String get appGuideFeatureCategoryReadingDesc;

  /// No description provided for @appGuideTutorialReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Usage'**
  String get appGuideTutorialReadingTitle;

  /// No description provided for @appGuideFeatureCategoryReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get appGuideFeatureCategoryReflectionTitle;

  /// No description provided for @appGuideFeatureCategoryReflectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about personal reflection.'**
  String get appGuideFeatureCategoryReflectionDesc;

  /// No description provided for @appGuideTutorialReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reflection Usage'**
  String get appGuideTutorialReflectionTitle;

  /// No description provided for @appGuideFeatureCategorySharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Friend Sharing'**
  String get appGuideFeatureCategorySharingTitle;

  /// No description provided for @appGuideFeatureCategorySharingDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn about friend sharing.'**
  String get appGuideFeatureCategorySharingDesc;

  /// No description provided for @appGuideTutorialSharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing Usage'**
  String get appGuideTutorialSharingTitle;

  /// No description provided for @appGuideDetail_home_desc.
  ///
  /// In en, this message translates to:
  /// **'The Home Dashboard gives you an overview of your daily progress, quick tools access, and next best actions.'**
  String get appGuideDetail_home_desc;

  /// No description provided for @appGuideDetail_home_cap1.
  ///
  /// In en, this message translates to:
  /// **'View Today\'s Progress'**
  String get appGuideDetail_home_cap1;

  /// No description provided for @appGuideDetail_home_cap2.
  ///
  /// In en, this message translates to:
  /// **'Check Next Best Action'**
  String get appGuideDetail_home_cap2;

  /// No description provided for @appGuideDetail_home_cap3.
  ///
  /// In en, this message translates to:
  /// **'Quick Access to Tools'**
  String get appGuideDetail_home_cap3;

  /// No description provided for @appGuideDetail_home_cap4.
  ///
  /// In en, this message translates to:
  /// **'Daily Inspiration'**
  String get appGuideDetail_home_cap4;

  /// No description provided for @appGuideDetail_home_nav1.
  ///
  /// In en, this message translates to:
  /// **'App Open'**
  String get appGuideDetail_home_nav1;

  /// No description provided for @appGuideDetail_home_nav2.
  ///
  /// In en, this message translates to:
  /// **'Home Tab'**
  String get appGuideDetail_home_nav2;

  /// No description provided for @appGuideDetail_home_nav3.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get appGuideDetail_home_nav3;

  /// No description provided for @appGuideDetail_home_step1.
  ///
  /// In en, this message translates to:
  /// **'Open the app'**
  String get appGuideDetail_home_step1;

  /// No description provided for @appGuideDetail_home_step2.
  ///
  /// In en, this message translates to:
  /// **'View the top progress card'**
  String get appGuideDetail_home_step2;

  /// No description provided for @appGuideDetail_home_step3.
  ///
  /// In en, this message translates to:
  /// **'Check the next prayer/amal'**
  String get appGuideDetail_home_step3;

  /// No description provided for @appGuideDetail_home_step4.
  ///
  /// In en, this message translates to:
  /// **'Complete the suggested action'**
  String get appGuideDetail_home_step4;

  /// No description provided for @appGuideDetail_home_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'What is Next Best Action?'**
  String get appGuideDetail_home_faqQ1;

  /// No description provided for @appGuideDetail_home_faqA1.
  ///
  /// In en, this message translates to:
  /// **'It suggests the most important task you should do right now.'**
  String get appGuideDetail_home_faqA1;

  /// No description provided for @appGuideDetail_home_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'How is progress calculated?'**
  String get appGuideDetail_home_faqQ2;

  /// No description provided for @appGuideDetail_home_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Based on your completed prayers, amals, and routines for today.'**
  String get appGuideDetail_home_faqA2;

  /// No description provided for @appGuideDetail_prayer_desc.
  ///
  /// In en, this message translates to:
  /// **'Track your 5 daily prayers, view accurate prayer times, and build a consistent prayer habit.'**
  String get appGuideDetail_prayer_desc;

  /// No description provided for @appGuideDetail_prayer_cap1.
  ///
  /// In en, this message translates to:
  /// **'Log Daily Prayers'**
  String get appGuideDetail_prayer_cap1;

  /// No description provided for @appGuideDetail_prayer_cap2.
  ///
  /// In en, this message translates to:
  /// **'View Prayer Times'**
  String get appGuideDetail_prayer_cap2;

  /// No description provided for @appGuideDetail_prayer_cap3.
  ///
  /// In en, this message translates to:
  /// **'Track Jamaat vs Alone'**
  String get appGuideDetail_prayer_cap3;

  /// No description provided for @appGuideDetail_prayer_cap4.
  ///
  /// In en, this message translates to:
  /// **'Prayer Statistics'**
  String get appGuideDetail_prayer_cap4;

  /// No description provided for @appGuideDetail_prayer_nav1.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get appGuideDetail_prayer_nav1;

  /// No description provided for @appGuideDetail_prayer_nav2.
  ///
  /// In en, this message translates to:
  /// **'Prayer Tab'**
  String get appGuideDetail_prayer_nav2;

  /// No description provided for @appGuideDetail_prayer_nav3.
  ///
  /// In en, this message translates to:
  /// **'Tracker'**
  String get appGuideDetail_prayer_nav3;

  /// No description provided for @appGuideDetail_prayer_step1.
  ///
  /// In en, this message translates to:
  /// **'Go to Prayer Tab'**
  String get appGuideDetail_prayer_step1;

  /// No description provided for @appGuideDetail_prayer_step2.
  ///
  /// In en, this message translates to:
  /// **'Select the current prayer'**
  String get appGuideDetail_prayer_step2;

  /// No description provided for @appGuideDetail_prayer_step3.
  ///
  /// In en, this message translates to:
  /// **'Choose how you prayed (Jamaat/Alone)'**
  String get appGuideDetail_prayer_step3;

  /// No description provided for @appGuideDetail_prayer_step4.
  ///
  /// In en, this message translates to:
  /// **'Save to update your progress'**
  String get appGuideDetail_prayer_step4;

  /// No description provided for @appGuideDetail_prayer_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'How to edit a logged prayer?'**
  String get appGuideDetail_prayer_faqQ1;

  /// No description provided for @appGuideDetail_prayer_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Tap on the logged prayer again to change its status.'**
  String get appGuideDetail_prayer_faqA1;

  /// No description provided for @appGuideDetail_prayer_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Are the prayer times accurate?'**
  String get appGuideDetail_prayer_faqQ2;

  /// No description provided for @appGuideDetail_prayer_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, they are calculated based on your device location.'**
  String get appGuideDetail_prayer_faqA2;

  /// No description provided for @appGuideDetail_kaza_desc.
  ///
  /// In en, this message translates to:
  /// **'Manage your missed prayers (Kaza) efficiently and track your journey to complete them.'**
  String get appGuideDetail_kaza_desc;

  /// No description provided for @appGuideDetail_kaza_cap1.
  ///
  /// In en, this message translates to:
  /// **'Log Missed Prayers'**
  String get appGuideDetail_kaza_cap1;

  /// No description provided for @appGuideDetail_kaza_cap2.
  ///
  /// In en, this message translates to:
  /// **'Track Kaza Completion'**
  String get appGuideDetail_kaza_cap2;

  /// No description provided for @appGuideDetail_kaza_cap3.
  ///
  /// In en, this message translates to:
  /// **'View Remaining Kaza'**
  String get appGuideDetail_kaza_cap3;

  /// No description provided for @appGuideDetail_kaza_cap4.
  ///
  /// In en, this message translates to:
  /// **'Kaza History'**
  String get appGuideDetail_kaza_cap4;

  /// No description provided for @appGuideDetail_kaza_nav1.
  ///
  /// In en, this message translates to:
  /// **'Prayer Tab'**
  String get appGuideDetail_kaza_nav1;

  /// No description provided for @appGuideDetail_kaza_nav2.
  ///
  /// In en, this message translates to:
  /// **'Kaza Section'**
  String get appGuideDetail_kaza_nav2;

  /// No description provided for @appGuideDetail_kaza_nav3.
  ///
  /// In en, this message translates to:
  /// **'Manage Kaza'**
  String get appGuideDetail_kaza_nav3;

  /// No description provided for @appGuideDetail_kaza_step1.
  ///
  /// In en, this message translates to:
  /// **'Navigate to Kaza section'**
  String get appGuideDetail_kaza_step1;

  /// No description provided for @appGuideDetail_kaza_step2.
  ///
  /// In en, this message translates to:
  /// **'Add total missed prayers'**
  String get appGuideDetail_kaza_step2;

  /// No description provided for @appGuideDetail_kaza_step3.
  ///
  /// In en, this message translates to:
  /// **'Perform a Kaza prayer'**
  String get appGuideDetail_kaza_step3;

  /// No description provided for @appGuideDetail_kaza_step4.
  ///
  /// In en, this message translates to:
  /// **'Log it to decrease the count'**
  String get appGuideDetail_kaza_step4;

  /// No description provided for @appGuideDetail_kaza_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'How do I add old Kaza?'**
  String get appGuideDetail_kaza_faqQ1;

  /// No description provided for @appGuideDetail_kaza_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Use the \'Add Kaza\' button to input your estimated missed prayers.'**
  String get appGuideDetail_kaza_faqA1;

  /// No description provided for @appGuideDetail_kaza_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Can I track Kaza for specific prayers?'**
  String get appGuideDetail_kaza_faqQ2;

  /// No description provided for @appGuideDetail_kaza_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, you can manage Kaza for each of the 5 daily prayers separately.'**
  String get appGuideDetail_kaza_faqA2;

  /// No description provided for @appGuideDetail_amal_desc.
  ///
  /// In en, this message translates to:
  /// **'Keep track of your daily Islamic habits and tasks with the Amal tracker.'**
  String get appGuideDetail_amal_desc;

  /// No description provided for @appGuideDetail_amal_cap1.
  ///
  /// In en, this message translates to:
  /// **'Track Daily Habits'**
  String get appGuideDetail_amal_cap1;

  /// No description provided for @appGuideDetail_amal_cap2.
  ///
  /// In en, this message translates to:
  /// **'Custom Amal List'**
  String get appGuideDetail_amal_cap2;

  /// No description provided for @appGuideDetail_amal_cap3.
  ///
  /// In en, this message translates to:
  /// **'Daily Streaks'**
  String get appGuideDetail_amal_cap3;

  /// No description provided for @appGuideDetail_amal_cap4.
  ///
  /// In en, this message translates to:
  /// **'Amal History'**
  String get appGuideDetail_amal_cap4;

  /// No description provided for @appGuideDetail_amal_nav1.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get appGuideDetail_amal_nav1;

  /// No description provided for @appGuideDetail_amal_nav2.
  ///
  /// In en, this message translates to:
  /// **'Amal Tab'**
  String get appGuideDetail_amal_nav2;

  /// No description provided for @appGuideDetail_amal_nav3.
  ///
  /// In en, this message translates to:
  /// **'Daily Tasks'**
  String get appGuideDetail_amal_nav3;

  /// No description provided for @appGuideDetail_amal_step1.
  ///
  /// In en, this message translates to:
  /// **'Open the Amal Tab'**
  String get appGuideDetail_amal_step1;

  /// No description provided for @appGuideDetail_amal_step2.
  ///
  /// In en, this message translates to:
  /// **'View your daily tasks'**
  String get appGuideDetail_amal_step2;

  /// No description provided for @appGuideDetail_amal_step3.
  ///
  /// In en, this message translates to:
  /// **'Tap to mark a task as done'**
  String get appGuideDetail_amal_step3;

  /// No description provided for @appGuideDetail_amal_step4.
  ///
  /// In en, this message translates to:
  /// **'Build a daily streak'**
  String get appGuideDetail_amal_step4;

  /// No description provided for @appGuideDetail_amal_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Can I add custom Amal?'**
  String get appGuideDetail_amal_faqQ1;

  /// No description provided for @appGuideDetail_amal_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes, you can create and add your own custom tasks.'**
  String get appGuideDetail_amal_faqA1;

  /// No description provided for @appGuideDetail_amal_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'What happens if I miss a day?'**
  String get appGuideDetail_amal_faqQ2;

  /// No description provided for @appGuideDetail_amal_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Your streak will reset, but your history is safely kept.'**
  String get appGuideDetail_amal_faqA2;

  /// No description provided for @appGuideDetail_dhikr_desc.
  ///
  /// In en, this message translates to:
  /// **'A digital Tasbih counter to help you perform Dhikr and track your daily targets.'**
  String get appGuideDetail_dhikr_desc;

  /// No description provided for @appGuideDetail_dhikr_cap1.
  ///
  /// In en, this message translates to:
  /// **'Digital Counter'**
  String get appGuideDetail_dhikr_cap1;

  /// No description provided for @appGuideDetail_dhikr_cap2.
  ///
  /// In en, this message translates to:
  /// **'Set Daily Targets'**
  String get appGuideDetail_dhikr_cap2;

  /// No description provided for @appGuideDetail_dhikr_cap3.
  ///
  /// In en, this message translates to:
  /// **'Multiple Dhikr Types'**
  String get appGuideDetail_dhikr_cap3;

  /// No description provided for @appGuideDetail_dhikr_cap4.
  ///
  /// In en, this message translates to:
  /// **'Vibration Feedback'**
  String get appGuideDetail_dhikr_cap4;

  /// No description provided for @appGuideDetail_dhikr_nav1.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get appGuideDetail_dhikr_nav1;

  /// No description provided for @appGuideDetail_dhikr_nav2.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get appGuideDetail_dhikr_nav2;

  /// No description provided for @appGuideDetail_dhikr_nav3.
  ///
  /// In en, this message translates to:
  /// **'Tasbih'**
  String get appGuideDetail_dhikr_nav3;

  /// No description provided for @appGuideDetail_dhikr_step1.
  ///
  /// In en, this message translates to:
  /// **'Select a Dhikr from the list'**
  String get appGuideDetail_dhikr_step1;

  /// No description provided for @appGuideDetail_dhikr_step2.
  ///
  /// In en, this message translates to:
  /// **'Set a target count'**
  String get appGuideDetail_dhikr_step2;

  /// No description provided for @appGuideDetail_dhikr_step3.
  ///
  /// In en, this message translates to:
  /// **'Tap the screen to count'**
  String get appGuideDetail_dhikr_step3;

  /// No description provided for @appGuideDetail_dhikr_step4.
  ///
  /// In en, this message translates to:
  /// **'Complete the target'**
  String get appGuideDetail_dhikr_step4;

  /// No description provided for @appGuideDetail_dhikr_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'How do I reset the counter?'**
  String get appGuideDetail_dhikr_faqQ1;

  /// No description provided for @appGuideDetail_dhikr_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Tap the reset icon located near the counter.'**
  String get appGuideDetail_dhikr_faqA1;

  /// No description provided for @appGuideDetail_dhikr_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Does it work with screen off?'**
  String get appGuideDetail_dhikr_faqQ2;

  /// No description provided for @appGuideDetail_dhikr_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, you can use the volume buttons to count without looking.'**
  String get appGuideDetail_dhikr_faqA2;

  /// No description provided for @appGuideDetail_reading_desc.
  ///
  /// In en, this message translates to:
  /// **'Read the Quran and Islamic books with tracking for your daily reading goals.'**
  String get appGuideDetail_reading_desc;

  /// No description provided for @appGuideDetail_reading_cap1.
  ///
  /// In en, this message translates to:
  /// **'Quran Reading'**
  String get appGuideDetail_reading_cap1;

  /// No description provided for @appGuideDetail_reading_cap2.
  ///
  /// In en, this message translates to:
  /// **'Bookmark Pages'**
  String get appGuideDetail_reading_cap2;

  /// No description provided for @appGuideDetail_reading_cap3.
  ///
  /// In en, this message translates to:
  /// **'Track Reading Time'**
  String get appGuideDetail_reading_cap3;

  /// No description provided for @appGuideDetail_reading_cap4.
  ///
  /// In en, this message translates to:
  /// **'Set Reading Goals'**
  String get appGuideDetail_reading_cap4;

  /// No description provided for @appGuideDetail_reading_nav1.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get appGuideDetail_reading_nav1;

  /// No description provided for @appGuideDetail_reading_nav2.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get appGuideDetail_reading_nav2;

  /// No description provided for @appGuideDetail_reading_nav3.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get appGuideDetail_reading_nav3;

  /// No description provided for @appGuideDetail_reading_step1.
  ///
  /// In en, this message translates to:
  /// **'Open the Reading section'**
  String get appGuideDetail_reading_step1;

  /// No description provided for @appGuideDetail_reading_step2.
  ///
  /// In en, this message translates to:
  /// **'Select a Surah or Book'**
  String get appGuideDetail_reading_step2;

  /// No description provided for @appGuideDetail_reading_step3.
  ///
  /// In en, this message translates to:
  /// **'Read and add bookmarks'**
  String get appGuideDetail_reading_step3;

  /// No description provided for @appGuideDetail_reading_step4.
  ///
  /// In en, this message translates to:
  /// **'Log your daily reading'**
  String get appGuideDetail_reading_step4;

  /// No description provided for @appGuideDetail_reading_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Can I save my reading position?'**
  String get appGuideDetail_reading_faqQ1;

  /// No description provided for @appGuideDetail_reading_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes, the app automatically saves your last read position.'**
  String get appGuideDetail_reading_faqA1;

  /// No description provided for @appGuideDetail_reading_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Are there translations available?'**
  String get appGuideDetail_reading_faqQ2;

  /// No description provided for @appGuideDetail_reading_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, multiple translations are available in the settings.'**
  String get appGuideDetail_reading_faqA2;

  /// No description provided for @appGuideDetail_reminders_desc.
  ///
  /// In en, this message translates to:
  /// **'Set custom reminders and strong alarms for prayers and daily Islamic habits.'**
  String get appGuideDetail_reminders_desc;

  /// No description provided for @appGuideDetail_reminders_cap1.
  ///
  /// In en, this message translates to:
  /// **'Prayer Alarms'**
  String get appGuideDetail_reminders_cap1;

  /// No description provided for @appGuideDetail_reminders_cap2.
  ///
  /// In en, this message translates to:
  /// **'Custom Reminders'**
  String get appGuideDetail_reminders_cap2;

  /// No description provided for @appGuideDetail_reminders_cap3.
  ///
  /// In en, this message translates to:
  /// **'Strong Alarm Mode'**
  String get appGuideDetail_reminders_cap3;

  /// No description provided for @appGuideDetail_reminders_cap4.
  ///
  /// In en, this message translates to:
  /// **'Snooze Options'**
  String get appGuideDetail_reminders_cap4;

  /// No description provided for @appGuideDetail_reminders_nav1.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get appGuideDetail_reminders_nav1;

  /// No description provided for @appGuideDetail_reminders_nav2.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get appGuideDetail_reminders_nav2;

  /// No description provided for @appGuideDetail_reminders_nav3.
  ///
  /// In en, this message translates to:
  /// **'Manage Alarms'**
  String get appGuideDetail_reminders_nav3;

  /// No description provided for @appGuideDetail_reminders_step1.
  ///
  /// In en, this message translates to:
  /// **'Go to Reminders'**
  String get appGuideDetail_reminders_step1;

  /// No description provided for @appGuideDetail_reminders_step2.
  ///
  /// In en, this message translates to:
  /// **'Tap Add Reminder'**
  String get appGuideDetail_reminders_step2;

  /// No description provided for @appGuideDetail_reminders_step3.
  ///
  /// In en, this message translates to:
  /// **'Set time and frequency'**
  String get appGuideDetail_reminders_step3;

  /// No description provided for @appGuideDetail_reminders_step4.
  ///
  /// In en, this message translates to:
  /// **'Save the alarm'**
  String get appGuideDetail_reminders_step4;

  /// No description provided for @appGuideDetail_reminders_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Why didn\'t my alarm ring?'**
  String get appGuideDetail_reminders_faqQ1;

  /// No description provided for @appGuideDetail_reminders_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Please ensure the app has notification and alarm permissions.'**
  String get appGuideDetail_reminders_faqA1;

  /// No description provided for @appGuideDetail_reminders_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'What is Strong Alarm?'**
  String get appGuideDetail_reminders_faqQ2;

  /// No description provided for @appGuideDetail_reminders_faqA2.
  ///
  /// In en, this message translates to:
  /// **'It requires you to solve a task or confirm to turn it off.'**
  String get appGuideDetail_reminders_faqA2;

  /// No description provided for @appGuideDetail_routine_desc.
  ///
  /// In en, this message translates to:
  /// **'Create smart routines to group multiple tasks and amals for specific times of the day.'**
  String get appGuideDetail_routine_desc;

  /// No description provided for @appGuideDetail_routine_cap1.
  ///
  /// In en, this message translates to:
  /// **'Morning/Evening Routines'**
  String get appGuideDetail_routine_cap1;

  /// No description provided for @appGuideDetail_routine_cap2.
  ///
  /// In en, this message translates to:
  /// **'Grouped Tasks'**
  String get appGuideDetail_routine_cap2;

  /// No description provided for @appGuideDetail_routine_cap3.
  ///
  /// In en, this message translates to:
  /// **'Routine Reminders'**
  String get appGuideDetail_routine_cap3;

  /// No description provided for @appGuideDetail_routine_cap4.
  ///
  /// In en, this message translates to:
  /// **'Progress Tracking'**
  String get appGuideDetail_routine_cap4;

  /// No description provided for @appGuideDetail_routine_nav1.
  ///
  /// In en, this message translates to:
  /// **'Amal Tab'**
  String get appGuideDetail_routine_nav1;

  /// No description provided for @appGuideDetail_routine_nav2.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get appGuideDetail_routine_nav2;

  /// No description provided for @appGuideDetail_routine_nav3.
  ///
  /// In en, this message translates to:
  /// **'My Routines'**
  String get appGuideDetail_routine_nav3;

  /// No description provided for @appGuideDetail_routine_step1.
  ///
  /// In en, this message translates to:
  /// **'Create a new Routine'**
  String get appGuideDetail_routine_step1;

  /// No description provided for @appGuideDetail_routine_step2.
  ///
  /// In en, this message translates to:
  /// **'Add tasks to the routine'**
  String get appGuideDetail_routine_step2;

  /// No description provided for @appGuideDetail_routine_step3.
  ///
  /// In en, this message translates to:
  /// **'Set a specific time'**
  String get appGuideDetail_routine_step3;

  /// No description provided for @appGuideDetail_routine_step4.
  ///
  /// In en, this message translates to:
  /// **'Complete tasks together'**
  String get appGuideDetail_routine_step4;

  /// No description provided for @appGuideDetail_routine_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Can I share my routine?'**
  String get appGuideDetail_routine_faqQ1;

  /// No description provided for @appGuideDetail_routine_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Currently, routines are private to your device.'**
  String get appGuideDetail_routine_faqA1;

  /// No description provided for @appGuideDetail_routine_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'How is routine progress tracked?'**
  String get appGuideDetail_routine_faqQ2;

  /// No description provided for @appGuideDetail_routine_faqA2.
  ///
  /// In en, this message translates to:
  /// **'It completes when all tasks inside it are checked.'**
  String get appGuideDetail_routine_faqA2;

  /// No description provided for @appGuideDetail_dua_desc.
  ///
  /// In en, this message translates to:
  /// **'Access a vast collection of Quranic and Masnoon Duas for every occasion.'**
  String get appGuideDetail_dua_desc;

  /// No description provided for @appGuideDetail_dua_cap1.
  ///
  /// In en, this message translates to:
  /// **'Categorized Duas'**
  String get appGuideDetail_dua_cap1;

  /// No description provided for @appGuideDetail_dua_cap2.
  ///
  /// In en, this message translates to:
  /// **'Arabic, Translation & Transliteration'**
  String get appGuideDetail_dua_cap2;

  /// No description provided for @appGuideDetail_dua_cap3.
  ///
  /// In en, this message translates to:
  /// **'Favorite Duas'**
  String get appGuideDetail_dua_cap3;

  /// No description provided for @appGuideDetail_dua_cap4.
  ///
  /// In en, this message translates to:
  /// **'Search Functionality'**
  String get appGuideDetail_dua_cap4;

  /// No description provided for @appGuideDetail_dua_nav1.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get appGuideDetail_dua_nav1;

  /// No description provided for @appGuideDetail_dua_nav2.
  ///
  /// In en, this message translates to:
  /// **'Dua'**
  String get appGuideDetail_dua_nav2;

  /// No description provided for @appGuideDetail_dua_nav3.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get appGuideDetail_dua_nav3;

  /// No description provided for @appGuideDetail_dua_step1.
  ///
  /// In en, this message translates to:
  /// **'Open Dua section'**
  String get appGuideDetail_dua_step1;

  /// No description provided for @appGuideDetail_dua_step2.
  ///
  /// In en, this message translates to:
  /// **'Browse by category'**
  String get appGuideDetail_dua_step2;

  /// No description provided for @appGuideDetail_dua_step3.
  ///
  /// In en, this message translates to:
  /// **'Read the Dua'**
  String get appGuideDetail_dua_step3;

  /// No description provided for @appGuideDetail_dua_step4.
  ///
  /// In en, this message translates to:
  /// **'Tap heart to favorite'**
  String get appGuideDetail_dua_step4;

  /// No description provided for @appGuideDetail_dua_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Are audio recitations available?'**
  String get appGuideDetail_dua_faqQ1;

  /// No description provided for @appGuideDetail_dua_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes, many Duas have audio recitations you can play.'**
  String get appGuideDetail_dua_faqA1;

  /// No description provided for @appGuideDetail_dua_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Can I copy the text?'**
  String get appGuideDetail_dua_faqQ2;

  /// No description provided for @appGuideDetail_dua_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, long press on the Dua to copy its text.'**
  String get appGuideDetail_dua_faqA2;

  /// No description provided for @appGuideDetail_stats_desc.
  ///
  /// In en, this message translates to:
  /// **'Visualize your religious progress over time with detailed charts and statistics.'**
  String get appGuideDetail_stats_desc;

  /// No description provided for @appGuideDetail_stats_cap1.
  ///
  /// In en, this message translates to:
  /// **'Weekly/Monthly Charts'**
  String get appGuideDetail_stats_cap1;

  /// No description provided for @appGuideDetail_stats_cap2.
  ///
  /// In en, this message translates to:
  /// **'Prayer Consistency'**
  String get appGuideDetail_stats_cap2;

  /// No description provided for @appGuideDetail_stats_cap3.
  ///
  /// In en, this message translates to:
  /// **'Amal Completion Rate'**
  String get appGuideDetail_stats_cap3;

  /// No description provided for @appGuideDetail_stats_cap4.
  ///
  /// In en, this message translates to:
  /// **'Export Data'**
  String get appGuideDetail_stats_cap4;

  /// No description provided for @appGuideDetail_stats_nav1.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get appGuideDetail_stats_nav1;

  /// No description provided for @appGuideDetail_stats_nav2.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get appGuideDetail_stats_nav2;

  /// No description provided for @appGuideDetail_stats_nav3.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get appGuideDetail_stats_nav3;

  /// No description provided for @appGuideDetail_stats_step1.
  ///
  /// In en, this message translates to:
  /// **'Navigate to Stats tab'**
  String get appGuideDetail_stats_step1;

  /// No description provided for @appGuideDetail_stats_step2.
  ///
  /// In en, this message translates to:
  /// **'Select time period'**
  String get appGuideDetail_stats_step2;

  /// No description provided for @appGuideDetail_stats_step3.
  ///
  /// In en, this message translates to:
  /// **'View your progress charts'**
  String get appGuideDetail_stats_step3;

  /// No description provided for @appGuideDetail_stats_step4.
  ///
  /// In en, this message translates to:
  /// **'Analyze your habits'**
  String get appGuideDetail_stats_step4;

  /// No description provided for @appGuideDetail_stats_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'How far back can I see my stats?'**
  String get appGuideDetail_stats_faqQ1;

  /// No description provided for @appGuideDetail_stats_faqA1.
  ///
  /// In en, this message translates to:
  /// **'You can view your data since the day you started using the app.'**
  String get appGuideDetail_stats_faqA1;

  /// No description provided for @appGuideDetail_stats_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Can I export my report?'**
  String get appGuideDetail_stats_faqQ2;

  /// No description provided for @appGuideDetail_stats_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, you can export your monthly summary from the settings.'**
  String get appGuideDetail_stats_faqA2;

  /// No description provided for @appGuideDetail_reflection_desc.
  ///
  /// In en, this message translates to:
  /// **'A personal journal to write down your thoughts, gratitude, and daily Islamic reflections.'**
  String get appGuideDetail_reflection_desc;

  /// No description provided for @appGuideDetail_reflection_cap1.
  ///
  /// In en, this message translates to:
  /// **'Daily Journaling'**
  String get appGuideDetail_reflection_cap1;

  /// No description provided for @appGuideDetail_reflection_cap2.
  ///
  /// In en, this message translates to:
  /// **'Gratitude Prompts'**
  String get appGuideDetail_reflection_cap2;

  /// No description provided for @appGuideDetail_reflection_cap3.
  ///
  /// In en, this message translates to:
  /// **'Private & Secure'**
  String get appGuideDetail_reflection_cap3;

  /// No description provided for @appGuideDetail_reflection_cap4.
  ///
  /// In en, this message translates to:
  /// **'Reflection History'**
  String get appGuideDetail_reflection_cap4;

  /// No description provided for @appGuideDetail_reflection_nav1.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get appGuideDetail_reflection_nav1;

  /// No description provided for @appGuideDetail_reflection_nav2.
  ///
  /// In en, this message translates to:
  /// **'Reflection'**
  String get appGuideDetail_reflection_nav2;

  /// No description provided for @appGuideDetail_reflection_nav3.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get appGuideDetail_reflection_nav3;

  /// No description provided for @appGuideDetail_reflection_step1.
  ///
  /// In en, this message translates to:
  /// **'Open Reflection'**
  String get appGuideDetail_reflection_step1;

  /// No description provided for @appGuideDetail_reflection_step2.
  ///
  /// In en, this message translates to:
  /// **'Tap \'New Entry\''**
  String get appGuideDetail_reflection_step2;

  /// No description provided for @appGuideDetail_reflection_step3.
  ///
  /// In en, this message translates to:
  /// **'Write your thoughts'**
  String get appGuideDetail_reflection_step3;

  /// No description provided for @appGuideDetail_reflection_step4.
  ///
  /// In en, this message translates to:
  /// **'Save your reflection'**
  String get appGuideDetail_reflection_step4;

  /// No description provided for @appGuideDetail_reflection_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Is my journal private?'**
  String get appGuideDetail_reflection_faqQ1;

  /// No description provided for @appGuideDetail_reflection_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes, your reflections are stored securely on your device.'**
  String get appGuideDetail_reflection_faqA1;

  /// No description provided for @appGuideDetail_reflection_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Can I lock the reflection section?'**
  String get appGuideDetail_reflection_faqQ2;

  /// No description provided for @appGuideDetail_reflection_faqA2.
  ///
  /// In en, this message translates to:
  /// **'You can enable app-lock from the security settings.'**
  String get appGuideDetail_reflection_faqA2;

  /// No description provided for @appGuideDetail_sharing_desc.
  ///
  /// In en, this message translates to:
  /// **'Connect with friends to share your progress and motivate each other.'**
  String get appGuideDetail_sharing_desc;

  /// No description provided for @appGuideDetail_sharing_cap1.
  ///
  /// In en, this message translates to:
  /// **'Add Friends'**
  String get appGuideDetail_sharing_cap1;

  /// No description provided for @appGuideDetail_sharing_cap2.
  ///
  /// In en, this message translates to:
  /// **'Share Milestones'**
  String get appGuideDetail_sharing_cap2;

  /// No description provided for @appGuideDetail_sharing_cap3.
  ///
  /// In en, this message translates to:
  /// **'Motivation Board'**
  String get appGuideDetail_sharing_cap3;

  /// No description provided for @appGuideDetail_sharing_cap4.
  ///
  /// In en, this message translates to:
  /// **'Privacy Controls'**
  String get appGuideDetail_sharing_cap4;

  /// No description provided for @appGuideDetail_sharing_nav1.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get appGuideDetail_sharing_nav1;

  /// No description provided for @appGuideDetail_sharing_nav2.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get appGuideDetail_sharing_nav2;

  /// No description provided for @appGuideDetail_sharing_nav3.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get appGuideDetail_sharing_nav3;

  /// No description provided for @appGuideDetail_sharing_step1.
  ///
  /// In en, this message translates to:
  /// **'Go to Friends section'**
  String get appGuideDetail_sharing_step1;

  /// No description provided for @appGuideDetail_sharing_step2.
  ///
  /// In en, this message translates to:
  /// **'Send a friend request'**
  String get appGuideDetail_sharing_step2;

  /// No description provided for @appGuideDetail_sharing_step3.
  ///
  /// In en, this message translates to:
  /// **'Share your daily progress'**
  String get appGuideDetail_sharing_step3;

  /// No description provided for @appGuideDetail_sharing_step4.
  ///
  /// In en, this message translates to:
  /// **'Motivate your friends'**
  String get appGuideDetail_sharing_step4;

  /// No description provided for @appGuideDetail_sharing_faqQ1.
  ///
  /// In en, this message translates to:
  /// **'What data is shared?'**
  String get appGuideDetail_sharing_faqQ1;

  /// No description provided for @appGuideDetail_sharing_faqA1.
  ///
  /// In en, this message translates to:
  /// **'Only the milestones you explicitly choose to share.'**
  String get appGuideDetail_sharing_faqA1;

  /// No description provided for @appGuideDetail_sharing_faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Can I remove a friend?'**
  String get appGuideDetail_sharing_faqQ2;

  /// No description provided for @appGuideDetail_sharing_faqA2.
  ///
  /// In en, this message translates to:
  /// **'Yes, you can manage your friends list at any time.'**
  String get appGuideDetail_sharing_faqA2;

  /// No description provided for @appGuideNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get appGuideNew;

  /// No description provided for @locationMethodTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you want to set your location?'**
  String get locationMethodTitle;

  /// No description provided for @locationMethodGps.
  ///
  /// In en, this message translates to:
  /// **'Detect via GPS (Auto)'**
  String get locationMethodGps;

  /// No description provided for @locationMethodGpsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically find your current city'**
  String get locationMethodGpsSubtitle;

  /// No description provided for @locationMethodManual.
  ///
  /// In en, this message translates to:
  /// **'Select Manually'**
  String get locationMethodManual;

  /// No description provided for @locationMethodManualSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your district from a list'**
  String get locationMethodManualSubtitle;

  /// No description provided for @locationSettingsUpdateBtn.
  ///
  /// In en, this message translates to:
  /// **'Update Location'**
  String get locationSettingsUpdateBtn;

  /// No description provided for @showcaseKazaLifetimeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Lifetime Balance'**
  String get showcaseKazaLifetimeEditTitle;

  /// No description provided for @showcaseKazaLifetimeEditDesc.
  ///
  /// In en, this message translates to:
  /// **'Manually update your total pending kazas if you calculated them externally.'**
  String get showcaseKazaLifetimeEditDesc;

  /// No description provided for @showcaseKazaLifetimeStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lifetime Statistics'**
  String get showcaseKazaLifetimeStatsTitle;

  /// No description provided for @showcaseKazaLifetimeStatsDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your overall pending kazas and see how many you\'ve completed this month.'**
  String get showcaseKazaLifetimeStatsDesc;

  /// No description provided for @showcaseKazaLifetimeListTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer-by-Prayer Tracker'**
  String get showcaseKazaLifetimeListTitle;

  /// No description provided for @showcaseKazaLifetimeListDesc.
  ///
  /// In en, this message translates to:
  /// **'View and manage pending kazas for each specific prayer.'**
  String get showcaseKazaLifetimeListDesc;

  /// No description provided for @showcaseKazaMonthlySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Summary'**
  String get showcaseKazaMonthlySummaryTitle;

  /// No description provided for @showcaseKazaMonthlySummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Get a quick overview of your kaza performance for the selected month.'**
  String get showcaseKazaMonthlySummaryDesc;

  /// No description provided for @showcaseKazaMonthlyProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Progress'**
  String get showcaseKazaMonthlyProgressTitle;

  /// No description provided for @showcaseKazaMonthlyProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'See how many new kazas you missed versus how many older ones you made up.'**
  String get showcaseKazaMonthlyProgressDesc;

  /// No description provided for @showcaseKazaMonthlyBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress Breakdown'**
  String get showcaseKazaMonthlyBreakdownTitle;

  /// No description provided for @showcaseKazaMonthlyBreakdownDesc.
  ///
  /// In en, this message translates to:
  /// **'A detailed breakdown of all the kazas completed during this month.'**
  String get showcaseKazaMonthlyBreakdownDesc;

  /// No description provided for @showcaseKazaMonthlyInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Insights'**
  String get showcaseKazaMonthlyInsightsTitle;

  /// No description provided for @showcaseKazaMonthlyInsightsDesc.
  ///
  /// In en, this message translates to:
  /// **'Helpful tips and insights based on your kaza tracking habits.'**
  String get showcaseKazaMonthlyInsightsDesc;

  /// No description provided for @showcaseKazaRecentTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Kazas'**
  String get showcaseKazaRecentTabTitle;

  /// No description provided for @showcaseKazaRecentTabDesc.
  ///
  /// In en, this message translates to:
  /// **'View and manage kazas from the current and previous months.'**
  String get showcaseKazaRecentTabDesc;

  /// No description provided for @showcaseKazaDayDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Day Details'**
  String get showcaseKazaDayDetailsTitle;

  /// No description provided for @showcaseKazaDayDetailsDesc.
  ///
  /// In en, this message translates to:
  /// **'View exactly which prayers were missed on this specific day.'**
  String get showcaseKazaDayDetailsDesc;

  /// No description provided for @showcaseReflectionDateSwitcherTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Date'**
  String get showcaseReflectionDateSwitcherTitle;

  /// No description provided for @showcaseReflectionDateSwitcherDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch between today and the previous 6 days to view or edit reflections.'**
  String get showcaseReflectionDateSwitcherDesc;

  /// No description provided for @showcaseReflectionDailyTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Muhasabah'**
  String get showcaseReflectionDailyTabTitle;

  /// No description provided for @showcaseReflectionDailyTabDesc.
  ///
  /// In en, this message translates to:
  /// **'Take account of your day at its end. There is one muhasabah a day; saving again updates it.'**
  String get showcaseReflectionDailyTabDesc;

  /// No description provided for @showcaseReflectionMoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s mood'**
  String get showcaseReflectionMoodTitle;

  /// No description provided for @showcaseReflectionMoodDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap a chip for how your heart is today.'**
  String get showcaseReflectionMoodDesc;

  /// No description provided for @showcaseReflectionShortNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Short Note'**
  String get showcaseReflectionShortNoteTitle;

  /// No description provided for @showcaseReflectionShortNoteDesc.
  ///
  /// In en, this message translates to:
  /// **'Write down anything special about today if you like. It\'s optional.'**
  String get showcaseReflectionShortNoteDesc;

  /// No description provided for @showcaseReflectionIntentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow\'s intention'**
  String get showcaseReflectionIntentionTitle;

  /// No description provided for @showcaseReflectionIntentionDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick an intention for tomorrow from the chips or write your own.'**
  String get showcaseReflectionIntentionDesc;

  /// No description provided for @showcaseReflectionDeeperTitle.
  ///
  /// In en, this message translates to:
  /// **'Deeper Reflection'**
  String get showcaseReflectionDeeperTitle;

  /// No description provided for @showcaseReflectionDeeperDesc.
  ///
  /// In en, this message translates to:
  /// **'Review your gratitude, mistakes, and good deeds in detail.'**
  String get showcaseReflectionDeeperDesc;

  /// No description provided for @showcaseReflectionSelfTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Self-Correction'**
  String get showcaseReflectionSelfTabTitle;

  /// No description provided for @showcaseReflectionSelfTabDesc.
  ///
  /// In en, this message translates to:
  /// **'Write down a mistake and decide how you\'ll correct it. Add as many as you need in a day.'**
  String get showcaseReflectionSelfTabDesc;

  /// No description provided for @showcaseReflectionMistakesTitle.
  ///
  /// In en, this message translates to:
  /// **'Mistake and correction'**
  String get showcaseReflectionMistakesTitle;

  /// No description provided for @showcaseReflectionMistakesDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick the mistake and the correction from the chips or write your own, then save privately.'**
  String get showcaseReflectionMistakesDesc;

  /// No description provided for @showcaseReflectionOngoingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending corrections'**
  String get showcaseReflectionOngoingTitle;

  /// No description provided for @showcaseReflectionOngoingDesc.
  ///
  /// In en, this message translates to:
  /// **'Corrections still to do. Tap \"Done\" when you\'ve finished one.'**
  String get showcaseReflectionOngoingDesc;

  /// No description provided for @showcaseReflectionHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent History'**
  String get showcaseReflectionHistoryTitle;

  /// No description provided for @showcaseReflectionHistoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Your earlier entries. Tap one to see it, edit it or delete it.'**
  String get showcaseReflectionHistoryDesc;

  /// No description provided for @showcaseRoutineSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Routine'**
  String get showcaseRoutineSummaryTitle;

  /// No description provided for @showcaseRoutineSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your overall daily routine progress or view empty state status here.'**
  String get showcaseRoutineSummaryDesc;

  /// No description provided for @showcaseRoutineSlotSelectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Slot Filter'**
  String get showcaseRoutineSlotSelectorTitle;

  /// No description provided for @showcaseRoutineSlotSelectorDesc.
  ///
  /// In en, this message translates to:
  /// **'Jump between your routine times, from Tahajjud, After Fajr and Duha to Before sleep.'**
  String get showcaseRoutineSlotSelectorDesc;

  /// No description provided for @showcaseRoutineSlotHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time-based Slots'**
  String get showcaseRoutineSlotHeaderTitle;

  /// No description provided for @showcaseRoutineSlotHeaderDesc.
  ///
  /// In en, this message translates to:
  /// **'Your routine follows the prayer times and parts of the day (like After Fajr, Duha, Before sleep), so each task comes up at its time.'**
  String get showcaseRoutineSlotHeaderDesc;

  /// No description provided for @showcaseRoutineTaskListTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine Tasks'**
  String get showcaseRoutineTaskListTitle;

  /// No description provided for @showcaseRoutineTaskListDesc.
  ///
  /// In en, this message translates to:
  /// **'This is your all-in-one control center. Direct actions are supported for all items: mark Amals as Done, increment Dhikr counters with one tap, update Reading progress, and tap Duas to read them instantly! You can also drag the handle on the right to reorder.'**
  String get showcaseRoutineTaskListDesc;

  /// No description provided for @routineShowcaseAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark Amal Done'**
  String get routineShowcaseAmalTitle;

  /// No description provided for @routineShowcaseAmalDesc.
  ///
  /// In en, this message translates to:
  /// **'Tick an amal done right from the routine, no need to open the Amal page.'**
  String get routineShowcaseAmalDesc;

  /// No description provided for @routineShowcaseDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Dhikr Counter'**
  String get routineShowcaseDhikrTitle;

  /// No description provided for @routineShowcaseDhikrDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap \"+\" to count this time\'s dhikr right from the routine; the count shows on the Dhikr page too.'**
  String get routineShowcaseDhikrDesc;

  /// No description provided for @routineShowcaseReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Reading'**
  String get routineShowcaseReadingTitle;

  /// No description provided for @routineShowcaseReadingDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap the update button to note how many pages or minutes you read today.'**
  String get routineShowcaseReadingDesc;

  /// No description provided for @routineShowcaseDuaTitle.
  ///
  /// In en, this message translates to:
  /// **'Read Duas Directly'**
  String get routineShowcaseDuaTitle;

  /// No description provided for @routineShowcaseDuaDesc.
  ///
  /// In en, this message translates to:
  /// **'Simply tap on any Dua card to open and read the full Arabic, meaning, and translation immediately!'**
  String get routineShowcaseDuaDesc;

  /// No description provided for @showcaseRoutineAddTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get showcaseRoutineAddTaskTitle;

  /// No description provided for @showcaseRoutineAddTaskDesc.
  ///
  /// In en, this message translates to:
  /// **'Assign your existing amals, dhikrs, or custom habits into this specific time slot.'**
  String get showcaseRoutineAddTaskDesc;

  /// No description provided for @showcaseSharingHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted Circle'**
  String get showcaseSharingHeaderTitle;

  /// No description provided for @showcaseSharingHeaderDesc.
  ///
  /// In en, this message translates to:
  /// **'Welcome to mutual accountability. Share your progress summary with people you trust while keeping personal logs completely private.'**
  String get showcaseSharingHeaderDesc;

  /// No description provided for @showcaseSharingSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing Status'**
  String get showcaseSharingSummaryTitle;

  /// No description provided for @showcaseSharingSummaryDesc.
  ///
  /// In en, this message translates to:
  /// **'View your current connection status and sharing mode summary here.'**
  String get showcaseSharingSummaryDesc;

  /// No description provided for @showcaseSharingConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Connected Friends'**
  String get showcaseSharingConnectedTitle;

  /// No description provided for @showcaseSharingConnectedDesc.
  ///
  /// In en, this message translates to:
  /// **'View the list of all accepted friends currently connected to your mutual accountability circle.'**
  String get showcaseSharingConnectedDesc;

  /// No description provided for @showcaseSharingPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending Connections'**
  String get showcaseSharingPendingTitle;

  /// No description provided for @showcaseSharingPendingDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage incoming friend requests or check the status of invitations you have sent.'**
  String get showcaseSharingPendingDesc;

  /// No description provided for @showcaseSharingAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get showcaseSharingAddTitle;

  /// No description provided for @showcaseSharingAddDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch to this tab to search for friends by their email address and invite them to your trusted circle.'**
  String get showcaseSharingAddDesc;

  /// No description provided for @showcaseSharingDisconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect Anytime'**
  String get showcaseSharingDisconnectTitle;

  /// No description provided for @showcaseSharingDisconnectDesc.
  ///
  /// In en, this message translates to:
  /// **'Use the menu next to your friend\'s name to stop sharing or remove the connection at any time.'**
  String get showcaseSharingDisconnectDesc;

  /// No description provided for @showcaseAppGuideFeatureTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Feature Guides Tab'**
  String get showcaseAppGuideFeatureTabTitle;

  /// No description provided for @showcaseAppGuideFeatureTabDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore comprehensive guides and descriptions for every feature available in the Islamic Amal Tracker app.'**
  String get showcaseAppGuideFeatureTabDesc;

  /// No description provided for @showcaseAppGuideTutorialsTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Tutorials Tab'**
  String get showcaseAppGuideTutorialsTabTitle;

  /// No description provided for @showcaseAppGuideTutorialsTabDesc.
  ///
  /// In en, this message translates to:
  /// **'Switch to this tab to watch interactive walkthroughs and video demonstrations of app functionalities.'**
  String get showcaseAppGuideTutorialsTabDesc;

  /// No description provided for @showcaseAppGuideSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Feature Guides'**
  String get showcaseAppGuideSearchTitle;

  /// No description provided for @showcaseAppGuideSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Type keywords here to quickly find guides for specific tools like Prayer, Kaza, or Dhikr.'**
  String get showcaseAppGuideSearchDesc;

  /// No description provided for @showcaseAppGuideProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Viewed Features Progress'**
  String get showcaseAppGuideProgressTitle;

  /// No description provided for @showcaseAppGuideProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Track how many feature guides you have read and completed to master all app features.'**
  String get showcaseAppGuideProgressDesc;

  /// No description provided for @showcaseAppGuideReplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Replay Interactive Tour'**
  String get showcaseAppGuideReplayTitle;

  /// No description provided for @showcaseAppGuideReplayDesc.
  ///
  /// In en, this message translates to:
  /// **'Click \'View In App\' on any feature tutorial to launch its on-screen interactive walkthrough directly on that screen.'**
  String get showcaseAppGuideReplayDesc;

  /// No description provided for @showcaseAppGuideVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Video Tutorials Section'**
  String get showcaseAppGuideVideoTitle;

  /// No description provided for @showcaseAppGuideVideoDesc.
  ///
  /// In en, this message translates to:
  /// **'Watch step-by-step video demonstrations to understand best practices and advanced features.'**
  String get showcaseAppGuideVideoDesc;

  /// No description provided for @showcaseDuaBookHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Book Information'**
  String get showcaseDuaBookHeaderTitle;

  /// No description provided for @showcaseDuaBookHeaderDesc.
  ///
  /// In en, this message translates to:
  /// **'View the book title, summary description, and the total count of duas available in this collection.'**
  String get showcaseDuaBookHeaderDesc;

  /// No description provided for @showcaseDuaBookProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorite Duas Progress'**
  String get showcaseDuaBookProgressTitle;

  /// No description provided for @showcaseDuaBookProgressDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep track of how many duas from this specific book you have bookmarked or saved to your favorites.'**
  String get showcaseDuaBookProgressDesc;

  /// No description provided for @showcaseDuaBookSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Within Book'**
  String get showcaseDuaBookSearchTitle;

  /// No description provided for @showcaseDuaBookSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Easily search for specific duas in this book using keywords in Bangla, English, or Arabic.'**
  String get showcaseDuaBookSearchDesc;

  /// No description provided for @showcaseDuaBookSearchScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Scope Selection'**
  String get showcaseDuaBookSearchScopeTitle;

  /// No description provided for @showcaseDuaBookSearchScopeDesc.
  ///
  /// In en, this message translates to:
  /// **'Filter your search specifically by title, Arabic text, translation, or transliteration for exact results.'**
  String get showcaseDuaBookSearchScopeDesc;

  /// No description provided for @showcaseDuaBookSurahFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Surah & Ayah Filter'**
  String get showcaseDuaBookSurahFilterTitle;

  /// No description provided for @showcaseDuaBookSurahFilterDesc.
  ///
  /// In en, this message translates to:
  /// **'For Quranic duas, filter directly by selecting a specific Surah or ayah range.'**
  String get showcaseDuaBookSurahFilterDesc;

  /// No description provided for @showcaseDuaBookCategoryFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Category Filter'**
  String get showcaseDuaBookCategoryFilterTitle;

  /// No description provided for @showcaseDuaBookCategoryFilterDesc.
  ///
  /// In en, this message translates to:
  /// **'Narrow down the list by choosing specific sub-categories or themes.'**
  String get showcaseDuaBookCategoryFilterDesc;

  /// No description provided for @showcaseDuaBookExpandableTitle.
  ///
  /// In en, this message translates to:
  /// **'Expandable Chapters'**
  String get showcaseDuaBookExpandableTitle;

  /// No description provided for @showcaseDuaBookExpandableDesc.
  ///
  /// In en, this message translates to:
  /// **'Duas are organized into chapters. Tap any chapter header to expand or collapse its list of duas.'**
  String get showcaseDuaBookExpandableDesc;

  /// No description provided for @showcaseDuaBookItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua Selection'**
  String get showcaseDuaBookItemTitle;

  /// No description provided for @showcaseDuaBookItemDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap on any dua card to open the full detailed view with Arabic, pronunciation, meaning, and audio.'**
  String get showcaseDuaBookItemDesc;

  /// No description provided for @homeNotificationPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder Permission Off'**
  String get homeNotificationPermissionTitle;

  /// No description provided for @homeNotificationPermissionDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable permission to receive prayer and amal updates.'**
  String get homeNotificationPermissionDesc;

  /// No description provided for @homeNotificationPermissionEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get homeNotificationPermissionEnable;

  /// No description provided for @homeTutorialTitle.
  ///
  /// In en, this message translates to:
  /// **'App Tutorial'**
  String get homeTutorialTitle;

  /// No description provided for @homeTutorialDesc.
  ///
  /// In en, this message translates to:
  /// **'Learn how to use the app.'**
  String get homeTutorialDesc;

  /// No description provided for @homeTutorialWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get homeTutorialWatch;

  /// No description provided for @kazaEditLifetimeBacklogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Initial Balance'**
  String get kazaEditLifetimeBacklogTitle;

  /// No description provided for @kazaEditLifetimeBacklogDesc.
  ///
  /// In en, this message translates to:
  /// **'Set the total number of missed prayers you had before starting to use this app.'**
  String get kazaEditLifetimeBacklogDesc;

  /// No description provided for @commonSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get commonSomethingWentWrong;

  /// No description provided for @locationGpsFetchFailedManualFallback.
  ///
  /// In en, this message translates to:
  /// **'Could not get your GPS location. Please try again or select your location manually.'**
  String get locationGpsFetchFailedManualFallback;

  /// No description provided for @alarmWakeUpDuaTitle.
  ///
  /// In en, this message translates to:
  /// **'Dua Upon Waking Up'**
  String get alarmWakeUpDuaTitle;

  /// No description provided for @reminderMissionDhikrTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Text'**
  String get reminderMissionDhikrTextLabel;

  /// No description provided for @reminderMissionTapCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Tap Count'**
  String get reminderMissionTapCountLabel;

  /// No description provided for @reminderTestAlarmScreenUi.
  ///
  /// In en, this message translates to:
  /// **'Test Alarm Screen UI'**
  String get reminderTestAlarmScreenUi;

  /// No description provided for @reminderScheduleLabel.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get reminderScheduleLabel;

  /// No description provided for @reminderTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTimeLabel;

  /// No description provided for @husnaMissionProgress.
  ///
  /// In en, this message translates to:
  /// **'Asmaul Husna Mission ({current}/{total})'**
  String husnaMissionProgress(String current, String total);

  /// No description provided for @husnaMissionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select the correct meaning of this Name to dismiss the alarm:'**
  String get husnaMissionPrompt;

  /// No description provided for @typingMissionInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type here...'**
  String get typingMissionInputHint;

  /// No description provided for @typingMissionIncorrectHint.
  ///
  /// In en, this message translates to:
  /// **'Incorrect — delete the mistake and try again'**
  String get typingMissionIncorrectHint;

  /// No description provided for @reminderDefaultDelivery.
  ///
  /// In en, this message translates to:
  /// **'Default: {delivery}'**
  String reminderDefaultDelivery(String delivery);

  /// No description provided for @reminderActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String reminderActiveCount(String count);

  /// No description provided for @reminderWeeklyOnDay.
  ///
  /// In en, this message translates to:
  /// **'Weekly on {day}'**
  String reminderWeeklyOnDay(String day);

  /// No description provided for @statsViewingPartnerNamed.
  ///
  /// In en, this message translates to:
  /// **'Viewing: {name}'**
  String statsViewingPartnerNamed(String name);

  /// No description provided for @statsJamaatVersusAlone.
  ///
  /// In en, this message translates to:
  /// **'{jamaat} vs {alone}'**
  String statsJamaatVersusAlone(String jamaat, String alone);

  /// No description provided for @routineAddToSlot.
  ///
  /// In en, this message translates to:
  /// **'Add to {slot}'**
  String routineAddToSlot(String slot);

  /// No description provided for @routineSelectItemToAdd.
  ///
  /// In en, this message translates to:
  /// **'Select an item to add to this routine slot'**
  String get routineSelectItemToAdd;

  /// No description provided for @routineAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up!'**
  String get routineAllCaughtUp;

  /// No description provided for @routineAllItemsAlreadyInSlot.
  ///
  /// In en, this message translates to:
  /// **'All your items are already in this slot.'**
  String get routineAllItemsAlreadyInSlot;

  /// No description provided for @routineSessionProgress.
  ///
  /// In en, this message translates to:
  /// **'Session: {progress}'**
  String routineSessionProgress(String progress);

  /// No description provided for @routineOverallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall: {progress}'**
  String routineOverallProgress(String progress);

  /// No description provided for @arabicScriptUthmani.
  ///
  /// In en, this message translates to:
  /// **'Uthmani Script'**
  String get arabicScriptUthmani;

  /// No description provided for @arabicScriptIndoPak.
  ///
  /// In en, this message translates to:
  /// **'Indo-Pak Script'**
  String get arabicScriptIndoPak;

  /// No description provided for @arabicFontNooreHuda.
  ///
  /// In en, this message translates to:
  /// **'Noore Huda'**
  String get arabicFontNooreHuda;

  /// No description provided for @arabicFontNotoNaskh.
  ///
  /// In en, this message translates to:
  /// **'Noto Naskh'**
  String get arabicFontNotoNaskh;

  /// No description provided for @arabicFontAmiriQuran.
  ///
  /// In en, this message translates to:
  /// **'Amiri Quran'**
  String get arabicFontAmiriQuran;

  /// No description provided for @arabicFontScheherazade.
  ///
  /// In en, this message translates to:
  /// **'Scheherazade'**
  String get arabicFontScheherazade;

  /// No description provided for @replayOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Replay App Introduction'**
  String get replayOnboardingTitle;

  /// No description provided for @replayOnboardingDesc.
  ///
  /// In en, this message translates to:
  /// **'View the introductory app setup again.'**
  String get replayOnboardingDesc;

  /// No description provided for @replayOnboardingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Watch app introduction again?'**
  String get replayOnboardingConfirmTitle;

  /// No description provided for @replayOnboardingConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will not delete your tracking data, settings, or account.\nIt will only replay the introductory onboarding.'**
  String get replayOnboardingConfirmBody;

  /// No description provided for @replayOnboardingConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replayOnboardingConfirmAction;

  /// No description provided for @replayOnboardingError.
  ///
  /// In en, this message translates to:
  /// **'Could not restart onboarding. Please try again.'**
  String get replayOnboardingError;

  /// No description provided for @onboardingExitConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit introduction?'**
  String get onboardingExitConfirmTitle;

  /// No description provided for @onboardingExitConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This will return you to the main app.'**
  String get onboardingExitConfirmBody;

  /// No description provided for @onboardingExitConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get onboardingExitConfirmAction;

  /// No description provided for @onboardingExitConfirmCancel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingExitConfirmCancel;

  /// No description provided for @splashAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Islamic Amal Tracker'**
  String get splashAppTitle;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Elevate your daily worship'**
  String get splashTagline;

  /// No description provided for @splashCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get splashCreateAccount;

  /// No description provided for @splashAlreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get splashAlreadyHaveAccount;

  /// No description provided for @splashSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get splashSignIn;

  /// No description provided for @splashContinueOfflinePrompt.
  ///
  /// In en, this message translates to:
  /// **'Continue in offline mode'**
  String get splashContinueOfflinePrompt;

  /// No description provided for @splashStartOffline.
  ///
  /// In en, this message translates to:
  /// **'Start Offline'**
  String get splashStartOffline;

  /// No description provided for @reliabilityPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep prayer times on time'**
  String get reliabilityPromptTitle;

  /// No description provided for @reliabilityPromptBody.
  ///
  /// In en, this message translates to:
  /// **'To save battery, your phone can delay the widget and prayer reminders while the app is closed. Turn these on once and everything stays on time.'**
  String get reliabilityPromptBody;

  /// No description provided for @reliabilityPromptExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms & reminders'**
  String get reliabilityPromptExactTitle;

  /// No description provided for @reliabilityPromptExactDesc.
  ///
  /// In en, this message translates to:
  /// **'The widget changes the moment a prayer time starts.'**
  String get reliabilityPromptExactDesc;

  /// No description provided for @reliabilityPromptBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'No battery restriction'**
  String get reliabilityPromptBatteryTitle;

  /// No description provided for @reliabilityPromptBatteryDesc.
  ///
  /// In en, this message translates to:
  /// **'Keeps the phone from pausing the app in the background.'**
  String get reliabilityPromptBatteryDesc;

  /// No description provided for @reliabilityPromptFullScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Full-screen reminders'**
  String get reliabilityPromptFullScreenTitle;

  /// No description provided for @reliabilityPromptFullScreenDesc.
  ///
  /// In en, this message translates to:
  /// **'Lets prayer reminders show over the lock screen.'**
  String get reliabilityPromptFullScreenDesc;

  /// No description provided for @reliabilityPromptAutoStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-start'**
  String get reliabilityPromptAutoStartTitle;

  /// No description provided for @reliabilityPromptAutoStartDesc.
  ///
  /// In en, this message translates to:
  /// **'On {brand} phones, also allow Auto-start / background activity for this app.'**
  String reliabilityPromptAutoStartDesc(String brand);

  /// No description provided for @reliabilityPromptEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get reliabilityPromptEnable;

  /// No description provided for @reliabilityPromptAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get reliabilityPromptAllow;

  /// No description provided for @reliabilityPromptOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reliabilityPromptOpen;

  /// No description provided for @reliabilityPromptDoneIt.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get reliabilityPromptDoneIt;

  /// No description provided for @reliabilityPromptAllSet.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get reliabilityPromptAllSet;

  /// No description provided for @reliabilityPromptClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reliabilityPromptClose;

  /// No description provided for @reliabilityPromptLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get reliabilityPromptLater;

  /// No description provided for @reliabilityPromptNeverAgain.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show again'**
  String get reliabilityPromptNeverAgain;

  /// No description provided for @widgetReliabilityStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'On-time updates'**
  String get widgetReliabilityStatusTitle;

  /// No description provided for @widgetReliabilityStatusOk.
  ///
  /// In en, this message translates to:
  /// **'Set up — the widget updates on time.'**
  String get widgetReliabilityStatusOk;

  /// No description provided for @widgetReliabilityStatusFix.
  ///
  /// In en, this message translates to:
  /// **'Needs setup — tap to fix late updates.'**
  String get widgetReliabilityStatusFix;

  /// No description provided for @dhikrIntervalSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar'**
  String get dhikrIntervalSettingsTitle;

  /// No description provided for @dhikrIntervalSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders every so often from Fajr until bedtime'**
  String get dhikrIntervalSettingsSubtitle;

  /// No description provided for @dhikrIntervalKindDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood'**
  String get dhikrIntervalKindDurood;

  /// No description provided for @dhikrIntervalKindIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get dhikrIntervalKindIstighfar;

  /// No description provided for @dhikrIntervalStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get dhikrIntervalStatusOff;

  /// No description provided for @dhikrIntervalStatusOn.
  ///
  /// In en, this message translates to:
  /// **'Every {interval}, until {time}'**
  String dhikrIntervalStatusOn(String interval, String time);

  /// No description provided for @dhikrIntervalEvery.
  ///
  /// In en, this message translates to:
  /// **'Remind every'**
  String get dhikrIntervalEvery;

  /// No description provided for @dhikrIntervalCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get dhikrIntervalCustom;

  /// No description provided for @dhikrIntervalCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Every how many minutes? (15–240)'**
  String get dhikrIntervalCustomTitle;

  /// No description provided for @dhikrIntervalCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 15 to 240'**
  String get dhikrIntervalCustomInvalid;

  /// No description provided for @dhikrIntervalSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get dhikrIntervalSave;

  /// No description provided for @dhikrIntervalCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dhikrIntervalCancel;

  /// No description provided for @dhikrIntervalUntil.
  ///
  /// In en, this message translates to:
  /// **'Until (bedtime)'**
  String get dhikrIntervalUntil;

  /// No description provided for @dhikrIntervalStartsAfterFajr.
  ///
  /// In en, this message translates to:
  /// **'Starts after Fajr begins. Nothing rings within 10 minutes of a prayer\'s start.'**
  String get dhikrIntervalStartsAfterFajr;

  /// No description provided for @dhikrIntervalNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No location is set, so Fajr is taken as 5:00 AM.'**
  String get dhikrIntervalNoLocation;

  /// No description provided for @dhikrIntervalSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get dhikrIntervalSound;

  /// No description provided for @dhikrIntervalSoundAudio.
  ///
  /// In en, this message translates to:
  /// **'With sound'**
  String get dhikrIntervalSoundAudio;

  /// No description provided for @dhikrIntervalSoundSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get dhikrIntervalSoundSilent;

  /// No description provided for @dhikrIntervalQuietSlots.
  ///
  /// In en, this message translates to:
  /// **'Times you don\'t want reminders'**
  String get dhikrIntervalQuietSlots;

  /// No description provided for @dhikrIntervalQuietSlotsHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 3, e.g. work or a nap.'**
  String get dhikrIntervalQuietSlotsHint;

  /// No description provided for @dhikrIntervalAddQuietSlot.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get dhikrIntervalAddQuietSlot;

  /// No description provided for @dhikrIntervalQuietSlotRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String dhikrIntervalQuietSlotRange(String start, String end);

  /// No description provided for @dhikrIntervalQuietSlotStart.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get dhikrIntervalQuietSlotStart;

  /// No description provided for @dhikrIntervalQuietSlotEnd.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get dhikrIntervalQuietSlotEnd;

  /// No description provided for @dhikrIntervalCountPerTap.
  ///
  /// In en, this message translates to:
  /// **'Count added by \"Recited\"'**
  String get dhikrIntervalCountPerTap;

  /// No description provided for @dhikrIntervalNext.
  ///
  /// In en, this message translates to:
  /// **'Next reminder: {time}'**
  String dhikrIntervalNext(String time);

  /// No description provided for @dhikrIntervalNextTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Next reminder: tomorrow {time}'**
  String dhikrIntervalNextTomorrow(String time);

  /// No description provided for @dhikrIntervalPausedToday.
  ///
  /// In en, this message translates to:
  /// **'{names}: off for today (\"Not today\" was tapped).'**
  String dhikrIntervalPausedToday(String names);

  /// No description provided for @dhikrIntervalResumeToday.
  ///
  /// In en, this message translates to:
  /// **'Turn on again today'**
  String get dhikrIntervalResumeToday;

  /// No description provided for @dhikrIntervalPreview.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get dhikrIntervalPreview;

  /// No description provided for @dhikrIntervalPreviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t show it. Check notification permission.'**
  String get dhikrIntervalPreviewFailed;

  /// No description provided for @dhikrIntervalNotifDuroodTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood'**
  String get dhikrIntervalNotifDuroodTitle;

  /// No description provided for @dhikrIntervalNotifDuroodBody.
  ///
  /// In en, this message translates to:
  /// **'Send durood upon the Prophet ﷺ: Allahumma salli \'ala Muhammad'**
  String get dhikrIntervalNotifDuroodBody;

  /// No description provided for @dhikrIntervalNotifIstighfarTitle.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get dhikrIntervalNotifIstighfarTitle;

  /// No description provided for @dhikrIntervalNotifIstighfarBody.
  ///
  /// In en, this message translates to:
  /// **'Astaghfirullah. Take a moment to seek forgiveness.'**
  String get dhikrIntervalNotifIstighfarBody;

  /// No description provided for @dhikrIntervalNotifBothTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar'**
  String get dhikrIntervalNotifBothTitle;

  /// No description provided for @dhikrIntervalNotifBothBody.
  ///
  /// In en, this message translates to:
  /// **'Time for durood and istighfar'**
  String get dhikrIntervalNotifBothBody;

  /// No description provided for @dhikrIntervalNotifDuroodDone.
  ///
  /// In en, this message translates to:
  /// **'Durood recited (+{count})'**
  String dhikrIntervalNotifDuroodDone(String count);

  /// No description provided for @dhikrIntervalNotifIstighfarDone.
  ///
  /// In en, this message translates to:
  /// **'Istighfar recited (+{count})'**
  String dhikrIntervalNotifIstighfarDone(String count);

  /// No description provided for @dhikrIntervalNotifNotToday.
  ///
  /// In en, this message translates to:
  /// **'Not today'**
  String get dhikrIntervalNotifNotToday;

  /// No description provided for @dhikrIntervalDayPlan.
  ///
  /// In en, this message translates to:
  /// **'{reminders} reminders a day × {count} = {total}'**
  String dhikrIntervalDayPlan(String reminders, String count, String total);

  /// No description provided for @dhikrIntervalTodayTarget.
  ///
  /// In en, this message translates to:
  /// **'today: {target}'**
  String dhikrIntervalTodayTarget(String target);

  /// No description provided for @dhikrReminderCountNote.
  ///
  /// In en, this message translates to:
  /// **'From reminders: {done}/{target}'**
  String dhikrReminderCountNote(String done, String target);

  /// No description provided for @dhikrIntervalNotifRecitedShort.
  ///
  /// In en, this message translates to:
  /// **'Recited (+{count})'**
  String dhikrIntervalNotifRecitedShort(String count);

  /// No description provided for @dhikrIntervalNotifDuroodShort.
  ///
  /// In en, this message translates to:
  /// **'Durood ✓'**
  String get dhikrIntervalNotifDuroodShort;

  /// No description provided for @dhikrIntervalNotifIstighfarShort.
  ///
  /// In en, this message translates to:
  /// **'Istighfar ✓'**
  String get dhikrIntervalNotifIstighfarShort;

  /// No description provided for @dhikrIntervalNotifDuroodAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count} durood'**
  String dhikrIntervalNotifDuroodAdded(String count);

  /// No description provided for @dhikrIntervalNotifIstighfarAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {count} istighfar'**
  String dhikrIntervalNotifIstighfarAdded(String count);

  /// No description provided for @dhikrIntervalChannelSilent.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar (silent)'**
  String get dhikrIntervalChannelSilent;

  /// No description provided for @dhikrIntervalChannelDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood reminders'**
  String get dhikrIntervalChannelDurood;

  /// No description provided for @dhikrIntervalChannelIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar reminders'**
  String get dhikrIntervalChannelIstighfar;

  /// No description provided for @dhikrIntervalChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders for durood and istighfar during the day'**
  String get dhikrIntervalChannelDescription;

  /// No description provided for @dhikrIntervalCountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 1000'**
  String get dhikrIntervalCountInvalid;

  /// No description provided for @dhikrIntervalFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen on the lock screen'**
  String get dhikrIntervalFullScreen;

  /// No description provided for @dhikrIntervalFullScreenDesc.
  ///
  /// In en, this message translates to:
  /// **'When the phone is locked it covers the screen. While you use the phone it appears as a banner at the top.'**
  String get dhikrIntervalFullScreenDesc;

  /// No description provided for @dhikrIntervalNotifClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dhikrIntervalNotifClose;

  /// No description provided for @dhikrIntervalPreviewBoth.
  ///
  /// In en, this message translates to:
  /// **'Show both together (in 1 minute)'**
  String get dhikrIntervalPreviewBoth;

  /// No description provided for @dhikrIntervalPreviewBothScheduled.
  ///
  /// In en, this message translates to:
  /// **'It will come in 1 minute. You can lock the phone now to see the full screen.'**
  String get dhikrIntervalPreviewBothScheduled;

  /// No description provided for @signOutPendingChanges.
  ///
  /// In en, this message translates to:
  /// **'Some changes haven\'t synced yet.'**
  String get signOutPendingChanges;

  /// No description provided for @signOutCouldNotFinish.
  ///
  /// In en, this message translates to:
  /// **'Sign out could not finish. Please try again.'**
  String get signOutCouldNotFinish;

  /// No description provided for @signOutSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get signOutSyncNow;

  /// No description provided for @signOutUnsyncableTitle.
  ///
  /// In en, this message translates to:
  /// **'Some changes can\'t be saved to the cloud'**
  String get signOutUnsyncableTitle;

  /// No description provided for @signOutUnsyncableBody.
  ///
  /// In en, this message translates to:
  /// **'The server keeps refusing {count, plural, =1{1 change} other{{count} changes}}, so they can\'t be saved to the cloud. If you sign out, they will also be removed from this phone.'**
  String signOutUnsyncableBody(int count);

  /// No description provided for @signOutUnsyncableCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get signOutUnsyncableCancel;

  /// No description provided for @signOutUnsyncableConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out anyway'**
  String get signOutUnsyncableConfirm;

  /// No description provided for @myDay.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get myDay;

  /// No description provided for @myDaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan your whole day around the prayers.'**
  String get myDaySubtitle;

  /// No description provided for @plannerTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get plannerTimeline;

  /// No description provided for @plannerNowRunning.
  ///
  /// In en, this message translates to:
  /// **'Routine now'**
  String get plannerNowRunning;

  /// No description provided for @plannerTasksLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} to do'**
  String plannerTasksLeft(String count);

  /// No description provided for @plannerTasksDone.
  ///
  /// In en, this message translates to:
  /// **'All done in this routine'**
  String get plannerTasksDone;

  /// No description provided for @plannerLeft.
  ///
  /// In en, this message translates to:
  /// **'{duration} left'**
  String plannerLeft(String duration);

  /// No description provided for @plannerDurationHm.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String plannerDurationHm(String hours, String minutes);

  /// No description provided for @plannerDurationH.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String plannerDurationH(String hours);

  /// No description provided for @plannerDurationM.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String plannerDurationM(String minutes);

  /// No description provided for @plannerNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No prayer location is set, so prayer times here are estimates. Set a location on the Prayer screen.'**
  String get plannerNoLocation;

  /// No description provided for @plannerEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No blocks yet'**
  String get plannerEmptyTitle;

  /// No description provided for @plannerEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add study, work, exercise, sleep or anything else in your day as time blocks. Tie a block to a prayer and it moves with the prayer times every day.'**
  String get plannerEmptyBody;

  /// No description provided for @plannerAddBlock.
  ///
  /// In en, this message translates to:
  /// **'Add block'**
  String get plannerAddBlock;

  /// No description provided for @plannerEditBlock.
  ///
  /// In en, this message translates to:
  /// **'Edit block'**
  String get plannerEditBlock;

  /// No description provided for @plannerBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get plannerBlockTitle;

  /// No description provided for @plannerBlockTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Math'**
  String get plannerBlockTitleHint;

  /// No description provided for @plannerBlockTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get plannerBlockTitleRequired;

  /// No description provided for @plannerNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get plannerNote;

  /// No description provided for @plannerCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get plannerCategory;

  /// No description provided for @plannerNewCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get plannerNewCategory;

  /// No description provided for @plannerEditCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get plannerEditCategory;

  /// No description provided for @plannerCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get plannerCategoryName;

  /// No description provided for @plannerCategoryIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get plannerCategoryIcon;

  /// No description provided for @plannerCategoryColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get plannerCategoryColor;

  /// No description provided for @plannerRemoveCategory.
  ///
  /// In en, this message translates to:
  /// **'Remove category'**
  String get plannerRemoveCategory;

  /// No description provided for @plannerRemoveCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears from the list. Blocks that use it keep it.'**
  String get plannerRemoveCategoryBody;

  /// No description provided for @plannerStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get plannerStart;

  /// No description provided for @plannerEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get plannerEnd;

  /// No description provided for @plannerFixedTime.
  ///
  /// In en, this message translates to:
  /// **'Fixed time'**
  String get plannerFixedTime;

  /// No description provided for @plannerWithPrayer.
  ///
  /// In en, this message translates to:
  /// **'With a prayer'**
  String get plannerWithPrayer;

  /// No description provided for @plannerOffsetAfter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after {prayer}'**
  String plannerOffsetAfter(String prayer, String minutes);

  /// No description provided for @plannerOffsetBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before {prayer}'**
  String plannerOffsetBefore(String prayer, String minutes);

  /// No description provided for @plannerOffsetAt.
  ///
  /// In en, this message translates to:
  /// **'At {prayer}'**
  String plannerOffsetAt(String prayer);

  /// No description provided for @plannerRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get plannerRepeat;

  /// No description provided for @plannerEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get plannerEveryDay;

  /// No description provided for @plannerExceptFriday.
  ///
  /// In en, this message translates to:
  /// **'Except Friday'**
  String get plannerExceptFriday;

  /// No description provided for @plannerPickDays.
  ///
  /// In en, this message translates to:
  /// **'Pick days'**
  String get plannerPickDays;

  /// No description provided for @plannerOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get plannerOnce;

  /// No description provided for @plannerWeekdaysShort.
  ///
  /// In en, this message translates to:
  /// **'Mon,Tue,Wed,Thu,Fri,Sat,Sun'**
  String get plannerWeekdaysShort;

  /// No description provided for @plannerPickAtLeastOneDay.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one day'**
  String get plannerPickAtLeastOneDay;

  /// No description provided for @plannerPreview.
  ///
  /// In en, this message translates to:
  /// **'{day}: {range}'**
  String plannerPreview(String day, String range);

  /// No description provided for @plannerNextDay.
  ///
  /// In en, this message translates to:
  /// **'next day'**
  String get plannerNextDay;

  /// No description provided for @plannerOverlapWarning.
  ///
  /// In en, this message translates to:
  /// **'This runs into {prayers}.'**
  String plannerOverlapWarning(String prayers);

  /// No description provided for @plannerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this block?'**
  String get plannerDeleteTitle;

  /// No description provided for @plannerDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Days already marked keep their record.'**
  String get plannerDeleteBody;

  /// No description provided for @plannerStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get plannerStatusDone;

  /// No description provided for @plannerStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly'**
  String get plannerStatusPartial;

  /// No description provided for @plannerStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get plannerStatusSkipped;

  /// No description provided for @plannerStatusClear.
  ///
  /// In en, this message translates to:
  /// **'Clear mark'**
  String get plannerStatusClear;

  /// No description provided for @plannerFromLastNight.
  ///
  /// In en, this message translates to:
  /// **'From last night'**
  String get plannerFromLastNight;

  /// No description provided for @plannerRoutineAmal.
  ///
  /// In en, this message translates to:
  /// **'Routine amal: {items}'**
  String plannerRoutineAmal(String items);

  /// No description provided for @plannerCatIbadah.
  ///
  /// In en, this message translates to:
  /// **'Ibadah'**
  String get plannerCatIbadah;

  /// No description provided for @plannerCatStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get plannerCatStudy;

  /// No description provided for @plannerCatSkill.
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get plannerCatSkill;

  /// No description provided for @plannerCatWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get plannerCatWork;

  /// No description provided for @plannerCatHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get plannerCatHealth;

  /// No description provided for @plannerCatFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get plannerCatFamily;

  /// No description provided for @plannerCatRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get plannerCatRest;

  /// No description provided for @plannerCatSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get plannerCatSleep;

  /// No description provided for @plannerNowAt.
  ///
  /// In en, this message translates to:
  /// **'Now · {time}'**
  String plannerNowAt(String time);

  /// No description provided for @plannerTemplates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get plannerTemplates;

  /// No description provided for @plannerUseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start from a template'**
  String get plannerUseTemplate;

  /// No description provided for @plannerTemplatePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a template'**
  String get plannerTemplatePickTitle;

  /// No description provided for @plannerTemplatePickBody.
  ///
  /// In en, this message translates to:
  /// **'You can change every block afterwards.'**
  String get plannerTemplatePickBody;

  /// No description provided for @plannerTemplateBlockCount.
  ///
  /// In en, this message translates to:
  /// **'{count} blocks'**
  String plannerTemplateBlockCount(String count);

  /// No description provided for @plannerTemplateReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Untick what you don\'t need. Your existing blocks stay as they are.'**
  String get plannerTemplateReviewBody;

  /// No description provided for @plannerTemplateAlreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'Already in your day'**
  String get plannerTemplateAlreadyAdded;

  /// No description provided for @plannerTemplateAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {count} blocks'**
  String plannerTemplateAdd(String count);

  /// No description provided for @plannerTemplateAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} blocks added'**
  String plannerTemplateAdded(String count);

  /// No description provided for @plannerNextBlock.
  ///
  /// In en, this message translates to:
  /// **'Next routine'**
  String get plannerNextBlock;

  /// No description provided for @plannerStartsIn.
  ///
  /// In en, this message translates to:
  /// **'in {duration}'**
  String plannerStartsIn(String duration);

  /// No description provided for @plannerThenAt.
  ///
  /// In en, this message translates to:
  /// **'Then {title} at {time}'**
  String plannerThenAt(String title, String time);

  /// No description provided for @plannerReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get plannerReminder;

  /// No description provided for @plannerReminderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get plannerReminderAdd;

  /// No description provided for @plannerReminderSaveAndAdd.
  ///
  /// In en, this message translates to:
  /// **'Save and add a reminder'**
  String get plannerReminderSaveAndAdd;

  /// No description provided for @plannerReminderAtStart.
  ///
  /// In en, this message translates to:
  /// **'When the block starts'**
  String get plannerReminderAtStart;

  /// No description provided for @plannerReminderBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before the start'**
  String plannerReminderBefore(String minutes);

  /// No description provided for @plannerReminderAfter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after the start'**
  String plannerReminderAfter(String minutes);

  /// No description provided for @plannerReminderOwnTime.
  ///
  /// In en, this message translates to:
  /// **'At its own time'**
  String get plannerReminderOwnTime;

  /// No description provided for @plannerReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Turned off'**
  String get plannerReminderOff;

  /// No description provided for @plannerReminderEdit.
  ///
  /// In en, this message translates to:
  /// **'Change reminder'**
  String get plannerReminderEdit;

  /// No description provided for @plannerReminderRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get plannerReminderRemove;

  /// No description provided for @plannerReminderFollows.
  ///
  /// In en, this message translates to:
  /// **'If you move the block, the reminder moves with it.'**
  String get plannerReminderFollows;

  /// No description provided for @plannerReminderDailyNote.
  ///
  /// In en, this message translates to:
  /// **'Reminders tied to a prayer ring every day.'**
  String get plannerReminderDailyNote;

  /// No description provided for @plannerReminderNoOnce.
  ///
  /// In en, this message translates to:
  /// **'One-off blocks can\'t have a reminder.'**
  String get plannerReminderNoOnce;

  /// No description provided for @amalSunDone.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} amal done'**
  String amalSunDone(String done, String total);

  /// No description provided for @amalSunAll.
  ///
  /// In en, this message translates to:
  /// **'All amal'**
  String get amalSunAll;

  /// No description provided for @amalSunAnytime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get amalSunAnytime;

  /// No description provided for @amalSunNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get amalSunNow;

  /// No description provided for @amalSunDotSemantics.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: {done} of {total} amal done'**
  String amalSunDotSemantics(String prayer, String done, String total);

  /// No description provided for @amalWhenLabel.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get amalWhenLabel;

  /// No description provided for @routineNewTime.
  ///
  /// In en, this message translates to:
  /// **'New time'**
  String get routineNewTime;

  /// No description provided for @routineNewTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a time'**
  String get routineNewTimeTitle;

  /// No description provided for @routineNewTimeBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a ready-made time, or make your own.'**
  String get routineNewTimeBody;

  /// No description provided for @routineBuiltinTimes.
  ///
  /// In en, this message translates to:
  /// **'Ready-made times'**
  String get routineBuiltinTimes;

  /// No description provided for @routineBuiltinTimesHint.
  ///
  /// In en, this message translates to:
  /// **'Ticked ones are in your routine. Tap to add or remove.'**
  String get routineBuiltinTimesHint;

  /// No description provided for @routineMakeOwnTime.
  ///
  /// In en, this message translates to:
  /// **'Make your own time'**
  String get routineMakeOwnTime;

  /// No description provided for @routineFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'Start from a full-day template'**
  String get routineFromTemplate;

  /// No description provided for @routineTimeHasItems.
  ///
  /// In en, this message translates to:
  /// **'This time has items, so it stays in your routine. Move them first to remove it.'**
  String get routineTimeHasItems;

  /// No description provided for @routineBadgeBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Ready-made'**
  String get routineBadgeBuiltin;

  /// No description provided for @routineTimeMenu.
  ///
  /// In en, this message translates to:
  /// **'Time options'**
  String get routineTimeMenu;

  /// No description provided for @routineRemoveTime.
  ///
  /// In en, this message translates to:
  /// **'Remove this time from the routine'**
  String get routineRemoveTime;

  /// No description provided for @routineTimeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Use the button below to add.'**
  String get routineTimeEmpty;

  /// No description provided for @routineTimeRunning.
  ///
  /// In en, this message translates to:
  /// **'{range} · now'**
  String routineTimeRunning(String range);

  /// No description provided for @routineOtherDayNote.
  ///
  /// In en, this message translates to:
  /// **'Other days are view-only; ticks and counts are for today.'**
  String get routineOtherDayNote;

  /// No description provided for @showcaseRoutineNewTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'New time'**
  String get showcaseRoutineNewTimeTitle;

  /// No description provided for @showcaseRoutineNewTimeDesc.
  ///
  /// In en, this message translates to:
  /// **'Keep a ready-made time (like After Fajr) in your routine, or make your own, like study or work.'**
  String get showcaseRoutineNewTimeDesc;

  /// No description provided for @routineEditTime.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get routineEditTime;

  /// No description provided for @routineEditTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}: change time'**
  String routineEditTimeTitle(String name);

  /// No description provided for @routineResetTime.
  ///
  /// In en, this message translates to:
  /// **'Back to default'**
  String get routineResetTime;

  /// No description provided for @routineDeleteTimeItemsMove.
  ///
  /// In en, this message translates to:
  /// **'{count} items are in this time. They won\'t be deleted: they move to \"Any time\", or stay in their other times.'**
  String routineDeleteTimeItemsMove(String count);

  /// No description provided for @routineTimeChangedWindow.
  ///
  /// In en, this message translates to:
  /// **'{window} · changed'**
  String routineTimeChangedWindow(String window);

  /// No description provided for @routineBadgeOwn.
  ///
  /// In en, this message translates to:
  /// **'Your time'**
  String get routineBadgeOwn;

  /// No description provided for @routineTimeReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get routineTimeReminder;

  /// No description provided for @routineTimeReminderOn.
  ///
  /// In en, this message translates to:
  /// **'Reminder on'**
  String get routineTimeReminderOn;

  /// No description provided for @routineNudgeStartTitle.
  ///
  /// In en, this message translates to:
  /// **'{time} in {minutes} min'**
  String routineNudgeStartTitle(String time, String minutes);

  /// No description provided for @routineNudgeEndTitle.
  ///
  /// In en, this message translates to:
  /// **'{time} ends in {minutes} min'**
  String routineNudgeEndTitle(String time, String minutes);

  /// No description provided for @routineNudgeMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String routineNudgeMore(String count);

  /// No description provided for @routineNudgeEmptyStart.
  ///
  /// In en, this message translates to:
  /// **'{time} is about to start'**
  String routineNudgeEmptyStart(String time);

  /// No description provided for @routineNudgeSnooze.
  ///
  /// In en, this message translates to:
  /// **'In 10 minutes'**
  String get routineNudgeSnooze;

  /// No description provided for @routineNudgeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip today'**
  String get routineNudgeSkip;

  /// No description provided for @routineNudgeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on routine reminders?'**
  String get routineNudgeCardTitle;

  /// No description provided for @routineNudgeCardBody.
  ///
  /// In en, this message translates to:
  /// **'10 minutes before each time starts you get what is in it, and 10 minutes before it ends once more if anything is left. Nothing comes when all is done. No setup per time.'**
  String get routineNudgeCardBody;

  /// No description provided for @routineNudgeTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get routineNudgeTurnOn;

  /// No description provided for @routineNudgeNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get routineNudgeNotNow;

  /// No description provided for @routineNudgeOnLabel.
  ///
  /// In en, this message translates to:
  /// **'Automatic routine reminders'**
  String get routineNudgeOnLabel;

  /// No description provided for @routineNudgeOnHint.
  ///
  /// In en, this message translates to:
  /// **'10 minutes before each time starts and ends'**
  String get routineNudgeOnHint;

  /// No description provided for @routineNudgeTimeOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off automatic reminders for this time'**
  String get routineNudgeTimeOff;

  /// No description provided for @routineNudgeTimeOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic reminders for this time'**
  String get routineNudgeTimeOn;

  /// No description provided for @showcaseRoutineNudgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine reminders'**
  String get showcaseRoutineNudgeTitle;

  /// No description provided for @showcaseRoutineNudgeDesc.
  ///
  /// In en, this message translates to:
  /// **'Turn this on for a gentle notification 10 minutes before each time starts and ends, naming what is left. No setup per time.'**
  String get showcaseRoutineNudgeDesc;

  /// No description provided for @goalsTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get goalsTabToday;

  /// No description provided for @goalsTabGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsTabGoals;

  /// No description provided for @goalsNewGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get goalsNewGoal;

  /// No description provided for @goalsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalsEdit;

  /// No description provided for @goalsNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get goalsNewTask;

  /// No description provided for @goalsTemplates.
  ///
  /// In en, this message translates to:
  /// **'Ready-made goals'**
  String get goalsTemplates;

  /// No description provided for @goalsTemplateSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Start from a ready-made goal'**
  String get goalsTemplateSheetTitle;

  /// No description provided for @goalsTemplateHint.
  ///
  /// In en, this message translates to:
  /// **'These are only suggestions: change or remove anything before you save.'**
  String get goalsTemplateHint;

  /// No description provided for @goalsTemplateSteps.
  ///
  /// In en, this message translates to:
  /// **'{count} steps'**
  String goalsTemplateSteps(String count);

  /// No description provided for @goalsTemplateDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String goalsTemplateDays(String count);

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a goal, such as learning a skill or finishing the Qur\'an, split it into steps and put its tasks on your days and routine times.'**
  String get goalsEmptyBody;

  /// No description provided for @goalsSectionActive.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get goalsSectionActive;

  /// No description provided for @goalsSectionUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get goalsSectionUpcoming;

  /// No description provided for @goalsSectionNoDate.
  ///
  /// In en, this message translates to:
  /// **'Other tasks'**
  String get goalsSectionNoDate;

  /// No description provided for @goalsSectionReached.
  ///
  /// In en, this message translates to:
  /// **'Reached ({count})'**
  String goalsSectionReached(String count);

  /// No description provided for @goalsTodayTasks.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks'**
  String get goalsTodayTasks;

  /// No description provided for @goalsDayTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks of the day'**
  String get goalsDayTasks;

  /// No description provided for @goalsOverdueTasks.
  ///
  /// In en, this message translates to:
  /// **'Left from earlier days'**
  String get goalsOverdueTasks;

  /// No description provided for @goalsMoveToToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get goalsMoveToToday;

  /// No description provided for @goalsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get goalsTitleLabel;

  /// No description provided for @goalsTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Learn Flutter'**
  String get goalsTitleHint;

  /// No description provided for @goalsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the goal'**
  String get goalsTitleRequired;

  /// No description provided for @goalsNoCategory.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get goalsNoCategory;

  /// No description provided for @goalsTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get goalsTargetDate;

  /// No description provided for @goalsNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get goalsNoDate;

  /// No description provided for @goalsPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get goalsPickDate;

  /// No description provided for @goalsMilestones.
  ///
  /// In en, this message translates to:
  /// **'Steps (optional)'**
  String get goalsMilestones;

  /// No description provided for @goalsMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get goalsMilestonesTitle;

  /// No description provided for @goalsMilestoneHint.
  ///
  /// In en, this message translates to:
  /// **'Step {number}'**
  String goalsMilestoneHint(String number);

  /// No description provided for @goalsAddMilestone.
  ///
  /// In en, this message translates to:
  /// **'Add a step'**
  String get goalsAddMilestone;

  /// No description provided for @goalsRemoveStep.
  ///
  /// In en, this message translates to:
  /// **'Remove this step'**
  String get goalsRemoveStep;

  /// No description provided for @goalsStepTaskCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks'**
  String goalsStepTaskCount(String count);

  /// No description provided for @goalsStepsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} steps'**
  String goalsStepsProgress(String done, String total);

  /// No description provided for @goalsTasksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} tasks'**
  String goalsTasksProgress(String done, String total);

  /// No description provided for @goalsDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} days left'**
  String goalsDaysLeft(String count);

  /// No description provided for @goalsDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get goalsDueToday;

  /// No description provided for @goalsDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{count} days past'**
  String goalsDaysLate(String count);

  /// No description provided for @goalsNextTask.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String goalsNextTask(String title);

  /// No description provided for @goalsTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get goalsTasks;

  /// No description provided for @goalsNoTasksYet.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get goalsNoTasksYet;

  /// No description provided for @goalsDoneTasks.
  ///
  /// In en, this message translates to:
  /// **'Done ({count})'**
  String goalsDoneTasks(String count);

  /// No description provided for @goalsMarkReached.
  ///
  /// In en, this message translates to:
  /// **'Mark as reached'**
  String get goalsMarkReached;

  /// No description provided for @goalsReopen.
  ///
  /// In en, this message translates to:
  /// **'Open again'**
  String get goalsReopen;

  /// No description provided for @goalsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this goal?'**
  String get goalsDeleteTitle;

  /// No description provided for @goalsDeleteBodyNoTasks.
  ///
  /// In en, this message translates to:
  /// **'Its steps are deleted too.'**
  String get goalsDeleteBodyNoTasks;

  /// No description provided for @goalsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Its steps are deleted too. What should happen to its {count} tasks?'**
  String goalsDeleteBody(String count);

  /// No description provided for @goalsDeleteWithTasks.
  ///
  /// In en, this message translates to:
  /// **'Delete them too'**
  String get goalsDeleteWithTasks;

  /// No description provided for @goalsDeleteKeepTasks.
  ///
  /// In en, this message translates to:
  /// **'Keep the tasks'**
  String get goalsDeleteKeepTasks;

  /// No description provided for @taskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEdit;

  /// No description provided for @taskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get taskTitleLabel;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Chapter 3 exercises'**
  String get taskTitleHint;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the task'**
  String get taskTitleRequired;

  /// No description provided for @taskDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get taskDay;

  /// No description provided for @taskToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get taskToday;

  /// No description provided for @taskTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get taskTomorrow;

  /// No description provided for @taskTime.
  ///
  /// In en, this message translates to:
  /// **'Routine time'**
  String get taskTime;

  /// No description provided for @taskAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get taskAnyTime;

  /// No description provided for @taskGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get taskGoal;

  /// No description provided for @taskNoGoal.
  ///
  /// In en, this message translates to:
  /// **'No goal'**
  String get taskNoGoal;

  /// No description provided for @taskMilestone.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get taskMilestone;

  /// No description provided for @taskNoMilestone.
  ///
  /// In en, this message translates to:
  /// **'No step'**
  String get taskNoMilestone;

  /// No description provided for @taskEstimate.
  ///
  /// In en, this message translates to:
  /// **'How long it takes'**
  String get taskEstimate;

  /// No description provided for @taskNoEstimate.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get taskNoEstimate;

  /// No description provided for @taskDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get taskDeleteTitle;

  /// No description provided for @weeklyReviewNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for your weekly review'**
  String get weeklyReviewNotificationTitle;

  /// No description provided for @weeklyReviewNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Look back at this week\'s tasks and goals, then plan the next week.'**
  String get weeklyReviewNotificationBody;

  /// No description provided for @weeklyReviewButton.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get weeklyReviewButton;

  /// No description provided for @weeklyReviewCardTitle.
  ///
  /// In en, this message translates to:
  /// **'This week\'s review'**
  String get weeklyReviewCardTitle;

  /// No description provided for @weeklyReviewCardBody.
  ///
  /// In en, this message translates to:
  /// **'A few minutes: see how the week went, move what is left, pick next week\'s focus.'**
  String get weeklyReviewCardBody;

  /// No description provided for @weeklyReviewStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get weeklyReviewStart;

  /// No description provided for @weeklyReviewNotThisWeek.
  ///
  /// In en, this message translates to:
  /// **'Not this week'**
  String get weeklyReviewNotThisWeek;

  /// No description provided for @weeklyReviewWeekRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String weeklyReviewWeekRange(String start, String end);

  /// No description provided for @weeklyReviewStepSummary.
  ///
  /// In en, this message translates to:
  /// **'How it went'**
  String get weeklyReviewStepSummary;

  /// No description provided for @weeklyReviewStepLeftover.
  ///
  /// In en, this message translates to:
  /// **'What is left'**
  String get weeklyReviewStepLeftover;

  /// No description provided for @weeklyReviewStepFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get weeklyReviewStepFocus;

  /// No description provided for @weeklyReviewStepNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get weeklyReviewStepNotes;

  /// No description provided for @weeklyReviewStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String weeklyReviewStepOf(String step, String total);

  /// No description provided for @weeklyReviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get weeklyReviewNext;

  /// No description provided for @weeklyReviewBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get weeklyReviewBack;

  /// No description provided for @weeklyReviewFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get weeklyReviewFinish;

  /// No description provided for @weeklyReviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Review saved'**
  String get weeklyReviewSaved;

  /// No description provided for @weeklyReviewTasksDone.
  ///
  /// In en, this message translates to:
  /// **'Tasks done'**
  String get weeklyReviewTasksDone;

  /// No description provided for @weeklyReviewTasksPlanned.
  ///
  /// In en, this message translates to:
  /// **'{count} planned for this week'**
  String weeklyReviewTasksPlanned(String count);

  /// No description provided for @weeklyReviewLeftoverCount.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get weeklyReviewLeftoverCount;

  /// No description provided for @weeklyReviewGoalsReached.
  ///
  /// In en, this message translates to:
  /// **'Goals reached'**
  String get weeklyReviewGoalsReached;

  /// No description provided for @weeklyReviewBlocks.
  ///
  /// In en, this message translates to:
  /// **'My day'**
  String get weeklyReviewBlocks;

  /// No description provided for @weeklyReviewBlocksValue.
  ///
  /// In en, this message translates to:
  /// **'{done} done · {partial} partly · {skipped} skipped'**
  String weeklyReviewBlocksValue(String done, String partial, String skipped);

  /// No description provided for @weeklyReviewGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get weeklyReviewGoalsTitle;

  /// No description provided for @weeklyReviewGoalDoneThisWeek.
  ///
  /// In en, this message translates to:
  /// **'+{count} this week'**
  String weeklyReviewGoalDoneThisWeek(String count);

  /// No description provided for @weeklyReviewGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Reached this week'**
  String get weeklyReviewGoalReached;

  /// No description provided for @weeklyReviewGoalDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get weeklyReviewGoalDueSoon;

  /// No description provided for @weeklyReviewGoalLate.
  ///
  /// In en, this message translates to:
  /// **'Past its date'**
  String get weeklyReviewGoalLate;

  /// No description provided for @weeklyReviewEmptyWeek.
  ///
  /// In en, this message translates to:
  /// **'Nothing was planned or done this week. That is fine; next week is a fresh start.'**
  String get weeklyReviewEmptyWeek;

  /// No description provided for @weeklyReviewLeftoverHint.
  ///
  /// In en, this message translates to:
  /// **'Choose for each task. A task you do not change stays as it is.'**
  String get weeklyReviewLeftoverHint;

  /// No description provided for @weeklyReviewLeftoverEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing left over. Well done!'**
  String get weeklyReviewLeftoverEmpty;

  /// No description provided for @weeklyReviewKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get weeklyReviewKeep;

  /// No description provided for @weeklyReviewNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get weeklyReviewNoDate;

  /// No description provided for @weeklyReviewDrop.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get weeklyReviewDrop;

  /// No description provided for @weeklyReviewMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get weeklyReviewMoveTo;

  /// No description provided for @weeklyReviewAllTo.
  ///
  /// In en, this message translates to:
  /// **'All to {day}'**
  String weeklyReviewAllTo(String day);

  /// No description provided for @weeklyReviewAllKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep all'**
  String get weeklyReviewAllKeep;

  /// No description provided for @weeklyReviewFocusHint.
  ///
  /// In en, this message translates to:
  /// **'Pick up to {max} goals to put first next week. Optional.'**
  String weeklyReviewFocusHint(String max);

  /// No description provided for @weeklyReviewFocusCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} chosen'**
  String weeklyReviewFocusCount(String count, String max);

  /// No description provided for @weeklyReviewFocusEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active goals. You can add one from the Goals tab any time.'**
  String get weeklyReviewFocusEmpty;

  /// No description provided for @weeklyReviewWentWell.
  ///
  /// In en, this message translates to:
  /// **'What went well?'**
  String get weeklyReviewWentWell;

  /// No description provided for @weeklyReviewToChange.
  ///
  /// In en, this message translates to:
  /// **'What will I change?'**
  String get weeklyReviewToChange;

  /// No description provided for @weeklyReviewNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Both are optional.'**
  String get weeklyReviewNotesHint;

  /// No description provided for @weeklyReviewFocusSection.
  ///
  /// In en, this message translates to:
  /// **'This week\'s focus'**
  String get weeklyReviewFocusSection;

  /// No description provided for @weeklyReviewStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get weeklyReviewStatusDone;

  /// No description provided for @weeklyReviewStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped this week'**
  String get weeklyReviewStatusSkipped;

  /// No description provided for @weeklyReviewStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Not done yet'**
  String get weeklyReviewStatusOpen;

  /// No description provided for @weeklyReviewEdit.
  ///
  /// In en, this message translates to:
  /// **'View or edit'**
  String get weeklyReviewEdit;

  /// No description provided for @weeklyReviewPast.
  ///
  /// In en, this message translates to:
  /// **'Earlier reviews'**
  String get weeklyReviewPast;

  /// No description provided for @weeklyReviewSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get weeklyReviewSettingsTitle;

  /// No description provided for @weeklyReviewSettingDay.
  ///
  /// In en, this message translates to:
  /// **'Review day'**
  String get weeklyReviewSettingDay;

  /// No description provided for @weeklyReviewSettingDayHint.
  ///
  /// In en, this message translates to:
  /// **'The week ends on this day.'**
  String get weeklyReviewSettingDayHint;

  /// No description provided for @weeklyReviewSettingNotify.
  ///
  /// In en, this message translates to:
  /// **'Remind me on the review day'**
  String get weeklyReviewSettingNotify;

  /// No description provided for @weeklyReviewSettingTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get weeklyReviewSettingTime;

  /// No description provided for @weeklyReviewDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete review'**
  String get weeklyReviewDelete;

  /// No description provided for @weeklyReviewDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this review? Tasks and goals stay as they are.'**
  String get weeklyReviewDeleteConfirm;

  /// No description provided for @weeklyReviewSkipStep.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get weeklyReviewSkipStep;

  /// No description provided for @focusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusTitle;

  /// No description provided for @focusPhaseWork.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get focusPhaseWork;

  /// No description provided for @focusPhaseShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get focusPhaseShortBreak;

  /// No description provided for @focusPhaseLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get focusPhaseLongBreak;

  /// No description provided for @focusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get focusPaused;

  /// No description provided for @focusFinishedNotice.
  ///
  /// In en, this message translates to:
  /// **'Focus finished. It is added when you open the app.'**
  String get focusFinishedNotice;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusResume;

  /// No description provided for @focusStop.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get focusStop;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get focusStart;

  /// No description provided for @focusStartFocus.
  ///
  /// In en, this message translates to:
  /// **'Start focus'**
  String get focusStartFocus;

  /// No description provided for @focusModeLabel.
  ///
  /// In en, this message translates to:
  /// **'How'**
  String get focusModeLabel;

  /// No description provided for @focusModePomodoro.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro'**
  String get focusModePomodoro;

  /// No description provided for @focusModeCountdown.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get focusModeCountdown;

  /// No description provided for @focusModeStopwatch.
  ///
  /// In en, this message translates to:
  /// **'Stopwatch'**
  String get focusModeStopwatch;

  /// No description provided for @focusModeBlock.
  ///
  /// In en, this message translates to:
  /// **'Until the routine time ends'**
  String get focusModeBlock;

  /// No description provided for @focusLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get focusLength;

  /// No description provided for @focusCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get focusCustom;

  /// No description provided for @focusWorkLength.
  ///
  /// In en, this message translates to:
  /// **'Focus (min)'**
  String get focusWorkLength;

  /// No description provided for @focusShortBreakLength.
  ///
  /// In en, this message translates to:
  /// **'Short break (min)'**
  String get focusShortBreakLength;

  /// No description provided for @focusLongBreakLength.
  ///
  /// In en, this message translates to:
  /// **'Long break (min)'**
  String get focusLongBreakLength;

  /// No description provided for @focusLongBreakEvery.
  ///
  /// In en, this message translates to:
  /// **'Long break after (rounds)'**
  String get focusLongBreakEvery;

  /// No description provided for @focusRounds.
  ///
  /// In en, this message translates to:
  /// **'Rounds'**
  String get focusRounds;

  /// No description provided for @focusBlockUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String focusBlockUntil(String time);

  /// No description provided for @focusStopwatchHint.
  ///
  /// In en, this message translates to:
  /// **'Counts up until you finish it.'**
  String get focusStopwatchHint;

  /// No description provided for @focusNoLink.
  ///
  /// In en, this message translates to:
  /// **'Nothing in particular'**
  String get focusNoLink;

  /// No description provided for @focusCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get focusCategory;

  /// No description provided for @focusRunning.
  ///
  /// In en, this message translates to:
  /// **'Focus is running'**
  String get focusRunning;

  /// No description provided for @focusNoneRunning.
  ///
  /// In en, this message translates to:
  /// **'No focus is running.'**
  String get focusNoneRunning;

  /// No description provided for @focusDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get focusDiscard;

  /// No description provided for @focusDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard this session? Its time will not be saved.'**
  String get focusDiscardConfirm;

  /// No description provided for @focusStopConfirm.
  ///
  /// In en, this message translates to:
  /// **'Finish and save this session?'**
  String get focusStopConfirm;

  /// No description provided for @focusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {time} of focus'**
  String focusSaved(String time);

  /// No description provided for @focusTooShort.
  ///
  /// In en, this message translates to:
  /// **'Less than a minute, so it was not saved.'**
  String get focusTooShort;

  /// No description provided for @focusToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {time}'**
  String focusToday(String time);

  /// No description provided for @focusLog.
  ///
  /// In en, this message translates to:
  /// **'Focus log'**
  String get focusLog;

  /// No description provided for @focusAddManual.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get focusAddManual;

  /// No description provided for @focusManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Add focus time'**
  String get focusManualTitle;

  /// No description provided for @focusEditManual.
  ///
  /// In en, this message translates to:
  /// **'Edit focus time'**
  String get focusEditManual;

  /// No description provided for @focusManualHint.
  ///
  /// In en, this message translates to:
  /// **'Forgot the timer? Write it here. The last 7 days can be changed.'**
  String get focusManualHint;

  /// No description provided for @focusDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get focusDay;

  /// No description provided for @focusHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get focusHours;

  /// No description provided for @focusMinutesField.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get focusMinutesField;

  /// No description provided for @focusNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get focusNote;

  /// No description provided for @focusSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get focusSave;

  /// No description provided for @focusDurationRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a time above zero.'**
  String get focusDurationRequired;

  /// No description provided for @focusLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No focus in the last 7 days yet.'**
  String get focusLogEmpty;

  /// No description provided for @focusDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get focusDeleteConfirm;

  /// No description provided for @focusSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Written'**
  String get focusSourceManual;

  /// No description provided for @focusAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'A focus is running. Starting a new one finishes and saves it.'**
  String get focusAlreadyRunning;

  /// No description provided for @focusGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get focusGoal;

  /// No description provided for @focusNoGoal.
  ///
  /// In en, this message translates to:
  /// **'No goal'**
  String get focusNoGoal;

  /// No description provided for @focusRoundOf.
  ///
  /// In en, this message translates to:
  /// **'Round {round} of {total}'**
  String focusRoundOf(String round, String total);

  /// No description provided for @focusElapsed.
  ///
  /// In en, this message translates to:
  /// **'Focused'**
  String get focusElapsed;

  /// No description provided for @focusRemaining.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get focusRemaining;

  /// No description provided for @timeTab.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeTab;

  /// No description provided for @timePeriodDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get timePeriodDay;

  /// No description provided for @timePeriodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get timePeriodWeek;

  /// No description provided for @timePeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get timePeriodMonth;

  /// No description provided for @timeFocused.
  ///
  /// In en, this message translates to:
  /// **'Focused'**
  String get timeFocused;

  /// No description provided for @timePlannedValue.
  ///
  /// In en, this message translates to:
  /// **'Planned {time}'**
  String timePlannedValue(String time);

  /// No description provided for @timeTargetValue.
  ///
  /// In en, this message translates to:
  /// **'Target {time}'**
  String timeTargetValue(String time);

  /// No description provided for @timeStreak.
  ///
  /// In en, this message translates to:
  /// **'Focus streak'**
  String get timeStreak;

  /// No description provided for @timeStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String timeStreakDays(String count);

  /// No description provided for @timeBestHour.
  ///
  /// In en, this message translates to:
  /// **'Best around {time}'**
  String timeBestHour(String time);

  /// No description provided for @timeRoutineScore.
  ///
  /// In en, this message translates to:
  /// **'Routine and time'**
  String get timeRoutineScore;

  /// No description provided for @timeRoutineScoreHint.
  ///
  /// In en, this message translates to:
  /// **'Own blocks done and time against the plan'**
  String get timeRoutineScoreHint;

  /// No description provided for @timeRoutineScoreNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day'**
  String get timeRoutineScoreNone;

  /// No description provided for @timeByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get timeByCategory;

  /// No description provided for @timeTargets.
  ///
  /// In en, this message translates to:
  /// **'Daily targets'**
  String get timeTargets;

  /// No description provided for @timeTargetsHint.
  ///
  /// In en, this message translates to:
  /// **'Optional: how long you want to give each category a day. Leave it at zero for none.'**
  String get timeTargetsHint;

  /// No description provided for @timeNoTarget.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get timeNoTarget;

  /// No description provided for @timeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No time yet'**
  String get timeEmptyTitle;

  /// No description provided for @timeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start a focus or write down time, and it shows here by category.'**
  String get timeEmptyBody;

  /// No description provided for @timeMonthNoPlan.
  ///
  /// In en, this message translates to:
  /// **'A month shows focused time only; plans and targets are on the day and week views.'**
  String get timeMonthNoPlan;

  /// No description provided for @reflectionFocusLine.
  ///
  /// In en, this message translates to:
  /// **'Focus this day: {time}'**
  String reflectionFocusLine(String time);

  /// No description provided for @reflectionFocusOfPlan.
  ///
  /// In en, this message translates to:
  /// **'Focus: {time} of {plan} planned ({percent}%)'**
  String reflectionFocusOfPlan(String time, String plan, String percent);

  /// No description provided for @screenTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone time'**
  String get screenTimeTitle;

  /// No description provided for @screenTimeAskTitle.
  ///
  /// In en, this message translates to:
  /// **'See how much time goes on your phone?'**
  String get screenTimeAskTitle;

  /// No description provided for @screenTimeAskBody.
  ///
  /// In en, this message translates to:
  /// **'With Android\'s usage access the app can show time on time-wasting apps, phone time during your study and work blocks and prayer times, and how often you unlock. It is only read, stays on this phone and is never synced or shared.'**
  String get screenTimeAskBody;

  /// No description provided for @screenTimeAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow in settings'**
  String get screenTimeAllow;

  /// No description provided for @screenTimeNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'Not needed'**
  String get screenTimeNotNeeded;

  /// No description provided for @screenTimeShowCard.
  ///
  /// In en, this message translates to:
  /// **'Phone time'**
  String get screenTimeShowCard;

  /// No description provided for @screenTimeWaste.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps'**
  String get screenTimeWaste;

  /// No description provided for @screenTimeMostly.
  ///
  /// In en, this message translates to:
  /// **'Mostly {app}'**
  String screenTimeMostly(String app);

  /// No description provided for @screenTimeUnlocks.
  ///
  /// In en, this message translates to:
  /// **'Unlocks'**
  String get screenTimeUnlocks;

  /// No description provided for @screenTimeTotal.
  ///
  /// In en, this message translates to:
  /// **'Phone total {time}'**
  String screenTimeTotal(String time);

  /// No description provided for @screenTimeInBlocks.
  ///
  /// In en, this message translates to:
  /// **'In focus blocks'**
  String get screenTimeInBlocks;

  /// No description provided for @screenTimeInPrayer.
  ///
  /// In en, this message translates to:
  /// **'In prayer times'**
  String get screenTimeInPrayer;

  /// No description provided for @screenTimeChangeKind.
  ///
  /// In en, this message translates to:
  /// **'Change kind'**
  String get screenTimeChangeKind;

  /// No description provided for @screenTimeKindWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get screenTimeKindWork;

  /// No description provided for @screenTimeKindNeutral.
  ///
  /// In en, this message translates to:
  /// **'Ordinary'**
  String get screenTimeKindNeutral;

  /// No description provided for @screenTimeKindWaste.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting'**
  String get screenTimeKindWaste;

  /// No description provided for @screenTimeShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all apps'**
  String get screenTimeShowAll;

  /// No description provided for @screenTimeShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get screenTimeShowLess;

  /// No description provided for @screenTimePrivacy.
  ///
  /// In en, this message translates to:
  /// **'These numbers stay on this phone only.'**
  String get screenTimePrivacy;

  /// No description provided for @screenTimeLineWaste.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps: {time}'**
  String screenTimeLineWaste(String time);

  /// No description provided for @screenTimeLineWasteMostly.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps: {time}, mostly {app}'**
  String screenTimeLineWasteMostly(String time, String app);

  /// No description provided for @screenTimeLineBlocks.
  ///
  /// In en, this message translates to:
  /// **'{time} during study and work blocks'**
  String screenTimeLineBlocks(String time);

  /// No description provided for @salahLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Salah lock'**
  String get salahLockTitle;

  /// No description provided for @salahLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps locked at prayer times'**
  String get salahLockSubtitle;

  /// No description provided for @salahLockIntro.
  ///
  /// In en, this message translates to:
  /// **'At each prayer you choose, the chosen apps are covered by a lock screen for a while. Pray and tap \"I have prayed\", and the lock ends at once.'**
  String get salahLockIntro;

  /// No description provided for @salahLockMasterSwitch.
  ///
  /// In en, this message translates to:
  /// **'Turn on salah lock'**
  String get salahLockMasterSwitch;

  /// No description provided for @salahLockPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Needed on this phone'**
  String get salahLockPermissionsTitle;

  /// No description provided for @salahLockPermUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage access (to see which app is open)'**
  String get salahLockPermUsage;

  /// No description provided for @salahLockPermOverlay.
  ///
  /// In en, this message translates to:
  /// **'Display over other apps (to show the lock screen)'**
  String get salahLockPermOverlay;

  /// No description provided for @salahLockAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get salahLockAllow;

  /// No description provided for @salahLockAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get salahLockAllowed;

  /// No description provided for @salahLockNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission missing: the lock cannot work yet'**
  String get salahLockNeedsPermission;

  /// No description provided for @salahLockPrayersTitle.
  ///
  /// In en, this message translates to:
  /// **'Which prayers, and when'**
  String get salahLockPrayersTitle;

  /// No description provided for @salahLockFromStart.
  ///
  /// In en, this message translates to:
  /// **'Prayer start'**
  String get salahLockFromStart;

  /// No description provided for @salahLockFromJamaah.
  ///
  /// In en, this message translates to:
  /// **'Jamaat'**
  String get salahLockFromJamaah;

  /// No description provided for @salahLockStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get salahLockStarts;

  /// No description provided for @salahLockLength.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get salahLockLength;

  /// No description provided for @salahLockOffsetAfter.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min after'**
  String salahLockOffsetAfter(String minutes);

  /// No description provided for @salahLockOffsetBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min before'**
  String salahLockOffsetBefore(String minutes);

  /// No description provided for @salahLockOffsetAt.
  ///
  /// In en, this message translates to:
  /// **'Right then'**
  String get salahLockOffsetAt;

  /// No description provided for @salahLockMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String salahLockMinutes(String minutes);

  /// No description provided for @salahLockTodayRange.
  ///
  /// In en, this message translates to:
  /// **'Today {start} – {end}'**
  String salahLockTodayRange(String start, String end);

  /// No description provided for @salahLockNoJamaah.
  ///
  /// In en, this message translates to:
  /// **'No jamaat time set; the prayer start is used.'**
  String get salahLockNoJamaah;

  /// No description provided for @salahLockAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Apps that are locked'**
  String get salahLockAppsTitle;

  /// No description provided for @salahLockAppsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} apps'**
  String salahLockAppsCount(String count);

  /// No description provided for @salahLockAppsEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get salahLockAppsEdit;

  /// No description provided for @salahLockAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps are chosen already. Phone, SMS and this app are never locked.'**
  String get salahLockAppsHint;

  /// No description provided for @salahLockAppsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No apps found on this phone.'**
  String get salahLockAppsEmpty;

  /// No description provided for @salahLockAppsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search apps'**
  String get salahLockAppsSearch;

  /// No description provided for @salahLockUnlockRule.
  ///
  /// In en, this message translates to:
  /// **'If it is urgent: type a sentence, wait 30 seconds, and the app opens for 10 minutes, up to 3 times a day.'**
  String get salahLockUnlockRule;

  /// No description provided for @salahLockPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'The app list stays on this phone; the prayer times you set go to all your phones.'**
  String get salahLockPhoneOnly;

  /// No description provided for @salahLockCardOff.
  ///
  /// In en, this message translates to:
  /// **'Off · lock time-wasting apps at prayer times'**
  String get salahLockCardOff;

  /// No description provided for @salahLockCardNext.
  ///
  /// In en, this message translates to:
  /// **'On · next lock {time}'**
  String salahLockCardNext(String time);

  /// No description provided for @salahLockCardOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get salahLockCardOn;

  /// No description provided for @salahLockSentence.
  ///
  /// In en, this message translates to:
  /// **'I am opening this app at prayer time knowingly'**
  String get salahLockSentence;

  /// No description provided for @salahLockScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for {prayer}'**
  String salahLockScreenTitle(String prayer);

  /// No description provided for @salahLockScreenUntil.
  ///
  /// In en, this message translates to:
  /// **'This app is locked until {time}'**
  String salahLockScreenUntil(String time);

  /// No description provided for @salahLockPrayed.
  ///
  /// In en, this message translates to:
  /// **'I have prayed'**
  String get salahLockPrayed;

  /// No description provided for @salahLockOpenAnyway.
  ///
  /// In en, this message translates to:
  /// **'Open anyway'**
  String get salahLockOpenAnyway;

  /// No description provided for @salahLockGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get salahLockGoBack;

  /// No description provided for @salahLockTypeSentence.
  ///
  /// In en, this message translates to:
  /// **'To open it, type this sentence exactly'**
  String get salahLockTypeSentence;

  /// No description provided for @salahLockWait.
  ///
  /// In en, this message translates to:
  /// **'Wait… {seconds} s'**
  String salahLockWait(String seconds);

  /// No description provided for @salahLockUnlocksLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left today'**
  String salahLockUnlocksLeft(String count);

  /// No description provided for @salahLockNoUnlocksLeft.
  ///
  /// In en, this message translates to:
  /// **'No more unlocks today'**
  String get salahLockNoUnlocksLeft;

  /// No description provided for @salahLockNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: time-wasting apps locked until {time}'**
  String salahLockNotificationBody(String prayer, String time);

  /// No description provided for @strictLockChannel.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get strictLockChannel;

  /// No description provided for @salahLockPause.
  ///
  /// In en, this message translates to:
  /// **'Pause for a few days'**
  String get salahLockPause;

  /// No description provided for @salahLockPauseToday.
  ///
  /// In en, this message translates to:
  /// **'Today only'**
  String get salahLockPauseToday;

  /// No description provided for @salahLockPauseDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String salahLockPauseDays(String days);

  /// No description provided for @salahLockPausedUntil.
  ///
  /// In en, this message translates to:
  /// **'Paused until {date}'**
  String salahLockPausedUntil(String date);

  /// No description provided for @salahLockResume.
  ///
  /// In en, this message translates to:
  /// **'Turn back on'**
  String get salahLockResume;

  /// No description provided for @salahLockExcusedHint.
  ///
  /// In en, this message translates to:
  /// **'A prayer marked as excused is not locked either.'**
  String get salahLockExcusedHint;

  /// No description provided for @focusLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus lock'**
  String get focusLockTitle;

  /// No description provided for @focusLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Distracting apps locked while you study or work'**
  String get focusLockSubtitle;

  /// No description provided for @focusLockIntro.
  ///
  /// In en, this message translates to:
  /// **'While a focus timer runs, or during the routine times you pick, the chosen apps are covered by a lock screen.'**
  String get focusLockIntro;

  /// No description provided for @focusLockMasterSwitch.
  ///
  /// In en, this message translates to:
  /// **'Turn on focus lock'**
  String get focusLockMasterSwitch;

  /// No description provided for @focusLockWhenTitle.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get focusLockWhenTitle;

  /// No description provided for @focusLockTimer.
  ///
  /// In en, this message translates to:
  /// **'While a focus timer runs'**
  String get focusLockTimer;

  /// No description provided for @focusLockTimerHint.
  ///
  /// In en, this message translates to:
  /// **'Work rounds only; breaks and a paused timer stay free.'**
  String get focusLockTimerHint;

  /// No description provided for @focusLockTimesHint.
  ///
  /// In en, this message translates to:
  /// **'And during these routine times, timer or not:'**
  String get focusLockTimesHint;

  /// No description provided for @focusLockNoTimes.
  ///
  /// In en, this message translates to:
  /// **'No routine times yet. Add one on My Day.'**
  String get focusLockNoTimes;

  /// No description provided for @focusLockDifficultyTitle.
  ///
  /// In en, this message translates to:
  /// **'If you need to open an app'**
  String get focusLockDifficultyTitle;

  /// No description provided for @focusLockSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get focusLockSoft;

  /// No description provided for @focusLockMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get focusLockMedium;

  /// No description provided for @focusLockSoftRule.
  ///
  /// In en, this message translates to:
  /// **'A question and a 10 second wait; then the app opens for 5 minutes.'**
  String get focusLockSoftRule;

  /// No description provided for @focusLockMediumRule.
  ///
  /// In en, this message translates to:
  /// **'Type a sentence and wait 30 seconds; then the app opens for 10 minutes, up to 3 times a day.'**
  String get focusLockMediumRule;

  /// No description provided for @focusLockPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'The app list stays on this phone; the times and the difficulty go to all your phones.'**
  String get focusLockPhoneOnly;

  /// No description provided for @focusLockCardOff.
  ///
  /// In en, this message translates to:
  /// **'Off · lock distracting apps while you focus'**
  String get focusLockCardOff;

  /// No description provided for @focusLockCardRunning.
  ///
  /// In en, this message translates to:
  /// **'Locked now · until {time}'**
  String focusLockCardRunning(String time);

  /// No description provided for @focusLockInThisTime.
  ///
  /// In en, this message translates to:
  /// **'Focus lock in this time'**
  String get focusLockInThisTime;

  /// No description provided for @focusLockInThisTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Chosen apps are locked for the whole time.'**
  String get focusLockInThisTimeHint;

  /// No description provided for @focusLockTurnOnFirst.
  ///
  /// In en, this message translates to:
  /// **'Turning this on also turns on the focus lock.'**
  String get focusLockTurnOnFirst;

  /// No description provided for @focusLockDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'focus'**
  String get focusLockDefaultTitle;

  /// No description provided for @focusLockSentence.
  ///
  /// In en, this message translates to:
  /// **'I am leaving my focus time knowingly'**
  String get focusLockSentence;

  /// No description provided for @focusLockScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for {title}'**
  String focusLockScreenTitle(String title);

  /// No description provided for @focusLockSoftQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you really want to open it now? Your focus time is running.'**
  String get focusLockSoftQuestion;

  /// No description provided for @focusLockNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{title}: apps locked until {time}'**
  String focusLockNotificationBody(String title, String time);

  /// No description provided for @strictDndTitle.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb during the lock'**
  String get strictDndTitle;

  /// No description provided for @strictDndHint.
  ///
  /// In en, this message translates to:
  /// **'Calls and notifications stay quiet; alarms still ring. Your earlier mode comes back afterwards.'**
  String get strictDndHint;

  /// No description provided for @strictDndNeedsAccess.
  ///
  /// In en, this message translates to:
  /// **'Needs \"Do Not Disturb access\"'**
  String get strictDndNeedsAccess;

  /// No description provided for @sleepLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep lock'**
  String get sleepLockTitle;

  /// No description provided for @sleepLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Apps locked at night until Fajr'**
  String get sleepLockSubtitle;

  /// No description provided for @sleepLockIntro.
  ///
  /// In en, this message translates to:
  /// **'From the time you set at night until Fajr, the chosen apps are covered by a lock screen, so you sleep on time and wake for Fajr.'**
  String get sleepLockIntro;

  /// No description provided for @sleepLockMasterSwitch.
  ///
  /// In en, this message translates to:
  /// **'Turn on sleep lock'**
  String get sleepLockMasterSwitch;

  /// No description provided for @sleepLockStart.
  ///
  /// In en, this message translates to:
  /// **'Starts at'**
  String get sleepLockStart;

  /// No description provided for @sleepLockEnd.
  ///
  /// In en, this message translates to:
  /// **'Ends at'**
  String get sleepLockEnd;

  /// No description provided for @sleepLockEndFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get sleepLockEndFajr;

  /// No description provided for @sleepLockEndFixed.
  ///
  /// In en, this message translates to:
  /// **'A set time'**
  String get sleepLockEndFixed;

  /// No description provided for @sleepLockRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String sleepLockRange(String start, String end);

  /// No description provided for @sleepLockCardOff.
  ///
  /// In en, this message translates to:
  /// **'Off · lock apps at night until Fajr'**
  String get sleepLockCardOff;

  /// No description provided for @sleepLockSentence.
  ///
  /// In en, this message translates to:
  /// **'I am staying up knowingly instead of sleeping'**
  String get sleepLockSentence;

  /// No description provided for @sleepLockScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to sleep'**
  String get sleepLockScreenTitle;

  /// No description provided for @sleepLockSoftQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you really want to open it now? It is time to sleep.'**
  String get sleepLockSoftQuestion;

  /// No description provided for @sleepLockNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Apps locked until {time}'**
  String sleepLockNotificationBody(String time);

  /// No description provided for @dailyLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily limits'**
  String get dailyLimitTitle;

  /// No description provided for @dailyLimitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A daily time limit for apps'**
  String get dailyLimitSubtitle;

  /// No description provided for @dailyLimitIntro.
  ///
  /// In en, this message translates to:
  /// **'Set how long an app may be used each day. You get a warning 5 minutes before the end; when the time is used up, the app is locked until midnight.'**
  String get dailyLimitIntro;

  /// No description provided for @dailyLimitMasterSwitch.
  ///
  /// In en, this message translates to:
  /// **'Turn on daily limits'**
  String get dailyLimitMasterSwitch;

  /// No description provided for @dailyLimitTotalTitle.
  ///
  /// In en, this message translates to:
  /// **'All time-wasting apps together'**
  String get dailyLimitTotalTitle;

  /// No description provided for @dailyLimitTotalSwitch.
  ///
  /// In en, this message translates to:
  /// **'One limit for all of them'**
  String get dailyLimitTotalSwitch;

  /// No description provided for @dailyLimitTotalHint.
  ///
  /// In en, this message translates to:
  /// **'Apps marked as time-wasting on the phone time list.'**
  String get dailyLimitTotalHint;

  /// No description provided for @dailyLimitUsedLeft.
  ///
  /// In en, this message translates to:
  /// **'Used today {used} · {left} left'**
  String dailyLimitUsedLeft(String used, String left);

  /// No description provided for @dailyLimitAppsTitle.
  ///
  /// In en, this message translates to:
  /// **'Limit per app'**
  String get dailyLimitAppsTitle;

  /// No description provided for @dailyLimitRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove limit'**
  String get dailyLimitRemove;

  /// No description provided for @dailyLimitAddApp.
  ///
  /// In en, this message translates to:
  /// **'Add an app'**
  String get dailyLimitAddApp;

  /// No description provided for @dailyLimitAddHint.
  ///
  /// In en, this message translates to:
  /// **'Most used today first. A new limit starts at 30 minutes.'**
  String get dailyLimitAddHint;

  /// No description provided for @dailyLimitUsedToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String dailyLimitUsedToday(String time);

  /// No description provided for @dailyLimitPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get dailyLimitPerDay;

  /// No description provided for @dailyLimitHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'A notification 5 minutes before the end; after that the app stays locked until midnight. A new day starts fresh.'**
  String get dailyLimitHowItWorks;

  /// No description provided for @dailyLimitPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'The limits go to all your phones; the time is counted on each phone separately.'**
  String get dailyLimitPhoneOnly;

  /// No description provided for @dailyLimitCardOff.
  ///
  /// In en, this message translates to:
  /// **'Off · set a daily time for apps'**
  String get dailyLimitCardOff;

  /// No description provided for @dailyLimitCardOn.
  ///
  /// In en, this message translates to:
  /// **'On · {count} limits'**
  String dailyLimitCardOn(String count);

  /// No description provided for @dailyLimitTotalName.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting apps'**
  String get dailyLimitTotalName;

  /// No description provided for @dailyLimitWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'{title}: {minutes} min left today'**
  String dailyLimitWarnTitle(String title, String minutes);

  /// No description provided for @dailyLimitWarnBody.
  ///
  /// In en, this message translates to:
  /// **'Then it is locked until midnight.'**
  String get dailyLimitWarnBody;

  /// No description provided for @dailyLimitSentence.
  ///
  /// In en, this message translates to:
  /// **'I am going over my daily limit knowingly'**
  String get dailyLimitSentence;

  /// No description provided for @dailyLimitScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'{title}: today\'s time is used up'**
  String dailyLimitScreenTitle(String title);

  /// No description provided for @dailyLimitSoftQuestion.
  ///
  /// In en, this message translates to:
  /// **'Today\'s time is used up. Open it anyway?'**
  String get dailyLimitSoftQuestion;

  /// No description provided for @dailyLimitNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Keeping an eye on today\'s limits'**
  String get dailyLimitNotificationBody;

  /// No description provided for @mentorTitle.
  ///
  /// In en, this message translates to:
  /// **'Mentor'**
  String get mentorTitle;

  /// No description provided for @mentorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share your own progress with a teacher, ustadh or parent'**
  String get mentorSubtitle;

  /// No description provided for @mentorPrinciple.
  ///
  /// In en, this message translates to:
  /// **'You share a daily summary of your own progress yourself. Nobody can see your phone, apps or notes. You choose what goes and can stop at any time.'**
  String get mentorPrinciple;

  /// No description provided for @mentorScopeRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine and goals'**
  String get mentorScopeRoutine;

  /// No description provided for @mentorScopeTime.
  ///
  /// In en, this message translates to:
  /// **'Time and focus'**
  String get mentorScopeTime;

  /// No description provided for @mentorScopeWaste.
  ///
  /// In en, this message translates to:
  /// **'Total time-wasting'**
  String get mentorScopeWaste;

  /// No description provided for @mentorScopeLocks.
  ///
  /// In en, this message translates to:
  /// **'Locks'**
  String get mentorScopeLocks;

  /// No description provided for @mentorScopeIbadah.
  ///
  /// In en, this message translates to:
  /// **'Amal and prayers'**
  String get mentorScopeIbadah;

  /// No description provided for @mentorNeedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use mentor mode'**
  String get mentorNeedSignIn;

  /// No description provided for @mentorNeedSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Sharing goes through your account. Sign in from Settings, then come back here.'**
  String get mentorNeedSignInBody;

  /// No description provided for @mentorNoInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs an internet connection'**
  String get mentorNoInternet;

  /// No description provided for @mentorCodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No mentor has this code'**
  String get mentorCodeNotFound;

  /// No description provided for @mentorOwnCode.
  ///
  /// In en, this message translates to:
  /// **'That is your own code'**
  String get mentorOwnCode;

  /// No description provided for @mentorFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong, try again'**
  String get mentorFailed;

  /// No description provided for @mentorRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'End sharing?'**
  String get mentorRemoveTitle;

  /// No description provided for @mentorRemoveStudentSide.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer see your progress. Your shared summaries are deleted when you share with nobody.'**
  String mentorRemoveStudentSide(String name);

  /// No description provided for @mentorRemoveMentorSide.
  ///
  /// In en, this message translates to:
  /// **'You will no longer see {name}\'s progress.'**
  String mentorRemoveMentorSide(String name);

  /// No description provided for @mentorRemove.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get mentorRemove;

  /// No description provided for @mentorMyMentors.
  ///
  /// In en, this message translates to:
  /// **'My mentors'**
  String get mentorMyMentors;

  /// No description provided for @mentorAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a mentor'**
  String get mentorAddTitle;

  /// No description provided for @mentorCodeField.
  ///
  /// In en, this message translates to:
  /// **'Mentor\'s code (8 letters)'**
  String get mentorCodeField;

  /// No description provided for @mentorWhatShared.
  ///
  /// In en, this message translates to:
  /// **'What is shared:'**
  String get mentorWhatShared;

  /// No description provided for @mentorConsent.
  ///
  /// In en, this message translates to:
  /// **'Only a daily summary goes, never app names, notes or what you wrote. The mentor sees it after accepting.'**
  String get mentorConsent;

  /// No description provided for @mentorCodeShape.
  ///
  /// In en, this message translates to:
  /// **'A mentor code has 8 letters and digits'**
  String get mentorCodeShape;

  /// No description provided for @mentorRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Sharing starts when the mentor accepts.'**
  String get mentorRequestSent;

  /// No description provided for @mentorSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get mentorSendRequest;

  /// No description provided for @mentorIAmMentor.
  ///
  /// In en, this message translates to:
  /// **'I am a mentor'**
  String get mentorIAmMentor;

  /// No description provided for @mentorNoStudents.
  ///
  /// In en, this message translates to:
  /// **'No students yet. Give your code to a student.'**
  String get mentorNoStudents;

  /// No description provided for @mentorStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get mentorStatusAccepted;

  /// No description provided for @mentorStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the mentor'**
  String get mentorStatusPending;

  /// No description provided for @mentorStopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get mentorStopSharing;

  /// No description provided for @mentorWantsToShare.
  ///
  /// In en, this message translates to:
  /// **'Wants to share their progress with you'**
  String get mentorWantsToShare;

  /// No description provided for @mentorNoSummaryYet.
  ///
  /// In en, this message translates to:
  /// **'No summary yet'**
  String get mentorNoSummaryYet;

  /// No description provided for @mentorDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get mentorDecline;

  /// No description provided for @mentorAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get mentorAccept;

  /// No description provided for @mentorLineRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine {value}%'**
  String mentorLineRoutine(String value);

  /// No description provided for @mentorLineStudy.
  ///
  /// In en, this message translates to:
  /// **'Study {value} min'**
  String mentorLineStudy(String value);

  /// No description provided for @mentorLineFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus {value} min'**
  String mentorLineFocus(String value);

  /// No description provided for @mentorLineWaste.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting {value} min'**
  String mentorLineWaste(String value);

  /// No description provided for @mentorLinePrayers.
  ///
  /// In en, this message translates to:
  /// **'Prayers {value}'**
  String mentorLinePrayers(String value);

  /// No description provided for @mentorLineUnlocks.
  ///
  /// In en, this message translates to:
  /// **'Opened anyway {value} times'**
  String mentorLineUnlocks(String value);

  /// No description provided for @mentorWeekSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The last 7 days, only what they share'**
  String get mentorWeekSubtitle;

  /// No description provided for @mentorMyCode.
  ///
  /// In en, this message translates to:
  /// **'My mentor code'**
  String get mentorMyCode;

  /// No description provided for @mentorCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get mentorCopyCode;

  /// No description provided for @mentorCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied'**
  String get mentorCodeCopied;

  /// No description provided for @mentorMyCodeHint.
  ///
  /// In en, this message translates to:
  /// **'A student enters this code to share their progress with you. You accept each request.'**
  String get mentorMyCodeHint;

  /// No description provided for @mentorCardSharing.
  ///
  /// In en, this message translates to:
  /// **'You share your progress with {count} mentors'**
  String mentorCardSharing(String count);

  /// No description provided for @mentorCardStudents.
  ///
  /// In en, this message translates to:
  /// **'{count} students share with you'**
  String mentorCardStudents(String count);

  /// No description provided for @mentorCardOff.
  ///
  /// In en, this message translates to:
  /// **'Share your progress with a teacher or ustadh'**
  String get mentorCardOff;

  /// No description provided for @mentorDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'My students'**
  String get mentorDashboardTitle;

  /// No description provided for @mentorDashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How each student is doing, from what they share'**
  String get mentorDashboardSubtitle;

  /// No description provided for @mentorDashboardStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get mentorDashboardStudents;

  /// No description provided for @mentorDashboardNeedAttention.
  ///
  /// In en, this message translates to:
  /// **'Need attention'**
  String get mentorDashboardNeedAttention;

  /// No description provided for @mentorDashboardCardLine.
  ///
  /// In en, this message translates to:
  /// **'{count} students · {attention} need attention'**
  String mentorDashboardCardLine(String count, String attention);

  /// No description provided for @mentorDashboardNote.
  ///
  /// In en, this message translates to:
  /// **'Alerts only come from the parts a student shares. A student may stop sharing at any time.'**
  String get mentorDashboardNote;

  /// No description provided for @mentorGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get mentorGroups;

  /// No description provided for @mentorGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Your own groups, such as a class or a halaqa. Students do not see them.'**
  String get mentorGroupsHint;

  /// No description provided for @mentorGroupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No groups yet.'**
  String get mentorGroupsEmpty;

  /// No description provided for @mentorManageGroups.
  ///
  /// In en, this message translates to:
  /// **'Edit groups'**
  String get mentorManageGroups;

  /// No description provided for @mentorNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get mentorNewGroup;

  /// No description provided for @mentorRenameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get mentorRenameGroup;

  /// No description provided for @mentorGroupNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Class 9, Hifz batch'**
  String get mentorGroupNameHint;

  /// No description provided for @mentorPutInGroup.
  ///
  /// In en, this message translates to:
  /// **'Put in a group'**
  String get mentorPutInGroup;

  /// No description provided for @mentorNoGroup.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get mentorNoGroup;

  /// No description provided for @mentorAllStudents.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mentorAllStudents;

  /// No description provided for @mentorSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort:'**
  String get mentorSortBy;

  /// No description provided for @mentorSortAlerts.
  ///
  /// In en, this message translates to:
  /// **'Attention first'**
  String get mentorSortAlerts;

  /// No description provided for @mentorSortRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get mentorSortRoutine;

  /// No description provided for @mentorSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get mentorSortName;

  /// No description provided for @mentorAlertNoSummary.
  ///
  /// In en, this message translates to:
  /// **'No summary for {days} days'**
  String mentorAlertNoSummary(String days);

  /// No description provided for @mentorAlertLowRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine under 50% for {days} days'**
  String mentorAlertLowRoutine(String days);

  /// No description provided for @mentorAlertNoStudy.
  ///
  /// In en, this message translates to:
  /// **'No study time for {days} days'**
  String mentorAlertNoStudy(String days);

  /// No description provided for @mentorAlertLockOff.
  ///
  /// In en, this message translates to:
  /// **'A lock was turned off'**
  String get mentorAlertLockOff;

  /// No description provided for @mentorAlertNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Locks are on, but their permission is missing'**
  String get mentorAlertNoPermission;

  /// No description provided for @mentorAlertManyUnlocks.
  ///
  /// In en, this message translates to:
  /// **'Opened anyway {count} times'**
  String mentorAlertManyUnlocks(String count);

  /// No description provided for @mentorAlertHighWaste.
  ///
  /// In en, this message translates to:
  /// **'Time-wasting {time}'**
  String mentorAlertHighWaste(String time);

  /// No description provided for @mentorSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send something'**
  String get mentorSendTitle;

  /// No description provided for @mentorKindTask.
  ///
  /// In en, this message translates to:
  /// **'A task'**
  String get mentorKindTask;

  /// No description provided for @mentorKindTarget.
  ///
  /// In en, this message translates to:
  /// **'Daily time'**
  String get mentorKindTarget;

  /// No description provided for @mentorKindBlock.
  ///
  /// In en, this message translates to:
  /// **'Routine time'**
  String get mentorKindBlock;

  /// No description provided for @mentorAssignTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get mentorAssignTitle;

  /// No description provided for @mentorAssignNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get mentorAssignNote;

  /// No description provided for @mentorAssignNoDue.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get mentorAssignNoDue;

  /// No description provided for @mentorTargetPerDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get mentorTargetPerDay;

  /// No description provided for @mentorAssignHint.
  ///
  /// In en, this message translates to:
  /// **'It joins the student\'s plan only when they accept it.'**
  String get mentorAssignHint;

  /// No description provided for @mentorSendButton.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get mentorSendButton;

  /// No description provided for @mentorAssignIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in what it needs first'**
  String get mentorAssignIncomplete;

  /// No description provided for @mentorAssignSentToast.
  ///
  /// In en, this message translates to:
  /// **'Sent. It waits for the student.'**
  String get mentorAssignSentToast;

  /// No description provided for @mentorEveryDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get mentorEveryDay;

  /// No description provided for @mentorTaskLine.
  ///
  /// In en, this message translates to:
  /// **'Task: {title}'**
  String mentorTaskLine(String title);

  /// No description provided for @mentorTaskDueLine.
  ///
  /// In en, this message translates to:
  /// **'Task: {title} · by {date}'**
  String mentorTaskDueLine(String title, String date);

  /// No description provided for @mentorTargetLine.
  ///
  /// In en, this message translates to:
  /// **'{category} {time} a day'**
  String mentorTargetLine(String category, String time);

  /// No description provided for @mentorBlockLine.
  ///
  /// In en, this message translates to:
  /// **'Routine: {title}, {start}–{end}, {days}'**
  String mentorBlockLine(String title, String start, String end, String days);

  /// No description provided for @mentorAssignSent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get mentorAssignSent;

  /// No description provided for @mentorAssignAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get mentorAssignAccepted;

  /// No description provided for @mentorAssignDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get mentorAssignDeclined;

  /// No description provided for @mentorAssignDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mentorAssignDone;

  /// No description provided for @mentorAssignCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get mentorAssignCancelled;

  /// No description provided for @mentorAssignAddedToPlan.
  ///
  /// In en, this message translates to:
  /// **'Added to your plan'**
  String get mentorAssignAddedToPlan;

  /// No description provided for @mentorMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mentorMarkDone;

  /// No description provided for @mentorAssignCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mentorAssignCancel;

  /// No description provided for @mentorComments.
  ///
  /// In en, this message translates to:
  /// **'Comments'**
  String get mentorComments;

  /// No description provided for @mentorNoComments.
  ///
  /// In en, this message translates to:
  /// **'No comments yet.'**
  String get mentorNoComments;

  /// No description provided for @mentorCommentHint.
  ///
  /// In en, this message translates to:
  /// **'A short comment'**
  String get mentorCommentHint;

  /// No description provided for @hardLevel.
  ///
  /// In en, this message translates to:
  /// **'Hard (mentor\'s code)'**
  String get hardLevel;

  /// No description provided for @hardRule.
  ///
  /// In en, this message translates to:
  /// **'Only your mentor\'s 6-digit code opens an app, for 10 minutes. The code works without internet.'**
  String get hardRule;

  /// No description provided for @hardNeedsMentor.
  ///
  /// In en, this message translates to:
  /// **'Hard needs a mentor: add one on the Mentor page.'**
  String get hardNeedsMentor;

  /// No description provided for @hardInactive.
  ///
  /// In en, this message translates to:
  /// **'No mentor\'s code on this phone yet, so it works as medium for now.'**
  String get hardInactive;

  /// No description provided for @hardLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave hard mode?'**
  String get hardLeaveTitle;

  /// No description provided for @hardLeaveWait.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to think. You can confirm in {time}. Your mentor will see that hard mode was turned off.'**
  String hardLeaveWait(String time);

  /// No description provided for @hardLeaveReady.
  ///
  /// In en, this message translates to:
  /// **'You can confirm now. Your mentor will see that hard mode was turned off.'**
  String get hardLeaveReady;

  /// No description provided for @hardLeaveKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get hardLeaveKeep;

  /// No description provided for @hardLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get hardLeaveConfirm;

  /// No description provided for @hardCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock code'**
  String get hardCodeTitle;

  /// No description provided for @hardCodeShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get hardCodeShow;

  /// No description provided for @hardCodeChangesIn.
  ///
  /// In en, this message translates to:
  /// **'Changes in {time}'**
  String hardCodeChangesIn(String time);

  /// No description provided for @hardCodeHint.
  ///
  /// In en, this message translates to:
  /// **'If the student\'s locks are in hard mode, this code opens an app for 10 minutes. Tell it only when it is needed.'**
  String get hardCodeHint;

  /// No description provided for @hardEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your mentor'**
  String get hardEnterCode;

  /// No description provided for @hardWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code does not match'**
  String get hardWrongCode;

  /// No description provided for @hardNoCode.
  ///
  /// In en, this message translates to:
  /// **'Your mentor\'s code is not on this phone yet. Open the app once with internet.'**
  String get hardNoCode;

  /// No description provided for @mentorAlertHardOff.
  ///
  /// In en, this message translates to:
  /// **'Hard mode was turned off'**
  String get mentorAlertHardOff;

  /// No description provided for @reminderIosStrongNote.
  ///
  /// In en, this message translates to:
  /// **'On iPhone this reminder comes as a notification with a long alarm sound; it makes no sound while the phone is on silent. The full-screen alarm, missions and snooze work on Android only for now.'**
  String get reminderIosStrongNote;

  /// No description provided for @reminderIosFullScreenNote.
  ///
  /// In en, this message translates to:
  /// **'On iPhone this reminder comes as a normal notification. Showing it full screen on the lock screen works on Android only for now.'**
  String get reminderIosFullScreenNote;

  /// No description provided for @dhikrIntervalIosNote.
  ///
  /// In en, this message translates to:
  /// **'On iPhone these come as notifications, at most 14 a day: a shorter interval is spread out to fit. \"Recited\" is a button on the notification; the count is added when the app is next opened.'**
  String get dhikrIntervalIosNote;

  /// No description provided for @jamaahTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Jamaat times'**
  String get jamaahTimesTitle;

  /// No description provided for @jamaahTimesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your mosque\'s jamaat times and jamaat reminders'**
  String get jamaahTimesSubtitle;

  /// No description provided for @jamaahTimesIntro.
  ///
  /// In en, this message translates to:
  /// **'Set when each prayer\'s jamaat is held at your mosque. Then:'**
  String get jamaahTimesIntro;

  /// No description provided for @jamaahTimesUseReminder.
  ///
  /// In en, this message translates to:
  /// **'the prayer\'s main reminder rings a few minutes before the jamaat'**
  String get jamaahTimesUseReminder;

  /// No description provided for @jamaahTimesUseLock.
  ///
  /// In en, this message translates to:
  /// **'the salah lock can follow the jamaat time'**
  String get jamaahTimesUseLock;

  /// No description provided for @jamaahTimesUseText.
  ///
  /// In en, this message translates to:
  /// **'any reminder can be set before or after the jamaat'**
  String get jamaahTimesUseText;

  /// No description provided for @jamaahTimesHowTo.
  ///
  /// In en, this message translates to:
  /// **'Tap a prayer and set its regular time. If the jamaat is at another time on some day, set a time for today only.'**
  String get jamaahTimesHowTo;

  /// No description provided for @jamaahTimesSetButton.
  ///
  /// In en, this message translates to:
  /// **'Set jamaat times'**
  String get jamaahTimesSetButton;

  /// No description provided for @jamaahClearTime.
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get jamaahClearTime;

  /// No description provided for @jamaahCoreLeadLabel.
  ///
  /// In en, this message translates to:
  /// **'Main reminder, minutes before the jamaat'**
  String get jamaahCoreLeadLabel;

  /// No description provided for @jamaahCoreHint.
  ///
  /// In en, this message translates to:
  /// **'With a jamaat time, this prayer\'s main reminder rings before the jamaat instead of at its own time. Clear the time and it goes back.'**
  String get jamaahCoreHint;

  /// No description provided for @jamaahCoreHintNoTime.
  ///
  /// In en, this message translates to:
  /// **'Set a jamaat time and this prayer\'s main reminder will ring before the jamaat.'**
  String get jamaahCoreHintNoTime;

  /// No description provided for @jamaahJumuahFollowsDhuhr.
  ///
  /// In en, this message translates to:
  /// **'On Fridays, Dhuhr\'s main reminder rings before the Jumu\'ah jamaat.'**
  String get jamaahJumuahFollowsDhuhr;

  /// No description provided for @dhikrSunDone.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} dhikr complete'**
  String dhikrSunDone(String done, String total);

  /// No description provided for @dhikrSunAll.
  ///
  /// In en, this message translates to:
  /// **'All dhikr'**
  String get dhikrSunAll;

  /// No description provided for @readingSunDone.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} readings complete'**
  String readingSunDone(String done, String total);

  /// No description provided for @readingSunAll.
  ///
  /// In en, this message translates to:
  /// **'All reading'**
  String get readingSunAll;

  /// No description provided for @timeSunDotSemantics.
  ///
  /// In en, this message translates to:
  /// **'{prayer}: {done} of {total} complete'**
  String timeSunDotSemantics(String prayer, String done, String total);

  /// No description provided for @timeAnytimeMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more for any time'**
  String timeAnytimeMore(String count);

  /// No description provided for @timeAnytimeMoreAction.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get timeAnytimeMoreAction;

  /// No description provided for @timeGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing set for this time yet'**
  String get timeGroupEmpty;

  /// No description provided for @timeGroupEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Use \"Add to routine\" on an item to put it here.'**
  String get timeGroupEmptyBody;

  /// No description provided for @timeOwnCount.
  ///
  /// In en, this message translates to:
  /// **'This time: {done}/{target}'**
  String timeOwnCount(String done, String target);

  /// No description provided for @arabicEnlargeHint.
  ///
  /// In en, this message translates to:
  /// **'Show it big'**
  String get arabicEnlargeHint;

  /// No description provided for @arabicSmaller.
  ///
  /// In en, this message translates to:
  /// **'Smaller Arabic'**
  String get arabicSmaller;

  /// No description provided for @arabicBigger.
  ///
  /// In en, this message translates to:
  /// **'Bigger Arabic'**
  String get arabicBigger;

  /// No description provided for @routineOrderNotSaved.
  ///
  /// In en, this message translates to:
  /// **'The new order was not saved. Please try again.'**
  String get routineOrderNotSaved;

  /// No description provided for @readingAppTextSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'App text size'**
  String get readingAppTextSizeTitle;

  /// No description provided for @readingAppTextSizeHint.
  ///
  /// In en, this message translates to:
  /// **'Makes text across the app smaller or bigger. Works together with your phone\'s own text size.'**
  String get readingAppTextSizeHint;

  /// No description provided for @textSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSizeSmall;

  /// No description provided for @textSizeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get textSizeNormal;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get textSizeExtraLarge;

  /// No description provided for @readingPreviewSample.
  ///
  /// In en, this message translates to:
  /// **'Today\'s amal · 3 left after Fajr'**
  String get readingPreviewSample;

  /// No description provided for @arabicScriptTitle.
  ///
  /// In en, this message translates to:
  /// **'Script'**
  String get arabicScriptTitle;

  /// No description provided for @arabicScriptIndoPakDesi.
  ///
  /// In en, this message translates to:
  /// **'IndoPak (South Asian)'**
  String get arabicScriptIndoPakDesi;

  /// No description provided for @arabicScriptUthmaniMadina.
  ///
  /// In en, this message translates to:
  /// **'Uthmani (Madinah)'**
  String get arabicScriptUthmaniMadina;

  /// No description provided for @arabicScriptHint.
  ///
  /// In en, this message translates to:
  /// **'With IndoPak, Quran verses use the script of the South Asian (Hafezi) mushaf where that text is available.'**
  String get arabicScriptHint;

  /// No description provided for @arabicFontTitle.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get arabicFontTitle;

  /// No description provided for @arabicSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Arabic size'**
  String get arabicSizeTitle;

  /// No description provided for @arabicBoldTitle.
  ///
  /// In en, this message translates to:
  /// **'Bold text'**
  String get arabicBoldTitle;

  /// No description provided for @fontNoorehuda.
  ///
  /// In en, this message translates to:
  /// **'Noorehuda'**
  String get fontNoorehuda;

  /// No description provided for @fontNoorehudaHint.
  ///
  /// In en, this message translates to:
  /// **'South Asian style, familiar'**
  String get fontNoorehudaHint;

  /// No description provided for @fontHafs.
  ///
  /// In en, this message translates to:
  /// **'Mushaf (Hafs)'**
  String get fontHafs;

  /// No description provided for @fontHafsHint.
  ///
  /// In en, this message translates to:
  /// **'Like the Madinah print'**
  String get fontHafsHint;

  /// No description provided for @fontScheherazade.
  ///
  /// In en, this message translates to:
  /// **'Scheherazade'**
  String get fontScheherazade;

  /// No description provided for @fontScheherazadeHint.
  ///
  /// In en, this message translates to:
  /// **'Clear, large letters'**
  String get fontScheherazadeHint;

  /// No description provided for @fontNotoNaskh.
  ///
  /// In en, this message translates to:
  /// **'Noto Naskh'**
  String get fontNotoNaskh;

  /// No description provided for @fontNotoNaskhHint.
  ///
  /// In en, this message translates to:
  /// **'Like an ordinary book, easy'**
  String get fontNotoNaskhHint;

  /// No description provided for @fontAmiriQuran.
  ///
  /// In en, this message translates to:
  /// **'Amiri Quran'**
  String get fontAmiriQuran;

  /// No description provided for @fontAmiriQuranHint.
  ///
  /// In en, this message translates to:
  /// **'Calligraphic'**
  String get fontAmiriQuranHint;

  /// No description provided for @fontAmiriColored.
  ///
  /// In en, this message translates to:
  /// **'Amiri (coloured marks)'**
  String get fontAmiriColored;

  /// No description provided for @fontAmiriColoredHint.
  ///
  /// In en, this message translates to:
  /// **'Vowel and madd marks in colour, good for learning'**
  String get fontAmiriColoredHint;

  /// No description provided for @fontIndoPakMushaf.
  ///
  /// In en, this message translates to:
  /// **'IndoPak mushaf'**
  String get fontIndoPakMushaf;

  /// No description provided for @lineSpacingTitle.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get lineSpacingTitle;

  /// No description provided for @lineSpacingCompact.
  ///
  /// In en, this message translates to:
  /// **'Tight'**
  String get lineSpacingCompact;

  /// No description provided for @lineSpacingNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get lineSpacingNormal;

  /// No description provided for @lineSpacingWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get lineSpacingWide;

  /// No description provided for @banglaReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Meaning and pronunciation'**
  String get banglaReadingTitle;

  /// No description provided for @banglaReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Text size of a dua\'s meaning and pronunciation.'**
  String get banglaReadingHint;

  /// No description provided for @banglaSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get banglaSizeTitle;

  /// No description provided for @banglaReadingSample.
  ///
  /// In en, this message translates to:
  /// **'There is no god but Allah, alone, without partner.'**
  String get banglaReadingSample;

  /// No description provided for @easyReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Easy reading mode'**
  String get easyReadingTitle;

  /// No description provided for @easyReadingHint.
  ///
  /// In en, this message translates to:
  /// **'One tap makes Arabic and its meaning big, bold and widely spaced. Turn it off and your own settings come back.'**
  String get easyReadingHint;

  /// No description provided for @easyReadingOnSnack.
  ///
  /// In en, this message translates to:
  /// **'Easy reading mode on'**
  String get easyReadingOnSnack;

  /// No description provided for @easyReadingOffSnack.
  ///
  /// In en, this message translates to:
  /// **'Easy reading mode off'**
  String get easyReadingOffSnack;

  /// No description provided for @textReadingSummary.
  ///
  /// In en, this message translates to:
  /// **'Text: {size} · Arabic: {font}'**
  String textReadingSummary(String size, String font);

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings (e.g. Arabic, alarm)'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No setting matches'**
  String get settingsSearchEmpty;

  /// No description provided for @settingsSearchResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get settingsSearchResults;

  /// No description provided for @settingsSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get settingsSearchClear;

  /// No description provided for @settingsGroupDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settingsGroupDisplay;

  /// No description provided for @settingsGroupPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get settingsGroupPrayer;

  /// No description provided for @settingsGroupReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders & alarms'**
  String get settingsGroupReminders;

  /// No description provided for @settingsGroupFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus & protection'**
  String get settingsGroupFocus;

  /// No description provided for @settingsGroupHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsGroupHelp;

  /// No description provided for @settingsGroupAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsGroupAccount;

  /// No description provided for @settingsAccountSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Sign in to turn on cloud backup and sync'**
  String get settingsAccountSignedOut;

  /// No description provided for @settingsSyncOk.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get settingsSyncOk;

  /// No description provided for @settingsSyncProblem.
  ///
  /// In en, this message translates to:
  /// **'Sync problem'**
  String get settingsSyncProblem;

  /// No description provided for @settingsAppearanceSummary.
  ///
  /// In en, this message translates to:
  /// **'{theme} · {language}'**
  String settingsAppearanceSummary(String theme, String language);

  /// No description provided for @settingsWidgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home screen widgets'**
  String get settingsWidgetsTitle;

  /// No description provided for @settingsWidgetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer, amal and dhikr widgets'**
  String get settingsWidgetsSubtitle;

  /// No description provided for @settingsJamaahSummary.
  ///
  /// In en, this message translates to:
  /// **'Set for {count} prayers'**
  String settingsJamaahSummary(String count);

  /// No description provided for @settingsReliabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep reminders from being blocked'**
  String get settingsReliabilityTitle;

  /// No description provided for @settingsReliabilitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms, notifications, battery and auto-start'**
  String get settingsReliabilitySubtitle;

  /// No description provided for @settingsReliabilityBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} to fix'**
  String settingsReliabilityBadge(String count);

  /// No description provided for @settingsLocksTitle.
  ///
  /// In en, this message translates to:
  /// **'Locks & daily limits'**
  String get settingsLocksTitle;

  /// No description provided for @settingsLocksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Salah, focus and sleep locks, daily limits'**
  String get settingsLocksSubtitle;

  /// No description provided for @settingsLocksOnCount.
  ///
  /// In en, this message translates to:
  /// **'{count} on'**
  String settingsLocksOnCount(String count);

  /// No description provided for @lockStatusOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get lockStatusOn;

  /// No description provided for @lockStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get lockStatusOff;

  /// No description provided for @settingsLocksPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions needed'**
  String get settingsLocksPermissionsTitle;

  /// No description provided for @settingsLocksPermissionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What the locks need to show and to see app use'**
  String get settingsLocksPermissionsSubtitle;

  /// No description provided for @settingsFaqTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get settingsFaqTitle;

  /// No description provided for @settingsFaqSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Answers to common questions'**
  String get settingsFaqSubtitle;

  /// No description provided for @settingsContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact & feedback'**
  String get settingsContactTitle;

  /// No description provided for @settingsContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report a problem, send a suggestion'**
  String get settingsContactSubtitle;

  /// No description provided for @settingsSupportAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Support the app'**
  String get settingsSupportAppTitle;

  /// No description provided for @settingsSupportAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share it and leave a rating'**
  String get settingsSupportAppSubtitle;

  /// No description provided for @settingsAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About & policies'**
  String get settingsAboutTitle;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version, developer, privacy and licences'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your data leaves this phone. What is synced stays in the cloud and comes back when you sign in again.'**
  String get signOutConfirmBody;

  /// No description provided for @settingsWidgetsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} added'**
  String settingsWidgetsCount(String count);

  /// No description provided for @settingsDuroodEvery.
  ///
  /// In en, this message translates to:
  /// **'Durood: every {minutes} min'**
  String settingsDuroodEvery(String minutes);

  /// No description provided for @settingsFullScreenOn.
  ///
  /// In en, this message translates to:
  /// **'full screen on'**
  String get settingsFullScreenOn;

  /// No description provided for @lockOnNamed.
  ///
  /// In en, this message translates to:
  /// **'{name} on'**
  String lockOnNamed(String name);

  /// No description provided for @settingsDailyLimitCount.
  ///
  /// In en, this message translates to:
  /// **'Daily limit: {count}'**
  String settingsDailyLimitCount(String count);

  /// No description provided for @dailyLimitAppsCount.
  ///
  /// In en, this message translates to:
  /// **'On {count} apps'**
  String dailyLimitAppsCount(String count);

  /// No description provided for @settingsHelpContactTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQ & contact'**
  String get settingsHelpContactTitle;

  /// No description provided for @settingsHelpContactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report a problem, send a suggestion'**
  String get settingsHelpContactSubtitle;

  /// No description provided for @settingsProfileAndSync.
  ///
  /// In en, this message translates to:
  /// **'Profile & sync'**
  String get settingsProfileAndSync;

  /// No description provided for @settingsVersionLine.
  ///
  /// In en, this message translates to:
  /// **'Amal Tracker · {version}'**
  String settingsVersionLine(String version);

  /// No description provided for @madhabShortStandard.
  ///
  /// In en, this message translates to:
  /// **'Shafi'**
  String get madhabShortStandard;

  /// No description provided for @textSizeFollowPhone.
  ///
  /// In en, this message translates to:
  /// **'Follow the phone\'s setting'**
  String get textSizeFollowPhone;

  /// No description provided for @textSizeFollowPhoneShort.
  ///
  /// In en, this message translates to:
  /// **'Like the phone'**
  String get textSizeFollowPhoneShort;

  /// No description provided for @readingPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'This is how the whole app will look'**
  String get readingPreviewNote;

  /// No description provided for @showTransliterationTitle.
  ///
  /// In en, this message translates to:
  /// **'Show pronunciation'**
  String get showTransliterationTitle;

  /// No description provided for @arabicScriptIndoPakShort.
  ///
  /// In en, this message translates to:
  /// **'IndoPak'**
  String get arabicScriptIndoPakShort;

  /// No description provided for @arabicScriptUthmaniShort.
  ///
  /// In en, this message translates to:
  /// **'Uthmani'**
  String get arabicScriptUthmaniShort;

  /// No description provided for @sleepUntilFajr.
  ///
  /// In en, this message translates to:
  /// **'until Fajr'**
  String get sleepUntilFajr;

  /// No description provided for @locksHubHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a switch to turn it on or off, tap a name for its page.'**
  String get locksHubHint;

  /// No description provided for @permissionGiven.
  ///
  /// In en, this message translates to:
  /// **'Given'**
  String get permissionGiven;

  /// No description provided for @permissionGive.
  ///
  /// In en, this message translates to:
  /// **'Give'**
  String get permissionGive;

  /// No description provided for @usageAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage access'**
  String get usageAccessTitle;

  /// No description provided for @usageAccessNeeded.
  ///
  /// In en, this message translates to:
  /// **'Needed to know which app runs how long'**
  String get usageAccessNeeded;

  /// No description provided for @overlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Display over other apps'**
  String get overlayTitle;

  /// No description provided for @overlayNeeded.
  ///
  /// In en, this message translates to:
  /// **'Needed to show the lock'**
  String get overlayNeeded;

  /// No description provided for @settingsPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get settingsPickTitle;

  /// No description provided for @indopakFontShort.
  ///
  /// In en, this message translates to:
  /// **'IndoPak font'**
  String get indopakFontShort;

  /// No description provided for @indopakFontDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'IndoPak script font'**
  String get indopakFontDialogTitle;

  /// No description provided for @indopakFontDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Some marks of the IndoPak script show correctly only in the IndoPak font, so this ayah keeps that font. Your chosen font ({font}) is used for the other duas.\n\nTo read this ayah in another font, choose the Uthmani script.'**
  String indopakFontDialogBody(String font);

  /// No description provided for @indopakFontShowUthmani.
  ///
  /// In en, this message translates to:
  /// **'Show in Uthmani'**
  String get indopakFontShowUthmani;

  /// No description provided for @indopakFontOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get indopakFontOk;

  /// No description provided for @indopakFontSettingsNote.
  ///
  /// In en, this message translates to:
  /// **'With the IndoPak script, Quran ayahs always use the IndoPak font, because its marks don\'t exist in other fonts. The font you pick is used for the other duas and Arabic text.'**
  String get indopakFontSettingsNote;

  /// No description provided for @routineChipNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get routineChipNow;

  /// No description provided for @routineChipLastNight.
  ///
  /// In en, this message translates to:
  /// **'last night'**
  String get routineChipLastNight;

  /// No description provided for @routineChipWholeDay.
  ///
  /// In en, this message translates to:
  /// **'Whole day'**
  String get routineChipWholeDay;

  /// No description provided for @routineChipWholeDayDetail.
  ///
  /// In en, this message translates to:
  /// **'all times'**
  String get routineChipWholeDayDetail;

  /// No description provided for @routineFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get routineFilterAll;

  /// No description provided for @routineTimeAllDone.
  ///
  /// In en, this message translates to:
  /// **'MashaAllah, everything here is done'**
  String get routineTimeAllDone;

  /// No description provided for @routineDoneFolded.
  ///
  /// In en, this message translates to:
  /// **'{count} done · show'**
  String routineDoneFolded(String count);

  /// No description provided for @routineHideDone.
  ///
  /// In en, this message translates to:
  /// **'Hide the done ones'**
  String get routineHideDone;

  /// No description provided for @routineReadAllDuas.
  ///
  /// In en, this message translates to:
  /// **'Read all the duas'**
  String get routineReadAllDuas;

  /// No description provided for @routineReadRestDuas.
  ///
  /// In en, this message translates to:
  /// **'Read the {count} left'**
  String routineReadRestDuas(String count);

  /// No description provided for @routineReadDuasAgain.
  ///
  /// In en, this message translates to:
  /// **'Read the duas again'**
  String get routineReadDuasAgain;

  /// No description provided for @routineReadDuasShort.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get routineReadDuasShort;

  /// No description provided for @duaReaderTitle.
  ///
  /// In en, this message translates to:
  /// **'{time} · duas'**
  String duaReaderTitle(String time);

  /// No description provided for @duaReaderMissing.
  ///
  /// In en, this message translates to:
  /// **'This dua was not found.'**
  String get duaReaderMissing;

  /// No description provided for @duaReaderReadNext.
  ///
  /// In en, this message translates to:
  /// **'Read, next'**
  String get duaReaderReadNext;

  /// No description provided for @duaReaderRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get duaReaderRead;

  /// No description provided for @duaReaderNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get duaReaderNext;

  /// No description provided for @duaReaderFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get duaReaderFinish;

  /// No description provided for @duaReaderMarkedRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get duaReaderMarkedRead;

  /// No description provided for @duaReaderUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get duaReaderUndo;

  /// No description provided for @duaReaderUpNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String duaReaderUpNext(String title);

  /// No description provided for @duaReaderPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous dua'**
  String get duaReaderPrevious;

  /// No description provided for @duaReaderNextTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next dua'**
  String get duaReaderNextTooltip;

  /// No description provided for @duaReaderAllReadTitle.
  ///
  /// In en, this message translates to:
  /// **'MashaAllah!'**
  String get duaReaderAllReadTitle;

  /// No description provided for @duaReaderSomeLeft.
  ///
  /// In en, this message translates to:
  /// **'Some are left'**
  String get duaReaderSomeLeft;

  /// No description provided for @duaReaderReadCount.
  ///
  /// In en, this message translates to:
  /// **'{read} of {total} duas read today'**
  String duaReaderReadCount(String read, String total);

  /// No description provided for @duaReaderReadRest.
  ///
  /// In en, this message translates to:
  /// **'Read the ones left'**
  String get duaReaderReadRest;

  /// No description provided for @duaReaderBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the routine'**
  String get duaReaderBack;

  /// No description provided for @routineStartDhikr.
  ///
  /// In en, this message translates to:
  /// **'Start the dhikr'**
  String get routineStartDhikr;

  /// No description provided for @routineDhikrRest.
  ///
  /// In en, this message translates to:
  /// **'Continue: {count} left'**
  String routineDhikrRest(String count);

  /// No description provided for @routineDhikrAgain.
  ///
  /// In en, this message translates to:
  /// **'Do the dhikr again'**
  String get routineDhikrAgain;

  /// No description provided for @routineDhikrShort.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get routineDhikrShort;

  /// No description provided for @dhikrSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'{time} · dhikr'**
  String dhikrSessionTitle(String time);

  /// No description provided for @dhikrSessionAutoNext.
  ///
  /// In en, this message translates to:
  /// **'At the target it moves on by itself'**
  String get dhikrSessionAutoNext;

  /// No description provided for @dhikrSessionPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous dhikr'**
  String get dhikrSessionPrevious;

  /// No description provided for @dhikrSessionNext.
  ///
  /// In en, this message translates to:
  /// **'Next dhikr'**
  String get dhikrSessionNext;

  /// No description provided for @dhikrSessionSomeLeft.
  ///
  /// In en, this message translates to:
  /// **'Some are left'**
  String get dhikrSessionSomeLeft;

  /// No description provided for @dhikrSessionDoneCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} dhikr finished today'**
  String dhikrSessionDoneCount(String done, String total);

  /// No description provided for @dhikrSessionRest.
  ///
  /// In en, this message translates to:
  /// **'Finish the ones left'**
  String get dhikrSessionRest;

  /// No description provided for @widgetsPageStatusCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not check widget status. Use manual setup instead.'**
  String get widgetsPageStatusCheckFailed;

  /// No description provided for @widgetsPageRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Widget data and status have been refreshed.'**
  String get widgetsPageRefreshed;

  /// No description provided for @widgetsPageRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh widgets. Please try again.'**
  String get widgetsPageRefreshFailed;

  /// No description provided for @widgetsPagePinGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget Pinning Guide'**
  String get widgetsPagePinGuideTitle;

  /// No description provided for @widgetsPageNoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Don’t see a confirmation dialog?'**
  String get widgetsPageNoDialogTitle;

  /// No description provided for @widgetsPageNoDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Due to OEM launcher restrictions on Xiaomi, POCO, Vivo, Realme, or Samsung devices, the direct dialog may be blocked.'**
  String get widgetsPageNoDialogBody;

  /// No description provided for @widgetsPageGrantPopup.
  ///
  /// In en, this message translates to:
  /// **'Grant Pop-up Permission in App Settings'**
  String get widgetsPageGrantPopup;

  /// No description provided for @widgetsPageOrManual.
  ///
  /// In en, this message translates to:
  /// **'OR Add Manually (Easiest)'**
  String get widgetsPageOrManual;

  /// No description provided for @widgetsPageGuideStep1.
  ///
  /// In en, this message translates to:
  /// **'Long-press an empty space on your phone home screen.'**
  String get widgetsPageGuideStep1;

  /// No description provided for @widgetsPageGuideStep2.
  ///
  /// In en, this message translates to:
  /// **'Tap Widgets and find \"Islamic Amal Tracker\".'**
  String get widgetsPageGuideStep2;

  /// No description provided for @widgetsPageGuideStep3.
  ///
  /// In en, this message translates to:
  /// **'Drag {title} onto your home screen.'**
  String widgetsPageGuideStep3(String title);

  /// No description provided for @widgetsPageGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get widgetsPageGotIt;

  /// No description provided for @widgetsPageDirectAddUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Direct add is not supported by this launcher. Use the manual setup below.'**
  String get widgetsPageDirectAddUnsupported;

  /// No description provided for @widgetsPagePinRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the widget add request. Use manual setup instead.'**
  String get widgetsPagePinRequestFailed;

  /// No description provided for @widgetsPageAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add the widget. Please try again.'**
  String get widgetsPageAddFailed;

  /// No description provided for @widgetsPagePrayerDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows the current and next prayer times.'**
  String get widgetsPagePrayerDescription;

  /// No description provided for @widgetsPageAmalDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows today’s pending Amal and supports quick completion.'**
  String get widgetsPageAmalDescription;

  /// No description provided for @widgetsPageDhikrDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows Dhikr progress and supports counting from the home screen.'**
  String get widgetsPageDhikrDescription;

  /// No description provided for @widgetsPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add Prayer, Amal and Dhikr widgets directly to the Home Screen'**
  String get widgetsPageSubtitle;

  /// No description provided for @widgetsPageCheckingSupport.
  ///
  /// In en, this message translates to:
  /// **'Checking direct add support'**
  String get widgetsPageCheckingSupport;

  /// No description provided for @widgetsPageOneTap.
  ///
  /// In en, this message translates to:
  /// **'Add widgets in one tap'**
  String get widgetsPageOneTap;

  /// No description provided for @widgetsPageManualNeeded.
  ///
  /// In en, this message translates to:
  /// **'Manual setup required'**
  String get widgetsPageManualNeeded;

  /// No description provided for @widgetsPageCheckingDescription.
  ///
  /// In en, this message translates to:
  /// **'Checking launcher support and current widget status.'**
  String get widgetsPageCheckingDescription;

  /// No description provided for @widgetsPageOneTapDescription.
  ///
  /// In en, this message translates to:
  /// **'Tap an Add button to open Android’s confirmation dialog, then confirm Add.'**
  String get widgetsPageOneTapDescription;

  /// No description provided for @widgetsPageManualDescription.
  ///
  /// In en, this message translates to:
  /// **'This phone launcher does not support direct widget pinning. Use the manual setup below.'**
  String get widgetsPageManualDescription;

  /// No description provided for @widgetsPageAvailableDescription.
  ///
  /// In en, this message translates to:
  /// **'Check the added status or add the required widget directly.'**
  String get widgetsPageAvailableDescription;

  /// No description provided for @widgetsPageBrandSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'{brand} Special Widget Permission Setup'**
  String widgetsPageBrandSetupTitle(String brand);

  /// No description provided for @widgetsPageBrandSetupDescription.
  ///
  /// In en, this message translates to:
  /// **'Required device settings for background popups and direct widget addition on your {brand} phone.'**
  String widgetsPageBrandSetupDescription(String brand);

  /// No description provided for @widgetsPageManualSetupDescription.
  ///
  /// In en, this message translates to:
  /// **'Use this method if direct add does not work or the launcher does not support it.'**
  String get widgetsPageManualSetupDescription;

  /// No description provided for @widgetsPageManualStep1.
  ///
  /// In en, this message translates to:
  /// **'Long-press an empty area of the phone home screen.'**
  String get widgetsPageManualStep1;

  /// No description provided for @widgetsPageManualStep2.
  ///
  /// In en, this message translates to:
  /// **'Open Widgets or Add widgets.'**
  String get widgetsPageManualStep2;

  /// No description provided for @widgetsPageManualStep3.
  ///
  /// In en, this message translates to:
  /// **'Choose Islamic Amal Tracker and drag the required widget.'**
  String get widgetsPageManualStep3;

  /// No description provided for @widgetsPageManualStep4.
  ///
  /// In en, this message translates to:
  /// **'Use the Refresh button below if the data appears outdated.'**
  String get widgetsPageManualStep4;

  /// No description provided for @widgetsPageRefreshButton.
  ///
  /// In en, this message translates to:
  /// **'Refresh Widget Data and Status'**
  String get widgetsPageRefreshButton;

  /// No description provided for @settingsCheckingStatus.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsCheckingStatus;

  /// No description provided for @widgetsPageAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get widgetsPageAdded;

  /// No description provided for @widgetsPageNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get widgetsPageNotAdded;

  /// No description provided for @widgetsPageUseManual.
  ///
  /// In en, this message translates to:
  /// **'Use Manual Setup'**
  String get widgetsPageUseManual;

  /// No description provided for @widgetsPageAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add Another'**
  String get widgetsPageAddAnother;

  /// No description provided for @widgetsPageAddToHome.
  ///
  /// In en, this message translates to:
  /// **'Add to Home Screen'**
  String get widgetsPageAddToHome;

  /// No description provided for @permissionsPageLocationOff.
  ///
  /// In en, this message translates to:
  /// **'Location off'**
  String get permissionsPageLocationOff;

  /// No description provided for @permissionsPageAllowFromSettings.
  ///
  /// In en, this message translates to:
  /// **'Allow from settings'**
  String get permissionsPageAllowFromSettings;

  /// No description provided for @permissionsPagePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Permission required'**
  String get permissionsPagePermissionNeeded;

  /// No description provided for @permissionsPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check alarm, notification, background and location access'**
  String get permissionsPageSubtitle;

  /// No description provided for @permissionsPageAlarmDescription.
  ///
  /// In en, this message translates to:
  /// **'Android settings required for reliable Strong Alarm and reminder delivery.'**
  String get permissionsPageAlarmDescription;

  /// No description provided for @permissionsPageBrandGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'{brand} Device Specific Guide'**
  String permissionsPageBrandGuideTitle(String brand);

  /// No description provided for @permissionsPageBrandGuideDescription.
  ///
  /// In en, this message translates to:
  /// **'Device-specific guide for background popups, auto-start and battery settings on {brand} phones.'**
  String permissionsPageBrandGuideDescription(String brand);

  /// No description provided for @permissionsPageLocationDescription.
  ///
  /// In en, this message translates to:
  /// **'Location service and permission are required for accurate prayer times.'**
  String get permissionsPageLocationDescription;

  /// No description provided for @permissionsPageTurnOnLocation.
  ///
  /// In en, this message translates to:
  /// **'Turn On Location'**
  String get permissionsPageTurnOnLocation;

  /// No description provided for @permissionsPageAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get permissionsPageAllow;

  /// No description provided for @permissionsPageSeparateTitle.
  ///
  /// In en, this message translates to:
  /// **'Feature settings remain separate'**
  String get permissionsPageSeparateTitle;

  /// No description provided for @permissionsPageSeparateDescription.
  ///
  /// In en, this message translates to:
  /// **'This page only shows phone permissions and reliability. Use the Reminders page to create or edit reminders.'**
  String get permissionsPageSeparateDescription;

  /// No description provided for @faqPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions (FAQ)'**
  String get faqPageSubtitle;

  /// No description provided for @contactOpenFailedCopied.
  ///
  /// In en, this message translates to:
  /// **'Could not open app directly. Copied to clipboard: {link}'**
  String contactOpenFailedCopied(String link);

  /// No description provided for @contactPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bug reports, feedback and direct contact'**
  String get contactPageSubtitle;

  /// No description provided for @contactReportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report an Issue'**
  String get contactReportIssue;

  /// No description provided for @contactReportIssueSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report issues via WhatsApp, Facebook or Email'**
  String get contactReportIssueSubtitle;

  /// No description provided for @contactSendFeedback.
  ///
  /// In en, this message translates to:
  /// **'Send Feedback'**
  String get contactSendFeedback;

  /// No description provided for @contactSendFeedbackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share ideas via FB Group, Page or Email'**
  String get contactSendFeedbackSubtitle;

  /// No description provided for @contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactUs;

  /// No description provided for @contactReportIssuePageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Report any issue or bug directly to us'**
  String get contactReportIssuePageSubtitle;

  /// No description provided for @contactReportIssueBody.
  ///
  /// In en, this message translates to:
  /// **'We value your feedback and strive to provide you with the best user experience. If you encounter any issue or bug while using our app, please report it in detail along with screenshots or videos. This will help us quickly identify and resolve the issue.\n\nThank you for helping us improve our app. Jazakallah Khair!'**
  String get contactReportIssueBody;

  /// No description provided for @webGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to use (full guide)'**
  String get webGuideTitle;

  /// No description provided for @webGuideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Step by step with pictures, on our website · PDF too'**
  String get webGuideSubtitle;

  /// No description provided for @homeWebGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'The full guide is on our website'**
  String get homeWebGuideTitle;

  /// No description provided for @homeWebGuideDesc.
  ///
  /// In en, this message translates to:
  /// **'Every page step by step with pictures, PDF too'**
  String get homeWebGuideDesc;

  /// No description provided for @homeWebGuideOpen.
  ///
  /// In en, this message translates to:
  /// **'Open guide'**
  String get homeWebGuideOpen;

  /// No description provided for @homeWebGuideLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get homeWebGuideLater;

  /// No description provided for @contactWhatsAppTitle.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsAppTitle;

  /// No description provided for @contactWhatsAppNumber.
  ///
  /// In en, this message translates to:
  /// **'+880 1730-814853'**
  String get contactWhatsAppNumber;

  /// No description provided for @contactFacebookPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Facebook page'**
  String get contactFacebookPageTitle;

  /// No description provided for @contactInstagramTitle.
  ///
  /// In en, this message translates to:
  /// **'Instagram'**
  String get contactInstagramTitle;

  /// No description provided for @contactFacebookGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Facebook group'**
  String get contactFacebookGroupTitle;

  /// No description provided for @contactEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactEmailTitle;

  /// No description provided for @aboutWebsiteTitle.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get aboutWebsiteTitle;

  /// No description provided for @aboutPrivacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy (full)'**
  String get aboutPrivacyPolicyTitle;

  /// No description provided for @aboutPrivacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the full policy on our website'**
  String get aboutPrivacyPolicySubtitle;

  /// No description provided for @contactWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Chat on WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactFacebookChat.
  ///
  /// In en, this message translates to:
  /// **'Chat With Us'**
  String get contactFacebookChat;

  /// No description provided for @contactEmail.
  ///
  /// In en, this message translates to:
  /// **'Write a Mail to Us'**
  String get contactEmail;

  /// No description provided for @contactIssueEmailPrompt.
  ///
  /// In en, this message translates to:
  /// **'Issue description:\n\nSteps to reproduce:\n\nExpected result:\n\nActual result:'**
  String get contactIssueEmailPrompt;

  /// No description provided for @contactSendFeedbackPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share your ideas and suggestions to improve the app'**
  String get contactSendFeedbackPageSubtitle;

  /// No description provided for @contactSendFeedbackBody.
  ///
  /// In en, this message translates to:
  /// **'Any constructive suggestions or new feature ideas will help us make the app even better. Please share your valuable thoughts with us.\n\nThank you for helping us improve our app. Jazakallah Khair!'**
  String get contactSendFeedbackBody;

  /// No description provided for @contactJoinFacebookGroup.
  ///
  /// In en, this message translates to:
  /// **'Join Facebook Group'**
  String get contactJoinFacebookGroup;

  /// No description provided for @contactMessageFacebookPage.
  ///
  /// In en, this message translates to:
  /// **'Message Facebook Page'**
  String get contactMessageFacebookPage;

  /// No description provided for @contactFeedbackEmailPrompt.
  ///
  /// In en, this message translates to:
  /// **'Your suggestion or feedback:\n'**
  String get contactFeedbackEmailPrompt;

  /// No description provided for @supportShareText.
  ///
  /// In en, this message translates to:
  /// **'Track Prayer, Daily Amal, Dhikr, Reading and Islamic routines with Islamic Amal Tracker.\n{url}'**
  String supportShareText(String url);

  /// No description provided for @supportLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Play Store link copied.'**
  String get supportLinkCopied;

  /// No description provided for @supportStoreOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Play Store.'**
  String get supportStoreOpenFailed;

  /// No description provided for @supportPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share the app and rate it on the Play Store'**
  String get supportPageSubtitle;

  /// No description provided for @supportMattersTitle.
  ///
  /// In en, this message translates to:
  /// **'Your support matters'**
  String get supportMattersTitle;

  /// No description provided for @supportMattersDescription.
  ///
  /// In en, this message translates to:
  /// **'Sharing the app and leaving an honest rating helps it reach more users.'**
  String get supportMattersDescription;

  /// No description provided for @supportShareSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share the app with family and friends'**
  String get supportShareSubtitle;

  /// No description provided for @supportRateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Leave an honest rating on the Play Store'**
  String get supportRateSubtitle;

  /// No description provided for @aboutPrivacyOverviewBody.
  ///
  /// In en, this message translates to:
  /// **'• Tracking data is stored on your device first.\n\n• When you sign in, supported data may sync with the cloud.\n\n• Partner Sharing sends only the designated summary data to your connected partner.\n\n• Sensitive Reflection content remains local-first unless a specific sync policy clearly states otherwise.'**
  String get aboutPrivacyOverviewBody;

  /// No description provided for @aboutDeveloperName.
  ///
  /// In en, this message translates to:
  /// **'Salek Bin Hossain'**
  String get aboutDeveloperName;

  /// No description provided for @aboutPrivacyInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local storage, cloud sync and Partner Sharing'**
  String get aboutPrivacyInfoSubtitle;

  /// No description provided for @aboutLicensesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View software packages and licenses used by the app'**
  String get aboutLicensesSubtitle;

  /// No description provided for @supportEmailCopied.
  ///
  /// In en, this message translates to:
  /// **'Could not open mail app. Email address copied: {email}'**
  String supportEmailCopied(String email);

  /// No description provided for @faqQ1.
  ///
  /// In en, this message translates to:
  /// **'Can I use the app without signing in?'**
  String get faqQ1;

  /// No description provided for @faqA1.
  ///
  /// In en, this message translates to:
  /// **'Yes. The app is offline-first, so core tracking works without signing in. Signing in enables supported cloud sync and device recovery.'**
  String get faqA1;

  /// No description provided for @faqQ2.
  ///
  /// In en, this message translates to:
  /// **'Where is my data stored?'**
  String get faqQ2;

  /// No description provided for @faqA2.
  ///
  /// In en, this message translates to:
  /// **'Tracking data is stored in the device’s local database first. Supported data for signed-in users may then sync with the cloud.'**
  String get faqA2;

  /// No description provided for @faqQ3.
  ///
  /// In en, this message translates to:
  /// **'What should I do if alarms or reminders do not work?'**
  String get faqQ3;

  /// No description provided for @faqA3.
  ///
  /// In en, this message translates to:
  /// **'Open Settings → Device Permissions and check Notification, Exact Alarm, Full-screen and Battery/Auto-start status. Create or edit reminder times from the Reminders page.'**
  String get faqA3;

  /// No description provided for @faqQ4.
  ///
  /// In en, this message translates to:
  /// **'Why is location permission needed?'**
  String get faqQ4;

  /// No description provided for @faqA4.
  ///
  /// In en, this message translates to:
  /// **'Location is used to calculate accurate prayer times for your area. Prayer settings support automatic or manual location selection.'**
  String get faqA4;

  /// No description provided for @faqQ5.
  ///
  /// In en, this message translates to:
  /// **'How far back can tracking data be edited?'**
  String get faqQ5;

  /// No description provided for @faqA5.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal, Dhikr, Reading and Reflection can be edited for the latest 7 days including today. Future dates and older records cannot be edited.'**
  String get faqA5;

  /// No description provided for @faqQ6.
  ///
  /// In en, this message translates to:
  /// **'What should I do if a home screen widget does not update?'**
  String get faqQ6;

  /// No description provided for @faqA6.
  ///
  /// In en, this message translates to:
  /// **'Use Widget Data Refresh under Settings → Home Screen Widgets. If the issue remains, check battery restrictions and background access.'**
  String get faqA6;

  /// No description provided for @faqQ7.
  ///
  /// In en, this message translates to:
  /// **'What is shared through Partner Sharing?'**
  String get faqQ7;

  /// No description provided for @faqA7.
  ///
  /// In en, this message translates to:
  /// **'Only the summary/stat data designated for the feature is shared with a connected partner. Sensitive Reflection content is not made public by default.'**
  String get faqA7;

  /// No description provided for @widgetsPagePrayerWidget.
  ///
  /// In en, this message translates to:
  /// **'Prayer Widget'**
  String get widgetsPagePrayerWidget;

  /// No description provided for @widgetsPageAmalWidget.
  ///
  /// In en, this message translates to:
  /// **'Daily Amal Widget'**
  String get widgetsPageAmalWidget;

  /// No description provided for @widgetsPageDhikrWidget.
  ///
  /// In en, this message translates to:
  /// **'Dhikr Widget'**
  String get widgetsPageDhikrWidget;

  /// No description provided for @widgetsPageAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available Widgets'**
  String get widgetsPageAvailable;

  /// No description provided for @settingsDeviceFallback.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get settingsDeviceFallback;

  /// No description provided for @widgetsPageManualSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual Widget Setup'**
  String get widgetsPageManualSetupTitle;

  /// No description provided for @permissionsPageReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get permissionsPageReady;

  /// No description provided for @permissionsPageAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarm & Notification Reliability'**
  String get permissionsPageAlarmTitle;

  /// No description provided for @permissionsPagePrayerLocation.
  ///
  /// In en, this message translates to:
  /// **'Prayer Location'**
  String get permissionsPagePrayerLocation;

  /// No description provided for @permissionsPageLocationAccess.
  ///
  /// In en, this message translates to:
  /// **'Location Access'**
  String get permissionsPageLocationAccess;

  /// No description provided for @faqSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions'**
  String get faqSectionTitle;

  /// No description provided for @supportActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Support Actions'**
  String get supportActionsTitle;

  /// No description provided for @supportShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Islamic Amal Tracker'**
  String get supportShareTitle;

  /// No description provided for @supportRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate the App'**
  String get supportRateTitle;

  /// No description provided for @supportCopyLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy App Link'**
  String get supportCopyLinkTitle;

  /// No description provided for @aboutPrivacyOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Overview'**
  String get aboutPrivacyOverviewTitle;

  /// No description provided for @aboutApplicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get aboutApplicationTitle;

  /// No description provided for @aboutDeveloperTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get aboutDeveloperTitle;

  /// No description provided for @aboutContactDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Contact Developer'**
  String get aboutContactDeveloper;

  /// No description provided for @aboutPrivacyLegalTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Legal'**
  String get aboutPrivacyLegalTitle;

  /// No description provided for @aboutPrivacyInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Information'**
  String get aboutPrivacyInfoTitle;

  /// No description provided for @aboutLicensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Open-source Licenses'**
  String get aboutLicensesTitle;

  /// No description provided for @settingsShowcaseAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsShowcaseAppearanceTitle;

  /// No description provided for @settingsShowcaseAppearanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Customize app color theme, dark mode, and language options.'**
  String get settingsShowcaseAppearanceDesc;

  /// No description provided for @settingsShowcaseWidgetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Widgets & Device Permissions'**
  String get settingsShowcaseWidgetsTitle;

  /// No description provided for @settingsShowcaseWidgetsDesc.
  ///
  /// In en, this message translates to:
  /// **'Add Prayer, Amal and Dhikr widgets to home screen and check device permissions.'**
  String get settingsShowcaseWidgetsDesc;

  /// No description provided for @widgetsPageRoutineWidget.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Routine Widget'**
  String get widgetsPageRoutineWidget;

  /// No description provided for @widgetsPageRoutineDescription.
  ///
  /// In en, this message translates to:
  /// **'Shows today\'s prayers and routine times with their amal and dhikr; tick them from the home screen.'**
  String get widgetsPageRoutineDescription;

  /// No description provided for @phoneCheckIntro.
  ///
  /// In en, this message translates to:
  /// **'So reminders, alarms and widgets run on time even while the app is closed, your phone needs these settings. Tap the button next to anything still missing.'**
  String get phoneCheckIntro;

  /// No description provided for @phoneCheckAllReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'All set'**
  String get phoneCheckAllReadyTitle;

  /// No description provided for @phoneCheckAllReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Reminders and widgets will run on time.'**
  String get phoneCheckAllReadyBody;

  /// No description provided for @phoneCheckMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} settings to fix'**
  String phoneCheckMissingTitle(String count);

  /// No description provided for @phoneCheckMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Turn on the ones with a button next to them below.'**
  String get phoneCheckMissingBody;

  /// No description provided for @phoneCheckGroupAlerts.
  ///
  /// In en, this message translates to:
  /// **'Reminders and alarms'**
  String get phoneCheckGroupAlerts;

  /// No description provided for @phoneCheckGroupBackground.
  ///
  /// In en, this message translates to:
  /// **'While the app is closed'**
  String get phoneCheckGroupBackground;

  /// No description provided for @phoneCheckGroupLocks.
  ///
  /// In en, this message translates to:
  /// **'For the locks'**
  String get phoneCheckGroupLocks;

  /// No description provided for @phoneCheckGroupOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get phoneCheckGroupOther;

  /// No description provided for @phoneCheckGroupMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get phoneCheckGroupMore;

  /// No description provided for @phoneCheckNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get phoneCheckNotificationsTitle;

  /// No description provided for @phoneCheckNotificationsNeed.
  ///
  /// In en, this message translates to:
  /// **'Needed to show reminders'**
  String get phoneCheckNotificationsNeed;

  /// No description provided for @phoneCheckExactTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms on the minute'**
  String get phoneCheckExactTitle;

  /// No description provided for @phoneCheckExactNeed.
  ///
  /// In en, this message translates to:
  /// **'So reminders ring and the prayer widget changes on time'**
  String get phoneCheckExactNeed;

  /// No description provided for @phoneCheckFullScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Full screen on the lock screen'**
  String get phoneCheckFullScreenTitle;

  /// No description provided for @phoneCheckFullScreenNeed.
  ///
  /// In en, this message translates to:
  /// **'To show alarms and full-screen reminders while the phone is locked'**
  String get phoneCheckFullScreenNeed;

  /// No description provided for @phoneCheckAlarmChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'Urgent alarm notifications'**
  String get phoneCheckAlarmChannelTitle;

  /// No description provided for @phoneCheckAlarmChannelNeed.
  ///
  /// In en, this message translates to:
  /// **'So the strong alarm\'s notification does not arrive silently'**
  String get phoneCheckAlarmChannelNeed;

  /// No description provided for @phoneCheckAutoStartDone.
  ///
  /// In en, this message translates to:
  /// **'You said it is on'**
  String get phoneCheckAutoStartDone;

  /// No description provided for @phoneCheckLocationNeed.
  ///
  /// In en, this message translates to:
  /// **'To take prayer times from where you are; not needed if you picked a city'**
  String get phoneCheckLocationNeed;

  /// No description provided for @phoneCheckBrandGuide.
  ///
  /// In en, this message translates to:
  /// **'Step by step on {brand} phones'**
  String phoneCheckBrandGuide(String brand);

  /// No description provided for @phoneCheckReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the phone\'s settings.'**
  String get phoneCheckReadFailed;

  /// No description provided for @phoneCheckSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all settings'**
  String get phoneCheckSeeAll;

  /// No description provided for @profileSyncBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync and backup'**
  String get profileSyncBackupTitle;

  /// No description provided for @profileSyncBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sync now, or try again when it is stuck'**
  String get profileSyncBackupSubtitle;

  /// No description provided for @syncNowButton.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNowButton;

  /// No description provided for @syncNowDone.
  ///
  /// In en, this message translates to:
  /// **'Sync finished'**
  String get syncNowDone;

  /// No description provided for @syncNowFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync didn\'t finish. Check the internet and try again.'**
  String get syncNowFailed;

  /// No description provided for @cloudSyncErrorLabel.
  ///
  /// In en, this message translates to:
  /// **'Problem: {message}'**
  String cloudSyncErrorLabel(String message);

  /// No description provided for @onboardingStepGender.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get onboardingStepGender;

  /// No description provided for @prayerGenderTitle.
  ///
  /// In en, this message translates to:
  /// **'Brother or sister?'**
  String get prayerGenderTitle;

  /// No description provided for @prayerGenderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The prayer page and the widgets fit your answer. You can change it later in Settings > Prayer.'**
  String get prayerGenderSubtitle;

  /// No description provided for @prayerGenderMale.
  ///
  /// In en, this message translates to:
  /// **'Brother'**
  String get prayerGenderMale;

  /// No description provided for @prayerGenderMaleDescription.
  ///
  /// In en, this message translates to:
  /// **'Full points in congregation, half alone. No \"excused\".'**
  String get prayerGenderMaleDescription;

  /// No description provided for @prayerGenderFemale.
  ///
  /// In en, this message translates to:
  /// **'Sister'**
  String get prayerGenderFemale;

  /// No description provided for @prayerGenderFemaleDescription.
  ///
  /// In en, this message translates to:
  /// **'Full points for praying at the start of the time. No congregation or Jumu\'ah; \"excused\" is there.'**
  String get prayerGenderFemaleDescription;

  /// No description provided for @prayerGenderLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get prayerGenderLater;

  /// No description provided for @prayerGenderNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get prayerGenderNotSet;

  /// No description provided for @profilePrayerGenderTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer tracking (brother / sister)'**
  String get profilePrayerGenderTitle;

  /// No description provided for @scoringAwalOnTime.
  ///
  /// In en, this message translates to:
  /// **'At the start of the time'**
  String get scoringAwalOnTime;

  /// No description provided for @scoringLate.
  ///
  /// In en, this message translates to:
  /// **'Late, within the time'**
  String get scoringLate;

  /// No description provided for @fardTakbirUla.
  ///
  /// In en, this message translates to:
  /// **'Takbir-e-ula'**
  String get fardTakbirUla;

  /// No description provided for @fardMasbuq.
  ///
  /// In en, this message translates to:
  /// **'Masbuq'**
  String get fardMasbuq;

  /// No description provided for @fardJamaatSplitHint.
  ///
  /// In en, this message translates to:
  /// **'Takbir-e-ula: from the first takbir, or no rakat missed · Masbuq: at least one rakat missed'**
  String get fardJamaatSplitHint;

  /// No description provided for @jamaatSplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Split jamaat into takbir-e-ula and masbuq'**
  String get jamaatSplitTitle;

  /// No description provided for @jamaatSplitDescription.
  ///
  /// In en, this message translates to:
  /// **'Takbir-e-ula (no rakat missed) 1 point, masbuq (a rakat missed) 0.8. Widget buttons: takbir-e-ula, masbuq, awal.'**
  String get jamaatSplitDescription;

  /// No description provided for @excusedPeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Excused days (no prayers)'**
  String get excusedPeriodTitle;

  /// No description provided for @excusedPeriodDescription.
  ///
  /// In en, this message translates to:
  /// **'Turn on during your period or postnatal bleeding: the five prayer reminders stay quiet and the prayers count as excused. Turns off by itself after 10 days.'**
  String get excusedPeriodDescription;

  /// No description provided for @excusedPeriodOn.
  ///
  /// In en, this message translates to:
  /// **'On, {days} more days. Turn it off when they end, or it turns off by itself.'**
  String excusedPeriodOn(String days);

  /// No description provided for @widgetFardTakbirUlaShort.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get widgetFardTakbirUlaShort;

  /// No description provided for @widgetFardMasbuqShort.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get widgetFardMasbuqShort;

  /// No description provided for @takbirUlaCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Takbir-e-ula: {days}/{goal} days'**
  String takbirUlaCardTitle(String days, String goal);

  /// No description provided for @takbirUlaCardDone.
  ///
  /// In en, this message translates to:
  /// **'Alhamdulillah! {days} days in a row with takbir-e-ula'**
  String takbirUlaCardDone(String days);

  /// No description provided for @takbirUlaCardToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {count}/{total} prayers with takbir-e-ula'**
  String takbirUlaCardToday(String count, String total);

  /// No description provided for @takbirUlaCardRule.
  ///
  /// In en, this message translates to:
  /// **'A day counts when all five prayers have takbir-e-ula; one day without it starts again.'**
  String get takbirUlaCardRule;

  /// No description provided for @takbirUlaCardHadith.
  ///
  /// In en, this message translates to:
  /// **'\"Whoever prays for Allah\'s sake for forty days in congregation, catching the first takbir, two freedoms are written for him: freedom from the Fire and freedom from hypocrisy.\" (Tirmidhi 241)'**
  String get takbirUlaCardHadith;

  /// No description provided for @dhikrResetDone.
  ///
  /// In en, this message translates to:
  /// **'Count reset to 0'**
  String get dhikrResetDone;

  /// No description provided for @dhikrResetUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get dhikrResetUndo;

  /// No description provided for @routineKindAllDone.
  ///
  /// In en, this message translates to:
  /// **'All {kind} of this time done'**
  String routineKindAllDone(String kind);

  /// No description provided for @arabicEasyModeMinNote.
  ///
  /// In en, this message translates to:
  /// **'Easy reading is on: the text stays at least this big'**
  String get arabicEasyModeMinNote;

  /// No description provided for @routinePickTimesHint.
  ///
  /// In en, this message translates to:
  /// **'You can pick more than one time'**
  String get routinePickTimesHint;

  /// No description provided for @routineKindHabit.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get routineKindHabit;

  /// No description provided for @routineKindReflection.
  ///
  /// In en, this message translates to:
  /// **'Self-review'**
  String get routineKindReflection;

  /// No description provided for @routineNewHabit.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get routineNewHabit;

  /// No description provided for @routineNewHabitHint.
  ///
  /// In en, this message translates to:
  /// **'Walking, exercise, meals: shows only in the routine'**
  String get routineNewHabitHint;

  /// No description provided for @routineHabitName.
  ///
  /// In en, this message translates to:
  /// **'Habit name'**
  String get routineHabitName;

  /// No description provided for @routineRenameItem.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get routineRenameItem;

  /// No description provided for @routineChangeTimes.
  ///
  /// In en, this message translates to:
  /// **'Change times'**
  String get routineChangeTimes;

  /// No description provided for @routineMoveToHabit.
  ///
  /// In en, this message translates to:
  /// **'Move to habits'**
  String get routineMoveToHabit;

  /// No description provided for @routineMoveToAmal.
  ///
  /// In en, this message translates to:
  /// **'Move back to amal'**
  String get routineMoveToAmal;

  /// No description provided for @routineMovedToHabit.
  ///
  /// In en, this message translates to:
  /// **'Moved to habits: it now shows only in the routine'**
  String get routineMovedToHabit;

  /// No description provided for @routineMovedToAmal.
  ///
  /// In en, this message translates to:
  /// **'Back in amal'**
  String get routineMovedToAmal;

  /// No description provided for @routineDeleteHabit.
  ///
  /// In en, this message translates to:
  /// **'Delete habit'**
  String get routineDeleteHabit;

  /// No description provided for @routineDeleteHabitBody.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? It leaves every routine time.'**
  String routineDeleteHabitBody(String name);

  /// No description provided for @dhikrDayTotal.
  ///
  /// In en, this message translates to:
  /// **'Today in all: {done}/{target}'**
  String dhikrDayTotal(String done, String target);

  /// No description provided for @dhikrTapTimeFull.
  ///
  /// In en, this message translates to:
  /// **'{time}: this time\'s count is done'**
  String dhikrTapTimeFull(String time);

  /// No description provided for @dhikrTapTimeFullNext.
  ///
  /// In en, this message translates to:
  /// **'{time}: this time\'s count is done · next: {next} at {clock}'**
  String dhikrTapTimeFullNext(String time, String next, String clock);

  /// No description provided for @dhikrTapNotStarted.
  ///
  /// In en, this message translates to:
  /// **'{time} has not started yet · it starts at {clock}'**
  String dhikrTapNotStarted(String time, String clock);

  /// No description provided for @dhikrTapCountedLastNight.
  ///
  /// In en, this message translates to:
  /// **'Counted in last night\'s {time}'**
  String dhikrTapCountedLastNight(String time);

  /// No description provided for @dhikrTapAllDone.
  ///
  /// In en, this message translates to:
  /// **'Every time of this dhikr is done today'**
  String get dhikrTapAllDone;

  /// No description provided for @dhikrDayTotalNoTarget.
  ///
  /// In en, this message translates to:
  /// **'Today in all: {done}'**
  String dhikrDayTotalNoTarget(String done);

  /// No description provided for @reminderOwnMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Your own message (optional)'**
  String get reminderOwnMessageTitle;

  /// No description provided for @reminderOwnMessageHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown in the notification and on the full screen. Leave it empty for the app\'s message.'**
  String get reminderOwnMessageHelp;

  /// No description provided for @reminderOwnMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Write it your way'**
  String get reminderOwnMessageHint;

  /// No description provided for @reminderOwnMessageReset.
  ///
  /// In en, this message translates to:
  /// **'Use the app\'s message'**
  String get reminderOwnMessageReset;

  /// No description provided for @dhikrIntervalOwnMessage.
  ///
  /// In en, this message translates to:
  /// **'Your own message'**
  String get dhikrIntervalOwnMessage;

  /// No description provided for @dhikrIntervalOwnMessageApp.
  ///
  /// In en, this message translates to:
  /// **'App\'s message'**
  String get dhikrIntervalOwnMessageApp;

  /// No description provided for @dhikrIntervalOwnMessageMine.
  ///
  /// In en, this message translates to:
  /// **'Your text'**
  String get dhikrIntervalOwnMessageMine;

  /// No description provided for @routineSlotDuha.
  ///
  /// In en, this message translates to:
  /// **'Duha'**
  String get routineSlotDuha;

  /// No description provided for @plannerNightLastThird.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night'**
  String get plannerNightLastThird;

  /// No description provided for @sleepTimeQuestion.
  ///
  /// In en, this message translates to:
  /// **'When do you usually sleep?'**
  String get sleepTimeQuestion;

  /// No description provided for @sleepTimeBody.
  ///
  /// In en, this message translates to:
  /// **'\"Before sleep\" will be the 30 minutes before it. You can change it later on the routine page.'**
  String get sleepTimeBody;

  /// No description provided for @sleepTimeOther.
  ///
  /// In en, this message translates to:
  /// **'Other time'**
  String get sleepTimeOther;

  /// No description provided for @presetSunnahDhikrPack.
  ///
  /// In en, this message translates to:
  /// **'Morning & evening sunnah dhikr'**
  String get presetSunnahDhikrPack;

  /// No description provided for @presetSunnahDhikrPackDescription.
  ///
  /// In en, this message translates to:
  /// **'After Fajr and Maghrib: refuge from the Fire 7 times, Sayyidul Istighfar, tahlil 10 times; after Fajr SubhanAllahi wa bihamdihi 100 times'**
  String get presetSunnahDhikrPackDescription;

  /// No description provided for @presetSayyidulIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Sayyidul Istighfar · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ'**
  String get presetSayyidulIstighfar;

  /// No description provided for @presetSubhanAllahiWaBihamdihi.
  ///
  /// In en, this message translates to:
  /// **'SubhanAllahi wa bihamdihi · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ'**
  String get presetSubhanAllahiWaBihamdihi;

  /// No description provided for @presetLaIlahaIllallahWahdahu.
  ///
  /// In en, this message translates to:
  /// **'La ilaha illallahu wahdahu · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ'**
  String get presetLaIlahaIllallahWahdahu;

  /// No description provided for @presetDaySunnahPack.
  ///
  /// In en, this message translates to:
  /// **'Sunnah amal of the day and night'**
  String get presetDaySunnahPack;

  /// No description provided for @presetDaySunnahPackDescription.
  ///
  /// In en, this message translates to:
  /// **'Duha prayer, the last 2 ayat of Al-Baqarah after Isha, Surah As-Sajdah before sleep'**
  String get presetDaySunnahPackDescription;

  /// No description provided for @presetDuhaPrayer.
  ///
  /// In en, this message translates to:
  /// **'Duha prayer'**
  String get presetDuhaPrayer;

  /// No description provided for @presetBaqarahLastTwo.
  ///
  /// In en, this message translates to:
  /// **'Last 2 ayat of Al-Baqarah'**
  String get presetBaqarahLastTwo;

  /// No description provided for @presetSurahSajdah.
  ///
  /// In en, this message translates to:
  /// **'Surah As-Sajdah'**
  String get presetSurahSajdah;

  /// No description provided for @presetAllahummaAjirni.
  ///
  /// In en, this message translates to:
  /// **'Allahumma ajirni minan-nar · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ'**
  String get presetAllahummaAjirni;

  /// No description provided for @presetAllahummaAjirniNote.
  ///
  /// In en, this message translates to:
  /// **'Allahumma ajirni minan-nar.\nO Allah, protect me from the Fire.\nSeven times after Fajr and Maghrib (Abu Dawud 5079).'**
  String get presetAllahummaAjirniNote;

  /// No description provided for @presetSayyidulIstighfarNote.
  ///
  /// In en, this message translates to:
  /// **'Allahumma anta rabbi, la ilaha illa anta, khalaqtani wa ana \'abduka, wa ana \'ala \'ahdika wa wa\'dika mastata\'tu, a\'udhu bika min sharri ma sana\'tu, abu\'u laka bini\'matika \'alayya, wa abu\'u laka bidhanbi, faghfir li, fa innahu la yaghfirudh-dhunuba illa anta.\nO Allah, You are my Lord, there is no god but You. You created me and I am Your servant, and I keep Your covenant and promise as much as I can. I seek refuge in You from the evil of what I have done. I acknowledge Your blessings upon me and I admit my sins, so forgive me, for none forgives sins but You.\nMorning and evening (Bukhari 6306).'**
  String get presetSayyidulIstighfarNote;

  /// No description provided for @presetLaIlahaIllallahWahdahuNote.
  ///
  /// In en, this message translates to:
  /// **'La ilaha illallahu wahdahu la sharika lahu, lahul-mulku wa lahul-hamdu, wa huwa \'ala kulli shay\'in qadir.\nNone has the right to be worshipped but Allah alone, without partner. His is the dominion and His is the praise, and He is able to do all things.\nTen times after Fajr and Maghrib.'**
  String get presetLaIlahaIllallahWahdahuNote;

  /// No description provided for @presetSubhanAllahiWaBihamdihiNote.
  ///
  /// In en, this message translates to:
  /// **'SubhanAllahi wa bihamdihi.\nGlory be to Allah, and praise be to Him.\nA hundred times a day (Bukhari 6405).'**
  String get presetSubhanAllahiWaBihamdihiNote;

  /// No description provided for @presetTahajjudTwoRakah.
  ///
  /// In en, this message translates to:
  /// **'Tahajjud 2 rakah'**
  String get presetTahajjudTwoRakah;

  /// No description provided for @plannerTemplateAmalTitle.
  ///
  /// In en, this message translates to:
  /// **'These amal come with it'**
  String get plannerTemplateAmalTitle;

  /// No description provided for @plannerTemplateAmalBody.
  ///
  /// In en, this message translates to:
  /// **'Each goes into its routine time. Ones you already have are not added again; only their missing times are added.'**
  String get plannerTemplateAmalBody;

  /// No description provided for @plannerTemplateAmalAddTimes.
  ///
  /// In en, this message translates to:
  /// **'Already there · its times will be added'**
  String get plannerTemplateAmalAddTimes;

  /// No description provided for @plannerTemplateAddAll.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String plannerTemplateAddAll(String count);

  /// No description provided for @plannerTemplateAddedAll.
  ///
  /// In en, this message translates to:
  /// **'{count} added'**
  String plannerTemplateAddedAll(String count);

  /// No description provided for @duaIsDhikrCountThere.
  ///
  /// In en, this message translates to:
  /// **'This is on the Dhikr page; count it there.'**
  String get duaIsDhikrCountThere;

  /// No description provided for @duaIsDhikrTimesSet.
  ///
  /// In en, this message translates to:
  /// **'Already on the Dhikr page; its times there: {times}'**
  String duaIsDhikrTimesSet(String times);

  /// No description provided for @duaIsAmalTimesSet.
  ///
  /// In en, this message translates to:
  /// **'Already on the Amal page; its times there: {times}'**
  String duaIsAmalTimesSet(String times);

  /// No description provided for @presetAllAlreadyAdded.
  ///
  /// In en, this message translates to:
  /// **'All already added'**
  String get presetAllAlreadyAdded;

  /// No description provided for @routineMoreTimes.
  ///
  /// In en, this message translates to:
  /// **'More times ({count})'**
  String routineMoreTimes(String count);

  /// No description provided for @routineFewerTimes.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get routineFewerTimes;

  /// No description provided for @dhikrCountEachTime.
  ///
  /// In en, this message translates to:
  /// **'Count each time'**
  String get dhikrCountEachTime;

  /// No description provided for @dhikrCountPerDay.
  ///
  /// In en, this message translates to:
  /// **'Count per day'**
  String get dhikrCountPerDay;

  /// No description provided for @dhikrDayTotalTimesFormula.
  ///
  /// In en, this message translates to:
  /// **'{times} times × {count} = {total} a day'**
  String dhikrDayTotalTimesFormula(String times, String count, String total);

  /// No description provided for @dhikrDayTotalFromTimes.
  ///
  /// In en, this message translates to:
  /// **'{total} a day in all'**
  String dhikrDayTotalFromTimes(String total);

  /// No description provided for @dhikrOwnCountTitle.
  ///
  /// In en, this message translates to:
  /// **'A different count at a time (optional)'**
  String get dhikrOwnCountTitle;

  /// No description provided for @dhikrOwnCountField.
  ///
  /// In en, this message translates to:
  /// **'If different'**
  String get dhikrOwnCountField;

  /// No description provided for @onboardingStarterPresetShort.
  ///
  /// In en, this message translates to:
  /// **'{count} amal, each at its time'**
  String onboardingStarterPresetShort(String count);

  /// No description provided for @onboardingStarterManualShort.
  ///
  /// In en, this message translates to:
  /// **'An empty tracker'**
  String get onboardingStarterManualShort;

  /// No description provided for @onboardingPresetDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day will look like this'**
  String get onboardingPresetDayTitle;

  /// No description provided for @onboardingPresetDaySummary.
  ///
  /// In en, this message translates to:
  /// **'{items} · at {times} times'**
  String onboardingPresetDaySummary(String items, String times);

  /// No description provided for @onboardingPresetPerTimeNote.
  ///
  /// In en, this message translates to:
  /// **'The counts are for each time.'**
  String get onboardingPresetPerTimeNote;

  /// No description provided for @onboardingSleepBeforeNote.
  ///
  /// In en, this message translates to:
  /// **'\"Before sleep\" ({items}) will be {from} to {to}.'**
  String onboardingSleepBeforeNote(String items, String from, String to);

  /// No description provided for @onboardingSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your settings'**
  String get onboardingSettingsTitle;

  /// No description provided for @onboardingSettingsLater.
  ///
  /// In en, this message translates to:
  /// **'You can change these later'**
  String get onboardingSettingsLater;

  /// No description provided for @duaInRoutine.
  ///
  /// In en, this message translates to:
  /// **'In the routine: {times}'**
  String duaInRoutine(String times);

  /// No description provided for @authResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get authResendEmail;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'You can resend in {seconds} s'**
  String authResendIn(String seconds);

  /// No description provided for @authResendSent.
  ///
  /// In en, this message translates to:
  /// **'Sent again. Check your inbox and spam folder.'**
  String get authResendSent;

  /// No description provided for @authConfirmEmailSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Tap the link, then sign in.'**
  String authConfirmEmailSentTo(String email);

  /// No description provided for @authConfirmedSignIn.
  ///
  /// In en, this message translates to:
  /// **'I\'ve confirmed, sign in'**
  String get authConfirmedSignIn;

  /// No description provided for @authEmailNotConfirmedResendHint.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get the confirmation email? Send it again.'**
  String get authEmailNotConfirmedResendHint;

  /// No description provided for @resetLinkSameDeviceNote.
  ///
  /// In en, this message translates to:
  /// **'Open the link on this same phone. If you get more than one email, only the latest link works.'**
  String get resetLinkSameDeviceNote;

  /// No description provided for @authNoAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get authNoAccountPrompt;

  /// No description provided for @authInvalidCredentialsHint.
  ///
  /// In en, this message translates to:
  /// **'If you never made an account with this email, make one now. If you did, check the password or reset it.'**
  String get authInvalidCredentialsHint;

  /// No description provided for @authCreateAccountWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Make an account with this email'**
  String get authCreateAccountWithEmail;

  /// No description provided for @authHaveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get authHaveAccountPrompt;

  /// No description provided for @passwordUpdatedSignedIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re now signed in with your new password.'**
  String get passwordUpdatedSignedIn;

  /// No description provided for @signingOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out…'**
  String get signingOut;

  /// No description provided for @signOutRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out didn\'t finish'**
  String get signOutRecoveryTitle;

  /// No description provided for @signOutRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'The last sign out stopped halfway. Finish it first to keep your data safe.'**
  String get signOutRecoveryBody;

  /// No description provided for @signOutRecoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Finish sign out'**
  String get signOutRecoveryRetry;

  /// No description provided for @signOutRecoveryRecoverHint.
  ///
  /// In en, this message translates to:
  /// **'If some changes didn\'t sync, sign in to the previous account again to keep them.'**
  String get signOutRecoveryRecoverHint;

  /// No description provided for @signOutRecoveryRecoverButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the previous account'**
  String get signOutRecoveryRecoverButton;

  /// No description provided for @signOutRecoveryStillPending.
  ///
  /// In en, this message translates to:
  /// **'Some changes still belong to the previous account. Sign in to it below.'**
  String get signOutRecoveryStillPending;

  /// No description provided for @signOutRecoveryWrongAccount.
  ///
  /// In en, this message translates to:
  /// **'Sign in with the previous account.'**
  String get signOutRecoveryWrongAccount;

  /// No description provided for @signOutRecoveryCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the sign-out state.'**
  String get signOutRecoveryCheckFailed;

  /// No description provided for @signOutRecoveryCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get signOutRecoveryCheckAgain;

  /// No description provided for @signOutSyncingFirst.
  ///
  /// In en, this message translates to:
  /// **'Syncing the last changes before sign out…'**
  String get signOutSyncingFirst;

  /// No description provided for @easyReadingLocksNote.
  ///
  /// In en, this message translates to:
  /// **'Easy reading is on, so the text stays bold with wide line spacing. Turn it off to change these.'**
  String get easyReadingLocksNote;

  /// No description provided for @showcaseGoalsTabsTitle.
  ///
  /// In en, this message translates to:
  /// **'Three parts of Routine'**
  String get showcaseGoalsTabsTitle;

  /// No description provided for @showcaseGoalsTabsDesc.
  ///
  /// In en, this message translates to:
  /// **'\"Today\" has the day\'s routine, \"Goals\" your goals and tasks, \"Time\" where your time went.'**
  String get showcaseGoalsTabsDesc;

  /// No description provided for @showcaseGoalsFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus timer'**
  String get showcaseGoalsFocusTitle;

  /// No description provided for @showcaseGoalsFocusDesc.
  ///
  /// In en, this message translates to:
  /// **'\"Start focus\" runs a timer and counts the time toward a task or goal. \"Focus log\" lists past sessions.'**
  String get showcaseGoalsFocusDesc;

  /// No description provided for @showcaseGoalsActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add goals and tasks'**
  String get showcaseGoalsActionsTitle;

  /// No description provided for @showcaseGoalsActionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Make a goal or pick a ready one, split it into tasks and tie them to days and routine times. Look back in \"Weekly review\" at the end of the week.'**
  String get showcaseGoalsActionsDesc;

  /// No description provided for @showcaseTimePeriodTitle.
  ///
  /// In en, this message translates to:
  /// **'Day, week, month'**
  String get showcaseTimePeriodTitle;

  /// No description provided for @showcaseTimePeriodDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick the span to look at; the arrows move to earlier days or weeks.'**
  String get showcaseTimePeriodDesc;

  /// No description provided for @showcaseTimeTilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus time and streak'**
  String get showcaseTimeTilesTitle;

  /// No description provided for @showcaseTimeTilesDesc.
  ///
  /// In en, this message translates to:
  /// **'How long you focused in this span, against your plan, and how many days in a row.'**
  String get showcaseTimeTilesDesc;

  /// No description provided for @showcaseTimeScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine and time'**
  String get showcaseTimeScoreTitle;

  /// No description provided for @showcaseTimeScoreDesc.
  ///
  /// In en, this message translates to:
  /// **'How much of today\'s routine is done and how its times went, at a glance.'**
  String get showcaseTimeScoreDesc;

  /// No description provided for @showcaseTimeCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Time by category'**
  String get showcaseTimeCategoriesTitle;

  /// No description provided for @showcaseTimeCategoriesDesc.
  ///
  /// In en, this message translates to:
  /// **'Time spent per category, like study, work or worship. Set a daily target per category in \"Daily targets\".'**
  String get showcaseTimeCategoriesDesc;

  /// No description provided for @showcaseDhikrRemSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood reminder'**
  String get showcaseDhikrRemSwitchTitle;

  /// No description provided for @showcaseDhikrRemSwitchDesc.
  ///
  /// In en, this message translates to:
  /// **'When on, it reminds you to send durood every so often from Fajr until bedtime. Istighfar below has its own reminder just like it.'**
  String get showcaseDhikrRemSwitchDesc;

  /// No description provided for @showcaseDhikrRemBothTitle.
  ///
  /// In en, this message translates to:
  /// **'Try both together'**
  String get showcaseDhikrRemBothTitle;

  /// No description provided for @showcaseDhikrRemBothDesc.
  ///
  /// In en, this message translates to:
  /// **'Durood and Istighfar arrive together in a minute. Lock the phone to see the full screen too.'**
  String get showcaseDhikrRemBothDesc;

  /// No description provided for @showcaseDhikrRemEveryTitle.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get showcaseDhikrRemEveryTitle;

  /// No description provided for @showcaseDhikrRemEveryDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick how often, or type your own minutes. No reminder comes within 10 minutes of a prayer\'s start.'**
  String get showcaseDhikrRemEveryDesc;

  /// No description provided for @showcaseDhikrRemUntilTitle.
  ///
  /// In en, this message translates to:
  /// **'Until when'**
  String get showcaseDhikrRemUntilTitle;

  /// No description provided for @showcaseDhikrRemUntilDesc.
  ///
  /// In en, this message translates to:
  /// **'After this time at night no reminder comes, usually your bedtime.'**
  String get showcaseDhikrRemUntilDesc;

  /// No description provided for @showcaseDhikrRemQuietTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiet times'**
  String get showcaseDhikrRemQuietTitle;

  /// No description provided for @showcaseDhikrRemQuietDesc.
  ///
  /// In en, this message translates to:
  /// **'Add times like office, class or a nap; reminders stay quiet then.'**
  String get showcaseDhikrRemQuietDesc;

  /// No description provided for @showcaseDhikrRemCountTitle.
  ///
  /// In en, this message translates to:
  /// **'\"Recited\" and the day\'s count'**
  String get showcaseDhikrRemCountTitle;

  /// No description provided for @showcaseDhikrRemCountDesc.
  ///
  /// In en, this message translates to:
  /// **'How many \"Recited\" adds. Below is the day\'s plan: reminders × count; the Dhikr page counts Durood toward it.'**
  String get showcaseDhikrRemCountDesc;

  /// No description provided for @showcaseDhikrRemPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get showcaseDhikrRemPreviewTitle;

  /// No description provided for @showcaseDhikrRemPreviewDesc.
  ///
  /// In en, this message translates to:
  /// **'Shows one Durood reminder now, so you know what it looks like.'**
  String get showcaseDhikrRemPreviewDesc;

  /// No description provided for @showcaseSalahLockIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'For a while at each chosen prayer, the apps you pick open to a lock screen, so you pray first. Turn it on here.'**
  String get showcaseSalahLockIntroDesc;

  /// No description provided for @showcaseSalahLockWhenDesc.
  ///
  /// In en, this message translates to:
  /// **'Which prayers lock, and from when (the prayer\'s start or before jamaah) for how long.'**
  String get showcaseSalahLockWhenDesc;

  /// No description provided for @showcaseFocusLockIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'While you study or work, distracting apps stay locked. Turn it on here.'**
  String get showcaseFocusLockIntroDesc;

  /// No description provided for @showcaseFocusLockWhenDesc.
  ///
  /// In en, this message translates to:
  /// **'While the focus timer runs, and, if you like, in chosen routine times whether or not it runs.'**
  String get showcaseFocusLockWhenDesc;

  /// No description provided for @showcaseSleepLockIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'From your chosen time at night until Fajr the apps you pick stay locked, so you sleep on time and wake for Fajr.'**
  String get showcaseSleepLockIntroDesc;

  /// No description provided for @showcaseSleepLockWhenDesc.
  ///
  /// In en, this message translates to:
  /// **'When the lock starts, and whether it lasts until Fajr or a set time.'**
  String get showcaseSleepLockWhenDesc;

  /// No description provided for @showcaseDailyLimitIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'Set how long an app may run each day. You\'re told 5 minutes before the end; then it opens to a lock screen.'**
  String get showcaseDailyLimitIntroDesc;

  /// No description provided for @showcaseDailyLimitTotalDesc.
  ///
  /// In en, this message translates to:
  /// **'One limit for all time-wasting apps together each day.'**
  String get showcaseDailyLimitTotalDesc;

  /// No description provided for @showcaseDailyLimitAppsDesc.
  ///
  /// In en, this message translates to:
  /// **'Add a limit of its own for single apps.'**
  String get showcaseDailyLimitAppsDesc;

  /// No description provided for @showcaseStrictPermissionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Locks need two phone permissions: seeing which app is open, and showing the lock screen over it. Give any that are missing here.'**
  String get showcaseStrictPermissionsDesc;

  /// No description provided for @showcaseStrictDifficultyDesc.
  ///
  /// In en, this message translates to:
  /// **'How hard it is to open the lock in a pinch: soft, medium or hard. With hard, turning it off makes you wait a while.'**
  String get showcaseStrictDifficultyDesc;

  /// No description provided for @showcaseStrictAppsDesc.
  ///
  /// In en, this message translates to:
  /// **'Pick which apps lock; time-wasting apps come picked already.'**
  String get showcaseStrictAppsDesc;

  /// No description provided for @showcaseLocksSalahDesc.
  ///
  /// In en, this message translates to:
  /// **'Locks chosen apps at prayer times. The switch turns it on or off; tap the name for details.'**
  String get showcaseLocksSalahDesc;

  /// No description provided for @showcaseLocksFocusDesc.
  ///
  /// In en, this message translates to:
  /// **'Locks distracting apps while you study or work, with the focus timer.'**
  String get showcaseLocksFocusDesc;

  /// No description provided for @showcaseLocksSleepDesc.
  ///
  /// In en, this message translates to:
  /// **'Locks apps from bedtime until Fajr.'**
  String get showcaseLocksSleepDesc;

  /// No description provided for @showcaseLocksDailyDesc.
  ///
  /// In en, this message translates to:
  /// **'A daily time limit for apps.'**
  String get showcaseLocksDailyDesc;

  /// No description provided for @showcaseLocksPermissionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Every lock needs these permissions. A green tick means given; otherwise tap \"Give\".'**
  String get showcaseLocksPermissionsDesc;

  /// No description provided for @appGuideTourRoutineGoals.
  ///
  /// In en, this message translates to:
  /// **'Routine: Goals'**
  String get appGuideTourRoutineGoals;

  /// No description provided for @appGuideTourRoutineTime.
  ///
  /// In en, this message translates to:
  /// **'Routine: Time and focus'**
  String get appGuideTourRoutineTime;

  /// No description provided for @appGuideTourDhikrReminders.
  ///
  /// In en, this message translates to:
  /// **'Durood and Istighfar reminders'**
  String get appGuideTourDhikrReminders;

  /// No description provided for @appGuideReadGuide.
  ///
  /// In en, this message translates to:
  /// **'Read guide'**
  String get appGuideReadGuide;

  /// No description provided for @reflectionMoodRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick today\'s mood'**
  String get reflectionMoodRequired;

  /// No description provided for @reflectionMistakeRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the mistake or sin'**
  String get reflectionMistakeRequired;

  /// No description provided for @reflectionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get reflectionSaved;

  /// No description provided for @reflectionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get reflectionDeleted;

  /// No description provided for @reflectionShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get reflectionShowMore;

  /// No description provided for @reflectionSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get reflectionSaveChanges;

  /// No description provided for @reflectionEditingEntry.
  ///
  /// In en, this message translates to:
  /// **'Editing a saved entry'**
  String get reflectionEditingEntry;

  /// No description provided for @reflectionShortNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Short note (optional)'**
  String get reflectionShortNoteOptional;

  /// No description provided for @reflectionTooOldToChange.
  ///
  /// In en, this message translates to:
  /// **'Older than 7 days, so it can only be deleted.'**
  String get reflectionTooOldToChange;

  /// No description provided for @reflectionChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Only entries from the last 7 days can be changed.'**
  String get reflectionChangeFailed;

  /// No description provided for @reflectionDaySavedNote.
  ///
  /// In en, this message translates to:
  /// **'This day\'s muhasabah is saved. Change it and save again to update it.'**
  String get reflectionDaySavedNote;

  /// No description provided for @reflectionUpdateMuhasabah.
  ///
  /// In en, this message translates to:
  /// **'Update muhasabah'**
  String get reflectionUpdateMuhasabah;

  /// No description provided for @homeSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up your record'**
  String get homeSignInTitle;

  /// No description provided for @homeSignInDesc.
  ///
  /// In en, this message translates to:
  /// **'Sign in and your amal record stays safe when you change phones or reinstall'**
  String get homeSignInDesc;

  /// No description provided for @homeSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get homeSignInAction;

  /// No description provided for @batteryUnrestrictedHint.
  ///
  /// In en, this message translates to:
  /// **'So reminders ring on time, set this app\'s battery use to Unrestricted, or turn off battery optimization for it.'**
  String get batteryUnrestrictedHint;

  /// No description provided for @routineStickyTitle.
  ///
  /// In en, this message translates to:
  /// **'Now: {time} ({range})'**
  String routineStickyTitle(String time, String range);

  /// No description provided for @routineStickyLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String routineStickyLeft(int count);

  /// No description provided for @routineStickyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Keep going with this time'**
  String get routineStickyEmpty;

  /// No description provided for @routineStickyChannel.
  ///
  /// In en, this message translates to:
  /// **'Routine running'**
  String get routineStickyChannel;

  /// No description provided for @routineStickyChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Stays while a routine time runs, for the times you turned it on for'**
  String get routineStickyChannelDescription;

  /// No description provided for @routineStickyTimeOn.
  ///
  /// In en, this message translates to:
  /// **'Keep a notification while this time runs'**
  String get routineStickyTimeOn;

  /// No description provided for @routineStickyTimeOff.
  ///
  /// In en, this message translates to:
  /// **'Stop the notification while this time runs'**
  String get routineStickyTimeOff;

  /// No description provided for @routineSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Routine support'**
  String get routineSupportTitle;

  /// No description provided for @routineSupportHint.
  ///
  /// In en, this message translates to:
  /// **'A notification when each time starts, kept while it runs, with a Done button; missed times come together to re-plan'**
  String get routineSupportHint;

  /// No description provided for @routineSupportDone.
  ///
  /// In en, this message translates to:
  /// **'Done ✓'**
  String get routineSupportDone;

  /// No description provided for @routineSupportMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} left undone'**
  String routineSupportMissedTitle(String count);

  /// No description provided for @routineSupportReplan.
  ///
  /// In en, this message translates to:
  /// **'Re-plan'**
  String get routineSupportReplan;

  /// No description provided for @routineSupportSkipAll.
  ///
  /// In en, this message translates to:
  /// **'Skip all today'**
  String get routineSupportSkipAll;

  /// No description provided for @routineSupportSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done today'**
  String routineSupportSummaryTitle(String done, String total);

  /// No description provided for @routineSupportSummaryAllDone.
  ///
  /// In en, this message translates to:
  /// **'MashaAllah! The whole routine is done today'**
  String get routineSupportSummaryAllDone;

  /// No description provided for @routineSupportLater.
  ///
  /// In en, this message translates to:
  /// **'The rest tomorrow'**
  String get routineSupportLater;

  /// No description provided for @routineSupportSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Day summary: {time}'**
  String routineSupportSummaryLabel(String time);

  /// No description provided for @routineSupportSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'How the day went, the rest to tomorrow'**
  String get routineSupportSummaryHint;

  /// No description provided for @routineSupportSummaryChange.
  ///
  /// In en, this message translates to:
  /// **'Change the summary time'**
  String get routineSupportSummaryChange;

  /// No description provided for @routineSupportReplanTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-plan what is left'**
  String get routineSupportReplanTitle;

  /// No description provided for @routineSupportAllNow.
  ///
  /// In en, this message translates to:
  /// **'Start now, one after another'**
  String get routineSupportAllNow;

  /// No description provided for @routineSupportFreeSlots.
  ///
  /// In en, this message translates to:
  /// **'Later today, in free time'**
  String get routineSupportFreeSlots;

  /// No description provided for @routineSupportAllTomorrow.
  ///
  /// In en, this message translates to:
  /// **'All tomorrow'**
  String get routineSupportAllTomorrow;

  /// No description provided for @routineSupportDidIt.
  ///
  /// In en, this message translates to:
  /// **'Did it ✓'**
  String get routineSupportDidIt;

  /// No description provided for @routineSupportDoNow.
  ///
  /// In en, this message translates to:
  /// **'Do it now'**
  String get routineSupportDoNow;

  /// No description provided for @routineSupportSkipToday.
  ///
  /// In en, this message translates to:
  /// **'Skip today'**
  String get routineSupportSkipToday;

  /// No description provided for @routineSupportNoRoom.
  ///
  /// In en, this message translates to:
  /// **'no room today'**
  String get routineSupportNoRoom;

  /// No description provided for @routineSupportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Plan it like this'**
  String get routineSupportConfirm;

  /// No description provided for @routineSupportNothingLeft.
  ///
  /// In en, this message translates to:
  /// **'All set, nothing left'**
  String get routineSupportNothingLeft;

  /// No description provided for @presetThreeQuls.
  ///
  /// In en, this message translates to:
  /// **'Three Quls (Ikhlas, Falaq, Nas)'**
  String get presetThreeQuls;

  /// No description provided for @presetThreeQulsNote.
  ///
  /// In en, this message translates to:
  /// **'Surah Ikhlas, Falaq and Nas read together count once.\nThree times in the morning and evening (Abu Dawud 5082).'**
  String get presetThreeQulsNote;

  /// No description provided for @presetBismillahilladhi.
  ///
  /// In en, this message translates to:
  /// **'Bismillahilladhi la yadurru · بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ'**
  String get presetBismillahilladhi;

  /// No description provided for @presetBismillahilladhiNote.
  ///
  /// In en, this message translates to:
  /// **'Bismillahilladhi la yadurru ma\'asmihi shay\'un fil-ardi wa la fis-sama\'i wa huwas-sami\'ul-\'alim.\nIn the name of Allah, with whose name nothing on earth or in the heaven can harm, and He is the All-Hearing, the All-Knowing.\nThree times in the morning and evening (Tirmidhi 3388).'**
  String get presetBismillahilladhiNote;

  /// No description provided for @presetHasbiyallahu.
  ///
  /// In en, this message translates to:
  /// **'Hasbiyallahu la ilaha illa huwa · حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ'**
  String get presetHasbiyallahu;

  /// No description provided for @presetHasbiyallahuNote.
  ///
  /// In en, this message translates to:
  /// **'Hasbiyallahu la ilaha illa huwa, \'alayhi tawakkaltu wa huwa rabbul-\'arshil-\'azim.\nAllah is sufficient for me; there is no god but Him; in Him I trust, and He is the Lord of the Mighty Throne.\nSeven times in the morning and evening (Abu Dawud 5081).'**
  String get presetHasbiyallahuNote;

  /// No description provided for @challengeNiyamahWeek1.
  ///
  /// In en, this message translates to:
  /// **'Niyamah Amal Challenge · Week 1'**
  String get challengeNiyamahWeek1;

  /// No description provided for @challengeStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}. You can begin the amal now.'**
  String challengeStartsOn(String date);

  /// No description provided for @challengeEndedNote.
  ///
  /// In en, this message translates to:
  /// **'The challenge is over. JazakAllahu khayran for taking part.'**
  String get challengeEndedNote;

  /// No description provided for @challengeJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get challengeJoin;

  /// No description provided for @challengeSignInToJoin.
  ///
  /// In en, this message translates to:
  /// **'Sign in to join'**
  String get challengeSignInToJoin;

  /// No description provided for @challengeIntro.
  ///
  /// In en, this message translates to:
  /// **'Istighfar and Durood at least 100 times a day (any time, as many as you like), and the three Quls and 3 duas morning and evening, for 5 days.'**
  String get challengeIntro;

  /// No description provided for @challengeJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Join the challenge'**
  String get challengeJoinTitle;

  /// No description provided for @challengeJoinBody.
  ///
  /// In en, this message translates to:
  /// **'The dhikr go to your Dhikr page and miswak to your Amal page. One you already have is not made twice; its target only goes up if it is lower.'**
  String get challengeJoinBody;

  /// No description provided for @challengeConsent.
  ///
  /// In en, this message translates to:
  /// **'By joining, everyone can see this name and your Istighfar, Durood and morning and evening amal counts for the challenge days on the leaderboard. Your email is not shown.'**
  String get challengeConsent;

  /// No description provided for @challengeItemPresent.
  ///
  /// In en, this message translates to:
  /// **'Already there'**
  String get challengeItemPresent;

  /// No description provided for @challengeItemAdd.
  ///
  /// In en, this message translates to:
  /// **'Will be added'**
  String get challengeItemAdd;

  /// No description provided for @challengeJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined the challenge'**
  String get challengeJoined;

  /// No description provided for @challengeDaysDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} days complete'**
  String challengeDaysDone(int done, int total);

  /// No description provided for @challengeTodayLeft.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get challengeTodayLeft;

  /// No description provided for @challengeTodayDone.
  ///
  /// In en, this message translates to:
  /// **'Today is complete, alhamdulillah'**
  String get challengeTodayDone;

  /// No description provided for @challengeDayShort.
  ///
  /// In en, this message translates to:
  /// **'D{day}'**
  String challengeDayShort(int day);

  /// No description provided for @challengeJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t join. Please try again.'**
  String get challengeJoinFailed;

  /// No description provided for @challengeDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Challenge record'**
  String get challengeDetailTitle;

  /// No description provided for @challengeSeeDetails.
  ///
  /// In en, this message translates to:
  /// **'See all days'**
  String get challengeSeeDetails;

  /// No description provided for @challengeDhikrHeading.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get challengeDhikrHeading;

  /// No description provided for @challengeNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The challenge has not started yet.'**
  String get challengeNotStarted;

  /// No description provided for @challengeDhikrTargetHeading.
  ///
  /// In en, this message translates to:
  /// **'Dhikr (day target)'**
  String get challengeDhikrTargetHeading;

  /// No description provided for @challengeDayCompleteRow.
  ///
  /// In en, this message translates to:
  /// **'Day complete'**
  String get challengeDayCompleteRow;

  /// No description provided for @challengeRunningShort.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get challengeRunningShort;

  /// No description provided for @challengeTodayShort.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get challengeTodayShort;

  /// No description provided for @challengeDayRunning.
  ///
  /// In en, this message translates to:
  /// **'day {day} running'**
  String challengeDayRunning(int day);

  /// No description provided for @challengeShortIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar'**
  String get challengeShortIstighfar;

  /// No description provided for @challengeShortDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood'**
  String get challengeShortDurood;

  /// No description provided for @challengeShortThreeQuls.
  ///
  /// In en, this message translates to:
  /// **'3 Quls'**
  String get challengeShortThreeQuls;

  /// No description provided for @challengeShortAjirni.
  ///
  /// In en, this message translates to:
  /// **'Ajirni'**
  String get challengeShortAjirni;

  /// No description provided for @challengeShortBismillah.
  ///
  /// In en, this message translates to:
  /// **'Bismillah'**
  String get challengeShortBismillah;

  /// No description provided for @challengeShortHasbiyallah.
  ///
  /// In en, this message translates to:
  /// **'Hasbiyallah'**
  String get challengeShortHasbiyallah;

  /// No description provided for @challengePerDay.
  ///
  /// In en, this message translates to:
  /// **'at least {count} times a day, as many as you like'**
  String challengePerDay(int count);

  /// No description provided for @challengePerMorningEvening.
  ///
  /// In en, this message translates to:
  /// **'{count} times morning and evening'**
  String challengePerMorningEvening(int count);

  /// No description provided for @challengeAfterFivePrayers.
  ///
  /// In en, this message translates to:
  /// **'After the five daily prayers'**
  String get challengeAfterFivePrayers;

  /// No description provided for @challengeHandleLabel.
  ///
  /// In en, this message translates to:
  /// **'Your name on the leaderboard'**
  String get challengeHandleLabel;

  /// No description provided for @challengeHandleHelper.
  ///
  /// In en, this message translates to:
  /// **'3-20 characters: letters, digits, _ and . (not your email)'**
  String get challengeHandleHelper;

  /// No description provided for @challengeHandleEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write a name'**
  String get challengeHandleEmpty;

  /// No description provided for @challengeHandleInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 20 characters: letters, digits, _ and . only'**
  String get challengeHandleInvalid;

  /// No description provided for @challengeHandleTaken.
  ///
  /// In en, this message translates to:
  /// **'Someone already has this name. Names must be unique, try another one.'**
  String get challengeHandleTaken;

  /// No description provided for @challengeHandleOffline.
  ///
  /// In en, this message translates to:
  /// **'Checking the name needs the internet. Check your connection and try again.'**
  String get challengeHandleOffline;

  /// No description provided for @challengeTabMine.
  ///
  /// In en, this message translates to:
  /// **'My record'**
  String get challengeTabMine;

  /// No description provided for @challengeTabLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get challengeTabLeaderboard;

  /// No description provided for @challengeLeaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Amal Challenge Week 1'**
  String get challengeLeaderboardTitle;

  /// No description provided for @challengeLeaderboardSummary.
  ///
  /// In en, this message translates to:
  /// **'{done}/{days} days complete · {total} dhikr in all'**
  String challengeLeaderboardSummary(int done, int days, int total);

  /// No description provided for @challengeLeaderboardRank.
  ///
  /// In en, this message translates to:
  /// **'#{rank}'**
  String challengeLeaderboardRank(int rank);

  /// No description provided for @challengeLeaderboardYou.
  ///
  /// In en, this message translates to:
  /// **'you'**
  String get challengeLeaderboardYou;

  /// No description provided for @challengeLeaderboardYourRank.
  ///
  /// In en, this message translates to:
  /// **'Your place: #{rank}'**
  String challengeLeaderboardYourRank(int rank);

  /// No description provided for @challengeLeaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one here yet.'**
  String get challengeLeaderboardEmpty;

  /// No description provided for @challengeLeaderboardError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the leaderboard. Check your internet and try again.'**
  String get challengeLeaderboardError;

  /// No description provided for @challengeLeaderboardRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get challengeLeaderboardRetry;

  /// No description provided for @challengeLeaderboardNote.
  ///
  /// In en, this message translates to:
  /// **'Ranked by complete days, then by all dhikr. Counts reach it a few seconds after you count; pull down to refresh.'**
  String get challengeLeaderboardNote;

  /// No description provided for @challengeLbDayStatus.
  ///
  /// In en, this message translates to:
  /// **'Day {day} today · {left} days left'**
  String challengeLbDayStatus(int day, int left);

  /// No description provided for @challengeLbLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day today'**
  String get challengeLbLastDay;

  /// No description provided for @challengeLbStartsOn.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String challengeLbStartsOn(String date);

  /// No description provided for @challengeLbEnded.
  ///
  /// In en, this message translates to:
  /// **'The challenge is over'**
  String get challengeLbEnded;

  /// No description provided for @challengeLbPeople.
  ///
  /// In en, this message translates to:
  /// **'taking part'**
  String get challengeLbPeople;

  /// No description provided for @challengeLbNoMissPeople.
  ///
  /// In en, this message translates to:
  /// **'missed no day'**
  String get challengeLbNoMissPeople;

  /// No description provided for @challengeLbTotalDhikr.
  ///
  /// In en, this message translates to:
  /// **'dhikr in all'**
  String get challengeLbTotalDhikr;

  /// No description provided for @challengeLbFilterAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone · {count}'**
  String challengeLbFilterAll(int count);

  /// No description provided for @challengeLbFilterNoMiss.
  ///
  /// In en, this message translates to:
  /// **'No day missed'**
  String get challengeLbFilterNoMiss;

  /// No description provided for @challengeLbSearch.
  ///
  /// In en, this message translates to:
  /// **'Search a name'**
  String get challengeLbSearch;

  /// No description provided for @challengeLbSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get challengeLbSearchClear;

  /// No description provided for @challengeLbNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No one found'**
  String get challengeLbNoMatch;

  /// No description provided for @challengeLbDays.
  ///
  /// In en, this message translates to:
  /// **'{done}/{days} days'**
  String challengeLbDays(int done, int days);

  /// No description provided for @challengeLbRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to} of {total}'**
  String challengeLbRange(int from, int to, int total);

  /// No description provided for @challengeLbRangeOpen.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to}'**
  String challengeLbRangeOpen(int from, int to);

  /// No description provided for @challengeLbPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String challengeLbPage(int page);

  /// No description provided for @challengeLbPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get challengeLbPrevious;

  /// No description provided for @challengeLbNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get challengeLbNext;

  /// No description provided for @challengeLbOrderNote.
  ///
  /// In en, this message translates to:
  /// **'More complete days first; on a tie, more dhikr. Pull down to refresh.'**
  String get challengeLbOrderNote;

  /// No description provided for @challengeLbMeTitle.
  ///
  /// In en, this message translates to:
  /// **'You · {handle}'**
  String challengeLbMeTitle(String handle);

  /// No description provided for @challengeLbMeLine.
  ///
  /// In en, this message translates to:
  /// **'{done}/{days} days · {total} dhikr'**
  String challengeLbMeLine(int done, int days, int total);

  /// No description provided for @challengeLbMeHint.
  ///
  /// In en, this message translates to:
  /// **'~#{rank} if you complete today'**
  String challengeLbMeHint(int rank);

  /// No description provided for @challengeLbShowMe.
  ///
  /// In en, this message translates to:
  /// **'Show me'**
  String get challengeLbShowMe;

  /// No description provided for @challengeLbRank.
  ///
  /// In en, this message translates to:
  /// **'#{rank}'**
  String challengeLbRank(int rank);

  /// No description provided for @dhikrTapTimeOver.
  ///
  /// In en, this message translates to:
  /// **'This dhikr\'s times are over today'**
  String get dhikrTapTimeOver;

  /// No description provided for @dhikrGateFrom.
  ///
  /// In en, this message translates to:
  /// **'Counts from {clock}'**
  String dhikrGateFrom(String clock);

  /// No description provided for @dhikrGateOver.
  ///
  /// In en, this message translates to:
  /// **'Time over · {done}/{target}'**
  String dhikrGateOver(String done, String target);

  /// No description provided for @dhikrGateOverShort.
  ///
  /// In en, this message translates to:
  /// **'Time over'**
  String get dhikrGateOverShort;

  /// No description provided for @dhikrGateAllDone.
  ///
  /// In en, this message translates to:
  /// **'All of today\'s times done'**
  String get dhikrGateAllDone;

  /// No description provided for @dhikrMarkDone.
  ///
  /// In en, this message translates to:
  /// **'I did it'**
  String get dhikrMarkDone;

  /// No description provided for @dhikrMarkDoneHint.
  ///
  /// In en, this message translates to:
  /// **'Read it without the phone? Mark the whole count at once.'**
  String get dhikrMarkDoneHint;

  /// No description provided for @dhikrSessionNotYet.
  ///
  /// In en, this message translates to:
  /// **'{time} starts at {clock}. You can count then; for now you can read.'**
  String dhikrSessionNotYet(String time, String clock);

  /// No description provided for @dhikrSessionOver.
  ///
  /// In en, this message translates to:
  /// **'{time} is over. Read it without the phone? Tap “I did it”.'**
  String dhikrSessionOver(String time);

  /// No description provided for @dhikrSessionClosed.
  ///
  /// In en, this message translates to:
  /// **'{time} is over; it can no longer be changed.'**
  String dhikrSessionClosed(String time);

  /// No description provided for @dhikrRulesTooltip.
  ///
  /// In en, this message translates to:
  /// **'How dhikr is counted'**
  String get dhikrRulesTooltip;

  /// No description provided for @dhikrRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'How dhikr is counted'**
  String get dhikrRulesTitle;

  /// No description provided for @dhikrRulesIntro.
  ///
  /// In en, this message translates to:
  /// **'One rule everywhere: the Dhikr page, the routine and the widget. Wherever you count, it adds to the same count.'**
  String get dhikrRulesIntro;

  /// No description provided for @dhikrRuleTimedTitle.
  ///
  /// In en, this message translates to:
  /// **'Dhikr of a time'**
  String get dhikrRuleTimedTitle;

  /// No description provided for @dhikrRuleTimedBody.
  ///
  /// In en, this message translates to:
  /// **'A dhikr set for a time (after Fajr, after Maghrib…) is counted only while that time runs. Its card shows only that time\'s count, e.g. 3/7.'**
  String get dhikrRuleTimedBody;

  /// No description provided for @dhikrRuleEarlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Before its time'**
  String get dhikrRuleEarlyTitle;

  /// No description provided for @dhikrRuleEarlyBody.
  ///
  /// In en, this message translates to:
  /// **'The + button stays grey and says when counting opens, e.g. “Counts from 5:41 PM”.'**
  String get dhikrRuleEarlyBody;

  /// No description provided for @dhikrRuleLateTitle.
  ///
  /// In en, this message translates to:
  /// **'After its time'**
  String get dhikrRuleLateTitle;

  /// No description provided for @dhikrRuleLateBody.
  ///
  /// In en, this message translates to:
  /// **'It is no longer counted. If you read it without the phone at hand, tap “I did it” on its card until midnight that day: the whole count is marked at once.'**
  String get dhikrRuleLateBody;

  /// No description provided for @dhikrRuleAnytimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Anytime dhikr'**
  String get dhikrRuleAnytimeTitle;

  /// No description provided for @dhikrRuleAnytimeBody.
  ///
  /// In en, this message translates to:
  /// **'Durood, Istighfar or any dhikr without a time can be counted all day. To count a dhikr all day, edit it and remove its times.'**
  String get dhikrRuleAnytimeBody;

  /// No description provided for @dhikrRulePastTitle.
  ///
  /// In en, this message translates to:
  /// **'Earlier days'**
  String get dhikrRulePastTitle;

  /// No description provided for @dhikrRulePastBody.
  ///
  /// In en, this message translates to:
  /// **'A time\'s dhikr of an earlier day can no longer be changed.'**
  String get dhikrRulePastBody;

  /// No description provided for @dhikrRuleReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar reminders'**
  String get dhikrRuleReminderTitle;

  /// No description provided for @dhikrRuleReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Durood and Istighfar reminders are on from the start, every 30 minutes. Tap \"Recited\" on the notification or \"+\" on the card: both count on the same card, all day. How often, how many and until when can all be changed from \"Reminder\" in the card\'s menu, or in Settings. So there is no need to make your own dhikr for these two.'**
  String get dhikrRuleReminderBody;

  /// No description provided for @dhikrReminderScheduleNote.
  ///
  /// In en, this message translates to:
  /// **'Every {interval}, {count} each'**
  String dhikrReminderScheduleNote(String interval, String count);

  /// No description provided for @dhikrAddDuroodHint.
  ///
  /// In en, this message translates to:
  /// **'No need to add Durood or Istighfar yourself. Their reminders are on from the start (every 30 minutes), and the first \"Recited\" puts their card on the Dhikr page. How often and how many can be changed.'**
  String get dhikrAddDuroodHint;

  /// No description provided for @dhikrAddDuroodHintAction.
  ///
  /// In en, this message translates to:
  /// **'Reminder settings'**
  String get dhikrAddDuroodHintAction;

  /// No description provided for @challengeRulesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Challenge rules'**
  String get challengeRulesTooltip;

  /// No description provided for @challengeRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Challenge rules'**
  String get challengeRulesTitle;

  /// No description provided for @challengeRulesIntro.
  ///
  /// In en, this message translates to:
  /// **'Complete each day\'s amal, {days} days in a row.'**
  String challengeRulesIntro(String days);

  /// No description provided for @challengeRuleDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get challengeRuleDatesTitle;

  /// No description provided for @challengeRuleDatesBody.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}, {days} days in a row. You can do the amal before it starts too, to get used to it; the challenge record and the leaderboard start on {from}.'**
  String challengeRuleDatesBody(String from, String to, String days);

  /// No description provided for @challengeRuleDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Each day\'s amal'**
  String get challengeRuleDailyTitle;

  /// No description provided for @challengeRuleCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'A complete day'**
  String get challengeRuleCompleteTitle;

  /// No description provided for @challengeRuleCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'A day is complete when every dhikr reaches its target: the “Day complete” row gets a tick. If even one is left, the day is not complete.'**
  String get challengeRuleCompleteBody;

  /// No description provided for @challengeRuleTimesTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening dhikr'**
  String get challengeRuleTimesTitle;

  /// No description provided for @challengeRuleTimesBody.
  ///
  /// In en, this message translates to:
  /// **'These are counted only within their time, after Fajr and after Maghrib, not before or after it. Read them without the phone at hand? Tap “I did it” on the card until midnight that day to mark the whole count. Istighfar and Durood count at any time of the day.'**
  String get challengeRuleTimesBody;

  /// No description provided for @challengeRuleBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get challengeRuleBoardTitle;

  /// No description provided for @challengeRuleBoardBody.
  ///
  /// In en, this message translates to:
  /// **'More complete days come first; on a tie, the total dhikr decides. Counts reach the leaderboard a few seconds after you count; this needs the internet.'**
  String get challengeRuleBoardBody;

  /// No description provided for @challengeRuleNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get challengeRuleNameTitle;

  /// No description provided for @challengeRuleNameBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone sees the name you chose and your counts on the leaderboard. Nobody sees your email.'**
  String get challengeRuleNameBody;

  /// No description provided for @challengeRuleHonestyTitle.
  ///
  /// In en, this message translates to:
  /// **'Intention'**
  String get challengeRuleHonestyTitle;

  /// No description provided for @challengeRuleHonestyBody.
  ///
  /// In en, this message translates to:
  /// **'The app only keeps what you count; it cannot check what was read. Count honestly, for the pleasure of Allah.'**
  String get challengeRuleHonestyBody;

  /// No description provided for @challengeCardBadge.
  ///
  /// In en, this message translates to:
  /// **'Amal challenge'**
  String get challengeCardBadge;

  /// No description provided for @challengeCardLocked.
  ///
  /// In en, this message translates to:
  /// **'This is an amal challenge card. Its count and times can\'t be changed until the challenge ends.'**
  String get challengeCardLocked;

  /// No description provided for @challengeCardNoRemove.
  ///
  /// In en, this message translates to:
  /// **'This is an amal challenge card. You can remove it after the challenge ends on 16 December.'**
  String get challengeCardNoRemove;

  /// No description provided for @challengeTodayDhikrButton.
  ///
  /// In en, this message translates to:
  /// **'Today\'s dhikr'**
  String get challengeTodayDhikrButton;

  /// No description provided for @challengeTodayDhikrTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s challenge dhikr'**
  String get challengeTodayDhikrTitle;

  /// No description provided for @challengeTodayDhikrHint.
  ///
  /// In en, this message translates to:
  /// **'The 4 morning/evening dhikr count only in the times after Fajr and after Maghrib. Once a time is over, tap \"I did it\" until midnight. Istighfar and Durood: all day, as many as you like.'**
  String get challengeTodayDhikrHint;

  /// No description provided for @challengeTodayDhikrEmpty.
  ///
  /// In en, this message translates to:
  /// **'The challenge\'s cards aren\'t here yet. Open this again in a moment.'**
  String get challengeTodayDhikrEmpty;

  /// No description provided for @challengeRuleCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Which cards count'**
  String get challengeRuleCardsTitle;

  /// No description provided for @challengeRuleCardsBody.
  ///
  /// In en, this message translates to:
  /// **'Only the 6 cards added when you joined count; they say \"Amal challenge\". Other cards you made yourself are not counted.\n• Istighfar and Durood: 100 completes the day, and you can keep counting as many as you like. \"Recited\" on the Durood/Istighfar reminder adds to these cards too.\n• The 4 morning and evening dhikr: each time has a fixed count (20 in the morning, 20 in the evening); more is not counted.'**
  String get challengeRuleCardsBody;

  /// No description provided for @appUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'A new update is here'**
  String get appUpdateTitle;

  /// No description provided for @appUpdateBody.
  ///
  /// In en, this message translates to:
  /// **'A new version of the app is available. Update now so everything works as it should.'**
  String get appUpdateBody;

  /// No description provided for @appUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get appUpdateNow;

  /// No description provided for @appUpdateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get appUpdateLater;

  /// No description provided for @alarmGuardSection.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get alarmGuardSection;

  /// No description provided for @alarmGuardTitle.
  ///
  /// In en, this message translates to:
  /// **'Strict alarm'**
  String get alarmGuardTitle;

  /// No description provided for @alarmGuardSwitch.
  ///
  /// In en, this message translates to:
  /// **'Strict alarm protection'**
  String get alarmGuardSwitch;

  /// No description provided for @alarmGuardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A ringing alarm can\'t be escaped before its mission is done'**
  String get alarmGuardSubtitle;

  /// No description provided for @alarmGuardWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'While an alarm with a mission rings'**
  String get alarmGuardWhatTitle;

  /// No description provided for @alarmGuardWhatReboot.
  ///
  /// In en, this message translates to:
  /// **'Turning the phone off or restarting it doesn\'t help: the alarm rings again as soon as the phone is on and unlocked (up to 3 hours late).'**
  String get alarmGuardWhatReboot;

  /// No description provided for @alarmGuardWhatVolume.
  ///
  /// In en, this message translates to:
  /// **'The volume can\'t be turned down. The alarm stays at least at 80 % and your volume comes back afterwards.'**
  String get alarmGuardWhatVolume;

  /// No description provided for @alarmGuardWhatPower.
  ///
  /// In en, this message translates to:
  /// **'The power menu closes at once, so the phone can\'t be turned off from it (needs the accessibility permission).'**
  String get alarmGuardWhatPower;

  /// No description provided for @alarmGuardWhatUninstall.
  ///
  /// In en, this message translates to:
  /// **'The app can\'t be uninstalled or force stopped, and its pages in Settings close (needs device admin and accessibility).'**
  String get alarmGuardWhatUninstall;

  /// No description provided for @alarmGuardLimits.
  ///
  /// In en, this message translates to:
  /// **'Only alarms with a mission are protected, and at most for 30 minutes after one starts. No app can stop a forced restart (holding power and volume) or safe mode; the alarm then rings again when the phone is back on. Emergency calls always work from the lock screen.'**
  String get alarmGuardLimits;

  /// No description provided for @alarmGuardAccessibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Power menu and settings guard'**
  String get alarmGuardAccessibilityTitle;

  /// No description provided for @alarmGuardAccessibilityNeed.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Amal Tracker strict alarm and content filter” under Accessibility'**
  String get alarmGuardAccessibilityNeed;

  /// No description provided for @alarmGuardAdminTitle.
  ///
  /// In en, this message translates to:
  /// **'Block uninstall'**
  String get alarmGuardAdminTitle;

  /// No description provided for @alarmGuardAdminNeed.
  ///
  /// In en, this message translates to:
  /// **'Optional: turn on device admin'**
  String get alarmGuardAdminNeed;

  /// No description provided for @alarmGuardAdminRemove.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get alarmGuardAdminRemove;

  /// No description provided for @alarmGuardMissingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} permission(s) missing'**
  String alarmGuardMissingCount(String count);

  /// No description provided for @alarmGuardDisclosureTitle.
  ///
  /// In en, this message translates to:
  /// **'Accessibility for strict alarm'**
  String get alarmGuardDisclosureTitle;

  /// No description provided for @alarmGuardDisclosureBody.
  ///
  /// In en, this message translates to:
  /// **'Amal Tracker uses Android\'s accessibility service only for strict alarm protection, and only while an alarm with a mission is ringing (at most 30 minutes).\n\nThen it:\n• closes the power menu,\n• closes this app\'s pages in Settings (app info, force stop, uninstall), any uninstall dialog for this app and the screen lock prompt for turning off its device admin,\n• ignores the volume keys,\nand shows the alarm again.\n\nTo recognise those screens it reads only the titles and button texts of the power menu, Settings, the package installer and the home screen\'s dialogs. For this it does not read other apps, and nothing is saved or sent anywhere. (The content filter uses the same service only if you turn it on, and explains it there.)\n\nYou can turn it off any time here or in Android\'s Accessibility settings.'**
  String get alarmGuardDisclosureBody;

  /// No description provided for @alarmGuardDisclosureAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and continue'**
  String get alarmGuardDisclosureAgree;

  /// No description provided for @alarmGuardDisclosureDecline.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get alarmGuardDisclosureDecline;

  /// No description provided for @contentFilterSection.
  ///
  /// In en, this message translates to:
  /// **'Protection'**
  String get contentFilterSection;

  /// No description provided for @contentFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Content filter'**
  String get contentFilterTitle;

  /// No description provided for @contentFilterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blocks adult sites, forces SafeSearch, limits short videos'**
  String get contentFilterSubtitle;

  /// No description provided for @contentFilterIntro.
  ///
  /// In en, this message translates to:
  /// **'Free, and it runs on your phone. Only website names (DNS) go through the filter: a family DNS service (Cloudflare for Families, with CleanBrowsing as a backup) blocks adult and harmful sites, and Google, Bing and YouTube are kept in their safe modes. All your other internet traffic goes out as before, so nothing gets slower.'**
  String get contentFilterIntro;

  /// No description provided for @contentFilterDnsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Block adult sites'**
  String get contentFilterDnsSwitch;

  /// No description provided for @contentFilterDnsHint.
  ///
  /// In en, this message translates to:
  /// **'Works in every browser and app'**
  String get contentFilterDnsHint;

  /// No description provided for @contentFilterSafeSearch.
  ///
  /// In en, this message translates to:
  /// **'SafeSearch on Google, Bing and DuckDuckGo'**
  String get contentFilterSafeSearch;

  /// No description provided for @contentFilterYoutubeTitle.
  ///
  /// In en, this message translates to:
  /// **'YouTube Restricted Mode'**
  String get contentFilterYoutubeTitle;

  /// No description provided for @contentFilterYoutubeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get contentFilterYoutubeOff;

  /// No description provided for @contentFilterYoutubeModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get contentFilterYoutubeModerate;

  /// No description provided for @contentFilterYoutubeStrict.
  ///
  /// In en, this message translates to:
  /// **'Strict'**
  String get contentFilterYoutubeStrict;

  /// No description provided for @contentFilterYoutubeHint.
  ///
  /// In en, this message translates to:
  /// **'Moderate hides most mature videos; lectures and lessons still play. Strict hides much more, also many ordinary videos.'**
  String get contentFilterYoutubeHint;

  /// No description provided for @contentFilterShortsTitle.
  ///
  /// In en, this message translates to:
  /// **'Short videos'**
  String get contentFilterShortsTitle;

  /// No description provided for @contentFilterShortsHint.
  ///
  /// In en, this message translates to:
  /// **'YouTube Shorts, Instagram Reels, TikTok, Likee, Snack Video'**
  String get contentFilterShortsHint;

  /// No description provided for @contentFilterShortsOff.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get contentFilterShortsOff;

  /// No description provided for @contentFilterShortsBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get contentFilterShortsBlock;

  /// No description provided for @contentFilterShortsLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit'**
  String get contentFilterShortsLimit;

  /// No description provided for @contentFilterShortsMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min a day'**
  String contentFilterShortsMinutes(String minutes);

  /// No description provided for @contentFilterShortsToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {minutes} min'**
  String contentFilterShortsToday(String minutes);

  /// No description provided for @contentFilterKeywords.
  ///
  /// In en, this message translates to:
  /// **'Block searches with bad words'**
  String get contentFilterKeywords;

  /// No description provided for @contentFilterKeywordsHint.
  ///
  /// In en, this message translates to:
  /// **'In Chrome, Samsung Internet, Firefox, Opera, Edge, Brave and others, in Bangla and English'**
  String get contentFilterKeywordsHint;

  /// No description provided for @contentFilterNeedsAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Short videos and searches need the accessibility permission below.'**
  String get contentFilterNeedsAccessibility;

  /// No description provided for @contentFilterAccessibilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get contentFilterAccessibilityTitle;

  /// No description provided for @contentFilterAccessibilityNeed.
  ///
  /// In en, this message translates to:
  /// **'Turn on “Amal Tracker strict alarm and content filter” under Accessibility'**
  String get contentFilterAccessibilityNeed;

  /// No description provided for @contentFilterStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get contentFilterStatusTitle;

  /// No description provided for @contentFilterRunning.
  ///
  /// In en, this message translates to:
  /// **'The filter is running'**
  String get contentFilterRunning;

  /// No description provided for @contentFilterStopped.
  ///
  /// In en, this message translates to:
  /// **'The filter is not running. Tap to start it again.'**
  String get contentFilterStopped;

  /// No description provided for @contentFilterOtherVpn.
  ///
  /// In en, this message translates to:
  /// **'Another VPN is on, so the filter stopped. Only one VPN can run at a time.'**
  String get contentFilterOtherVpn;

  /// No description provided for @contentFilterSelfTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The filter stopped by itself: the internet did not work with it on this phone. Tap to try again.'**
  String get contentFilterSelfTestFailed;

  /// No description provided for @contentFilterSelfTestToast.
  ///
  /// In en, this message translates to:
  /// **'Content filter stopped: the internet did not work with it on this phone.'**
  String get contentFilterSelfTestToast;

  /// No description provided for @contentFilterBlockedToday.
  ///
  /// In en, this message translates to:
  /// **'Blocked today: {count}'**
  String contentFilterBlockedToday(String count);

  /// No description provided for @contentFilterAlwaysOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep it on after a restart'**
  String get contentFilterAlwaysOnTitle;

  /// No description provided for @contentFilterAlwaysOnBody.
  ///
  /// In en, this message translates to:
  /// **'In Android\'s VPN settings, tap the gear next to Amal Tracker and turn on “Always-on VPN”. Then Android starts the filter by itself.'**
  String get contentFilterAlwaysOnBody;

  /// No description provided for @contentFilterOpenVpnSettings.
  ///
  /// In en, this message translates to:
  /// **'Open VPN settings'**
  String get contentFilterOpenVpnSettings;

  /// No description provided for @contentFilterPrivateDnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Extra layer: Private DNS'**
  String get contentFilterPrivateDnsTitle;

  /// No description provided for @contentFilterPrivateDnsBody.
  ///
  /// In en, this message translates to:
  /// **'Android can filter by itself too, even without this app. In Settings → Network & internet (on Samsung: Connections → More connection settings) → Private DNS, choose “Private DNS provider hostname” and enter:'**
  String get contentFilterPrivateDnsBody;

  /// No description provided for @contentFilterPrivateDnsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get contentFilterPrivateDnsCopy;

  /// No description provided for @contentFilterPrivateDnsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get contentFilterPrivateDnsCopied;

  /// No description provided for @contentFilterPrivateDnsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get contentFilterPrivateDnsOpen;

  /// No description provided for @contentFilterPrivateDnsFamily.
  ///
  /// In en, this message translates to:
  /// **'Private DNS: a family filter is set'**
  String get contentFilterPrivateDnsFamily;

  /// No description provided for @contentFilterPrivateDnsOther.
  ///
  /// In en, this message translates to:
  /// **'Private DNS is set to another server ({host}). It is used instead of the filter; enter the host above or set Private DNS to Automatic.'**
  String contentFilterPrivateDnsOther(String host);

  /// No description provided for @contentFilterHardHint.
  ///
  /// In en, this message translates to:
  /// **'Hard (with a mentor): this app\'s pages in Settings, its uninstall and other VPN prompts stay closed. Turning anything off waits 5 minutes first, and your mentor sees it.'**
  String get contentFilterHardHint;

  /// No description provided for @contentFilterLimits.
  ///
  /// In en, this message translates to:
  /// **'No filter catches everything, and a determined person can still get around it (safe mode, another phone). It is a strong help, not a guarantee.'**
  String get contentFilterLimits;

  /// No description provided for @contentFilterVpnDisclosureTitle.
  ///
  /// In en, this message translates to:
  /// **'About the VPN'**
  String get contentFilterVpnDisclosureTitle;

  /// No description provided for @contentFilterVpnDisclosureBody.
  ///
  /// In en, this message translates to:
  /// **'Android will ask you to let Amal Tracker set up a VPN. It is a filter on this phone, not a server: only website names (DNS questions) go through it, on to a family DNS service (Cloudflare for Families, CleanBrowsing). The rest of your traffic is not touched, read or sent anywhere, and no ads are blocked or changed. Only a count of blocked names per day stays on the phone.\n\nOnly one VPN can run at a time.'**
  String get contentFilterVpnDisclosureBody;

  /// No description provided for @contentFilterA11yDisclosureTitle.
  ///
  /// In en, this message translates to:
  /// **'Accessibility for the content filter'**
  String get contentFilterA11yDisclosureTitle;

  /// No description provided for @contentFilterA11yDisclosureBody.
  ///
  /// In en, this message translates to:
  /// **'To close short videos and blocked searches, Amal Tracker uses Android\'s accessibility service (the same one as strict alarm). It then:\n• looks for the short video screen (by its id) in YouTube, Instagram and TikTok-like apps, and closes it or counts its minutes,\n• reads the address bar of browsers and closes a page whose address or search has a blocked word,\n• in hard mode with a mentor, closes this app\'s pages in Settings and other VPN prompts.\n\nIt reads nothing else. It keeps only today\'s short video minutes and a count of blocked pages on the phone, and sends nothing anywhere. You can turn it off any time here or in Android\'s Accessibility settings.'**
  String get contentFilterA11yDisclosureBody;

  /// No description provided for @contentFilterVpnDenied.
  ///
  /// In en, this message translates to:
  /// **'The VPN was not allowed, so the filter stays off.'**
  String get contentFilterVpnDenied;

  /// No description provided for @contentFilterChannel.
  ///
  /// In en, this message translates to:
  /// **'Content filter'**
  String get contentFilterChannel;

  /// No description provided for @contentFilterNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Content filter is on'**
  String get contentFilterNotificationTitle;

  /// No description provided for @contentFilterNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Adult sites are blocked and SafeSearch is on.'**
  String get contentFilterNotificationBody;

  /// No description provided for @contentFilterSessionName.
  ///
  /// In en, this message translates to:
  /// **'Amal Tracker filter'**
  String get contentFilterSessionName;

  /// No description provided for @contentFilterShortsBlockedToast.
  ///
  /// In en, this message translates to:
  /// **'Short videos are off in Amal Tracker.'**
  String get contentFilterShortsBlockedToast;

  /// No description provided for @contentFilterShortsLimitToast.
  ///
  /// In en, this message translates to:
  /// **'Today\'s short video time is used up.'**
  String get contentFilterShortsLimitToast;

  /// No description provided for @contentFilterKeywordToast.
  ///
  /// In en, this message translates to:
  /// **'The content filter blocked this search.'**
  String get contentFilterKeywordToast;

  /// No description provided for @mentorAlertFilterOff.
  ///
  /// In en, this message translates to:
  /// **'Turned the content filter off'**
  String get mentorAlertFilterOff;

  /// No description provided for @settingsPrayerTrackingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The prayer page, widgets and reminders follow this'**
  String get settingsPrayerTrackingSubtitle;

  /// No description provided for @settingsHowToUseTitle.
  ///
  /// In en, this message translates to:
  /// **'How to use'**
  String get settingsHowToUseTitle;

  /// No description provided for @settingsHowToUseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Video guides and the full guide on our website'**
  String get settingsHowToUseSubtitle;

  /// No description provided for @locksPermissionsAllGiven.
  ///
  /// In en, this message translates to:
  /// **'Both permissions are given'**
  String get locksPermissionsAllGiven;

  /// No description provided for @reminderMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get reminderMoreOptions;

  /// No description provided for @reminderMoreOptionsAlarmHint.
  ///
  /// In en, this message translates to:
  /// **'Snooze, ringtone, mission, your own message'**
  String get reminderMoreOptionsAlarmHint;

  /// No description provided for @reminderMoreOptionsAlarmOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Snooze, ringtone, mission'**
  String get reminderMoreOptionsAlarmOnlyHint;

  /// No description provided for @reminderMoreOptionsMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Your own message'**
  String get reminderMoreOptionsMessageHint;

  /// No description provided for @quickActionsArrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get quickActionsArrange;

  /// No description provided for @quickActionsArrangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrange quick actions'**
  String get quickActionsArrangeTitle;

  /// No description provided for @quickActionsArrangeHint.
  ///
  /// In en, this message translates to:
  /// **'Turn each one on or off, drag to change the order.'**
  String get quickActionsArrangeHint;

  /// No description provided for @quickActionsArrangeReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get quickActionsArrangeReset;

  /// No description provided for @quickActionsArrangeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get quickActionsArrangeDone;

  /// No description provided for @quickFocusLabel.
  ///
  /// In en, this message translates to:
  /// **'Focus timer'**
  String get quickFocusLabel;

  /// No description provided for @quickKazaLabel.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get quickKazaLabel;

  /// No description provided for @quickJamaatLabel.
  ///
  /// In en, this message translates to:
  /// **'Jamaat times'**
  String get quickJamaatLabel;

  /// No description provided for @quickReadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Quran & reading'**
  String get quickReadingLabel;

  /// No description provided for @quickStatusLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String quickStatusLeft(int count);

  /// No description provided for @quickStatusAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done'**
  String get quickStatusAllDone;

  /// No description provided for @quickStatusNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get quickStatusNothing;

  /// No description provided for @quickStatusOn.
  ///
  /// In en, this message translates to:
  /// **'{count} on'**
  String quickStatusOn(int count);

  /// No description provided for @quickStatusWritten.
  ///
  /// In en, this message translates to:
  /// **'Written today'**
  String get quickStatusWritten;

  /// No description provided for @quickStatusNotWritten.
  ///
  /// In en, this message translates to:
  /// **'Not yet today'**
  String get quickStatusNotWritten;

  /// No description provided for @quickStatusToday.
  ///
  /// In en, this message translates to:
  /// **'Today {percent}%'**
  String quickStatusToday(int percent);

  /// No description provided for @quickStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get quickStatusRunning;

  /// No description provided for @quickStatusMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min today'**
  String quickStatusMinutes(int minutes);

  /// No description provided for @quickStatusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get quickStatusStart;

  /// No description provided for @quickStatusKaza.
  ///
  /// In en, this message translates to:
  /// **'Missed prayers'**
  String get quickStatusKaza;

  /// No description provided for @quickStatusJamaatSet.
  ///
  /// In en, this message translates to:
  /// **'{count} set'**
  String quickStatusJamaatSet(int count);

  /// No description provided for @quickStatusJamaatNone.
  ///
  /// In en, this message translates to:
  /// **'Set times'**
  String get quickStatusJamaatNone;

  /// No description provided for @quickStatusDua.
  ///
  /// In en, this message translates to:
  /// **'Daily duas'**
  String get quickStatusDua;

  /// No description provided for @quickStatusFriends.
  ///
  /// In en, this message translates to:
  /// **'Together'**
  String get quickStatusFriends;

  /// No description provided for @dhikrCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar'**
  String get dhikrCardTitle;

  /// No description provided for @dhikrCardToday.
  ///
  /// In en, this message translates to:
  /// **'Today {count}/{target}'**
  String dhikrCardToday(int count, int target);

  /// No description provided for @dhikrCardTodayCount.
  ///
  /// In en, this message translates to:
  /// **'Today {count}'**
  String dhikrCardTodayCount(int count);

  /// No description provided for @dhikrCardOff.
  ///
  /// In en, this message translates to:
  /// **'Reminders off'**
  String get dhikrCardOff;

  /// No description provided for @dhikrCardPausedToday.
  ///
  /// In en, this message translates to:
  /// **'Off for today'**
  String get dhikrCardPausedToday;

  /// No description provided for @dhikrCardDurood.
  ///
  /// In en, this message translates to:
  /// **'Durood +{count}'**
  String dhikrCardDurood(int count);

  /// No description provided for @dhikrCardIstighfar.
  ///
  /// In en, this message translates to:
  /// **'Istighfar +{count}'**
  String dhikrCardIstighfar(int count);

  /// No description provided for @dhikrCardAdded.
  ///
  /// In en, this message translates to:
  /// **'+{count} added'**
  String dhikrCardAdded(int count);

  /// No description provided for @dhikrCardNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Could not add'**
  String get dhikrCardNotAdded;

  /// No description provided for @dhikrCardSwitch.
  ///
  /// In en, this message translates to:
  /// **'Durood & Istighfar reminders'**
  String get dhikrCardSwitch;

  /// No description provided for @morePageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every part of the app in one place'**
  String get morePageSubtitle;

  /// No description provided for @moreGroupWorship.
  ///
  /// In en, this message translates to:
  /// **'Worship'**
  String get moreGroupWorship;

  /// No description provided for @moreGroupDay.
  ///
  /// In en, this message translates to:
  /// **'Plan the day'**
  String get moreGroupDay;

  /// No description provided for @moreGroupProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress & friends'**
  String get moreGroupProgress;

  /// No description provided for @moreGuestName.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get moreGuestName;

  /// No description provided for @moreGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to keep a backup'**
  String get moreGuestHint;

  /// No description provided for @moreProfileHint.
  ///
  /// In en, this message translates to:
  /// **'Profile & sync'**
  String get moreProfileHint;

  /// No description provided for @quickStatusReading.
  ///
  /// In en, this message translates to:
  /// **'Today\'s reading'**
  String get quickStatusReading;

  /// No description provided for @quickFriendsLabel.
  ///
  /// In en, this message translates to:
  /// **'With friends'**
  String get quickFriendsLabel;

  /// No description provided for @statsTakbirUlaStreak.
  ///
  /// In en, this message translates to:
  /// **'{days}/{goal} days in a row'**
  String statsTakbirUlaStreak(String days, String goal);

  /// No description provided for @statsTakbirUlaPrayers.
  ///
  /// In en, this message translates to:
  /// **'{count}/{total} prayers with takbir-e-ula'**
  String statsTakbirUlaPrayers(String count, String total);

  /// No description provided for @statsTakbirUlaFullDays.
  ///
  /// In en, this message translates to:
  /// **'All five on {days} of {total} days'**
  String statsTakbirUlaFullDays(String days, String total);

  /// No description provided for @quranSurahsTab.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get quranSurahsTab;

  /// No description provided for @quranJuzTab.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get quranJuzTab;

  /// No description provided for @quranBookmarksTab.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get quranBookmarksTab;

  /// No description provided for @quranSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Surah, 2:255, page 302, an Arabic word or words of the meaning (e.g. patience)'**
  String get quranSearchHint;

  /// No description provided for @quranContinueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get quranContinueReading;

  /// No description provided for @quranStartReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading the Quran'**
  String get quranStartReading;

  /// No description provided for @quranStartReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Start from Al-Fatihah. Next time it opens where you stopped.'**
  String get quranStartReadingHint;

  /// No description provided for @quranSurahAyah.
  ///
  /// In en, this message translates to:
  /// **'{surah}, ayah {ayah}'**
  String quranSurahAyah(String surah, String ayah);

  /// No description provided for @quranSurahName.
  ///
  /// In en, this message translates to:
  /// **'Surah {name}'**
  String quranSurahName(String name);

  /// No description provided for @quranAyahCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs'**
  String quranAyahCount(String count);

  /// No description provided for @quranMakki.
  ///
  /// In en, this message translates to:
  /// **'Makki'**
  String get quranMakki;

  /// No description provided for @quranMadani.
  ///
  /// In en, this message translates to:
  /// **'Madani'**
  String get quranMadani;

  /// No description provided for @quranJuzNumber.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String quranJuzNumber(String number);

  /// No description provided for @quranPageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String quranPageNumber(String number);

  /// No description provided for @quranHizbNumber.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}'**
  String quranHizbNumber(String number);

  /// No description provided for @quranHizbQuarter.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}, {fraction}'**
  String quranHizbQuarter(String number, String fraction);

  /// No description provided for @quranJuzStart.
  ///
  /// In en, this message translates to:
  /// **'Starts at {surah} {ayah}'**
  String quranJuzStart(String surah, String ayah);

  /// No description provided for @quranGoToPage.
  ///
  /// In en, this message translates to:
  /// **'Go to page'**
  String get quranGoToPage;

  /// No description provided for @quranGoToPageHint.
  ///
  /// In en, this message translates to:
  /// **'1 to 604'**
  String get quranGoToPageHint;

  /// No description provided for @quranOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get quranOpen;

  /// No description provided for @quranInvalidPage.
  ///
  /// In en, this message translates to:
  /// **'Enter a page from 1 to 604.'**
  String get quranInvalidPage;

  /// No description provided for @quranSajdaHint.
  ///
  /// In en, this message translates to:
  /// **'Sajda ayah'**
  String get quranSajdaHint;

  /// No description provided for @quranBookmarkAdd.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get quranBookmarkAdd;

  /// No description provided for @quranBookmarkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get quranBookmarkRemove;

  /// No description provided for @quranBookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked'**
  String get quranBookmarkAdded;

  /// No description provided for @quranBookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get quranBookmarkRemoved;

  /// No description provided for @quranBookmarkEdit.
  ///
  /// In en, this message translates to:
  /// **'Name and colour'**
  String get quranBookmarkEdit;

  /// No description provided for @quranBookmarkLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get quranBookmarkLabelHint;

  /// No description provided for @quranBookmarksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. Long-press an ayah to bookmark it.'**
  String get quranBookmarksEmpty;

  /// No description provided for @quranCopyAyah.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get quranCopyAyah;

  /// No description provided for @quranCopied.
  ///
  /// In en, this message translates to:
  /// **'Ayah copied'**
  String get quranCopied;

  /// No description provided for @quranCopySource.
  ///
  /// In en, this message translates to:
  /// **'Source: Tanzil.net'**
  String get quranCopySource;

  /// No description provided for @quranReaderSettings.
  ///
  /// In en, this message translates to:
  /// **'Reading settings'**
  String get quranReaderSettings;

  /// No description provided for @quranReaderFontNote.
  ///
  /// In en, this message translates to:
  /// **'These apply to the Quran only. Dua pages follow Settings, Text & reading.'**
  String get quranReaderFontNote;

  /// No description provided for @quranPreviousSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous surah'**
  String get quranPreviousSurah;

  /// No description provided for @quranNextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get quranNextSurah;

  /// No description provided for @quranAcknowledgements.
  ///
  /// In en, this message translates to:
  /// **'Acknowledgements'**
  String get quranAcknowledgements;

  /// No description provided for @quranAcknowledgementsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where the Quran text and fonts come from'**
  String get quranAcknowledgementsSubtitle;

  /// No description provided for @quranAckTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Quran text: Tanzil Project'**
  String get quranAckTextTitle;

  /// No description provided for @quranAckTextBody.
  ///
  /// In en, this message translates to:
  /// **'The Arabic text (Uthmani) and its data (surahs, juz, hizb, ruku, the 604 pages of the Madani mushaf and the sajdas) are from the Tanzil Project. The text is kept exactly as published; nothing in it has been changed.'**
  String get quranAckTextBody;

  /// No description provided for @quranAckOpenTanzil.
  ///
  /// In en, this message translates to:
  /// **'Open tanzil.net'**
  String get quranAckOpenTanzil;

  /// No description provided for @quranAckNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Tanzil\'s notice, as in the file'**
  String get quranAckNoticeTitle;

  /// No description provided for @quranAckDisplayNote.
  ///
  /// In en, this message translates to:
  /// **'Each font is given the text in the form it draws correctly (for example the standing fatha on the letter). Only what is drawn changes; the stored text stays exactly as Tanzil\'s.'**
  String get quranAckDisplayNote;

  /// No description provided for @quranAckFontsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get quranAckFontsTitle;

  /// No description provided for @quranAckFontHafs.
  ///
  /// In en, this message translates to:
  /// **'KFGQPC Hafs: King Fahd Glorious Quran Printing Complex. Free to use, copy and share; not to be sold or changed.'**
  String get quranAckFontHafs;

  /// No description provided for @quranAckFontOfl.
  ///
  /// In en, this message translates to:
  /// **'Amiri Quran, Scheherazade New and Noto Naskh Arabic: SIL Open Font License.'**
  String get quranAckFontOfl;

  /// No description provided for @quranAckFontNoorehuda.
  ///
  /// In en, this message translates to:
  /// **'Noorehuda: noorehidayat.org, free to share with the app.'**
  String get quranAckFontNoorehuda;

  /// No description provided for @quranNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get quranNoResults;

  /// No description provided for @quranSearchAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs with this word ({count})'**
  String quranSearchAyahs(String count);

  /// No description provided for @quranSearchShowingFirst.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {count}.'**
  String quranSearchShowingFirst(String count);

  /// No description provided for @quranSearchOpenAyah.
  ///
  /// In en, this message translates to:
  /// **'Open {ref}'**
  String quranSearchOpenAyah(String ref);

  /// No description provided for @quranLoadError.
  ///
  /// In en, this message translates to:
  /// **'The Quran text could not be opened.'**
  String get quranLoadError;

  /// No description provided for @quranTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranTryAgain;

  /// No description provided for @quranJuzPage.
  ///
  /// In en, this message translates to:
  /// **'Juz {juz} · Page {page}'**
  String quranJuzPage(String juz, String page);

  /// No description provided for @quranAyahNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Ayah {number}'**
  String quranAyahNumberLabel(String number);

  /// No description provided for @quranFractionQuarter.
  ///
  /// In en, this message translates to:
  /// **'¼'**
  String get quranFractionQuarter;

  /// No description provided for @quranFractionHalf.
  ///
  /// In en, this message translates to:
  /// **'½'**
  String get quranFractionHalf;

  /// No description provided for @quranFractionThreeQuarters.
  ///
  /// In en, this message translates to:
  /// **'¾'**
  String get quranFractionThreeQuarters;

  /// No description provided for @quranRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'{surah}, ayahs {from}–{to}'**
  String quranRangeLabel(String surah, String from, String to);

  /// No description provided for @quranSearchOpenRange.
  ///
  /// In en, this message translates to:
  /// **'Read {range}'**
  String quranSearchOpenRange(String range);

  /// No description provided for @quranRangeDone.
  ///
  /// In en, this message translates to:
  /// **'You have read this part'**
  String get quranRangeDone;

  /// No description provided for @quranRangeContinue.
  ///
  /// In en, this message translates to:
  /// **'Keep reading from the next ayah'**
  String get quranRangeContinue;

  /// No description provided for @quranRangeWholeSurah.
  ///
  /// In en, this message translates to:
  /// **'Read the whole surah'**
  String get quranRangeWholeSurah;

  /// No description provided for @quranHomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read the whole Quran in Arabic'**
  String get quranHomeSubtitle;

  /// No description provided for @quranFontKitab.
  ///
  /// In en, this message translates to:
  /// **'Kitab'**
  String get quranFontKitab;

  /// No description provided for @quranAckFontKitab.
  ///
  /// In en, this message translates to:
  /// **'Kitab: Quran Academy (github.com/quranacademy/kitab-font), based on SIL\'s Scheherazade. SIL Open Font License 1.1.'**
  String get quranAckFontKitab;

  /// No description provided for @quranStoryMode.
  ///
  /// In en, this message translates to:
  /// **'Story mode'**
  String get quranStoryMode;

  /// No description provided for @quranSearchStoryRange.
  ///
  /// In en, this message translates to:
  /// **'Read {range} one ayah at a time'**
  String quranSearchStoryRange(String range);

  /// No description provided for @quranStoryHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up or tap for the next ayah'**
  String get quranStoryHint;

  /// No description provided for @quranStoryPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get quranStoryPrevious;

  /// No description provided for @quranStoryNext.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get quranStoryNext;

  /// No description provided for @quranStoryNextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next: {surah}'**
  String quranStoryNextSurah(String surah);

  /// No description provided for @quranStoryAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get quranStoryAgain;

  /// No description provided for @quranStoryClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get quranStoryClose;

  /// No description provided for @duaStoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Search: {query}'**
  String duaStoryTitle(String query);

  /// No description provided for @duaStoryHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up for the next dua'**
  String get duaStoryHint;

  /// No description provided for @duaStoryDone.
  ///
  /// In en, this message translates to:
  /// **'You have seen every dua found'**
  String get duaStoryDone;

  /// No description provided for @duaStoryBack.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get duaStoryBack;

  /// No description provided for @quranPageMode.
  ///
  /// In en, this message translates to:
  /// **'Page view'**
  String get quranPageMode;

  /// No description provided for @quranAyahByAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah by ayah'**
  String get quranAyahByAyah;

  /// No description provided for @quranPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String quranPageOf(String page, String total);

  /// No description provided for @quranFocusLine.
  ///
  /// In en, this message translates to:
  /// **'Mark the ayah I\'m reading'**
  String get quranFocusLine;

  /// No description provided for @quranFocusLineHint.
  ///
  /// In en, this message translates to:
  /// **'A light tint on the ayah at the top, so you don\'t lose your place.'**
  String get quranFocusLineHint;

  /// No description provided for @quranKeepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get quranKeepScreenOn;

  /// No description provided for @quranKeepScreenOnHint.
  ///
  /// In en, this message translates to:
  /// **'The screen won\'t turn off while the Quran is open.'**
  String get quranKeepScreenOnHint;

  /// No description provided for @quranShareImage.
  ///
  /// In en, this message translates to:
  /// **'Share as picture'**
  String get quranShareImage;

  /// No description provided for @quranShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get quranShare;

  /// No description provided for @quranShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the picture. Please try again.'**
  String get quranShareFailed;

  /// No description provided for @quranShareFooter.
  ///
  /// In en, this message translates to:
  /// **'Quran text: Tanzil.net · {app}'**
  String quranShareFooter(String app);

  /// No description provided for @quranTimeLeftSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah: about {minutes} min left'**
  String quranTimeLeftSurah(String minutes);

  /// No description provided for @quranTimeLeftJuz.
  ///
  /// In en, this message translates to:
  /// **'juz: about {minutes} min'**
  String quranTimeLeftJuz(String minutes);

  /// No description provided for @quranTimeLeftRange.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} min to the end of this part'**
  String quranTimeLeftRange(String minutes);

  /// No description provided for @quranGoBack.
  ///
  /// In en, this message translates to:
  /// **'Back to {place}'**
  String quranGoBack(String place);

  /// No description provided for @partnerAccessWhatSees.
  ///
  /// In en, this message translates to:
  /// **'What will {name} see of you?'**
  String partnerAccessWhatSees(String name);

  /// No description provided for @partnerAccessWhatYouShow.
  ///
  /// In en, this message translates to:
  /// **'What will you show {name}?'**
  String partnerAccessWhatYouShow(String name);

  /// No description provided for @partnerAccessSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get partnerAccessSummary;

  /// No description provided for @partnerAccessSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Like now: %, streak, calendar'**
  String get partnerAccessSummaryHint;

  /// No description provided for @partnerAccessFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get partnerAccessFull;

  /// No description provided for @partnerAccessFullHint.
  ///
  /// In en, this message translates to:
  /// **'Day by day, the parts you choose'**
  String get partnerAccessFullHint;

  /// No description provided for @partnerAccessPartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Which parts'**
  String get partnerAccessPartsTitle;

  /// No description provided for @partnerAccessSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get partnerAccessSelectAll;

  /// No description provided for @partnerScopePrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer (each waqt)'**
  String get partnerScopePrayer;

  /// No description provided for @partnerScopeJamaat.
  ///
  /// In en, this message translates to:
  /// **'Jamaat and takbir-e-ula'**
  String get partnerScopeJamaat;

  /// No description provided for @partnerScopeSunnah.
  ///
  /// In en, this message translates to:
  /// **'Sunnah and witr'**
  String get partnerScopeSunnah;

  /// No description provided for @partnerScopeAmal.
  ///
  /// In en, this message translates to:
  /// **'Daily amal'**
  String get partnerScopeAmal;

  /// No description provided for @partnerScopeDhikr.
  ///
  /// In en, this message translates to:
  /// **'Dhikr'**
  String get partnerScopeDhikr;

  /// No description provided for @partnerScopeReading.
  ///
  /// In en, this message translates to:
  /// **'Quran and reading'**
  String get partnerScopeReading;

  /// No description provided for @partnerScopeKaza.
  ///
  /// In en, this message translates to:
  /// **'Kaza'**
  String get partnerScopeKaza;

  /// No description provided for @partnerScopeRoutine.
  ///
  /// In en, this message translates to:
  /// **'Planner and routine'**
  String get partnerScopeRoutine;

  /// No description provided for @partnerScopeGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals and focus'**
  String get partnerScopeGoals;

  /// No description provided for @partnerAccessPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get partnerAccessPrivateTitle;

  /// No description provided for @partnerScopeMood.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah mood and tomorrow\'s niyyah'**
  String get partnerScopeMood;

  /// No description provided for @partnerScopeMoodHint.
  ///
  /// In en, this message translates to:
  /// **'Asks once more when turned on'**
  String get partnerScopeMoodHint;

  /// No description provided for @partnerAccessMoodConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Show mood and niyyah?'**
  String get partnerAccessMoodConfirmTitle;

  /// No description provided for @partnerAccessMoodConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will see your muhasabah mood and tomorrow\'s niyyah. Your notes are never shared.'**
  String partnerAccessMoodConfirmBody(String name);

  /// No description provided for @partnerAccessMoodConfirmYes.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get partnerAccessMoodConfirmYes;

  /// No description provided for @partnerAccessNever.
  ///
  /// In en, this message translates to:
  /// **'Never shared: gunah record · muhasabah notes · location · settings · lock codes'**
  String get partnerAccessNever;

  /// No description provided for @partnerAccessOldDays.
  ///
  /// In en, this message translates to:
  /// **'Earlier days'**
  String get partnerAccessOldDays;

  /// No description provided for @partnerAccessFromToday.
  ///
  /// In en, this message translates to:
  /// **'From today'**
  String get partnerAccessFromToday;

  /// No description provided for @partnerAccessAllPast.
  ///
  /// In en, this message translates to:
  /// **'Earlier too'**
  String get partnerAccessAllPast;

  /// No description provided for @partnerAccessHowLong.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get partnerAccessHowLong;

  /// No description provided for @partnerAccess7Days.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get partnerAccess7Days;

  /// No description provided for @partnerAccess30Days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get partnerAccess30Days;

  /// No description provided for @partnerAccessUntilStopped.
  ///
  /// In en, this message translates to:
  /// **'Until I stop it'**
  String get partnerAccessUntilStopped;

  /// No description provided for @partnerAccessPickParts.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one part'**
  String get partnerAccessPickParts;

  /// No description provided for @partnerAccessDefaultNote.
  ///
  /// In en, this message translates to:
  /// **'\"Summary\" is picked to start with. \"Full\" opens the list of parts, all unticked.'**
  String get partnerAccessDefaultNote;

  /// No description provided for @partnerAccessConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Send the request to {name}?'**
  String partnerAccessConfirmTitle(String name);

  /// No description provided for @partnerAccessConfirmAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept {name}\'s request?'**
  String partnerAccessConfirmAcceptTitle(String name);

  /// No description provided for @partnerAccessConfirmChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change what {name} sees?'**
  String partnerAccessConfirmChangeTitle(String name);

  /// No description provided for @partnerAccessConfirmLead.
  ///
  /// In en, this message translates to:
  /// **'{name} will see these, day by day:'**
  String partnerAccessConfirmLead(String name);

  /// No description provided for @partnerAccessConfirmLeadOnAccept.
  ///
  /// In en, this message translates to:
  /// **'Once {name} accepts, they will see these, day by day:'**
  String partnerAccessConfirmLeadOnAccept(String name);

  /// No description provided for @partnerAccessConfirmFromDay.
  ///
  /// In en, this message translates to:
  /// **'From today ({date}), not earlier days'**
  String partnerAccessConfirmFromDay(String date);

  /// No description provided for @partnerAccessConfirmAllDays.
  ///
  /// In en, this message translates to:
  /// **'Earlier days too'**
  String get partnerAccessConfirmAllDays;

  /// No description provided for @partnerAccessConfirmUntil.
  ///
  /// In en, this message translates to:
  /// **'Until you stop it'**
  String get partnerAccessConfirmUntil;

  /// No description provided for @partnerAccessConfirmForDays.
  ///
  /// In en, this message translates to:
  /// **'For {days} days, then summary again'**
  String partnerAccessConfirmForDays(String days);

  /// No description provided for @partnerAccessConfirmMoodOn.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah mood and niyyah: shown'**
  String get partnerAccessConfirmMoodOn;

  /// No description provided for @partnerAccessConfirmMoodOff.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah mood and niyyah: not shown'**
  String get partnerAccessConfirmMoodOff;

  /// No description provided for @partnerAccessConfirmSummary.
  ///
  /// In en, this message translates to:
  /// **'{name} will see only the summary: %, streak, calendar.'**
  String partnerAccessConfirmSummary(String name);

  /// No description provided for @partnerAccessConfirmFoot.
  ///
  /// In en, this message translates to:
  /// **'Never: gunah record · muhasabah notes · location · settings · lock codes. You can stop it any time; it works at once.'**
  String get partnerAccessConfirmFoot;

  /// No description provided for @partnerAccessBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get partnerAccessBack;

  /// No description provided for @partnerAccessSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get partnerAccessSend;

  /// No description provided for @partnerAccessSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get partnerAccessSave;

  /// No description provided for @partnerAccessAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get partnerAccessAccept;

  /// No description provided for @partnerAccessSendRequest.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get partnerAccessSendRequest;

  /// No description provided for @partnerAccessAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Request to {name}'**
  String partnerAccessAddTitle(String name);

  /// No description provided for @partnerAccessFullSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Full access: what they will see'**
  String get partnerAccessFullSubtitle;

  /// No description provided for @partnerAccessSeesAll.
  ///
  /// In en, this message translates to:
  /// **'Sees all · {count} parts'**
  String partnerAccessSeesAll(String count);

  /// No description provided for @partnerAccessSeesSome.
  ///
  /// In en, this message translates to:
  /// **'Sees {count} parts'**
  String partnerAccessSeesSome(String count);

  /// No description provided for @partnerAccessSeesNothing.
  ///
  /// In en, this message translates to:
  /// **'Sees nothing'**
  String get partnerAccessSeesNothing;

  /// No description provided for @partnerAccessOffered.
  ///
  /// In en, this message translates to:
  /// **'Offered: full'**
  String get partnerAccessOffered;

  /// No description provided for @partnerAccessLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen: {time}'**
  String partnerAccessLastSeen(String time);

  /// No description provided for @partnerAccessYouShow.
  ///
  /// In en, this message translates to:
  /// **'You show: {level}'**
  String partnerAccessYouShow(String level);

  /// No description provided for @partnerAccessShowsYouAll.
  ///
  /// In en, this message translates to:
  /// **'Shows you everything'**
  String get partnerAccessShowsYouAll;

  /// No description provided for @partnerAccessShowsYouParts.
  ///
  /// In en, this message translates to:
  /// **'Shows you {count} parts'**
  String partnerAccessShowsYouParts(String count);

  /// No description provided for @partnerAccessBothSummary.
  ///
  /// In en, this message translates to:
  /// **'You both share a summary'**
  String get partnerAccessBothSummary;

  /// No description provided for @partnerAccessSeeDay.
  ///
  /// In en, this message translates to:
  /// **'See {name}\'s day'**
  String partnerAccessSeeDay(String name);

  /// No description provided for @partnerAccessSeeStats.
  ///
  /// In en, this message translates to:
  /// **'See stats'**
  String get partnerAccessSeeStats;

  /// No description provided for @partnerAccessMenu.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get partnerAccessMenu;

  /// No description provided for @partnerAccessSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s access'**
  String partnerAccessSheetTitle(String name);

  /// No description provided for @partnerAccessRowSees.
  ///
  /// In en, this message translates to:
  /// **'Sees'**
  String get partnerAccessRowSees;

  /// No description provided for @partnerAccessRowLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get partnerAccessRowLastSeen;

  /// No description provided for @partnerAccessNeverSeen.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get partnerAccessNeverSeen;

  /// No description provided for @partnerAccessRowParts.
  ///
  /// In en, this message translates to:
  /// **'Parts'**
  String get partnerAccessRowParts;

  /// No description provided for @partnerAccessPartsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of 9'**
  String partnerAccessPartsCount(String count);

  /// No description provided for @partnerAccessRowMood.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah mood and niyyah'**
  String get partnerAccessRowMood;

  /// No description provided for @partnerAccessShown.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get partnerAccessShown;

  /// No description provided for @partnerAccessNotShown.
  ///
  /// In en, this message translates to:
  /// **'Not shown'**
  String get partnerAccessNotShown;

  /// No description provided for @partnerAccessRowFrom.
  ///
  /// In en, this message translates to:
  /// **'Earlier days'**
  String get partnerAccessRowFrom;

  /// No description provided for @partnerAccessFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String partnerAccessFromDate(String date);

  /// No description provided for @partnerAccessAllDays.
  ///
  /// In en, this message translates to:
  /// **'All days'**
  String get partnerAccessAllDays;

  /// No description provided for @partnerAccessRowExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get partnerAccessRowExpiry;

  /// No description provided for @partnerAccessExpiresOn.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String partnerAccessExpiresOn(String date);

  /// No description provided for @partnerAccessChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get partnerAccessChange;

  /// No description provided for @partnerAccessHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get partnerAccessHistory;

  /// No description provided for @partnerAccessPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get partnerAccessPreview;

  /// No description provided for @partnerAccessToSummary.
  ///
  /// In en, this message translates to:
  /// **'Back to summary'**
  String get partnerAccessToSummary;

  /// No description provided for @partnerAccessStop.
  ///
  /// In en, this message translates to:
  /// **'Stop access'**
  String get partnerAccessStop;

  /// No description provided for @partnerAccessStopNote.
  ///
  /// In en, this message translates to:
  /// **'Works at once. {name} stays connected but sees nothing. To remove them fully, use \"Disconnect\" in the ⋮ menu.'**
  String partnerAccessStopNote(String name);

  /// No description provided for @partnerAccessStopConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop {name}\'s access?'**
  String partnerAccessStopConfirmTitle(String name);

  /// No description provided for @partnerAccessSummaryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Show {name} only the summary?'**
  String partnerAccessSummaryConfirmTitle(String name);

  /// No description provided for @partnerAccessSummaryConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The day details close at once. {name} keeps seeing %, streak and calendar.'**
  String partnerAccessSummaryConfirmBody(String name);

  /// No description provided for @partnerAccessGiveSummary.
  ///
  /// In en, this message translates to:
  /// **'Show the summary again'**
  String get partnerAccessGiveSummary;

  /// No description provided for @partnerAccessGiveFull.
  ///
  /// In en, this message translates to:
  /// **'Give full access'**
  String get partnerAccessGiveFull;

  /// No description provided for @partnerAccessSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get partnerAccessSaved;

  /// No description provided for @partnerAccessHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'View history'**
  String get partnerAccessHistoryTitle;

  /// No description provided for @partnerAccessHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'When {name} opened what'**
  String partnerAccessHistorySubtitle(String name);

  /// No description provided for @partnerAccessHistoryDay.
  ///
  /// In en, this message translates to:
  /// **'Day of {date}'**
  String partnerAccessHistoryDay(String date);

  /// No description provided for @partnerAccessHistoryRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String partnerAccessHistoryRange(String from, String to);

  /// No description provided for @partnerAccessHistoryGranted.
  ///
  /// In en, this message translates to:
  /// **'Full access given'**
  String get partnerAccessHistoryGranted;

  /// No description provided for @partnerAccessHistoryChanged.
  ///
  /// In en, this message translates to:
  /// **'Access changed'**
  String get partnerAccessHistoryChanged;

  /// No description provided for @partnerAccessHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'Back to summary'**
  String get partnerAccessHistorySummary;

  /// No description provided for @partnerAccessHistoryBlocked.
  ///
  /// In en, this message translates to:
  /// **'Access stopped'**
  String get partnerAccessHistoryBlocked;

  /// No description provided for @partnerAccessHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing opened yet'**
  String get partnerAccessHistoryEmpty;

  /// No description provided for @partnerAccessHistoryToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get partnerAccessHistoryToday;

  /// No description provided for @partnerAccessHistoryYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get partnerAccessHistoryYesterday;

  /// No description provided for @partnerAccessHistoryFoot.
  ///
  /// In en, this message translates to:
  /// **'Only the time and which day or week was opened are kept, for the last 30 days. Your data is not stored on {name}\'s phone.'**
  String partnerAccessHistoryFoot(String name);

  /// No description provided for @partnerAccessOffersDay.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to show you their day'**
  String partnerAccessOffersDay(String name);

  /// No description provided for @partnerAccessOfferUntilStopped.
  ///
  /// In en, this message translates to:
  /// **'until they stop it'**
  String get partnerAccessOfferUntilStopped;

  /// No description provided for @partnerAccessOfferForDays.
  ///
  /// In en, this message translates to:
  /// **'for {days} days'**
  String partnerAccessOfferForDays(String days);

  /// No description provided for @partnerAccessAcceptNote.
  ///
  /// In en, this message translates to:
  /// **'Accepting is the consent; no separate card comes. What you show is separate: even if {name} gives full, you can keep the summary.'**
  String partnerAccessAcceptNote(String name);

  /// No description provided for @partnerAccessDayTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s day'**
  String partnerAccessDayTitle(String name);

  /// No description provided for @partnerAccessReadOnly.
  ///
  /// In en, this message translates to:
  /// **'View only, can\'t be changed · updated {ago}'**
  String partnerAccessReadOnly(String ago);

  /// No description provided for @partnerAccessReadOnlyNoTime.
  ///
  /// In en, this message translates to:
  /// **'View only, can\'t be changed'**
  String get partnerAccessReadOnlyNoTime;

  /// No description provided for @partnerAccessTabDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get partnerAccessTabDay;

  /// No description provided for @partnerAccessTabWeek.
  ///
  /// In en, this message translates to:
  /// **'Week & month'**
  String get partnerAccessTabWeek;

  /// No description provided for @partnerAccessTileQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get partnerAccessTileQuran;

  /// No description provided for @partnerAccessMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String partnerAccessMinutes(String count);

  /// No description provided for @partnerAccessNotCounted.
  ///
  /// In en, this message translates to:
  /// **'Not counted'**
  String get partnerAccessNotCounted;

  /// No description provided for @partnerAccessSunnahLine.
  ///
  /// In en, this message translates to:
  /// **'Sunnah {done}/{total} rakat'**
  String partnerAccessSunnahLine(String done, String total);

  /// No description provided for @partnerAccessWitrDone.
  ///
  /// In en, this message translates to:
  /// **'Witr prayed'**
  String get partnerAccessWitrDone;

  /// No description provided for @partnerAccessWitrNotDone.
  ///
  /// In en, this message translates to:
  /// **'Witr not prayed'**
  String get partnerAccessWitrNotDone;

  /// No description provided for @partnerAccessLateMadeUp.
  ///
  /// In en, this message translates to:
  /// **'Made up later'**
  String get partnerAccessLateMadeUp;

  /// No description provided for @partnerAccessOnTimeAlone.
  ///
  /// In en, this message translates to:
  /// **'Alone, on time'**
  String get partnerAccessOnTimeAlone;

  /// No description provided for @partnerAccessHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get partnerAccessHabits;

  /// No description provided for @partnerAccessSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get partnerAccessSkipped;

  /// No description provided for @partnerAccessFocusMinutes.
  ///
  /// In en, this message translates to:
  /// **'Focus {count} min'**
  String partnerAccessFocusMinutes(String count);

  /// No description provided for @partnerAccessGoalTasks.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} tasks'**
  String partnerAccessGoalTasks(String done, String total);

  /// No description provided for @partnerAccessTodayTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks of the day'**
  String get partnerAccessTodayTasks;

  /// No description provided for @partnerAccessKazaLeft.
  ///
  /// In en, this message translates to:
  /// **'Kaza left: {count} waqt'**
  String partnerAccessKazaLeft(String count);

  /// No description provided for @partnerAccessKazaToday.
  ///
  /// In en, this message translates to:
  /// **'Made up this day: {count}'**
  String partnerAccessKazaToday(String count);

  /// No description provided for @partnerAccessMoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah'**
  String get partnerAccessMoodTitle;

  /// No description provided for @partnerAccessMoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood: {mood}'**
  String partnerAccessMoodLabel(String mood);

  /// No description provided for @partnerAccessIntentionLabel.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow\'s niyyah: {text}'**
  String partnerAccessIntentionLabel(String text);

  /// No description provided for @partnerAccessMoodNotShared.
  ///
  /// In en, this message translates to:
  /// **'Muhasabah: {name} doesn\'t share it. If turned on, only the mood and tomorrow\'s niyyah show here, never notes.'**
  String partnerAccessMoodNotShared(String name);

  /// No description provided for @partnerAccessLockedDay.
  ///
  /// In en, this message translates to:
  /// **'{date} isn\'t shared. {name} shares from {from}.'**
  String partnerAccessLockedDay(String date, String name, String from);

  /// No description provided for @partnerAccessRevoked.
  ///
  /// In en, this message translates to:
  /// **'{name} no longer shows their day in detail.'**
  String partnerAccessRevoked(String name);

  /// No description provided for @partnerAccessOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'ll see it when you\'re online.'**
  String get partnerAccessOffline;

  /// No description provided for @partnerAccessLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load. Try again.'**
  String get partnerAccessLoadError;

  /// No description provided for @partnerAccessRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get partnerAccessRetry;

  /// No description provided for @partnerAccessWeekPrayers.
  ///
  /// In en, this message translates to:
  /// **'This week\'s prayers'**
  String get partnerAccessWeekPrayers;

  /// No description provided for @partnerAccessMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Day by day this month'**
  String get partnerAccessMonthTitle;

  /// No description provided for @partnerAccessLegendNotShared.
  ///
  /// In en, this message translates to:
  /// **'Not shared'**
  String get partnerAccessLegendNotShared;

  /// No description provided for @partnerAccessThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get partnerAccessThisWeek;

  /// No description provided for @partnerAccessInARow.
  ///
  /// In en, this message translates to:
  /// **'In a row'**
  String get partnerAccessInARow;

  /// No description provided for @partnerAccessDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String partnerAccessDays(String count);

  /// No description provided for @partnerAccessInJamaat.
  ///
  /// In en, this message translates to:
  /// **'In jamaat'**
  String get partnerAccessInJamaat;

  /// No description provided for @partnerAccessPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview: {name} sees it like this'**
  String partnerAccessPreviewTitle(String name);

  /// No description provided for @partnerAccessNotSharing.
  ///
  /// In en, this message translates to:
  /// **'This friend is not sharing their day in detail.'**
  String get partnerAccessNotSharing;

  /// No description provided for @partnerAccessBlockedError.
  ///
  /// In en, this message translates to:
  /// **'This friend is not sharing anything with you now.'**
  String get partnerAccessBlockedError;

  /// No description provided for @partnerAccessNothingRecorded.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded'**
  String get partnerAccessNothingRecorded;

  /// No description provided for @partnerAccessModeFull.
  ///
  /// In en, this message translates to:
  /// **'Full / summary'**
  String get partnerAccessModeFull;

  /// No description provided for @quranHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'The Quran'**
  String get quranHomeTitle;

  /// No description provided for @quranHomeStats.
  ///
  /// In en, this message translates to:
  /// **'{surahs} surahs · {juz} juz · {pages} pages'**
  String quranHomeStats(String surahs, String juz, String pages);

  /// No description provided for @quranWhereYouStopped.
  ///
  /// In en, this message translates to:
  /// **'Where you stopped'**
  String get quranWhereYouStopped;

  /// No description provided for @quranStartHere.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get quranStartHere;

  /// No description provided for @quranSurahPercentRead.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the surah read'**
  String quranSurahPercentRead(String percent);

  /// No description provided for @quranMinutesToFinish.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} min to finish'**
  String quranMinutesToFinish(String minutes);

  /// No description provided for @quranStartNow.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get quranStartNow;

  /// No description provided for @quranDailySurahs.
  ///
  /// In en, this message translates to:
  /// **'Daily surahs'**
  String get quranDailySurahs;

  /// No description provided for @quranWhenFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get quranWhenFriday;

  /// No description provided for @quranWhenBeforeSleep.
  ///
  /// In en, this message translates to:
  /// **'Before sleep'**
  String get quranWhenBeforeSleep;

  /// No description provided for @quranWhenAfterPrayer.
  ///
  /// In en, this message translates to:
  /// **'After prayer'**
  String get quranWhenAfterPrayer;

  /// No description provided for @quranWhenAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get quranWhenAnyTime;

  /// No description provided for @quranAyatulKursi.
  ///
  /// In en, this message translates to:
  /// **'Ayat al-Kursi'**
  String get quranAyatulKursi;

  /// No description provided for @quranPagesTab.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get quranPagesTab;

  /// No description provided for @quranReadingNow.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get quranReadingNow;

  /// No description provided for @quranSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get quranSearch;

  /// No description provided for @quranStartsFrom.
  ///
  /// In en, this message translates to:
  /// **'From {place}'**
  String quranStartsFrom(String place);

  /// No description provided for @quranBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get quranBack;

  /// No description provided for @quranRukuCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rukus'**
  String quranRukuCount(String count);

  /// No description provided for @quranAyahOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} of {total}'**
  String quranAyahOfTotal(String ayah, String total);

  /// No description provided for @quranKeep.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get quranKeep;

  /// No description provided for @quranKept.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get quranKept;

  /// No description provided for @quranPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get quranPicture;

  /// No description provided for @quranCopyShort.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get quranCopyShort;

  /// No description provided for @quranMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get quranMore;

  /// No description provided for @quranThemeNote.
  ///
  /// In en, this message translates to:
  /// **'Colours come from the app\'s theme. To change them: Settings › Display.'**
  String get quranThemeNote;

  /// No description provided for @quranBookmarksEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved ayahs yet'**
  String get quranBookmarksEmptyTitle;

  /// No description provided for @quranBookmarksEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'While reading, tap an ayah and press Save. It will be kept here.'**
  String get quranBookmarksEmptyBody;

  /// No description provided for @quranLoadErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Try again. If it still doesn\'t open, close the app once and open it again.'**
  String get quranLoadErrorHint;

  /// No description provided for @quranSearchGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go straight to the ayah'**
  String get quranSearchGoTo;

  /// No description provided for @quranSearchReadPart.
  ///
  /// In en, this message translates to:
  /// **'Read this part'**
  String get quranSearchReadPart;

  /// No description provided for @quranReadIt.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get quranReadIt;

  /// No description provided for @quranSeeInStory.
  ///
  /// In en, this message translates to:
  /// **'Open in story'**
  String get quranSeeInStory;

  /// No description provided for @quranMoreMatches.
  ///
  /// In en, this message translates to:
  /// **'More matches'**
  String get quranMoreMatches;

  /// No description provided for @quranSearchTryThese.
  ///
  /// In en, this message translates to:
  /// **'You can also search like this'**
  String get quranSearchTryThese;

  /// No description provided for @quranSearchExamples.
  ///
  /// In en, this message translates to:
  /// **'Ya-Sin|18:1-10|juz 30|patience|الملك'**
  String get quranSearchExamples;

  /// No description provided for @quranPageSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe sideways to turn the page'**
  String get quranPageSwipeHint;

  /// No description provided for @quranArabicFont.
  ///
  /// In en, this message translates to:
  /// **'Arabic font'**
  String get quranArabicFont;

  /// No description provided for @quranTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get quranTextSize;

  /// No description provided for @quranTranslationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get quranTranslationsTitle;

  /// No description provided for @quranTranslationsHint.
  ///
  /// In en, this message translates to:
  /// **'Shown under each ayah. Turn all off to read the Arabic only.'**
  String get quranTranslationsHint;

  /// No description provided for @quranTranslationFrom.
  ///
  /// In en, this message translates to:
  /// **'From {source}'**
  String quranTranslationFrom(String source);

  /// No description provided for @quranAckTranslationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get quranAckTranslationsTitle;

  /// No description provided for @quranAckTranslationKhan.
  ///
  /// In en, this message translates to:
  /// **'Bangla translation of the meanings by Muhiuddin Khan, from Tanzil (tanzil.net, bn.bengali, last updated 30 April 2011). It is shown exactly as Tanzil publishes it.'**
  String get quranAckTranslationKhan;

  /// No description provided for @quranFootnotes.
  ///
  /// In en, this message translates to:
  /// **'Footnotes'**
  String get quranFootnotes;

  /// No description provided for @quranAckTranslationZakaria.
  ///
  /// In en, this message translates to:
  /// **'Bangla translation of the meanings by Dr. Abu Bakr Muhammad Zakaria, with his footnotes, from QuranEnc.com (version 1.1.1). It is shown exactly as QuranEnc publishes it.'**
  String get quranAckTranslationZakaria;

  /// No description provided for @quranWordMeanings.
  ///
  /// In en, this message translates to:
  /// **'Word by word'**
  String get quranWordMeanings;

  /// No description provided for @quranWordMeaningsSource.
  ///
  /// In en, this message translates to:
  /// **'Word meanings: QUL (Quranic Universal Library).'**
  String get quranWordMeaningsSource;

  /// No description provided for @quranWordByWordMode.
  ///
  /// In en, this message translates to:
  /// **'Word by word'**
  String get quranWordByWordMode;

  /// No description provided for @quranWordByWordModeHint.
  ///
  /// In en, this message translates to:
  /// **'Shows each word with its Bangla meaning under it.'**
  String get quranWordByWordModeHint;

  /// No description provided for @quranAckWordMeanings.
  ///
  /// In en, this message translates to:
  /// **'Bangla word-by-word meanings from QUL, the Quranic Universal Library by Tarteel (qul.tarteel.ai), shown as published. Where the source has no Bangla for a word, none is shown.'**
  String get quranAckWordMeanings;

  /// No description provided for @quranDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get quranDownloads;

  /// No description provided for @quranDownloadsHint.
  ///
  /// In en, this message translates to:
  /// **'Internet is needed only while downloading. After that it opens without internet.'**
  String get quranDownloadsHint;

  /// No description provided for @quranDownloadsTafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get quranDownloadsTafsir;

  /// No description provided for @quranVersion.
  ///
  /// In en, this message translates to:
  /// **'version {version}'**
  String quranVersion(String version);

  /// No description provided for @quranDownloadSize.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String quranDownloadSize(String size);

  /// No description provided for @quranDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get quranDownload;

  /// No description provided for @quranDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String quranDownloading(String percent);

  /// No description provided for @quranDownloaded.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get quranDownloaded;

  /// No description provided for @quranDownloadDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get quranDownloadDelete;

  /// No description provided for @quranDownloadDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String quranDownloadDeleteTitle(String name);

  /// No description provided for @quranDownloadDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It leaves this phone. You can download it again any time.'**
  String get quranDownloadDeleteBody;

  /// No description provided for @quranDownloadFailedOffline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download: no internet. Try again when you\'re connected.'**
  String get quranDownloadFailedOffline;

  /// No description provided for @quranDownloadFailedDamaged.
  ///
  /// In en, this message translates to:
  /// **'The file didn\'t arrive whole. Try again.'**
  String get quranDownloadFailedDamaged;

  /// No description provided for @quranDownloadFailedServer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download right now. Try again a little later.'**
  String get quranDownloadFailedServer;

  /// No description provided for @quranTafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get quranTafsir;

  /// No description provided for @quranTafsirNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No tafsir on this phone yet'**
  String get quranTafsirNoneTitle;

  /// No description provided for @quranTafsirNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Download one once; after that it opens without internet.'**
  String get quranTafsirNoneBody;

  /// No description provided for @quranTafsirLoadError.
  ///
  /// In en, this message translates to:
  /// **'This tafsir couldn\'t be opened. Remove it and download it again.'**
  String get quranTafsirLoadError;

  /// No description provided for @quranAckTafsirMukhtasar.
  ///
  /// In en, this message translates to:
  /// **'Tafsir: the Bangla translation of Al-Mukhtasar fi Tafsir al-Quran, from QuranEnc.com. It is downloaded as QuranEnc publishes it, unchanged.'**
  String get quranAckTafsirMukhtasar;

  /// No description provided for @quranDownloadsSettingHint.
  ///
  /// In en, this message translates to:
  /// **'Tafsir to read without internet'**
  String get quranDownloadsSettingHint;

  /// No description provided for @quranTafsirGroup.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from}–{to}, explained together'**
  String quranTafsirGroup(String from, String to);

  /// No description provided for @quranAckTafsirIbnKathir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir Ibn Kathir in Bangla (Tafsir Publication Committee), from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged; where QUL\'s file has \"(আরবি)\" in place of the Arabic, that is shown too.'**
  String get quranAckTafsirIbnKathir;

  /// No description provided for @quranAckTafsirAhsanulBayaan.
  ///
  /// In en, this message translates to:
  /// **'Tafsir Ahsanul Bayaan in Bangla (Hafiz Salahuddin Yusuf), from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged.'**
  String get quranAckTafsirAhsanulBayaan;

  /// No description provided for @quranAckTafsirZakaria.
  ///
  /// In en, this message translates to:
  /// **'Tafsir of Dr. Abu Bakr Muhammad Zakaria in Bangla, from QUL by Tarteel (qul.tarteel.ai). It is downloaded as QUL publishes it, unchanged.'**
  String get quranAckTafsirZakaria;

  /// No description provided for @quranDownloadsTranslations.
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get quranDownloadsTranslations;

  /// No description provided for @quranDownloadsHintTranslation.
  ///
  /// In en, this message translates to:
  /// **'Once downloaded, it shows up in the reader\'s settings with the other translations.'**
  String get quranDownloadsHintTranslation;

  /// No description provided for @quranAckTranslationMoreBn.
  ///
  /// In en, this message translates to:
  /// **'Four more Bangla translations (downloaded): Taisirul Quran, Sheikh Mujibur Rahman and Rawai al-Bayan from QUL by Tarteel (qul.tarteel.ai); Dr. Zohurul Hoque\'s translation from Tanzil, through fawazahmed0\'s quran-api. All four are taken from the deen-room-databases collection (gitlab.com/deen-room-databases) and downloaded unchanged.'**
  String get quranAckTranslationMoreBn;

  /// No description provided for @quranAckTranslationSaheeh.
  ///
  /// In en, this message translates to:
  /// **'English translation (downloaded): Saheeh International, from Tanzil (tanzil.net/trans), version of 24 April 2011, unchanged and with its notice.'**
  String get quranAckTranslationSaheeh;

  /// No description provided for @quranSearchMeaning.
  ///
  /// In en, this message translates to:
  /// **'Found in the translation ({count})'**
  String quranSearchMeaning(String count);

  /// No description provided for @quranShareTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation in the picture'**
  String get quranShareTranslation;

  /// No description provided for @quranShareArabicOnly.
  ///
  /// In en, this message translates to:
  /// **'Arabic only'**
  String get quranShareArabicOnly;

  /// No description provided for @quranShareTranslator.
  ///
  /// In en, this message translates to:
  /// **'Translation: {name}'**
  String quranShareTranslator(String name);

  /// No description provided for @quranReadingMode.
  ///
  /// In en, this message translates to:
  /// **'Reading style'**
  String get quranReadingMode;

  /// No description provided for @quranReadingModeHint.
  ///
  /// In en, this message translates to:
  /// **'How a surah opens from the Quran\'s home and lists.'**
  String get quranReadingModeHint;

  /// No description provided for @quranReadingModeList.
  ///
  /// In en, this message translates to:
  /// **'Ayah list'**
  String get quranReadingModeList;

  /// No description provided for @quranReadingModePage.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get quranReadingModePage;

  /// No description provided for @quranReadingModeStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get quranReadingModeStory;

  /// No description provided for @quranRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get quranRecentSearches;

  /// No description provided for @quranRecentSearchesClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get quranRecentSearchesClear;

  /// No description provided for @quranDailyRecitation.
  ///
  /// In en, this message translates to:
  /// **'Daily recitation'**
  String get quranDailyRecitation;

  /// No description provided for @quranArrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange'**
  String get quranArrange;

  /// No description provided for @quranArrangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrange daily recitation'**
  String get quranArrangeTitle;

  /// No description provided for @quranArrangeHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order, ✕ to remove.'**
  String get quranArrangeHint;

  /// No description provided for @quranArrangeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get quranArrangeAdd;

  /// No description provided for @quranArrangeOtherSurah.
  ///
  /// In en, this message translates to:
  /// **'Another surah…'**
  String get quranArrangeOtherSurah;

  /// No description provided for @quranArrangeReset.
  ///
  /// In en, this message translates to:
  /// **'Back to default'**
  String get quranArrangeReset;

  /// No description provided for @quranArrangeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing chosen yet. Add from below.'**
  String get quranArrangeEmpty;

  /// No description provided for @quranArrangeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get quranArrangeSave;

  /// No description provided for @quranRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String quranRemoveItem(String name);

  /// No description provided for @quranBaqarahLastTwo.
  ///
  /// In en, this message translates to:
  /// **'End of Al-Baqarah'**
  String get quranBaqarahLastTwo;

  /// No description provided for @quranWhenAfterIsha.
  ///
  /// In en, this message translates to:
  /// **'After Isha'**
  String get quranWhenAfterIsha;

  /// No description provided for @quranWhenNight.
  ///
  /// In en, this message translates to:
  /// **'At night'**
  String get quranWhenNight;

  /// No description provided for @quranJuzPages.
  ///
  /// In en, this message translates to:
  /// **'Pages {from}–{to}'**
  String quranJuzPages(String from, String to);

  /// No description provided for @quranPageNumberField.
  ///
  /// In en, this message translates to:
  /// **'Page number'**
  String get quranPageNumberField;

  /// No description provided for @quranGo.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get quranGo;

  /// No description provided for @quranJuzField.
  ///
  /// In en, this message translates to:
  /// **'Para'**
  String get quranJuzField;

  /// No description provided for @quranLastPage.
  ///
  /// In en, this message translates to:
  /// **'Last page {page}'**
  String quranLastPage(String page);

  /// No description provided for @quranSavedAyahs.
  ///
  /// In en, this message translates to:
  /// **'Saved ayahs'**
  String get quranSavedAyahs;

  /// No description provided for @quranSavedOn.
  ///
  /// In en, this message translates to:
  /// **'Saved: {date}'**
  String quranSavedOn(String date);

  /// No description provided for @quranPickRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick ayahs to read'**
  String get quranPickRangeTitle;

  /// No description provided for @quranFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get quranFilterReset;

  /// No description provided for @quranSurahLabel.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get quranSurahLabel;

  /// No description provided for @quranPickSurah.
  ///
  /// In en, this message translates to:
  /// **'Pick a surah'**
  String get quranPickSurah;

  /// No description provided for @quranAyahFrom.
  ///
  /// In en, this message translates to:
  /// **'From ayah'**
  String get quranAyahFrom;

  /// No description provided for @quranAyahTo.
  ///
  /// In en, this message translates to:
  /// **'To ayah'**
  String get quranAyahTo;

  /// No description provided for @quranWholeSurah.
  ///
  /// In en, this message translates to:
  /// **'Whole surah'**
  String get quranWholeSurah;

  /// No description provided for @quranFirstN.
  ///
  /// In en, this message translates to:
  /// **'First {count}'**
  String quranFirstN(String count);

  /// No description provided for @quranLastN.
  ///
  /// In en, this message translates to:
  /// **'Last {count}'**
  String quranLastN(String count);

  /// No description provided for @quranRangeIncludes.
  ///
  /// In en, this message translates to:
  /// **'Arabic, your translation, word meanings and tafsir come together.'**
  String get quranRangeIncludes;

  /// No description provided for @quranTopicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayahs by topic'**
  String get quranTopicsTitle;

  /// No description provided for @quranTopicsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From the {count} topic ayahs of Quranic duas'**
  String quranTopicsSubtitle(String count);

  /// No description provided for @quranAllTopics.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get quranAllTopics;

  /// No description provided for @quranKindAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get quranKindAll;

  /// No description provided for @quranKindDua.
  ///
  /// In en, this message translates to:
  /// **'Duas'**
  String get quranKindDua;

  /// No description provided for @quranKindMessage.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get quranKindMessage;

  /// No description provided for @quranTopicCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs by topic'**
  String quranTopicCount(String count);

  /// No description provided for @quranTopicCountIn.
  ///
  /// In en, this message translates to:
  /// **'{count} topic ayahs in {place}'**
  String quranTopicCountIn(String place, String count);

  /// No description provided for @quranTopicNone.
  ///
  /// In en, this message translates to:
  /// **'No ayah on this topic here'**
  String get quranTopicNone;

  /// No description provided for @quranShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String quranShowMore(String count);

  /// No description provided for @quranSurahPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Name or number'**
  String get quranSurahPickerSearch;

  /// No description provided for @quranAllSurahs.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String quranAllSurahs(String count);

  /// No description provided for @quranAyahPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'{surah}: pick ayahs'**
  String quranAyahPickerTitle(String surah);

  /// No description provided for @quranAyahPickStart.
  ///
  /// In en, this message translates to:
  /// **'Tap the first ayah'**
  String get quranAyahPickStart;

  /// No description provided for @quranAyahPickEnd.
  ///
  /// In en, this message translates to:
  /// **'Now tap the last ayah'**
  String get quranAyahPickEnd;

  /// No description provided for @quranAyahPickDone.
  ///
  /// In en, this message translates to:
  /// **'Picked. Tap again to start over.'**
  String get quranAyahPickDone;

  /// No description provided for @quranAyahPickConfirm.
  ///
  /// In en, this message translates to:
  /// **'Done · {count} ayahs'**
  String quranAyahPickConfirm(String count);

  /// No description provided for @quranAyahPickClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get quranAyahPickClear;

  /// No description provided for @quranAyahN.
  ///
  /// In en, this message translates to:
  /// **'Ayah {number}'**
  String quranAyahN(String number);

  /// No description provided for @quranOneAyah.
  ///
  /// In en, this message translates to:
  /// **'1 ayah'**
  String get quranOneAyah;

  /// No description provided for @quranFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Search the Quran'**
  String get quranFindTitle;

  /// No description provided for @quranFindByWord.
  ///
  /// In en, this message translates to:
  /// **'Search by word'**
  String get quranFindByWord;

  /// No description provided for @quranFindByAyah.
  ///
  /// In en, this message translates to:
  /// **'Select ayahs'**
  String get quranFindByAyah;

  /// No description provided for @quranFindHint.
  ///
  /// In en, this message translates to:
  /// **'Surah name or a word of the meaning'**
  String get quranFindHint;

  /// No description provided for @quranFindFilter.
  ///
  /// In en, this message translates to:
  /// **'Search filter'**
  String get quranFindFilter;

  /// No description provided for @quranFindClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get quranFindClear;

  /// No description provided for @quranFindRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get quranFindRecent;

  /// No description provided for @quranFindClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get quranFindClearAll;

  /// No description provided for @quranFindRemoveRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove {query}'**
  String quranFindRemoveRecent(String query);

  /// No description provided for @quranFindHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Recent searches cleared'**
  String get quranFindHistoryCleared;

  /// No description provided for @quranFindUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get quranFindUndo;

  /// No description provided for @quranFindShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get quranFindShowAll;

  /// No description provided for @quranFindShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get quranFindShowLess;

  /// No description provided for @quranFindQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick search'**
  String get quranFindQuick;

  /// No description provided for @quranFindQuickWords.
  ///
  /// In en, this message translates to:
  /// **'Patience|Repentance|Provision|Forgiveness|Prayer|Paradise|Mercy|Dua|Faith|Taqwa'**
  String get quranFindQuickWords;

  /// No description provided for @quranFindSurahMatches.
  ///
  /// In en, this message translates to:
  /// **'Surah names'**
  String get quranFindSurahMatches;

  /// No description provided for @quranFindArabicMatches.
  ///
  /// In en, this message translates to:
  /// **'In the Arabic ayahs'**
  String get quranFindArabicMatches;

  /// No description provided for @quranFindTranslationMatches.
  ///
  /// In en, this message translates to:
  /// **'In the translation'**
  String get quranFindTranslationMatches;

  /// No description provided for @quranFindDirect.
  ///
  /// In en, this message translates to:
  /// **'Go straight there'**
  String get quranFindDirect;

  /// No description provided for @quranFindCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String quranFindCount(String count);

  /// No description provided for @quranFindCountOf.
  ///
  /// In en, this message translates to:
  /// **'First {shown} of {count}'**
  String quranFindCountOf(String shown, String count);

  /// No description provided for @quranFindAyahTitle.
  ///
  /// In en, this message translates to:
  /// **'{surah} · Ayah {ayah}'**
  String quranFindAyahTitle(String surah, String ayah);

  /// No description provided for @quranFindReadWhole.
  ///
  /// In en, this message translates to:
  /// **'Read the whole ayah'**
  String get quranFindReadWhole;

  /// No description provided for @quranFindNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get quranFindNoResults;

  /// No description provided for @quranFindNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try searching with another word.'**
  String get quranFindNoResultsBody;

  /// No description provided for @quranFindRemoveFilters.
  ///
  /// In en, this message translates to:
  /// **'Remove filters'**
  String get quranFindRemoveFilters;

  /// No description provided for @quranFindLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting the translation ready…'**
  String get quranFindLoading;

  /// No description provided for @quranFindError.
  ///
  /// In en, this message translates to:
  /// **'The search could not run. Please try again.'**
  String get quranFindError;

  /// No description provided for @quranFindRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranFindRetry;

  /// No description provided for @quranFindMissingTranslation.
  ///
  /// In en, this message translates to:
  /// **'This translation is not on the phone. Download it to search in it.'**
  String get quranFindMissingTranslation;

  /// No description provided for @quranFindOpenDownloads.
  ///
  /// In en, this message translates to:
  /// **'Go to downloads'**
  String get quranFindOpenDownloads;

  /// No description provided for @quranFindSurahField.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get quranFindSurahField;

  /// No description provided for @quranFindJuzField.
  ///
  /// In en, this message translates to:
  /// **'Para'**
  String get quranFindJuzField;

  /// No description provided for @quranFindTranslatorField.
  ///
  /// In en, this message translates to:
  /// **'Translator'**
  String get quranFindTranslatorField;

  /// No description provided for @quranFindAllSurahs.
  ///
  /// In en, this message translates to:
  /// **'All surahs'**
  String get quranFindAllSurahs;

  /// No description provided for @quranFindAllJuz.
  ///
  /// In en, this message translates to:
  /// **'All paras'**
  String get quranFindAllJuz;

  /// No description provided for @quranFindExact.
  ///
  /// In en, this message translates to:
  /// **'Match whole words only'**
  String get quranFindExact;

  /// No description provided for @quranFindExactChip.
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get quranFindExactChip;

  /// No description provided for @quranFindApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get quranFindApply;

  /// No description provided for @quranFindReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get quranFindReset;

  /// No description provided for @quranFindNoOverlap.
  ///
  /// In en, this message translates to:
  /// **'{surah} is not in para {juz}. Pick another surah or para.'**
  String quranFindNoOverlap(String surah, String juz);

  /// No description provided for @quranFindMoreTranslations.
  ///
  /// In en, this message translates to:
  /// **'Download more translations'**
  String get quranFindMoreTranslations;

  /// No description provided for @quranFindRemoveFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove filter {name}'**
  String quranFindRemoveFilter(String name);

  /// No description provided for @quranFindFiltersOn.
  ///
  /// In en, this message translates to:
  /// **'Filters are on'**
  String get quranFindFiltersOn;

  /// No description provided for @quranFindPickSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get quranFindPickSurah;

  /// No description provided for @quranFindPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Type a name or number'**
  String get quranFindPickerHint;

  /// No description provided for @quranFindSelectSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get quranFindSelectSurah;

  /// No description provided for @quranFindNoSurah.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a surah'**
  String get quranFindNoSurah;

  /// No description provided for @quranFindStartAyah.
  ///
  /// In en, this message translates to:
  /// **'First ayah'**
  String get quranFindStartAyah;

  /// No description provided for @quranFindEndAyah.
  ///
  /// In en, this message translates to:
  /// **'Last ayah'**
  String get quranFindEndAyah;

  /// No description provided for @quranFindEndHint.
  ///
  /// In en, this message translates to:
  /// **'Leave the last box empty to read one ayah.'**
  String get quranFindEndHint;

  /// No description provided for @quranFindNeedSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah first.'**
  String get quranFindNeedSurah;

  /// No description provided for @quranFindNeedStart.
  ///
  /// In en, this message translates to:
  /// **'Enter the first ayah number.'**
  String get quranFindNeedStart;

  /// No description provided for @quranFindTooBig.
  ///
  /// In en, this message translates to:
  /// **'This surah has {count} ayahs.'**
  String quranFindTooBig(String count);

  /// No description provided for @quranFindZero.
  ///
  /// In en, this message translates to:
  /// **'The ayah number must be 1 or more.'**
  String get quranFindZero;

  /// No description provided for @quranFindEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The last ayah cannot be before the first.'**
  String get quranFindEndBeforeStart;

  /// No description provided for @quranFindPreviewOne.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String quranFindPreviewOne(String ayah);

  /// No description provided for @quranFindPreviewRange.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from} to {to}'**
  String quranFindPreviewRange(String from, String to);

  /// No description provided for @quranFindPreviewTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs in all'**
  String quranFindPreviewTotal(String count);

  /// No description provided for @quranFindReadOne.
  ///
  /// In en, this message translates to:
  /// **'Read this ayah'**
  String get quranFindReadOne;

  /// No description provided for @quranFindReadMany.
  ///
  /// In en, this message translates to:
  /// **'Read these ayahs'**
  String get quranFindReadMany;

  /// No description provided for @quranFindRecentRanges.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get quranFindRecentRanges;

  /// No description provided for @quranFindRangeShort.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String quranFindRangeShort(String ayah);

  /// No description provided for @quranFindRangeShortMany.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from}–{to}'**
  String quranFindRangeShortMany(String from, String to);

  /// No description provided for @quranFindSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get quranFindSelected;

  /// No description provided for @quranPickSurahOrAyah.
  ///
  /// In en, this message translates to:
  /// **'Change surah or ayah'**
  String get quranPickSurahOrAyah;

  /// No description provided for @quranPrevAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get quranPrevAyah;

  /// No description provided for @quranNextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get quranNextAyah;

  /// No description provided for @quranGoToAyah.
  ///
  /// In en, this message translates to:
  /// **'Go to an ayah'**
  String get quranGoToAyah;

  /// No description provided for @quranBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get quranBookmark;

  /// No description provided for @quranFootnotesShow.
  ///
  /// In en, this message translates to:
  /// **'Notes ({count})'**
  String quranFootnotesShow(String count);

  /// No description provided for @quranSourceVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String quranSourceVersion(String version);

  /// No description provided for @quranSourceQuranEnc.
  ///
  /// In en, this message translates to:
  /// **'Source: QuranEnc.com'**
  String get quranSourceQuranEnc;

  /// No description provided for @quranMakeImage.
  ///
  /// In en, this message translates to:
  /// **'Make image'**
  String get quranMakeImage;

  /// No description provided for @quranCopyWhat.
  ///
  /// In en, this message translates to:
  /// **'What to copy'**
  String get quranCopyWhat;

  /// No description provided for @quranCopyArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic only'**
  String get quranCopyArabic;

  /// No description provided for @quranCopyMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning only'**
  String get quranCopyMeaning;

  /// No description provided for @quranCopyBoth.
  ///
  /// In en, this message translates to:
  /// **'Arabic and meaning'**
  String get quranCopyBoth;

  /// No description provided for @quranOtherTranslations.
  ///
  /// In en, this message translates to:
  /// **'Other translations'**
  String get quranOtherTranslations;

  /// No description provided for @quranOtherTranslationsHint.
  ///
  /// In en, this message translates to:
  /// **'Only for this ayah; your reading settings stay as they are.'**
  String get quranOtherTranslationsHint;

  /// No description provided for @quranReadTafsir.
  ///
  /// In en, this message translates to:
  /// **'Read tafsir'**
  String get quranReadTafsir;

  /// No description provided for @quranTafsirPick.
  ///
  /// In en, this message translates to:
  /// **'Choose tafsir'**
  String get quranTafsirPick;

  /// No description provided for @quranTafsirReadFull.
  ///
  /// In en, this message translates to:
  /// **'Read full tafsir'**
  String get quranTafsirReadFull;

  /// No description provided for @quranAyahAndMeaning.
  ///
  /// In en, this message translates to:
  /// **'Ayah and meaning'**
  String get quranAyahAndMeaning;

  /// No description provided for @quranTafsirTextSettings.
  ///
  /// In en, this message translates to:
  /// **'Tafsir text'**
  String get quranTafsirTextSettings;

  /// No description provided for @quranLineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get quranLineSpacing;

  /// No description provided for @quranArabicLineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Arabic line spacing'**
  String get quranArabicLineSpacing;

  /// No description provided for @quranTranslationSize.
  ///
  /// In en, this message translates to:
  /// **'Translation text size'**
  String get quranTranslationSize;

  /// No description provided for @quranShowTranslations.
  ///
  /// In en, this message translates to:
  /// **'Show translations'**
  String get quranShowTranslations;

  /// No description provided for @quranPrimaryTranslation.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get quranPrimaryTranslation;

  /// No description provided for @quranMakePrimary.
  ///
  /// In en, this message translates to:
  /// **'Make primary'**
  String get quranMakePrimary;

  /// No description provided for @quranTranslationsOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order. The first one is the primary translation.'**
  String get quranTranslationsOrderHint;

  /// No description provided for @quranTafsirDownloadAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Download ({size})'**
  String quranTafsirDownloadAndOpen(String size);

  /// No description provided for @quranTafsirNotDownloadedBody.
  ///
  /// In en, this message translates to:
  /// **'Download it once to read it here, even without internet.'**
  String get quranTafsirNotDownloadedBody;

  /// No description provided for @quranTafsirOf.
  ///
  /// In en, this message translates to:
  /// **'Tafsir: {name}'**
  String quranTafsirOf(String name);

  /// No description provided for @quranResetDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get quranResetDefault;

  /// No description provided for @quranTapToShowControls.
  ///
  /// In en, this message translates to:
  /// **'Tap an empty space to show the controls'**
  String get quranTapToShowControls;

  /// No description provided for @quranFootnotesCount.
  ///
  /// In en, this message translates to:
  /// **'Footnotes ({count})'**
  String quranFootnotesCount(String count);

  /// No description provided for @quranFootnoteN.
  ///
  /// In en, this message translates to:
  /// **'Note {n}'**
  String quranFootnoteN(String n);

  /// No description provided for @quranReadFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Read full screen'**
  String get quranReadFullScreen;

  /// No description provided for @quranPrevNote.
  ///
  /// In en, this message translates to:
  /// **'Previous note'**
  String get quranPrevNote;

  /// No description provided for @quranNextNote.
  ///
  /// In en, this message translates to:
  /// **'Next note'**
  String get quranNextNote;

  /// No description provided for @quranTranslationInfo.
  ///
  /// In en, this message translates to:
  /// **'About the translation'**
  String get quranTranslationInfo;

  /// No description provided for @quranInfoTranslator.
  ///
  /// In en, this message translates to:
  /// **'Translator'**
  String get quranInfoTranslator;

  /// No description provided for @quranInfoLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get quranInfoLanguage;

  /// No description provided for @quranInfoVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get quranInfoVersion;

  /// No description provided for @quranInfoSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get quranInfoSource;

  /// No description provided for @quranInfoCredit.
  ///
  /// In en, this message translates to:
  /// **'Copyright and credit'**
  String get quranInfoCredit;

  /// No description provided for @quranInfoAuthorSource.
  ///
  /// In en, this message translates to:
  /// **'Author and about'**
  String get quranInfoAuthorSource;

  /// No description provided for @quranOpenSource.
  ///
  /// In en, this message translates to:
  /// **'View original source'**
  String get quranOpenSource;

  /// No description provided for @quranLanguageBn.
  ///
  /// In en, this message translates to:
  /// **'Bangla'**
  String get quranLanguageBn;

  /// No description provided for @quranLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get quranLanguageEn;

  /// No description provided for @quranLongTextSettings.
  ///
  /// In en, this message translates to:
  /// **'Tafsir and notes text'**
  String get quranLongTextSettings;

  /// No description provided for @quranTafsirDownloadedSection.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get quranTafsirDownloadedSection;

  /// No description provided for @quranTafsirDownloadSection.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get quranTafsirDownloadSection;

  /// No description provided for @quranTafsirSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get quranTafsirSelected;

  /// No description provided for @quranTafsirOffline.
  ///
  /// In en, this message translates to:
  /// **'Read offline'**
  String get quranTafsirOffline;

  /// No description provided for @quranTafsirDownloadingShort.
  ///
  /// In en, this message translates to:
  /// **'Downloading • {percent}%'**
  String quranTafsirDownloadingShort(String percent);

  /// No description provided for @quranNeedInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet connection needed'**
  String get quranNeedInternet;

  /// No description provided for @quranTafsirAboutSource.
  ///
  /// In en, this message translates to:
  /// **'About and source'**
  String get quranTafsirAboutSource;

  /// No description provided for @quranTafsirDeleteDownload.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get quranTafsirDeleteDownload;

  /// No description provided for @quranAyahAndTranslationShow.
  ///
  /// In en, this message translates to:
  /// **'Show ayah and translation'**
  String get quranAyahAndTranslationShow;

  /// No description provided for @quranStyleArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic only'**
  String get quranStyleArabic;

  /// No description provided for @quranStyleTranslation.
  ///
  /// In en, this message translates to:
  /// **'With meaning'**
  String get quranStyleTranslation;

  /// No description provided for @quranStyleWordByWord.
  ///
  /// In en, this message translates to:
  /// **'Word by word'**
  String get quranStyleWordByWord;

  /// No description provided for @quranSizeArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get quranSizeArabic;

  /// No description provided for @quranSizeTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get quranSizeTranslation;

  /// No description provided for @quranSizeWordMeaning.
  ///
  /// In en, this message translates to:
  /// **'Word meaning'**
  String get quranSizeWordMeaning;

  /// No description provided for @quranTranslationPick.
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get quranTranslationPick;

  /// No description provided for @quranTranslationCount.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String quranTranslationCount(Object count);

  /// No description provided for @quranWordSettings.
  ///
  /// In en, this message translates to:
  /// **'Word meaning settings'**
  String get quranWordSettings;

  /// No description provided for @quranMoreSettings.
  ///
  /// In en, this message translates to:
  /// **'More settings'**
  String get quranMoreSettings;

  /// No description provided for @quranResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get quranResetDefaults;

  /// No description provided for @quranResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset reading settings?'**
  String get quranResetTitle;

  /// No description provided for @quranResetBody.
  ///
  /// In en, this message translates to:
  /// **'Font, text sizes, reading style, word meanings and more settings go back to the start. Your picked translations, their order and downloads stay. Nothing is saved until you tap Done.'**
  String get quranResetBody;

  /// No description provided for @quranSettingsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get quranSettingsDone;

  /// No description provided for @quranSettingsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get quranSettingsApply;

  /// No description provided for @quranArabicTextSize.
  ///
  /// In en, this message translates to:
  /// **'Arabic text size'**
  String get quranArabicTextSize;

  /// No description provided for @quranSelectedTranslations.
  ///
  /// In en, this message translates to:
  /// **'Selected translations ({count})'**
  String quranSelectedTranslations(Object count);

  /// No description provided for @quranDragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get quranDragToReorder;

  /// No description provided for @quranFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get quranFilterAll;

  /// No description provided for @quranTranslationDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get quranTranslationDownloaded;

  /// No description provided for @quranTranslationInApp.
  ///
  /// In en, this message translates to:
  /// **'In the app'**
  String get quranTranslationInApp;

  /// No description provided for @quranKeepOneTranslation.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one translation.'**
  String get quranKeepOneTranslation;

  /// No description provided for @quranNoOtherTranslations.
  ///
  /// In en, this message translates to:
  /// **'No more translations in this language.'**
  String get quranNoOtherTranslations;

  /// No description provided for @quranDownloadFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get quranDownloadFailedShort;

  /// No description provided for @quranWordShowHow.
  ///
  /// In en, this message translates to:
  /// **'How to show word meanings?'**
  String get quranWordShowHow;

  /// No description provided for @quranWordAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get quranWordAlways;

  /// No description provided for @quranWordOnTap.
  ///
  /// In en, this message translates to:
  /// **'On tap'**
  String get quranWordOnTap;

  /// No description provided for @quranWordOnTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an Arabic word to show its meaning; tap again to hide it.'**
  String get quranWordOnTapHint;

  /// No description provided for @quranWordLanguage.
  ///
  /// In en, this message translates to:
  /// **'Word meaning language'**
  String get quranWordLanguage;

  /// No description provided for @quranWordLanguageOnly.
  ///
  /// In en, this message translates to:
  /// **'Only Bangla word meanings are available for now.'**
  String get quranWordLanguageOnly;

  /// No description provided for @quranWordSize.
  ///
  /// In en, this message translates to:
  /// **'Word meaning size'**
  String get quranWordSize;

  /// No description provided for @quranWordSpacing.
  ///
  /// In en, this message translates to:
  /// **'Word spacing'**
  String get quranWordSpacing;

  /// No description provided for @quranSpacingCompact.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get quranSpacingCompact;

  /// No description provided for @quranSpacingMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get quranSpacingMedium;

  /// No description provided for @quranSpacingRelaxed.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get quranSpacingRelaxed;

  /// No description provided for @quranWordFullTranslation.
  ///
  /// In en, this message translates to:
  /// **'Show full translation'**
  String get quranWordFullTranslation;

  /// No description provided for @quranAyahInfoSection.
  ///
  /// In en, this message translates to:
  /// **'Ayah info'**
  String get quranAyahInfoSection;

  /// No description provided for @quranShowAyahNumbers.
  ///
  /// In en, this message translates to:
  /// **'Ayah numbers'**
  String get quranShowAyahNumbers;

  /// No description provided for @quranShowJuzPage.
  ///
  /// In en, this message translates to:
  /// **'Juz and page numbers'**
  String get quranShowJuzPage;

  /// No description provided for @quranAyahDividers.
  ///
  /// In en, this message translates to:
  /// **'Dividers between ayahs'**
  String get quranAyahDividers;

  /// No description provided for @quranWhileReadingSection.
  ///
  /// In en, this message translates to:
  /// **'While reading'**
  String get quranWhileReadingSection;

  /// No description provided for @quranHideBarsOnScroll.
  ///
  /// In en, this message translates to:
  /// **'Hide header while scrolling'**
  String get quranHideBarsOnScroll;

  /// No description provided for @quranHideBarsOnScrollHint.
  ///
  /// In en, this message translates to:
  /// **'Scrolling down hides it; scrolling up brings it back.'**
  String get quranHideBarsOnScrollHint;

  /// No description provided for @quranKeepScreenAwake.
  ///
  /// In en, this message translates to:
  /// **'Keep screen awake'**
  String get quranKeepScreenAwake;

  /// No description provided for @quranKeepScreenAwakeHint.
  ///
  /// In en, this message translates to:
  /// **'The screen won\'t turn off while you recite. It goes back to normal when you leave the reader.'**
  String get quranKeepScreenAwakeHint;

  /// No description provided for @quranOtherSection.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get quranOtherSection;

  /// No description provided for @quranOpenSurahAs.
  ///
  /// In en, this message translates to:
  /// **'Open surahs as'**
  String get quranOpenSurahAs;

  /// No description provided for @quranPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get quranPreview;

  /// No description provided for @quranPreviewExpand.
  ///
  /// In en, this message translates to:
  /// **'Full screen preview'**
  String get quranPreviewExpand;

  /// No description provided for @quranPreviewCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse preview'**
  String get quranPreviewCollapse;

  /// No description provided for @quranBackToSettings.
  ///
  /// In en, this message translates to:
  /// **'Back to settings'**
  String get quranBackToSettings;

  /// No description provided for @quranAddToCollection.
  ///
  /// In en, this message translates to:
  /// **'Add to collection'**
  String get quranAddToCollection;

  /// No description provided for @quranChangeCollections.
  ///
  /// In en, this message translates to:
  /// **'Change collections'**
  String get quranChangeCollections;

  /// No description provided for @quranBookmarkRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the bookmark?'**
  String get quranBookmarkRemoveTitle;

  /// No description provided for @quranBookmarkRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{ayah} will leave your bookmarks.'**
  String quranBookmarkRemoveBody(String ayah);

  /// No description provided for @quranBookmarkRemoveCollections.
  ///
  /// In en, this message translates to:
  /// **'It will also leave {count} collection(s).'**
  String quranBookmarkRemoveCollections(String count);

  /// No description provided for @quranRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get quranRemove;

  /// No description provided for @quranNewCollection.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get quranNewCollection;

  /// No description provided for @quranMyCollections.
  ///
  /// In en, this message translates to:
  /// **'My collections'**
  String get quranMyCollections;

  /// No description provided for @quranCollectionAyahCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs'**
  String quranCollectionAyahCount(String count);

  /// No description provided for @quranCollectionsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String quranCollectionsSelected(String count);

  /// No description provided for @quranSaveChoice.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get quranSaveChoice;

  /// No description provided for @quranSavedToCollections.
  ///
  /// In en, this message translates to:
  /// **'Saved to {count} collection(s)'**
  String quranSavedToCollections(String count);

  /// No description provided for @quranSavedInBookmarksOnly.
  ///
  /// In en, this message translates to:
  /// **'Kept in bookmarks, in no collection'**
  String get quranSavedInBookmarksOnly;

  /// No description provided for @quranSuggestedCollectionsHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a few to start with. Only the ones you tick are made.'**
  String get quranSuggestedCollectionsHint;

  /// No description provided for @quranSuggestFavourite.
  ///
  /// In en, this message translates to:
  /// **'Favourite ayahs'**
  String get quranSuggestFavourite;

  /// No description provided for @quranSuggestMemorize.
  ///
  /// In en, this message translates to:
  /// **'To memorize'**
  String get quranSuggestMemorize;

  /// No description provided for @quranSuggestDuas.
  ///
  /// In en, this message translates to:
  /// **'Ayahs of dua'**
  String get quranSuggestDuas;

  /// No description provided for @quranSuggestReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get quranSuggestReadAgain;

  /// No description provided for @quranSuggestInspiration.
  ///
  /// In en, this message translates to:
  /// **'Inspiration'**
  String get quranSuggestInspiration;

  /// No description provided for @quranSearchCollections.
  ///
  /// In en, this message translates to:
  /// **'Search collections'**
  String get quranSearchCollections;

  /// No description provided for @quranNoCollectionMatch.
  ///
  /// In en, this message translates to:
  /// **'No collection by that name'**
  String get quranNoCollectionMatch;

  /// No description provided for @quranEditCollection.
  ///
  /// In en, this message translates to:
  /// **'Edit collection'**
  String get quranEditCollection;

  /// No description provided for @quranCollectionName.
  ///
  /// In en, this message translates to:
  /// **'Collection name'**
  String get quranCollectionName;

  /// No description provided for @quranCollectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Favourite ayahs'**
  String get quranCollectionNameHint;

  /// No description provided for @quranCollectionNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A collection with this name already exists'**
  String get quranCollectionNameTaken;

  /// No description provided for @quranCollectionIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get quranCollectionIcon;

  /// No description provided for @quranCollectionColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get quranCollectionColor;

  /// No description provided for @quranCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get quranCreate;

  /// No description provided for @quranClearText.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get quranClearText;

  /// No description provided for @quranIconFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get quranIconFolder;

  /// No description provided for @quranIconHeart.
  ///
  /// In en, this message translates to:
  /// **'Heart'**
  String get quranIconHeart;

  /// No description provided for @quranIconStar.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get quranIconStar;

  /// No description provided for @quranIconQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get quranIconQuran;

  /// No description provided for @quranIconCrescent.
  ///
  /// In en, this message translates to:
  /// **'Crescent'**
  String get quranIconCrescent;

  /// No description provided for @quranIconLeaf.
  ///
  /// In en, this message translates to:
  /// **'Leaf'**
  String get quranIconLeaf;

  /// No description provided for @quranIconBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get quranIconBookmark;

  /// No description provided for @quranColorGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get quranColorGold;

  /// No description provided for @quranColorTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get quranColorTeal;

  /// No description provided for @quranColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get quranColorBlue;

  /// No description provided for @quranColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get quranColorPurple;

  /// No description provided for @quranColorPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get quranColorPink;

  /// No description provided for @quranColorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get quranColorOrange;

  /// No description provided for @quranSavedSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved ayahs'**
  String get quranSavedSearchHint;

  /// No description provided for @quranSavedFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get quranSavedFilter;

  /// No description provided for @quranSavedFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Show only'**
  String get quranSavedFilterTitle;

  /// No description provided for @quranSavedFilterCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get quranSavedFilterCollection;

  /// No description provided for @quranSavedFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get quranSavedFilterAll;

  /// No description provided for @quranSavedFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get quranSavedFilterClear;

  /// No description provided for @quranCollectionsCard.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get quranCollectionsCard;

  /// No description provided for @quranCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count}'**
  String quranCountShort(String count);

  /// No description provided for @quranBookmarkedAyahs.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked ayahs'**
  String get quranBookmarkedAyahs;

  /// No description provided for @quranSortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get quranSortLabel;

  /// No description provided for @quranSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Recently saved'**
  String get quranSortNewest;

  /// No description provided for @quranSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get quranSortOldest;

  /// No description provided for @quranSortMushaf.
  ///
  /// In en, this message translates to:
  /// **'In surah order'**
  String get quranSortMushaf;

  /// No description provided for @quranSortRecentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get quranSortRecentlyAdded;

  /// No description provided for @quranSortUpdated.
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get quranSortUpdated;

  /// No description provided for @quranSortName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get quranSortName;

  /// No description provided for @quranSortMostAyahs.
  ///
  /// In en, this message translates to:
  /// **'Most ayahs'**
  String get quranSortMostAyahs;

  /// No description provided for @quranSortCustom.
  ///
  /// In en, this message translates to:
  /// **'My own order'**
  String get quranSortCustom;

  /// No description provided for @quranSavedNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No saved ayah matches'**
  String get quranSavedNoMatch;

  /// No description provided for @quranMoreCount.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String quranMoreCount(String count);

  /// No description provided for @quranCollectionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} collections'**
  String quranCollectionsCount(String count);

  /// No description provided for @quranLastAdded.
  ///
  /// In en, this message translates to:
  /// **'Last added • {ayah}'**
  String quranLastAdded(String ayah);

  /// No description provided for @quranCollectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ayah added yet'**
  String get quranCollectionEmpty;

  /// No description provided for @quranPinTop.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get quranPinTop;

  /// No description provided for @quranUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get quranUnpin;

  /// No description provided for @quranEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get quranEditAction;

  /// No description provided for @quranReorderAction.
  ///
  /// In en, this message translates to:
  /// **'Change order'**
  String get quranReorderAction;

  /// No description provided for @quranDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get quranDeleteAction;

  /// No description provided for @quranDeleteCollectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String quranDeleteCollectionTitle(String name);

  /// No description provided for @quranDeleteCollectionBody.
  ///
  /// In en, this message translates to:
  /// **'Only the collection goes. Its ayahs stay in your bookmarks.'**
  String get quranDeleteCollectionBody;

  /// No description provided for @quranCollectionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Collection deleted'**
  String get quranCollectionDeleted;

  /// No description provided for @quranReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order'**
  String get quranReorderHint;

  /// No description provided for @quranNoCollectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No collection yet'**
  String get quranNoCollectionsTitle;

  /// No description provided for @quranNoCollectionsBody.
  ///
  /// In en, this message translates to:
  /// **'Make a collection to keep ayahs together.'**
  String get quranNoCollectionsBody;

  /// No description provided for @quranPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get quranPinned;

  /// No description provided for @quranSearchInCollection.
  ///
  /// In en, this message translates to:
  /// **'Search in this collection'**
  String get quranSearchInCollection;

  /// No description provided for @quranAddAyahs.
  ///
  /// In en, this message translates to:
  /// **'Add ayahs'**
  String get quranAddAyahs;

  /// No description provided for @quranReadAyah.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get quranReadAyah;

  /// No description provided for @quranAddFromBookmarks.
  ///
  /// In en, this message translates to:
  /// **'From your bookmarks'**
  String get quranAddFromBookmarks;

  /// No description provided for @quranAddFromSurah.
  ///
  /// In en, this message translates to:
  /// **'Pick a surah and ayahs'**
  String get quranAddFromSurah;

  /// No description provided for @quranAddFromSearch.
  ///
  /// In en, this message translates to:
  /// **'From Quran search'**
  String get quranAddFromSearch;

  /// No description provided for @quranAddedToCollection.
  ///
  /// In en, this message translates to:
  /// **'{count} ayah(s) added'**
  String quranAddedToCollection(String count);

  /// No description provided for @quranAlreadyInCollection.
  ///
  /// In en, this message translates to:
  /// **'Already in this collection'**
  String get quranAlreadyInCollection;

  /// No description provided for @quranAddSelected.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String quranAddSelected(String count);

  /// No description provided for @quranAllBookmarksIn.
  ///
  /// In en, this message translates to:
  /// **'All your bookmarks are already in this collection'**
  String get quranAllBookmarksIn;

  /// No description provided for @quranCopyToCollection.
  ///
  /// In en, this message translates to:
  /// **'Add to another collection'**
  String get quranCopyToCollection;

  /// No description provided for @quranMoveToCollection.
  ///
  /// In en, this message translates to:
  /// **'Move to another collection'**
  String get quranMoveToCollection;

  /// No description provided for @quranRemoveFromCollection.
  ///
  /// In en, this message translates to:
  /// **'Remove from this collection'**
  String get quranRemoveFromCollection;

  /// No description provided for @quranRemovedFromCollection.
  ///
  /// In en, this message translates to:
  /// **'Removed from the collection'**
  String get quranRemovedFromCollection;

  /// No description provided for @quranMovedTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to “{name}”'**
  String quranMovedTo(String name);

  /// No description provided for @quranAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Added to “{name}”'**
  String quranAddedTo(String name);

  /// No description provided for @quranPickCollection.
  ///
  /// In en, this message translates to:
  /// **'Pick a collection'**
  String get quranPickCollection;

  /// No description provided for @quranNoOtherCollection.
  ///
  /// In en, this message translates to:
  /// **'There is no other collection yet'**
  String get quranNoOtherCollection;

  /// No description provided for @quranCollectionGone.
  ///
  /// In en, this message translates to:
  /// **'This collection is no longer here'**
  String get quranCollectionGone;

  /// No description provided for @quranAddToNamed.
  ///
  /// In en, this message translates to:
  /// **'Add to “{name}”'**
  String quranAddToNamed(String name);

  /// No description provided for @quranInCollection.
  ///
  /// In en, this message translates to:
  /// **'In the collection'**
  String get quranInCollection;

  /// No description provided for @quranCollectionCreated.
  ///
  /// In en, this message translates to:
  /// **'Collection “{name}” created'**
  String quranCollectionCreated(String name);

  /// No description provided for @quranPickedAyahs.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs picked'**
  String quranPickedAyahs(String count);

  /// No description provided for @quranCollectionManage.
  ///
  /// In en, this message translates to:
  /// **'Manage collection'**
  String get quranCollectionManage;

  /// No description provided for @quranHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get quranHighlight;

  /// No description provided for @quranHighlightPickColor.
  ///
  /// In en, this message translates to:
  /// **'Pick a colour'**
  String get quranHighlightPickColor;

  /// No description provided for @quranHighlightRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get quranHighlightRemove;

  /// No description provided for @quranHighlightSaved.
  ///
  /// In en, this message translates to:
  /// **'Highlighted'**
  String get quranHighlightSaved;

  /// No description provided for @quranHighlightRemoved.
  ///
  /// In en, this message translates to:
  /// **'Highlight removed'**
  String get quranHighlightRemoved;

  /// No description provided for @quranHighlightAction.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get quranHighlightAction;

  /// No description provided for @quranChangeHighlightColor.
  ///
  /// In en, this message translates to:
  /// **'Change colour'**
  String get quranChangeHighlightColor;

  /// No description provided for @quranColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get quranColorYellow;

  /// No description provided for @quranColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get quranColorGreen;

  /// No description provided for @quranNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal note'**
  String get quranNoteTitle;

  /// No description provided for @quranMyNote.
  ///
  /// In en, this message translates to:
  /// **'My note'**
  String get quranMyNote;

  /// No description provided for @quranNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write what this ayah teaches you, what you understood or how you will live by it…'**
  String get quranNoteHint;

  /// No description provided for @quranNotePrivate.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this note.'**
  String get quranNotePrivate;

  /// No description provided for @quranNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get quranNoteSaved;

  /// No description provided for @quranNoteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get quranNoteDeleted;

  /// No description provided for @quranWriteNote.
  ///
  /// In en, this message translates to:
  /// **'Write a note'**
  String get quranWriteNote;

  /// No description provided for @quranEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get quranEditNote;

  /// No description provided for @quranDeleteNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the note?'**
  String get quranDeleteNoteTitle;

  /// No description provided for @quranDeleteNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Your private note on this ayah will be deleted.'**
  String get quranDeleteNoteBody;

  /// No description provided for @quranDraftRestored.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved draft is back'**
  String get quranDraftRestored;

  /// No description provided for @quranShowAyahText.
  ///
  /// In en, this message translates to:
  /// **'Show the ayah'**
  String get quranShowAyahText;

  /// No description provided for @quranHideAyahText.
  ///
  /// In en, this message translates to:
  /// **'Hide the ayah'**
  String get quranHideAyahText;

  /// No description provided for @quranNoteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy note'**
  String get quranNoteCopy;

  /// No description provided for @quranNoteCopied.
  ///
  /// In en, this message translates to:
  /// **'Note copied'**
  String get quranNoteCopied;

  /// No description provided for @quranMyNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get quranMyNotes;

  /// No description provided for @quranNotesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} private notes'**
  String quranNotesCount(String count);

  /// No description provided for @quranNotesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes or surah names'**
  String get quranNotesSearchHint;

  /// No description provided for @quranSeeAyah.
  ///
  /// In en, this message translates to:
  /// **'See ayah'**
  String get quranSeeAyah;

  /// No description provided for @quranToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get quranToday;

  /// No description provided for @quranYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get quranYesterday;

  /// No description provided for @quranNotesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No note yet'**
  String get quranNotesEmptyTitle;

  /// No description provided for @quranNotesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'While reading, tap an ayah\'s ⋯ and pick \"Write a note\".'**
  String get quranNotesEmptyBody;

  /// No description provided for @quranSortRecentlyEdited.
  ///
  /// In en, this message translates to:
  /// **'Recently edited'**
  String get quranSortRecentlyEdited;

  /// No description provided for @quranMyHighlights.
  ///
  /// In en, this message translates to:
  /// **'My highlights'**
  String get quranMyHighlights;

  /// No description provided for @quranHighlightsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search surahs or ayahs'**
  String get quranHighlightsSearchHint;

  /// No description provided for @quranSortRecentlyHighlighted.
  ///
  /// In en, this message translates to:
  /// **'Recently highlighted'**
  String get quranSortRecentlyHighlighted;

  /// No description provided for @quranHighlightsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No highlight yet'**
  String get quranHighlightsEmptyTitle;

  /// No description provided for @quranHighlightsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'While reading, tap an ayah\'s ⋯ and pick \"Highlight\".'**
  String get quranHighlightsEmptyBody;

  /// No description provided for @quranHighlightsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No highlighted ayah matches'**
  String get quranHighlightsNoMatch;

  /// No description provided for @quranNotesCard.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get quranNotesCard;

  /// No description provided for @quranHighlightsCard.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get quranHighlightsCard;

  /// No description provided for @quranSavedFilterHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight colour'**
  String get quranSavedFilterHighlight;

  /// No description provided for @quranSetReminder.
  ///
  /// In en, this message translates to:
  /// **'Set a reminder'**
  String get quranSetReminder;

  /// No description provided for @quranReminderWhen.
  ///
  /// In en, this message translates to:
  /// **'When should I remind you?'**
  String get quranReminderWhen;

  /// No description provided for @quranReminderTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get quranReminderTomorrow;

  /// No description provided for @quranReminderInDays.
  ///
  /// In en, this message translates to:
  /// **'In {count} days'**
  String quranReminderInDays(String count);

  /// No description provided for @quranReminderPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get quranReminderPickDate;

  /// No description provided for @quranReminderTime.
  ///
  /// In en, this message translates to:
  /// **'At what time?'**
  String get quranReminderTime;

  /// No description provided for @quranReminderOnce.
  ///
  /// In en, this message translates to:
  /// **'Only once'**
  String get quranReminderOnce;

  /// No description provided for @quranReminderSet.
  ///
  /// In en, this message translates to:
  /// **'Set reminder'**
  String get quranReminderSet;

  /// No description provided for @quranReminderUpdate.
  ///
  /// In en, this message translates to:
  /// **'Change reminder'**
  String get quranReminderUpdate;

  /// No description provided for @quranReminderCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel reminder'**
  String get quranReminderCancel;

  /// No description provided for @quranReminderSetDone.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {when}'**
  String quranReminderSetDone(String when);

  /// No description provided for @quranReminderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Reminder cancelled'**
  String get quranReminderCancelled;

  /// No description provided for @quranReminderActive.
  ///
  /// In en, this message translates to:
  /// **'Reminder on: {when}'**
  String quranReminderActive(String when);

  /// No description provided for @quranReminderPast.
  ///
  /// In en, this message translates to:
  /// **'This time has passed. Pick a later time.'**
  String get quranReminderPast;

  /// No description provided for @quranReminderNoPermission.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for the app, so the reminder can\'t ring. Turn them on in the phone\'s settings.'**
  String get quranReminderNoPermission;

  /// No description provided for @quranReminderFailed.
  ///
  /// In en, this message translates to:
  /// **'The reminder couldn\'t be set. Please try again.'**
  String get quranReminderFailed;

  /// No description provided for @quranReminderNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'📖 Time to read the ayah again'**
  String get quranReminderNotificationTitle;

  /// No description provided for @quranReminderNotificationRef.
  ///
  /// In en, this message translates to:
  /// **'{surah} · Ayah {ayah}'**
  String quranReminderNotificationRef(String surah, String ayah);

  /// No description provided for @quranReminderNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Take a few moments to read the ayah again.'**
  String get quranReminderNotificationBody;

  /// No description provided for @quranAyahReminders.
  ///
  /// In en, this message translates to:
  /// **'Quran ayah reminders'**
  String get quranAyahReminders;

  /// No description provided for @quranReminderEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get quranReminderEdit;

  /// No description provided for @quranOpenAyah.
  ///
  /// In en, this message translates to:
  /// **'Open ayah'**
  String get quranOpenAyah;

  /// No description provided for @quranSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. What you wrote is kept on this phone.'**
  String get quranSaveFailed;

  /// No description provided for @quranHighlightChangeColor.
  ///
  /// In en, this message translates to:
  /// **'Change colour'**
  String get quranHighlightChangeColor;

  /// No description provided for @quranListenTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen to recitation'**
  String get quranListenTitle;

  /// No description provided for @quranListenEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah and ayahs'**
  String get quranListenEntryHint;

  /// No description provided for @quranListenLastSession.
  ///
  /// In en, this message translates to:
  /// **'Last listened'**
  String get quranListenLastSession;

  /// No description provided for @quranListenNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Listening now'**
  String get quranListenNowPlaying;

  /// No description provided for @quranListenFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get quranListenFinished;

  /// No description provided for @quranListenResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get quranListenResume;

  /// No description provided for @quranListenPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get quranListenPause;

  /// No description provided for @quranListenPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get quranListenPlay;

  /// No description provided for @quranListenBismillah.
  ///
  /// In en, this message translates to:
  /// **'Bismillah'**
  String get quranListenBismillah;

  /// No description provided for @quranListenNew.
  ///
  /// In en, this message translates to:
  /// **'New recitation'**
  String get quranListenNew;

  /// No description provided for @quranListenSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get quranListenSurah;

  /// No description provided for @quranListenWholeSurah.
  ///
  /// In en, this message translates to:
  /// **'Whole surah'**
  String get quranListenWholeSurah;

  /// No description provided for @quranListenAyahRange.
  ///
  /// In en, this message translates to:
  /// **'Specific ayahs'**
  String get quranListenAyahRange;

  /// No description provided for @quranListenFromAyah.
  ///
  /// In en, this message translates to:
  /// **'First ayah'**
  String get quranListenFromAyah;

  /// No description provided for @quranListenToAyah.
  ///
  /// In en, this message translates to:
  /// **'Last ayah'**
  String get quranListenToAyah;

  /// No description provided for @quranListenRangeSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs in all · about {minutes} min'**
  String quranListenRangeSummary(String count, String minutes);

  /// No description provided for @quranListenNeedBoth.
  ///
  /// In en, this message translates to:
  /// **'Enter the first and last ayah'**
  String get quranListenNeedBoth;

  /// No description provided for @quranListenAyahLimits.
  ///
  /// In en, this message translates to:
  /// **'Ayah numbers go from 1 to {count}'**
  String quranListenAyahLimits(String count);

  /// No description provided for @quranListenOrder.
  ///
  /// In en, this message translates to:
  /// **'The first ayah can\'t come after the last'**
  String get quranListenOrder;

  /// No description provided for @quranListenReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter'**
  String get quranListenReciter;

  /// No description provided for @quranListenStart.
  ///
  /// In en, this message translates to:
  /// **'Start listening'**
  String get quranListenStart;

  /// No description provided for @quranListenDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded recitations'**
  String get quranListenDownloaded;

  /// No description provided for @quranListenCouldNotStart.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the recitation. Try again.'**
  String get quranListenCouldNotStart;

  /// No description provided for @quranAudioPickSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get quranAudioPickSurah;

  /// No description provided for @quranAudioSurahSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a surah name or number'**
  String get quranAudioSurahSearchHint;

  /// No description provided for @quranAudioFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All surahs'**
  String get quranAudioFilterAll;

  /// No description provided for @quranAudioFilterDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get quranAudioFilterDownloaded;

  /// No description provided for @quranAudioSurahComplete.
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get quranAudioSurahComplete;

  /// No description provided for @quranAudioSurahPartial.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} ayahs saved'**
  String quranAudioSurahPartial(String done, String total);

  /// No description provided for @quranAudioNoDownloads.
  ///
  /// In en, this message translates to:
  /// **'Nothing is downloaded yet for this reciter and quality.'**
  String get quranAudioNoDownloads;

  /// No description provided for @quranAudioKbps.
  ///
  /// In en, this message translates to:
  /// **'{kbps} kbps'**
  String quranAudioKbps(String kbps);

  /// No description provided for @quranAudioReciterTitle.
  ///
  /// In en, this message translates to:
  /// **'Reciter and audio quality'**
  String get quranAudioReciterTitle;

  /// No description provided for @quranAudioPickReciter.
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter'**
  String get quranAudioPickReciter;

  /// No description provided for @quranAudioSample.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get quranAudioSample;

  /// No description provided for @quranAudioSampleOf.
  ///
  /// In en, this message translates to:
  /// **'Play a sample of {reciter}'**
  String quranAudioSampleOf(String reciter);

  /// No description provided for @quranAudioSampleStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the sample'**
  String get quranAudioSampleStop;

  /// No description provided for @quranAudioSampleFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play the sample. Check the internet.'**
  String get quranAudioSampleFailed;

  /// No description provided for @quranAudioQuality.
  ///
  /// In en, this message translates to:
  /// **'Audio quality'**
  String get quranAudioQuality;

  /// No description provided for @quranAudioQualityLow.
  ///
  /// In en, this message translates to:
  /// **'Less data'**
  String get quranAudioQualityLow;

  /// No description provided for @quranAudioQualityHigh.
  ///
  /// In en, this message translates to:
  /// **'Better sound'**
  String get quranAudioQualityHigh;

  /// No description provided for @quranAudioOfflineAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} ayahs are offline'**
  String quranAudioOfflineAll(String count);

  /// No description provided for @quranAudioOfflineSome.
  ///
  /// In en, this message translates to:
  /// **'{done} of {count} ayahs are downloaded'**
  String quranAudioOfflineSome(String done, String count);

  /// No description provided for @quranAudioOfflineNone.
  ///
  /// In en, this message translates to:
  /// **'Needs the internet to listen'**
  String get quranAudioOfflineNone;

  /// No description provided for @quranAudioConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get quranAudioConfirm;

  /// No description provided for @quranPlayerPlaying.
  ///
  /// In en, this message translates to:
  /// **'Reciting'**
  String get quranPlayerPlaying;

  /// No description provided for @quranPlayerPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get quranPlayerPaused;

  /// No description provided for @quranPlayerLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get quranPlayerLoading;

  /// No description provided for @quranPlayerBuffering.
  ///
  /// In en, this message translates to:
  /// **'Fetching from the internet…'**
  String get quranPlayerBuffering;

  /// No description provided for @quranPlayerEnded.
  ///
  /// In en, this message translates to:
  /// **'Recitation finished'**
  String get quranPlayerEnded;

  /// No description provided for @quranPlayerError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play'**
  String get quranPlayerError;

  /// No description provided for @quranPlayerNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is playing now.'**
  String get quranPlayerNothing;

  /// No description provided for @quranPlayerMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get quranPlayerMinimize;

  /// No description provided for @quranPlayerDownload.
  ///
  /// In en, this message translates to:
  /// **'Download this range'**
  String get quranPlayerDownload;

  /// No description provided for @quranPlayerChangeReciter.
  ///
  /// In en, this message translates to:
  /// **'Change reciter'**
  String get quranPlayerChangeReciter;

  /// No description provided for @quranPlayerPositionOf.
  ///
  /// In en, this message translates to:
  /// **'{position} of {count}'**
  String quranPlayerPositionOf(String position, String count);

  /// No description provided for @quranPlayerPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get quranPlayerPrevious;

  /// No description provided for @quranPlayerNext.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get quranPlayerNext;

  /// No description provided for @quranPlayerRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get quranPlayerRepeat;

  /// No description provided for @quranPlayerSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get quranPlayerSpeed;

  /// No description provided for @quranPlayerTimer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get quranPlayerTimer;

  /// No description provided for @quranPlayerAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get quranPlayerAyahs;

  /// No description provided for @quranPlayerSpeedValue.
  ///
  /// In en, this message translates to:
  /// **'{speed}×'**
  String quranPlayerSpeedValue(String speed);

  /// No description provided for @quranPlayerEndOfRange.
  ///
  /// In en, this message translates to:
  /// **'End of range'**
  String get quranPlayerEndOfRange;

  /// No description provided for @quranPlayerSeek.
  ///
  /// In en, this message translates to:
  /// **'Position in the ayah'**
  String get quranPlayerSeek;

  /// No description provided for @quranPlayerReciterFailed.
  ///
  /// In en, this message translates to:
  /// **'That recording can\'t be played. The reciter wasn\'t changed.'**
  String get quranPlayerReciterFailed;

  /// No description provided for @quranPlayerRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranPlayerRetry;

  /// No description provided for @quranPlayerSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip this ayah'**
  String get quranPlayerSkip;

  /// No description provided for @quranPlayerErrorAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} couldn\'t be played.'**
  String quranPlayerErrorAyah(String ayah);

  /// No description provided for @quranQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Ayah list'**
  String get quranQueueTitle;

  /// No description provided for @quranQueueHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard'**
  String get quranQueueHeard;

  /// No description provided for @quranQueuePlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get quranQueuePlaying;

  /// No description provided for @quranQueuePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get quranQueuePaused;

  /// No description provided for @quranQueueLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get quranQueueLeft;

  /// No description provided for @quranQueueSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get quranQueueSkipped;

  /// No description provided for @quranQueueNotOffline.
  ///
  /// In en, this message translates to:
  /// **'Not offline'**
  String get quranQueueNotOffline;

  /// No description provided for @quranQueueFind.
  ///
  /// In en, this message translates to:
  /// **'Find an ayah number'**
  String get quranQueueFind;

  /// No description provided for @quranQueueNotInRange.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah} isn\'t in this range'**
  String quranQueueNotInRange(String ayah);

  /// No description provided for @quranQueuePlayAyah.
  ///
  /// In en, this message translates to:
  /// **'Play ayah {ayah}'**
  String quranQueuePlayAyah(String ayah);

  /// No description provided for @quranMiniOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the player'**
  String get quranMiniOpen;

  /// No description provided for @quranMiniClose.
  ///
  /// In en, this message translates to:
  /// **'Stop the recitation'**
  String get quranMiniClose;

  /// No description provided for @quranRepeatTitle.
  ///
  /// In en, this message translates to:
  /// **'Repeat and pause'**
  String get quranRepeatTitle;

  /// No description provided for @quranRepeatAyahQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many times should each ayah play?'**
  String get quranRepeatAyahQuestion;

  /// No description provided for @quranRepeatRangeQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many times should the whole range play?'**
  String get quranRepeatRangeQuestion;

  /// No description provided for @quranRepeatGapQuestion.
  ///
  /// In en, this message translates to:
  /// **'Pause after each recitation'**
  String get quranRepeatGapQuestion;

  /// No description provided for @quranRepeatGapOff.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get quranRepeatGapOff;

  /// No description provided for @quranRepeatGapSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String quranRepeatGapSeconds(String seconds);

  /// No description provided for @quranRepeatGapAdaptive.
  ///
  /// In en, this message translates to:
  /// **'As long as the ayah'**
  String get quranRepeatGapAdaptive;

  /// No description provided for @quranRepeatGapAdaptiveHint.
  ///
  /// In en, this message translates to:
  /// **'Pause for as long as the ayah took to recite, at the speed you chose. Good for reciting it back.'**
  String get quranRepeatGapAdaptiveHint;

  /// No description provided for @quranRepeatForever.
  ///
  /// In en, this message translates to:
  /// **'Without end'**
  String get quranRepeatForever;

  /// No description provided for @quranRepeatTimes.
  ///
  /// In en, this message translates to:
  /// **'{count} times'**
  String quranRepeatTimes(String count);

  /// No description provided for @quranRepeatAyahForeverHint.
  ///
  /// In en, this message translates to:
  /// **'Each ayah plays until you press Next. Range repeat is off with this.'**
  String get quranRepeatAyahForeverHint;

  /// No description provided for @quranRepeatRangeForeverHint.
  ///
  /// In en, this message translates to:
  /// **'The range starts again after its last ayah until you stop it.'**
  String get quranRepeatRangeForeverHint;

  /// No description provided for @quranRepeatSummary.
  ///
  /// In en, this message translates to:
  /// **'Each ayah {ayah} · whole range {range}'**
  String quranRepeatSummary(String ayah, String range);

  /// No description provided for @quranRepeatTotal.
  ///
  /// In en, this message translates to:
  /// **'{ayahs} × {ayahPlays} × {rangePlays} = {total} recitations'**
  String quranRepeatTotal(
    String ayahs,
    String ayahPlays,
    String rangePlays,
    String total,
  );

  /// No description provided for @quranRepeatApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get quranRepeatApply;

  /// No description provided for @quranRepeatReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get quranRepeatReset;

  /// No description provided for @quranPracticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Memorising practice'**
  String get quranPracticeTitle;

  /// No description provided for @quranPracticeHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard {done}/{total} times'**
  String quranPracticeHeard(String done, String total);

  /// No description provided for @quranPracticeRange.
  ///
  /// In en, this message translates to:
  /// **'Range {done}/{total}'**
  String quranPracticeRange(String done, String total);

  /// No description provided for @quranPracticeYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Now you recite'**
  String get quranPracticeYourTurn;

  /// No description provided for @quranPracticeNext.
  ///
  /// In en, this message translates to:
  /// **'Next: ayah {ayah} · {play} time'**
  String quranPracticeNext(String ayah, String play);

  /// No description provided for @quranPracticeSeconds.
  ///
  /// In en, this message translates to:
  /// **'seconds'**
  String get quranPracticeSeconds;

  /// No description provided for @quranPracticeSecondsLeft.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds left'**
  String quranPracticeSecondsLeft(String seconds);

  /// No description provided for @quranPracticePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get quranPracticePause;

  /// No description provided for @quranPracticeResume.
  ///
  /// In en, this message translates to:
  /// **'Go on'**
  String get quranPracticeResume;

  /// No description provided for @quranPracticeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip the pause'**
  String get quranPracticeSkip;

  /// No description provided for @quranSpeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Recitation speed'**
  String get quranSpeedTitle;

  /// No description provided for @quranSpeed075.
  ///
  /// In en, this message translates to:
  /// **'For learning slowly'**
  String get quranSpeed075;

  /// No description provided for @quranSpeed085.
  ///
  /// In en, this message translates to:
  /// **'A little slower'**
  String get quranSpeed085;

  /// No description provided for @quranSpeed100.
  ///
  /// In en, this message translates to:
  /// **'Normal speed'**
  String get quranSpeed100;

  /// No description provided for @quranSpeed115.
  ///
  /// In en, this message translates to:
  /// **'A little faster'**
  String get quranSpeed115;

  /// No description provided for @quranSpeed125.
  ///
  /// In en, this message translates to:
  /// **'For quick repetition'**
  String get quranSpeed125;

  /// No description provided for @quranSpeed150.
  ///
  /// In en, this message translates to:
  /// **'Faster still'**
  String get quranSpeed150;

  /// No description provided for @quranSpeedReset.
  ///
  /// In en, this message translates to:
  /// **'Back to normal speed'**
  String get quranSpeedReset;

  /// No description provided for @quranSpeedPitch.
  ///
  /// In en, this message translates to:
  /// **'The voice keeps its natural pitch.'**
  String get quranSpeedPitch;

  /// No description provided for @quranSleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get quranSleepTitle;

  /// No description provided for @quranSleepMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String quranSleepMinutes(String minutes);

  /// No description provided for @quranSleepCustom.
  ///
  /// In en, this message translates to:
  /// **'Set my own time'**
  String get quranSleepCustom;

  /// No description provided for @quranSleepHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get quranSleepHours;

  /// No description provided for @quranSleepMins.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get quranSleepMins;

  /// No description provided for @quranSleepCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a time longer than 0 minutes'**
  String get quranSleepCustomInvalid;

  /// No description provided for @quranSleepEndOfRange.
  ///
  /// In en, this message translates to:
  /// **'At the end of this range'**
  String get quranSleepEndOfRange;

  /// No description provided for @quranSleepEndOfRangeHint.
  ///
  /// In en, this message translates to:
  /// **'Stops after the last ayah of this pass, without starting another.'**
  String get quranSleepEndOfRangeHint;

  /// No description provided for @quranSleepEndOfRangeOff.
  ///
  /// In en, this message translates to:
  /// **'Not with an ayah that repeats without end'**
  String get quranSleepEndOfRangeOff;

  /// No description provided for @quranSleepFinishAyah.
  ///
  /// In en, this message translates to:
  /// **'Finish the ayah before stopping'**
  String get quranSleepFinishAyah;

  /// No description provided for @quranSleepFinishAyahHint.
  ///
  /// In en, this message translates to:
  /// **'Off: stops the moment the time is up.'**
  String get quranSleepFinishAyahHint;

  /// No description provided for @quranSleepStartMinutes.
  ///
  /// In en, this message translates to:
  /// **'Stop after {time}'**
  String quranSleepStartMinutes(String time);

  /// No description provided for @quranSleepStartEnd.
  ///
  /// In en, this message translates to:
  /// **'Stop at the end of the range'**
  String get quranSleepStartEnd;

  /// No description provided for @quranSleepDuration.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String quranSleepDuration(String hours, String minutes);

  /// No description provided for @quranSleepActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer is on'**
  String get quranSleepActiveTitle;

  /// No description provided for @quranSleepLeft.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get quranSleepLeft;

  /// No description provided for @quranSleepWillFinishAyah.
  ///
  /// In en, this message translates to:
  /// **'Finishes the ayah before stopping'**
  String get quranSleepWillFinishAyah;

  /// No description provided for @quranSleepWillStopAtOnce.
  ///
  /// In en, this message translates to:
  /// **'Stops as soon as the time is up'**
  String get quranSleepWillStopAtOnce;

  /// No description provided for @quranSleepAdd.
  ///
  /// In en, this message translates to:
  /// **'+ {minutes} min'**
  String quranSleepAdd(String minutes);

  /// No description provided for @quranSleepChange.
  ///
  /// In en, this message translates to:
  /// **'Change the time'**
  String get quranSleepChange;

  /// No description provided for @quranSleepCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel the timer'**
  String get quranSleepCancel;

  /// No description provided for @quranSleepTimeUp.
  ///
  /// In en, this message translates to:
  /// **'Time is up. The recitation stops after this ayah.'**
  String get quranSleepTimeUp;

  /// No description provided for @quranSleepAtRangeEnd.
  ///
  /// In en, this message translates to:
  /// **'Stops after the last ayah of this range.'**
  String get quranSleepAtRangeEnd;

  /// No description provided for @quranDlSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Download recitation'**
  String get quranDlSetupTitle;

  /// No description provided for @quranDlOnlyAyah.
  ///
  /// In en, this message translates to:
  /// **'Only ayah {ayah}'**
  String quranDlOnlyAyah(String ayah);

  /// No description provided for @quranDlThisRange.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {from}–{to}'**
  String quranDlThisRange(String from, String to);

  /// No description provided for @quranDlWholeSurah.
  ///
  /// In en, this message translates to:
  /// **'Whole surah {surah}'**
  String quranDlWholeSurah(String surah);

  /// No description provided for @quranDlWholeQuran.
  ///
  /// In en, this message translates to:
  /// **'Whole Quran'**
  String get quranDlWholeQuran;

  /// No description provided for @quranDlSurahCount.
  ///
  /// In en, this message translates to:
  /// **'{count} surahs'**
  String quranDlSurahCount(String count);

  /// No description provided for @quranDlAyahs.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs'**
  String quranDlAyahs(String count);

  /// No description provided for @quranDlCounting.
  ///
  /// In en, this message translates to:
  /// **'Checking what is already on this phone…'**
  String get quranDlCounting;

  /// No description provided for @quranDlHaveNew.
  ///
  /// In en, this message translates to:
  /// **'Already here {have} · new {fresh}'**
  String quranDlHaveNew(String have, String fresh);

  /// No description provided for @quranDlAboutSize.
  ///
  /// In en, this message translates to:
  /// **'About {size} needed (an estimate)'**
  String quranDlAboutSize(String size);

  /// No description provided for @quranDlAllHere.
  ///
  /// In en, this message translates to:
  /// **'All of it is already on this phone'**
  String get quranDlAllHere;

  /// No description provided for @quranDlLarge.
  ///
  /// In en, this message translates to:
  /// **'This is a large download. Wi-Fi is better.'**
  String get quranDlLarge;

  /// No description provided for @quranDlWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Downloads wait for Wi-Fi (you can change this in storage).'**
  String get quranDlWifiOnly;

  /// No description provided for @quranDlStart.
  ///
  /// In en, this message translates to:
  /// **'Download {count} ayahs'**
  String quranDlStart(String count);

  /// No description provided for @quranDlPlayOffline.
  ///
  /// In en, this message translates to:
  /// **'Listen offline'**
  String get quranDlPlayOffline;

  /// No description provided for @quranDlStarted.
  ///
  /// In en, this message translates to:
  /// **'Download started. See it in Downloads.'**
  String get quranDlStarted;

  /// No description provided for @quranDlSeeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get quranDlSeeDownloads;

  /// No description provided for @quranDlFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start the download. Try again.'**
  String get quranDlFailed;

  /// No description provided for @quranDlNoStorage.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s audio folder can\'t be opened, so downloads aren\'t available.'**
  String get quranDlNoStorage;

  /// No description provided for @quranDlQuranConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Download the whole Quran?'**
  String get quranDlQuranConfirmTitle;

  /// No description provided for @quranDlQuranConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{count} files, about {size} (an estimate). It can take a long time and needs that much free space.'**
  String quranDlQuranConfirmBody(String count, String size);

  /// No description provided for @quranDlConfirm.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get quranDlConfirm;

  /// No description provided for @quranDlCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get quranDlCancel;

  /// No description provided for @quranDlMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String quranDlMb(String size);

  /// No description provided for @quranDlGb.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String quranDlGb(String size);

  /// No description provided for @quranDlPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get quranDlPageTitle;

  /// No description provided for @quranDlTabActive.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get quranDlTabActive;

  /// No description provided for @quranDlTabSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get quranDlTabSaved;

  /// No description provided for @quranDlReady.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} ready'**
  String quranDlReady(String done, String total);

  /// No description provided for @quranDlPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get quranDlPause;

  /// No description provided for @quranDlResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get quranDlResume;

  /// No description provided for @quranDlRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranDlRetry;

  /// No description provided for @quranDlWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get quranDlWaiting;

  /// No description provided for @quranDlPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get quranDlPaused;

  /// No description provided for @quranDlFailedSome.
  ///
  /// In en, this message translates to:
  /// **'{count} files failed'**
  String quranDlFailedSome(String count);

  /// No description provided for @quranDlDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get quranDlDone;

  /// No description provided for @quranDlClearDone.
  ///
  /// In en, this message translates to:
  /// **'Clear finished'**
  String get quranDlClearDone;

  /// No description provided for @quranDlOffline.
  ///
  /// In en, this message translates to:
  /// **'No internet. Downloads go on when it\'s back.'**
  String get quranDlOffline;

  /// No description provided for @quranDlWaitWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi.'**
  String get quranDlWaitWifi;

  /// No description provided for @quranDlStorageFull.
  ///
  /// In en, this message translates to:
  /// **'The phone is full. Free some space, then resume.'**
  String get quranDlStorageFull;

  /// No description provided for @quranDlAppClosed.
  ///
  /// In en, this message translates to:
  /// **'Downloads stop if the app is fully closed. They go on when you open the audio pages again.'**
  String get quranDlAppClosed;

  /// No description provided for @quranDlNoActive.
  ///
  /// In en, this message translates to:
  /// **'Nothing is downloading.'**
  String get quranDlNoActive;

  /// No description provided for @quranDlStorageRow.
  ///
  /// In en, this message translates to:
  /// **'Audio storage'**
  String get quranDlStorageRow;

  /// No description provided for @quranDlSearch.
  ///
  /// In en, this message translates to:
  /// **'Type a surah name or number'**
  String get quranDlSearch;

  /// No description provided for @quranDlNoSaved.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet. Download a surah or ayahs to listen without the internet.'**
  String get quranDlNoSaved;

  /// No description provided for @quranDlChooseToListen.
  ///
  /// In en, this message translates to:
  /// **'Choose what to listen to'**
  String get quranDlChooseToListen;

  /// No description provided for @quranDlOfflineFooter.
  ///
  /// In en, this message translates to:
  /// **'You can listen without the internet'**
  String get quranDlOfflineFooter;

  /// No description provided for @quranDlSavedPartial.
  ///
  /// In en, this message translates to:
  /// **'{have}/{total} ayahs saved'**
  String quranDlSavedPartial(String have, String total);

  /// No description provided for @quranDlWholeSurahShort.
  ///
  /// In en, this message translates to:
  /// **'Whole surah'**
  String get quranDlWholeSurahShort;

  /// No description provided for @quranDlReadyOffline.
  ///
  /// In en, this message translates to:
  /// **'Ready offline'**
  String get quranDlReadyOffline;

  /// No description provided for @quranDlPartOffline.
  ///
  /// In en, this message translates to:
  /// **'{have} of {total} offline'**
  String quranDlPartOffline(String have, String total);

  /// No description provided for @quranDlStartFrom.
  ///
  /// In en, this message translates to:
  /// **'Starts from ayah {ayah}'**
  String quranDlStartFrom(String ayah);

  /// No description provided for @quranDlPickStart.
  ///
  /// In en, this message translates to:
  /// **'Start from'**
  String get quranDlPickStart;

  /// No description provided for @quranDlDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get quranDlDelete;

  /// No description provided for @quranDlDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this download?'**
  String get quranDlDeleteTitle;

  /// No description provided for @quranDlDeleteFiles.
  ///
  /// In en, this message translates to:
  /// **'{count} files will be deleted'**
  String quranDlDeleteFiles(String count);

  /// No description provided for @quranDlDeleteKeep.
  ///
  /// In en, this message translates to:
  /// **'{keep} ayahs stay, another saved range needs them. {count} files go.'**
  String quranDlDeleteKeep(String keep, String count);

  /// No description provided for @quranDlDeleteNothing.
  ///
  /// In en, this message translates to:
  /// **'Every file here is needed by another saved range, so nothing is deleted from the phone; only this entry goes.'**
  String get quranDlDeleteNothing;

  /// No description provided for @quranDlFrees.
  ///
  /// In en, this message translates to:
  /// **'Frees about {size}'**
  String quranDlFrees(String size);

  /// No description provided for @quranDlDeleteYes.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get quranDlDeleteYes;

  /// No description provided for @quranDlDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get quranDlDeleted;

  /// No description provided for @quranDlDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Some files couldn\'t be deleted. Try again.'**
  String get quranDlDeleteFailed;

  /// No description provided for @quranStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio storage'**
  String get quranStorageTitle;

  /// No description provided for @quranStorageTotal.
  ///
  /// In en, this message translates to:
  /// **'In all'**
  String get quranStorageTotal;

  /// No description provided for @quranStorageDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get quranStorageDownloads;

  /// No description provided for @quranStorageCache.
  ///
  /// In en, this message translates to:
  /// **'Temporary cache'**
  String get quranStorageCache;

  /// No description provided for @quranStorageUnknown.
  ///
  /// In en, this message translates to:
  /// **'Size unknown'**
  String get quranStorageUnknown;

  /// No description provided for @quranStorageFree.
  ///
  /// In en, this message translates to:
  /// **'Free up space'**
  String get quranStorageFree;

  /// No description provided for @quranStorageClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get quranStorageClearCache;

  /// No description provided for @quranStorageClearCacheHint.
  ///
  /// In en, this message translates to:
  /// **'Downloads stay'**
  String get quranStorageClearCacheHint;

  /// No description provided for @quranStorageCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get quranStorageCleared;

  /// No description provided for @quranStorageManage.
  ///
  /// In en, this message translates to:
  /// **'See downloads'**
  String get quranStorageManage;

  /// No description provided for @quranStorageWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Download on Wi-Fi only'**
  String get quranStorageWifiOnly;

  /// No description provided for @quranStorageCacheLimit.
  ///
  /// In en, this message translates to:
  /// **'Cache limit'**
  String get quranStorageCacheLimit;

  /// No description provided for @quranStorageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recitation is stored on this phone.'**
  String get quranStorageEmpty;

  /// No description provided for @quranDlDeletePlaying.
  ///
  /// In en, this message translates to:
  /// **'Part of it is playing now. Deleting stops the recitation.'**
  String get quranDlDeletePlaying;

  /// No description provided for @quranDlSavedRow.
  ///
  /// In en, this message translates to:
  /// **'{reciter} · {quality}'**
  String quranDlSavedRow(String reciter, String quality);

  /// No description provided for @quranDlPickAyah.
  ///
  /// In en, this message translates to:
  /// **'Ayah {ayah}'**
  String quranDlPickAyah(String ayah);

  /// No description provided for @quranDlNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No saved recitation matches.'**
  String get quranDlNoMatch;

  /// No description provided for @quranDlLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get quranDlLoading;

  /// No description provided for @quranDlCouldNotPlay.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start it. Try again.'**
  String get quranDlCouldNotPlay;

  /// No description provided for @quranDlQueued.
  ///
  /// In en, this message translates to:
  /// **'{count} more waiting'**
  String quranDlQueued(String count);

  /// No description provided for @quranDlSettings.
  ///
  /// In en, this message translates to:
  /// **'Storage settings'**
  String get quranDlSettings;

  /// No description provided for @quranDlCancelJob.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get quranDlCancelJob;

  /// No description provided for @quranDlCancelKeeps.
  ///
  /// In en, this message translates to:
  /// **'Files already downloaded stay.'**
  String get quranDlCancelKeeps;

  /// No description provided for @quranStorageCacheHelp.
  ///
  /// In en, this message translates to:
  /// **'Recitation streamed recently, kept for a while. It goes by itself.'**
  String get quranStorageCacheHelp;

  /// No description provided for @quranStorageDownloadsHelp.
  ///
  /// In en, this message translates to:
  /// **'What you downloaded to listen offline.'**
  String get quranStorageDownloadsHelp;

  /// No description provided for @quranRecoverTitle.
  ///
  /// In en, this message translates to:
  /// **'{ayah} can\'t be played'**
  String quranRecoverTitle(String ayah);

  /// No description provided for @quranRecoverWhere.
  ///
  /// In en, this message translates to:
  /// **'{surah} · {range}'**
  String quranRecoverWhere(String surah, String range);

  /// No description provided for @quranRecoverOffline.
  ///
  /// In en, this message translates to:
  /// **'There\'s no internet and this ayah isn\'t on the phone.'**
  String get quranRecoverOffline;

  /// No description provided for @quranRecoverLocal.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file for this ayah is missing or can\'t be opened.'**
  String get quranRecoverLocal;

  /// No description provided for @quranRecoverNetwork.
  ///
  /// In en, this message translates to:
  /// **'The connection broke while loading.'**
  String get quranRecoverNetwork;

  /// No description provided for @quranRecoverServer.
  ///
  /// In en, this message translates to:
  /// **'The recitation server isn\'t answering right now.'**
  String get quranRecoverServer;

  /// No description provided for @quranRecoverMissing.
  ///
  /// In en, this message translates to:
  /// **'This reciter\'s recording of this ayah wasn\'t found.'**
  String get quranRecoverMissing;

  /// No description provided for @quranRecoverCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The audio file is damaged.'**
  String get quranRecoverCorrupt;

  /// No description provided for @quranRecoverUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone can\'t play this audio file.'**
  String get quranRecoverUnsupported;

  /// No description provided for @quranRecoverOther.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while playing.'**
  String get quranRecoverOther;

  /// No description provided for @quranRecoverTried.
  ///
  /// In en, this message translates to:
  /// **'I tried every source for this ayah. Nothing was skipped.'**
  String get quranRecoverTried;

  /// No description provided for @quranRecoverRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranRecoverRetry;

  /// No description provided for @quranRecoverSkipTo.
  ///
  /// In en, this message translates to:
  /// **'Play from {ayah}'**
  String quranRecoverSkipTo(String ayah);

  /// No description provided for @quranRecoverStop.
  ///
  /// In en, this message translates to:
  /// **'Stop here'**
  String get quranRecoverStop;

  /// No description provided for @quranRecoverSkipNote.
  ///
  /// In en, this message translates to:
  /// **'The skipped ayah won\'t count as heard.'**
  String get quranRecoverSkipNote;

  /// No description provided for @quranDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Listening complete'**
  String get quranDoneTitle;

  /// No description provided for @quranDonePartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Part of the range was heard'**
  String get quranDonePartialTitle;

  /// No description provided for @quranDoneHeard.
  ///
  /// In en, this message translates to:
  /// **'You heard {count} ayahs'**
  String quranDoneHeard(String count);

  /// No description provided for @quranDonePartial.
  ///
  /// In en, this message translates to:
  /// **'{heard} of {total} ayahs heard · {left} left'**
  String quranDonePartial(String heard, String total, String left);

  /// No description provided for @quranDoneAgain.
  ///
  /// In en, this message translates to:
  /// **'Listen again'**
  String get quranDoneAgain;

  /// No description provided for @quranDoneNext.
  ///
  /// In en, this message translates to:
  /// **'Next {count} ayahs ({from}–{to})'**
  String quranDoneNext(String count, String from, String to);

  /// No description provided for @quranDoneOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another range'**
  String get quranDoneOther;

  /// No description provided for @quranDoneRemaining.
  ///
  /// In en, this message translates to:
  /// **'Listen to the remaining {count} ayahs'**
  String quranDoneRemaining(String count);

  /// No description provided for @quranDoneClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get quranDoneClose;

  /// No description provided for @quranListenThisSurah.
  ///
  /// In en, this message translates to:
  /// **'Listen to this surah'**
  String get quranListenThisSurah;

  /// No description provided for @quranListenThisRange.
  ///
  /// In en, this message translates to:
  /// **'Listen to this range'**
  String get quranListenThisRange;

  /// No description provided for @quranListenFromHere.
  ///
  /// In en, this message translates to:
  /// **'Listen from here'**
  String get quranListenFromHere;

  /// No description provided for @quranListenAyahOnly.
  ///
  /// In en, this message translates to:
  /// **'Listen to this ayah'**
  String get quranListenAyahOnly;

  /// No description provided for @quranDlPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get quranDlPlaylist;

  /// No description provided for @quranPlaylistsTitle.
  ///
  /// In en, this message translates to:
  /// **'My playlists'**
  String get quranPlaylistsTitle;

  /// No description provided for @quranPlaylistsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} playlists'**
  String quranPlaylistsCount(String count);

  /// No description provided for @quranPlaylistsOpenHint.
  ///
  /// In en, this message translates to:
  /// **'Your own order of surahs and ayahs'**
  String get quranPlaylistsOpenHint;

  /// No description provided for @quranPlaylistNew.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get quranPlaylistNew;

  /// No description provided for @quranPlaylistsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet'**
  String get quranPlaylistsEmptyTitle;

  /// No description provided for @quranPlaylistsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Put surahs and ayahs in your own order and listen with one tap.'**
  String get quranPlaylistsEmptyBody;

  /// No description provided for @quranPlaylistMeta.
  ///
  /// In en, this message translates to:
  /// **'{entries} items · {ayahs} ayahs'**
  String quranPlaylistMeta(String entries, String ayahs);

  /// No description provided for @quranPlaylistMinutes.
  ///
  /// In en, this message translates to:
  /// **'about {minutes} min'**
  String quranPlaylistMinutes(String minutes);

  /// No description provided for @quranPlaylistNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items yet'**
  String get quranPlaylistNoItems;

  /// No description provided for @quranPlaylistNoItemsBody.
  ///
  /// In en, this message translates to:
  /// **'Add a surah, an ayah or a range of ayahs.'**
  String get quranPlaylistNoItemsBody;

  /// No description provided for @quranPlaylistPlay.
  ///
  /// In en, this message translates to:
  /// **'Listen to the playlist'**
  String get quranPlaylistPlay;

  /// No description provided for @quranPlaylistContinueFrom.
  ///
  /// In en, this message translates to:
  /// **'Continue from item {item}'**
  String quranPlaylistContinueFrom(String item);

  /// No description provided for @quranPlaylistPlayingNow.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get quranPlaylistPlayingNow;

  /// No description provided for @quranPlaylistItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get quranPlaylistItems;

  /// No description provided for @quranPlaylistAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get quranPlaylistAddItem;

  /// No description provided for @quranPlaylistEditItem.
  ///
  /// In en, this message translates to:
  /// **'Change item'**
  String get quranPlaylistEditItem;

  /// No description provided for @quranPlaylistAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get quranPlaylistAddButton;

  /// No description provided for @quranPlaylistItemAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to “{name}”'**
  String quranPlaylistItemAdded(String name);

  /// No description provided for @quranPlaylistItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'Item removed'**
  String get quranPlaylistItemRemoved;

  /// No description provided for @quranPlaylistRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get quranPlaylistRemoveItem;

  /// No description provided for @quranPlaylistPlayFromHere.
  ///
  /// In en, this message translates to:
  /// **'Listen from here'**
  String get quranPlaylistPlayFromHere;

  /// No description provided for @quranPlaylistRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get quranPlaylistRename;

  /// No description provided for @quranPlaylistDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Make a copy'**
  String get quranPlaylistDuplicate;

  /// No description provided for @quranPlaylistDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get quranPlaylistDelete;

  /// No description provided for @quranPlaylistManage.
  ///
  /// In en, this message translates to:
  /// **'Playlist options'**
  String get quranPlaylistManage;

  /// No description provided for @quranPlaylistDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String quranPlaylistDeleteTitle(String name);

  /// No description provided for @quranPlaylistDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Only the playlist goes. Downloaded recitations, bookmarks and collections stay.'**
  String get quranPlaylistDeleteBody;

  /// No description provided for @quranPlaylistDeleted.
  ///
  /// In en, this message translates to:
  /// **'Playlist deleted'**
  String get quranPlaylistDeleted;

  /// No description provided for @quranPlaylistCreated.
  ///
  /// In en, this message translates to:
  /// **'“{name}” created'**
  String quranPlaylistCreated(String name);

  /// No description provided for @quranPlaylistNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get quranPlaylistNameTitle;

  /// No description provided for @quranPlaylistNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Before sleeping'**
  String get quranPlaylistNameHint;

  /// No description provided for @quranPlaylistErrNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give the playlist a name'**
  String get quranPlaylistErrNameEmpty;

  /// No description provided for @quranPlaylistErrNameTaken.
  ///
  /// In en, this message translates to:
  /// **'Another playlist has this name'**
  String get quranPlaylistErrNameTaken;

  /// No description provided for @quranPlaylistErrNewer.
  ///
  /// In en, this message translates to:
  /// **'Saved by a newer version of the app. Update the app to change it.'**
  String get quranPlaylistErrNewer;

  /// No description provided for @quranPlaylistErrAccount.
  ///
  /// In en, this message translates to:
  /// **'Your account changed, so nothing was saved.'**
  String get quranPlaylistErrAccount;

  /// No description provided for @quranPlaylistErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Please try again.'**
  String get quranPlaylistErrGeneric;

  /// No description provided for @quranPlaylistPlayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add an item first'**
  String get quranPlaylistPlayEmpty;

  /// No description provided for @quranPlaylistPlayNoSource.
  ///
  /// In en, this message translates to:
  /// **'This reciter’s recitation couldn’t be found'**
  String get quranPlaylistPlayNoSource;

  /// No description provided for @quranPlaylistPlayFailed.
  ///
  /// In en, this message translates to:
  /// **'The player didn’t start. Please try again.'**
  String get quranPlaylistPlayFailed;

  /// No description provided for @quranPlaylistSettings.
  ///
  /// In en, this message translates to:
  /// **'Listening settings'**
  String get quranPlaylistSettings;

  /// No description provided for @quranPlaylistSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Used by itself every time this playlist plays.'**
  String get quranPlaylistSettingsHint;

  /// No description provided for @quranPlaylistSettingsNone.
  ///
  /// In en, this message translates to:
  /// **'Plays with the player’s settings, once, from the beginning'**
  String get quranPlaylistSettingsNone;

  /// No description provided for @quranPlaylistEachAyah.
  ///
  /// In en, this message translates to:
  /// **'Each ayah'**
  String get quranPlaylistEachAyah;

  /// No description provided for @quranPlaylistGap.
  ///
  /// In en, this message translates to:
  /// **'Pause after each ayah'**
  String get quranPlaylistGap;

  /// No description provided for @quranPlaylistWhole.
  ///
  /// In en, this message translates to:
  /// **'The whole playlist'**
  String get quranPlaylistWhole;

  /// No description provided for @quranPlaylistSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get quranPlaylistSpeed;

  /// No description provided for @quranPlaylistSpeedPlayer.
  ///
  /// In en, this message translates to:
  /// **'As the player'**
  String get quranPlaylistSpeedPlayer;

  /// No description provided for @quranPlaylistStart.
  ///
  /// In en, this message translates to:
  /// **'Starts from'**
  String get quranPlaylistStart;

  /// No description provided for @quranPlaylistStartBeginning.
  ///
  /// In en, this message translates to:
  /// **'The beginning'**
  String get quranPlaylistStartBeginning;

  /// No description provided for @quranPlaylistStartLast.
  ///
  /// In en, this message translates to:
  /// **'Where it stopped'**
  String get quranPlaylistStartLast;

  /// No description provided for @quranPlaylistReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter'**
  String get quranPlaylistReciter;

  /// No description provided for @quranPlaylistReciterUsual.
  ///
  /// In en, this message translates to:
  /// **'Your usual reciter'**
  String get quranPlaylistReciterUsual;

  /// No description provided for @quranPlaylistReciterOwn.
  ///
  /// In en, this message translates to:
  /// **'This playlist’s own reciter'**
  String get quranPlaylistReciterOwn;

  /// No description provided for @quranPlaylistUseUsualReciter.
  ///
  /// In en, this message translates to:
  /// **'Use my usual reciter'**
  String get quranPlaylistUseUsualReciter;

  /// No description provided for @quranPlaylistSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get quranPlaylistSettingsSave;

  /// No description provided for @quranPlaylistSettingsReset.
  ///
  /// In en, this message translates to:
  /// **'Use the player’s settings'**
  String get quranPlaylistSettingsReset;

  /// No description provided for @quranPlaylistSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Listening settings saved'**
  String get quranPlaylistSettingsSaved;

  /// No description provided for @quranPlaylistChipAyah.
  ///
  /// In en, this message translates to:
  /// **'Each ayah {count}'**
  String quranPlaylistChipAyah(String count);

  /// No description provided for @quranPlaylistChipWhole.
  ///
  /// In en, this message translates to:
  /// **'Playlist {count}'**
  String quranPlaylistChipWhole(String count);

  /// No description provided for @quranPlaylistChipGap.
  ///
  /// In en, this message translates to:
  /// **'Pause: {gap}'**
  String quranPlaylistChipGap(String gap);

  /// No description provided for @quranPlaylistChipSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed {speed}x'**
  String quranPlaylistChipSpeed(String speed);

  /// No description provided for @quranPlaylistChipResume.
  ///
  /// In en, this message translates to:
  /// **'Starts where it stopped'**
  String get quranPlaylistChipResume;

  /// No description provided for @quranPlaylistOffline.
  ///
  /// In en, this message translates to:
  /// **'Listen offline'**
  String get quranPlaylistOffline;

  /// No description provided for @quranPlaylistDlNot.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded yet. It plays over the internet.'**
  String get quranPlaylistDlNot;

  /// No description provided for @quranPlaylistDlPartial.
  ///
  /// In en, this message translates to:
  /// **'{present} of {total} files are on the phone'**
  String quranPlaylistDlPartial(String present, String total);

  /// No description provided for @quranPlaylistDlReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to play without internet'**
  String get quranPlaylistDlReady;

  /// No description provided for @quranPlaylistDlQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting to download'**
  String get quranPlaylistDlQueued;

  /// No description provided for @quranPlaylistDlDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {done} of {total}'**
  String quranPlaylistDlDownloading(String done, String total);

  /// No description provided for @quranPlaylistDlPaused.
  ///
  /// In en, this message translates to:
  /// **'Download paused'**
  String get quranPlaylistDlPaused;

  /// No description provided for @quranPlaylistDlMissingNew.
  ///
  /// In en, this message translates to:
  /// **'{count} new files still to download'**
  String quranPlaylistDlMissingNew(String count);

  /// No description provided for @quranPlaylistDlFailed.
  ///
  /// In en, this message translates to:
  /// **'Some files didn’t download'**
  String get quranPlaylistDlFailed;

  /// No description provided for @quranPlaylistDlOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{size} on the phone'**
  String quranPlaylistDlOnPhone(String size);

  /// No description provided for @quranPlaylistDlShared.
  ///
  /// In en, this message translates to:
  /// **'Files already downloaded for other recitations are used, never copied.'**
  String get quranPlaylistDlShared;

  /// No description provided for @quranPlaylistDlDownload.
  ///
  /// In en, this message translates to:
  /// **'Download (about {size})'**
  String quranPlaylistDlDownload(String size);

  /// No description provided for @quranPlaylistDlDownloadRest.
  ///
  /// In en, this message translates to:
  /// **'Download the rest (about {size})'**
  String quranPlaylistDlDownloadRest(String size);

  /// No description provided for @quranPlaylistDlRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this playlist’s download?'**
  String get quranPlaylistDlRemoveTitle;

  /// No description provided for @quranPlaylistDlRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'{remove} files will be removed, freeing about {size}.'**
  String quranPlaylistDlRemoveBody(String remove, String size);

  /// No description provided for @quranPlaylistDlRemoveKeep.
  ///
  /// In en, this message translates to:
  /// **'{keep} files stay, because other recitations or playlists use them.'**
  String quranPlaylistDlRemoveKeep(String keep);

  /// No description provided for @quranPlaylistDlRemoveNothing.
  ///
  /// In en, this message translates to:
  /// **'Every file is used by something else, so nothing will be removed.'**
  String get quranPlaylistDlRemoveNothing;

  /// No description provided for @quranPlaylistDlRemoved.
  ///
  /// In en, this message translates to:
  /// **'Download removed. The playlist stays.'**
  String get quranPlaylistDlRemoved;

  /// No description provided for @quranPlaylistDlNoStorage.
  ///
  /// In en, this message translates to:
  /// **'The phone’s storage couldn’t be read'**
  String get quranPlaylistDlNoStorage;

  /// No description provided for @quranPlaylistAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to a playlist'**
  String get quranPlaylistAddTo;

  /// No description provided for @quranPlaylistOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get quranPlaylistOpen;

  /// No description provided for @quranPlaylistAddSurah.
  ///
  /// In en, this message translates to:
  /// **'Add this surah to a playlist'**
  String get quranPlaylistAddSurah;

  /// No description provided for @quranPlaylistAddRange.
  ///
  /// In en, this message translates to:
  /// **'Add these ayahs to a playlist'**
  String get quranPlaylistAddRange;

  /// No description provided for @quranPlaylistListenAll.
  ///
  /// In en, this message translates to:
  /// **'Listen to all'**
  String get quranPlaylistListenAll;

  /// No description provided for @quranPlaylistAddShort.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get quranPlaylistAddShort;

  /// No description provided for @quranPlaylistLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count} left out (not an ayah, or no longer here)'**
  String quranPlaylistLeftOut(String count);

  /// No description provided for @quranPlayerPlaylistItem.
  ///
  /// In en, this message translates to:
  /// **'Item {item} of {total}'**
  String quranPlayerPlaylistItem(String item, String total);

  /// No description provided for @quranPlayerPreviousItem.
  ///
  /// In en, this message translates to:
  /// **'Previous item'**
  String get quranPlayerPreviousItem;

  /// No description provided for @quranPlayerNextItem.
  ///
  /// In en, this message translates to:
  /// **'Next item'**
  String get quranPlayerNextItem;

  /// No description provided for @quranPlayerItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'The items'**
  String get quranPlayerItemsTitle;

  /// No description provided for @quranPlayerFromCollection.
  ///
  /// In en, this message translates to:
  /// **'A collection'**
  String get quranPlayerFromCollection;

  /// No description provided for @quranPlayerFromBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get quranPlayerFromBookmarks;

  /// No description provided for @quranPlayerOpenPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Open the playlist'**
  String get quranPlayerOpenPlaylist;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
