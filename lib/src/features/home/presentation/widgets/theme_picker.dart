import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preview.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    required this.selectedTheme,
    required this.onThemeSelected,
    super.key,
  });

  final AppThemePreset selectedTheme;
  final ValueChanged<AppThemePreset> onThemeSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.themeSectionTitle,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.themeSectionDescription,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final theme in AppThemePreset.values) ...[
          _ThemeOption(
            theme: theme,
            selected: selectedTheme == theme,
            onTap: () => onThemeSelected(theme),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumCard(
      onTap: onTap,
      selected: selected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          _ThemeSwatch(theme: theme),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              theme.label(l10n),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected
                ? tokens.successColor
                : colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme});

  final AppThemePreset theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.previewColors;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox(
        width: AppIconSizes.standard,
        height: AppIconSizes.swatchHeight,
        child: Row(
          children: [
            for (final color in colors)
              Expanded(child: ColoredBox(color: color)),
          ],
        ),
      ),
    );
  }
}

extension AppThemePresetPresentation on AppThemePreset {
  String label(AppLocalizations l10n) {
    return switch (this) {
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
}
