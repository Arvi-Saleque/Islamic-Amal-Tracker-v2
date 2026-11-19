import '../../../../core/localization/generated/app_localizations.dart';

/// The single onboarding starter preset: the day templates' regular amal
/// plus Surah Yasin and Waqiah, without reminders. "Manual" (OnboardingMode.manual) adds nothing.
enum OnboardingStarterPreset {
  dhikrQuran;

  String get settingValue => 'dhikr_quran_surah';

  String label(AppLocalizations l10n) => l10n.onboardingPresetDhikrQuran;

  String description(AppLocalizations l10n) =>
      l10n.onboardingPresetDhikrQuranDescription;
}
