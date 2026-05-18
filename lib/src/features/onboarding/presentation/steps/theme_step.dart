import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preview.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';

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
            fontWeight: FontWeight.w900,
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
        for (final theme in AppThemePreset.values) ...[
          _ThemeChoiceCard(
            theme: theme,
            label: _themeLabel(theme, l10n),
            selected: selectedTheme == theme,
            onTap: () => onSelected(theme),
          ),
          if (theme != AppThemePreset.values.last)
            const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _ThemeChoiceCard extends StatelessWidget {
  const _ThemeChoiceCard({
    required this.theme,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset theme;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final previewColors = theme.previewColors;
    final accent = previewColors[1];
    final radius = BorderRadius.circular(tokens.cardRadius);
    final backgroundColor = selected
        ? Color.alphaBlend(
            accent.withValues(alpha: 0.10),
            tokens.cardBackgroundSoft,
          )
        : tokens.cardBackground;
    final borderColor = selected
        ? accent
        : Color.alphaBlend(accent.withValues(alpha: 0.18), tokens.borderColor);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: radius,
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Padding(
            padding: EdgeInsets.all(tokens.cardPadding),
            child: Row(
              children: [
                _ThemePreviewSurface(colors: previewColors),
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: AppSpacing.xs,
                  height: AppIconSizes.badge,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(AppRadius.badge),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: Container(
                    width: AppIconSizes.standard,
                    height: AppIconSizes.standard,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.14),
                      border: Border.all(color: accent.withValues(alpha: 0.38)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.check_rounded,
                      color: accent,
                      size: AppIconSizes.option,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePreviewSurface extends StatelessWidget {
  const _ThemePreviewSurface({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      width: AppIconSizes.listLabel,
      height: AppIconSizes.badge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final color in colors) Expanded(child: ColoredBox(color: color)),
        ],
      ),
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
