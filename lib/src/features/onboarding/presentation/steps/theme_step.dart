import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_options.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/cards/app_theme_choice_card.dart';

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
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.onboardingThemeTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingThemeSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        for (final theme in appThemePresetOptions) ...[
          AppThemeChoiceCard(
            preset: theme,
            title: theme.localizedLabel(l10n),
            selected: selectedTheme == theme,
            onTap: () => onSelected(theme),
          ),
          if (theme != appThemePresetOptions.last)
            const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
