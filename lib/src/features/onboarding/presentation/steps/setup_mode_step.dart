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

    return ListView(
      children: [
        OnboardingChoiceCard(
          icon: Icons.tune_rounded,
          title: l10n.onboardingManualMode,
          description: l10n.onboardingManualModeDescription,
          selected: selectedMode == OnboardingMode.manual,
          onTap: () => onModeSelected(OnboardingMode.manual),
          accent: tokens.amalAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          icon: Icons.auto_awesome_rounded,
          title: l10n.onboardingPresetMode,
          description: l10n.onboardingPresetModeDescription,
          selected: selectedMode == OnboardingMode.guided,
          onTap: () => onModeSelected(OnboardingMode.guided),
          accent: tokens.amalAccent,
        ),
        if (selectedMode == OnboardingMode.guided) ...[
          const SizedBox(height: AppSpacing.lg),
          for (final preset in OnboardingStarterPreset.values) ...[
            OnboardingChoiceCard(
              icon: Icons.checklist_rounded,
              title: preset.label(l10n),
              description: _presetDescription(preset, l10n),
              selected: selectedPreset == preset,
              onTap: () => onPresetSelected(preset),
              accent: tokens.amalAccent,
            ),
            if (preset != OnboardingStarterPreset.values.last)
              const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

String _presetDescription(
  OnboardingStarterPreset preset,
  AppLocalizations l10n,
) {
  return switch (preset) {
    OnboardingStarterPreset.gentle => l10n.onboardingPresetGentleDescription,
    OnboardingStarterPreset.balanced =>
      l10n.onboardingPresetBalancedDescription,
    OnboardingStarterPreset.focused => l10n.onboardingPresetFocusedDescription,
  };
}
