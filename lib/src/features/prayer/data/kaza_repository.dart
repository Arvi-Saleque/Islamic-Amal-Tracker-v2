import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';
import '../../tracker/data/tracker_action_event_repository.dart';
import 'sync/kaza_sync_mapper.dart';

final kazaRepositoryProvider = Provider<KazaRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return KazaRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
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
    SyncOutboxWriter? outboxWriter,
    SyncDeviceIdService? deviceIdService,
    TrackerActionEventRepository? actionEventRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _outboxWriter =
           outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(database)),
       _syncTransaction = SyncRepositoryTransaction(database),
       _actionEventRepository =
           actionEventRepository ??
           TrackerActionEventRepository(
             database: database,
             idGenerator: idGenerator,
           );

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final SyncOutboxWriter _outboxWriter;
  final SyncDeviceIdService _deviceIdService;
  final SyncRepositoryTransaction _syncTransaction;
  final TrackerActionEventRepository _actionEventRepository;
  static const _syncMapper = KazaSyncMapper();

  static const _prayerOrder = [
    PrayerName.fajr,
    PrayerName.dhuhr,
    PrayerName.asr,
    PrayerName.maghrib,
    PrayerName.isha,
  ];

  Future<KazaTracker?> _getKazaTrackerByPrayerName(String prayerName) {
    return (_database.select(_database.kazaTrackers)
          ..where((tracker) => tracker.prayerName.equals(prayerName)))
        .getSingleOrNull();
  }

  Future<KazaLog?> _getKazaLog({
    required String prayerName,
    required DateTime logDate,
  }) {
    return (_database.select(_database.kazaLogs)..where(
          (log) =>
              log.prayerName.equals(prayerName) & log.logDate.equals(logDate),
        ))
        .getSingleOrNull();
  }

  Future<KazaLog?> _getKazaLogById(String id) {
    return (_database.select(
      _database.kazaLogs,
    )..where((log) => log.id.equals(id))).getSingleOrNull();
  }

  Future<void> _enqueueTrackerUpsert(
    KazaTracker tracker, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.kazaTrackers,
      recordRemoteId: tracker.remoteId,
      payloadJson: _syncMapper.trackerToPayload(tracker),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueTrackerDelete(
    KazaTracker tracker, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.kazaTrackers,
      recordRemoteId: tracker.remoteId,
      payloadJson: _syncMapper.trackerToPayload(tracker),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueLogUpsert(KazaLog log, {required int baseVersion}) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.kazaLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _syncMapper.logToPayload(log),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueueLogDelete(KazaLog log, {required int baseVersion}) {
    return _outboxWriter.enqueueDelete(
      tableName: SyncTableNames.kazaLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _syncMapper.logToPayload(log),
      baseVersion: baseVersion,
    );
  }

  Future<void> ensureKazaTrackersExist() async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _database.select(_database.kazaTrackers).get();
      final existingNames = existing
          .map((tracker) => tracker.prayerName)
          .toSet();
      final now = DateTime.now().toUtc();

      for (final prayer in _prayerOrder) {
        if (existingNames.contains(prayer.value)) continue;

        await _database
            .into(_database.kazaTrackers)
            .insert(
              KazaTrackersCompanion.insert(
                id: _idGenerator.newId(),
                prayerName: prayer.value,
                syncStatus: const Value(SyncRecordStatuses.pending),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(deviceId),
              ),
            );

        final inserted = (await _getKazaTrackerByPrayerName(prayer.value))!;
        await _enqueueTrackerUpsert(inserted, baseVersion: 0);
      }
    });
  }

  Future<void> deleteKazaTracker({required String prayerName}) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _syncTransaction.runSyncWrite(() async {
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      if (tracker == null || tracker.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final deleted = tracker.copyWith(
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: now,
        deletedAt: Value(now),
        version: tracker.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(deleted);
      await _enqueueTrackerDelete(deleted, baseVersion: tracker.version);
    });
  }

  Future<void> deleteKazaLog({
    required String prayerName,
    required DateTime date,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _syncTransaction.runSyncWrite(() async {
      final log = await _getKazaLog(prayerName: prayerName, logDate: logDate);
      if (log == null || log.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final deleted = log.copyWith(
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: now,
        deletedAt: Value(now),
        version: log.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database.into(_database.kazaLogs).insertOnConflictUpdate(deleted);
      await _enqueueLogDelete(deleted, baseVersion: log.version);
    });
  }

  Stream<List<KazaTracker>> watchKazaTrackers() {
    return (_database.select(
      _database.kazaTrackers,
    )..where((tracker) => tracker.deletedAt.isNull())).watch();
  }

  Stream<List<KazaLog>> watchKazaLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    return (_database.select(
          _database.kazaLogs,
        )..where((log) => log.logDate.equals(logDate) & log.deletedAt.isNull()))
        .watch();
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
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final clamped = count < 0 ? 0 : count;
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    KazaTracker? trackerBefore;
    DateTime? changedAt;

    await _syncTransaction.runSyncWrite(() async {
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      if (tracker == null ||
          tracker.deletedAt != null ||
          tracker.pendingCount == clamped) {
        return;
      }

      final now = DateTime.now().toUtc();
      final updated = tracker.copyWith(
        pendingCount: clamped,
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: now,
        version: tracker.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(updated);
      await _enqueueTrackerUpsert(updated, baseVersion: tracker.version);
      trackerBefore = tracker;
      changedAt = now;
    });

    final tracker = trackerBefore;
    if (tracker == null || changedAt == null) return;

    await _recordKazaAction(
      tracker: tracker,
      prayerName: prayerName,
      actionType: clamped > tracker.pendingCount
          ? SmartActionType.incremented
          : SmartActionType.decremented,
      source: source,
      actionAt: actionAt ?? changedAt!,
      valueBefore: tracker.pendingCount,
      valueAfter: clamped,
      operation: 'pending_count_adjusted',
    );
  }

  Future<void> setDailyTarget({
    required String prayerName,
    required int? dailyTarget,
  }) async {
    final target = dailyTarget != null && dailyTarget <= 0 ? null : dailyTarget;
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _syncTransaction.runSyncWrite(() async {
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      if (tracker == null ||
          tracker.deletedAt != null ||
          tracker.dailyTarget == target) {
        return;
      }

      final now = DateTime.now().toUtc();
      final updated = tracker.copyWith(
        dailyTarget: Value(target),
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: now,
        version: tracker.version + 1,
        sourceDeviceId: Value(deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(updated);
      await _enqueueTrackerUpsert(updated, baseVersion: tracker.version);
    });
  }

  Future<void> incrementKaza({
    required String prayerName,
    required DateTime date,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    KazaTracker? trackerBefore;
    KazaLog? logBefore;
    late String kazaLogId;
    DateTime? changedAt;

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existing = await _getKazaLog(
        prayerName: prayerName,
        logDate: logDate,
      );
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      kazaLogId = existing?.id ?? _idGenerator.newId();

      if (existing == null) {
        await _database
            .into(_database.kazaLogs)
            .insert(
              KazaLogsCompanion.insert(
                id: kazaLogId,
                prayerName: prayerName,
                logDate: logDate,
                count: const Value(1),
                loggedAt: Value(now),
                syncStatus: const Value(SyncRecordStatuses.pending),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(deviceId),
              ),
            );
        final inserted = (await _getKazaLogById(kazaLogId))!;
        await _enqueueLogUpsert(inserted, baseVersion: 0);
      } else {
        final updated = existing.copyWith(
          count: existing.count + 1,
          loggedAt: Value(now),
          syncStatus: SyncRecordStatuses.pending,
          updatedAt: now,
          deletedAt: const Value(null),
          version: existing.version + 1,
          sourceDeviceId: Value(deviceId),
        );
        await _database
            .into(_database.kazaLogs)
            .insertOnConflictUpdate(updated);
        await _enqueueLogUpsert(updated, baseVersion: existing.version);
      }

      if (tracker != null &&
          tracker.deletedAt == null &&
          tracker.pendingCount > 0) {
        final updatedTracker = tracker.copyWith(
          pendingCount: tracker.pendingCount - 1,
          completedCount: tracker.completedCount + 1,
          syncStatus: SyncRecordStatuses.pending,
          updatedAt: now,
          version: tracker.version + 1,
          sourceDeviceId: Value(deviceId),
        );
        await _database
            .into(_database.kazaTrackers)
            .insertOnConflictUpdate(updatedTracker);
        await _enqueueTrackerUpsert(
          updatedTracker,
          baseVersion: tracker.version,
        );
      }

      trackerBefore = tracker;
      logBefore = existing;
      changedAt = now;
    });

    await _recordKazaAction(
      tracker: trackerBefore,
      prayerName: prayerName,
      actionType: SmartActionType.completed,
      source: source,
      actionAt: actionAt ?? changedAt!,
      valueBefore: logBefore?.count ?? 0,
      valueAfter: (logBefore?.count ?? 0) + 1,
      operation: 'kaza_completed',
      kazaLogId: kazaLogId,
    );
  }

  Future<void> decrementKaza({
    required String prayerName,
    required DateTime date,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final deviceId = await _deviceIdService.getOrCreateDeviceId();
    KazaTracker? trackerBefore;
    KazaLog? logBefore;
    DateTime? changedAt;

    await _syncTransaction.runSyncWrite(() async {
      final existing = await _getKazaLog(
        prayerName: prayerName,
        logDate: logDate,
      );

      if (existing == null ||
          existing.deletedAt != null ||
          existing.count <= 0) {
        return;
      }

      final now = DateTime.now().toUtc();
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      final updatedLog = existing.copyWith(
        count: existing.count - 1,
        loggedAt: Value(now),
        syncStatus: SyncRecordStatuses.pending,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(deviceId),
      );
      await _database
          .into(_database.kazaLogs)
          .insertOnConflictUpdate(updatedLog);
      await _enqueueLogUpsert(updatedLog, baseVersion: existing.version);

      if (tracker != null && tracker.deletedAt == null) {
        final newCompleted = tracker.completedCount > 0
            ? tracker.completedCount - 1
            : 0;
        final updatedTracker = tracker.copyWith(
          pendingCount: tracker.pendingCount + 1,
          completedCount: newCompleted,
          syncStatus: SyncRecordStatuses.pending,
          updatedAt: now,
          version: tracker.version + 1,
          sourceDeviceId: Value(deviceId),
        );
        await _database
            .into(_database.kazaTrackers)
            .insertOnConflictUpdate(updatedTracker);
        await _enqueueTrackerUpsert(
          updatedTracker,
          baseVersion: tracker.version,
        );
      }

      trackerBefore = tracker;
      logBefore = existing;
      changedAt = now;
    });

    final existing = logBefore;
    if (existing == null || changedAt == null) return;

    await _recordKazaAction(
      tracker: trackerBefore,
      prayerName: prayerName,
      actionType: SmartActionType.uncompleted,
      source: source,
      actionAt: actionAt ?? changedAt!,
      valueBefore: existing.count,
      valueAfter: existing.count - 1,
      operation: 'kaza_completion_adjusted',
      kazaLogId: existing.id,
    );
  }

  Future<void> _recordKazaAction({
    required KazaTracker? tracker,
    required String prayerName,
    required SmartActionType actionType,
    required SmartEventSource source,
    required DateTime actionAt,
    required int valueBefore,
    required int valueAfter,
    required String operation,
    String? kazaLogId,
  }) {
    return _actionEventRepository.recordAction(
      itemType: SmartItemType.kaza,
      itemId: tracker?.id,
      actionType: actionType,
      actionAt: actionAt,
      relatedPrayer: prayerName,
      valueDelta: (valueAfter - valueBefore).toDouble(),
      valueBefore: valueBefore.toDouble(),
      valueAfter: valueAfter.toDouble(),
      source: source,
      metadataJson: jsonEncode({
        'operation': operation,
        'kazaLogId': ?kazaLogId,
      }),
    );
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
