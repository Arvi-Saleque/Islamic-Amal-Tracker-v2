import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../reminder_sheet.dart';

class NextReminderFocusCard extends StatelessWidget {
  const NextReminderFocusCard({required this.reminder, super.key});

  final ReminderRule reminder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final summary = reminderSummary(context, reminder);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.settingsAccent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: tokens.settingsAccent.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        child: Stack(
          children: [
            IgnorePointer(
              ignoring: true,
              child: Positioned(
                right: -10,
                bottom: -10,
                child: Icon(
                  Icons.alarm_rounded,
                  size: 100,
                  color: tokens.settingsAccent.withValues(alpha: 0.03),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.settingsAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(tokens.pillRadius),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 14,
                              color: tokens.settingsAccent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.nextReminder,
                              style: TextStyle(
                                color: tokens.settingsAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (reminder.note != null && reminder.note!.isNotEmpty)
                        Icon(
                          Icons.sticky_note_2_outlined,
                          size: 16,
                          color: tokens.textMuted,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PremiumRoundIconBadge(
                        icon: Icons.timer_outlined,
                        accent: tokens.settingsAccent,
                        size: 48,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reminder.title,
                              style: textTheme.titleMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (reminder.note != null && reminder.note!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                reminder.note!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 8),
                            if (summary.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.cardBackgroundSoft ?? tokens.cardBackground,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: tokens.borderColor.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 12,
                                      color: tokens.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      summary,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: tokens.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    height: 4,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tokens.settingsAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.settingsAccent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
