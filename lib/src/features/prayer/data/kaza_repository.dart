import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final kazaRepositoryProvider = Provider<KazaRepository>((ref) {
  return KazaRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

final kazaBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(kazaRepositoryProvider).ensureKazaTrackersExist();
});

final kazaTrackersProvider = StreamProvider<List<KazaTracker>>((ref) {
  ref.watch(kazaBootstrapProvider);
  return ref.watch(kazaRepositoryProvider).watchKazaTrackers();
});

final kazaLogsForDateProvider = StreamProvider.family<List<KazaLog>, DateTime>((
  ref,
  date,
) {
  return ref.watch(kazaRepositoryProvider).watchKazaLogsForDate(date);
});

final kazaDashboardProvider =
    StreamProvider.family<KazaDashboardData, DateTime>((ref, date) {
      return ref.watch(kazaRepositoryProvider).watchKazaDashboard(date);
    });

class KazaDashboardData {
  const KazaDashboardData({
    required this.selectedDateLogs,
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.lifetime,
  });

  final List<PrayerLog> selectedDateLogs;
  final KazaPeriodStats daily;
  final KazaPeriodStats weekly;
  final KazaPeriodStats monthly;
  final KazaPeriodStats lifetime;
}

class KazaPeriodStats {
  const KazaPeriodStats({
    required this.totalMissed,
    required this.completed,
    required this.remaining,
  });

  final int totalMissed;
  final int completed;
  final int remaining;
}

class KazaRepository {
  KazaRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  static const _prayerOrder = [
    PrayerName.fajr,
    PrayerName.dhuhr,
    PrayerName.asr,
    PrayerName.maghrib,
    PrayerName.isha,
  ];

  Future<void> ensureKazaTrackersExist() async {
    final existing = await _database.select(_database.kazaTrackers).get();
    final existingNames = existing.map((t) => t.prayerName).toSet();
    final now = DateTime.now();

    await _database.batch((batch) {
      for (final prayer in _prayerOrder) {
        if (existingNames.contains(prayer.value)) continue;
        batch.insert(
          _database.kazaTrackers,
          KazaTrackersCompanion.insert(
            id: _idGenerator.newId(),
            prayerName: prayer.value,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }

  Stream<List<KazaTracker>> watchKazaTrackers() {
    return (_database.select(_database.kazaTrackers)).watch();
  }

  Stream<List<KazaLog>> watchKazaLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    return (_database.select(
      _database.kazaLogs,
    )..where((l) => l.logDate.equals(logDate))).watch();
  }

  Stream<KazaDashboardData> watchKazaDashboard(DateTime selectedDate) {
    return (_database.select(
      _database.prayerLogs,
    )..where((l) => l.isArchived.equals(false))).watch().map((logs) {
      final date = AppDateUtils.dateOnly(selectedDate);
      final kazaLogs = logs.where(_isKazaRelevantPrayerLog).toList()
        ..sort((a, b) {
          final dateCompare = a.prayerDate.compareTo(b.prayerDate);
          if (dateCompare != 0) return dateCompare;
          return _prayerOrderIndex(
            a.prayerName,
          ).compareTo(_prayerOrderIndex(b.prayerName));
        });

      final selectedLogs = kazaLogs
          .where(
            (log) =>
                AppDateUtils.isSameDate(log.prayerDate, date) &&
                log.fardStatus == FardStatus.missed.value,
          )
          .toList();
      final weekStart = date.subtract(Duration(days: date.weekday - 1));
      final weekEnd = weekStart.add(const Duration(days: 7));
      final monthStart = DateTime(date.year, date.month);
      final monthEnd = DateTime(date.year, date.month + 1);

      return KazaDashboardData(
        selectedDateLogs: selectedLogs,
        daily: _statsForRange(
          kazaLogs,
          date,
          date.add(const Duration(days: 1)),
        ),
        weekly: _statsForRange(kazaLogs, weekStart, weekEnd),
        monthly: _statsForRange(kazaLogs, monthStart, monthEnd),
        lifetime: _statsForLogs(kazaLogs),
      );
    });
  }

  Future<void> setPendingCount({
    required String prayerName,
    required int count,
  }) async {
    final clamped = count < 0 ? 0 : count;
    await (_database.update(
      _database.kazaTrackers,
    )..where((t) => t.prayerName.equals(prayerName))).write(
      KazaTrackersCompanion(
        pendingCount: Value(clamped),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> setDailyTarget({
    required String prayerName,
    required int? dailyTarget,
  }) async {
    final target = dailyTarget != null && dailyTarget <= 0 ? null : dailyTarget;
    await (_database.update(
      _database.kazaTrackers,
    )..where((t) => t.prayerName.equals(prayerName))).write(
      KazaTrackersCompanion(
        dailyTarget: Value(target),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> incrementKaza({
    required String prayerName,
    required DateTime date,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();

    final existing =
        await (_database.select(_database.kazaLogs)..where(
              (l) =>
                  l.prayerName.equals(prayerName) & l.logDate.equals(logDate),
            ))
            .getSingleOrNull();

    await _database.transaction(() async {
      if (existing == null) {
        await _database
            .into(_database.kazaLogs)
            .insert(
              KazaLogsCompanion.insert(
                id: _idGenerator.newId(),
                prayerName: prayerName,
                logDate: logDate,
                count: const Value(1),
                loggedAt: Value(now),
                createdAt: now,
                updatedAt: now,
              ),
            );
      } else {
        await (_database.update(
          _database.kazaLogs,
        )..where((l) => l.id.equals(existing.id))).write(
          KazaLogsCompanion(
            count: Value(existing.count + 1),
            loggedAt: Value(now),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
          ),
        );
      }

      final tracker = await (_database.select(
        _database.kazaTrackers,
      )..where((t) => t.prayerName.equals(prayerName))).getSingleOrNull();
      if (tracker != null && tracker.pendingCount > 0) {
        await (_database.update(
          _database.kazaTrackers,
        )..where((t) => t.prayerName.equals(prayerName))).write(
          KazaTrackersCompanion(
            pendingCount: Value(tracker.pendingCount - 1),
            completedCount: Value(tracker.completedCount + 1),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<void> decrementKaza({
    required String prayerName,
    required DateTime date,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final now = DateTime.now();

    final existing =
        await (_database.select(_database.kazaLogs)..where(
              (l) =>
                  l.prayerName.equals(prayerName) & l.logDate.equals(logDate),
            ))
            .getSingleOrNull();

    if (existing == null || existing.count <= 0) return;

    await _database.transaction(() async {
      await (_database.update(
        _database.kazaLogs,
      )..where((l) => l.id.equals(existing.id))).write(
        KazaLogsCompanion(
          count: Value(existing.count - 1),
          loggedAt: Value(now),
          syncStatus: Value(SyncStatus.pendingUpdate.value),
          updatedAt: Value(now),
        ),
      );

      final tracker = await (_database.select(
        _database.kazaTrackers,
      )..where((t) => t.prayerName.equals(prayerName))).getSingleOrNull();
      if (tracker != null) {
        final newCompleted = tracker.completedCount > 0
            ? tracker.completedCount - 1
            : 0;
        await (_database.update(
          _database.kazaTrackers,
        )..where((t) => t.prayerName.equals(prayerName))).write(
          KazaTrackersCompanion(
            pendingCount: Value(tracker.pendingCount + 1),
            completedCount: Value(newCompleted),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  int computeDaysEstimate({
    required int pendingCount,
    required int? dailyTarget,
  }) {
    if (pendingCount <= 0) return 0;
    if (dailyTarget == null || dailyTarget <= 0) return -1;
    return (pendingCount / dailyTarget).ceil();
  }

  static bool _isKazaRelevantPrayerLog(PrayerLog log) {
    return !log.isJumuah &&
        (log.fardStatus == FardStatus.missed.value ||
            log.fardStatus == FardStatus.kaza.value);
  }

  static KazaPeriodStats _statsForRange(
    List<PrayerLog> logs,
    DateTime startInclusive,
    DateTime endExclusive,
  ) {
    return _statsForLogs(
      logs
          .where(
            (log) =>
                !log.prayerDate.isBefore(startInclusive) &&
                log.prayerDate.isBefore(endExclusive),
          )
          .toList(),
    );
  }

  static KazaPeriodStats _statsForLogs(List<PrayerLog> logs) {
    final completed = logs
        .where((log) => log.fardStatus == FardStatus.kaza.value)
        .length;
    final remaining = logs
        .where((log) => log.fardStatus == FardStatus.missed.value)
        .length;
    return KazaPeriodStats(
      totalMissed: completed + remaining,
      completed: completed,
      remaining: remaining,
    );
  }

  static int _prayerOrderIndex(String prayerName) {
    return _prayerOrder.indexWhere((name) => name.value == prayerName);
  }
}
