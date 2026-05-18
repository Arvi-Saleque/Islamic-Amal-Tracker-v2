import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../widgets/onboarding_choice_card.dart';

class ThemeStep extends StatelessWidget {
  const ThemeStep({
    required this.selectedTheme,
    required this.onSelected,
    super.key,
  });

  final AppThemePreset selectedTheme;
  final ValueChanged<AppThemePreset> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return ListView.separated(
      itemCount: AppThemePreset.values.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final theme = AppThemePreset.values[index];
        return OnboardingChoiceCard(
          icon: Icons.palette_outlined,
          title: _themeLabel(theme, l10n),
          description: l10n.onboardingThemeChoiceDescription,
          selected: selectedTheme == theme,
          onTap: () => onSelected(theme),
          accent: tokens.settingsAccent,
        );
      },
    );
  }
}

String _themeLabel(AppThemePreset theme, AppLocalizations l10n) {
  return switch (theme) {
    AppThemePreset.minimalWhite => l10n.themeMinimalWhite,
    AppThemePreset.softGreen => l10n.themeSoftGreen,
    AppThemePreset.ivoryGold => l10n.themeIvoryGold,
    AppThemePreset.blackGold => l10n.themeBlackGold,
    AppThemePreset.ramadanEmber => l10n.themeRamadanEmber,
    AppThemePreset.mosqueAqua => l10n.themeMosqueAqua,
    AppThemePreset.emeraldEmber => l10n.themeEmeraldEmber,
    AppThemePreset.deepTealNight => l10n.themeDeepTealNight,
    AppThemePreset.manuscriptSepia => l10n.themeManuscriptSepia,
    AppThemePreset.lanternGold => l10n.themeLanternGold,
    AppThemePreset.iamLight => l10n.themeIamLight,
    AppThemePreset.iamDark => l10n.themeIamDark,
  };
}
