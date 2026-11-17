import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/sync/domain/sync_table_names.dart';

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
import '../../../core/analytics/meta_app_events.dart';
import '../../smart/data/smart_event_types.dart';
import '../../tracker/data/tracker_action_event_repository.dart';
import '../domain/prayer_window_resolver.dart';
import 'prayer_time_models.dart';
import 'sync/prayer_sync_mapper.dart';

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final metadataDao = SyncMetadataDao(database);
  return PrayerRepository(
    database: database,
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
    outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    deviceIdService: SyncDeviceIdService(metadataDao),
    currentUserIdReader: () =>
        metadataDao.getValue(SyncMetadataKeys.currentUserId),
    // Meta install-ad measurement: the first prayed mark of an install.
    onPrayedMark: () => ref.read(firstPrayerEventProvider).onPrayerMarked(),
  );
});

class PrayerRepository {
  PrayerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    required SyncOutboxWriter outboxWriter,
    required SyncDeviceIdService deviceIdService,
    Future<String?> Function()? currentUserIdReader,
    TrackerActionEventRepository? actionEventRepository,
    DateTime Function()? nowProvider,
    Future<void> Function()? onPrayedMark,
  }) : _database = database,
       _onPrayedMark = onPrayedMark,
       _idGenerator = idGenerator,
       _outboxWriter = outboxWriter,
       _deviceIdService = deviceIdService,
       _currentUserIdReader = currentUserIdReader ?? _noCurrentUserId,
       _requiresAttachedUserForSync = currentUserIdReader != null,
       _nowProvider = nowProvider ?? DateTime.now,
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
  final DateTime Function() _nowProvider;
  final SyncRepositoryTransaction _syncTransaction;
  final TrackerActionEventRepository _actionEventRepository;
  final Future<void> Function()? _onPrayedMark;
  static const _syncMapper = PrayerSyncMapper();

  /// Tells [_onPrayedMark] about a prayed / kaza mark; never fails a save.
  void _notifyPrayedMark() {
    final callback = _onPrayedMark;
    if (callback == null) return;
    unawaited(Future<void>(callback).catchError((Object _) {}));
  }

  /// Any prayer on this phone marked prayed or kaza (fard, Jumu'ah, sunnah
  /// or witr): the Meta first-prayer check at start-up.
  Future<bool> hasAnyPrayedMark() async {
    final prayed = FardStatus.prayed.value;
    final query = _database.select(_database.prayerLogs)
      ..where(
        (log) =>
            log.deletedAt.isNull() &
            (log.fardStatus.isIn([prayed, FardStatus.kaza.value]) |
                log.jumuahStatus.isIn([
                  JumuahStatus.prayedJumuah.value,
                  JumuahStatus.prayedDhuhrInstead.value,
                ]) |
                log.sunnahBeforeStatus.equals(prayed) |
                log.sunnahAfterStatus.equals(prayed) |
                log.witrStatus.equals(prayed)),
      )
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  /// Rakat counts used for Friday Dhuhr when Jumu'ah tracking is enabled.
  static const jumuahFardRakat = 2;
  static const jumuahSunnahBeforeRakat = 4;
  static const jumuahSunnahAfterRakat = 4;

  Future<void> _enqueuePrayerLogUpsert(
    PrayerLog log, {
    required int baseVersion,
    List<String>? changedFields,
  }) {
    final payload = _syncMapper.toPayload(log);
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

  List<String> _getChangedFields(PrayerLog existing, PrayerLog updated) {
    final changed = <String>[];
    if (existing.fardStatus != updated.fardStatus) {
      changed.add('fard_status');
    }
    if (existing.punctualityStatus != updated.punctualityStatus) {
      changed.add('punctuality_status');
    }
    if (existing.jamaatStatus != updated.jamaatStatus) {
      changed.add('jamaat_status');
    }
    if (existing.sunnahBeforeStatus != updated.sunnahBeforeStatus) {
      changed.add('sunnah_before_status');
    }
    if (existing.sunnahAfterStatus != updated.sunnahAfterStatus) {
      changed.add('sunnah_after_status');
    }
    if (existing.witrStatus != updated.witrStatus) {
      changed.add('witr_status');
    }
    if (existing.jumuahStatus != updated.jumuahStatus) {
      changed.add('jumuah_status');
    }
    if (existing.note != updated.note) {
      changed.add('note');
    }
    if (existing.loggedAt != updated.loggedAt) {
      changed.add('logged_at');
    }
    if (existing.completedAt != updated.completedAt) {
      changed.add('completed_at');
    }
    if (existing.isArchived != updated.isArchived) {
      changed.add('is_archived');
    }
    if (existing.deletedAt != updated.deletedAt) {
      changed.add('deleted_at');
    }
    return changed;
  }

  PrayerLog _withPendingSyncMetadata(
    PrayerLog log, {
    required DateTime now,
    required int version,
    required SyncWriteIdentity syncIdentity,
  }) {
    return log.copyWith(
      userId: Value(log.userId ?? syncIdentity.userId),
      syncStatus: syncIdentity.syncStatus,
      updatedAt: now,
      version: version,
      sourceDeviceId: Value(syncIdentity.deviceId),
    );
  }

  /// Metadata for a change the device makes by itself (auto-missed, the
  /// Jumu'ah switch). When it is not pushed, a synced row stays synced with
  /// its version: marking it local_only would make the user's next edit go
  /// out with base version 0, conflict on the server and be reverted.
  PrayerLog _withDeviceChangeMetadata(
    PrayerLog changed, {
    required PrayerLog original,
    required DateTime now,
    required SyncWriteIdentity syncIdentity,
  }) {
    if (!syncIdentity.shouldEnqueueSync &&
        original.syncStatus == SyncRecordStatuses.synced) {
      return changed.copyWith(
        userId: Value(original.userId ?? syncIdentity.userId),
        syncStatus: original.syncStatus,
        version: original.version,
        updatedAt: now,
      );
    }
    return _withPendingSyncMetadata(
      changed,
      now: now,
      version: original.version + 1,
      syncIdentity: syncIdentity,
    );
  }

  void _requirePrayerPageEditableDate(DateTime date) {
    TrackerEditDatePolicy.requireEditable(date, now: _nowProvider());
  }

  void _ensurePrayerDateIsNotFuture(DateTime rawDate) {
    final date = AppDateUtils.dateOnly(rawDate);
    final today = AppDateUtils.dateOnly(DateTime.now());

    if (date.isAfter(today)) {
      throw StateError('Future prayer logs are not allowed.');
    }
  }

  Future<_PrayerLogMutation?> _updatePrayerLogAndEnqueue({
    required String prayerLogId,
    required PrayerLog? Function(PrayerLog existing, DateTime now) update,
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final syncIdentity = await resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: SyncWriteIntent.userEdit,
    );

    return _syncTransaction.runSyncWrite(() async {
      final existing = await _getPrayerLog(prayerLogId);
      if (existing == null || existing.deletedAt != null) return null;

      if (enforcePrayerPageEditWindow) {
        _requirePrayerPageEditableDate(existing.prayerDate);
      }
      _ensurePrayerDateIsNotFuture(existing.prayerDate);

      final now = DateTime.now().toUtc();
      final changed = update(existing, now);
      if (changed == null) return null;

      final updated = _withPendingSyncMetadata(
        changed,
        now: now,
        version: existing.version + 1,
        syncIdentity: syncIdentity,
      );

      await _database
          .into(_database.prayerLogs)
          .insertOnConflictUpdate(updated);
      if (syncIdentity.shouldEnqueueSync) {
        final changedFields = _getChangedFields(existing, updated);
        await _enqueuePrayerLogUpsert(
          updated,
          baseVersion: _baseVersionForLocalRow(existing),
          changedFields: changedFields,
        );
      }

      return _PrayerLogMutation(previous: existing, updated: updated);
    });
  }

  Future<List<PrayerDefinition>> getActivePrayerDefinitions() {
    final query = _database.select(_database.prayerDefinitions)
      ..where((definition) => definition.isActive.equals(true))
      ..orderBy([(definition) => OrderingTerm.asc(definition.displayOrder)]);
    return query.get();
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
      ..where((log) => log.prayerDate.equalsValue(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.watch();
  }

  /// Non-deleted logs from [from] to [to] (calendar days, both included).
  Stream<List<PrayerLog>> watchPrayerLogsBetween(DateTime from, DateTime to) {
    final query = _database.select(_database.prayerLogs)
      ..where(
        (log) =>
            log.prayerDate.isBiggerOrEqualCalendarDayValue(
              AppDateUtils.dateOnly(from),
            ) &
            log.prayerDate.isSmallerOrEqualCalendarDayValue(
              AppDateUtils.dateOnly(to),
            ) &
            log.deletedAt.isNull(),
      );
    return query.watch();
  }

  Future<List<PrayerLog>> getPrayerLogsForDate(DateTime date) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.prayerLogs)
      ..where((log) => log.prayerDate.equalsValue(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.get();
  }

  /// The most recent day before [date] that has any (non-deleted) prayer
  /// log, or `null` when the user has no earlier logs at all.
  Future<DateTime?> latestPrayerLogDateBefore(DateTime date) async {
    final before = AppDateUtils.dateOnly(date);
    final latest = _database.prayerLogs.prayerDate.max();
    final query = _database.selectOnly(_database.prayerLogs)
      ..addColumns([latest])
      ..where(
        _database.prayerLogs.prayerDate.isSmallerThanCalendarDayValue(before) &
            _database.prayerLogs.deletedAt.isNull(),
      );
    // Calendar days are stored as canonical yyyy-MM-dd text.
    final value = await query.map((row) => row.read(latest)).getSingleOrNull();
    return value == null
        ? null
        : _database.prayerLogs.prayerDate.converter.fromSql(value);
  }

  Future<void> ensurePrayerLogsForDate(
    DateTime date, {
    bool jumuahTrackingEnabled = false,
  }) async {
    _ensurePrayerDateIsNotFuture(date);
    final prayerDate = AppDateUtils.dateOnly(date);
    final baseIdentity = await resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: SyncWriteIntent.systemGenerated,
    );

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
            final identityToUse =
                existingLog.syncStatus == SyncRecordStatuses.pending
                ? baseIdentity
                : SyncWriteIdentity(
                    userId: baseIdentity.userId,
                    deviceId: baseIdentity.deviceId,
                    shouldEnqueueSync: false,
                  );

            final newJumuahStatus = shouldUseJumuah
                ? jumuahStatusForMarkedDhuhr(existingLog)
                : JumuahStatus.notMarked.value;

            final newFardStatus = !shouldUseJumuah
                ? fardStatusForMarkedJumuah(existingLog)
                : FardStatus.notMarked.value;

            final updated = _withDeviceChangeMetadata(
              existingLog.copyWith(
                fardRakat: shouldUseJumuah
                    ? jumuahFardRakat
                    : definition.fardRakat,
                fardStatus: newFardStatus,
                punctualityStatus:
                    !shouldUseJumuah &&
                        newFardStatus == FardStatus.prayed.value &&
                        existingLog.punctualityStatus ==
                            PunctualityStatus.notApplicable.value
                    ? PunctualityStatus.onTime.value
                    : (shouldUseJumuah
                          ? PunctualityStatus.notApplicable.value
                          : existingLog.punctualityStatus),
                jamaatStatus:
                    !shouldUseJumuah &&
                        newFardStatus == FardStatus.prayed.value &&
                        existingLog.jamaatStatus ==
                            JamaatStatus.notApplicable.value
                    // Jumu'ah is always in congregation; a Dhuhr prayed
                    // instead was not.
                    ? (existingLog.jumuahStatus ==
                              JumuahStatus.prayedDhuhrInstead.value
                          ? JamaatStatus.alone.value
                          : JamaatStatus.congregation.value)
                    : (shouldUseJumuah
                          ? JamaatStatus.notApplicable.value
                          : existingLog.jamaatStatus),
                sunnahBeforeRakat: shouldUseJumuah
                    ? jumuahSunnahBeforeRakat
                    : definition.sunnahBeforeRakat,
                sunnahBeforeStatus:
                    (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                    ? SunnahStatus.notApplicable.value
                    : existingLog.sunnahBeforeStatus,
                sunnahAfterRakat: shouldUseJumuah
                    ? jumuahSunnahAfterRakat
                    : definition.sunnahAfterRakat,
                sunnahAfterStatus:
                    (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
                    ? SunnahStatus.notApplicable.value
                    : existingLog.sunnahAfterStatus,
                witrRakat: shouldUseJumuah ? 0 : definition.witrRakat,
                witrStatus: shouldUseJumuah || !definition.hasWitr
                    ? WitrStatus.notApplicable.value
                    : (existingLog.witrStatus == WitrStatus.notApplicable.value
                          ? WitrStatus.notMarked.value
                          : existingLog.witrStatus),
                isJumuah: shouldUseJumuah,
                jumuahStatus: newJumuahStatus,
              ),
              original: existingLog,
              now: now,
              syncIdentity: identityToUse,
            );
            await _database
                .into(_database.prayerLogs)
                .insertOnConflictUpdate(updated);
            if (identityToUse.shouldEnqueueSync) {
              final changedFields = _getChangedFields(existingLog, updated);
              await _enqueuePrayerLogUpsert(
                updated,
                baseVersion: _baseVersionForLocalRow(existingLog),
                changedFields: changedFields,
              );
            }
          }
          continue;
        }

        final id = _idGenerator.newId();
        final identityToUse = SyncWriteIdentity(
          userId: baseIdentity.userId,
          deviceId: baseIdentity.deviceId,
          shouldEnqueueSync: false,
        );

        await _database
            .into(_database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: id,
                prayerDate: prayerDate,
                prayerName: definition.prayerName,
                userId: Value(identityToUse.userId),
                fardRakat: shouldUseJumuah
                    ? jumuahFardRakat
                    : definition.fardRakat,
                sunnahBeforeRakat: Value(
                  shouldUseJumuah
                      ? jumuahSunnahBeforeRakat
                      : definition.sunnahBeforeRakat,
                ),
                sunnahBeforeStatus: Value(
                  (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                      ? SunnahStatus.notApplicable.value
                      : SunnahStatus.notMarked.value,
                ),
                sunnahAfterRakat: Value(
                  shouldUseJumuah
                      ? jumuahSunnahAfterRakat
                      : definition.sunnahAfterRakat,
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
                syncStatus: Value(identityToUse.syncStatus),
                createdAt: Value(now),
                updatedAt: Value(now),
                sourceDeviceId: Value(identityToUse.deviceId),
              ),
            );
        if (identityToUse.shouldEnqueueSync) {
          final created = (await _getPrayerLog(id))!;
          await _enqueuePrayerLogUpsert(created, baseVersion: 0);
        }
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
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final resolvedPunctuality =
        punctualityStatus?.value ?? PunctualityStatus.notApplicable.value;
    final resolvedJamaat =
        jamaatStatus?.value ?? JamaatStatus.notApplicable.value;
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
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
    if (fardStatus == FardStatus.prayed || fardStatus == FardStatus.kaza) {
      _notifyPrayedMark();
    }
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

    // A prayer only becomes missed when its *valid* time is over (Asr at
    // sunset, Isha/Witr at the next Fajr), not when the UI window that
    // highlights the preferred time ends.
    final deadlines = const PrayerWindowResolver().resolveFardDeadlines(
      times,
      tomorrowTimes,
    );
    final elapsedPrayerNames = deadlines.entries
        .where((entry) => !now.isBefore(entry.value))
        .map((entry) => entry.key)
        .toSet();
    if (elapsedPrayerNames.isEmpty) return;

    final syncIdentity = await resolveSyncWriteIdentity(
      currentUserIdReader: _currentUserIdReader,
      requiresAttachedUserForSync: _requiresAttachedUserForSync,
      deviceIdService: _deviceIdService,
      intent: SyncWriteIntent.systemGenerated,
    );
    final autoMissedLogs = <PrayerLog>[];
    await _syncTransaction.runSyncWrite(() async {
      final currentLogs = await getPrayerLogsForDate(prayerDate);
      final elapsedLogs = currentLogs.where(
        (log) =>
            log.deletedAt == null &&
            elapsedPrayerNames.contains(log.prayerName),
      );
      final updatedAt = DateTime.now().toUtc();

      for (final log in elapsedLogs) {
        final changed = _missedPrayerLogForElapsedPendingParts(log, updatedAt);
        if (changed == null) continue;
        if ((!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) ||
            (log.isJumuah &&
                log.jumuahStatus == JumuahStatus.notMarked.value)) {
          autoMissedLogs.add(log);
        }

        final identityToUse = log.syncStatus == SyncRecordStatuses.pending
            ? syncIdentity
            : SyncWriteIdentity(
                userId: syncIdentity.userId,
                deviceId: syncIdentity.deviceId,
                shouldEnqueueSync: false,
              );

        final updated = _withDeviceChangeMetadata(
          changed,
          original: log,
          now: updatedAt,
          syncIdentity: identityToUse,
        );
        await _database
            .into(_database.prayerLogs)
            .insertOnConflictUpdate(updated);
        if (identityToUse.shouldEnqueueSync) {
          final changedFields = _getChangedFields(log, updated);
          await _enqueuePrayerLogUpsert(
            updated,
            baseVersion: _baseVersionForLocalRow(log),
            changedFields: changedFields,
          );
        }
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

  PrayerLog? _missedPrayerLogForElapsedPendingParts(
    PrayerLog log,
    DateTime updatedAt,
  ) {
    var hasUpdate = false;
    var updated = log;
    if (!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) {
      hasUpdate = true;
      updated = updated.copyWith(
        fardStatus: FardStatus.missed.value,
        punctualityStatus: PunctualityStatus.notApplicable.value,
        jamaatStatus: JamaatStatus.notApplicable.value,
        completedAt: const Value(null),
      );
    }
    if (log.isJumuah && log.jumuahStatus == JumuahStatus.notMarked.value) {
      hasUpdate = true;
      updated = updated.copyWith(
        jumuahStatus: JumuahStatus.missed.value,
        completedAt: const Value(null),
      );
    }

    // An excused prayer (e.g. during menstruation) excuses its sunnah and
    // witr too: they are left unmarked, not counted as missed.
    final isExcused = log.isJumuah
        ? log.jumuahStatus == JumuahStatus.excused.value
        : log.fardStatus == FardStatus.excused.value;
    if (isExcused) {
      return hasUpdate ? updated.copyWith(loggedAt: Value(updatedAt)) : null;
    }

    if (log.sunnahBeforeRakat > 0 &&
        log.sunnahBeforeStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      updated = updated.copyWith(sunnahBeforeStatus: SunnahStatus.missed.value);
    }

    if (log.sunnahAfterRakat > 0 &&
        log.sunnahAfterStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      updated = updated.copyWith(sunnahAfterStatus: SunnahStatus.missed.value);
    }

    if (log.witrRakat > 0 && log.witrStatus == WitrStatus.notMarked.value) {
      hasUpdate = true;
      updated = updated.copyWith(witrStatus: WitrStatus.missed.value);
    }

    if (!hasUpdate) return null;
    return updated.copyWith(loggedAt: Value(updatedAt));
  }

  Future<void> updateSunnahBeforeStatus({
    required String prayerLogId,
    required SunnahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
      update: (existing, now) {
        if (existing.sunnahBeforeStatus == status.value) return null;
        return existing.copyWith(
          sunnahBeforeStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
    if (mutation == null) return;
    if (status == SunnahStatus.prayed) _notifyPrayedMark();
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
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
      update: (existing, now) {
        if (existing.sunnahAfterStatus == status.value) return null;
        return existing.copyWith(
          sunnahAfterStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
    if (mutation == null) return;
    if (status == SunnahStatus.prayed) _notifyPrayedMark();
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
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
      update: (existing, now) {
        if (existing.witrStatus == status.value) return null;
        return existing.copyWith(
          witrStatus: status.value,
          loggedAt: Value(now),
        );
      },
    );
    if (mutation != null && status == WitrStatus.prayed) _notifyPrayedMark();
  }

  Future<void> updateNote({
    required String prayerLogId,
    required String? note,
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final trimmedNote = note?.trim();
    final normalizedNote = trimmedNote == null || trimmedNote.isEmpty
        ? null
        : trimmedNote;

    await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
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
    bool enforcePrayerPageEditWindow = false,
  }) async {
    final mutation = await _updatePrayerLogAndEnqueue(
      prayerLogId: prayerLogId,
      enforcePrayerPageEditWindow: enforcePrayerPageEditWindow,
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
    if (status == JumuahStatus.prayedJumuah ||
        status == JumuahStatus.prayedDhuhrInstead) {
      _notifyPrayedMark();
    }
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

Future<String?> _noCurrentUserId() async => null;

int _baseVersionForLocalRow(dynamic row) {
  return baseVersionForLocalOnlyRow(
    syncStatus: row.syncStatus as String,
    version: row.version as int,
  );
}

/// The Jumu'ah status for a Friday Dhuhr row when Jumu'ah tracking is turned
/// on. A Dhuhr the user already prayed (on time, late or as kaza) was a Dhuhr
/// prayed instead: calling it missed added a wrong kaza, calling it Jumu'ah
/// claimed a congregation that did not happen.
String jumuahStatusForMarkedDhuhr(PrayerLog log) {
  if (log.jumuahStatus != JumuahStatus.notMarked.value) return log.jumuahStatus;
  final fard = log.fardStatus;
  if (fard == FardStatus.prayed.value || fard == FardStatus.kaza.value) {
    return JumuahStatus.prayedDhuhrInstead.value;
  }
  if (fard == FardStatus.missed.value) return JumuahStatus.missed.value;
  if (fard == FardStatus.excused.value) return JumuahStatus.excused.value;
  return JumuahStatus.notMarked.value;
}

/// The Dhuhr status for a Jumu'ah row when Jumu'ah tracking is turned off.
String fardStatusForMarkedJumuah(PrayerLog log) {
  if (log.fardStatus != FardStatus.notMarked.value) return log.fardStatus;
  final jumuah = log.jumuahStatus;
  if (jumuah == JumuahStatus.prayedJumuah.value ||
      jumuah == JumuahStatus.prayedDhuhrInstead.value) {
    return FardStatus.prayed.value;
  }
  if (jumuah == JumuahStatus.missed.value) return FardStatus.missed.value;
  if (jumuah == JumuahStatus.excused.value) return FardStatus.excused.value;
  return FardStatus.notMarked.value;
}
