import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../models/onboarding_mode.dart';
import '../models/onboarding_starter_preset.dart';
import '../widgets/onboarding_choice_card.dart';

class SetupModeStep extends StatelessWidget {
  const SetupModeStep({
    required this.selectedMode,
    required this.selectedPreset,
    required this.onModeSelected,
    required this.onPresetSelected,
    super.key,
  });

  final OnboardingMode selectedMode;
  final OnboardingStarterPreset selectedPreset;
  final ValueChanged<OnboardingMode> onModeSelected;
  final ValueChanged<OnboardingStarterPreset> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingSetupModeTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingSetupModeSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        OnboardingChoiceCard(
          icon: Icons.tune_rounded,
          title: l10n.onboardingManualMode,
          description: l10n.onboardingManualModeDescription,
          selected: selectedMode == OnboardingMode.manual,
          onTap: () => onModeSelected(OnboardingMode.manual),
          accent: tokens.amalAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final preset in OnboardingStarterPreset.values) ...[
          OnboardingChoiceCard(
            icon: _presetIcon(preset),
            title: preset.label(l10n),
            description: preset.description(l10n),
            selected:
                selectedMode == OnboardingMode.guided &&
                selectedPreset == preset,
            onTap: () => onPresetSelected(preset),
            accent: tokens.amalAccent,
          ),
          if (preset != OnboardingStarterPreset.values.last)
            const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

IconData _presetIcon(OnboardingStarterPreset preset) {
  return switch (preset) {
    OnboardingStarterPreset.balanced => Icons.auto_awesome_rounded,
    OnboardingStarterPreset.prayerFocused => Icons.mosque_outlined,
    OnboardingStarterPreset.dhikrQuran => Icons.menu_book_outlined,
    OnboardingStarterPreset.studentBusy => Icons.light_mode_outlined,
  };
}
