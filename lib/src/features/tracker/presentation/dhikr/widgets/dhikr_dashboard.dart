import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/providers/minute_ticker_provider.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_dhikr_item_controller.dart';
import '../utils/dhikr_l10n_helper.dart';
import '../utils/dhikr_tap_target.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_card.dart';
import 'dhikr_list_title.dart';
import 'dhikr_total_summary_card.dart';
import 'dhikr_tasbih_counter.dart';
import 'dhikr_milestone_row.dart';
import 'dhikr_selector_carousel.dart';
import '../../dhikr_showcase.dart';
import '../providers/dhikr_daily_progress_provider.dart';
import '../providers/selected_dhikr_date_controller.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../day_planner/domain/plan_block_time.dart';
import '../../../../routine_times/domain/routine_time.dart';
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

class DhikrDashboard extends ConsumerWidget {
  const DhikrDashboard({
    required this.date,
    required this.categories,
    required this.progress,
    required this.reminders,
    super.key,
  });

  final DateTime date;
  final DhikrDailyProgress progress;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;

  /// The sun path on top, then the whole page as before ("all dhikr"), or
  /// the picked prayer's dhikr: the carousel and counter for those, and
  /// each routine time's dhikr (a dhikr in several times is in each).
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = progress.items;
    if (items.isEmpty) return _buildAllView(context, ref);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final day = watchSunPathDay(ref, date);
    final logsByItemId = progress.logsByItemId;
    final sections = itemsByEveryTime(items, day.times, day.prayers);
    final groupProgress = timeGroupProgress(
      sections,
      day.prayers,
      (item, time) => dhikrTimeProgress(item, logsByItemId[item.id], time),
    );
    final current = day.currentGroup;
    // Not picked yet: open at the time of day it is when that time has
    // dhikr, else the whole page.
    final choice =
        ref.watch(dhikrViewChoiceProvider) ??
        (current != null && groupProgress[current]!.total > 0
            ? AmalViewChoice.group(current)
            : const AmalViewChoice.all());
    final viewController = ref.read(dhikrViewChoiceProvider.notifier);
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AmalSunPathCard(
          jumuah: ref.watch(jumuahOnDateProvider(date)),
          accent: tokens.dhikrAccent,
          headline: l10n.dhikrSunDone(
            n(progress.completedItems),
            n(progress.totalItems),
          ),
          allLabel: l10n.dhikrSunAll,
          dotSemantics: l10n.timeSunDotSemantics,
          progress: groupProgress,
          completed: progress.completedItems,
          total: progress.totalItems,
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
            accent: tokens.dhikrAccent,
            sections: sectionsOfGroup(sections, choice.group, day.prayers),
            selectedKey: choice.timeKey,
            doneIn: (section) => section.items
                .where(
                  (item) =>
                      dhikrTimeProgress(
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
          _buildAllView(context, ref)
        else
          ..._buildTimeView(
            context,
            ref,
            sections: sectionsForChoice(sections, choice, day.prayers),
            openGroup: choice.group!,
            currentGroup: current,
            prayers: day.prayers,
          ),
        if (showAnytimeMoreHint(choice, anytimeItemCount(sections)))
          AnytimeMoreHint(
            count: anytimeItemCount(sections),
            accent: tokens.dhikrAccent,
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
          accentColor: tokens.dhikrAccent,
        ),
      ];
    }
    String n(num value) => AppTimeFormatter.localizeDigits(
      value % 1 == 0 ? '${value.round()}' : value.toStringAsFixed(1),
      l10n.localeName,
    );
    final logsByItemId = progress.logsByItemId;
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    double progressIn(TrackerItem item, RoutineTime? time) =>
        dhikrTimeProgress(item, logsByItemId[item.id], time);

    // Counted only while its time runs (the user's rule, 2026-12-07).
    final view = ref.watch(routineDayViewProvider(date)).value;
    final now = ref.watch(minuteTickerProvider);
    DhikrTimeGate gateOf(TrackerItem item, RoutineTime? time) => dhikrTimeGate(
      item: item,
      key: time?.key,
      view: view,
      date: date,
      now: now,
    );

    // The dhikr of this prayer, each once, and the routine time the counter
    // counts into (like the routine page): of its times under this prayer
    // the one running now, else the next to start, else the first. On a
    // Friday "Friday" (until Dhuhr) comes before "After Dhuhr", so the first
    // one alone said "সময় শেষ" at 1:42 PM while After Dhuhr ran (a user's
    // screenshot, 2026-12-11).
    final shown = <TrackerItem>[];
    final firstTime = <String, RoutineTime?>{};
    final timesOf = <String, List<RoutineTime?>>{};
    for (final section in sections) {
      for (final item in section.items) {
        if (!timesOf.containsKey(item.id)) shown.add(item);
        (timesOf[item.id] ??= []).add(section.time);
      }
    }
    for (final item in shown) {
      firstTime[item.id] = dhikrCounterTime(
        timesOf[item.id]!,
        (time) => gateOf(item, time),
      );
    }
    final openNow = <String>{};
    for (final item in shown) {
      if (gateOf(item, firstTime[item.id]).isOpen) openNow.add(item.id);
    }
    bool unfinished(TrackerItem item) =>
        progressIn(item, firstTime[item.id]) < 1;
    final selectedId = ref.watch(selectedDhikrItemIdProvider);
    final effective =
        shown.where((item) => item.id == selectedId).firstOrNull ??
        shown
            .where((item) => openNow.contains(item.id) && unfinished(item))
            .firstOrNull ??
        shown.where(unfinished).firstOrNull ??
        shown.first;
    final counterRoutineTime = firstTime[effective.id];
    final counterTime = counterRoutineTime?.key;
    final log = logsByItemId[effective.id];
    final target = dhikrTargetFor(effective, log);
    // The counter counts into that routine time: when the time has its own
    // target it shows the time's count (like the routine's dhikr session),
    // so a full time takes no more taps and reset takes only that time's
    // count; else the day's count, as before.
    final counter = dhikrCounterIn(effective, log, counterRoutineTime);
    final ownTime = counter.own ? counterTime : null;
    final counterGate = gateOf(effective, counterRoutineTime);
    final counterFull = counter.target > 0 && counter.current >= counter.target;
    final category = findDhikrCategory(categories, effective.categoryId);
    final toggles = ref.watch(dhikrSectionToggleProvider);

    return [
      Transform.translate(
        offset: const Offset(-AppSpacing.lg, 0),
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: DhikrSelectorCarousel(
            items: shown,
            logsByItemId: logsByItemId,
            categories: categories,
            selectedId: effective.id,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.xxl),
      DhikrTasbihCounter(
        key: ValueKey(
          '${effective.id}-${counterTime?.value ?? 'day'}-'
          '${shortDhikrDate(date)}',
        ),
        title: DhikrL10nHelper.localizeItemTitle(context, effective.title),
        subtitle: category?.name != null
            ? DhikrL10nHelper.localizeCategoryName(context, category!.name)
            : null,
        completed: counter.current,
        target: counter.target,
        noCap: dhikrHasNoCap(effective),
        // The cards above show the day's count; say that this one is the
        // time's own (e.g. 15 of 33 here, 15/165 for the day).
        targetLabel: counter.own
            ? l10n.ofTargetThisTime(n(counter.target))
            : null,
        lockNote: counterFull
            ? null
            : dhikrGateNote(
                l10n,
                counterGate,
                done: counter.current,
                target: counter.target,
              ),
        onMarkDone: counter.own && !counterFull && counterGate.canMarkDone
            ? () => _markDone(ref, effective, log, [counterTime!])
            : null,
        onAdd: () => _addCount(
          ref,
          effective,
          log,
          1,
          routineSlot: counterTime,
          limitToSlot: counter.own,
        ),
        onMinus: () => _addCount(
          ref,
          effective,
          log,
          -1,
          routineSlot: counterTime,
          limitToSlot: counter.own,
        ),
        onPlusTen: () => _addCount(
          ref,
          effective,
          log,
          10,
          routineSlot: counterTime,
          limitToSlot: counter.own,
        ),
        onCustomAmount: (amount) => _addCount(
          ref,
          effective,
          log,
          amount,
          routineSlot: counterTime,
          limitToSlot: counter.own,
        ),
        onReset: () => _resetCount(ref, effective, log, routineSlot: ownTime),
        captureRestore: () => _captureRestore(ref, effective, log),
      ),
      if (counter.own) ...[
        const SizedBox(height: AppSpacing.sm),
        Text(
          target > 0
              ? l10n.dhikrDayTotal(n(log?.completedCount ?? 0), n(target))
              : l10n.dhikrDayTotalNoTarget(n(log?.completedCount ?? 0)),
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        ),
      ],
      const SizedBox(height: AppSpacing.xl),
      DhikrMilestoneRow(completed: counter.current, target: counter.target),
      const SizedBox(height: AppSpacing.xxl),
      for (final section in sections) ...[
        TimeSectionCard(
          accent: tokens.dhikrAccent,
          title: section.time == null
              ? l10n.amalSunAnytime
              : routineTimeName(
                  l10n,
                  section.time!,
                  jumuah: ref.watch(jumuahOnDateProvider(date)),
                ),
          done: section.items
              .where((item) => progressIn(item, section.time) >= 1)
              .length,
          total: section.items.length,
          isNow: section.groupOn(prayers) == currentGroup,
          open: amalSectionOpen(
            toggles,
            section.key,
            inPickedGroup: section.groupOn(prayers) == openGroup,
          ),
          onTap: () => ref
              .read(dhikrSectionToggleProvider.notifier)
              .toggle(
                section.key,
                open: amalSectionOpen(
                  toggles,
                  section.key,
                  inPickedGroup: section.groupOn(prayers) == openGroup,
                ),
              ),
          children: [
            for (final item in section.items) ...[
              () {
                // Under a time with its own target the card shows only that
                // time's count (7/7 under Fajr, 0/7 under Maghrib), not the
                // day's 7/14 under both (the user's ask, 2026-12-07).
                final log = logsByItemId[item.id];
                final own = ownTimeTarget(item, section.time)?.round();
                final count = own == null
                    ? null
                    : sessionAmount(
                        log?.sessionCountsJson,
                        section.time!,
                      ).round();
                final gate = gateOf(item, section.time);
                final full = own != null && count! >= own;
                return DhikrItemCard(
                  key: ValueKey(
                    '${item.id}-${section.key}-${shortDhikrDate(date)}',
                  ),
                  date: date,
                  item: item,
                  log: log,
                  category: findDhikrCategory(categories, item.categoryId),
                  reminder: remindersByItemId[item.id],
                  selected: item.id == effective.id,
                  onSelected: () => ref
                      .read(selectedDhikrItemIdProvider.notifier)
                      .select(item.id),
                  count: count,
                  target: own,
                  lockNote: full
                      ? null
                      : dhikrGateNote(
                          l10n,
                          gate,
                          done: count ?? 0,
                          target: own ?? 0,
                        ),
                  onMarkDone: own != null && !full && gate.canMarkDone
                      ? () => _markDone(ref, item, log, [section.time!.key])
                      : null,
                  onIncrement: (amount) =>
                      _addInTime(l10n, ref, item, log, amount, section.time),
                );
              }(),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  /// No time picked: a dhikr in routine times counts into the time the
  /// clock says; when none takes a count the "+" is grey and says why,
  /// and times that are over may be marked done at once.
  ({String? lockNote, List<RoutineTimeKey> markable}) Function(
    TrackerItem item,
    DhikrLog? log,
  )
  _clockOf(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(routineDayViewProvider(date)).value;
    final now = ref.watch(minuteTickerProvider);
    return (TrackerItem item, DhikrLog? log) {
      final target = dhikrTapTargetFor(
        item: item,
        log: log,
        view: view,
        date: date,
        now: now,
      );
      return (
        lockNote: target.blocked == null
            ? null
            : dhikrTapBlockedMessage(l10n, target),
        markable: dhikrMarkableTimes(
          item: item,
          log: log,
          view: view,
          date: date,
          now: now,
        ),
      );
    };
  }

  Widget _buildAllView(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final clockOf = _clockOf(context, ref);
    final selectedItemId = ref.watch(selectedDhikrItemIdProvider);
    final items = progress.items;
    final logsByItemId = progress.logsByItemId;
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final effectiveItem = effectiveSelectedDhikrItem(items, selectedItemId);

    final tokens = context.tokens;

    int? morningIdx;
    int? eveningIdx;
    int? istighfarIdx;
    int? duroodIdx;

    for (var idx = 0; idx < items.length; idx++) {
      final title = items[idx].title.toLowerCase();
      final meta = items[idx].metadataJson ?? '';

      if (morningIdx == null &&
          (meta.contains('morning_dhikr') || title.contains('morning'))) {
        morningIdx = idx;
      } else if (eveningIdx == null &&
          (meta.contains('evening_dhikr') || title.contains('evening'))) {
        eveningIdx = idx;
      } else if (istighfarIdx == null &&
          (meta.contains('istighfar') ||
              title.contains('istighfar') ||
              title.contains('ইস্তিগফার'))) {
        istighfarIdx = idx;
      } else if (duroodIdx == null &&
          (meta.contains('durood') ||
              title.contains('durood') ||
              title.contains('দরূদ') ||
              title.contains('দরুদ') ||
              title.contains('দুরুদ'))) {
        duroodIdx = idx;
      }
    }

    // Fallbacks to avoid breaking showcase
    morningIdx ??= items.isNotEmpty ? 0 : null;
    eveningIdx ??= items.length > 1 ? 1 : null;
    istighfarIdx ??= items.length > 2 ? 2 : null;
    duroodIdx ??= items.length > 3 ? 3 : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DhikrShowcase.buildProgressTarget(
          context,
          hasItems: items.isNotEmpty,
          child: DhikrTotalSummaryCard(
            rawCompletedCount: progress.rawCompletedCount,
            creditedCompletedCount: progress.creditedCompletedCount,
            completedItems: progress.completedItems,
            totalItems: progress.totalItems,
            targetCount: progress.totalTarget,
            date: date,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PremiumEmptyState(
              icon: Icons.mosque_rounded,
              title: l10n.startFirstRemembrance,
              body: l10n.addDhikrTargetBegin,
              accentColor: tokens.dhikrAccent,
            ),
          )
        else ...[
          // Carousel selector (takes full width, unpadded internally)
          Transform.translate(
            offset: const Offset(
              -AppSpacing.lg,
              0,
            ), // Adjust if layout adds padding
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: DhikrSelectorCarousel(
                items: items,
                logsByItemId: logsByItemId,
                categories: categories,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          if (effectiveItem != null) ...[
            DhikrShowcase.buildTasbihTarget(
              context,
              hasItems: items.isNotEmpty,
              child: DhikrTasbihCounter(
                key: ValueKey('${effectiveItem.id}-${shortDhikrDate(date)}'),
                title: DhikrL10nHelper.localizeItemTitle(
                  context,
                  effectiveItem.title,
                ),
                subtitle:
                    findDhikrCategory(
                          categories,
                          effectiveItem.categoryId,
                        )?.name !=
                        null
                    ? DhikrL10nHelper.localizeCategoryName(
                        context,
                        findDhikrCategory(
                          categories,
                          effectiveItem.categoryId,
                        )!.name,
                      )
                    : null,
                completed: logsByItemId[effectiveItem.id]?.completedCount ?? 0,
                target: dhikrTargetFor(
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                ),
                noCap: dhikrHasNoCap(effectiveItem),
                // No time picked: a dhikr in routine times counts into the
                // time the clock says (_addTapped).
                lockNote: clockOf(
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                ).lockNote,
                onMarkDone: () {
                  final log = logsByItemId[effectiveItem.id];
                  final markable = clockOf(effectiveItem, log).markable;
                  return markable.isEmpty
                      ? null
                      : () => _markDone(ref, effectiveItem, log, markable);
                }(),
                onAdd: () => _addTapped(
                  context,
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                  1,
                ),
                onMinus: () => _addCount(
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                  -1,
                ),
                onPlusTen: () => _addTapped(
                  context,
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                  10,
                ),
                onCustomAmount: (amount) => _addTapped(
                  context,
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                  amount,
                ),
                onReset: () => _resetCount(
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                ),
                captureRestore: () => _captureRestore(
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            DhikrMilestoneRow(
              completed: logsByItemId[effectiveItem.id]?.completedCount ?? 0,
              target: dhikrTargetFor(
                effectiveItem,
                logsByItemId[effectiveItem.id],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],

          const DhikrListTitle(),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < items.length; i++) ...[
            _buildShowcaseDhikrItem(
              context,
              ref,
              clockOf,
              i,
              items[i],
              logsByItemId[items[i].id],
              findDhikrCategory(categories, items[i].categoryId),
              remindersByItemId[items[i].id],
              items[i].id == effectiveItem?.id,
              items.isNotEmpty,
              morningIdx: morningIdx,
              eveningIdx: eveningIdx,
              istighfarIdx: istighfarIdx,
              duroodIdx: duroodIdx,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }

  Widget _buildShowcaseDhikrItem(
    BuildContext context,
    WidgetRef ref,
    ({String? lockNote, List<RoutineTimeKey> markable}) Function(
      TrackerItem item,
      DhikrLog? log,
    )
    clockOf,
    int i,
    TrackerItem item,
    DhikrLog? log,
    TrackerCategory? category,
    ReminderRule? reminder,
    bool selected,
    bool hasItems, {
    required int? morningIdx,
    required int? eveningIdx,
    required int? istighfarIdx,
    required int? duroodIdx,
  }) {
    final clock = clockOf(item, log);
    final itemWidget = DhikrItemCard(
      key: ValueKey('${item.id}-${shortDhikrDate(date)}'),
      date: date,
      item: item,
      log: log,
      category: category,
      reminder: reminder,
      selected: selected,
      lockNote: clock.lockNote,
      onMarkDone: clock.markable.isEmpty
          ? null
          : () => _markDone(ref, item, log, clock.markable),
      onSelected: () =>
          ref.read(selectedDhikrItemIdProvider.notifier).select(item.id),
      onIncrement: (amount) => _addTapped(context, ref, item, log, amount),
    );

    if (i == morningIdx) {
      return DhikrShowcase.buildPresetDhikrsTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == eveningIdx) {
      return DhikrShowcase.buildSilentRemindersTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == istighfarIdx) {
      return DhikrShowcase.buildInitialProgressTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == duroodIdx) {
      return DhikrShowcase.buildRoutineLinkedTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    }
    return itemWidget;
  }

  Future<void> _addCount(
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
    int amount, {
    RoutineTimeKey? routineSlot,
    bool limitToSlot = true,
    DateTime? onDate,
  }) {
    final target = dhikrTargetFor(item, log);
    return ref
        .read(trackerRepositoryProvider)
        .addDhikrCount(
          trackerItemId: item.id,
          date: onDate ?? date,
          amount: amount,
          targetCount: target == 0 ? null : target,
          routineSlot: routineSlot,
          // "−" on a counter that shows the day's count takes from the day.
          limitToSlot: limitToSlot,
        );
  }

  /// The routine's day view of [date], or null while it cannot be built
  /// (no prayer times yet): then no time is closed.
  Future<RoutineDayView?> _viewOf(WidgetRef ref) async {
    try {
      return await ref.read(routineDayViewProvider(date).future);
    } catch (_) {
      return null;
    }
  }

  /// "✓ করেছিলাম": routine times [keys] of [item] (over, not full) marked
  /// done at once, each up to its own target.
  Future<void> _markDone(
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
    List<RoutineTimeKey> keys,
  ) {
    final target = dhikrTargetFor(item, log);
    return ref
        .read(trackerRepositoryProvider)
        .markDhikrTimesDone(
          trackerItemId: item.id,
          date: date,
          targets: {
            for (final key in keys) key: dhikrRoutineSlotTarget(item, key),
          },
          targetCount: target == 0 ? null : target,
        );
  }

  /// A "+" on a card under routine time [time]: counts into that time.
  /// When the time's own target is already reached nothing would be added,
  /// so it throws [DhikrCountNotAdded] and the card puts its shown count
  /// back instead of showing a count that was never saved (51 shown, 20
  /// saved; QA 2026-11-24).
  Future<void> _addInTime(
    AppLocalizations l10n,
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
    int amount,
    RoutineTime? time,
  ) async {
    if (amount > 0 && time != null) {
      final view = await _viewOf(ref);
      final gate = dhikrTimeGate(
        item: item,
        key: time.key,
        view: view,
        date: date,
        now: DateTime.now(),
      );
      if (!gate.isOpen) {
        throw DhikrCountNotAdded(
          dhikrGateNote(l10n, gate) ?? l10n.dhikrGateOverShort,
        );
      }
      final own = ownTimeTarget(item, time);
      if (own != null && sessionAmount(log?.sessionCountsJson, time) >= own) {
        throw DhikrCountNotAdded(
          l10n.dhikrTapTimeFull(routineTimeName(l10n, time)),
        );
      }
    }
    return _addCount(ref, item, log, amount, routineSlot: time?.key);
  }

  /// A "+" made without picking a time (the all-dhikr list and its
  /// counter): a dhikr in routine times counts into the time the clock
  /// says ([dhikrTapTargetFor]); when that adds nothing, throws
  /// [DhikrCountNotAdded] with the reason, and the counter puts its shown
  /// count back.
  Future<void> _addTapped(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
    int amount,
  ) async {
    if (amount <= 0) return _addCount(ref, item, log, amount);
    final l10n = AppLocalizations.of(context);
    RoutineDayView? view;
    try {
      view = await ref.read(routineDayViewProvider(date).future);
    } catch (_) {
      view = null;
    }
    final repository = ref.read(trackerRepositoryProvider);
    final yesterday = DateTime(date.year, date.month, date.day - 1);
    DhikrLog? yesterdayLog;
    try {
      yesterdayLog = (await repository.watchDhikrLogsForDate(yesterday).first)
          .where((entry) => entry.trackerItemId == item.id)
          .firstOrNull;
    } catch (_) {
      yesterdayLog = null;
    }
    final target = dhikrTapTargetFor(
      item: item,
      log: log,
      view: view,
      date: date,
      now: DateTime.now(),
      yesterdayLog: yesterdayLog,
    );
    if (target.isDay) return _addCount(ref, item, log, amount);
    final slot = target.slot;
    if (slot == null) {
      throw DhikrCountNotAdded(dhikrTapBlockedMessage(l10n, target));
    }
    if (target.lastNight) {
      // Last night's time (Tahajjud after midnight) is counted on
      // yesterday's log, as the routine does. Today's card does not show
      // it, so the card puts its count back and says where it went.
      await _addCount(
        ref,
        item,
        yesterdayLog,
        amount,
        routineSlot: slot,
        onDate: yesterday,
      );
      final time = view?.timesByRuleId.values
          .where((time) => time.key == slot)
          .firstOrNull;
      throw DhikrCountNotAdded(
        time == null
            ? l10n.dhikrTapCountedLastNight('')
            : dhikrTapLastNightMessage(l10n, time),
      );
    }
    return _addCount(ref, item, log, amount, routineSlot: slot);
  }

  /// "রিসেট": with [routineSlot] (a time with its own target, whose count
  /// the counter shows) only that time's count goes to 0 and the day's goes
  /// down by as much, as in the routine's dhikr session; else the day's
  /// count goes to 0.
  Future<void> _resetCount(
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log, {
    RoutineTimeKey? routineSlot,
  }) {
    final target = dhikrTargetFor(item, log);
    final repository = ref.read(trackerRepositoryProvider);
    if (routineSlot != null) {
      return repository.setDhikrSlotCount(
        trackerItemId: item.id,
        date: date,
        routineSlot: routineSlot,
        count: 0,
        targetCount: target == 0 ? null : target,
      );
    }
    return repository.setDhikrCount(
      trackerItemId: item.id,
      date: date,
      completedCount: 0,
      targetCount: target == 0 ? null : target,
    );
  }

  /// What "ফিরিয়ে নিন" after a reset does: puts the log back as it is now,
  /// the day's count and every routine time's (the reset clears both;
  /// routine review #3). Needs no ref later (#4).
  Future<void> Function() _captureRestore(
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
  ) {
    final repository = ref.read(trackerRepositoryProvider);
    final counts = DhikrLogCounts.of(log);
    final target = dhikrTargetFor(item, log);
    final day = date;
    return () => repository.restoreDhikrLog(
      trackerItemId: item.id,
      date: day,
      counts: counts,
      targetCount: target == 0 ? null : target,
    );
  }
}

/// Only the cards [itemIds] of [date], in that order, each counted exactly
/// as on the Dhikr page's list (the clock's time, its lock and
/// "করেছিলাম"): the amal challenge's "আজকের জিকির" sheet on Home (the
/// owner, 2026-12-11).
class DhikrCardList extends ConsumerWidget {
  const DhikrCardList({
    required this.date,
    required this.itemIds,
    this.onOpen,
    super.key,
  });

  final DateTime date;
  final List<String> itemIds;

  /// A tap on a card (not its "+"): the amal challenge opens its big
  /// counter there. Without it a tap does nothing.
  final ValueChanged<TrackerItem>? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final progressAsync = ref.watch(dhikrDailyProgressProvider(date));
    final categories =
        ref.watch(dhikrCategoriesProvider).value ?? const <TrackerCategory>[];
    final reminders =
        ref.watch(dhikrReminderRulesProvider).value ?? const <ReminderRule>[];
    return progressAsync.when(
      error: (error, _) => PremiumErrorCard(message: error.toString()),
      loading: () => PremiumLoadingCard(accentColor: tokens.dhikrAccent),
      data: (progress) {
        final dashboard = DhikrDashboard(
          date: date,
          categories: categories,
          progress: progress,
          reminders: reminders,
        );
        final clockOf = dashboard._clockOf(context, ref);
        final byId = {for (final item in progress.items) item.id: item};
        final remindersByItemId = {
          for (final reminder in reminders) reminder.targetId: reminder,
        };
        final items = [
          for (final id in itemIds)
            if (byId[id] != null) byId[id]!,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items) ...[
              () {
                final log = progress.logsByItemId[item.id];
                final clock = clockOf(item, log);
                return DhikrItemCard(
                  key: ValueKey('list-${item.id}-${shortDhikrDate(date)}'),
                  date: date,
                  item: item,
                  log: log,
                  category: findDhikrCategory(categories, item.categoryId),
                  reminder: remindersByItemId[item.id],
                  selected: false,
                  lockNote: clock.lockNote,
                  onMarkDone: clock.markable.isEmpty
                      ? null
                      : () =>
                            dashboard._markDone(ref, item, log, clock.markable),
                  onSelected: onOpen == null ? () {} : () => onOpen!(item),
                  onIncrement: (amount) =>
                      dashboard._addTapped(context, ref, item, log, amount),
                );
              }(),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    );
  }
}

/// What the focused counter shows for one dhikr: the running routine time's
/// own count when it has one (morning, evening), else the day's.
({int current, int target, RoutineTimeKey? slot, String? lockNote})
_focusCounterOf(
  AppLocalizations l10n,
  TrackerItem item,
  DhikrLog? log,
  RoutineDayView? view,
  DateTime date,
  DateTime now,
) {
  final tap = dhikrTapTargetFor(
    item: item,
    log: log,
    view: view,
    date: date,
    now: now,
  );
  final slot = tap.lastNight ? null : tap.slot;
  if (slot != null) {
    return (
      current: DhikrLogCounts.of(log).sessionCounts[slot.value] ?? 0,
      target: dhikrRoutineSlotTarget(item, slot),
      slot: slot,
      lockNote: null,
    );
  }
  return (
    current: log?.completedCount ?? 0,
    target: dhikrTargetFor(item, log),
    slot: null,
    lockNote: tap.blocked == null ? null : dhikrTapBlockedMessage(l10n, tap),
  );
}

/// One big counter for the dhikr [itemIds] of [date], starting at
/// [initialId] (the amal challenge's counter, 2026-12-25): counted exactly
/// as the Dhikr page counts (the clock's time, its lock, "করেছিলাম"), with
/// "−১" always there and [quickAmounts] buttons (+10, +33, +100). With
/// [advanceOnTarget] it moves to the next dhikr not yet full once the shown
/// one reaches its target, so the four morning or evening dhikr are read
/// in a row. [footer] adds lines under the counter (the challenge's
/// "লক্ষ্যের পরে: N বেশি").
class DhikrFocusCounter extends ConsumerStatefulWidget {
  const DhikrFocusCounter({
    required this.date,
    required this.itemIds,
    required this.initialId,
    this.quickAmounts = const [],
    this.advanceOnTarget = false,
    this.advanceDelay = const Duration(milliseconds: 700),
    this.footer,
    super.key,
  });

  final DateTime date;
  final List<String> itemIds;
  final String initialId;
  final List<int> quickAmounts;
  final bool advanceOnTarget;
  final Duration advanceDelay;
  final Widget Function(
    BuildContext context,
    TrackerItem item,
    int current,
    int target,
  )?
  footer;

  @override
  ConsumerState<DhikrFocusCounter> createState() => _DhikrFocusCounterState();
}

class _DhikrFocusCounterState extends ConsumerState<DhikrFocusCounter> {
  late int _index;

  /// Whether the shown dhikr was full at the last build: moving on happens
  /// only when it becomes full here, not when it opens full.
  bool? _wasFull;
  Timer? _advance;

  @override
  void initState() {
    super.initState();
    final at = widget.itemIds.indexOf(widget.initialId);
    _index = at < 0 ? 0 : at;
  }

  @override
  void dispose() {
    _advance?.cancel();
    super.dispose();
  }

  void _goTo(int index) {
    _advance?.cancel();
    setState(() {
      _index = index;
      _wasFull = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final date = widget.date;
    final progress = ref.watch(dhikrDailyProgressProvider(date)).value;
    final view = ref.watch(routineDayViewProvider(date)).value;
    final now = ref.watch(minuteTickerProvider);
    if (progress == null) {
      return PremiumLoadingCard(accentColor: tokens.dhikrAccent);
    }
    final byId = {for (final item in progress.items) item.id: item};
    final items = [
      for (final id in widget.itemIds)
        if (byId[id] != null) byId[id]!,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final index = _index.clamp(0, items.length - 1);
    final item = items[index];
    final log = progress.logsByItemId[item.id];
    final counter = _focusCounterOf(l10n, item, log, view, date, now);
    final noCap = dhikrHasNoCap(item);
    final full = counter.target > 0 && counter.current >= counter.target;

    bool fullAt(TrackerItem other) {
      final shown = _focusCounterOf(
        l10n,
        other,
        progress.logsByItemId[other.id],
        view,
        date,
        now,
      );
      return shown.target > 0 && shown.current >= shown.target;
    }

    if (widget.advanceOnTarget && _wasFull == false && full) {
      // Just became full: on to the next one that is not, after a moment
      // to see the tick.
      int? next;
      for (var step = 1; step < items.length; step++) {
        final at = (index + step) % items.length;
        if (!fullAt(items[at])) {
          next = at;
          break;
        }
      }
      if (next != null) {
        final target = next;
        _advance?.cancel();
        _advance = Timer(widget.advanceDelay, () {
          if (mounted) _goTo(target);
        });
      }
    }
    _wasFull = full;
    final allFull = items.every(fullAt);

    final dashboard = DhikrDashboard(
      date: date,
      categories: const [],
      progress: progress,
      reminders: const [],
    );
    final markable = dhikrMarkableTimes(
      item: item,
      log: log,
      view: view,
      date: date,
      now: now,
    );
    String n(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);
    Future<void> add(int amount) =>
        dashboard._addTapped(context, ref, item, log, amount);
    Future<void> minus() => dashboard._addCount(
      ref,
      item,
      log,
      -1,
      routineSlot: counter.slot,
      limitToSlot: counter.slot != null,
    );

    Future<void> quick(int amount) async {
      try {
        await add(amount);
      } on DhikrCountNotAdded catch (reason) {
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)
          ?..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(reason.message),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (items.length > 1)
          Row(
            children: [
              IconButton(
                key: const ValueKey('dhikr-focus-previous'),
                tooltip: l10n.challenge2CounterPrevious,
                onPressed: index > 0 ? () => _goTo(index - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  l10n.challenge2CounterStep(n(index + 1), n(items.length)),
                  key: const ValueKey('dhikr-focus-step'),
                  textAlign: TextAlign.center,
                  style: text.labelLarge?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('dhikr-focus-next'),
                tooltip: l10n.challenge2CounterNext,
                onPressed: index < items.length - 1
                    ? () => _goTo(index + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        DhikrTasbihCounter(
          key: ValueKey(
            'dhikr-focus-${item.id}-${counter.slot?.value ?? 'day'}',
          ),
          title: DhikrL10nHelper.localizeItemTitle(context, item.title),
          subtitle: item.description,
          completed: counter.current,
          target: counter.target,
          noCap: noCap,
          isMissionMode: false,
          lockNote: full ? null : counter.lockNote,
          onMarkDone: markable.isEmpty
              ? null
              : () => dashboard._markDone(ref, item, log, markable),
          onAdd: () => add(1),
          onMinus: minus,
          onPlusTen: () => quick(10),
          onCustomAmount: add,
          onReset: () =>
              dashboard._resetCount(ref, item, log, routineSlot: counter.slot),
          captureRestore: () => dashboard._captureRestore(ref, item, log),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              key: const ValueKey('dhikr-focus-minus'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: counter.current > 0 ? minus : null,
              child: Text('−${n(1)}'),
            ),
            for (final amount in widget.quickAmounts)
              FilledButton.tonal(
                key: ValueKey('dhikr-focus-plus-$amount'),
                style: FilledButton.styleFrom(minimumSize: const Size(72, 48)),
                onPressed: counter.lockNote != null || (full && !noCap)
                    ? null
                    : () => quick(amount),
                child: Text('+${n(amount)}'),
              ),
          ],
        ),
        if (widget.advanceOnTarget && allFull) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            key: const ValueKey('dhikr-focus-all-done'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle_rounded, color: tokens.success),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  l10n.challenge2CounterAllDone,
                  style: text.titleSmall?.copyWith(
                    color: tokens.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (widget.footer case final footer?) ...[
          const SizedBox(height: AppSpacing.md),
          footer(context, item, counter.current, counter.target),
        ],
      ],
    );
  }
}
