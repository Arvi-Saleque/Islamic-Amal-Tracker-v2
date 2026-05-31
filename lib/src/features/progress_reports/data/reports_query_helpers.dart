part of 'reports_repository.dart';

mixin _QueryHelpersMixin on _ReportsRepositoryBase {
  Future<List<TrackerItem>> _activeTrackerItems() {
    final query = _database.select(
      _database.trackerItems,
    )..where((item) => item.isArchived.equals(false) & item.deletedAt.isNull());

    return query.get();
  }

  Future<List<PrayerLog>> _prayerLogsForRange(DateTime start, DateTime end) {
    final query = _database.select(_database.prayerLogs)
      ..where(
        (log) =>
            log.prayerDate.isBiggerOrEqualValue(start) &
            log.prayerDate.isSmallerOrEqualValue(end) &
            log.isArchived.equals(false) &
            log.deletedAt.isNull(),
      );

    return query.get();
  }

  Future<List<DailyAmalLog>> _dailyAmalLogsForRange(
    DateTime start,
    DateTime end,
  ) {
    final query = _database.select(_database.dailyAmalLogs)
      ..where(
        (log) =>
            log.logDate.isBiggerOrEqualValue(start) &
            log.logDate.isSmallerOrEqualValue(end) &
            log.deletedAt.isNull(),
      );

    return query.get();
  }

  Future<List<DhikrLog>> _dhikrLogsForRange(DateTime start, DateTime end) {
    final query = _database.select(_database.dhikrLogs)
      ..where(
        (log) =>
            log.logDate.isBiggerOrEqualValue(start) &
            log.logDate.isSmallerOrEqualValue(end) &
            log.deletedAt.isNull(),
      );

    return query.get();
  }

  Future<List<ReadingLog>> _readingLogsForRange(DateTime start, DateTime end) {
    final query = _database.select(_database.readingLogs)
      ..where(
        (log) =>
            log.logDate.isBiggerOrEqualValue(start) &
            log.logDate.isSmallerOrEqualValue(end) &
            log.deletedAt.isNull(),
      );

    return query.get();
  }

  Future<List<GunahLog>> _reflectionLogsForRange(DateTime start, DateTime end) {
    final query = _database.select(_database.gunahLogs)
      ..where(
        (log) =>
            log.logDate.isBiggerOrEqualValue(start) &
            log.logDate.isSmallerOrEqualValue(end) &
            log.deletedAt.isNull(),
      );

    return query.get();
  }
}
