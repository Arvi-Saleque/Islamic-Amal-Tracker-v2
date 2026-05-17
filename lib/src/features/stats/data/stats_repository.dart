import '../../../core/utils/app_date_utils.dart';
import 'calendar_stats_repository.dart';
import 'stats_models.dart';

class StatsRepository {
  const StatsRepository({
    required CalendarStatsRepository calendarStatsRepository,
  }) : _calendarStatsRepository = calendarStatsRepository;

  final CalendarStatsRepository _calendarStatsRepository;

  Future<PeriodStatsReport> loadPeriodStats({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final start = AppDateUtils.dateOnly(startDate);
    final end = AppDateUtils.dateOnly(endDate);
    final days = await _calendarStatsRepository.loadCalendarRange(start, end);
    final totalDays = days.length;
    final activeDays = days.where((day) => day.hasAnyActivity).length;
    final completedCount = days.fold<int>(
      0,
      (sum, day) => sum + day.completedCount,
    );
    final targetCount = days.fold<int>(0, (sum, day) => sum + day.targetCount);
    final partialCount = days.fold<int>(
      0,
      (sum, day) => sum + day.partialCount,
    );
    final missedCount = days.fold<int>(0, (sum, day) => sum + day.missedCount);

    return PeriodStatsReport(
      startDate: start,
      endDate: end,
      days: days,
      overallProgress: _averageProgress(days),
      activeDays: activeDays,
      totalDays: totalDays,
      completedCount: completedCount,
      targetCount: targetCount,
      partialCount: partialCount,
      missedCount: missedCount,
      currentStreak: _currentStreak(days),
      bestStreak: _bestStreak(days),
      sectionProgress: _sectionProgress(days),
    );
  }
}

double _averageProgress(List<CalendarDaySummary> days) {
  final activeDays = days.where((day) => day.hasAnyActivity).toList();
  if (activeDays.isEmpty) return 0;
  final total = activeDays.fold<double>(
    0,
    (sum, day) => sum + day.overallProgress,
  );
  return total / activeDays.length;
}

int _currentStreak(List<CalendarDaySummary> days) {
  var streak = 0;
  for (final day in days.reversed) {
    if (!day.hasAnyActivity) break;
    streak++;
  }
  return streak;
}

int _bestStreak(List<CalendarDaySummary> days) {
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

Map<String, double> _sectionProgress(List<CalendarDaySummary> days) {
  final prayerCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerCompletedCount,
  );
  final prayerTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerTargetCount,
  );
  final amalCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.amalCompletedCount,
  );
  final amalTarget = days.fold<int>(0, (sum, day) => sum + day.amalTargetCount);
  final dhikrCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrCompletedTotal,
  );
  final dhikrTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrTargetTotal,
  );
  final readingCompleted = days.fold<double>(
    0,
    (sum, day) => sum + day.readingCompletedTotal,
  );
  final readingTarget = days.fold<double>(
    0,
    (sum, day) => sum + day.readingTargetTotal,
  );
  final reflectionPositive = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionPositiveCount,
  );
  final reflectionTotal = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionTotalCount,
  );

  return {
    'prayer': _ratio(prayerCompleted, prayerTarget),
    'daily_amal': _ratio(amalCompleted, amalTarget),
    'dhikr': _ratio(dhikrCompleted, dhikrTarget),
    'reading': _ratio(readingCompleted, readingTarget),
    'reflection': _ratio(reflectionPositive, reflectionTotal),
  };
}

double _ratio(num completed, num target) {
  if (target <= 0) return 0;
  return (completed / target).clamp(0.0, 1.0).toDouble();
}
