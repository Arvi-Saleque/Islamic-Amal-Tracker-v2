part of 'reports_repository.dart';

mixin _DailyReportMixin on _ReportsRepositoryBase, _QueryHelpersMixin {
  Future<DailyReport> _loadDay(DateTime date) async {
    final prayerLogs = await _prayerLogsForRange(date, date);
    final activeItems = await _activeTrackerItems();
    final dailyAmalLogs = await _dailyAmalLogsForRange(date, date);
    final dhikrLogs = await _dhikrLogsForRange(date, date);
    final readingLogs = await _readingLogsForRange(date, date);
    final reflectionLogs = await _reflectionLogsForRange(date, date);

    final activeItemIds = activeItems.map((i) => i.id).toSet();

    final filteredDailyAmalLogs = dailyAmalLogs
        .where((log) => activeItemIds.contains(log.trackerItemId))
        .toList(growable: false);
    final filteredDhikrLogs = dhikrLogs
        .where((log) => activeItemIds.contains(log.trackerItemId))
        .toList(growable: false);
    final filteredReadingLogs = readingLogs
        .where((log) => activeItemIds.contains(log.trackerItemId))
        .toList(growable: false);
    final filteredReflectionLogs = reflectionLogs
        .where((log) => activeItemIds.contains(log.trackerItemId))
        .toList(growable: false);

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
        completed: filteredDailyAmalLogs
            .where((log) => log.isCompleted)
            .map((log) => log.trackerItemId)
            .toSet()
            .length,
        total: dailyAmalItems.length,
      ),
      dhikr: _numericProgress(
        completed: filteredDhikrLogs.fold<double>(
          0,
          (sum, log) => sum + log.completedCount,
        ),
        target: _dhikrTarget(dhikrItems, filteredDhikrLogs),
      ),
      reading: _readingProgress(readingItems, filteredReadingLogs),
      reflection: _booleanProgress(
        completed: filteredReflectionLogs
            .where(_isSupportiveReflection)
            .map((log) => log.trackerItemId)
            .toSet()
            .length,
        total: reflectionItems.length,
      ),
    );
  }
}
