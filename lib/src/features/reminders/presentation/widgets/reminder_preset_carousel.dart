import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_presets.dart';

class ReminderPresetCarousel extends StatelessWidget {
  const ReminderPresetCarousel({
    required this.presets,
    required this.onPresetTap,
    super.key,
  });

  final List<ReminderPreset> presets;
  final void Function(ReminderPreset) onPresetTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Text(
            l10n.quickPresets,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            padding: const EdgeInsets.only(right: AppSpacing.md),
            itemBuilder: (context, index) {
              final preset = presets[index];
              return _PresetCard(
                preset: preset,
                onTap: () => onPresetTap(preset),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({required this.preset, required this.onTap});

  final ReminderPreset preset;
  final VoidCallback onTap;

  Color _getColorFromToken(AppThemeTokens tokens, String? colorToken) {
    return switch (colorToken) {
      'settings' => tokens.settingsAccent,
      'prayer' => tokens.prayer,
      'amal' => tokens.amal,
      'dua' => tokens.dua,
      'reading' => tokens.primaryAccent,
      _ => tokens.settingsAccent,
    };
  }

  IconData _getIconFromKey(String? iconKey) {
    return switch (iconKey) {
      'mosque_rounded' => Icons.mosque_rounded,
      'restaurant_rounded' => Icons.restaurant_rounded,
      'wb_sunny_rounded' => Icons.wb_sunny_rounded,
      'brightness_5_rounded' => Icons.brightness_5_rounded,
      'nights_stay_rounded' => Icons.nights_stay_rounded,
      'menu_book_rounded' => Icons.menu_book_rounded,
      'auto_stories_rounded' => Icons.auto_stories_rounded,
      'favorite_rounded' => Icons.favorite_rounded,
      'volunteer_activism_rounded' => Icons.volunteer_activism_rounded,
      _ => Icons.notifications_none_outlined,
    };
  }

  String _getLocalizedTitle(AppLocalizations l10n, String titleKey) {
    return switch (titleKey) {
      'tahajjudReminder' => l10n.tahajjudReminder,
      'suhurReminder' => l10n.suhurReminder,
      'chashtDuhaReminder' => l10n.chashtDuhaReminder,
      'morningAzkarReminder' => l10n.morningAzkarReminder,
      'eveningAzkarReminder' => l10n.eveningAzkarReminder,
      'fridaySurahKahfReminder' => l10n.fridaySurahKahfReminder,
      'dailyQuranReminder' => l10n.dailyQuranReminder,
      'istighfarReminder' => l10n.istighfarReminder,
      'salawatReminder' => l10n.salawatReminder,
      'sadaqahReminder' => l10n.sadaqahReminder,
      _ => titleKey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = _getColorFromToken(tokens, preset.colorToken);
    final icon = _getIconFromKey(preset.iconKey);
    final title = _getLocalizedTitle(l10n, preset.titleKey);

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          width: 130,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PremiumRoundIconBadge(icon: icon, accent: accent, size: 36),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      preset.categoryName,
                      style: TextStyle(
                        color: accent,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
