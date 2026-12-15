import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../utils/reading_l10n_helper.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import 'reading_helpers.dart';
import 'reading_item_card.dart';
import 'reading_list_title.dart';
import '../../reading_showcase.dart';
import '../../../../day_planner/domain/plan_block_time.dart';
import '../../../../prayer/data/prayer_settings_repository.dart';
import '../../../../routine_times/routine_times_providers.dart';
import '../../daily_amal/models/amal_time_group.dart';
import '../../daily_amal/providers/amal_view_controller.dart';
import '../../daily_amal/widgets/sun_path/amal_sun_path_card.dart';
import '../../widgets/sun_path_day.dart';
import '../../widgets/anytime_more_hint.dart';
import '../../widgets/time_entries.dart';
import '../../widgets/time_section_card.dart';
import '../../widgets/time_section_chips.dart';

class ReadingDashboard extends ConsumerWidget {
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

  /// The sun path on top, then the whole page as before ("all reading"),
  /// or the picked prayer's readings by routine time (a reading in several
  /// times is in each).
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return _buildAllView(context);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final day = watchSunPathDay(ref, date);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final sections = itemsByEveryTime(items, day.times, day.prayers);
    final groupProgress = timeGroupProgress(
      sections,
      day.prayers,
      (item, time) => readingTimeProgress(item, logsByItemId[item.id], time),
    );
    final completed = items
        .where((item) => readingProgressFor(item, logsByItemId[item.id]) >= 1)
        .length;
    final current = day.currentGroup;
    // Not picked yet: open at the time of day it is when that time has
    // readings, else the whole page.
    final choice =
        ref.watch(readingViewChoiceProvider) ??
        (current != null && groupProgress[current]!.total > 0
            ? AmalViewChoice.group(current)
            : const AmalViewChoice.all());
    final viewController = ref.read(readingViewChoiceProvider.notifier);
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AmalSunPathCard(
          jumuah: ref.watch(jumuahOnDateProvider(date)),
          accent: tokens.readingAccent,
          headline: l10n.readingSunDone(n(completed), n(items.length)),
          allLabel: l10n.readingSunAll,
          dotSemantics: l10n.timeSunDotSemantics,
          progress: groupProgress,
          completed: completed,
          total: items.length,
          selected: choice.group,
          isAll: choice.isAll,
          currentGroup: current,
          sunPosition: day.sunPosition,
          nowMinute: day.nowMinute,
          onPickGroup: (group) =>
              viewController.pick(AmalViewChoice.group(group)),
          onPickAll: () => viewController.pick(const AmalViewChoice.all()),
        ),
        if (!choice.isAll)
          TimeSectionChips(
            accent: tokens.readingAccent,
            sections: sectionsOfGroup(sections, choice.group, day.prayers),
            selectedKey: choice.timeKey,
            doneIn: (section) => section.items
                .where(
                  (item) =>
                      readingTimeProgress(
                        item,
                        logsByItemId[item.id],
                        section.time,
                      ) >=
                      1,
                )
                .length,
            onPick: (key) => viewController.pick(
              AmalViewChoice.group(choice.group!, timeKey: key),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        if (choice.isAll)
          _buildAllView(context)
        else
          ..._buildTimeView(
            context,
            ref,
            sections: sectionsForChoice(sections, choice, day.prayers),
            logsByItemId: logsByItemId,
            openGroup: choice.group!,
            currentGroup: current,
            prayers: day.prayers,
          ),
        if (showAnytimeMoreHint(choice, anytimeItemCount(sections)))
          AnytimeMoreHint(
            count: anytimeItemCount(sections),
            accent: tokens.readingAccent,
            onTap: () => viewController.pick(
              const AmalViewChoice.group(AmalTimeGroup.anytime),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildTimeView(
    BuildContext context,
    WidgetRef ref, {
    required List<TimeSectionItems> sections,
    required Map<String, ReadingLog> logsByItemId,
    required AmalTimeGroup openGroup,
    required AmalTimeGroup? currentGroup,
    required PrayerMinutes prayers,
  }) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (sections.isEmpty) {
      return [
        PremiumEmptyState(
          icon: Icons.schedule_rounded,
          title: l10n.timeGroupEmpty,
          body: l10n.timeGroupEmptyBody,
          accentColor: tokens.readingAccent,
        ),
      ];
    }
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    String amount(double value) =>
        AppTimeFormatter.localizeDigits(numberText(value), l10n.localeName);
    final toggles = ref.watch(readingSectionToggleProvider);
    return [
      for (final section in sections) ...[
        () {
          final open = amalSectionOpen(
            toggles,
            section.key,
            inPickedGroup: section.groupOn(prayers) == openGroup,
          );
          return TimeSectionCard(
            accent: tokens.readingAccent,
            title: section.time == null
                ? l10n.amalSunAnytime
                : routineTimeName(
                    l10n,
                    section.time!,
                    jumuah: ref.watch(jumuahOnDateProvider(date)),
                  ),
            done: section.items
                .where(
                  (item) =>
                      readingTimeProgress(
                        item,
                        logsByItemId[item.id],
                        section.time,
                      ) >=
                      1,
                )
                .length,
            total: section.items.length,
            isNow: section.groupOn(prayers) == currentGroup,
            open: open,
            onTap: () => ref
                .read(readingSectionToggleProvider.notifier)
                .toggle(section.key, open: open),
            children: [
              for (final item in section.items) ...[
                ReadingItemCard(
                  key: ValueKey('${item.id}-${section.key}'),
                  date: date,
                  item: item,
                  log: logsByItemId[item.id],
                  category: findReadingCategory(categories, item.categoryId),
                  reminder: remindersByItemId[item.id],
                  routineTime: section.time?.key,
                  timeNote: () {
                    final own = ownTimeTarget(item, section.time);
                    if (own == null) return null;
                    return l10n.timeOwnCount(
                      amount(
                        sessionAmount(
                          logsByItemId[item.id]?.sessionValuesJson,
                          section.time!,
                        ),
                      ),
                      amount(own),
                    );
                  }(),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        }(),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  Widget _buildAllView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    int completedPlans = 0;
    final totalPlans = items.length;

    for (final item in items) {
      final log = logsByItemId[item.id];
      final progress = readingProgressFor(item, log);

      if (progress >= 1.0) {
        completedPlans++;
      }
    }

    if (items.isEmpty) {
      return ReadingShowcase.buildProgressTarget(
        context,
        child: PremiumEmptyState(
          icon: Icons.auto_stories_rounded,
          title: l10n.noReadingItems,
          body: l10n.addFirstReading,
          accentColor: context.tokens.readingAccent,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReadingShowcase.buildProgressTarget(
          context,
          child: _buildReadingFocusCard(
            context,
            completedItems: completedPlans,
            totalItems: totalPlans,
            items: items,
            logsByItemId: logsByItemId,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const ReadingListTitle(),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < items.length; i++) ...[
          _buildShowcaseReadingItem(
            context,
            i,
            items[i],
            logsByItemId[items[i].id],
            findReadingCategory(categories, items[i].categoryId),
            remindersByItemId[items[i].id],
            items.isNotEmpty,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Widget _buildShowcaseReadingItem(
    BuildContext context,
    int i,
    TrackerItem item,
    ReadingLog? log,
    TrackerCategory? category,
    ReminderRule? reminder,
    bool hasItems,
  ) {
    final itemWidget = ReadingItemCard(
      date: date,
      item: item,
      log: log,
      category: category,
      reminder: reminder,
    );

    if (i == 0) {
      return ReadingShowcase.buildPresetReadingsTarget(
        context,
        hasItems: hasItems,
        child: ReadingShowcase.buildSilentRemindersTarget(
          context,
          hasItems: hasItems,
          child: itemWidget,
        ),
      );
    } else if (i == 1) {
      return ReadingShowcase.buildRoutineLinkedTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == 2) {
      return ReadingShowcase.buildInitialProgressTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    }
    return itemWidget;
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
  required int completedItems,
  required int totalItems,
  required List<TrackerItem> items,
  required Map<String, ReadingLog> logsByItemId,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;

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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.dailyReadingFocus,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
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
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.readingAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: tokens.readingAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '${AppTimeFormatter.localizeDigits('$completedItems/$totalItems', l10n.localeName)} ${l10n.completed}',
                style: TextStyle(
                  color: tokens.readingAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Middle section (Plans Completed line)
        _buildProgressLine(context, totalItems, completedItems, tokens),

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
              boxShadow: context.lightShadows([
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]),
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
                  l10n.nextReading,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ReadingL10nHelper.localizeItemTitle(
                      context,
                      nextReading.title,
                    ),
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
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
        color = tokens.secondaryAccent;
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

  final valueText = AppTimeFormatter.localizeDigits(
    progress.target > 0
        ? '${numberText(progress.completed)}/${numberText(progress.target)}'
        : numberText(progress.completed),
    l10n.localeName,
  );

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
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          Text(
            valueText,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          Text(
            progress.unit.label(l10n),
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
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
