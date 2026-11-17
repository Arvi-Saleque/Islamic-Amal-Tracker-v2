import '../../../../core/theme/app_theme_preset.dart';
import '../../../prayer/domain/prayer_gender.dart';
import '../models/onboarding_launch_mode.dart';
import '../models/onboarding_mode.dart';
import '../models/onboarding_prayer_setup_mode.dart';
import '../models/onboarding_starter_preset.dart';
import '../models/onboarding_step.dart';

class OnboardingFormState {
  const OnboardingFormState({
    this.currentStep = OnboardingStep.welcome,
    this.mode = OnboardingMode.guided,
    this.selectedLocaleCode,
    this.selectedTheme = AppThemePreset.minimalWhite,
    this.prayerSetupMode = OnboardingPrayerSetupMode.skip,
    this.starterPreset = OnboardingStarterPreset.dhikrQuran,
    this.notificationsEnabled = false,
    this.notificationPermissionRequested = false,
    this.notificationPermissionGranted = false,
    this.saving = false,
    this.launchMode = OnboardingLaunchMode.firstRun,
    this.gender,
  });

  final OnboardingStep currentStep;
  final OnboardingMode mode;
  final String? selectedLocaleCode;
  final AppThemePreset selectedTheme;
  final OnboardingPrayerSetupMode prayerSetupMode;
  final OnboardingStarterPreset starterPreset;
  final bool notificationsEnabled;
  final bool notificationPermissionRequested;
  final bool notificationPermissionGranted;
  final bool saving;
  final OnboardingLaunchMode launchMode;

  /// "ভাই" / "বোন"; the step needs an answer (saved right away).
  final PrayerGender? gender;

  OnboardingFormState copyWith({
    OnboardingStep? currentStep,
    OnboardingMode? mode,
    String? selectedLocaleCode,
    bool clearLocale = false,
    AppThemePreset? selectedTheme,
    OnboardingPrayerSetupMode? prayerSetupMode,
    OnboardingStarterPreset? starterPreset,
    bool? notificationsEnabled,
    bool? notificationPermissionRequested,
    bool? notificationPermissionGranted,
    bool? saving,
    OnboardingLaunchMode? launchMode,
    PrayerGender? gender,
  }) {
    return OnboardingFormState(
      currentStep: currentStep ?? this.currentStep,
      mode: mode ?? this.mode,
      selectedLocaleCode: clearLocale
          ? null
          : selectedLocaleCode ?? this.selectedLocaleCode,
      selectedTheme: selectedTheme ?? this.selectedTheme,
      prayerSetupMode: prayerSetupMode ?? this.prayerSetupMode,
      starterPreset: starterPreset ?? this.starterPreset,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationPermissionRequested:
          notificationPermissionRequested ??
          this.notificationPermissionRequested,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      saving: saving ?? this.saving,
      launchMode: launchMode ?? this.launchMode,
      gender: gender ?? this.gender,
    );
  }
}
