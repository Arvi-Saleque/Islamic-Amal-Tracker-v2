import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_presets.dart';
import 'reminder_schedule_helpers.dart';

class ReminderLaunchpadEmptyState extends StatelessWidget {
  const ReminderLaunchpadEmptyState({
    required this.onCreatePressed,
    required this.onBrowsePresetsPressed,
    required this.onPresetTap,
    super.key,
  });

  final VoidCallback onCreatePressed;
  final VoidCallback onBrowsePresetsPressed;
  final void Function(ReminderPreset) onPresetTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = tokens.settingsAccent;
    final gold = tokens.primaryAccent;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            gold.withValues(alpha: isDark ? 0.1 : 0.06),
            accent.withValues(alpha: isDark ? 0.12 : 0.06),
            tokens.cardBackground,
          ],
        ),
        border: Border.all(color: gold.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: gold.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IgnorePointer(
                    ignoring: true,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            gold.withValues(alpha: 0.22),
                            gold.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: true,
                    child: Icon(
                      Icons.notifications_outlined,
                      size: 72,
                      color: accent.withValues(alpha: isDark ? 0.4 : 0.28),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: true,
                    child: Positioned(
                      right: 24,
                      top: 4,
                      child: Icon(
                        Icons.star_rounded,
                        size: 28,
                        color: gold.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: true,
                    child: Positioned(
                      left: 20,
                      bottom: 8,
                      child: Icon(
                        Icons.nights_stay_rounded,
                        size: 24,
                        color: tokens.prayer.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: true,
                    child: Positioned(
                      right: 16,
                      bottom: 16,
                      child: Icon(
                        Icons.mosque_rounded,
                        size: 22,
                        color: tokens.prayer.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    ignoring: true,
                    child: Positioned(
                      left: 36,
                      top: 16,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noRemindersYet,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.noRemindersDescription,
              style: TextStyle(color: tokens.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            PremiumPillButton(
              label: l10n.newReminder,
              leadingIcon: Icons.add_rounded,
              accentColor: accent,
              onPressed: onCreatePressed,
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: onBrowsePresetsPressed,
              child: Text(
                l10n.quickPresets,
                style: TextStyle(color: gold, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Align(
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 14, color: gold),
                  const SizedBox(width: 6),
                  Text(
                    l10n.suggestions,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ...reminderPresets.take(4).map((preset) {
              final presetAccent = _colorFromToken(tokens, preset.colorToken);
              final icon = _iconFromKey(preset.iconKey);
              final title = _getLocalizedTitle(l10n, preset.titleKey);
              final hint = formatPresetScheduleSummaryFromPreset(
                context,
                preset,
              );

              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: PremiumCard(
                  onTap: () => onPresetTap(preset),
                  accent: presetAccent,
                  glow: true,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: presetAccent.withValues(alpha: 0.2),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: PremiumRoundIconBadge(
                          icon: icon,
                          accent: presetAccent,
                          size: 36,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: presetAccent),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Color _colorFromToken(AppThemeTokens tokens, String? colorToken) {
    return switch (colorToken) {
      'settings' => tokens.settingsAccent,
      'prayer' => tokens.prayer,
      'amal' => tokens.amal,
      'dua' => tokens.dua,
      'reading' => tokens.primaryAccent,
      _ => tokens.settingsAccent,
    };
  }

  IconData _iconFromKey(String? iconKey) {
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
      _ => Icons.auto_awesome_rounded,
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
}
