import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/sync/domain/sync_table_names.dart';
import '../../../../core/sync/domain/sync_local_delta.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_device_id_service.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../../core/sync/sync_outbox_dao.dart';
import '../../../core/sync/sync_outbox_writer.dart';
import '../../../core/sync/sync_repository_transaction.dart';
import '../../../core/sync/sync_write_identity.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/tracker_edit_date_policy.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';
import '../../tracker/data/tracker_action_event_repository.dart';
import 'sync/kaza_sync_mapper.dart';
import 'sync/prayer_sync_mapper.dart';

final kazaRepositoryProvider = Provider<KazaRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return KazaRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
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

final kazaLogsForMonthProvider = StreamProvider.family<List<KazaLog>, DateTime>(
  (ref, date) {
    return ref.watch(kazaRepositoryProvider).watchKazaLogsForMonth(date);
  },
);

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
    required this.monthlyLogs,
    required this.lifetime,
  });

  final List<PrayerLog> selectedDateLogs;
  final KazaPeriodStats daily;
  final KazaPeriodStats weekly;
  final KazaPeriodStats monthly;
  final List<PrayerLog> monthlyLogs;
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
    Future<String?> Function()? currentUserIdReader,
    TrackerActionEventRepository? actionEventRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _outboxWriter =
           outboxWriter ?? SyncOutboxWriter(SyncOutboxDao(database)),
       _deviceIdService =
           deviceIdService ?? SyncDeviceIdService(SyncMetadataDao(database)),
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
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
  final Future<String?> Function() _currentUserIdReader;
  final bool _requiresAttachedUserForSync;
  final SyncRepositoryTransaction _syncTransaction;
  final TrackerActionEventRepository _actionEventRepository;
  static const _syncMapper = KazaSyncMapper();
  static const _prayerSyncMapper = PrayerSyncMapper();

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
              log.prayerName.equals(prayerName) &
              log.logDate.equalsValue(logDate),
        ))
        .getSingleOrNull();
  }

  Future<KazaLog?> _getKazaLogById(String id) {
    return (_database.select(
      _database.kazaLogs,
    )..where((log) => log.id.equals(id))).getSingleOrNull();
  }

  /// [previous] is the row before a user edit: its counter changes go with
  /// the operation so a sync conflict adds them to the other phone's values
  /// (`SyncConflictResolver`). Derived writes (the month-end move of missed
  /// prayers, which every phone computes the same) pass none.
  Future<void> _enqueueTrackerUpsert(
    KazaTracker tracker, {
    required int baseVersion,
    KazaTracker? previous,
  }) {
    final payload = _syncMapper.trackerToPayload(tracker);
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.kazaTrackers,
      recordRemoteId: tracker.remoteId,
      payloadJson: previous == null
          ? payload
          : SyncLocalDelta.attach(payload, {
              'pending_count': tracker.pendingCount - previous.pendingCount,
              'completed_count':
                  tracker.completedCount - previous.completedCount,
              if (tracker.dailyTarget != previous.dailyTarget)
                'daily_target': tracker.dailyTarget,
            }),
      baseVersion: baseVersion,
    );
  }

  Future<void> _enqueuePrayerLogUpsert(
    PrayerLog log, {
    required int baseVersion,
    List<String>? changedFields,
  }) {
    final payload = _prayerSyncMapper.toPayload(log);

    if (changedFields != null && changedFields.isNotEmpty) {
      payload['changedFields'] = changedFields;
    }

    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.prayerLogs,
      recordRemoteId: log.remoteId,
      payloadJson: payload,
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

  /// [countBefore] is the day's count before a user edit (0 for a new log).
  Future<void> _enqueueLogUpsert(
    KazaLog log, {
    required int baseVersion,
    required int countBefore,
  }) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.kazaLogs,
      recordRemoteId: log.remoteId,
      payloadJson: SyncLocalDelta.attach(_syncMapper.logToPayload(log), {
        'count': log.count - countBefore,
      }),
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

  Future<SyncWriteIdentity> _syncIdentity({
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) {
    return resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: intent,
    );
  }

  Future<void> ensureKazaTrackersExist() async {
    final baseIdentity = await _syncIdentity(
      intent: SyncWriteIntent.systemGenerated,
    );
    final identityToUse = SyncWriteIdentity(
      userId: baseIdentity.userId,
      deviceId: baseIdentity.deviceId,
      shouldEnqueueSync: false,
    );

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
                userId: Value(identityToUse.userId),
                prayerName: prayer.value,
                syncStatus: Value(identityToUse.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(identityToUse.deviceId),
              ),
            );

        final inserted = (await _getKazaTrackerByPrayerName(prayer.value))!;
        if (identityToUse.shouldEnqueueSync) {
          await _enqueueTrackerUpsert(inserted, baseVersion: 0);
        }
      }
    });

    // Trackers must exist before old missed prayers are transferred and archived.
    await _runMonthEndSweep();
  }

  Future<void> deleteKazaTracker({required String prayerName}) async {
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      if (tracker == null || tracker.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final deleted = tracker.copyWith(
        userId: Value(tracker.userId ?? syncIdentity.userId),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: Value(now),
        version: tracker.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerDelete(
          deleted,
          baseVersion: _baseVersionForLocalKazaRow(tracker),
        );
      }
    });
  }

  Future<void> deleteKazaLog({
    required String prayerName,
    required DateTime date,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final log = await _getKazaLog(prayerName: prayerName, logDate: logDate);
      if (log == null || log.deletedAt != null) return;

      final now = DateTime.now().toUtc();
      final deleted = log.copyWith(
        userId: Value(log.userId ?? syncIdentity.userId),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        deletedAt: Value(now),
        version: log.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database.into(_database.kazaLogs).insertOnConflictUpdate(deleted);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueLogDelete(
          deleted,
          baseVersion: _baseVersionForLocalKazaRow(log),
        );
      }
    });
  }

  Stream<List<KazaTracker>> watchKazaTrackers() {
    return (_database.select(
      _database.kazaTrackers,
    )..where((tracker) => tracker.deletedAt.isNull())).watch();
  }

  Stream<List<KazaLog>> watchKazaLogsForDate(DateTime date) {
    final logDate = AppDateUtils.dateOnly(date);
    return (_database.select(_database.kazaLogs)..where(
          (log) => log.logDate.equalsValue(logDate) & log.deletedAt.isNull(),
        ))
        .watch();
  }

  Stream<List<KazaLog>> watchKazaLogsForMonth(DateTime date) {
    final monthStart = DateTime(date.year, date.month);
    final monthEnd = DateTime(date.year, date.month + 1);
    return (_database.select(_database.kazaLogs)..where(
          (log) =>
              log.logDate.isBiggerOrEqualCalendarDayValue(monthStart) &
              log.logDate.isSmallerThanCalendarDayValue(monthEnd) &
              log.deletedAt.isNull(),
        ))
        .watch();
  }

  Stream<KazaDashboardData> watchKazaDashboard(DateTime selectedDate) {
    return (_database.select(_database.prayerLogs)
          ..where((l) => l.isArchived.equals(false) & l.deletedAt.isNull()))
        .watch()
        .map((logs) {
          final date = AppDateUtils.dateOnly(selectedDate);
          final kazaLogs = logs.where(_isKazaRelevantPrayerLog).toList()
            ..sort((a, b) {
              final dateCompare = a.prayerDate.compareTo(b.prayerDate);
              if (dateCompare != 0) return dateCompare;
              return _prayerOrderIndex(
                a.prayerName,
              ).compareTo(_prayerOrderIndex(b.prayerName));
            });

          final selectedLogs = logs
              .where(
                (log) =>
                    AppDateUtils.isSameDate(log.prayerDate, date) &&
                    !log.isJumuah,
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
            monthlyLogs: kazaLogs
                .where(
                  (log) =>
                      !log.prayerDate.isBefore(monthStart) &&
                      log.prayerDate.isBefore(monthEnd),
                )
                .toList(),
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
    final syncIdentity = await _syncIdentity();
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
        userId: Value(tracker.userId ?? syncIdentity.userId),
        pendingCount: clamped,
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: tracker.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerUpsert(
          updated,
          baseVersion: _baseVersionForLocalKazaRow(tracker),
          previous: tracker,
        );
      }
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
    final syncIdentity = await _syncIdentity();

    await _syncTransaction.runSyncWrite(() async {
      final tracker = await _getKazaTrackerByPrayerName(prayerName);
      if (tracker == null ||
          tracker.deletedAt != null ||
          tracker.dailyTarget == target) {
        return;
      }

      final now = DateTime.now().toUtc();
      final updated = tracker.copyWith(
        userId: Value(tracker.userId ?? syncIdentity.userId),
        dailyTarget: Value(target),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: tracker.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );

      await _database
          .into(_database.kazaTrackers)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueTrackerUpsert(
          updated,
          baseVersion: _baseVersionForLocalKazaRow(tracker),
          previous: tracker,
        );
      }
    });
  }

  Future<void> incrementKaza({
    required String prayerName,
    required DateTime date,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final syncIdentity = await _syncIdentity();
    KazaTracker? trackerBefore;
    KazaLog? logBefore;
    String? kazaLogId;
    DateTime? changedAt;

    await _syncTransaction.runSyncWrite(() async {
      final now = DateTime.now().toUtc();
      final existing = await _getKazaLog(
        prayerName: prayerName,
        logDate: logDate,
      );
      final tracker = await _getKazaTrackerByPrayerName(prayerName);

      if (tracker == null ||
          tracker.deletedAt != null ||
          tracker.pendingCount <= 0) {
        return;
      }

      final logId = existing?.id ?? _idGenerator.newId();
      kazaLogId = logId;

      if (existing == null) {
        await _database
            .into(_database.kazaLogs)
            .insert(
              KazaLogsCompanion.insert(
                id: logId,
                userId: Value(syncIdentity.userId),
                prayerName: prayerName,
                logDate: logDate,
                count: const Value(1),
                loggedAt: Value(now),
                syncStatus: Value(syncIdentity.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                version: const Value(1),
                sourceDeviceId: Value(syncIdentity.deviceId),
              ),
            );
        final inserted = (await _getKazaLogById(logId))!;
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueLogUpsert(inserted, baseVersion: 0, countBefore: 0);
        }
      } else {
        final updated = existing.copyWith(
          userId: Value(existing.userId ?? syncIdentity.userId),
          count: existing.count + 1,
          loggedAt: Value(now),
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          deletedAt: const Value(null),
          version: existing.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await _database
            .into(_database.kazaLogs)
            .insertOnConflictUpdate(updated);
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueLogUpsert(
            updated,
            baseVersion: _baseVersionForLocalKazaRow(existing),
            countBefore: existing.count,
          );
        }
      }

      if (tracker.deletedAt == null && tracker.pendingCount > 0) {
        final updatedTracker = tracker.copyWith(
          userId: Value(tracker.userId ?? syncIdentity.userId),
          pendingCount: tracker.pendingCount - 1,
          completedCount: tracker.completedCount + 1,
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          version: tracker.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await _database
            .into(_database.kazaTrackers)
            .insertOnConflictUpdate(updatedTracker);
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueTrackerUpsert(
            updatedTracker,
            baseVersion: _baseVersionForLocalKazaRow(tracker),
            previous: tracker,
          );
        }
      }

      trackerBefore = tracker;
      logBefore = existing;
      changedAt = now;
    });

    final recordedLogId = kazaLogId;
    final recordedAt = changedAt;
    if (recordedLogId == null || recordedAt == null) return;

    await _recordKazaAction(
      tracker: trackerBefore,
      prayerName: prayerName,
      actionType: SmartActionType.completed,
      source: source,
      actionAt: actionAt ?? recordedAt,
      valueBefore: logBefore?.count ?? 0,
      valueAfter: (logBefore?.count ?? 0) + 1,
      operation: 'kaza_completed',
      kazaLogId: recordedLogId,
    );
  }

  Future<void> decrementKaza({
    required String prayerName,
    required DateTime date,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final logDate = AppDateUtils.dateOnly(date);
    final syncIdentity = await _syncIdentity();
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
        userId: Value(existing.userId ?? syncIdentity.userId),
        count: existing.count - 1,
        loggedAt: Value(now),
        syncStatus: syncIdentity.syncStatus,
        updatedAt: now,
        version: existing.version + 1,
        sourceDeviceId: Value(syncIdentity.deviceId),
      );
      await _database
          .into(_database.kazaLogs)
          .insertOnConflictUpdate(updatedLog);
      if (syncIdentity.shouldEnqueueSync) {
        await _enqueueLogUpsert(
          updatedLog,
          baseVersion: _baseVersionForLocalKazaRow(existing),
          countBefore: existing.count,
        );
      }

      if (tracker != null && tracker.deletedAt == null) {
        final newCompleted = tracker.completedCount > 0
            ? tracker.completedCount - 1
            : 0;
        final updatedTracker = tracker.copyWith(
          userId: Value(tracker.userId ?? syncIdentity.userId),
          pendingCount: tracker.pendingCount + 1,
          completedCount: newCompleted,
          syncStatus: syncIdentity.syncStatus,
          updatedAt: now,
          version: tracker.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );
        await _database
            .into(_database.kazaTrackers)
            .insertOnConflictUpdate(updatedTracker);
        if (syncIdentity.shouldEnqueueSync) {
          await _enqueueTrackerUpsert(
            updatedTracker,
            baseVersion: _baseVersionForLocalKazaRow(tracker),
            previous: tracker,
          );
        }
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
    return log.deletedAt == null &&
        (isMissedForKaza(log) || log.fardStatus == FardStatus.kaza.value);
  }

  /// A missed fard, or a missed Jumu'ah, which is made up as Dhuhr.
  static bool isMissedForKaza(PrayerLog log) {
    return log.isJumuah
        ? log.jumuahStatus == JumuahStatus.missed.value
        : log.fardStatus == FardStatus.missed.value;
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
    final remaining = logs.where(isMissedForKaza).length;
    return KazaPeriodStats(
      totalMissed: completed + remaining,
      completed: completed,
      remaining: remaining,
    );
  }

  static int _prayerOrderIndex(String prayerName) {
    return _prayerOrder.indexWhere((name) => name.value == prayerName);
  }

  Future<void> _runMonthEndSweep() async {
    final cutoff = monthEndSweepCutoff(DateTime.now());

    await _database.transaction(() async {
      // Missed prayers of earlier months that can no longer be edited. Days
      // still inside the 7-day edit window wait: a prayer marked "prayed"
      // later would otherwise stay counted as kaza. A missed Jumu'ah counts
      // as a Dhuhr kaza (the row's prayer name is dhuhr).
      final olderMissedLogs =
          await (_database.select(_database.prayerLogs)..where(
                (l) =>
                    l.prayerDate.isSmallerThanCalendarDayValue(cutoff) &
                    ((l.isJumuah.equals(false) &
                            l.fardStatus.equals(FardStatus.missed.value)) |
                        (l.isJumuah.equals(true) &
                            l.jumuahStatus.equals(JumuahStatus.missed.value))) &
                    l.isArchived.equals(false) &
                    l.deletedAt.isNull(),
              ))
              .get();

      if (olderMissedLogs.isEmpty) return;

      // Group by prayer name
      final Map<String, int> missedCounts = {};
      for (final log in olderMissedLogs) {
        missedCounts[log.prayerName] = (missedCounts[log.prayerName] ?? 0) + 1;
      }

      final syncIdentity = await _syncIdentity(
        intent: SyncWriteIntent.systemGenerated,
      );
      final nowUtc = DateTime.now().toUtc();

      // Update trackers
      for (final entry in missedCounts.entries) {
        final tracker =
            await (_database.select(_database.kazaTrackers)..where(
                  (t) => t.prayerName.equals(entry.key) & t.deletedAt.isNull(),
                ))
                .getSingleOrNull();

        if (tracker != null) {
          final updatedTracker = tracker.copyWith(
            pendingCount: tracker.pendingCount + entry.value,
            syncStatus: syncIdentity.syncStatus,
            updatedAt: nowUtc,
            version: tracker.version + 1,
            sourceDeviceId: Value(syncIdentity.deviceId),
          );

          await (_database.update(
            _database.kazaTrackers,
          )..where((t) => t.id.equals(tracker.id))).write(
            KazaTrackersCompanion(
              pendingCount: Value(updatedTracker.pendingCount),
              syncStatus: Value(updatedTracker.syncStatus),
              updatedAt: Value(updatedTracker.updatedAt),
              version: Value(updatedTracker.version),
              sourceDeviceId: Value(updatedTracker.sourceDeviceId),
            ),
          );

          if (syncIdentity.shouldEnqueueSync) {
            await _enqueueTrackerUpsert(
              updatedTracker,
              baseVersion: _baseVersionForLocalKazaRow(tracker),
            );
          }
        }
      }

      // Mark all these logs as archived
      for (final log in olderMissedLogs) {
        final updatedLog = log.copyWith(
          isArchived: true,
          syncStatus: syncIdentity.syncStatus,
          updatedAt: nowUtc,
          version: log.version + 1,
          sourceDeviceId: Value(syncIdentity.deviceId),
        );

        await (_database.update(
          _database.prayerLogs,
        )..where((l) => l.id.equals(log.id))).write(
          PrayerLogsCompanion(
            isArchived: const Value(true),
            syncStatus: Value(updatedLog.syncStatus),
            updatedAt: Value(updatedLog.updatedAt),
            version: Value(updatedLog.version),
            sourceDeviceId: Value(updatedLog.sourceDeviceId),
          ),
        );

        if (syncIdentity.shouldEnqueueSync) {
          await _enqueuePrayerLogUpsert(
            updatedLog,
            baseVersion: baseVersionForLocalOnlyRow(
              syncStatus: log.syncStatus,
              version: log.version,
            ),
            changedFields: const ['is_archived'],
          );
        }
      }
    });
  }
}

Future<String?> _noCurrentUserId() async => null;

int _baseVersionForLocalKazaRow(dynamic row) {
  return baseVersionForLocalOnlyRow(
    syncStatus: row.syncStatus as String,
    version: row.version as int,
  );
}

/// Missed prayers before this day move into the kaza balance: the start of
/// the current month, or the first day still editable when that is earlier
/// (in the first days of a month).
DateTime monthEndSweepCutoff(DateTime now) {
  final firstOfMonth = DateTime(now.year, now.month, 1);
  final firstEditable = TrackerEditDatePolicy.earliestEditableDate(now);
  return firstEditable.isBefore(firstOfMonth) ? firstEditable : firstOfMonth;
}
