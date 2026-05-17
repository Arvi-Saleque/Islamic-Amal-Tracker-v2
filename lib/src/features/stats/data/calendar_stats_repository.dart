import '../../../core/utils/app_date_utils.dart';
import 'day_detail_repository.dart';
import 'stats_models.dart';

class CalendarStatsRepository {
  const CalendarStatsRepository({
    required DayDetailRepository dayDetailRepository,
  }) : _dayDetailRepository = dayDetailRepository;

  final DayDetailRepository _dayDetailRepository;

  Future<List<CalendarDaySummary>> loadCalendarRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final start = AppDateUtils.dateOnly(startDate);
    final end = AppDateUtils.dateOnly(endDate);
    final days = <CalendarDaySummary>[];

    for (
      var date = start;
      !date.isAfter(end);
      date = date.add(const Duration(days: 1))
    ) {
      days.add(await loadDaySummary(date));
    }

    return days;
  }

  Future<List<CalendarDaySummary>> loadCalendarMonth(DateTime month) {
    final firstDay = DateTime(month.year, month.month);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    return loadCalendarRange(firstDay, lastDay);
  }

  Future<CalendarDaySummary> loadDaySummary(DateTime date) async {
    final report = await _dayDetailRepository.loadDayDetail(date);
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
    final readingCompletedTotal = readings.fold<double>(
      0,
      (sum, record) => sum + record.completedValue,
    );
    final readingTargetTotal = readings.fold<double>(
      0,
      (sum, record) => sum + (record.targetValue ?? 0),
    );

    return CalendarDaySummary(
      date: report.date,
      overallProgress: report.summary.overallProgress,
      completedCount: report.summary.completedCount,
      targetCount: report.summary.targetCount,
      partialCount: report.summary.partialCount,
      missedCount: report.summary.missedCount,
      notMarkedCount: report.summary.notMarkedCount,
      prayerCompletedCount: prayers.where(_isPrayerRecordCompleted).length,
      prayerTargetCount: prayers.length,
      amalCompletedCount: amals.where((record) => record.isCompleted).length,
      amalTargetCount: amals.length,
      dhikrCompletedTotal: dhikrCompletedTotal,
      dhikrTargetTotal: dhikrTargetTotal,
      readingCompletedTotal: readingCompletedTotal,
      readingTargetTotal: readingTargetTotal,
      reflectionPositiveCount: reflections
          .where((record) => record.isPositive)
          .length,
      reflectionTotalCount: reflections.length,
      kazaCompletedCount: kazaLogs.fold<int>(
        0,
        (sum, record) => sum + record.completedCount,
      ),
      hasAnyActivity:
          report.summary.completedCount > 0 ||
          report.summary.partialCount > 0 ||
          kazaLogs.any((record) => record.completedCount > 0),
      hasPrivateReflection: reflections.any((record) => record.isPrivate),
    );
  }
}

bool _isPrayerRecordCompleted(DayPrayerRecord record) {
  return record.completedAt != null ||
      record.fardStatus == 'prayed' ||
      record.fardStatus == 'kaza' ||
      record.fardStatus == 'excused' ||
      record.jumuahStatus == 'prayed_jumuah' ||
      record.jumuahStatus == 'prayed_dhuhr_instead' ||
      record.jumuahStatus == 'excused';
}
