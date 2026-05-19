import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/reminders_providers.dart';
import 'reminder_schedule_helpers.dart';
import 'reminders_list.dart';

class NextReminderFocusCard extends ConsumerWidget {
  const NextReminderFocusCard({required this.reminder, super.key});

  final ReminderRule reminder;

  Color _accentForRule(AppThemeTokens tokens, ReminderCategory? category) {
    final targetType = reminderTargetTypeFor(reminder);
    return switch (targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
      ReminderTargetType.custom =>
        category != null
            ? colorFromToken(tokens, category.colorToken)
            : tokens.settingsAccent,
    };
  }

  IconData _iconForRule(ReminderCategory? category) {
    final targetType = reminderTargetTypeFor(reminder);
    return switch (targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
      ReminderTargetType.custom =>
        category != null
            ? iconFromKey(category.iconKey)
            : Icons.notifications_none_outlined,
    };
  }

  String _categoryLabel(
    BuildContext context,
    ReminderCategory? category,
    AppLocalizations l10n,
  ) {
    final targetType = reminderTargetTypeFor(reminder);
    if (targetType == ReminderTargetType.trackerItem) return l10n.typeTracker;
    if (targetType == ReminderTargetType.duaEntry) return l10n.typeDua;
    if (targetType == ReminderTargetType.prayer) return l10n.typePrayer;
    if (category != null) {
      return getLocalizedCategoryName(context, category.name);
    }
    return l10n.custom;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categories =
        ref.watch(reminderCategoriesProvider).asData?.value ?? [];
    final category = reminder.categoryId != null
        ? categories.cast<ReminderCategory?>().firstWhere(
            (c) => c?.id == reminder.categoryId,
            orElse: () => null,
          )
        : null;

    final accent = _accentForRule(tokens, category);
    final icon = _iconForRule(category);
    final scheduleTime = formatReminderScheduleTime(context, reminder);
    final repeatSummary = formatReminderRepeatSummary(context, reminder);
    final scheduleSummary = formatReminderFullScheduleSummary(
      context,
      reminder,
    );
    final categoryLabel = _categoryLabel(context, category, l10n);
    final noteText = reminder.note;
    final showNote = noteText != null && noteText.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.2 : 0.11),
            tokens.cardBackground,
            tokens.cardBackgroundSoft,
          ],
          stops: const [0, 0.55, 1],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.09),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: -12,
              bottom: -16,
              child: Icon(
                Icons.alarm_rounded,
                size: 110,
                color: accent.withValues(alpha: 0.05),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: -20,
              top: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tokens.primaryAccent.withValues(alpha: 0.1),
                      tokens.primaryAccent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: 12,
              top: 12,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.12)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.18),
                            accent.withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 14,
                            color: accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.nextReminder,
                            style: TextStyle(
                              color: accent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _CategoryChip(label: categoryLabel, color: accent),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumRoundIconBadge(icon: icon, accent: accent, size: 48),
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
                          if (showNote) ...[
                            const SizedBox(height: 4),
                            Text(
                              noteText,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          if (scheduleSummary.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: 0.06),
                                    tokens.elevatedCardBackground,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 14,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      scheduleSummary,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: tokens.textSecondary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _TimelineStrip(
                  accent: accent,
                  scheduleTime: scheduleTime,
                  repeatSummary: repeatSummary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.25)),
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
}

class _TimelineStrip extends StatelessWidget {
  const _TimelineStrip({
    required this.accent,
    required this.scheduleTime,
    required this.repeatSummary,
  });

  final Color accent;
  final String scheduleTime;
  final String repeatSummary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (scheduleTime.isNotEmpty) ...[
              Icon(Icons.schedule_rounded, size: 12, color: accent),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  scheduleTime,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 5,
            width: double.infinity,
            child: Stack(
              children: [
                IgnorePointer(
                  ignoring: true,
                  child: Container(color: accent.withValues(alpha: 0.12)),
                ),
                IgnorePointer(
                  ignoring: true,
                  child: FractionallySizedBox(
                    widthFactor: 0.35,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accent.withValues(alpha: 0.5), accent],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  ignoring: true,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: 0.35,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accent,
                              border: Border.all(
                                color: tokens.cardBackground,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (repeatSummary.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            repeatSummary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

Color colorFromToken(AppThemeTokens tokens, String? colorToken) {
  return switch (colorToken) {
    'settings' => tokens.settingsAccent,
    'prayer' => tokens.prayer,
    'amal' => tokens.amal,
    'dua' => tokens.dua,
    'reading' => tokens.primaryAccent,
    _ => tokens.settingsAccent,
  };
}

IconData iconFromKey(String? iconKey) {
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
