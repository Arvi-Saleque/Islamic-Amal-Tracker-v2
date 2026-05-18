import '../../../../core/localization/generated/app_localizations.dart';

enum OnboardingStarterPreset {
  balanced,
  prayerFocused,
  dhikrQuran,
  studentBusy;

  String get settingValue {
    return switch (this) {
      OnboardingStarterPreset.balanced => 'balanced',
      OnboardingStarterPreset.prayerFocused => 'prayer_focused',
      OnboardingStarterPreset.dhikrQuran => 'dhikr_quran',
      OnboardingStarterPreset.studentBusy => 'student_busy',
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      OnboardingStarterPreset.balanced => l10n.onboardingPresetBalanced,
      OnboardingStarterPreset.prayerFocused =>
        l10n.onboardingPresetPrayerFocused,
      OnboardingStarterPreset.dhikrQuran => l10n.onboardingPresetDhikrQuran,
      OnboardingStarterPreset.studentBusy => l10n.onboardingPresetStudentBusy,
    };
  }

  String description(AppLocalizations l10n) {
    return switch (this) {
      OnboardingStarterPreset.balanced =>
        l10n.onboardingPresetBalancedDescription,
      OnboardingStarterPreset.prayerFocused =>
        l10n.onboardingPresetPrayerFocusedDescription,
      OnboardingStarterPreset.dhikrQuran =>
        l10n.onboardingPresetDhikrQuranDescription,
      OnboardingStarterPreset.studentBusy =>
        l10n.onboardingPresetStudentBusyDescription,
    };
  }
}
