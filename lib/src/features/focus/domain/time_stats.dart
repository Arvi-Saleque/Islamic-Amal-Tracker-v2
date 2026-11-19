import 'dart:math' as math;

import '../../../core/database/app_database.dart';

/// Time stats (phase 3b): focused time by category and day, planned time
/// (own "my day" blocks + task estimates), the user's daily targets, the
/// focus streak and the best hour. All pure.

/// The category key used for time without a category.
const timeNoCategory = '';

/// How long one day ran, per category key ('' = none).
class TimeDay {
  const TimeDay({required this.day, required this.secondsByCategory});

  final DateTime day;
  final Map<String, int> secondsByCategory;

  int get totalSeconds =>
      secondsByCategory.values.fold<int>(0, (sum, s) => sum + s);
}

/// One category's line: actual, planned and target over the period.
class CategoryTime {
  const CategoryTime({
    required this.category,
    required this.actualSeconds,
    required this.plannedMinutes,
    required this.targetMinutes,
  });

  final String category;
  final int actualSeconds;

  /// Own blocks + task estimates (0 when nothing was planned).
  final int plannedMinutes;

  /// Daily target × days, or null when the user set none.
  final int? targetMinutes;

  /// What the actual time is measured against: the target when there is
  /// one, otherwise the plan; null when neither.
  int? get goalMinutes =>
      targetMinutes ?? (plannedMinutes > 0 ? plannedMinutes : null);

  double? get ratio {
    final goal = goalMinutes;
    if (goal == null || goal == 0) return null;
    return actualSeconds / 60 / goal;
  }
}

class TimeStats {
  const TimeStats({
    required this.days,
    required this.categories,
    required this.streak,
    required this.bestHour,
  });

  final List<TimeDay> days;

  /// Categories with any actual, planned or target time, most time first.
  final List<CategoryTime> categories;

  /// Days in a row (up to today) with any focus; today without focus yet
  /// does not break it.
  final int streak;

  /// The start hour (0..23) with the most timer focus, or null.
  final int? bestHour;

  int get totalSeconds => days.fold<int>(0, (sum, d) => sum + d.totalSeconds);

  int get plannedMinutes =>
      categories.fold<int>(0, (sum, c) => sum + c.plannedMinutes);
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Focused seconds per day and category (all [sessions]).
Map<DateTime, Map<String, int>> focusByDay(Iterable<FocusSession> sessions) {
  final map = <DateTime, Map<String, int>>{};
  for (final s in sessions) {
    if (s.deletedAt != null) continue;
    final byCategory = map[_dateOnly(s.day)] ??= {};
    final key = s.category ?? timeNoCategory;
    byCategory[key] = (byCategory[key] ?? 0) + s.focusSeconds;
  }
  return map;
}

/// Days in a row with any focus, counting back from [today] (or from
/// yesterday when today has none yet).
int focusStreak(Map<DateTime, Map<String, int>> byDay, DateTime today) {
  bool hasFocus(DateTime d) =>
      (byDay[_dateOnly(d)]?.values.fold<int>(0, (a, b) => a + b) ?? 0) > 0;
  var day = _dateOnly(today);
  if (!hasFocus(day)) day = DateTime(day.year, day.month, day.day - 1);
  var streak = 0;
  while (hasFocus(day) && streak < 3660) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

/// The local start hour with the most timer focus among [sessions].
int? bestFocusHour(Iterable<FocusSession> sessions) {
  final byHour = List<int>.filled(24, 0);
  for (final s in sessions) {
    final start = s.startedAt;
    if (s.deletedAt != null || start == null) continue;
    byHour[start.toLocal().hour] += s.focusSeconds;
  }
  var best = -1;
  var bestSeconds = 0;
  for (var h = 0; h < 24; h++) {
    if (byHour[h] > bestSeconds) {
      bestSeconds = byHour[h];
      best = h;
    }
  }
  return best < 0 ? null : best;
}

/// Planned minutes of one day per category: [blocks] are the day's own
/// blocks as (category, minutes); tasks on that day add their estimate
/// under their goal's category, else their own.
Map<String, int> plannedForDay({
  required DateTime day,
  required Iterable<(String, int)> blocks,
  required Iterable<PlanTask> tasks,
  required Map<String, Goal> goalsById,
}) {
  final map = <String, int>{};
  void add(String? category, int minutes) {
    if (minutes <= 0) return;
    final key = category ?? timeNoCategory;
    map[key] = (map[key] ?? 0) + minutes;
  }

  for (final (category, minutes) in blocks) {
    add(category, minutes);
  }
  final d = _dateOnly(day);
  for (final t in tasks) {
    if (t.deletedAt != null || t.day == null || t.estimateMinutes == null) {
      continue;
    }
    if (_dateOnly(t.day!) != d) continue;
    final goal = t.goalId == null ? null : goalsById[t.goalId];
    add(goal?.category ?? t.category, t.estimateMinutes!);
  }
  return map;
}

/// Builds the stats of [days] (in order). [plannedByDay] may leave days out
/// (no plan known); [targets] are daily minutes per category.
TimeStats timeStats({
  required List<DateTime> days,
  required Iterable<FocusSession> sessions,
  required Map<DateTime, Map<String, int>> plannedByDay,
  required Map<String, int> targets,
  required DateTime today,
}) {
  final all = sessions.where((s) => s.deletedAt == null).toList();
  final byDay = focusByDay(all);
  final daySet = {for (final d in days) _dateOnly(d)};
  final timeDays = [
    for (final d in days)
      TimeDay(day: _dateOnly(d), secondsByCategory: byDay[_dateOnly(d)] ?? {}),
  ];

  final actual = <String, int>{};
  for (final d in timeDays) {
    d.secondsByCategory.forEach((k, v) => actual[k] = (actual[k] ?? 0) + v);
  }
  final planned = <String, int>{};
  for (final d in daySet) {
    plannedByDay[d]?.forEach((k, v) => planned[k] = (planned[k] ?? 0) + v);
  }
  final keys = {
    ...actual.keys,
    ...planned.keys,
    ...targets.entries.where((e) => e.value > 0).map((e) => e.key),
  };
  final categories =
      [
        for (final key in keys)
          CategoryTime(
            category: key,
            actualSeconds: actual[key] ?? 0,
            plannedMinutes: planned[key] ?? 0,
            targetMinutes: (targets[key] ?? 0) > 0
                ? targets[key]! * days.length
                : null,
          ),
      ]..sort((a, b) {
        final byActual = b.actualSeconds.compareTo(a.actualSeconds);
        if (byActual != 0) return byActual;
        return (b.goalMinutes ?? 0).compareTo(a.goalMinutes ?? 0);
      });

  return TimeStats(
    days: timeDays,
    categories: categories,
    streak: focusStreak(byDay, today),
    bestHour: bestFocusHour(
      all.where((s) => daySet.contains(_dateOnly(s.day))),
    ),
  );
}

/// The "routine and time" score of a day (0..1), apart from the amal %:
/// the average of the parts that apply. Blocks: done 1, partial 0.5 of the
/// day's own blocks. Time: focused time over the plan (or the targets),
/// at most 1. Null when neither applies.
double? routineTimeScore({
  required int blocks,
  required int blocksDone,
  required int blocksPartial,
  required int goalMinutes,
  required int actualSeconds,
}) {
  final parts = <double>[
    if (blocks > 0) (blocksDone + blocksPartial * 0.5) / blocks,
    if (goalMinutes > 0) math.min(1.0, actualSeconds / 60 / goalMinutes),
  ];
  if (parts.isEmpty) return null;
  return parts.reduce((a, b) => a + b) / parts.length;
}
