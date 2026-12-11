import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/data/day_planner_repository.dart';
import '../../../day_planner/domain/day_plan.dart';
import '../../../day_planner/domain/plan_block_time.dart';
import '../../../day_planner/presentation/block_reminders.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../day_planner/presentation/sheets/block_editor_sheet.dart';
import '../../../day_planner/presentation/widgets/timeline_parts.dart';
import '../../../goals/presentation/widgets/day_tasks.dart';
import '../../../routine_times/data/routine_times_repository.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routine_times/presentation/routine_nudge_sync.dart';
import '../../../routine_times/presentation/routine_sticky_sync.dart';
import '../../../routine_times/presentation/routine_time_editor.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../../tracker/presentation/reading/widgets/reading_helpers.dart';
import '../../../tracker/presentation/reading/sheets/log_reading/log_reading_sheet.dart';
import '../../../tracker/presentation/reflection/sheets/log_reflection_sheet.dart';
import '../models/routine_item_progress.dart';
import '../providers/routine_focus_provider.dart';
import '../providers/routine_view_providers.dart';
import '../providers/routine_dua_title.dart';
import '../../../dua/utils/dua_item_title.dart';
import '../dua_reader/routine_dua_reader.dart';
import '../dhikr_session/routine_dhikr_session.dart';
import 'routine_item_menu.dart';
import '../../../../core/database/routine_time_key.dart';
import 'routine_helpers.dart';
import '../sheets/add_to_routine_sheet.dart';
import '../../../dua/presentation/sheets/dua_detail_sheet.dart';
import '../routine_showcase.dart';
import '../../../focus/domain/focus_timer.dart';
import '../../../focus/presentation/focus_start_sheet.dart';
import '../../../tracker/presentation/widgets/arabic_name.dart';
import '../../../tracker/presentation/dhikr/utils/dhikr_tap_target.dart';

/// The routine page's day: the prayers and the routine times in time
/// order, the "now" line, and each time with its items (built-in times) or
/// its done / partial / skipped mark (the user's own times). Items can be
/// ticked and counted only today; other days are shown as they are.
class RoutineTimeline extends ConsumerWidget {
  const RoutineTimeline({
    required this.view,
    required this.summaryMap,
    required this.isToday,
    this.previousSummaryMap = const {},
    this.shownBlock,
    super.key,
  });

  final RoutineDayView view;

  /// The one time to show (picked with the time chips), with the prayers
  /// just before it; null shows the whole day.
  final PlannedBlock? shownBlock;

  /// Today's progress of the items of each built-in time.
  final Map<RoutineTimeKey, RoutineSlotSummary> summaryMap;

  /// The day before's progress: a time carried over past midnight
  /// ("(গত রাত)") belongs to it until Fajr (routine review #7).
  final Map<RoutineTimeKey, RoutineSlotSummary> previousSummaryMap;
  final bool isToday;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final plan = view.plan;
    final statuses =
        ref.watch(plannerStatusesProvider(plan.day)).value ?? const {};
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final itemsByTime =
        ref.watch(routineItemsByTimeProvider).value ??
        const <RoutineTimeKey, List<TrackerItem>>{};
    bool hasItems(RoutineTime time) =>
        itemsByTime[time.key]?.isNotEmpty ?? false;
    final nowMinute = isToday
        ? plannerMinuteNow(ref.watch(minuteTickerProvider), view.timezone)
        : null;
    final running = nowMinute == null ? null : plan.blockAt(nowMinute);
    final reminderIds = {
      for (final block in plan.blocks) blockReminderTargetId(block.rule),
    }.toList()..sort();
    final withReminder =
        ref.watch(blocksWithReminderProvider(reminderIds.join(','))).value ??
        const <String>{};

    int rank(_TimelineEntry entry) => switch (entry) {
      // At the same minute: prayer, then time, then the "now" line.
      _PrayerEntry() => 0,
      _TimeEntry() => 1,
      _NowEntry() => 2,
    };
    final entries =
        <_TimelineEntry>[
          for (final spot in plan.prayers) _PrayerEntry(spot),
          for (final block in plan.blocks) _TimeEntry(block),
          if (nowMinute != null) _NowEntry(nowMinute),
        ]..sort((a, b) {
          final byStart = a.start.compareTo(b.start);
          if (byStart != 0) return byStart;
          return rank(a).compareTo(rank(b));
        });
    final focused = shownBlock != null;
    // A picked time is shown as it is, never greyed out as past.
    bool isPast(int end) => !focused && nowMinute != null && end <= nowMinute;

    // One time: its entry and the prayers (and "now" line) just before it.
    var shownEntries = entries;
    if (focused) {
      final at = entries.indexWhere(
        (entry) => entry is _TimeEntry && identical(entry.block, shownBlock),
      );
      if (at >= 0) {
        var from = at;
        while (from > 0 && entries[from - 1] is! _TimeEntry) {
          from--;
        }
        shownEntries = [
          for (final entry in entries.sublist(from, at + 1))
            if (entry is! _NowEntry) entry,
        ];
      }
    }

    // The tour points at the shown time, or on the whole day at the first
    // built-in time that has items.
    final firstWithItems = plan.blocks.indexWhere((block) {
      final time = view.timeOf(block);
      return time != null && hasItems(time);
    });
    final tourBlock =
        shownBlock ?? (firstWithItems < 0 ? null : plan.blocks[firstWithItems]);

    // Home's card asked to show this time (same pick as the chips, routine
    // review #5).
    final focusId = isToday ? ref.watch(routineFocusRequestProvider) : null;
    final focusBlock = focusId == null
        ? null
        : routineFocusBlock(plan, focusId, nowMinute);

    Widget timeEntry(PlannedBlock block) {
      final time = view.timeOf(block);
      // An own time with nothing in it is marked done / partial / skipped;
      // a time with items shows them (its progress is theirs).
      if (time == null || (time.isCustom && !hasItems(time))) {
        final card = PlannerBlockCard(
          block: block,
          look: plannerCategoryLook(l10n, tokens, custom, block.rule.category),
          state:
              statuses[DayPlannerRepository.statusKey(
                block.rule.id,
                block.statusDay,
              )],
          running: identical(block, running),
          hasReminder: withReminder.contains(block.rule.id),
          canMark: TrackerEditDatePolicy.canEdit(
            block.statusDay,
            now: DateTime.now(),
          ),
          onTap: () =>
              showBlockEditorSheet(context, day: plan.day, initial: block.rule),
        );
        // An empty own time: items can be added right here too (before,
        // only from the amal/dhikr sheets, which testers did not find).
        if (time == null || !isToday) return card;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            card,
            TextButton.icon(
              onPressed: () => showAddToRoutineSheet(context, time.key),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: Text(l10n.assignRoutineSlotHint),
              style: TextButton.styleFrom(
                foregroundColor: tokens.primaryAccent,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        );
      }
      final summaries = block.carriedOver ? previousSummaryMap : summaryMap;
      return _RoutineSlotSection(
        logDay: block.statusDay,
        summary:
            summaries[time.key] ??
            RoutineSlotSummary(
              time: time.key,
              items: const [],
              completedCount: 0,
              totalCount: 0,
              progress: 0,
            ),
        time: time,
        block: block,
        running: identical(block, running),
        isToday: isToday,
        otherDayItems: itemsByTime[time.key] ?? const [],
        isFirstVisible: identical(block, tourBlock),
        hasReminder: withReminder.contains(blockReminderTargetId(block.rule)),
        focused: focused,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in shownEntries) ...[
          switch (entry) {
            _PrayerEntry(:final spot) => PlannerDimmed(
              dimmed: isPast(spot.span.end),
              child: PlannerPrayerRow(spot: spot),
            ),
            _NowEntry(:final start) => PlannerNowLine(minute: start),
            _TimeEntry(:final block) => PlannerDimmed(
              dimmed: isPast(block.span.end),
              child: RoutineFocusTarget(
                focus: identical(block, focusBlock),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    timeEntry(block),
                    // Planner phase 2: the day's tasks at this time.
                    if (view.timeOf(block) case final RoutineTime time
                        when !block.carriedOver)
                      TimeTasksList(
                        day: plan.day,
                        timeKey: time.key,
                        canTick: isToday,
                      ),
                  ],
                ),
              ),
            ),
          },
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

/// One row of the timeline: a prayer, a routine time or the "now" line.
sealed class _TimelineEntry {
  const _TimelineEntry(this.start);
  final int start;
}

class _PrayerEntry extends _TimelineEntry {
  _PrayerEntry(this.spot) : super(spot.span.start);
  final PrayerSpot spot;
}

class _TimeEntry extends _TimelineEntry {
  _TimeEntry(this.block) : super(block.span.start);
  final PlannedBlock block;
}

class _NowEntry extends _TimelineEntry {
  const _NowEntry(super.start);
}

/// A reorder the user just made in one routine time (key value -> item ids
/// in the new order). The list shows it right away, until the saved order
/// arrives from the database (it is the same then), so it does not jump
/// back in between. Dropped on a failed save.
class _RoutineOrderOverride {
  const _RoutineOrderOverride(this.ids, this.at);

  final List<String> ids;
  final DateTime at;
}

final _routineOrderOverrideProvider =
    NotifierProvider<
      _RoutineOrderOverrideController,
      Map<String, _RoutineOrderOverride>
    >(_RoutineOrderOverrideController.new);

class _RoutineOrderOverrideController
    extends Notifier<Map<String, _RoutineOrderOverride>> {
  @override
  Map<String, _RoutineOrderOverride> build() => const {};

  void set(RoutineTimeKey key, List<String> ids) =>
      state = {...state, key.value: _RoutineOrderOverride(ids, DateTime.now())};

  void drop(RoutineTimeKey key) => state = {...state}..remove(key.value);
}

/// [summary] in the order of a fresh reorder override, if there is one for
/// the same items (an item added or removed meanwhile ends it).
RoutineSlotSummary _withRoutineOrderOverride(
  RoutineSlotSummary summary,
  _RoutineOrderOverride? override,
) {
  if (override == null ||
      DateTime.now().difference(override.at) > const Duration(seconds: 5)) {
    return summary;
  }
  final byId = {for (final entry in summary.items) entry.item.id: entry};
  if (byId.length != override.ids.length ||
      !override.ids.every(byId.containsKey)) {
    return summary;
  }
  return RoutineSlotSummary(
    time: summary.time,
    items: [for (final id in override.ids) byId[id]!],
    completedCount: summary.completedCount,
    totalCount: summary.totalCount,
    progress: summary.progress,
  );
}

class _RoutineSlotSection extends ConsumerWidget {
  const _RoutineSlotSection({
    required this.logDay,
    required this.summary,
    required this.time,
    required this.block,
    required this.running,
    required this.isToday,
    required this.otherDayItems,
    required this.isFirstVisible,
    this.hasReminder = false,
    this.focused = false,
  });

  /// Shown alone (picked with the time chips): full width, a kind filter,
  /// the items split by kind and the done ones folded.
  final bool focused;

  /// The day the time belongs to: its items are ticked and counted on it
  /// (the day before for a time carried over past midnight, #7).
  final DateTime logDay;

  /// The progress of the time's items on [logDay] (empty when it has none).
  final RoutineSlotSummary summary;
  final RoutineTime time;
  final PlannedBlock block;
  final bool running;
  final bool isToday;

  /// The time's items, shown without controls on another day.
  final List<TrackerItem> otherDayItems;
  final bool isFirstVisible;
  final bool hasReminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final summary = _withRoutineOrderOverride(
      this.summary,
      ref.watch(_routineOrderOverrideProvider)[this.summary.time.value],
    );
    // Shown alone: the kind picked and the open items first (the done ones
    // fold away); split by kind when every kind is shown.
    final kindCounts = <RoutineItemCategory, ({int done, int total})>{};
    for (final entry in summary.items) {
      final kind = routineItemCategory(entry.item);
      final count = kindCounts[kind] ?? (done: 0, total: 0);
      kindCounts[kind] = (
        done: count.done + (entry.isComplete ? 1 : 0),
        total: count.total + 1,
      );
    }
    final withKinds = focused && isToday;
    final filterChoice = withKinds
        ? ref.watch(routineCategoryFilterProvider)
        : null;
    final showDone = withKinds && ref.watch(routineShowDoneProvider);
    final filter = kindCounts.containsKey(filterChoice) ? filterChoice : null;
    final focusedView = withKinds
        ? routineFocusedItems(summary.items, filter: filter, showDone: showDone)
        : (shown: summary.items, folded: const <RoutineItemProgress>[]);
    final grouped = withKinds && filter == null && kindCounts.length > 1;
    List<RoutineItemProgress> ofKind(
      List<RoutineItemProgress> list,
      RoutineItemCategory kind,
    ) => [
      for (final entry in list)
        if (routineItemCategory(entry.item) == kind) entry,
    ];
    final items = grouped
        ? [
            for (final kind in RoutineItemCategory.values)
              ...ofKind(focusedView.shown, kind),
          ]
        : focusedView.shown;
    bool hasAmal = false;
    bool hasDhikr = false;
    bool hasReading = false;
    bool hasDua = false;

    bool isDua(TrackerItem item) {
      final metaRaw = item.metadataJson;
      if (metaRaw == null || metaRaw.isEmpty) return false;
      try {
        final meta = jsonDecode(metaRaw);
        return meta['source'] == 'dua';
      } catch (_) {
        return false;
      }
    }

    for (final progress in items) {
      final item = progress.item;
      final sec = item.section.toLowerCase().trim();
      final isD = isDua(item);
      if ((sec == 'daily_amal' || sec == 'amal' || sec == 'dailyamal') &&
          !isD) {
        hasAmal = true;
      } else if (sec == 'dhikr') {
        hasDhikr = true;
      } else if (sec == 'reading') {
        hasReading = true;
      } else if (isD) {
        hasDua = true;
      }
    }

    Widget wrapWithShowcaseIfNeeded(
      RoutineItemProgress progress,
      Widget cardChild,
    ) {
      if (!isFirstVisible) return cardChild;

      final firstAmalIndex = items.indexWhere((x) {
        final s = x.item.section.toLowerCase().trim();
        final isD = isDua(x.item);
        return (s == 'daily_amal' || s == 'amal' || s == 'dailyamal') && !isD;
      });

      final firstDhikrIndex = items.indexWhere((x) {
        return x.item.section.toLowerCase().trim() == 'dhikr';
      });

      final firstReadingIndex = items.indexWhere((x) {
        return x.item.section.toLowerCase().trim() == 'reading';
      });

      final firstDuaIndex = items.indexWhere((x) {
        return isDua(x.item);
      });

      final itemIndexInList = items.indexOf(progress);

      if (itemIndexInList == firstAmalIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineAmalKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstDhikrIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineDhikrKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstReadingIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineReadingKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      } else if (itemIndexInList == firstDuaIndex) {
        return RoutineShowcase.buildTarget(
          context,
          key: RoutineShowcase.routineDuaKey,
          hasAmal: hasAmal,
          hasDhikr: hasDhikr,
          hasReading: hasReading,
          hasDua: hasDua,
          child: cardChild,
        );
      }

      return cardChild;
    }

    final locale = l10n.localeName;
    final span = block.span;
    final nudges = ref.watch(routineNudgeSettingsProvider).value;
    final nudgesOn = nudges?.on ?? false;
    final nudgeOff = nudges?.off.contains(time.key.value) ?? false;
    final stickyOn =
        ref.watch(routineSupportProvider).value?.runs(time.key.value) ?? false;
    final range =
        '${plannerClock(span.start, locale)} – '
        '${plannerClock(span.end, locale)}${span.end > 1440 ? '+' : ''}';
    final headerRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    routineTimeName(
                      l10n,
                      time,
                      jumuah: ref.watch(jumuahOnDateProvider(logDay)),
                    ),
                    style: textTheme.titleSmall?.copyWith(
                      color: running
                          ? tokens.primaryAccent
                          : colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                  ),
                  _TimeBadge(
                    label: time.isBuiltin
                        ? l10n.routineBadgeBuiltin
                        : l10n.routineBadgeOwn,
                  ),
                  if (hasReminder)
                    Icon(
                      Icons.notifications_active_rounded,
                      size: 14,
                      color: tokens.textSecondary,
                      semanticLabel: l10n.routineTimeReminderOn,
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                running ? l10n.routineTimeRunning(range) : range,
                style: textTheme.bodySmall?.copyWith(
                  color: running ? tokens.primaryAccent : tokens.textSecondary,
                  fontWeight: running ? FontWeight.w600 : null,
                ),
              ),
            ],
          ),
        ),
        if (isToday && summary.totalCount > 0)
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: tokens.primaryAccent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: tokens.primaryAccent.withValues(alpha: 0.18),
              ),
            ),
            child: Text(
              l10n.routineSlotDoneCount(
                AppTimeFormatter.localizeDigits(
                  summary.completedCount.toString(),
                  locale,
                ),
                AppTimeFormatter.localizeDigits(
                  summary.totalCount.toString(),
                  locale,
                ),
              ),
              style: textTheme.labelSmall?.copyWith(
                color: tokens.primaryAccent,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ),
        PopupMenuButton<void>(
          tooltip: l10n.routineTimeMenu,
          icon: Icon(
            Icons.more_vert_rounded,
            size: 20,
            color: tokens.textSecondary,
          ),
          itemBuilder: (_) => [
            if (isToday)
              PopupMenuItem<void>(
                onTap: () {
                  final day = block.statusDay;
                  final end = DateTime(
                    day.year,
                    day.month,
                    day.day,
                  ).add(Duration(minutes: block.span.end));
                  final name = routineTimeName(l10n, time);
                  showFocusStartSheet(
                    context,
                    link: FocusLink(
                      label: name,
                      category: time.category,
                      timeKey: time.key.value,
                    ),
                    blockEnd: end.isAfter(DateTime.now()) ? end : null,
                    blockName: name,
                  );
                },
                child: Text(l10n.focusStartFocus),
              ),
            PopupMenuItem<void>(
              onTap: () => showRoutineTimeEditor(
                context,
                day: block.statusDay,
                time: time,
              ),
              child: Text(l10n.routineEditTime),
            ),
            PopupMenuItem<void>(
              onTap: () => _openReminder(context, ref),
              child: Text(l10n.routineTimeReminder),
            ),
            if (nudgesOn)
              PopupMenuItem<void>(
                onTap: () => toggleRoutineNudgeFor(ref, time.key),
                child: Text(
                  nudgeOff ? l10n.routineNudgeTimeOn : l10n.routineNudgeTimeOff,
                ),
              ),
            // The notification that stays while this time runs (off by
            // default; Android only).
            if (hasAndroidNativeFeatures)
              PopupMenuItem<void>(
                onTap: () => toggleRoutineStickyFor(ref, time.key),
                child: Text(
                  stickyOn
                      ? l10n.routineStickyTimeOff
                      : l10n.routineStickyTimeOn,
                ),
              ),
            if (time.isBuiltin && time.pinned)
              PopupMenuItem<void>(
                onTap: () => _removeTime(context, ref),
                child: Text(l10n.routineRemoveTime),
              ),
          ],
        ),
      ],
    );

    // The time's duas open in the reader, one after another (step 2).
    final duaCount = kindCounts[RoutineItemCategory.dua];
    void openDuaReader([String? startItemId]) => openRoutineDuaReader(
      context,
      slot: summary.time,
      day: logDay,
      timeName: routineTimeName(l10n, time),
      items: summary.items,
      startItemId: startItemId,
    );

    // The time's dhikr run in the tasbih session, one after another (step 3).
    final dhikrCount = kindCounts[RoutineItemCategory.dhikr];
    void openDhikrSession([String? startItemId]) => openRoutineDhikrSession(
      context,
      slot: summary.time,
      day: logDay,
      timeName: routineTimeName(l10n, time),
      items: summary.items,
      startItemId: startItemId,
    );

    Widget buildList(List<RoutineItemProgress> list) => ReorderableListView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) {
        return Material(type: MaterialType.transparency, child: child);
      },
      onReorder: (oldIndex, newIndex) async {
        if (oldIndex < newIndex) {
          newIndex -= 1;
        }
        if (oldIndex == newIndex) return;

        // Only part of the time may be on screen (one kind, the open
        // ones): the rest keep their places.
        final orderedIds = reorderWithinSubset(
          [for (final entry in summary.items) entry.item.id],
          [for (final entry in list) entry.item.id],
          oldIndex,
          newIndex,
        );
        final overrides = ref.read(_routineOrderOverrideProvider.notifier);
        overrides.set(summary.time, orderedIds);
        try {
          await ref
              .read(trackerRepositoryProvider)
              .reorderTimeItems(key: summary.time, orderedItemIds: orderedIds);
        } catch (_) {
          overrides.drop(summary.time);
          if (!context.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.routineOrderNotSaved)));
        }
      },
      children: [
        for (var i = 0; i < list.length; i++)
          Padding(
            key: ValueKey(list[i].item.id),
            padding: EdgeInsets.only(
              bottom: i < list.length - 1 ? AppSpacing.sm : 0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: wrapWithShowcaseIfNeeded(
                    list[i],
                    _RoutineItemCard(
                      progressData: list[i],
                      slot: summary.time,
                      logDay: logDay,
                      onOpenDua: () => openDuaReader(list[i].item.id),
                      onOpenDhikr: () => openDhikrSession(list[i].item.id),
                      onRemove: () async {
                        final confirm = await showPremiumConfirmDialog(
                          context: context,
                          title: l10n.removeFromRoutine,
                          content: l10n.removeFromRoutineConfirm,
                          cancelText: l10n.cancel,
                          confirmText: l10n.removeFromRoutine,
                        );
                        if (confirm != true) return;

                        final item = list[i].item;

                        await ref
                            .read(trackerRepositoryProvider)
                            .removeItemFromTime(
                              trackerItemId: item.id,
                              key: summary.time,
                            );

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.routineSlotRemoved),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                ReorderableDragStartListener(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.sm,
                      right: AppSpacing.xs,
                    ),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.3,
                      ),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final addBtn = TextButton.icon(
      onPressed: () => showAddToRoutineSheet(context, summary.time),
      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
      label: Text(l10n.assignRoutineSlotHint),
      style: TextButton.styleFrom(
        foregroundColor: tokens.primaryAccent,
        visualDensity: VisualDensity.compact,
      ),
    );

    final Widget body;
    if (isToday && summary.items.isNotEmpty) {
      body = withKinds
          ? _FocusedItems(
              shown: items,
              // "All done" is about the whole time, not the kind on
              // screen (routine review #8).
              timeDone: summary.items.every((entry) => entry.isComplete),
              filter: filter,
              folded: focusedView.folded,
              grouped: grouped,
              kindCounts: kindCounts,
              showDone: showDone,
              buildList: buildList,
              ofKind: ofKind,
              onReadDuas: duaCount == null ? null : openDuaReader,
              duasOnly: filter == RoutineItemCategory.dua,
              duasLeft: duaCount == null ? 0 : duaCount.total - duaCount.done,
              duasTotal: duaCount?.total ?? 0,
              onStartDhikr: dhikrCount == null ? null : openDhikrSession,
              dhikrOnly: filter == RoutineItemCategory.dhikr,
              dhikrLeft: dhikrCount == null
                  ? 0
                  : dhikrCount.total - dhikrCount.done,
              dhikrTotal: dhikrCount?.total ?? 0,
            )
          : buildList(summary.items);
    } else if (!isToday && otherDayItems.isNotEmpty) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in otherDayItems)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 6,
                    color: _sectionColor(tokens, item.section),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      routineItemTitle(context, ref, item),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    } else {
      body = Text(
        l10n.routineTimeEmpty,
        style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      );
    }

    final badge = PremiumRoundIconBadge(
      icon: switch (time.builtin) {
        final RoutineSlot slot => routineSlotIcon(slot),
        null => plannerCategoryLook(
          l10n,
          tokens,
          ref.watch(plannerCustomCategoriesProvider).value ?? const [],
          time.category,
        ).icon,
      },
      accent: tokens.primaryAccent,
      size: 38,
      iconSize: 18,
    );
    final header = isFirstVisible
        ? RoutineShowcase.buildTarget(
            context,
            key: RoutineShowcase.slotHeaderKey,
            hasAmal: hasAmal,
            hasDhikr: hasDhikr,
            hasReading: hasReading,
            hasDua: hasDua,
            child: headerRow,
          )
        : headerRow;
    final add = isFirstVisible
        ? RoutineShowcase.buildTarget(
            context,
            key: RoutineShowcase.addTaskKey,
            hasAmal: hasAmal,
            hasDhikr: hasDhikr,
            hasReading: hasReading,
            hasDua: hasDua,
            child: addBtn,
          )
        : addBtn;

    if (focused) {
      // Alone on the page: the items get the full width.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              badge,
              const SizedBox(width: AppSpacing.md),
              Expanded(child: header),
            ],
          ),
          if (isToday && summary.totalCount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: summary.progress,
                minHeight: 6,
                color: tokens.primaryAccent,
                backgroundColor: tokens.primaryAccent.withValues(alpha: 0.12),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (withKinds && kindCounts.length > 1) ...[
            _KindFilterRow(
              kindCounts: kindCounts,
              total: summary.items.length,
              selected: filter,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          body,
          const SizedBox(height: AppSpacing.xs),
          Align(alignment: AlignmentDirectional.centerStart, child: add),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        badge,
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: AppSpacing.sm),
              body,
              const SizedBox(height: AppSpacing.xs),
              add,
            ],
          ),
        ),
      ],
    );
  }

  /// The time's reminder: the one it has, or a new one at its start.
  Future<void> _openReminder(BuildContext context, WidgetRef ref) async {
    final rule = time.toEditableRule();
    final accent = context.tokens.primaryAccent;
    final title = routineTimeName(AppLocalizations.of(context), time);
    final current = await ref.read(
      blockReminderProvider(blockReminderTargetId(rule)).future,
    );
    if (!context.mounted) return;
    await showBlockReminderSheet(
      context,
      block: rule,
      accent: accent,
      reminder: current,
      title: title,
    );
  }

  /// Takes the time out of the routine list. Its items keep the time, so
  /// it stays while anything is in it (with its reminder); the user is told
  /// so. A time that goes away loses its reminder.
  Future<void> _removeTime(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(routineTimesRepositoryProvider).unpinBuiltin(time.builtin!);
    if (otherDayItems.isEmpty) {
      await removeBlockReminder(
        ref,
        blockReminderTargetId(time.toEditableRule()),
      );
      return;
    }
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.routineTimeHasItems),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

class _RoutineItemCard extends ConsumerWidget {
  const _RoutineItemCard({
    required this.progressData,
    required this.slot,
    required this.logDay,
    required this.onRemove,
    this.onOpenDua,
    this.onOpenDhikr,
  });

  final RoutineItemProgress progressData;
  final RoutineTimeKey slot;

  /// The day ticks and counts are written to (routine review #7).
  final DateTime logDay;
  final VoidCallback onRemove;

  /// Opens the time's dua reader at this dua (a dua from the dua book).
  final VoidCallback? onOpenDua;

  /// Opens the time's dhikr session at this dhikr.
  final VoidCallback? onOpenDhikr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final item = progressData.item;
    // A dua's name in the app's language (2026-11-15).
    final title = routineItemTitle(context, ref, item);
    final note = duaAwareItemDescription(context, ref, item);
    final sectionColor = _sectionColor(tokens, item.section);
    final isDone = progressData.isComplete;
    // A dhikr with its own count here is counted only while this time runs
    // (the user's rule, 2026-12-07): say when it opens, or that it is over.
    final gateNote = item.section.toLowerCase().trim() == 'dhikr' && !isDone
        ? dhikrGateNote(
            l10n,
            dhikrTimeGate(
              item: item,
              key: slot,
              view: ref.watch(routineDayViewProvider(logDay)).value,
              date: logDay,
              now: ref.watch(minuteTickerProvider),
            ),
          )
        : null;
    final categoryChip = _buildCategoryChip(
      context,
      item,
      tokens,
      l10n,
      Theme.of(context),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: isDone
              ? sectionColor.withValues(alpha: 0.22)
              : tokens.borderColor,
          width: 1,
        ),
        boxShadow: isDone
            ? null
            : [
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.cardRadius - 1),
          onTap: () async {
            if (onOpenDua != null && routineDuaId(item) != null) {
              onOpenDua!();
              return;
            }
            if (onOpenDhikr != null &&
                routineItemCategory(item) == RoutineItemCategory.dhikr) {
              onOpenDhikr!();
              return;
            }
            final metadataRaw = item.metadataJson;
            if (metadataRaw != null && metadataRaw.isNotEmpty) {
              try {
                final metadata = jsonDecode(metadataRaw);
                if (metadata['source'] == 'dua' && metadata['duaId'] != null) {
                  final duaId = metadata['duaId'];
                  final db = ref.read(appDatabaseProvider);
                  final entry = await (db.select(
                    db.duaEntries,
                  )..where((e) => e.id.equals(duaId))).getSingleOrNull();

                  if (entry != null && context.mounted) {
                    showDuaDetailSheet(context, entry, null, null, null);
                  }
                  return;
                }
              } catch (_) {}
            }
            // A name written in Arabic opens big (the dua sheet above
            // already has its own size buttons).
            if (hasArabicText(title) && context.mounted) {
              await showArabicTextPopup(
                context,
                text: title,
                note: note,
                accent: sectionColor,
              );
            }
          },
          child: Container(
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: sectionColor, width: 4)),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Section icon badge
                PremiumRoundIconBadge(
                  icon: _iconForKey(item.iconKey),
                  accent: sectionColor,
                  size: 32,
                  iconSize: 16,
                ),
                const SizedBox(width: AppSpacing.sm),

                // Item details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: ArabicAwareName(
                              title,
                              maxLines: hasArabicText(title) ? 3 : null,
                              overflow: hasArabicText(title)
                                  ? TextOverflow.ellipsis
                                  : null,
                              note: note,
                              accent: sectionColor,
                              style: textTheme.bodyMedium?.copyWith(
                                color: isDone
                                    ? colorScheme.onSurfaceVariant.withValues(
                                        alpha: 0.65,
                                      )
                                    : colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                                decoration: isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (item.reminderEnabled) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              Icons.notifications_active_outlined,
                              color: tokens.primaryAccent.withValues(
                                alpha: 0.7,
                              ),
                              size: 14,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      // Chips/Metadata row
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 4,
                        alignment: WrapAlignment.start,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // ignore: use_null_aware_elements
                          if (categoryChip != null) categoryChip,

                          // Status text
                          Text(
                            categoryChip != null
                                ? '• ${_statusText(context, progressData, slot, l10n)}'
                                : _statusText(
                                    context,
                                    progressData,
                                    slot,
                                    l10n,
                                  ),
                            style: textTheme.labelSmall?.copyWith(
                              color: isDone
                                  ? tokens.successColor
                                  : tokens.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                          if (gateNote != null)
                            Text(
                              '• $gateNote',
                              style: textTheme.labelSmall?.copyWith(
                                color: tokens.textMuted,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),

                // Compact action button
                _buildActionButton(
                  context,
                  ref,
                  tokens,
                  colorScheme,
                  textTheme,
                  slot,
                ),

                // Overflow menu: leave this time, habit actions.
                RoutineItemMenu(item: item, title: title, onRemove: onRemove),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    WidgetRef ref,
    AppThemeTokens tokens,
    ColorScheme colorScheme,
    TextTheme textTheme,
    RoutineTimeKey slot,
  ) {
    final item = progressData.item;
    final section = item.section.toLowerCase().trim();
    final isDone = progressData.isComplete;
    final sectionColor = _sectionColor(tokens, item.section);

    if (section == 'daily_amal' ||
        section == 'amal' ||
        section == 'dailyamal' ||
        section == 'habit') {
      return IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(
          isDone
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: isDone
              ? sectionColor
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          size: 24,
        ),
        onPressed: () async {
          await ref
              .read(trackerRepositoryProvider)
              .setDailyAmalCompletion(
                trackerItemId: item.id,
                date: logDay,
                isCompleted: !isDone,
              );
        },
      );
    }

    if (section == 'dhikr') {
      return _DhikrActionButton(
        item: item,
        progressData: progressData,
        slot: slot,
        logDay: logDay,
        sectionColor: sectionColor,
        textTheme: textTheme,
      );
    }

    if (section == 'reading') {
      return IconButton(
        onPressed: () => showReadingLogSheet(
          context,
          logDay,
          item,
          progressData.readingLog,
          null,
          slot,
        ),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(Icons.edit_note_rounded, color: sectionColor, size: 24),
      );
    }

    if (section == 'reflection' || section == 'gunah') {
      return IconButton(
        onPressed: () => showReflectionLogSheet(
          context,
          logDay,
          item,
          progressData.gunahLog,
        ),
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        icon: Icon(Icons.rate_review_rounded, color: sectionColor, size: 22),
      );
    }

    // Default or other complex types: show progress ring/indicator
    if (isDone) {
      return Icon(Icons.check_circle_rounded, color: sectionColor, size: 24);
    } else if (progressData.progress > 0) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          value: progressData.progress,
          strokeWidth: 3,
          color: sectionColor,
          backgroundColor: sectionColor.withValues(alpha: 0.15),
        ),
      );
    } else {
      return Icon(
        Icons.radio_button_unchecked_rounded,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
        size: 24,
      );
    }
  }

  String _statusText(
    BuildContext context,
    RoutineItemProgress progressData,
    RoutineTimeKey slot,
    AppLocalizations l10n,
  ) {
    final item = progressData.item;
    final section = item.section.toLowerCase().trim();

    if (section == 'dhikr') {
      final comp = progressData.completedCount?.toInt() ?? 0;
      final target = progressData.targetCount?.toInt() ?? 0;
      final sessionTarget = getSessionTargetForSlot(item, slot)?.toInt();

      String text = '';
      if (sessionTarget != null && sessionTarget > 0) {
        final sessionCount = progressData.sessionCounts?[slot.value] ?? 0;
        final localizedSessionProgress = AppTimeFormatter.localizeDigits(
          '$sessionCount/$sessionTarget',
          l10n.localeName,
        );
        text = '${l10n.routineSessionProgress(localizedSessionProgress)} ';
        if (target > 0) {
          final localizedOverallProgress = AppTimeFormatter.localizeDigits(
            '$comp/$target',
            l10n.localeName,
          );
          text += '(${l10n.routineOverallProgress(localizedOverallProgress)})';
        } else {
          text +=
              '(${AppTimeFormatter.localizeDigits(comp.toString(), l10n.localeName)})';
        }
        return text;
      }

      if (target > 0) {
        return AppTimeFormatter.localizeDigits(
          '$comp/$target',
          l10n.localeName,
        );
      }
      return progressData.isComplete
          ? l10n.routineItemDone
          : l10n.routineItemPending;
    }

    if (section == 'reading') {
      final comp = progressData.completedCount ?? 0.0;
      final target = progressData.targetCount ?? 0.0;
      final sessionTarget = getSessionTargetForSlot(item, slot);
      final rawUnit = progressData.unit;
      final unitLabel = rawUnit != null
          ? readingUnitFromValue(rawUnit).label(l10n)
          : l10n.pages;

      if (sessionTarget != null && sessionTarget > 0) {
        final sessionCount = progressData.sessionValues?[slot.value] ?? 0.0;
        final localizedSessionProgress = AppTimeFormatter.localizeDigits(
          '${numberText(sessionCount)}/${numberText(sessionTarget)}',
          l10n.localeName,
        );
        String text =
            '${l10n.routineSessionProgress(localizedSessionProgress)} ';
        if (target > 0) {
          final localizedOverallProgress = AppTimeFormatter.localizeDigits(
            '${numberText(comp)}/${numberText(target)}',
            l10n.localeName,
          );
          text +=
              '(${l10n.routineOverallProgress(localizedOverallProgress)}) $unitLabel';
        } else {
          text +=
              '(${AppTimeFormatter.localizeDigits(numberText(comp), l10n.localeName)}) $unitLabel';
        }
        return text;
      }

      if (target > 0) {
        return '${AppTimeFormatter.localizeDigits('${numberText(comp)}/${numberText(target)}', l10n.localeName)} $unitLabel';
      }
      return progressData.isComplete
          ? l10n.routineItemDone
          : l10n.routineItemPending;
    }

    if (section == 'reflection' || section == 'gunah') {
      final statusVal = progressData.reflectionStatus;
      if (statusVal == null) {
        return l10n.routineItemPending;
      }
      final status = GunahStatus.values.firstWhere(
        (s) => s.value == statusVal,
        orElse: () => GunahStatus.notMarked,
      );
      return switch (status) {
        GunahStatus.cleanDay => l10n.cleanDay,
        GunahStatus.resisted => l10n.resisted,
        GunahStatus.struggled => l10n.struggled,
        GunahStatus.repented => l10n.repented,
        GunahStatus.needsReflection => l10n.needsReflection,
        GunahStatus.notMarked => l10n.routineItemPending,
      };
    }

    return progressData.isComplete
        ? l10n.routineItemDone
        : l10n.routineItemPending;
  }

  Widget? _buildCategoryChip(
    BuildContext context,
    TrackerItem item,
    AppThemeTokens tokens,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final section = item.section.toLowerCase().trim();
    if (section == 'reading') {
      final type = inferReadingTypeForItem(item: item);
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: tokens.textMuted.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: tokens.borderColor.withValues(alpha: 0.3),
            width: 0.5,
          ),
        ),
        child: Text(
          type.label(l10n),
          style: theme.textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 10,
          ),
        ),
      );
    }

    if (section == 'reflection' || section == 'gunah') {
      Map<String, dynamic> metadata = {};
      if (item.metadataJson != null && item.metadataJson!.isNotEmpty) {
        try {
          metadata = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
        } catch (_) {}
      }
      final modeStr =
          (metadata['reflectionMode'] ?? metadata['mode']) as String?;
      if (modeStr != null) {
        final mode = _parseReflectionMode(modeStr);
        final localizedMode = _modeLabel(l10n, mode);
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: tokens.textMuted.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: tokens.borderColor.withValues(alpha: 0.3),
              width: 0.5,
            ),
          ),
          child: Text(
            localizedMode,
            style: theme.textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        );
      }
    }
    return null;
  }

  ReflectionMode _parseReflectionMode(String? modeStr) {
    return ReflectionMode.fromValue(modeStr);
  }

  String _modeLabel(AppLocalizations l10n, ReflectionMode mode) {
    return switch (mode) {
      ReflectionMode.selfControl => l10n.reflectionModeSelfControl,
      ReflectionMode.habitResistance => l10n.reflectionModeHabitResistance,
      ReflectionMode.repentance => l10n.reflectionModeRepentance,
      ReflectionMode.gratitude => l10n.reflectionModeGratitude,
      ReflectionMode.dailyReview => l10n.reflectionModeDailyReview,
      ReflectionMode.custom => l10n.reflectionModeCustom,
    };
  }

  IconData _iconForKey(String key) {
    return switch (key) {
      'checklist' => Icons.check_circle_outline_rounded,
      'repeat' => Icons.repeat_rounded,
      'menu_book' => Icons.menu_book_rounded,
      'lock' => Icons.lock_outline_rounded,
      'fingerprint' => Icons.fingerprint_rounded,
      'favorite' => Icons.favorite_rounded,
      'auto_awesome' => Icons.auto_awesome_rounded,
      _ => Icons.task_alt_rounded,
    };
  }
}

class _DhikrActionButton extends ConsumerStatefulWidget {
  const _DhikrActionButton({
    required this.item,
    required this.progressData,
    required this.slot,
    required this.logDay,
    required this.sectionColor,
    required this.textTheme,
  });

  final TrackerItem item;
  final RoutineItemProgress progressData;
  final RoutineTimeKey slot;
  final DateTime logDay;
  final Color sectionColor;
  final TextTheme textTheme;

  @override
  ConsumerState<_DhikrActionButton> createState() => _DhikrActionButtonState();
}

class _DhikrActionButtonState extends ConsumerState<_DhikrActionButton> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      _submit(_controller.text);
    }
  }

  bool _submitting = false;

  DhikrTimeGate _gate() => dhikrTimeGate(
    item: widget.item,
    key: widget.slot,
    view: ref.read(routineDayViewProvider(widget.logDay)).value,
    date: widget.logDay,
    now: DateTime.now(),
  );

  /// "✓ করেছিলাম": this time, over and not full, marked done at once.
  Future<void> _markDone() async {
    final overall =
        widget.progressData.targetCount?.toInt() ??
        widget.item.targetValue?.toInt() ??
        0;
    await ref
        .read(trackerRepositoryProvider)
        .markDhikrTimesDone(
          trackerItemId: widget.item.id,
          date: widget.logDay,
          targets: {
            widget.slot: dhikrRoutineSlotTarget(widget.item, widget.slot),
          },
          targetCount: overall == 0 ? null : overall,
        );
  }

  Future<void> _submit(String value) async {
    final raw = value.trim();
    if (raw.isEmpty || _submitting) return;
    if (!_gate().isOpen) {
      _controller.clear();
      return;
    }

    _submitting = true;
    _controller.clear();

    try {
      final normalized = AppNumberFormatter.normalizeDigits(raw);
      final val = int.tryParse(normalized);

      if (val != null && val > 0) {
        final sessionTarget =
            getSessionTargetForSlot(widget.item, widget.slot)?.toInt() ?? 0;
        final overallTarget =
            widget.progressData.targetCount?.toInt() ??
            widget.item.targetValue?.toInt() ??
            0;

        int current;
        int target;

        if (sessionTarget > 0) {
          current = widget.progressData.sessionCounts?[widget.slot.value] ?? 0;
          target = sessionTarget;
        } else {
          current = widget.progressData.completedCount?.toInt() ?? 0;
          target = overallTarget;
        }

        int nextCount = current + val;
        if (target > 0) {
          nextCount = nextCount.clamp(0, target);
        }

        final delta = nextCount - current;
        if (delta > 0) {
          await ref
              .read(trackerRepositoryProvider)
              .addDhikrCount(
                trackerItemId: widget.item.id,
                date: widget.logDay,
                amount: delta,
                targetCount: overallTarget == 0 ? null : overallTarget,
                routineSlot: widget.slot,
              );
        }
      }
    } finally {
      if (mounted) {
        _submitting = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gate = dhikrTimeGate(
      item: widget.item,
      key: widget.slot,
      view: ref.watch(routineDayViewProvider(widget.logDay)).value,
      date: widget.logDay,
      now: ref.watch(minuteTickerProvider),
    );
    if (!gate.isOpen) {
      final own = dhikrRoutineSlotTarget(widget.item, widget.slot);
      final count = widget.progressData.sessionCounts?[widget.slot.value] ?? 0;
      if (gate.canMarkDone && count < own) {
        return TextButton.icon(
          onPressed: _markDone,
          icon: Icon(Icons.check_rounded, size: 14, color: widget.sectionColor),
          style: TextButton.styleFrom(
            foregroundColor: widget.sectionColor,
            visualDensity: VisualDensity.compact,
            minimumSize: const Size(0, 28),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            backgroundColor: widget.sectionColor.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          label: Text(
            AppLocalizations.of(context).dhikrMarkDone,
            style: widget.textTheme.labelSmall?.copyWith(
              color: widget.sectionColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
      return SizedBox(
        width: 56,
        height: 28,
        child: Icon(
          Icons.schedule_rounded,
          size: 18,
          color: widget.sectionColor.withValues(alpha: 0.4),
        ),
      );
    }
    return SizedBox(
      width: 56,
      height: 28,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: const TextInputType.numberWithOptions(
          signed: false,
          decimal: false,
        ),
        textInputAction: TextInputAction.done,
        textAlign: TextAlign.center,
        style: widget.textTheme.labelMedium?.copyWith(
          color: widget.sectionColor,
          fontWeight: FontWeight.bold,
        ),
        decoration: InputDecoration(
          hintText: '+#',
          hintStyle: widget.textTheme.labelMedium?.copyWith(
            color: widget.sectionColor.withValues(alpha: 0.5),
          ),
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: widget.sectionColor.withValues(alpha: 0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(
              color: widget.sectionColor.withValues(alpha: 0.15),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(
              color: widget.sectionColor.withValues(alpha: 0.15),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide(color: widget.sectionColor),
          ),
        ),
        onSubmitted: _submit,
      ),
    );
  }
}

/// The colour of an item's section (amal, dhikr, reading, ...).
Color _sectionColor(AppThemeTokens tokens, String section) {
  switch (section.toLowerCase().trim()) {
    case 'daily_amal':
    case 'dailyamal':
    case 'amal':
      return tokens.amal;
    case 'dhikr':
      return tokens.dhikr;
    case 'reading':
      return tokens.readingAccent;
    case 'gunah':
    case 'reflection':
      return tokens.reflectionAccent;
    case 'dua':
      return tokens.dua;
    default:
      return tokens.primaryAccent;
  }
}

/// "Ready-made" / "Your time" next to a routine time's name.
class _TimeBadge extends StatelessWidget {
  const _TimeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: tokens.textSecondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A time's items on its own page: split by kind (or one kind), the done
/// ones folded under a bar, "all done" when nothing is left.
class _FocusedItems extends ConsumerWidget {
  const _FocusedItems({
    required this.shown,
    required this.timeDone,
    required this.filter,
    required this.folded,
    required this.grouped,
    required this.kindCounts,
    required this.showDone,
    required this.buildList,
    required this.ofKind,
    this.onReadDuas,
    this.duasOnly = false,
    this.duasLeft = 0,
    this.duasTotal = 0,
    this.onStartDhikr,
    this.dhikrOnly = false,
    this.dhikrLeft = 0,
    this.dhikrTotal = 0,
  });

  /// Opens the dhikr session (null when the time has no dhikr).
  final void Function([String? startItemId])? onStartDhikr;
  final bool dhikrOnly;
  final int dhikrLeft;
  final int dhikrTotal;

  /// Opens the dua reader (null when the time has no duas).
  final void Function([String? startItemId])? onReadDuas;

  /// Only the duas are shown: a big "read the duas" button on top.
  final bool duasOnly;
  final int duasLeft;
  final int duasTotal;

  final List<RoutineItemProgress> shown;

  /// Every item of the time is done (whatever kind is on screen).
  final bool timeDone;

  /// The kind on screen (null: every kind).
  final RoutineItemCategory? filter;
  final List<RoutineItemProgress> folded;
  final bool grouped;
  final Map<RoutineItemCategory, ({int done, int total})> kindCounts;
  final bool showDone;
  final Widget Function(List<RoutineItemProgress> list) buildList;
  final List<RoutineItemProgress> Function(
    List<RoutineItemProgress> list,
    RoutineItemCategory kind,
  )
  ofKind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);
    final doneText = routineDoneText(
      l10n,
      timeDone: timeDone,
      shown: shown,
      filter: filter,
    );
    final canHide =
        showDone &&
        shown.any((e) => e.isComplete) &&
        shown.any((e) => !e.isComplete);
    final showDoneController = ref.read(routineShowDoneProvider.notifier);

    final readDuas = onReadDuas;
    final readLabel = duasLeft <= 0
        ? l10n.routineReadDuasAgain
        : duasLeft >= duasTotal
        ? l10n.routineReadAllDuas
        : l10n.routineReadRestDuas(digits(duasLeft));

    final startDhikr = onStartDhikr;
    final dhikrLabel = dhikrLeft <= 0
        ? l10n.routineDhikrAgain
        : dhikrLeft >= dhikrTotal
        ? l10n.routineStartDhikr
        : l10n.routineDhikrRest(digits(dhikrLeft));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dhikrOnly && startDhikr != null) ...[
          FilledButton.icon(
            onPressed: () => startDhikr(),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.dhikrAccent,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              dhikrLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (duasOnly && readDuas != null) ...[
          FilledButton.icon(
            onPressed: () => readDuas(),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.primaryAccent,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              readLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (doneText != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: tokens.successColor,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    doneText,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.successColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (grouped) ...[
          for (final kind in RoutineItemCategory.values)
            if (ofKind(shown, kind).isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        routineCategoryLabel(l10n, kind),
                        style: textTheme.labelLarge?.copyWith(
                          color: tokens.primaryAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (kind == RoutineItemCategory.dhikr && startDhikr != null)
                      TextButton.icon(
                        onPressed: () => startDhikr(),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(l10n.routineDhikrShort),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.dhikrAccent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    if (kind == RoutineItemCategory.dua && readDuas != null)
                      TextButton.icon(
                        onPressed: () => readDuas(),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(l10n.routineReadDuasShort),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.primaryAccent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    Text(
                      '${digits(kindCounts[kind]?.done ?? 0)}/'
                      '${digits(kindCounts[kind]?.total ?? 0)}',
                      style: textTheme.labelSmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              buildList(ofKind(shown, kind)),
              const SizedBox(height: AppSpacing.sm),
            ],
        ] else
          buildList(shown),
        if (folded.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _DoneFoldBar(
            label: l10n.routineDoneFolded(digits(folded.length)),
            onTap: () => showDoneController.set(true),
          ),
        ] else if (canHide)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showDoneController.set(false),
              icon: const Icon(Icons.expand_less_rounded, size: 18),
              label: Text(l10n.routineHideDone),
              style: TextButton.styleFrom(
                foregroundColor: tokens.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
      ],
    );
  }
}

/// "✓ N done: show": the folded done items of a time.
class _DoneFoldBar extends StatelessWidget {
  const _DoneFoldBar({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Material(
      color: tokens.successColor.withValues(alpha: 0.06),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: tokens.successColor.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
                color: tokens.successColor,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, color: tokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// "All 9 · Amal 1 · Dhikr 2 ...": which kind of the time's items to show.
class _KindFilterRow extends ConsumerWidget {
  const _KindFilterRow({
    required this.kindCounts,
    required this.total,
    required this.selected,
  });

  final Map<RoutineItemCategory, ({int done, int total})> kindCounts;
  final int total;
  final RoutineItemCategory? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);
    final controller = ref.read(routineCategoryFilterProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _KindFilterPill(
            label: '${l10n.routineFilterAll} ${digits(total)}',
            selected: selected == null,
            onTap: () => controller.show(null),
          ),
          for (final kind in RoutineItemCategory.values)
            if (kindCounts[kind] case final count?) ...[
              const SizedBox(width: AppSpacing.xs),
              _KindFilterPill(
                label:
                    '${routineCategoryLabel(l10n, kind)} '
                    '${digits(count.total)}',
                selected: selected == kind,
                onTap: () => controller.show(selected == kind ? null : kind),
              ),
            ],
        ],
      ),
    );
  }
}

class _KindFilterPill extends StatelessWidget {
  const _KindFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = tokens.primaryAccent;
    final radius = BorderRadius.circular(AppRadius.pill);
    // A 48dp tall tap area around a smaller pill.
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.14)
                    : tokens.cardBackground,
                borderRadius: radius,
                border: Border.all(
                  color: selected
                      ? accent.withValues(alpha: 0.55)
                      : tokens.borderColor,
                ),
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected ? accent : tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
