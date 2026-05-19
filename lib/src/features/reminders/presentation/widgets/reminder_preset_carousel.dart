import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_presets.dart';
import 'reminder_schedule_helpers.dart';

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
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.xs),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: tokens.primaryAccent,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.quickPresets,
                style: TextStyle(
                  color: tokens.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
          child: Text(
            l10n.suggestions,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(
          height: 162,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            padding: const EdgeInsets.only(right: AppSpacing.md),
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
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

  String _getScheduleHint(BuildContext context, AppLocalizations l10n) {
    return formatPresetScheduleSummaryFromPreset(context, preset);
  }

  String _getLocalizedCategory(AppLocalizations l10n, String name) {
    return switch (name.toLowerCase()) {
      'worship' => l10n.worship,
      'personal' => l10n.personal,
      _ => name,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = _getColorFromToken(tokens, preset.colorToken);
    final icon = _getIconFromKey(preset.iconKey);
    final title = _getLocalizedTitle(l10n, preset.titleKey);
    final scheduleHint = _getScheduleHint(context, l10n);
    final categoryLabel = _getLocalizedCategory(l10n, preset.categoryName);

    return SizedBox(
      width: 138,
      child: PremiumNoorCard(
        onTap: onTap,
        accent: accent,
        backgroundIcon: icon,
        compact: true,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: PremiumRoundIconBadge(
                icon: icon,
                accent: accent,
                size: 38,
              ),
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              scheduleHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: accent.withValues(alpha: 0.2)),
              ),
              child: Text(
                categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: accent,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
