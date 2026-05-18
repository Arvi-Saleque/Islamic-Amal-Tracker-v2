import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../models/onboarding_prayer_setup_mode.dart';
import '../widgets/onboarding_choice_card.dart';
import '../widgets/onboarding_permission_card.dart';

class LocationStep extends StatelessWidget {
  const LocationStep({
    required this.selectedMode,
    required this.onSelected,
    required this.onOpenPrayerSettings,
    super.key,
  });

  final OnboardingPrayerSetupMode selectedMode;
  final ValueChanged<OnboardingPrayerSetupMode> onSelected;
  final VoidCallback onOpenPrayerSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView(
      children: [
        OnboardingPermissionCard(
          title: l10n.onboardingPrayerTimesTitle,
          description: l10n.onboardingPrayerTimesDescription,
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.my_location_rounded,
          title: l10n.onboardingUseCurrentLocation,
          description: l10n.onboardingUseCurrentLocationDescription,
          selected:
              selectedMode == OnboardingPrayerSetupMode.useCurrentLocation,
          onTap: () {
            onSelected(OnboardingPrayerSetupMode.useCurrentLocation);
            onOpenPrayerSettings();
          },
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.edit_location_alt_outlined,
          title: l10n.onboardingManualLocation,
          description: l10n.onboardingManualLocationDescription,
          selected: selectedMode == OnboardingPrayerSetupMode.manualLocation,
          onTap: () {
            onSelected(OnboardingPrayerSetupMode.manualLocation);
            onOpenPrayerSettings();
          },
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.location_off_outlined,
          title: l10n.onboardingSkipLocation,
          description: l10n.onboardingSkipLocationDescription,
          selected: selectedMode == OnboardingPrayerSetupMode.skip,
          onTap: () => onSelected(OnboardingPrayerSetupMode.skip),
          accent: tokens.textMuted,
        ),
      ],
    );
  }
}
