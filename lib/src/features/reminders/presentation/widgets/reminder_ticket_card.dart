import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reminder_repository.dart';
import '../controllers/reminder_sheet_submit_controller.dart';
import '../providers/reminders_providers.dart';
import '../reminder_sheet.dart';
import 'next_reminder_focus_card.dart';
import 'reminder_schedule_helpers.dart';
import 'reminders_list.dart';

class ReminderTicketCard extends ConsumerWidget {
  const ReminderTicketCard({required this.rule, super.key});

  final ReminderRule rule;

  ReminderTargetType get _targetType => reminderTargetTypeFor(rule);

  String _scheduleTypeLabel(AppLocalizations l10n) {
    if (rule.scheduleType == ReminderScheduleType.beforePrayer.value) {
      return l10n.beforePrayer;
    }
    if (rule.scheduleType == ReminderScheduleType.afterPrayer.value) {
      return l10n.afterPrayer;
    }
    return l10n.fixedTime;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            ? colorFromToken(tokens, category.colorToken)
            : tokens.settingsAccent,
    };

    final icon = switch (_targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
      ReminderTargetType.custom =>
        category != null
            ? iconFromKey(category.iconKey)
            : Icons.notifications_none_outlined,
    };

    final targetLabel = switch (_targetType) {
      ReminderTargetType.trackerItem => l10n.typeTracker,
      ReminderTargetType.duaEntry => l10n.typeDua,
      ReminderTargetType.prayer => l10n.typePrayer,
      ReminderTargetType.custom =>
        category != null
            ? getLocalizedCategoryName(context, category.name)
            : l10n.custom,
    };

    final scheduleLabel = _scheduleTypeLabel(l10n);
    final timeText = formatReminderFullScheduleSummary(context, rule);
    final days = decodeReminderDaysOfWeek(rule.daysOfWeek);
    final isEveryDay = days.isEmpty || days.length == 7;
    final noteText = rule.note;
    final showNote = noteText != null && noteText.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.1 : 0.05),
            tokens.cardBackground,
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accent, accent.withValues(alpha: 0.35)],
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: 12,
              top: -6,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.pageBackground,
                  border: Border.all(color: accent.withValues(alpha: 0.15)),
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: 12,
              bottom: -6,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.pageBackground,
                  border: Border.all(color: accent.withValues(alpha: 0.15)),
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: 48,
              top: 0,
              bottom: 0,
              child: CustomPaint(
                size: const Size(1, double.infinity),
                painter: _TicketPerforationPainter(
                  color: tokens.borderColor.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(width: 5),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _openSheet(context, category, accent, icon),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PremiumRoundIconBadge(icon: icon, accent: accent),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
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
                                  if (showNote) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      noteText,
                                      maxLines: 2,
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
                                        label: targetLabel,
                                        color: accent,
                                      ),
                                      _buildChip(
                                        label: scheduleLabel,
                                        color: tokens.settingsAccent,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  if (timeText.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            tokens.cardBackgroundSoft,
                                            tokens.elevatedCardBackground,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: accent.withValues(alpha: 0.18),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.schedule_rounded,
                                            size: 13,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              timeText,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: tokens.textSecondary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 11,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (!isEveryDay) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    _RepeatDots(days: days, accent: accent),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    right: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                  ),
                  child: Column(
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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

class _TicketPerforationPainter extends CustomPainter {
  _TicketPerforationPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashHeight = 4.0;
    const gap = 4.0;
    var y = 8.0;
    while (y < size.height - 8) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dashHeight), paint);
      y += dashHeight + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _TicketPerforationPainter oldDelegate) => false;
}

class _RepeatDots extends StatelessWidget {
  const _RepeatDots({required this.days, required this.accent});

  final List<int> days;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: List.generate(7, (index) {
        final weekday = index + 1;
        final active = days.contains(weekday);
        return Padding(
          padding: EdgeInsets.only(right: index < 6 ? 4 : 0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? accent
                  : tokens.borderColor.withValues(alpha: 0.45),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.35),
                        blurRadius: 4,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
