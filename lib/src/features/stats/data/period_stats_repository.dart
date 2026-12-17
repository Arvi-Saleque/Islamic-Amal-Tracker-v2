import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/tracker_edit_date_policy.dart';
import 'calendar_stats_repository.dart';
import 'day_detail_repository.dart';
import 'prayer_stats_rules.dart';
import 'stats_models.dart';

class PeriodStatsRepository {
  PeriodStatsRepository({
    required CalendarStatsRepository calendarStatsRepository,
    required DayDetailRepository dayDetailRepository,
  }) : _calendarStatsRepository = calendarStatsRepository,
       _dayDetailRepository = dayDetailRepository;

  final CalendarStatsRepository _calendarStatsRepository;
  final DayDetailRepository _dayDetailRepository;
  final Map<String, List<double>> _frozenChunkProgress = {};

  Future<PeriodStatsReport> loadDaily(DateTime date) async {
    final day = AppDateUtils.dateOnly(date);
    final detail = await _dayDetailRepository.loadDay(day);
    return _withFullCurrentStreak(
      _buildPeriodReport(
        startDate: day,
        endDate: day,
        days: [_calendarDaySummaryFromReport(detail)],
      ),
    );
  }

  Future<PeriodStatsReport> loadWeekly(DateTime anchorDate) {
    final range = _weekRange(anchorDate);
    return _loadRange(range.start, range.end);
  }

  Future<PeriodStatsReport> loadMonthly(DateTime anchorDate) {
    final range = _monthRange(anchorDate);
    return _loadRange(range.start, range.end);
  }

  Future<PeriodStatsReport> loadCalendar(DateTime anchorDate) async {
    final range = _calendarGridRange(anchorDate);
    final days = await _calendarStatsRepository.loadRange(
      range.start,
      range.end,
    );
    return _buildPeriodReport(
      startDate: range.start,
      endDate: range.end,
      days: days,
    );
  }

  Stream<PeriodStatsReport> watchDaily(DateTime date) {
    final day = AppDateUtils.dateOnly(date);
    return _dayDetailRepository.watchDay(day).asyncMap((detail) {
      return _withFullCurrentStreak(
        _buildPeriodReport(
          startDate: day,
          endDate: day,
          days: [_calendarDaySummaryFromReport(detail)],
        ),
      );
    });
  }

  Stream<PeriodStatsReport> watchWeekly(DateTime anchorDate) {
    final range = _weekRange(anchorDate);
    return _watchRange(range.start, range.end);
  }

  Stream<PeriodStatsReport> watchMonthly(DateTime anchorDate) {
    final range = _monthRange(anchorDate);
    return _watchRange(range.start, range.end);
  }

  Stream<PeriodStatsReport> watchCalendar(DateTime anchorDate) {
    final range = _calendarGridRange(anchorDate);
    return _calendarStatsRepository.watchRange(range.start, range.end).map((
      days,
    ) {
      return _buildPeriodReport(
        startDate: range.start,
        endDate: range.end,
        days: days,
      );
    });
  }

  Stream<int> watchCurrentStreak(DateTime anchorDate) {
    final end = AppDateUtils.dateOnly(anchorDate);
    final start = end.subtract(const Duration(days: 60));
    return _watchRange(start, end).map((report) => report.currentStreak);
  }

  /// The current streak with the Stats screen's rule (overall progress of
  /// at least [streakDayThreshold] a day), looking back as far as it goes.
  Future<int> loadCurrentStreak(DateTime anchorDate) async {
    final end = AppDateUtils.dateOnly(anchorDate);
    final start = end.subtract(const Duration(days: 60));
    final report = await _loadRange(start, end);
    return report.currentStreak;
  }

  Future<PeriodStatsReport> _loadRange(DateTime start, DateTime end) async {
    final days = await _calendarStatsRepository.loadRange(start, end);
    final trackingStartDate = await _calendarStatsRepository
        .loadEarliestTrackedDate();

    return _withFullCurrentStreak(
      _buildPeriodReport(
        startDate: start,
        endDate: end,
        days: days,
        trackingStartDate: trackingStartDate,
      ),
    );
  }

  Stream<PeriodStatsReport> _watchRange(DateTime start, DateTime end) async* {
    await for (final days in _calendarStatsRepository.watchRange(start, end)) {
      final trackingStartDate = await _calendarStatsRepository
          .loadEarliestTrackedDate();

      yield await _withFullCurrentStreak(
        _buildPeriodReport(
          startDate: start,
          endDate: end,
          days: days,
          trackingStartDate: trackingStartDate,
        ),
      );
    }
  }

  /// The current streak may have started before the period (a month view on
  /// the 3rd showed "3 days" for a 40-day streak). When the streak counted in
  /// the period reaches its first day, earlier days are counted too, a month
  /// at a time, up to a year back.
  Future<PeriodStatsReport> _withFullCurrentStreak(
    PeriodStatsReport report,
  ) async {
    final now = DateTime.now();
    // The day view of today, before today is done: the streak is the one
    // that ran up to yesterday (it showed 0 while the month showed it).
    final onlyUnfinishedToday =
        report.currentStreak == 0 && periodIsOnlyUnfinishedToday(report, now);
    if (!onlyUnfinishedToday &&
        !currentStreakReachesPeriodStart(report, now: now)) {
      return report;
    }
    var streak = report.currentStreak;
    var chunkEnd = _calendarDay(report.startDate, -1);
    for (var month = 0; month < 12; month++) {
      final chunkStart = _calendarDay(chunkEnd, -29);
      final progresses = await _dayProgresses(chunkStart, chunkEnd);
      for (final progress in progresses.reversed) {
        if (progress < streakDayThreshold) {
          return report.copyWithCurrentStreak(streak);
        }
        streak++;
      }
      chunkEnd = _calendarDay(chunkStart, -1);
    }
    return report.copyWithCurrentStreak(streak);
  }

  /// Overall progress of each day from [start] to [end], oldest first. Days
  /// that can no longer be edited do not change, so they are loaded once.
  Future<List<double>> _dayProgresses(DateTime start, DateTime end) async {
    final firstEditable = TrackerEditDatePolicy.earliestEditableDate(
      DateTime.now(),
    );
    if (end.isBefore(firstEditable)) {
      final cached = _frozenChunkProgress['$start|$end'];
      if (cached != null) return cached;
    }
    final days = await _calendarStatsRepository.loadRange(start, end);
    days.sort((a, b) => a.date.compareTo(b.date));
    final progresses = [for (final day in days) day.overallProgress];
    if (end.isBefore(firstEditable)) {
      _frozenChunkProgress['$start|$end'] = progresses;
    }
    return progresses;
  }
}

({DateTime start, DateTime end}) _weekRange(DateTime anchorDate) {
  final end = AppDateUtils.dateOnly(anchorDate);
  final start = end.subtract(const Duration(days: 6));
  return (start: start, end: end);
}

({DateTime start, DateTime end}) _monthRange(DateTime anchorDate) {
  final day = AppDateUtils.dateOnly(anchorDate);
  final start = DateTime(day.year, day.month);
  final end = DateTime(day.year, day.month + 1, 0);
  return (start: start, end: end);
}

({DateTime start, DateTime end}) _calendarGridRange(DateTime visibleMonth) {
  final firstDay = DateTime(visibleMonth.year, visibleMonth.month);
  final lastDay = DateTime(visibleMonth.year, visibleMonth.month + 1, 0);
  final start = firstDay.subtract(Duration(days: firstDay.weekday - 1));
  final end = lastDay.add(
    Duration(days: DateTime.daysPerWeek - lastDay.weekday),
  );
  return (start: start, end: end);
}

DateTime _analyticsLimitDate(DateTime endDate) {
  final today = AppDateUtils.dateOnly(DateTime.now());
  return endDate.isBefore(today) ? endDate : today;
}

List<CalendarDaySummary> _analyticsDays(
  List<CalendarDaySummary> days,
  DateTime endDate,
) {
  final limit = _analyticsLimitDate(endDate);
  return days.where((day) => !day.date.isAfter(limit)).toList();
}

PeriodStatsReport _buildPeriodReport({
  required DateTime startDate,
  required DateTime endDate,
  required List<CalendarDaySummary> days,
  DateTime? trackingStartDate,
}) {
  final sortedDays = [...days]
    ..sort((first, second) {
      return first.date.compareTo(second.date);
    });

  final normalizedPeriodStart = AppDateUtils.dateOnly(startDate);
  final normalizedTrackingStart = trackingStartDate == null
      ? null
      : AppDateUtils.dateOnly(trackingStartDate);

  final analyticsStartDate =
      normalizedTrackingStart != null &&
          normalizedTrackingStart.isAfter(normalizedPeriodStart)
      ? normalizedTrackingStart
      : normalizedPeriodStart;

  final analysisDays = _analyticsDays(
    sortedDays,
    endDate,
  ).where((day) => !day.date.isBefore(analyticsStartDate)).toList();

  final hasMeaningfulStatsData = analysisDays.any(
    (day) => day.hasAnyRecord || day.hasAnyActivity,
  );

  final totalDays = analysisDays.length;
  final activeDays = hasMeaningfulStatsData
      ? analysisDays.where((day) => day.hasAnyActivity).length
      : 0;
  final completedCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.completedCount)
      : 0;
  final targetCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.targetCount)
      : 0;
  final partialCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.partialCount)
      : 0;
  final missedCount = hasMeaningfulStatsData
      ? analysisDays.fold<int>(0, (sum, day) => sum + day.missedCount)
      : 0;

  return PeriodStatsReport(
    startDate: AppDateUtils.dateOnly(startDate),
    endDate: AppDateUtils.dateOnly(endDate),
    days: sortedDays,
    overallProgress: hasMeaningfulStatsData
        ? _averageProgress(analysisDays, endDate)
        : 0.0,
    activeDays: activeDays,
    totalDays: totalDays,
    completedCount: completedCount,
    targetCount: targetCount,
    partialCount: partialCount,
    missedCount: missedCount,
    currentStreak: hasMeaningfulStatsData
        ? _currentStreak(analysisDays, endDate)
        : 0,
    bestStreak: hasMeaningfulStatsData ? _bestStreak(analysisDays) : 0,
    sectionProgress: hasMeaningfulStatsData
        ? _sectionProgress(analysisDays)
        : const {},
    hasMeaningfulStatsData: hasMeaningfulStatsData,
  );
}

double _averageProgress(List<CalendarDaySummary> days, DateTime endDate) {
  final today = AppDateUtils.dateOnly(DateTime.now());
  final limitDate = endDate.isBefore(today) ? endDate : today;

  final validDays = days.where((day) => !day.date.isAfter(limitDate)).toList();
  final eligibleDays = validDays.where((day) {
    return day.hasAnyRecord || day.targetCount > 0 || day.hasAnyActivity;
  }).toList();

  if (eligibleDays.isEmpty) return 0.0;

  // Today counts once it is done like a streak day. Before that it is half a
  // day and pulled a week or month down every morning, so it waits, unless
  // it is the only day there is.
  final averaged = averageDaysWithoutUnfinishedToday(eligibleDays, today);
  final total = averaged.fold<double>(
    0.0,
    (sum, day) => sum + day.overallProgress,
  );
  return total / averaged.length;
}

/// [days] without today while today is below [streakDayThreshold], unless
/// today is the only day.
List<CalendarDaySummary> averageDaysWithoutUnfinishedToday(
  List<CalendarDaySummary> days,
  DateTime today,
) {
  final day = AppDateUtils.dateOnly(today);
  final withoutToday = days.where((summary) {
    return !(AppDateUtils.dateOnly(summary.date) == day &&
        summary.overallProgress < streakDayThreshold);
  }).toList();
  return withoutToday.isEmpty ? days : withoutToday;
}

int _currentStreak(List<CalendarDaySummary> days, DateTime endDate) {
  final today = AppDateUtils.dateOnly(DateTime.now());
  final limitDate = endDate.isBefore(today) ? endDate : today;

  final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
  int startIndex = -1;
  for (int i = sorted.length - 1; i >= 0; i--) {
    if (!sorted[i].date.isAfter(limitDate)) {
      startIndex = i;
      break;
    }
  }

  if (startIndex == -1) return 0;

  var streak = 0;
  var checkIndex = startIndex;

  if (sorted[checkIndex].date == today &&
      sorted[checkIndex].overallProgress < streakDayThreshold) {
    checkIndex--;
  }

  for (int i = checkIndex; i >= 0; i--) {
    if (sorted[i].overallProgress >= streakDayThreshold) {
      streak++;
    } else {
      break;
    }
  }

  return streak;
}

int _bestStreak(List<CalendarDaySummary> days) {
  var current = 0;
  var best = 0;
  for (final day in days) {
    if (day.overallProgress >= streakDayThreshold) {
      current++;
      if (current > best) best = current;
    } else {
      current = 0;
    }
  }
  return best;
}

Map<String, double> _sectionProgress(List<CalendarDaySummary> days) {
  final prayerScoreTotal = days.fold<double>(
    0.0,
    (sum, day) => sum + day.prayerScore,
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
  final dhikrDays = days
      .where((day) => day.dhikrCompletedTotal > 0 || day.dhikrTargetTotal > 0)
      .toList();
  final dhikrProgress = dhikrDays.isEmpty
      ? 0.0
      : dhikrDays.fold<double>(
              0.0,
              (sum, day) => sum + day.dhikrAverageProgress,
            ) /
            dhikrDays.length;
  final readingDays = days
      .where((day) => day.readingTotalPlanCount > 0)
      .toList();
  final readingProgress = readingDays.isEmpty
      ? 0.0
      : readingDays.fold<double>(
              0.0,
              (sum, day) => sum + day.readingAverageProgress,
            ) /
            readingDays.length;

  final reflectionPositive = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionPositiveCount,
  );
  final reflectionTotal = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionTotalCount,
  );
  final kazaCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.kazaCompletedCount,
  );

  return {
    'prayer': _ratio(prayerScoreTotal, prayerTarget),
    'daily_amal': _ratio(amalCompleted, amalTarget),
    'dhikr': dhikrProgress,
    'reading': readingProgress,
    'reflection': _ratio(reflectionPositive, reflectionTotal),
    'kaza': kazaCompleted > 0 ? 1.0 : 0.0,
  };
}

CalendarDaySummary _calendarDaySummaryFromReport(DayDetailReport report) {
  final prayers = report.prayers;
  final amals = report.amals;
  final dhikrs = report.dhikrs;
  final readings = report.readings;
  final reflections = report.reflections;
  final kazaLogs = report.kazaLogs;
  final dhikrCompletedTotal = dhikrs.fold<int>(
    0,
    (sum, record) => sum + record.completedCount,
  );
  final dhikrTargetTotal = dhikrs.fold<int>(
    0,
    (sum, record) => sum + (record.targetCount ?? 0),
  );
  double dhikrTotalProgress = 0.0;
  for (final record in dhikrs) {
    dhikrTotalProgress += record.progress;
  }
  final dhikrAverageProgress = dhikrs.isEmpty
      ? 0.0
      : dhikrTotalProgress / dhikrs.length;
  final readingCompletedPlanCount = readings
      .where((record) => record.isCompleted)
      .length;
  final readingTotalPlanCount = readings.length;
  double readingTotalProgress = 0.0;
  for (final record in readings) {
    readingTotalProgress += record.progress;
  }
  final readingAverageProgress = readings.isEmpty
      ? 0.0
      : readingTotalProgress / readings.length;
  final readingCompletedTotal = readings.fold<double>(
    0,
    (sum, record) => sum + record.completedValue,
  );
  final readingTargetTotal = readings.fold<double>(
    0,
    (sum, record) => sum + (record.targetValue ?? 0),
  );

  // Excused prayers score nothing and are left out of the totals.
  final prayerScore = prayerStatsScoreTotal(prayers);

  return CalendarDaySummary(
    date: report.date,
    overallProgress: report.summary.overallProgress,
    completedCount: report.summary.completedCount,
    targetCount: report.summary.targetCount,
    partialCount: report.summary.partialCount,
    missedCount: report.summary.missedCount,
    notMarkedCount: report.summary.notMarkedCount,
    prayerCompletedCount: prayers.where(isPrayerCompletedForStats).length,
    prayerTargetCount: countablePrayers(prayers).length,
    prayerScore: prayerScore,
    amalCompletedCount: amals.where((record) => record.isCompleted).length,
    amalTargetCount: amals.length,
    dhikrCompletedTotal: dhikrCompletedTotal,
    dhikrTargetTotal: dhikrTargetTotal,
    dhikrAverageProgress: dhikrAverageProgress,
    readingCompletedTotal: readingCompletedTotal,
    readingTargetTotal: readingTargetTotal,
    readingCompletedPlanCount: readingCompletedPlanCount,
    readingTotalPlanCount: readingTotalPlanCount,
    readingAverageProgress: readingAverageProgress,
    reflectionPositiveCount: reflections.scored
        .where((record) => record.isPositive)
        .length,
    reflectionTotalCount: reflections.scored.length,
    kazaCompletedCount: kazaLogs.fold<int>(
      0,
      (sum, record) => sum + record.completedCount,
    ),
    hasAnyActivity:
        report.summary.completedCount > 0 ||
        report.summary.partialCount > 0 ||
        kazaLogs.any((record) => record.completedCount > 0),
    hasAnyRecord: _hasAnyRecord(
      prayers: prayers,
      amals: amals,
      dhikrs: dhikrs,
      readings: readings,
      reflections: reflections,
      kazaLogs: kazaLogs,
    ),
    hasPrivateReflection: _hasLoggedPrivateReflection(reflections),
  );
}

bool _hasAnyRecord({
  required List<DayPrayerRecord> prayers,
  required List<DayAmalRecord> amals,
  required List<DayDhikrRecord> dhikrs,
  required List<DayReadingRecord> readings,
  required List<DayReflectionRecord> reflections,
  required List<DayKazaRecord> kazaLogs,
}) {
  return prayers.any((record) => record.loggedAt != null) ||
      amals.any((record) => record.loggedAt != null) ||
      dhikrs.any((record) => record.loggedAt != null) ||
      readings.any((record) => record.loggedAt != null) ||
      reflections.any((record) => record.loggedAt != null) ||
      kazaLogs.isNotEmpty;
}

bool _hasLoggedPrivateReflection(List<DayReflectionRecord> reflections) {
  return reflections.any(
    (record) => record.loggedAt != null && record.isPrivate,
  );
}

double _ratio(num completed, num target) {
  if (target <= 0) return 0;
  return (completed / target).clamp(0.0, 1.0).toDouble();
}

/// A day counts for a streak from this overall progress on.
const double streakDayThreshold = 0.85;

/// Whether [report]'s current streak covers every day from the period start
/// to its last counted day (today does not count before it reaches the
/// threshold), i.e. it may go on before the period.
/// Whether [report] covers only today and today is not yet a streak day.
bool periodIsOnlyUnfinishedToday(PeriodStatsReport report, DateTime now) {
  final today = AppDateUtils.dateOnly(now);
  if (AppDateUtils.dateOnly(report.startDate) != today ||
      AppDateUtils.dateOnly(report.endDate) != today) {
    return false;
  }
  final todaySummary = report.days
      .where((day) => AppDateUtils.dateOnly(day.date) == today)
      .firstOrNull;
  return todaySummary == null ||
      todaySummary.overallProgress < streakDayThreshold;
}

bool currentStreakReachesPeriodStart(
  PeriodStatsReport report, {
  required DateTime now,
}) {
  if (report.currentStreak <= 0) return false;
  final today = AppDateUtils.dateOnly(now);
  final end = AppDateUtils.dateOnly(report.endDate);
  var lastCounted = end.isBefore(today) ? end : today;
  if (lastCounted == today) {
    final todaySummary = report.days
        .where((day) => AppDateUtils.dateOnly(day.date) == today)
        .firstOrNull;
    if (todaySummary == null ||
        todaySummary.overallProgress < streakDayThreshold) {
      lastCounted = _calendarDay(today, -1);
    }
  }
  final start = AppDateUtils.dateOnly(report.startDate);
  final span =
      DateTime.utc(
        lastCounted.year,
        lastCounted.month,
        lastCounted.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
  return span > 0 && report.currentStreak >= span;
}

DateTime _calendarDay(DateTime date, int offsetDays) =>
    DateTime(date.year, date.month, date.day + offsetDays);
