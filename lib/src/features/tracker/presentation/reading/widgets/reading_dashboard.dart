import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import 'reading_helpers.dart';
import 'reading_item_card.dart';
import 'reading_list_title.dart';

class ReadingDashboard extends StatelessWidget {
  const ReadingDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
    super.key,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<ReadingLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final totalCompleted = logs.fold<double>(
      0,
      (sum, log) => sum + log.completedValue,
    );
    final totalTarget = items.fold<double>(
      0,
      (sum, item) => sum + readingTargetFor(item, logsByItemId[item.id]),
    );
    final completedItems = items.where((item) {
      final target = readingTargetFor(item, logsByItemId[item.id]);
      final completed = logsByItemId[item.id]?.completedValue ?? 0;
      return target > 0 && completed >= target;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadingProgressCard(
          context,
          completedValue: totalCompleted,
          targetValue: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.menu_book_rounded,
            title: l10n.noReadingItems,
            body: l10n.addFirstReading,
            accentColor: context.tokens.readingAccent,
            action: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReading),
            ),
          )
        else ...[
          ReadingListTitle(onAddPressed: onAddPressed),
          const SizedBox(height: AppSpacing.md),
          for (final item in items) ...[
            ReadingItemCard(
              date: date,
              item: item,
              log: logsByItemId[item.id],
              category: findReadingCategory(categories, item.categoryId),
              reminder: remindersByItemId[item.id],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

Widget _buildReadingProgressCard(
  BuildContext context, {
  required double completedValue,
  required double targetValue,
  required int completedItems,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = targetValue == 0
      ? 0.0
      : (completedValue / targetValue).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.readingProgress,
    subtitle: l10n.totalReadingToday,
    progress: progress,
    icon: Icons.auto_graph_rounded,
    accent: tokens.readingAccent,
    valueLabel: '$percent%',
    heroValue: numberText(completedValue),
    heroLabel: l10n.totalReadingToday,
    backgroundIcon: Icons.auto_stories_rounded,
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.completed,
        value: '$completedItems/$totalItems',
        accent: tokens.readingAccent,
      ),
      PremiumMetricChip(
        icon: Icons.flag_rounded,
        label: l10n.targetValue,
        value: targetValue == 0 ? l10n.noTarget : numberText(targetValue),
        accent: tokens.readingAccent,
      ),
    ],
  );
}
