import '../../../../core/localization/generated/app_localizations.dart';

enum OnboardingStarterPreset {
  gentle,
  balanced,
  focused;

  String label(AppLocalizations l10n) {
    return switch (this) {
      OnboardingStarterPreset.gentle => l10n.onboardingPresetGentle,
      OnboardingStarterPreset.balanced => l10n.onboardingPresetBalanced,
      OnboardingStarterPreset.focused => l10n.onboardingPresetFocused,
    };
  }
}
