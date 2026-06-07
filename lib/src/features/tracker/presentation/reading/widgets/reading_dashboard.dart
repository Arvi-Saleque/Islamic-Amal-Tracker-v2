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
    super.key,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<ReadingLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;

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
          items: items,
          logsByItemId: logsByItemId,
        ),
        const SizedBox(height: AppSpacing.xl),
        const ReadingListTitle(),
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

class _DynamicCategoryProgress {
  final ReadingType type;
  final ReadingUnit unit;
  double target = 0;
  double completed = 0;

  _DynamicCategoryProgress(this.type, this.unit);
}

Widget _buildReadingFocusCard(
  BuildContext context, {
  required double averageProgress,
  required int completedItems,
  required int totalItems,
  required List<TrackerItem> items,
  required Map<String, ReadingLog> logsByItemId,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final percent = (averageProgress * 100).round();

  // Find next reading
  TrackerItem? nextReading;
  for (final item in items) {
    final progress = readingProgressFor(item, logsByItemId[item.id]);
    if (progress < 1.0) {
      nextReading = item;
      break;
    }
  }

  // Aggregate dynamic items
  final dynamicMap = <String, _DynamicCategoryProgress>{};

  for (final item in items) {
    final log = logsByItemId[item.id];
    final type = inferReadingTypeForItem(item: item, log: log);
    final unit = readingUnitFromValue(log?.unit ?? item.unit);

    final target = readingTargetFor(item, log);
    final completed = log?.completedValue ?? 0;

    if (target > 0 || completed > 0) {
      final key = '${type.value}_${unit.value}';
      if (!dynamicMap.containsKey(key)) {
        dynamicMap[key] = _DynamicCategoryProgress(type, unit);
      }
      dynamicMap[key]!.target += target;
      dynamicMap[key]!.completed += completed;
    }
  }

  return PremiumCard(
    padding: const EdgeInsets.all(AppSpacing.lg),
    glow: true,
    accent: tokens.readingAccent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top section
        Row(
          children: [
            // Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: tokens.readingAccent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.menu_book_rounded,
                color: tokens.readingAccent,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.dailyReadingFocus,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.readingFocusSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.readingAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: tokens.readingAccent,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Today's Mission",
                          style: TextStyle(
                            color: tokens.readingAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Circular progress
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: averageProgress,
                    color: tokens.readingAccent,
                    backgroundColor: tokens.progressTrack,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$percent%',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Done',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Middle section (Plans Completed line)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$completedItems/$totalItems',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    l10n.plansCompleted,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              // Dotted progress line
              Expanded(
                child: _buildProgressLine(
                  context,
                  totalItems,
                  completedItems,
                  tokens,
                ),
              ),
            ],
          ),
        ),

        if (dynamicMap.isNotEmpty) ...[
          const SizedBox(height: 12),
          // Bottom section (Dynamic Categories)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tokens.borderColor.withValues(alpha: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (int i = 0; i < dynamicMap.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 24,
                        color: tokens.borderColor.withValues(alpha: 0.5),
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    _buildDynamicCategoryItem(
                      context,
                      dynamicMap.values.elementAt(i),
                      tokens,
                      l10n,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],

        if (nextReading != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.readingAccent.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: tokens.readingAccent.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: tokens.readingAccent,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  "Next Reading",
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nextReading.title,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: tokens.readingAccent,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _buildDynamicCategoryItem(
  BuildContext context,
  _DynamicCategoryProgress progress,
  AppThemeTokens tokens,
  AppLocalizations l10n,
) {
  IconData iconData;
  Color color;
  String label;

  if (progress.type != ReadingType.custom) {
    label = progress.type.label(l10n);
    switch (progress.type) {
      case ReadingType.quran:
        iconData = Icons.menu_book_rounded;
        color = tokens.primaryAccent;
        break;
      case ReadingType.hadith:
        iconData = Icons.library_books_rounded;
        color = tokens.successColor;
        break;
      case ReadingType.seerah:
        iconData = Icons.auto_stories_rounded;
        color = tokens.readingAccent;
        break;
      default:
        iconData = Icons.book_rounded;
        color = tokens.reflectionAccent;
    }
  } else {
    label = l10n.reading;
    switch (progress.unit) {
      case ReadingUnit.minutes:
        iconData = Icons.schedule_rounded;
        color = tokens.readingAccent;
        break;
      case ReadingUnit.pages:
        iconData = Icons.layers_rounded;
        color = tokens.reflectionAccent;
        break;
      default:
        iconData = Icons.track_changes_rounded;
        color = tokens.duaAccent;
    }
  }

  final valueText = progress.target > 0
      ? '${numberText(progress.completed)}/${numberText(progress.target)}'
      : numberText(progress.completed);

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(iconData, color: color, size: 16),
      ),
      const SizedBox(width: 8),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: tokens.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
          Text(
            valueText,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          Text(
            progress.unit.label(l10n),
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ],
      ),
    ],
  );
}

Widget _buildProgressLine(
  BuildContext context,
  int totalItems,
  int completedItems,
  AppThemeTokens tokens,
) {
  if (totalItems <= 0) return const SizedBox.shrink();

  if (totalItems > 10) {
    return PremiumProgressBar(
      progress: completedItems / totalItems,
      color: tokens.primaryAccent,
      height: 6,
    );
  }

  final nodes = <Widget>[];
  for (int i = 0; i <= totalItems; i++) {
    final isDone = i < completedItems;
    final isCurrent = i == completedItems;

    Widget node;
    if (i == totalItems) {
      node = Icon(
        Icons.flag_rounded,
        color: isDone || isCurrent
            ? tokens.primaryAccent
            : tokens.textMuted.withValues(alpha: 0.5),
        size: 16,
      );
    } else {
      if (isCurrent) {
        node = Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.primaryAccent.withValues(alpha: 0.2),
            border: Border.all(color: tokens.primaryAccent, width: 2),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.primaryAccent,
            ),
          ),
        );
      } else {
        node = Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone ? tokens.primaryAccent : Colors.transparent,
            border: Border.all(
              color: isDone
                  ? tokens.primaryAccent
                  : tokens.textMuted.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
        );
      }
    }

    nodes.add(node);

    if (i < totalItems) {
      nodes.add(
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final boxWidth = constraints.maxWidth;
              final dashWidth = 4.0;
              final dashSpace = 3.0;
              final dashCount = (boxWidth / (dashWidth + dashSpace))
                  .floor()
                  .clamp(1, 100);
              final isLineDone = i < completedItems;
              return Flex(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                direction: Axis.horizontal,
                children: List.generate(dashCount, (_) {
                  return SizedBox(
                    width: dashWidth,
                    height: 1.5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: isLineDone
                            ? tokens.primaryAccent
                            : tokens.textMuted.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      );
    }
  }

  return Row(children: nodes);
}
