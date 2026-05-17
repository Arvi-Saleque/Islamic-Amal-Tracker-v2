part of 'reports_repository.dart';

mixin _DailyReportMixin on _ReportsRepositoryBase, _QueryHelpersMixin {
  Future<DailyReport> _loadDay(DateTime date) async {
    final prayerLogs = await _prayerLogsForRange(date, date);
    final activeItems = await _activeTrackerItems();
    final dailyAmalLogs = await _dailyAmalLogsForRange(date, date);
    final dhikrLogs = await _dhikrLogsForRange(date, date);
    final readingLogs = await _readingLogsForRange(date, date);
    final reflectionLogs = await _reflectionLogsForRange(date, date);

    final dailyAmalItems = activeItems
        .where((item) => item.section == TrackerSection.dailyAmal.value)
        .toList(growable: false);
    final dhikrItems = activeItems
        .where((item) => item.section == TrackerSection.dhikr.value)
        .toList(growable: false);
    final readingItems = activeItems
        .where((item) => item.section == TrackerSection.reading.value)
        .toList(growable: false);
    final reflectionItems = activeItems
        .where((item) => item.section == TrackerSection.gunah.value)
        .toList(growable: false);

    return DailyReport(
      date: date,
      prayer: _prayerProgress(prayerLogs),
      dailyAmal: _booleanProgress(
        completed: dailyAmalLogs.where((log) => log.isCompleted).length,
        total: dailyAmalItems.length,
      ),
      dhikr: _numericProgress(
        completed: dhikrLogs.fold<double>(
          0,
          (sum, log) => sum + log.completedCount,
        ),
        target: _dhikrTarget(dhikrItems, dhikrLogs),
      ),
      reading: _numericProgress(
        completed: readingLogs.fold<double>(
          0,
          (sum, log) => sum + log.completedValue,
        ),
        target: _readingTarget(readingItems, readingLogs),
      ),
      reflection: _booleanProgress(
        completed: reflectionLogs.where(_isSupportiveReflection).length,
        total: reflectionItems.length,
      ),
    );
  }
}
