import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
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
    double totalProgressSum = 0;
    int completedPlans = 0;
    final totalPlans = items.length;

    for (final item in items) {
      final log = logsByItemId[item.id];
      final progress = readingProgressFor(item, log);

      totalProgressSum += progress;
      if (progress >= 1.0) {
        completedPlans++;
      }
    }

    if (items.isEmpty) {
      return PremiumEmptyState(
        icon: Icons.auto_stories_rounded,
        title: l10n.noReadingItems,
        body: l10n.addFirstReading,
        accentColor: context.tokens.readingAccent,
        action: FilledButton.icon(
          onPressed: onAddPressed,
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.addReading),
        ),
      );
    }

    final averageProgress = totalPlans > 0
        ? totalProgressSum / totalPlans
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReadingFocusCard(
          context,
          averageProgress: averageProgress,
          completedItems: completedPlans,
          totalItems: totalPlans,
        ),
        _buildUnitBreakdown(context, items, logsByItemId),
        const SizedBox(height: AppSpacing.xl),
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
    );
  }
}

Widget _buildReadingFocusCard(
  BuildContext context, {
  required double averageProgress,
  required int completedItems,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final percent = (averageProgress * 100).round();

  return PremiumCard(
    padding: const EdgeInsets.all(AppSpacing.lg),
    glow: true,
    accent: tokens.readingAccent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.dailyReadingFocus,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.readingFocusSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            PremiumRoundBadge(
              icon: Icons.auto_stories_rounded,
              color: tokens.readingAccent,
              size: 48,
              iconSize: 24,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$percent%',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: tokens.readingAccent,
                fontWeight: FontWeight.w900,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$completedItems/$totalItems',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  l10n.plansCompleted,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumProgressBar(
          progress: averageProgress,
          color: tokens.readingAccent,
          height: 8,
        ),
      ],
    ),
  );
}

Widget _buildUnitBreakdown(
  BuildContext context,
  List<TrackerItem> items,
  Map<String, ReadingLog> logsByItemId,
) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final unitMap = <ReadingUnit, _UnitProgress>{};

  for (final item in items) {
    final log = logsByItemId[item.id];
    final unit = readingUnitFromValue(log?.unit ?? item.unit);
    final target = readingTargetFor(item, log);
    final completed = log?.completedValue ?? 0;

    if (target > 0 || completed > 0) {
      if (!unitMap.containsKey(unit)) {
        unitMap[unit] = _UnitProgress();
      }
      unitMap[unit]!.target += target;
      unitMap[unit]!.completed += completed;
    }
  }

  if (unitMap.isEmpty) return const SizedBox.shrink();

  return Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final entry in unitMap.entries)
          PremiumMetricChip(
            icon: Icons.track_changes_rounded,
            label: entry.key.label(l10n),
            value: entry.value.target > 0
                ? '${numberText(entry.value.completed)}/${numberText(entry.value.target)}'
                : numberText(entry.value.completed),
            accent: tokens.readingAccent,
          ),
      ],
    ),
  );
}

class _UnitProgress {
  double target = 0;
  double completed = 0;
}
