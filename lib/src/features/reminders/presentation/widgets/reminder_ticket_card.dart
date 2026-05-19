import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/notifications/prayer_notification_scheduler.dart';
import '../../data/reminder_repository.dart';
import '../controllers/reminder_sheet_submit_controller.dart';
import '../providers/reminders_providers.dart';
import '../reminder_sheet.dart';

class ReminderTicketCard extends ConsumerWidget {
  const ReminderTicketCard({required this.rule, super.key});

  final ReminderRule rule;

  ReminderTargetType get _targetType {
    return ReminderTargetType.values.firstWhere(
      (e) => e.value == rule.targetType,
      orElse: () => ReminderTargetType.trackerItem,
    );
  }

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
      'person_rounded' => Icons.person_rounded,
      'mosque_rounded' => Icons.mosque_rounded,
      'school_rounded' => Icons.school_rounded,
      'family_restroom_rounded' => Icons.family_restroom_rounded,
      'account_balance_wallet_rounded' => Icons.account_balance_wallet_rounded,
      'favorite_rounded' => Icons.favorite_rounded,
      'label_rounded' => Icons.label_rounded,
      _ => Icons.notifications_none_outlined,
    };
  }

  String _shortWeekdayLabel(BuildContext context, int weekday) {
    final l10n = AppLocalizations.of(context);
    final isBn = l10n.localeName.startsWith('bn');
    if (isBn) {
      return switch (weekday) {
        DateTime.monday => 'সোম',
        DateTime.tuesday => 'মঙ্গল',
        DateTime.wednesday => 'বুধ',
        DateTime.thursday => 'বৃহঃ',
        DateTime.friday => 'শুক্র',
        DateTime.saturday => 'শনি',
        DateTime.sunday => 'রবি',
        _ => '',
      };
    } else {
      return switch (weekday) {
        DateTime.monday => 'Mon',
        DateTime.tuesday => 'Tue',
        DateTime.wednesday => 'Wed',
        DateTime.thursday => 'Thu',
        DateTime.friday => 'Fri',
        DateTime.saturday => 'Sat',
        DateTime.sunday => 'Sun',
        _ => '',
      };
    }
  }

  String _getLocalizedCategoryName(BuildContext context, String name) {
    final l10n = AppLocalizations.of(context);
    return switch (name.toLowerCase()) {
      'personal' => l10n.personal,
      'worship' => l10n.worship,
      'study' => l10n.study,
      'family' => l10n.family,
      'finance' => l10n.finance,
      'health' => l10n.health,
      'other' => l10n.other,
      _ => name,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    // Resolve category
    final categories =
        ref.watch(reminderCategoriesProvider).asData?.value ?? [];
    final category = rule.categoryId != null
        ? categories.cast<ReminderCategory?>().firstWhere(
            (c) => c?.id == rule.categoryId,
            orElse: () => null,
          )
        : null;

    final accent = switch (_targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
      ReminderTargetType.custom =>
        category != null
            ? _getColorFromToken(tokens, category.colorToken)
            : tokens.settingsAccent,
    };

    final icon = switch (_targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
      ReminderTargetType.custom =>
        category != null
            ? _getIconFromKey(category.iconKey)
            : Icons.notifications_none_outlined,
    };

    // Build target type chip label
    final targetLabel = switch (_targetType) {
      ReminderTargetType.trackerItem => l10n.typeTracker,
      ReminderTargetType.duaEntry => l10n.typeDua,
      ReminderTargetType.prayer => l10n.typePrayer,
      ReminderTargetType.custom =>
        category != null
            ? _getLocalizedCategoryName(context, category.name)
            : l10n.custom,
    };

    // Build schedule chip
    String scheduleLabel;
    if (rule.scheduleType == ReminderScheduleType.beforePrayer.value) {
      scheduleLabel = l10n.beforePrayer;
    } else if (rule.scheduleType == ReminderScheduleType.afterPrayer.value) {
      scheduleLabel = l10n.afterPrayer;
    } else {
      scheduleLabel = l10n.fixedTime;
    }

    // Build time text
    String timeText = '';
    if (rule.scheduleType == ReminderScheduleType.beforePrayer.value ||
        rule.scheduleType == ReminderScheduleType.afterPrayer.value) {
      if (rule.anchorPrayer != null) {
        timeText =
            '${rule.anchorOffset ?? 0} min ${prayerLabel(rule.anchorPrayer!)}';
      }
    } else {
      if (rule.hour != null && rule.minute != null) {
        timeText = TimeOfDay(
          hour: rule.hour!,
          minute: rule.minute!,
        ).format(context);
      }
    }

    // Build repeat days cleanly
    final days = decodeReminderDaysOfWeek(rule.daysOfWeek);
    String daysLabel = (days.isEmpty || days.length == 7)
        ? l10n.everyDay
        : days.map((day) => _shortWeekdayLabel(context, day)).join(', ');

    return InkWell(
      onTap: () => _openSheet(context, category, accent, icon),
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.borderColor),
          boxShadow: [
            BoxShadow(
              color: tokens.shadowColor.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Spine
              Container(width: 4, color: accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PremiumRoundIconBadge(icon: icon, accent: accent),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rule.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (rule.note != null &&
                                rule.note!.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                rule.note!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textMuted,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                _buildChip(
                                  context,
                                  label: targetLabel,
                                  color: accent,
                                ),
                                _buildChip(
                                  context,
                                  label: scheduleLabel,
                                  color: tokens.settingsAccent,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                if (timeText.isNotEmpty) ...[
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 14,
                                    color: tokens.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    timeText,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 14,
                                  color: tokens.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    daysLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.edit_outlined,
                              color: tokens.textMuted,
                              size: 20,
                            ),
                            tooltip: l10n.edit,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            onPressed: () =>
                                _openSheet(context, category, accent, icon),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: tokens.dangerColor.withValues(alpha: 0.8),
                              size: 20,
                            ),
                            tooltip: l10n.delete,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            onPressed: () => _confirmDelete(context, ref, l10n),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(
    BuildContext context, {
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _openSheet(
    BuildContext context,
    ReminderCategory? category,
    Color accent,
    IconData icon,
  ) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: _targetType,
        targetId: rule.targetId,
        title: rule.title,
        accentColor: accent,
        icon: icon,
        note: rule.note,
        categoryId: rule.categoryId,
        reminder: rule,
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final tokens = context.tokens;
        return AlertDialog(
          backgroundColor: tokens.pageBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.panelRadius),
          ),
          title: Text(
            l10n.deleteReminder,
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: Text(
            l10n.deleteReminderConfirm,
            style: TextStyle(color: tokens.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l10n.cancel,
                style: TextStyle(color: tokens.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                ReminderSheetSubmitController(ref).disable(
                  reminder: rule,
                  targetType: _targetType,
                  targetId: rule.targetId,
                );
              },
              child: Text(
                l10n.delete,
                style: TextStyle(
                  color: tokens.dangerColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
