import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/platform/app_platform.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../day_planner/presentation/sheets/block_editor_sheet.dart';
import '../../day_planner/presentation/sheets/template_sheet.dart';
import '../../day_planner/presentation/widgets/planner_now_card.dart';
import '../../day_planner/presentation/widgets/timeline_parts.dart';
import '../../goals/presentation/goals_tab.dart';
import '../../goals/presentation/providers/goals_providers.dart';
import '../../goals/presentation/widgets/day_tasks.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../routine_times/presentation/new_time_sheet.dart';
import '../../routine_times/presentation/routine_nudge_banner.dart';
import '../../routine_times/presentation/routine_support_panel.dart';
import '../../routine_times/presentation/sleep_time.dart';
import '../../routine_times/routine_times_providers.dart';
import 'models/routine_item_progress.dart';
import 'providers/routine_focus_provider.dart';
import 'providers/routine_progress_provider.dart';
import 'providers/routine_view_providers.dart';
import 'routine_showcase.dart';
import 'routine_tabs_showcase.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import '../../focus/presentation/time_stats_providers.dart';
import '../../focus/presentation/focus_widgets.dart';
import '../../focus/presentation/time_tab.dart';
import 'widgets/routine_body.dart';
import 'widgets/routine_helpers.dart';
import 'widgets/routine_time_chips.dart';

export 'models/routine_slot_pick_result.dart';
export 'sheets/routine_slot_picker_dialog.dart';
export 'widgets/routine_helpers.dart';

/// The routine page (My Day merged into it in flow step 3b): the day's
/// prayers and routine times on one timeline. Built-in times hold the
/// user's amal, dhikr, reading, reflection and duas (ticked and counted
/// here); the user's own times are marked done / partial / skipped.
class RoutinesScreen extends ConsumerStatefulWidget {
  const RoutinesScreen({super.key});

  @override
  ConsumerState<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends ConsumerState<RoutinesScreen> {
  bool _showcaseStarted = false;

  @override
  void initState() {
    super.initState();
    // The page may open on the Goals or Time tab (kept from before).
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartTabTour());
  }

  /// Which kinds of items the first routine time with items has (the tour
  /// only shows steps for those).
  ({bool amal, bool dhikr, bool reading, bool dua}) _kinds(
    Map<RoutineTimeKey, RoutineSlotSummary>? summaryMap,
  ) {
    var amal = false, dhikr = false, reading = false, dua = false;
    if (summaryMap == null) {
      return (amal: amal, dhikr: dhikr, reading: reading, dua: dua);
    }
    final first = _tourSummary(summaryMap);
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

    final items = first == null
        ? const <RoutineItemProgress>[]
        : (_showsOneTime()
              ? routineFocusedItems(first.items).shown
              : first.items);
    for (final progress in items) {
      final item = progress.item;
      final sec = item.section.toLowerCase().trim();
      final itemIsDua = isDua(item);
      if ((sec == 'daily_amal' || sec == 'amal' || sec == 'dailyamal') &&
          !itemIsDua) {
        amal = true;
      } else if (sec == 'dhikr') {
        dhikr = true;
      } else if (sec == 'reading') {
        reading = true;
      } else if (itemIsDua) {
        dua = true;
      }
    }
    return (amal: amal, dhikr: dhikr, reading: reading, dua: dua);
  }

  /// The tour shows the time on screen: the picked one, or on the whole
  /// day the first time with items.
  bool _showsOneTime() =>
      ref.read(routineSelectedChipProvider) != routineWholeDayChipId;

  RoutineSlotSummary? _tourSummary(
    Map<RoutineTimeKey, RoutineSlotSummary> summaryMap,
  ) {
    final day = ref.read(plannerShownDayProvider);
    final view = ref.read(routineDayViewProvider(day)).value;
    if (_showsOneTime() && view != null && view.plan.blocks.isNotEmpty) {
      final isToday = day == ref.read(todayDateProvider);
      final now = isToday
          ? plannerMinuteNow(ref.read(minuteTickerProvider), view.timezone)
          : null;
      final block = routineShownBlock(
        view.plan,
        ref.read(routineSelectedChipProvider),
        now,
      );
      final time = block == null ? null : view.timeOf(block);
      return time == null ? null : summaryMap[time.key];
    }
    return summaryMap.values
        .where((summary) => summary.items.isNotEmpty)
        .firstOrNull;
  }

  /// The Goals and Time tabs' own tours (2.3.1): on the first visit to the
  /// tab, or when the App guide asks for one. The Time tab waits for its
  /// numbers (its targets show then).
  void _tryStartTabTour() {
    if (!mounted) return;
    switch (ref.read(routinePageTabProvider)) {
      case RoutinePageTab.today:
        return;
      case RoutinePageTab.goals:
        startShowcaseTour(context, ref, RoutineGoalsShowcase.config(context));
      case RoutinePageTab.time:
        if (!ref.read(timeStatsProvider).hasValue) return;
        startShowcaseTour(
          context,
          ref,
          RoutineTimeShowcase.config(
            context,
            hasScore: ref.read(timeViewProvider).period == TimePeriod.day,
          ),
        );
    }
  }

  void _tryStartShowcase() {
    if (_showcaseStarted || !mounted) return;
    // The tour's targets are on the Today tab only.
    if (ref.read(routinePageTabProvider) != RoutinePageTab.today) return;
    final kinds = _kinds(ref.read(routineProgressProvider).value);
    _showcaseStarted = true;

    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = RoutineShowcase.config(
      context,
      hasAmal: kinds.amal,
      hasDhikr: kinds.dhikr,
      hasReading: kinds.reading,
      hasDua: kinds.dua,
    );

    if (pendingReplay == ShowcaseTourId.routine) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(routineProgressProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _tryStartShowcase(),
        );
      }
    });

    ref.listen(routinePageTabProvider, (_, _) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartTabTour());
    });
    ref.listen(timeStatsProvider, (_, next) {
      if (next.hasValue) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartTabTour());
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.routineGoals ||
          next == ShowcaseTourId.routineTime) {
        ref
            .read(routinePageTabProvider.notifier)
            .show(
              next == ShowcaseTourId.routineGoals
                  ? RoutinePageTab.goals
                  : RoutinePageTab.time,
            );
        WidgetsBinding.instance.addPostFrameCallback((_) => _tryStartTabTour());
      }
      if (next == ShowcaseTourId.routine) {
        _showcaseStarted = false;
        ref.read(routinePageTabProvider.notifier).show(RoutinePageTab.today);
        ref.read(routineCategoryFilterProvider.notifier).show(null);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tryStartShowcase();
        });
      }
    });

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final day = ref.watch(plannerShownDayProvider);
    final today = ref.watch(todayDateProvider);
    final isToday = day == today;
    final routineProgress = ref.watch(routineProgressProvider);
    final viewAsync = ref.watch(routineDayViewProvider(day));
    // The tour's steps follow the time on screen.
    ref.watch(routineSelectedChipProvider);
    final kinds = _kinds(routineProgress.value);
    final tab = ref.watch(routinePageTabProvider);

    Widget showcase(GlobalKey key, Widget child) => RoutineShowcase.buildTarget(
      context,
      key: key,
      hasAmal: kinds.amal,
      hasDhikr: kinds.dhikr,
      hasReading: kinds.reading,
      hasDua: kinds.dua,
      child: child,
    );

    final summaryRow = Row(
      children: [
        Expanded(
          child: showcase(
            RoutineShowcase.summaryKey,
            _RoutineSummary(
              isToday: isToday,
              summaryMap: routineProgress.value,
              todayKeys: switch (viewAsync.value) {
                final RoutineDayView view => {
                  for (final block in view.plan.blocks)
                    if (!block.carriedOver) ?view.timeOf(block)?.key,
                },
                null => null,
              },
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        showcase(
          RoutineShowcase.newTimeKey,
          PremiumPillButton(
            label: l10n.routineNewTime,
            leadingIcon: Icons.add_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () => showNewRoutineTimeSheet(context, day: day),
          ),
        ),
      ],
    );

    final nudgeBanner = showcase(
      RoutineShowcase.nudgeKey,
      const RoutineNudgeBanner(),
    );

    return PremiumPageScaffold(
      // The Goals and Time tours reach rows below the screen; the Today
      // timeline keeps building lazily.
      cacheExtent: tab == RoutinePageTab.today ? null : 4000,
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
        ref.invalidate(routineProgressProvider);
        ref.invalidate(routineItemsByTimeProvider);
        ref.invalidate(routineDayViewProvider(day));
      },
      children: [
        PremiumScreenHeader(
          title: l10n.routines,
          subtitle: l10n.routinesSubtitle,
          icon: Icons.view_timeline_outlined,
          accent: tokens.primaryAccent,
        ),
        const SizedBox(height: AppSpacing.lg),
        const RoutineMissedCard(),
        // Planner phase 2: the day's timeline, or goals and tasks.
        showcaseStepTarget(
          config: RoutineGoalsShowcase.config(context),
          key: RoutineGoalsShowcase.tabsKey,
          child: PremiumSegmentedControl<RoutinePageTab>(
            value: tab,
            accent: tokens.primaryAccent,
            options: [
              PremiumSegmentedOption(
                value: RoutinePageTab.today,
                label: l10n.goalsTabToday,
                icon: Icons.view_timeline_outlined,
              ),
              PremiumSegmentedOption(
                value: RoutinePageTab.goals,
                label: l10n.goalsTabGoals,
                icon: Icons.flag_outlined,
              ),
              PremiumSegmentedOption(
                value: RoutinePageTab.time,
                label: l10n.timeTab,
                icon: Icons.insights_rounded,
              ),
            ],
            onChanged: ref.read(routinePageTabProvider.notifier).show,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        showcaseStepTarget(
          config: RoutineGoalsShowcase.config(context),
          key: RoutineGoalsShowcase.focusKey,
          child: const FocusBar(),
        ),
        if (tab == RoutinePageTab.goals) const GoalsTab(),
        if (tab == RoutinePageTab.time) const TimeTab(),
        if (tab == RoutinePageTab.today) ...[
          PlannerDaySwitcher(day: day, today: today),
          const SizedBox(height: AppSpacing.md),
          // The time chips come first (inside the day's content), then the
          // day's total; the nudge switch closes the page.
          viewAsync.when(
            skipLoadingOnReload: true,
            data: (view) {
              if (!_showcaseStarted && routineProgress.hasValue) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _tryStartShowcase(),
                );
              }
              return _DayContent(
                view: view,
                isToday: isToday,
                summaryMap: routineProgress.value ?? const {},
                summaryRow: summaryRow,
                nudgeBanner: nudgeBanner,
              );
            },
            loading: () => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summaryRow,
                const SizedBox(height: AppSpacing.lg),
                PremiumLoadingCard(accentColor: tokens.primaryAccent),
              ],
            ),
            error: (_, _) =>
                PremiumErrorCard(message: l10n.commonSomethingWentWrong),
          ),
        ],
      ],
    );
  }
}

/// "9/15 done" and a bar for today; on another day, that it is view-only.
class _RoutineSummary extends StatelessWidget {
  const _RoutineSummary({
    required this.isToday,
    required this.summaryMap,
    required this.todayKeys,
  });

  final bool isToday;
  final Map<RoutineTimeKey, RoutineSlotSummary>? summaryMap;

  /// The times on today's timeline (null while it loads).
  final Set<RoutineTimeKey>? todayKeys;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final map = summaryMap;
    if (!isToday || map == null) {
      return Text(
        isToday ? '' : l10n.routineOtherDayNote,
        style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      );
    }

    final keys = todayKeys;
    if (keys == null) return const SizedBox.shrink();
    // Only times on today's timeline; an item in several of them counts
    // once (audit A5).
    final totals = overallRoutineTotals(
      map.entries
          .where((entry) => keys.contains(entry.key))
          .map((entry) => entry.value),
    );
    if (totals.total == 0) return const SizedBox.shrink();
    String digits(int value) =>
        AppTimeFormatter.localizeDigits(value.toString(), l10n.localeName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.routineCompletedCount(
            digits(totals.completed),
            digits(totals.total),
          ),
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        PremiumProgressBar(
          progress: totals.completed / totals.total,
          color: tokens.primaryAccent,
          height: 6,
        ),
      ],
    );
  }
}

class _DayContent extends ConsumerWidget {
  const _DayContent({
    required this.view,
    required this.isToday,
    required this.summaryMap,
    required this.summaryRow,
    required this.nudgeBanner,
  });

  final RoutineDayView view;
  final bool isToday;
  final Map<RoutineTimeKey, RoutineSlotSummary> summaryMap;

  /// The day's total and the "new time" button, under the time chips.
  final Widget summaryRow;

  /// The routine nudge switch, at the end of the page.
  final Widget nudgeBanner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final plan = view.plan;
    final nowMinute = isToday
        ? plannerMinuteNow(ref.watch(minuteTickerProvider), view.timezone)
        : null;
    final running = nowMinute == null ? null : plan.blockAt(nowMinute);
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    // A time carried over past midnight ("(গত রাত)") belongs to the day
    // before until Fajr: its items show and write that day (routine review
    // #7, 2026-11-18).
    final hasCarried = plan.blocks.any((block) => block.carriedOver);
    final previousDay = DateTime(
      plan.day.year,
      plan.day.month,
      plan.day.day - 1,
    );
    final previousSummaryMap = isToday && hasCarried
        ? ref.watch(routineProgressForDayProvider(previousDay)).value ??
              const <RoutineTimeKey, RoutineSlotSummary>{}
        : const <RoutineTimeKey, RoutineSlotSummary>{};
    final runningSummary = running == null
        ? null
        : (running.carriedOver ? previousSummaryMap : summaryMap)[view
              .timeOf(running)
              ?.key];

    // One time at a time (2026-11-14): the picked chip's time, else the
    // running or next one. Home's "routine now" card picks its time, the
    // same block the timeline scrolls to (routine review #5).
    final chipController = ref.read(routineSelectedChipProvider.notifier);
    final clockBlock = routineAutoBlock(plan, nowMinute);
    final clockChipId = clockBlock == null ? null : routineChipId(clockBlock);
    void select(String chipId) =>
        chipController.select(chipId, clockChipId: clockChipId);
    final focusId = isToday ? ref.watch(routineFocusRequestProvider) : null;
    if (focusId != null) {
      final focusBlock = routineFocusBlock(plan, focusId, nowMinute);
      final focusController = ref.read(routineFocusRequestProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (focusBlock != null) {
          select(routineChipId(focusBlock));
        } else {
          focusController.clear();
        }
      });
    }
    final chosen = ref.watch(routineSelectedChipProvider);
    // A pick lasts until the clock moves on to another time (#6).
    if (chosen != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) chipController.followClock(clockChipId);
      });
    }
    final shownBlock = routineShownBlock(plan, chosen, nowMinute);
    final wholeDay = shownBlock == null;
    final shownChipId = shownBlock == null
        ? routineWholeDayChipId
        : routineChipId(shownBlock);
    void step(int by) {
      if (shownBlock == null) return;
      final at = plan.blocks.indexOf(shownBlock);
      final next = at + by;
      if (next < 0 || next >= plan.blocks.length) return;
      select(routineChipId(plan.blocks[next]));
    }

    final dayTasks = DayTasksCard(
      day: plan.day,
      isToday: isToday,
      timelineKeys: {
        for (final block in plan.blocks)
          if (!block.carriedOver) ?view.timeOf(block)?.key,
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (view.estimated) ...[
          PremiumInfoStrip(
            icon: Icons.location_off_outlined,
            accent: tokens.warningColor,
            child: Text(
              l10n.plannerNoLocation,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (plan.blocks.isNotEmpty) ...[
          RoutineTimeChips(
            view: view,
            summaryMap: summaryMap,
            previousSummaryMap: previousSummaryMap,
            selectedChipId: shownChipId,
            runningChipId: running == null ? null : routineChipId(running),
            isToday: isToday,
            onSelected: select,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        summaryRow,
        const SizedBox(height: AppSpacing.lg),
        if (wholeDay && running != null && nowMinute != null) ...[
          PlannerNowCard(
            block: running,
            look: plannerCategoryLook(
              l10n,
              tokens,
              custom,
              running.rule.category,
            ),
            nowMinute: nowMinute,
            next: plan.nextAfter(nowMinute),
            tasksDone: runningSummary?.completedCount ?? 0,
            tasksTotal: runningSummary?.totalCount ?? 0,
            onTap: (view.timeOf(running)?.isCustom ?? false)
                ? () => showBlockEditorSheet(
                    context,
                    day: plan.day,
                    initial: running.rule,
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (view.timesByRuleId.isEmpty) ...[
          PremiumEmptyState(
            icon: Icons.view_timeline_outlined,
            title: l10n.noRoutinesYet,
            body: l10n.noRoutinesDescription,
            accentColor: tokens.primaryAccent,
            action: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PremiumPillButton(
                  label: l10n.routineNewTime,
                  leadingIcon: Icons.add_rounded,
                  accentColor: tokens.primaryAccent,
                  onPressed: () =>
                      showNewRoutineTimeSheet(context, day: plan.day),
                ),
                PremiumPillButton(
                  label: l10n.plannerUseTemplate,
                  leadingIcon: Icons.dashboard_customize_rounded,
                  accentColor: tokens.primaryAccent,
                  onPressed: () =>
                      showPlanTemplateSheet(context, day: plan.day),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (wholeDay) dayTasks,
        // On one time a sideways swipe moves to the time before or after.
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: wholeDay
              ? null
              : (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity.abs() < 300) return;
                  // Right-to-left goes forward (on an RTL layout too, the
                  // finger follows the time order on screen).
                  final forward = velocity < 0;
                  final rtl = Directionality.of(context) == TextDirection.rtl;
                  step(forward != rtl ? 1 : -1);
                },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(shownChipId),
              child: RoutineTimeline(
                view: view,
                summaryMap: summaryMap,
                previousSummaryMap: previousSummaryMap,
                isToday: isToday,
                shownBlock: shownBlock,
              ),
            ),
          ),
        ),
        // Tasks without a time stay on every time's page, after it.
        if (!wholeDay) ...[const SizedBox(height: AppSpacing.md), dayTasks],
        const SizedBox(height: AppSpacing.lg),
        if (hasDeviceReminders) nudgeBanner,
        const RoutineSupportPanel(),
        const SleepTimeCard(),
      ],
    );
  }
}
