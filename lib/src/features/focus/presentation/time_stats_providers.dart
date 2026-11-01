import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../day_planner/domain/day_plan.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../goals/domain/weekly_review_rules.dart';
import '../../goals/presentation/providers/goals_providers.dart';
import '../../goals/presentation/providers/weekly_review_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/time_stats.dart';
import 'focus_timer_controller.dart';

/// The synced app setting of daily time targets: category key → minutes.
const focusTargetsSettingKey = 'focus_targets';

Map<String, int> decodeFocusTargets(String? raw) {
  if (raw == null || raw.isEmpty) return const {};
  try {
    final json = jsonDecode(raw);
    if (json is! Map) return const {};
    return {
      for (final entry in json.entries)
        if (entry.key is String && entry.value is int && entry.value > 0)
          entry.key as String: (entry.value as int).clamp(1, 1440),
    };
  } catch (_) {
    return const {};
  }
}

String encodeFocusTargets(Map<String, int> targets) => jsonEncode({
  for (final entry in targets.entries)
    if (entry.value > 0) entry.key: entry.value,
});

final focusTargetsProvider = StreamProvider<Map<String, int>>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(focusTargetsSettingKey)
      .map(decodeFocusTargets);
});

Future<void> saveFocusTargets(WidgetRef ref, Map<String, int> targets) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(focusTargetsSettingKey, encodeFocusTargets(targets));

enum TimePeriod { day, week, month }

/// The period shown on the Time tab and the day inside it.
class TimeView {
  const TimeView({required this.period, required this.anchor});

  final TimePeriod period;
  final DateTime anchor;
}

final timeViewProvider = NotifierProvider<TimeViewController, TimeView>(
  TimeViewController.new,
);

class TimeViewController extends Notifier<TimeView> {
  @override
  TimeView build() =>
      TimeView(period: TimePeriod.day, anchor: ref.read(todayDateProvider));

  void setPeriod(TimePeriod period) =>
      state = TimeView(period: period, anchor: state.anchor);

  /// One period back (-1) or forward (+1), never past today.
  void move(int step) {
    final a = state.anchor;
    final next = switch (state.period) {
      TimePeriod.day => DateTime(a.year, a.month, a.day + step),
      TimePeriod.week => DateTime(a.year, a.month, a.day + 7 * step),
      TimePeriod.month => DateTime(a.year, a.month + step, 1),
    };
    final today = ref.read(todayDateProvider);
    state = TimeView(
      period: state.period,
      anchor: next.isAfter(today) ? today : next,
    );
  }
}

/// The days of the shown period (up to today).
final timeDaysProvider = Provider<List<DateTime>>((ref) {
  final view = ref.watch(timeViewProvider);
  final today = ref.watch(todayDateProvider);
  final a = view.anchor;
  final List<DateTime> days;
  switch (view.period) {
    case TimePeriod.day:
      days = [DateTime(a.year, a.month, a.day)];
    case TimePeriod.week:
      final settings = ref.watch(weeklyReviewSettingsNowProvider);
      days = reviewWeekContaining(a, settings.day).days;
    case TimePeriod.month:
      final last = DateTime(a.year, a.month + 1, 0).day;
      days = [for (var d = 1; d <= last; d++) DateTime(a.year, a.month, d)];
  }
  return days.where((d) => !d.isAfter(today)).toList();
});

/// The own "my day" blocks of [day] as (category, minutes) and their
/// statuses; prayer-anchored built-in routine times are left out.
final ownBlocksOfDayProvider =
    FutureProvider.family<
      ({List<(String, int)> blocks, int done, int partial}),
      DateTime
    >((ref, day) async {
      final view = await ref.watch(routineDayViewProvider(day).future);
      final statuses =
          ref.watch(plannerStatusesProvider(day)).value ??
          const <String, BlockDayState>{};
      final blocks = <(String, int)>[];
      var done = 0, partial = 0;
      for (final block in view.plan.blocks) {
        if (block.carriedOver) continue;
        final time = view.timeOf(block);
        if (time == null || !time.isCustom) continue;
        blocks.add((time.category, block.span.durationMinutes));
        final id = time.blockId;
        if (id == null) continue;
        final status = statuses[DayPlannerRepository.statusKey(id, day)];
        if (status == BlockDayState.done) done++;
        if (status == BlockDayState.partial) partial++;
      }
      return (blocks: blocks, done: done, partial: partial);
    });

/// Planned minutes per category of [day].
final plannedOfDayProvider = FutureProvider.family<Map<String, int>, DateTime>(
  (ref, day) async {
    final own = await ref.watch(ownBlocksOfDayProvider(day).future);
    final tasks = ref.watch(planTasksProvider).value ?? const <PlanTask>[];
    final goals = ref.watch(goalsByIdProvider);
    return plannedForDay(
      day: day,
      blocks: own.blocks,
      tasks: tasks,
      goalsById: goals,
    );
  },
);

/// The stats of the shown period. The plan is only worked out for a day
/// or a week (a month shows actual time only).
final timeStatsProvider = FutureProvider<TimeStats>((ref) async {
  final days = ref.watch(timeDaysProvider);
  final view = ref.watch(timeViewProvider);
  final sessions = await ref.watch(focusSessionsProvider.future);
  final targets = await ref.watch(focusTargetsProvider.future);
  final planned = <DateTime, Map<String, int>>{};
  if (view.period != TimePeriod.month) {
    for (final day in days) {
      planned[day] = await ref.watch(plannedOfDayProvider(day).future);
    }
  }
  return timeStats(
    days: days,
    sessions: sessions,
    plannedByDay: planned,
    targets: view.period == TimePeriod.month ? const {} : targets,
    today: ref.watch(todayDateProvider),
  );
});

/// Today's "routine and time" score (0..1) and its parts, or null.
final routineTimeScoreProvider =
    FutureProvider.family<
      ({double? score, int actualSeconds, int goalMinutes}),
      DateTime
    >((ref, day) async {
      final own = await ref.watch(ownBlocksOfDayProvider(day).future);
      final planned = await ref.watch(plannedOfDayProvider(day).future);
      final targets = await ref.watch(focusTargetsProvider.future);
      final sessions = await ref.watch(focusSessionsProvider.future);
      final actual = sessions
          .where((s) => s.day == DateTime(day.year, day.month, day.day))
          .fold<int>(0, (sum, s) => sum + s.focusSeconds);
      final keys = {...planned.keys, ...targets.keys};
      final goalMinutes = keys.fold<int>(
        0,
        (sum, k) => sum + ((targets[k] ?? 0) > 0 ? targets[k]! : planned[k] ?? 0),
      );
      return (
        score: routineTimeScore(
          blocks: own.blocks.length,
          blocksDone: own.done,
          blocksPartial: own.partial,
          goalMinutes: goalMinutes,
          actualSeconds: actual,
        ),
        actualSeconds: actual,
        goalMinutes: goalMinutes,
      );
    });
