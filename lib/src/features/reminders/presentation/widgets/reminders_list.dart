import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/notifications/prayer_notification_payload.dart';
import '../../data/reminder_repository.dart';
import '../controllers/reminder_sheet_submit_controller.dart';
import '../reminder_sheet.dart';
import 'reminder_weekday_selector.dart';

class RemindersList extends ConsumerWidget {
  const RemindersList({required this.rules, super.key});

  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        for (int i = 0; i < rules.length; i++) ...[
          _PremiumReminderCard(rule: rules[i]),
          if (i < rules.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _PremiumReminderCard extends ConsumerWidget {
  const _PremiumReminderCard({required this.rule});

  final ReminderRule rule;

  ReminderTargetType get _targetType {
    return ReminderTargetType.values.firstWhere(
      (e) => e.value == rule.targetType,
      orElse: () => ReminderTargetType.trackerItem,
    );
  }

  Color _accentFor(AppThemeTokens tokens) {
    return switch (_targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
    };
  }

  IconData get _icon {
    return switch (_targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accentFor(tokens);
    final l10n = AppLocalizations.of(context);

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

    // Build repeat days
    final days = decodeReminderDaysOfWeek(rule.daysOfWeek);
    String daysLabel = (days.isEmpty || days.length == 7)
        ? l10n.everyDay
        : days.map((day) => reminderWeekdayLabel(context, day)).join(', ');

    return PremiumCard(
      accent: accent,
      onTap: () => _openSheet(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(icon: _icon, accent: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        rule.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _buildChip(
                      context,
                      label: scheduleLabel,
                      color: tokens.settingsAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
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
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: tokens.textMuted,
              size: 20,
            ),
            color: tokens.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.panelRadius),
              side: BorderSide(color: tokens.borderColor),
            ),
            onSelected: (value) {
              if (value == 'edit') {
                _openSheet(context);
              } else if (value == 'delete') {
                _confirmDelete(context, ref, l10n);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: tokens.textPrimary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l10n.edit,
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: tokens.dangerColor,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l10n.delete,
                      style: TextStyle(color: tokens.dangerColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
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

  void _openSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: _targetType,
        targetId: rule.targetId,
        title: rule.title,
        accentColor: _accentFor(context.tokens),
        icon: _icon,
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
