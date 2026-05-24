import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/theme/app_theme_preview.dart';
import '../../../../core/theme/theme_controller.dart';
import 'settings_section_card.dart';

class AppearanceSettingsCard extends ConsumerWidget {
  const AppearanceSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedTheme = ref.watch(themeControllerProvider);

    return SettingsSectionCard(
      title: l10n.settingsAppearanceTitle,
      description: l10n.settingsAppearanceDescription,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;

          final cards = [
            _ThemeOptionCard(
              preset: AppThemePreset.iamLight,
              title: l10n.settingsThemeLightTitle,
              description: l10n.settingsThemeLightDescription,
              selected: selectedTheme == AppThemePreset.iamLight,
              onTap: () {
                ref
                    .read(themeControllerProvider.notifier)
                    .selectTheme(AppThemePreset.iamLight);
              },
            ),
            _ThemeOptionCard(
              preset: AppThemePreset.iamDark,
              title: l10n.settingsThemeDarkTitle,
              description: l10n.settingsThemeDarkDescription,
              selected: selectedTheme == AppThemePreset.iamDark,
              onTap: () {
                ref
                    .read(themeControllerProvider.notifier)
                    .selectTheme(AppThemePreset.iamDark);
              },
            ),
          ];

          if (compact) {
            return Column(
              children: [
                cards[0],
                const SizedBox(height: AppSpacing.sm),
                cards[1],
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: cards[1]),
            ],
          );
        },
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.preset,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    // Use previewColors from the preset definition
    final colors = preset.previewColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? tokens.primaryAccent.withValues(alpha: 0.06)
                : tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: selected ? tokens.primaryAccent : tokens.borderColor,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Swatch Preview
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: SizedBox(
                  height: AppSpacing.xl,
                  child: Row(
                    children: [
                      for (final color in colors)
                        Expanded(child: ColoredBox(color: color)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: selected
                            ? colorScheme.onSurface
                            : tokens.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: tokens.primaryAccent,
                      size: 16,
                    )
                  else
                    Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: tokens.borderColor,
                      size: 16,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                  fontSize: 10,
                  height: AppLineHeights.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
