import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/utils/app_date_utils.dart';
import 'day_detail_repository.dart';
import 'stats_models.dart';

class CalendarStatsRepository {
  CalendarStatsRepository(AppDatabase database)
    : _database = database,
      _dayDetailRepository = DayDetailRepository(database);

  final AppDatabase _database;
  final DayDetailRepository _dayDetailRepository;

  Future<List<CalendarDaySummary>> loadRange(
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
      days.add(await _loadDaySummary(date));
    }

    return days;
  }

  Stream<List<CalendarDaySummary>> watchRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = AppDateUtils.dateOnly(startDate);
    final end = AppDateUtils.dateOnly(endDate);
    final updates = TableUpdateQuery.onAllTables([
      _database.prayerLogs,
      _database.dailyAmalLogs,
      _database.dhikrLogs,
      _database.readingLogs,
      _database.gunahLogs,
      _database.kazaLogs,
      _database.kazaTrackers,
      _database.trackerItems,
      _database.trackerCategories,
      _database.prayerDefinitions,
    ]);

    return _watchRangeUpdates(start, end, updates);
  }

  Future<List<CalendarDaySummary>> loadCalendarMonth(DateTime visibleMonth) {
    final range = _calendarGridRange(visibleMonth);
    return loadRange(range.start, range.end);
  }

  Stream<List<CalendarDaySummary>> watchCalendarMonth(DateTime visibleMonth) {
    final range = _calendarGridRange(visibleMonth);
    return watchRange(range.start, range.end);
  }

  Future<List<CalendarDaySummary>> loadCalendarRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    return loadRange(startDate, endDate);
  }

  Future<CalendarDaySummary> loadDaySummary(DateTime date) {
    return _loadDaySummary(date);
  }

  Future<DateTime?> loadEarliestTrackedDate() async {
    final trackedDates = await Future.wait<DateTime?>([
      _loadEarliestPrayerDate(),
      _loadEarliestDailyAmalDate(),
      _loadEarliestDhikrDate(),
      _loadEarliestReadingDate(),
      _loadEarliestReflectionDate(),
      _loadEarliestKazaDate(),
    ]);

    DateTime? earliestDate;

    for (final trackedDate in trackedDates) {
      if (trackedDate == null) continue;

      final normalizedDate = AppDateUtils.dateOnly(trackedDate);

      if (earliestDate == null || normalizedDate.isBefore(earliestDate)) {
        earliestDate = normalizedDate;
      }
    }

    return earliestDate;
  }

  Future<DateTime?> _loadEarliestPrayerDate() async {
    final minimumDate = _database.prayerLogs.prayerDate.min();
    final query = _database.selectOnly(_database.prayerLogs)
      ..addColumns([minimumDate])
      ..where(
        _database.prayerLogs.deletedAt.isNull() &
            _database.prayerLogs.loggedAt.isNotNull(),
      );

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.prayerLogs.prayerDate.converter.fromSql(rawMinimumDate);
  }

  Future<DateTime?> _loadEarliestDailyAmalDate() async {
    final minimumDate = _database.dailyAmalLogs.logDate.min();
    final query = _database.selectOnly(_database.dailyAmalLogs)
      ..addColumns([minimumDate])
      ..where(
        _database.dailyAmalLogs.deletedAt.isNull() &
            _database.dailyAmalLogs.loggedAt.isNotNull(),
      );

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.dailyAmalLogs.logDate.converter.fromSql(rawMinimumDate);
  }

  Future<DateTime?> _loadEarliestDhikrDate() async {
    final minimumDate = _database.dhikrLogs.logDate.min();
    final query = _database.selectOnly(_database.dhikrLogs)
      ..addColumns([minimumDate])
      ..where(
        _database.dhikrLogs.deletedAt.isNull() &
            _database.dhikrLogs.loggedAt.isNotNull(),
      );

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.dhikrLogs.logDate.converter.fromSql(rawMinimumDate);
  }

  Future<DateTime?> _loadEarliestReadingDate() async {
    final minimumDate = _database.readingLogs.logDate.min();
    final query = _database.selectOnly(_database.readingLogs)
      ..addColumns([minimumDate])
      ..where(
        _database.readingLogs.deletedAt.isNull() &
            _database.readingLogs.loggedAt.isNotNull(),
      );

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.readingLogs.logDate.converter.fromSql(rawMinimumDate);
  }

  Future<DateTime?> _loadEarliestReflectionDate() async {
    final minimumDate = _database.gunahLogs.logDate.min();
    final query = _database.selectOnly(_database.gunahLogs)
      ..addColumns([minimumDate])
      ..where(
        _database.gunahLogs.deletedAt.isNull() &
            _database.gunahLogs.loggedAt.isNotNull(),
      );

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.gunahLogs.logDate.converter.fromSql(rawMinimumDate);
  }

  Future<DateTime?> _loadEarliestKazaDate() async {
    final minimumDate = _database.kazaLogs.logDate.min();
    final query = _database.selectOnly(_database.kazaLogs)
      ..addColumns([minimumDate])
      ..where(_database.kazaLogs.deletedAt.isNull());

    final row = await query.getSingle();
    final rawMinimumDate = row.read(minimumDate);
    if (rawMinimumDate == null) return null;
    return _database.kazaLogs.logDate.converter.fromSql(rawMinimumDate);
  }

  Stream<List<CalendarDaySummary>> _watchRangeUpdates(
    DateTime start,
    DateTime end,
    TableUpdateQuery updates,
  ) async* {
    yield await loadRange(start, end);
    await for (final _ in _database.tableUpdates(updates)) {
      yield await loadRange(start, end);
    }
  }

  Future<CalendarDaySummary> _loadDaySummary(DateTime date) async {
    final report = await _dayDetailRepository.loadDay(date);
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
    final readingCompletedTotal = readings.fold<double>(
      0,
      (sum, record) => sum + record.completedValue,
    );
    final readingTargetTotal = readings.fold<double>(
      0,
      (sum, record) => sum + (record.targetValue ?? 0),
    );

    final reflectionPositiveCount = reflections
        .where((record) => record.isPositive)
        .length;
    final reflectionTotalCount = reflections.length;
    final kazaCompletedCount = kazaLogs.fold<int>(
      0,
      (sum, record) => sum + record.completedCount,
    );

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

    int fardRakats = 0;
    int sunnahRakats = 0;
    int jamaatCount = 0;
    int aloneCount = 0;
    int lateKazaCount = 0;
    int missedCount = 0;

    double prayerScore = 0.0;

    for (final record in prayers) {
      if (_isPrayerRecordCompleted(record)) {
        // Calculate Rakats
        int fard = 4;
        if (record.prayerName == 'fajr') fard = 2;
        if (record.prayerName == 'maghrib') fard = 3;
        fardRakats += fard;

        if (record.prayerName == 'fajr' &&
            record.sunnahBeforeStatus == 'prayed') {
          sunnahRakats += 2;
        }
        if (record.prayerName == 'dhuhr') {
          if (record.sunnahBeforeStatus == 'prayed') sunnahRakats += 4;
          if (record.sunnahAfterStatus == 'prayed') sunnahRakats += 2;
        }
        if (record.prayerName == 'maghrib' &&
            record.sunnahAfterStatus == 'prayed') {
          sunnahRakats += 2;
        }
        if (record.prayerName == 'isha' &&
            record.sunnahAfterStatus == 'prayed') {
          sunnahRakats += 2;
        }

        // Calculate Score
        if (record.isJumuah) {
          prayerScore += 1.0;
        } else if (record.fardStatus == FardStatus.kaza.value) {
          prayerScore += 0.3;
        } else if (record.jamaatStatus == JamaatStatus.alone.value) {
          prayerScore += 0.5;
        } else {
          prayerScore += 1.0;
        }
      }

      // Calculate Statuses
      if (record.isJumuah) {
        if (record.jumuahStatus == JumuahStatus.prayedJumuah.value) {
          jamaatCount++;
        } else if (record.jumuahStatus ==
            JumuahStatus.prayedDhuhrInstead.value) {
          aloneCount++;
        } else if (record.jumuahStatus == JumuahStatus.missed.value) {
          missedCount++;
        }
        continue;
      }

      if (record.fardStatus == FardStatus.prayed.value) {
        if (record.jamaatStatus == JamaatStatus.congregation.value) {
          jamaatCount++;
        } else if (record.jamaatStatus == JamaatStatus.alone.value) {
          aloneCount++;
        }
      } else if (record.fardStatus == FardStatus.kaza.value) {
        lateKazaCount++;
      } else if (record.fardStatus == FardStatus.missed.value) {
        missedCount++;
      }
    }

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
      prayerScore: prayerScore,
      prayerFardCompletedRakats: fardRakats,
      prayerSunnahCompletedRakats: sunnahRakats,
      prayerJamaatCount: jamaatCount,
      prayerAloneCount: aloneCount,
      prayerLateKazaCount: lateKazaCount,
      prayerMissedCount: missedCount,
      correctionCompletedCount: reflectionPositiveCount,
      correctionTargetCount: reflectionTotalCount,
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
      reflectionPositiveCount: reflectionPositiveCount,
      reflectionTotalCount: reflectionTotalCount,
      kazaCompletedCount: kazaCompletedCount,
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

bool _isPrayerRecordCompleted(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value ||
        record.jumuahStatus == JumuahStatus.excused.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value ||
      record.fardStatus == FardStatus.excused.value;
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
