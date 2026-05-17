part of '../stats_screen.dart';

final statsPeriodProvider = FutureProvider.autoDispose
    .family<PeriodStatsReport, StatsPeriodRequest>((ref, request) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return switch (request.mode) {
        StatsViewMode.today =>
          ref.watch(periodStatsRepositoryProvider).loadDaily(request.anchor),
        StatsViewMode.week =>
          ref.watch(periodStatsRepositoryProvider).loadWeekly(request.anchor),
        StatsViewMode.month =>
          ref.watch(periodStatsRepositoryProvider).loadMonthly(request.anchor),
        StatsViewMode.calendar => _loadCalendarPeriod(ref, request.anchor),
      };
    });

final statsCalendarMonthProvider = FutureProvider.autoDispose
    .family<List<CalendarDaySummary>, DateTime>((ref, month) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref
          .watch(calendarStatsRepositoryProvider)
          .loadCalendarMonth(month);
    });

final statsDayDetailProvider = FutureProvider.autoDispose
    .family<DayDetailReport, DateTime>((ref, day) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref.watch(dayDetailRepositoryProvider).loadDay(day);
    });

class StatsPeriodRequest {
  StatsPeriodRequest({required this.mode, required DateTime anchor})
    : anchor = AppDateUtils.dateOnly(anchor);

  final StatsViewMode mode;
  final DateTime anchor;

  @override
  bool operator ==(Object other) {
    return other is StatsPeriodRequest &&
        other.mode == mode &&
        other.anchor == anchor;
  }

  @override
  int get hashCode => Object.hash(mode, anchor);
}

Future<PeriodStatsReport> _loadCalendarPeriod(Ref ref, DateTime anchor) async {
  final visibleMonth = DateTime(anchor.year, anchor.month);
  final days = await ref
      .watch(calendarStatsRepositoryProvider)
      .loadCalendarMonth(visibleMonth);
  final monthDays = days.where((day) {
    return day.date.year == visibleMonth.year &&
        day.date.month == visibleMonth.month;
  }).toList();
  return _periodReportFromDays(
    startDate: visibleMonth,
    endDate: DateTime(visibleMonth.year, visibleMonth.month + 1, 0),
    days: monthDays,
  );
}

PeriodStatsReport _periodReportFromDays({
  required DateTime startDate,
  required DateTime endDate,
  required List<CalendarDaySummary> days,
}) {
  final sortedDays = [...days]
    ..sort((first, second) => first.date.compareTo(second.date));
  final activeDays = sortedDays.where((day) => day.hasAnyActivity).length;
  final completedCount = sortedDays.fold<int>(
    0,
    (sum, day) => sum + day.completedCount,
  );
  final targetCount = sortedDays.fold<int>(
    0,
    (sum, day) => sum + day.targetCount,
  );
  final partialCount = sortedDays.fold<int>(
    0,
    (sum, day) => sum + day.partialCount,
  );
  final missedCount = sortedDays.fold<int>(
    0,
    (sum, day) => sum + day.missedCount,
  );

  return PeriodStatsReport(
    startDate: AppDateUtils.dateOnly(startDate),
    endDate: AppDateUtils.dateOnly(endDate),
    days: sortedDays,
    overallProgress: _averageCalendarProgress(sortedDays),
    activeDays: activeDays,
    totalDays: DateTime(endDate.year, endDate.month + 1, 0).day,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: partialCount,
    missedCount: missedCount,
    currentStreak: _calendarCurrentStreak(sortedDays),
    bestStreak: _calendarBestStreak(sortedDays),
    sectionProgress: const {},
  );
}

double _averageCalendarProgress(List<CalendarDaySummary> days) {
  final activeDays = days.where((day) => day.hasAnyActivity).toList();
  if (activeDays.isEmpty) return 0;
  return activeDays.fold<double>(0, (sum, day) => sum + day.overallProgress) /
      activeDays.length;
}

int _calendarCurrentStreak(List<CalendarDaySummary> days) {
  var streak = 0;
  for (final day in days.reversed) {
    if (!day.hasAnyActivity) break;
    streak++;
  }
  return streak;
}

int _calendarBestStreak(List<CalendarDaySummary> days) {
  var current = 0;
  var best = 0;
  for (final day in days) {
    if (day.hasAnyActivity) {
      current++;
      if (current > best) best = current;
    } else {
      current = 0;
    }
  }
  return best;
}
