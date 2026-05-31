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
import '../domain/prayer_window_resolver.dart';
import 'prayer_time_models.dart';
import 'sync/prayer_sync_mapper.dart';

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return PrayerRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(SyncMetadataDao(database)),
  );
});

class PrayerRepository {
  PrayerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    required SyncOutboxWriter outboxWriter,
    required SyncDeviceIdService deviceIdService,
    TrackerActionEventRepository? actionEventRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _outboxWriter = outboxWriter,
       _deviceIdService = deviceIdService,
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
  static const _syncMapper = PrayerSyncMapper();

  Future<void> _enqueuePrayerLogUpsert(
    PrayerLog log, {
    required int baseVersion,
  }) {
    return _outboxWriter.enqueueUpsert(
      tableName: SyncTableNames.prayerLogs,
      recordRemoteId: log.remoteId,
      payloadJson: _syncMapper.toPayload(log),
      baseVersion: baseVersion,
    );
  }

  PrayerLog _withPendingSyncMetadata(
    PrayerLog log, {
    required DateTime now,
    required int version,
    required String deviceId,
  }) {
    return log.copyWith(
      syncStatus: SyncRecordStatuses.pending,
      updatedAt: now,
      version: version,
      sourceDeviceId: Value(deviceId),
    );
  }

  Future<void> _writePrayerLogUpsert(
    PrayerLog log, {
    required int baseVersion,
  }) async {
    await _database.into(_database.prayerLogs).insertOnConflictUpdate(log);
    await _enqueuePrayerLogUpsert(log, baseVersion: baseVersion);
  }

  Future<_PrayerLogMutation?> _updatePrayerLogAndEnqueue({
    required String prayerLogId,
    required PrayerLog? Function(PrayerLog existing, DateTime now) update,
  }) async {
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    return _syncTransaction.runSyncWrite(() async {
      final existing = await _getPrayerLog(prayerLogId);
      if (existing == null || existing.deletedAt != null) return null;

      final now = DateTime.now().toUtc();
      final changed = update(existing, now);
      if (changed == null) return null;

      final updated = _withPendingSyncMetadata(
        changed,
        now: now,
        version: existing.version + 1,
        deviceId: deviceId,
      );
      await _writePrayerLogUpsert(updated, baseVersion: existing.version);

      return _PrayerLogMutation(previous: existing, updated: updated);
    });
  }

  Stream<List<PrayerDefinition>> watchPrayerDefinitions() {
    final query = _database.select(_database.prayerDefinitions)
      ..where((definition) => definition.isActive.equals(true))
      ..orderBy([(definition) => OrderingTerm.asc(definition.displayOrder)]);

    return query.watch();
  }

  Stream<List<PrayerLog>> watchPrayerLogsForDate(DateTime date) {
    final prayerDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.prayerLogs)
      ..where((log) => log.prayerDate.equals(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.watch();
  }

  Future<List<PrayerLog>> getPrayerLogsForDate(DateTime date) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.prayerLogs)
      ..where((log) => log.prayerDate.equals(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.get();
  }

  Future<void> ensurePrayerLogsForDate(
    DateTime date, {
    bool jumuahTrackingEnabled = false,
  }) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final deviceId = await _deviceIdService.getOrCreateDeviceId();

    await _syncTransaction.runSyncWrite(() async {
      final definitions = await (_database.select(
        _database.prayerDefinitions,
      )..where((definition) => definition.isActive.equals(true))).get();
      final existingLogs = await getPrayerLogsForDate(prayerDate);
      final existingByName = {
        for (final log in existingLogs) log.prayerName: log,
      };
      final now = DateTime.now().toUtc();

      for (final definition in definitions) {
        final shouldUseJumuah =
            jumuahTrackingEnabled &&
            prayerDate.weekday == DateTime.friday &&
            definition.prayerName == PrayerName.dhuhr.value;
        final existingLog = existingByName[definition.prayerName];

        if (existingLog != null) {
          if (existingLog.isJumuah != shouldUseJumuah) {
            final updated = _withPendingSyncMetadata(
              existingLog.copyWith(
                fardRakat: shouldUseJumuah ? 2 : definition.fardRakat,
                fardStatus: FardStatus.notMarked.value,
                punctualityStatus: PunctualityStatus.notApplicable.value,
                jamaatStatus: JamaatStatus.notApplicable.value,
                sunnahBeforeRakat: shouldUseJumuah
                    ? 4
                    : definition.sunnahBeforeRakat,
                sunnahBeforeStatus:
                    (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                    ? SunnahStatus.notApplicable.value
                    : SunnahStatus.notMarked.value,
                sunnahAfterRakat: shouldUseJumuah
                    ? 4
                    : definition.sunnahAfterRakat,
                sunnahAfterStatus:
                    (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
                    ? SunnahStatus.notApplicable.value
                    : SunnahStatus.notMarked.value,
                witrRakat: shouldUseJumuah ? 0 : definition.witrRakat,
                witrStatus: shouldUseJumuah || !definition.hasWitr
                    ? WitrStatus.notApplicable.value
                    : WitrStatus.notMarked.value,
                isJumuah: shouldUseJumuah,
                jumuahStatus: JumuahStatus.notMarked.value,
              ),
              now: now,
              version: existingLog.version + 1,
              deviceId: deviceId,
            );
            await _writePrayerLogUpsert(
              updated,
              baseVersion: existingLog.version,
            );
          }
          continue;
        }

        final id = _idGenerator.newId();
        await _database
            .into(_database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: id,
                prayerDate: prayerDate,
                prayerName: definition.prayerName,
                fardRakat: shouldUseJumuah ? 2 : definition.fardRakat,
                sunnahBeforeRakat: Value(
                  shouldUseJumuah ? 4 : definition.sunnahBeforeRakat,
                ),
                sunnahBeforeStatus: Value(
                  (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                      ? SunnahStatus.notApplicable.value
                      : SunnahStatus.notMarked.value,
                ),
                sunnahAfterRakat: Value(
                  shouldUseJumuah ? 4 : definition.sunnahAfterRakat,
                ),
                sunnahAfterStatus: Value(
                  (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
                      ? SunnahStatus.notApplicable.value
                      : SunnahStatus.notMarked.value,
                ),
                witrRakat: Value(shouldUseJumuah ? 0 : definition.witrRakat),
                witrStatus: Value(
                  !shouldUseJumuah && definition.hasWitr
                      ? WitrStatus.notMarked.value
                      : WitrStatus.notApplicable.value,
                ),
                isJumuah: Value(shouldUseJumuah),
                jumuahStatus: Value(JumuahStatus.notMarked.value),
                syncStatus: const Value(SyncRecordStatuses.pending),
                createdAt: Value(now),
                updatedAt: Value(now),
                sourceDeviceId: Value(deviceId),
              ),
            );
        final created = (await _getPrayerLog(id))!;
        await _enqueuePrayerLogUpsert(created, baseVersion: 0);
      }
    });
  }

  Future<void> updateFardStatus({
    required String prayerLogId,
    required FardStatus fardStatus,
    PunctualityStatus? punctualityStatus,
    JamaatStatus? jamaatStatus,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final resolvedPunctuality =
        punctualityStatus?.value ?? PunctualityStatus.notApplicable.value;
    final resolvedJamaat =
        jamaatStatus?.value ?? JamaatStatus.notApplicable.value;
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, now) {
        if (existing.fardStatus == fardStatus.value &&
            existing.punctualityStatus == resolvedPunctuality &&
            existing.jamaatStatus == resolvedJamaat) {
          return null;
        }
        return existing.copyWith(
          fardStatus: fardStatus.value,
          punctualityStatus: resolvedPunctuality,
          jamaatStatus: resolvedJamaat,
          loggedAt: Value(now),
          completedAt: Value(_isCompletedFardStatus(fardStatus) ? now : null),
        );
      },
    );
    if (mutation == null) return;
    await _recordPrayerAction(
      log: mutation.previous,
      actionType: _actionTypeForFardStatus(
        fardStatus,
        punctualityStatus: punctualityStatus,
      ),
      source: source,
      actionAt: actionAt ?? mutation.updated.updatedAt,
      part: 'fard',
    );
  }

  Future<void> markElapsedPendingPrayerPartsMissed({
    required DateTime date,
    required DailyPrayerTimes times,
    DailyPrayerTimes? tomorrowTimes,
    required DateTime now,
  }) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    if (AppDateUtils.dateOnly(now).isBefore(prayerDate)) return;

    final windows = const PrayerWindowResolver()
        .resolveWindows(times, tomorrowTimes)
        .where(
          (window) =>
              window.isFard &&
              (window.type != PrayerWindowType.isha || tomorrowTimes != null) &&
              !now.isBefore(window.endTime),
        );
    final elapsedPrayerNames = windows
        .map((window) => window.type.name)
        .toSet();
    if (elapsedPrayerNames.isEmpty) return;

    final currentLogs = await getPrayerLogsForDate(prayerDate);
    final elapsedLogs = currentLogs.where(
      (log) => elapsedPrayerNames.contains(log.prayerName),
    );

    final updatedAt = DateTime.now();
    final autoMissedLogs = <PrayerLog>[];
    await _database.batch((batch) {
      for (final log in elapsedLogs) {
        final companion = _missedCompanionForElapsedPendingParts(
          log,
          updatedAt,
        );
        if (companion == null) continue;
        if ((!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) ||
            (log.isJumuah &&
                log.jumuahStatus == JumuahStatus.notMarked.value)) {
          autoMissedLogs.add(log);
        }

        batch.update(
          _database.prayerLogs,
          companion,
          where: (row) => row.id.equals(log.id),
        );
      }
    });
    for (final log in autoMissedLogs) {
      await _recordPrayerAction(
        log: log,
        actionType: SmartActionType.markedMissed,
        source: SmartEventSource.autoSync,
        actionAt: now,
        part: log.isJumuah ? 'jumuah' : 'fard',
      );
    }
  }

  PrayerLogsCompanion? _missedCompanionForElapsedPendingParts(
    PrayerLog log,
    DateTime updatedAt,
  ) {
    var hasUpdate = false;

    var fardStatus = const Value<String>.absent();
    var punctualityStatus = const Value<String>.absent();
    var jamaatStatus = const Value<String>.absent();
    var jumuahStatus = const Value<String>.absent();
    var completedAt = const Value<DateTime?>.absent();
    if (!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) {
      hasUpdate = true;
      fardStatus = Value(FardStatus.missed.value);
      punctualityStatus = Value(PunctualityStatus.notApplicable.value);
      jamaatStatus = Value(JamaatStatus.notApplicable.value);
      completedAt = const Value(null);
    }
    if (log.isJumuah && log.jumuahStatus == JumuahStatus.notMarked.value) {
      hasUpdate = true;
      jumuahStatus = Value(JumuahStatus.missed.value);
      completedAt = const Value(null);
    }

    var sunnahBeforeStatus = const Value<String>.absent();
    if (log.sunnahBeforeRakat > 0 &&
        log.sunnahBeforeStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      sunnahBeforeStatus = Value(SunnahStatus.missed.value);
    }

    var sunnahAfterStatus = const Value<String>.absent();
    if (log.sunnahAfterRakat > 0 &&
        log.sunnahAfterStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      sunnahAfterStatus = Value(SunnahStatus.missed.value);
    }

    var witrStatus = const Value<String>.absent();
    if (log.witrRakat > 0 && log.witrStatus == WitrStatus.notMarked.value) {
      hasUpdate = true;
      witrStatus = Value(WitrStatus.missed.value);
    }

    if (!hasUpdate) return null;
    return PrayerLogsCompanion(
      fardStatus: fardStatus,
      punctualityStatus: punctualityStatus,
      jamaatStatus: jamaatStatus,
      jumuahStatus: jumuahStatus,
      completedAt: completedAt,
      sunnahBeforeStatus: sunnahBeforeStatus,
      sunnahAfterStatus: sunnahAfterStatus,
      witrStatus: witrStatus,
      loggedAt: Value(updatedAt),
      syncStatus: const Value('pending'),
      updatedAt: Value(updatedAt),
    );
  }

  Future<void> updateSunnahBeforeStatus({
    required String prayerLogId,
    required SunnahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, now) {
        if (existing.sunnahBeforeStatus == status.value) return null;
        return existing.copyWith(
          sunnahBeforeStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
    if (mutation == null) return;
    await _recordSunnahActionIfTracked(
      log: mutation.previous,
      previousStatus: mutation.previous.sunnahBeforeStatus,
      status: status,
      source: source,
      actionAt: actionAt ?? mutation.updated.updatedAt,
      part: 'sunnah_before',
    );
  }

  Future<void> updateSunnahAfterStatus({
    required String prayerLogId,
    required SunnahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, now) {
        if (existing.sunnahAfterStatus == status.value) return null;
        return existing.copyWith(
          sunnahAfterStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
    if (mutation == null) return;
    await _recordSunnahActionIfTracked(
      log: mutation.previous,
      previousStatus: mutation.previous.sunnahAfterStatus,
      status: status,
      source: source,
      actionAt: actionAt ?? mutation.updated.updatedAt,
      part: 'sunnah_after',
    );
  }

  Future<void> updateWitrStatus({
    required String prayerLogId,
    required WitrStatus status,
  }) async {
    await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, now) {
        if (existing.witrStatus == status.value) return null;
        return existing.copyWith(
          witrStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
  }

  Future<void> updateNote({
    required String prayerLogId,
    required String? note,
  }) async {
    final trimmedNote = note?.trim();
    final normalizedNote = trimmedNote == null || trimmedNote.isEmpty
        ? null
        : trimmedNote;

    await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, _) {
        if (existing.note == normalizedNote) return null;
        return existing.copyWith(note: Value(normalizedNote));
      },
    );
  }

  Future<void> updateJumuahStatus({
    required String prayerLogId,
    required JumuahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      update: (existing, now) {
        if (existing.jumuahStatus == status.value) return null;
        return existing.copyWith(
          jumuahStatus: status.value,
          fardStatus: FardStatus.notMarked.value,
          punctualityStatus: PunctualityStatus.notApplicable.value,
          jamaatStatus: JamaatStatus.notApplicable.value,
          loggedAt: Value(now),
          completedAt: Value(_isCompletedJumuahStatus(status) ? now : null),
        );
      },
    );
    if (mutation == null) return;
    await _recordPrayerAction(
      log: mutation.previous,
      actionType: _actionTypeForJumuahStatus(status),
      source: source,
      actionAt: actionAt ?? mutation.updated.updatedAt,
      part: 'jumuah',
    );
  }

  Future<PrayerLog?> _getPrayerLog(String id) {
    return (_database.select(
      _database.prayerLogs,
    )..where((log) => log.id.equals(id))).getSingleOrNull();
  }

  Future<void> _recordSunnahActionIfTracked({
    required PrayerLog log,
    required String previousStatus,
    required SunnahStatus status,
    required SmartEventSource source,
    required DateTime actionAt,
    required String part,
  }) {
    if (status != SunnahStatus.prayed &&
        !(previousStatus == SunnahStatus.prayed.value &&
            status == SunnahStatus.notMarked)) {
      return Future.value();
    }
    return _recordPrayerAction(
      log: log,
      actionType: status == SunnahStatus.prayed
          ? SmartActionType.completed
          : SmartActionType.uncompleted,
      source: source,
      actionAt: actionAt,
      part: part,
    );
  }

  Future<void> _recordPrayerAction({
    required PrayerLog log,
    required SmartActionType actionType,
    required SmartEventSource source,
    required DateTime actionAt,
    required String part,
  }) {
    return _actionEventRepository.recordAction(
      userId: log.userId,
      itemType: SmartItemType.prayer,
      itemId: log.id,
      actionType: actionType,
      actionAt: actionAt,
      relatedPrayer: log.prayerName,
      source: source,
      metadataJson: jsonEncode({'part': part}),
    );
  }
}

SmartActionType _actionTypeForFardStatus(
  FardStatus status, {
  PunctualityStatus? punctualityStatus,
}) {
  if (status == FardStatus.prayed &&
      punctualityStatus == PunctualityStatus.lateWithinTime) {
    return SmartActionType.markedLate;
  }
  return switch (status) {
    FardStatus.prayed => SmartActionType.markedPrayed,
    FardStatus.missed => SmartActionType.markedMissed,
    FardStatus.kaza => SmartActionType.markedKaza,
    FardStatus.excused => SmartActionType.skipped,
    FardStatus.notMarked => SmartActionType.uncompleted,
  };
}

SmartActionType _actionTypeForJumuahStatus(JumuahStatus status) {
  return switch (status) {
    JumuahStatus.prayedJumuah ||
    JumuahStatus.prayedDhuhrInstead => SmartActionType.markedPrayed,
    JumuahStatus.missed => SmartActionType.markedMissed,
    JumuahStatus.excused => SmartActionType.skipped,
    JumuahStatus.notMarked => SmartActionType.uncompleted,
  };
}

bool _isCompletedFardStatus(FardStatus status) {
  return status == FardStatus.prayed ||
      status == FardStatus.kaza ||
      status == FardStatus.excused;
}

bool _isCompletedJumuahStatus(JumuahStatus status) {
  return status == JumuahStatus.prayedJumuah ||
      status == JumuahStatus.prayedDhuhrInstead ||
      status == JumuahStatus.excused;
}

class _PrayerLogMutation {
  const _PrayerLogMutation({required this.previous, required this.updated});

  final PrayerLog previous;
  final PrayerLog updated;
}
