part of 'reports_repository.dart';

mixin _PeriodReportMixin on _ReportsRepositoryBase, _QueryHelpersMixin {
  Future<PeriodReport> _loadPeriod(DateTime start, DateTime end) async {
    final dates = _datesBetween(start, end);
    if (dates.isEmpty) {
      return PeriodReport(
        startDate: start,
        endDate: end,
        activeDays: 0,
        totalDays: 0,
        bestStretch: 0,
      );
    }

    final activityDays = <DateTime>{};
    final prayerLogs = await _prayerLogsForRange(start, end);
    final dailyAmalLogs = await _dailyAmalLogsForRange(start, end);
    final dhikrLogs = await _dhikrLogsForRange(start, end);
    final readingLogs = await _readingLogsForRange(start, end);
    final reflectionLogs = await _reflectionLogsForRange(start, end);

    final activeItems = await _activeTrackerItems();
    final activeItemIds = activeItems.map((item) => item.id).toSet();

    for (final log in prayerLogs) {
      if (_isPrayerActivity(log)) {
        activityDays.add(AppDateUtils.dateOnly(log.prayerDate));
      }
    }
    for (final log in dailyAmalLogs) {
      if (activeItemIds.contains(log.trackerItemId) && log.isCompleted) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in dhikrLogs) {
      if (activeItemIds.contains(log.trackerItemId) && log.completedCount > 0) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in readingLogs) {
      if (activeItemIds.contains(log.trackerItemId) && log.completedValue > 0) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in reflectionLogs) {
      if (activeItemIds.contains(log.trackerItemId) &&
          _isSupportiveReflection(log)) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }

    return PeriodReport(
      startDate: start,
      endDate: end,
      activeDays: activityDays.length,
      totalDays: dates.length,
      bestStretch: _bestStretch(dates, activityDays),
    );
  }
}

List<DateTime> _datesBetween(DateTime start, DateTime end) {
  final dates = <DateTime>[];
  var cursor = AppDateUtils.dateOnly(start);
  final last = AppDateUtils.dateOnly(end);

  while (!cursor.isAfter(last)) {
    dates.add(cursor);
    cursor = cursor.add(const Duration(days: 1));
  }

  return dates;
}

int _bestStretch(List<DateTime> dates, Set<DateTime> activeDays) {
  var best = 0;
  var current = 0;

  for (final date in dates) {
    if (activeDays.contains(date)) {
      current++;
      if (current > best) {
        best = current;
      }
    } else {
      current = 0;
    }
  }

  return best;
}
