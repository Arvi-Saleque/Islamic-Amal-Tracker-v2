import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_presets.dart';
import 'reminders_list.dart'; // For shortWeekdayLabel and getLocalizedCategoryName

class PresetReminderPreviewSheet extends ConsumerWidget {
  const PresetReminderPreviewSheet({required this.preset, super.key});

  final ReminderPreset preset;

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

  String _getScheduleSummary(BuildContext context, AppLocalizations l10n) {
    if (preset.scheduleType == ReminderScheduleType.beforePrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মিনিট পূর্বে ($localizedPrayer)'
          : '${preset.offsetMinutes} minutes before $localizedPrayer';
    } else if (preset.scheduleType == ReminderScheduleType.afterPrayer) {
      final prayer = preset.prayerAnchor ?? 'fajr';
      final localizedPrayer = _getLocalizedPrayer(context, l10n, prayer);
      return l10n.localeName.startsWith('bn')
          ? '${preset.offsetMinutes} মিনিট পর ($localizedPrayer)'
          : '${preset.offsetMinutes} minutes after $localizedPrayer';
    } else {
      final hour = preset.defaultHour ?? 9;
      final minute = preset.defaultMinute ?? 0;
      final time = TimeOfDay(hour: hour, minute: minute);
      return time.format(context);
    }
  }

  String _getLocalizedPrayer(
    BuildContext context,
    AppLocalizations l10n,
    String prayerKey,
  ) {
    return switch (prayerKey.toLowerCase()) {
      'fajr' => l10n.prayerFajr,
      'dhuhr' => l10n.prayerDhuhr,
      'asr' => l10n.prayerAsr,
      'maghrib' => l10n.prayerMaghrib,
      'isha' => l10n.prayerIsha,
      _ => prayerKey,
    };
  }

  String _getRepeatSummary(BuildContext context, AppLocalizations l10n) {
    if (preset.weekdays == null || preset.weekdays!.isEmpty) {
      return l10n.everyDay;
    }
    return preset.weekdays!
        .map((day) {
          return shortWeekdayLabel(context, day);
        })
        .join(', ');
  }

  String _getLocalizedPresetTitle(AppLocalizations l10n) {
    return switch (preset.titleKey) {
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
      _ => preset.titleKey,
    };
  }

  String _getLocalizedPresetNote(AppLocalizations l10n) {
    return switch (preset.defaultNoteKey) {
      'tahajjudReminderNote' => l10n.tahajjudReminderNote,
      'suhurReminderNote' => l10n.suhurReminderNote,
      'chashtDuhaReminderNote' => l10n.chashtDuhaReminderNote,
      'morningAzkarReminderNote' => l10n.morningAzkarReminderNote,
      'eveningAzkarReminderNote' => l10n.eveningAzkarReminderNote,
      'fridaySurahKahfReminderNote' => l10n.fridaySurahKahfReminderNote,
      'dailyQuranReminderNote' => l10n.dailyQuranReminderNote,
      'istighfarReminderNote' => l10n.istighfarReminderNote,
      'salawatReminderNote' => l10n.salawatReminderNote,
      'sadaqahReminderNote' => l10n.sadaqahReminderNote,
      _ => preset.defaultNoteKey,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final accent = _getColorFromToken(tokens, preset.colorToken);
    final icon = _getIconFromKey(preset.iconKey);
    final title = _getLocalizedPresetTitle(l10n);
    final note = _getLocalizedPresetNote(l10n);
    final categoryLabel = getLocalizedCategoryName(
      context,
      preset.categoryName,
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      backgroundColor: tokens.pageBackground,
      surfaceTintColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.presetReminderPreview,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: tokens.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                PremiumCard(
                  accent: accent,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      PremiumRoundIconBadge(icon: icon, accent: accent),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          categoryLabel,
                          style: TextStyle(
                            color: accent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          note,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _buildSummaryRow(
                  context,
                  icon: Icons.schedule_rounded,
                  title: l10n.reminderType,
                  value: _getScheduleSummary(context, l10n),
                ),
                const SizedBox(height: AppSpacing.sm),
                _buildSummaryRow(
                  context,
                  icon: Icons.calendar_today_rounded,
                  title: l10n.everyDay,
                  value: _getRepeatSummary(context, l10n),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.textSecondary,
                          side: BorderSide(color: tokens.borderColor),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              tokens.cardRadius,
                            ),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop(
                            PresetReminderPreviewResult(
                              saveDirectly: false,
                              editSchedule: true,
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                        label: Text(
                          l10n.editSchedule,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tokens.settingsAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              tokens.cardRadius,
                            ),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop(
                            PresetReminderPreviewResult(
                              saveDirectly: true,
                              editSchedule: false,
                            ),
                          );
                        },
                        icon: const Icon(Icons.done_rounded, size: 18),
                        label: Text(
                          l10n.saveReminder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: tokens.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PresetReminderPreviewResult {
  final bool saveDirectly;
  final bool editSchedule;

  PresetReminderPreviewResult({
    required this.saveDirectly,
    required this.editSchedule,
  });
}
