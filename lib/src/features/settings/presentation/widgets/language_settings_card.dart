import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'settings_section_card.dart';

class LanguageSettingsCard extends ConsumerWidget {
  const LanguageSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final currentLocale = ref.watch(localeControllerProvider);

    return SettingsSectionCard(
      title: l10n.settingsLanguageTitle,
      description: l10n.settingsLanguageDescription,
      child: Column(
        children: [
          _LanguageOptionTile(
            title: l10n.settingsLanguageSystem,
            description: l10n.settingsLanguageSystemDescription,
            selected: currentLocale == null,
            onTap: () {
              ref.read(localeControllerProvider.notifier).useSystemLocale();
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _LanguageOptionTile(
            title: l10n.settingsLanguageEnglish,
            description: l10n.settingsLanguageEnglishDescription,
            selected: currentLocale?.languageCode == 'en',
            onTap: () {
              ref
                  .read(localeControllerProvider.notifier)
                  .setLocale(const Locale('en'));
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _LanguageOptionTile(
            title: l10n.settingsLanguageBangla,
            description: l10n.settingsLanguageBanglaDescription,
            selected: currentLocale?.languageCode == 'bn',
            onTap: () {
              ref
                  .read(localeControllerProvider.notifier)
                  .setLocale(const Locale('bn'));
            },
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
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
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: selected
                            ? colorScheme.onSurface
                            : tokens.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.65,
                        ),
                        height: AppLineHeights.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: tokens.primaryAccent,
                  size: 20,
                )
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  color: tokens.borderColor,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
