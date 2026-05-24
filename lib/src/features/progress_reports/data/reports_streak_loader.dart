part of 'reports_repository.dart';

mixin _StreakReportMixin
    on _ReportsRepositoryBase, _QueryHelpersMixin, _PeriodReportMixin {
  Future<StreakReport> _loadStreak(DateTime today) async {
    final start = today.subtract(const Duration(days: 59));
    final period = await _loadPeriod(start, today);
    final dates = _datesBetween(start, today);
    final activeDays = await _activeDaysForRange(start, today);
    var current = 0;

    for (final date in dates.reversed) {
      if (activeDays.contains(date)) {
        current++;
      } else {
        break;
      }
    }

    return StreakReport(currentDays: current, bestDays: period.bestStretch);
  }

  Future<Set<DateTime>> _activeDaysForRange(
    DateTime start,
    DateTime end,
  ) async {
    final report = await _loadPeriod(start, end);
    if (report.activeDays == 0) {
      return <DateTime>{};
    }

    final activityDays = <DateTime>{};
    final prayerLogs = await _prayerLogsForRange(start, end);
    final dailyAmalLogs = await _dailyAmalLogsForRange(start, end);
    final dhikrLogs = await _dhikrLogsForRange(start, end);
    final readingLogs = await _readingLogsForRange(start, end);
    final reflectionLogs = await _reflectionLogsForRange(start, end);

    final activeItems = await _activeTrackerItems();
    final activeItemIds = activeItems.map((item) => item.id).toSet();

    activityDays.addAll(
      prayerLogs
          .where(_isPrayerActivity)
          .map((log) => AppDateUtils.dateOnly(log.prayerDate)),
    );
    activityDays.addAll(
      dailyAmalLogs
          .where(
            (log) =>
                activeItemIds.contains(log.trackerItemId) && log.isCompleted,
          )
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      dhikrLogs
          .where(
            (log) =>
                activeItemIds.contains(log.trackerItemId) &&
                log.completedCount > 0,
          )
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      readingLogs
          .where(
            (log) =>
                activeItemIds.contains(log.trackerItemId) &&
                log.completedValue > 0,
          )
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      reflectionLogs
          .where(
            (log) =>
                activeItemIds.contains(log.trackerItemId) &&
                _isSupportiveReflection(log),
          )
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );

    return activityDays;
  }
}
