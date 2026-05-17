import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(database: ref.watch(appDatabaseProvider));
});

class ReportsRepository {
  ReportsRepository({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  Future<ReportsSummary> loadSummary(DateTime anchorDate) async {
    final today = AppDateUtils.dateOnly(anchorDate);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime(today.year, today.month);
    final monthEnd = DateTime(today.year, today.month + 1, 0);

    final daily = await _loadDay(today);
    final week = await _loadPeriod(weekStart, today);
    final month = await _loadPeriod(monthStart, monthEnd);
    final streak = await _loadStreak(today);

    return ReportsSummary(
      anchorDate: today,
      daily: daily,
      week: week,
      month: month,
      streak: streak,
    );
  }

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

    for (final log in prayerLogs) {
      if (_isPrayerActivity(log)) {
        activityDays.add(AppDateUtils.dateOnly(log.prayerDate));
      }
    }
    for (final log in dailyAmalLogs) {
      if (log.isCompleted) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in dhikrLogs) {
      if (log.completedCount > 0) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in readingLogs) {
      if (log.completedValue > 0) {
        activityDays.add(AppDateUtils.dateOnly(log.logDate));
      }
    }
    for (final log in reflectionLogs) {
      if (_isSupportiveReflection(log)) {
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

    activityDays.addAll(
      prayerLogs
          .where(_isPrayerActivity)
          .map((log) => AppDateUtils.dateOnly(log.prayerDate)),
    );
    activityDays.addAll(
      dailyAmalLogs
          .where((log) => log.isCompleted)
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      dhikrLogs
          .where((log) => log.completedCount > 0)
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      readingLogs
          .where((log) => log.completedValue > 0)
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );
    activityDays.addAll(
      reflectionLogs
          .where(_isSupportiveReflection)
          .map((log) => AppDateUtils.dateOnly(log.logDate)),
    );

    return activityDays;
  }

  Future<List<TrackerItem>> _activeTrackerItems() {
    final query = _database.select(_database.trackerItems)
      ..where((item) => item.isArchived.equals(false));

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

class ReportsSummary {
  const ReportsSummary({
    required this.anchorDate,
    required this.daily,
    required this.week,
    required this.month,
    required this.streak,
  });

  final DateTime anchorDate;
  final DailyReport daily;
  final PeriodReport week;
  final PeriodReport month;
  final StreakReport streak;
}

class DailyReport {
  const DailyReport({
    required this.date,
    required this.prayer,
    required this.dailyAmal,
    required this.dhikr,
    required this.reading,
    required this.reflection,
  });

  final DateTime date;
  final ProgressMetric prayer;
  final ProgressMetric dailyAmal;
  final ProgressMetric dhikr;
  final ProgressMetric reading;
  final ProgressMetric reflection;

  double get overallProgress {
    final metrics = [
      prayer,
      dailyAmal,
      dhikr,
      reading,
      reflection,
    ].where((metric) => metric.total > 0).toList(growable: false);
    if (metrics.isEmpty) {
      return 0;
    }
    final total = metrics.fold<double>(0, (sum, metric) => sum + metric.ratio);
    return total / metrics.length;
  }
}

class PeriodReport {
  const PeriodReport({
    required this.startDate,
    required this.endDate,
    required this.activeDays,
    required this.totalDays,
    required this.bestStretch,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int activeDays;
  final int totalDays;
  final int bestStretch;

  double get ratio => totalDays == 0 ? 0 : activeDays / totalDays;
}

class StreakReport {
  const StreakReport({required this.currentDays, required this.bestDays});

  final int currentDays;
  final int bestDays;
}

class ProgressMetric {
  const ProgressMetric({required this.completed, required this.total});

  final double completed;
  final double total;

  double get ratio => total <= 0 ? 0 : (completed / total).clamp(0, 1);
}

ProgressMetric _prayerProgress(List<PrayerLog> logs) {
  return _booleanProgress(
    completed: logs.where(_isPrayerCompleted).length,
    total: logs.length,
  );
}

ProgressMetric _booleanProgress({required int completed, required int total}) {
  return ProgressMetric(
    completed: completed.toDouble(),
    total: total.toDouble(),
  );
}

ProgressMetric _numericProgress({
  required double completed,
  required double target,
}) {
  return ProgressMetric(completed: completed, total: target);
}

double _dhikrTarget(List<TrackerItem> items, List<DhikrLog> logs) {
  final logTargetByItemId = {
    for (final log in logs)
      if (log.targetCount != null) log.trackerItemId: log.targetCount!,
  };

  return items.fold<double>(0, (sum, item) {
    final logTarget = logTargetByItemId[item.id];
    if (logTarget != null) {
      return sum + logTarget;
    }
    return sum + (item.targetValue ?? 0);
  });
}

double _readingTarget(List<TrackerItem> items, List<ReadingLog> logs) {
  final logTargetByItemId = {
    for (final log in logs)
      if (log.targetValue != null) log.trackerItemId: log.targetValue!,
  };

  return items.fold<double>(0, (sum, item) {
    final logTarget = logTargetByItemId[item.id];
    if (logTarget != null) {
      return sum + logTarget;
    }
    return sum + (item.targetValue ?? 0);
  });
}

bool _isPrayerActivity(PrayerLog log) {
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        log.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }

  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value;
}

bool _isPrayerCompleted(PrayerLog log) {
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        log.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value;
  }

  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value;
}

bool _isSupportiveReflection(GunahLog log) {
  return log.status == GunahStatus.cleanDay.value ||
      log.status == GunahStatus.resisted.value ||
      log.status == GunahStatus.repented.value;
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
