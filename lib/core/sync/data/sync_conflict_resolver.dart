import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../../src/core/sync/sync_outbox_writer.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_push_models.dart';
import '../../restore/application/post_restore_rebuilder_provider.dart';
import '../../restore/domain/post_restore_rebuilder.dart';
import '../../../src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reading_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/kaza_sync_mapper.dart';
import '../../../src/features/dua/data/sync/dua_user_state_sync_mapper.dart';
import '../../../src/features/reminders/data/sync/reminder_sync_mapper.dart';

final syncConflictResolverProvider = Provider<SyncConflictResolver>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
  return SyncConflictResolver(
    database: database,
    outboxWriter: outboxWriter,
    reminderRescheduler: () async {
      await ref
          .read(postRestoreRebuilderProvider)
          .rebuildAfterRestore(PostRestoreRebuildRequest.reminderPullChanges());
    },
  );
});

class SyncConflictResolver {
  final AppDatabase database;
  final SyncOutboxWriter outboxWriter;
  final Future<void> Function()? reminderRescheduler;

  SyncConflictResolver({
    required this.database,
    required this.outboxWriter,
    this.reminderRescheduler,
  });

  Future<String> resolveConflict(SyncPushConflict conflict) async {
    String finalStatus = SyncConflictResolutionStatus.pending;

    try {
      await database.transaction(() async {
        final tableName = conflict.tableName;
        final local = conflict.localPayload;
        final server = conflict.serverPayload;
        bool isAutoResolved = false;

        switch (tableName) {
          case 'app_settings':
            await _resolveSettings(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'tracker_categories':
          case 'tracker_items':
          case 'dhikr_items':
          case 'reading_items':
          case 'reminder_categories':
            await _resolveTrackerOrReminders(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'reminder_rules':
            await _resolveTrackerOrReminders(conflict, local, server);
            if (reminderRescheduler != null) {
              await reminderRescheduler!();
            }
            isAutoResolved = true;
            break;
          case 'prayer_logs':
            await _resolvePrayerLogs(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'daily_amal_logs':
            await _resolveDailyAmalLogs(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'dhikr_logs':
            await _resolveDhikrLogs(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'reading_logs':
            await _resolveReadingLogs(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'dua_user_states':
            await _resolveDuaUserStates(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'kaza_trackers':
          case 'kaza_logs':
            await _resolveSettings(conflict, local, server);
            isAutoResolved = true;
            break;
          case 'reflection_logs':
          default:
            // reflection_logs is deferred, so we deliberately don't auto-resolve
            // or apply the server payload here. Wait for full UI/push support.
            finalStatus = SyncConflictResolutionStatus.manualRequired;
            break;
        }

        if (isAutoResolved) {
          finalStatus = SyncConflictResolutionStatus.autoResolved;
        }

        // Mark the SyncConflicts row as resolved
        await (database.update(
          database.syncConflicts,
        )..where((row) => row.operationId.equals(conflict.operationId))).write(
          SyncConflictsCompanion(
            resolutionStatus: Value(finalStatus),
            resolvedAt: Value(DateTime.now().toUtc()),
          ),
        );
      });
    } catch (e) {
      finalStatus = SyncConflictResolutionStatus.failedResolution;
      await (database.update(
        database.syncConflicts,
      )..where((row) => row.operationId.equals(conflict.operationId))).write(
        SyncConflictsCompanion(
          resolutionStatus: Value(finalStatus),
          resolvedAt: Value(DateTime.now().toUtc()),
        ),
      );
    }

    return finalStatus;
  }

  Future<void> _resolveSettings(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final localUpdated = _parseDate(local['updated_at'] ?? local['updatedAt']);
    final serverUpdated = _parseDate(
      server['updated_at'] ?? server['updatedAt'],
    );

    if (serverUpdated.isAfter(localUpdated)) {
      await _applyServerPayload(
        conflict.tableName,
        conflict.recordRemoteId,
        server,
        conflict.serverVersion,
      );
      await outboxWriter.markSynced(conflict.operationId);
    } else {
      await _updateLocalRowSyncStatus(
        conflict.tableName,
        conflict.recordRemoteId,
        SyncRecordStatuses.pending,
      );
      await _markOutboxPendingWithBaseVersion(
        conflict.operationId,
        conflict.serverVersion,
      );
    }
  }

  Future<void> _resolveTrackerOrReminders(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final bool localIsDeleted =
        local['deleted_at'] != null ||
        local['deletedAt'] != null ||
        local['deleted'] == true;
    final bool serverIsDeleted =
        server['deleted_at'] != null ||
        server['deletedAt'] != null ||
        server['deleted'] == true;

    if (localIsDeleted || serverIsDeleted) {
      if (serverIsDeleted) {
        // Server delete wins
        await _applyServerPayload(
          conflict.tableName,
          conflict.recordRemoteId,
          server,
          conflict.serverVersion,
        );
        await outboxWriter.markSynced(conflict.operationId);
      } else {
        // Local delete wins
        await _updateLocalRowSyncStatus(
          conflict.tableName,
          conflict.recordRemoteId,
          SyncRecordStatuses.pending,
        );
        await _markOutboxPendingWithBaseVersion(
          conflict.operationId,
          conflict.serverVersion,
        );
      }
    } else {
      await _resolveSettings(conflict, local, server);
    }
  }

  Future<void> _resolvePrayerLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final changedFieldsList = local['changedFields'];
    if (changedFieldsList is List && changedFieldsList.isNotEmpty) {
      final changedFields = changedFieldsList.cast<String>().toSet();
      final localUpdated = _parseDate(
        local['updated_at'] ?? local['updatedAt'],
      );
      final serverUpdated = _parseDate(
        server['updated_at'] ?? server['updatedAt'],
      );

      final merged = Map<String, dynamic>.from(server);
      final lww =
          localUpdated.isAfter(serverUpdated) ||
          localUpdated.isAtSameMomentAs(serverUpdated);

      const fieldKeys = {
        'fard_status',
        'punctuality_status',
        'jamaat_status',
        'sunnah_before_status',
        'sunnah_after_status',
        'witr_status',
        'jumuah_status',
        'note',
        'logged_at',
        'completed_at',
        'is_archived',
      };

      for (final key in fieldKeys) {
        if (changedFields.contains(key)) {
          final localVal = local[key] ?? local[_camelCase(key)];
          final serverVal = server[key] ?? server[_camelCase(key)];
          if (localVal != serverVal) {
            if (lww) {
              merged[key] = localVal;
            }
          }
        }
      }

      merged['updated_at'] = DateTime.now().toUtc().toIso8601String();
      await _applyServerPayload(
        conflict.tableName,
        conflict.recordRemoteId,
        merged,
        conflict.serverVersion,
      );

      // Re-enqueue push with new merged values, baseVersion = server version, status = pending
      await _updateOutboxPayloadAndSetPending(
        conflict.operationId,
        merged,
        conflict.serverVersion,
      );
      await _updateLocalRowSyncStatus(
        conflict.tableName,
        conflict.recordRemoteId,
        SyncRecordStatuses.pending,
      );
    } else {
      await _resolveSettings(conflict, local, server);
    }
  }

  Future<void> _resolveDailyAmalLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final bool localCompleted =
        local['is_completed'] == true || local['isCompleted'] == true;
    final bool serverCompleted =
        server['is_completed'] == true || server['isCompleted'] == true;

    if (localCompleted || serverCompleted) {
      final merged = Map<String, dynamic>.from(server);
      merged['is_completed'] = true;
      merged['isCompleted'] = true;
      merged['updated_at'] = DateTime.now().toUtc().toIso8601String();

      await _applyServerPayload(
        conflict.tableName,
        conflict.recordRemoteId,
        merged,
        conflict.serverVersion,
      );
      await _updateOutboxPayloadAndSetPending(
        conflict.operationId,
        merged,
        conflict.serverVersion,
      );
      await _updateLocalRowSyncStatus(
        conflict.tableName,
        conflict.recordRemoteId,
        SyncRecordStatuses.pending,
      );
    } else {
      await _resolveSettings(conflict, local, server);
    }
  }

  Future<void> _resolveDhikrLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final localCount =
        local['completed_count'] as int? ??
        local['completedCount'] as int? ??
        0;
    final serverCount =
        server['completed_count'] as int? ??
        server['completedCount'] as int? ??
        0;

    final localSession =
        local['session_count'] as int? ?? local['sessionCount'] as int? ?? 0;
    final serverSession =
        server['session_count'] as int? ?? server['sessionCount'] as int? ?? 0;

    final merged = Map<String, dynamic>.from(server);
    merged['completed_count'] = localCount > serverCount
        ? localCount
        : serverCount;
    merged['session_count'] = localSession > serverSession
        ? localSession
        : serverSession;
    merged['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await _applyServerPayload(
      conflict.tableName,
      conflict.recordRemoteId,
      merged,
      conflict.serverVersion,
    );
    await _updateOutboxPayloadAndSetPending(
      conflict.operationId,
      merged,
      conflict.serverVersion,
    );
    await _updateLocalRowSyncStatus(
      conflict.tableName,
      conflict.recordRemoteId,
      SyncRecordStatuses.pending,
    );
  }

  Future<void> _resolveReadingLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final localProgress =
        (local['completed_value'] as num? ??
                local['completedValue'] as num? ??
                0.0)
            .toDouble();
    final serverProgress =
        (server['completed_value'] as num? ??
                server['completedValue'] as num? ??
                0.0)
            .toDouble();

    final merged = Map<String, dynamic>.from(server);
    merged['completed_value'] = localProgress > serverProgress
        ? localProgress
        : serverProgress;
    merged['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await _applyServerPayload(
      conflict.tableName,
      conflict.recordRemoteId,
      merged,
      conflict.serverVersion,
    );
    await _updateOutboxPayloadAndSetPending(
      conflict.operationId,
      merged,
      conflict.serverVersion,
    );
    await _updateLocalRowSyncStatus(
      conflict.tableName,
      conflict.recordRemoteId,
      SyncRecordStatuses.pending,
    );
  }

  /* TODO: Deferred reflection logs push sync
  Future<void> _resolveReflectionLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    // latestUpdatedAt wins; delete wins over update
    final bool localIsDeleted = local['deleted_at'] != null || local['deletedAt'] != null || local['deleted'] == true;
    final bool serverIsDeleted = server['deleted_at'] != null || server['deletedAt'] != null || server['deleted'] == true;

    if (localIsDeleted || serverIsDeleted) {
      if (serverIsDeleted) {
        await _applyServerPayload(conflict.tableName, conflict.recordRemoteId, server, conflict.serverVersion);
        await outboxWriter.markSynced(conflict.operationId);
      } else {
        await _updateLocalRowSyncStatus(conflict.tableName, conflict.recordRemoteId, SyncRecordStatuses.pending);
        await _markOutboxPendingWithBaseVersion(conflict.operationId, conflict.serverVersion);
      }
    } else {
      await _resolveSettings(conflict, local, server);
    }
  }
*/

  Future<void> _resolveDuaUserStates(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final bool localFav =
        local['favorite'] == true ||
        local['is_favorite'] == true ||
        local['isFavorite'] == true;
    final bool serverFav =
        server['favorite'] == true ||
        server['is_favorite'] == true ||
        server['isFavorite'] == true;

    final bool localRead =
        local['read'] == true ||
        local['is_read'] == true ||
        local['isRead'] == true;
    final bool serverRead =
        server['read'] == true ||
        server['is_read'] == true ||
        server['isRead'] == true;

    final bool localComp =
        local['completed'] == true ||
        local['is_completed'] == true ||
        local['isCompleted'] == true;
    final bool serverComp =
        server['completed'] == true ||
        server['is_completed'] == true ||
        server['isCompleted'] == true;

    final merged = Map<String, dynamic>.from(server);
    merged['favorite'] = localFav || serverFav;
    merged['is_favorite'] = localFav || serverFav;
    merged['read'] = localRead || serverRead;
    merged['is_read'] = localRead || serverRead;
    merged['completed'] = localComp || serverComp;
    merged['is_completed'] = localComp || serverComp;
    merged['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await _applyServerPayload(
      conflict.tableName,
      conflict.recordRemoteId,
      merged,
      conflict.serverVersion,
    );
    await _updateOutboxPayloadAndSetPending(
      conflict.operationId,
      merged,
      conflict.serverVersion,
    );
    await _updateLocalRowSyncStatus(
      conflict.tableName,
      conflict.recordRemoteId,
      SyncRecordStatuses.pending,
    );
  }

  Future<void> _applyServerPayload(
    String tableName,
    String recordRemoteId,
    Map<String, dynamic> payload,
    int serverVersion,
  ) async {
    final effectivePayload = Map<String, dynamic>.from(payload);
    effectivePayload['remote_id'] ??= recordRemoteId;
    effectivePayload['remoteId'] ??= recordRemoteId;
    effectivePayload['version'] = serverVersion;
    effectivePayload['sync_status'] = SyncRecordStatuses.synced;
    effectivePayload['last_synced_at'] = DateTime.now()
        .toUtc()
        .toIso8601String();

    switch (tableName) {
      case 'app_settings':
        final companion = _settingsPayloadToCompanion(effectivePayload);
        await database
            .into(database.appSettings)
            .insertOnConflictUpdate(companion);
        break;

      case 'tracker_categories':
        final existing =
            await (database.select(database.trackerCategories)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = _categoryPayloadToCompanion(
          effectivePayload,
        ).copyWith(id: Value(localId));
        await database
            .into(database.trackerCategories)
            .insertOnConflictUpdate(companion);
        break;

      case 'tracker_items':
      case 'dhikr_items':
      case 'reading_items':
        final existing =
            await (database.select(database.trackerItems)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;

        final categoryRemoteId =
            effectivePayload['category_remote_id'] ??
            effectivePayload['category_id'];
        String? categoryLocalId;
        if (categoryRemoteId != null) {
          final cat =
              await (database.select(database.trackerCategories)
                    ..where((row) => row.remoteId.equals(categoryRemoteId)))
                  .getSingleOrNull();
          categoryLocalId = cat?.id;
        }
        effectivePayload['category_local_id'] =
            categoryLocalId ?? categoryRemoteId;

        final companion = _itemPayloadToCompanion(
          effectivePayload,
        ).copyWith(id: Value(localId));
        await database
            .into(database.trackerItems)
            .insertOnConflictUpdate(companion);
        break;

      case 'daily_amal_logs':
        final existing =
            await (database.select(database.dailyAmalLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final trackerItemRemoteId =
            payload['tracker_item_remote_id'] ?? payload['tracker_item_id'];
        String? trackerItemLocalId;
        if (trackerItemRemoteId != null) {
          final item =
              await (database.select(database.trackerItems)
                    ..where((row) => row.remoteId.equals(trackerItemRemoteId)))
                  .getSingleOrNull();
          trackerItemLocalId = item?.id;
        }
        final companion = const DailyAmalSyncMapper()
            .payloadToCompanion(
              effectivePayload,
              trackerItemLocalId: trackerItemLocalId ?? '',
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.dailyAmalLogs)
            .insertOnConflictUpdate(companion);
        break;

      case 'dhikr_logs':
        final existing =
            await (database.select(database.dhikrLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final trackerItemRemoteId =
            payload['tracker_item_remote_id'] ?? payload['tracker_item_id'];
        String? trackerItemLocalId;
        if (trackerItemRemoteId != null) {
          final item =
              await (database.select(database.trackerItems)
                    ..where((row) => row.remoteId.equals(trackerItemRemoteId)))
                  .getSingleOrNull();
          trackerItemLocalId = item?.id;
        }
        final companion = const DhikrSyncMapper()
            .payloadToCompanion(
              effectivePayload,
              trackerItemLocalId: trackerItemLocalId ?? '',
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.dhikrLogs)
            .insertOnConflictUpdate(companion);
        break;

      case 'reading_logs':
        final existing =
            await (database.select(database.readingLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final trackerItemRemoteId =
            payload['tracker_item_remote_id'] ?? payload['tracker_item_id'];
        String? trackerItemLocalId;
        if (trackerItemRemoteId != null) {
          final item =
              await (database.select(database.trackerItems)
                    ..where((row) => row.remoteId.equals(trackerItemRemoteId)))
                  .getSingleOrNull();
          trackerItemLocalId = item?.id;
        }
        final companion = const ReadingSyncMapper()
            .payloadToCompanion(
              effectivePayload,
              trackerItemLocalId: trackerItemLocalId ?? '',
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.readingLogs)
            .insertOnConflictUpdate(companion);
        break;

      case 'reflection_logs':
        // TODO: Reflection logs push sync is currently deferred.
        // Outbox rows are not selected for push, so conflicts should not arrive.
        // Once backend enables sync_push_v1 for reflection_logs, restore local mapping.
        break;

      case 'prayer_logs':
        final existing =
            await (database.select(database.prayerLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = _prayerPayloadToCompanion(
          effectivePayload,
          localId: localId,
        );
        await database
            .into(database.prayerLogs)
            .insertOnConflictUpdate(companion);
        break;

      case 'dua_user_states':
        final existing =
            await (database.select(database.duaUserStates)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = const DuaUserStateSyncMapper()
            .payloadToCompanion(effectivePayload)
            .copyWith(id: Value(localId));
        await database
            .into(database.duaUserStates)
            .insertOnConflictUpdate(companion);
        break;

      case 'reminder_categories':
        final existing =
            await (database.select(database.reminderCategories)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = const ReminderSyncMapper()
            .categoryPayloadToCompanion(effectivePayload)
            .copyWith(id: Value(localId));
        await database
            .into(database.reminderCategories)
            .insertOnConflictUpdate(companion);
        break;

      case 'reminder_rules':
        final existing =
            await (database.select(database.reminderRules)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final categoryRemoteId =
            payload['category_remote_id'] ?? payload['category_id'];
        String? categoryLocalId;
        if (categoryRemoteId != null) {
          final cat =
              await (database.select(database.reminderCategories)
                    ..where((row) => row.remoteId.equals(categoryRemoteId)))
                  .getSingleOrNull();
          categoryLocalId = cat?.id;
        }
        final companion = const ReminderSyncMapper()
            .rulePayloadToCompanion(
              effectivePayload,
              categoryLocalId: categoryLocalId,
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.reminderRules)
            .insertOnConflictUpdate(companion);
        break;

      case 'kaza_trackers':
        final existing =
            await (database.select(database.kazaTrackers)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = const KazaSyncMapper()
            .trackerPayloadToCompanion(effectivePayload)
            .copyWith(id: Value(localId));
        await database
            .into(database.kazaTrackers)
            .insertOnConflictUpdate(companion);
        break;

      case 'kaza_logs':
        final existing =
            await (database.select(database.kazaLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final companion = const KazaSyncMapper()
            .logPayloadToCompanion(effectivePayload)
            .copyWith(id: Value(localId));
        await database
            .into(database.kazaLogs)
            .insertOnConflictUpdate(companion);
        break;
    }
  }

  Future<void> _updateLocalRowSyncStatus(
    String tableName,
    String recordRemoteId,
    String syncStatus,
  ) async {
    switch (tableName) {
      case 'app_settings':
        await (database.update(database.appSettings)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(AppSettingsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'tracker_categories':
        await (database.update(database.trackerCategories)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(TrackerCategoriesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'tracker_items':
      case 'dhikr_items':
      case 'reading_items':
        await (database.update(database.trackerItems)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(TrackerItemsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'daily_amal_logs':
        await (database.update(database.dailyAmalLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(DailyAmalLogsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'dhikr_logs':
        await (database.update(database.dhikrLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(DhikrLogsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'reading_logs':
        await (database.update(database.readingLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(ReadingLogsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'reflection_logs':
        await (database.update(database.gunahLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(GunahLogsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'prayer_logs':
        await (database.update(database.prayerLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(PrayerLogsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'dua_user_states':
        await (database.update(database.duaUserStates)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(DuaUserStatesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'reminder_categories':
        await (database.update(database.reminderCategories)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(ReminderCategoriesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'reminder_rules':
        await (database.update(database.reminderRules)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(ReminderRulesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'kaza_trackers':
        await (database.update(database.kazaTrackers)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(KazaTrackersCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'kaza_logs':
        await (database.update(database.kazaLogs)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(KazaLogsCompanion(syncStatus: Value(syncStatus)));
        break;
    }
  }

  TrackerCategoriesCompanion _categoryPayloadToCompanion(
    Map<String, dynamic> payload,
  ) {
    return TrackerCategoriesCompanion(
      id: Value(payload['remote_id'] as String),
      remoteId: Value(payload['remote_id'] as String),
      userId: Value(payload['user_id'] as String?),
      section: Value(payload['section'] as String? ?? 'daily_amal'),
      name: Value(payload['name'] as String),
      description: Value(payload['description'] as String?),
      iconKey: Value(payload['icon_key'] as String? ?? 'category'),
      colorToken: Value(payload['color_token'] as String? ?? 'amal'),
      sortOrder: Value(payload['sort_order'] as int? ?? 0),
      isDefault: Value(payload['is_default'] as bool? ?? false),
      isArchived: Value(payload['is_archived'] as bool? ?? false),
      syncStatus: Value(
        payload['sync_status'] as String? ?? SyncRecordStatuses.synced,
      ),
      createdAt: Value(DateTime.parse(payload['created_at'] as String)),
      updatedAt: Value(DateTime.parse(payload['updated_at'] as String)),
      deletedAt: Value(
        payload['deleted_at'] != null
            ? DateTime.parse(payload['deleted_at'] as String)
            : null,
      ),
      version: Value(payload['version'] as int? ?? 1),
      sourceDeviceId: Value(payload['source_device_id'] as String?),
    );
  }

  TrackerItemsCompanion _itemPayloadToCompanion(Map<String, dynamic> payload) {
    return TrackerItemsCompanion(
      id: Value(payload['remote_id'] as String),
      remoteId: Value(payload['remote_id'] as String),
      userId: Value(payload['user_id'] as String?),
      section: Value(payload['section'] as String),
      categoryId: Value(
        payload['category_local_id'] as String? ??
            payload['category_id'] as String,
      ),
      title: Value(payload['title'] as String),
      description: Value(payload['description'] as String?),
      trackerType: Value(payload['tracker_type'] as String),
      targetValue: Value((payload['target_value'] as num?)?.toDouble()),
      unit: Value(payload['unit'] as String?),
      iconKey: Value(payload['icon_key'] as String),
      colorToken: Value(payload['color_token'] as String),
      sortOrder: Value(payload['sort_order'] as int? ?? 0),
      isDefault: Value(payload['is_default'] as bool? ?? false),
      isFavorite: Value(payload['is_favorite'] as bool? ?? false),
      isArchived: Value(payload['is_archived'] as bool? ?? false),
      reminderEnabled: Value(payload['reminder_enabled'] as bool? ?? false),
      routineSlot: Value(payload['routine_slot'] as String?),
      metadataJson: Value(payload['metadata_json'] as String?),
      syncStatus: Value(
        payload['sync_status'] as String? ?? SyncRecordStatuses.synced,
      ),
      createdAt: Value(DateTime.parse(payload['created_at'] as String)),
      updatedAt: Value(DateTime.parse(payload['updated_at'] as String)),
      deletedAt: Value(
        payload['deleted_at'] != null
            ? DateTime.parse(payload['deleted_at'] as String)
            : null,
      ),
      version: Value(payload['version'] as int? ?? 1),
      sourceDeviceId: Value(payload['source_device_id'] as String?),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.fromMillisecondsSinceEpoch(0);
    return DateTime.parse(date.toString());
  }

  String _camelCase(String snakeCase) {
    final parts = snakeCase.split('_');
    if (parts.isEmpty) return snakeCase;
    return parts.first +
        parts
            .skip(1)
            .map(
              (e) => e.isEmpty ? '' : '${e[0].toUpperCase()}${e.substring(1)}',
            )
            .join('');
  }

  AppSettingsCompanion _settingsPayloadToCompanion(
    Map<String, dynamic> payload,
  ) {
    final key = payload['key']?.toString() ?? '';
    final value = payload['value']?.toString() ?? '';
    final remoteId =
        payload['remote_id']?.toString() ?? payload['id']?.toString() ?? '';
    final syncStatus = payload['sync_status']?.toString() ?? 'synced';
    return AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      remoteId: Value(remoteId),
      userId: Value(payload['user_id']?.toString()),
      syncStatus: Value(syncStatus),
      createdAt: Value(
        payload['created_at'] != null
            ? DateTime.parse(payload['created_at'].toString())
            : DateTime.now().toUtc(),
      ),
      updatedAt: Value(
        payload['updated_at'] != null
            ? DateTime.parse(payload['updated_at'].toString())
            : DateTime.now().toUtc(),
      ),
      deletedAt: Value(
        payload['deleted_at'] != null
            ? DateTime.parse(payload['deleted_at'].toString())
            : null,
      ),
      version: Value(payload['version'] as int? ?? 1),
      lastSyncedAt: Value(
        payload['last_synced_at'] != null
            ? DateTime.parse(payload['last_synced_at'].toString())
            : null,
      ),
      sourceDeviceId: Value(payload['source_device_id']?.toString()),
    );
  }

  /* TODO: Deferred reflection logs push sync
  GunahLogsCompanion _reflectionPayloadToCompanion(
    Map<String, dynamic> payload, {
    required String trackerItemLocalId,
    required String localId,
  }) {
    final remoteId = payload['remote_id']?.toString() ?? payload['id']?.toString() ?? '';
    final syncStatus = payload['sync_status']?.toString() ?? 'synced';
    return GunahLogsCompanion(
      id: Value(localId),
      remoteId: Value(remoteId),
      userId: Value(payload['user_id']?.toString()),
      trackerItemId: Value(trackerItemLocalId),
      logDate: Value(payload['log_date'] != null ? DateTime.parse(payload['log_date'].toString()) : DateTime.now().toUtc()),
      loggedAt: Value(payload['logged_at'] != null ? DateTime.parse(payload['logged_at'].toString()) : null),
      completedAt: Value(payload['completed_at'] != null ? DateTime.parse(payload['completed_at'].toString()) : null),
      status: Value(payload['status']?.toString() ?? 'not_marked'),
      resistanceCount: Value(payload['resistance_count'] as int?),
      note: Value(payload['note']?.toString()),
      isPrivate: Value(payload['is_private'] as bool? ?? true),
      syncStatus: Value(syncStatus),
      createdAt: Value(payload['created_at'] != null ? DateTime.parse(payload['created_at'].toString()) : DateTime.now().toUtc()),
      updatedAt: Value(payload['updated_at'] != null ? DateTime.parse(payload['updated_at'].toString()) : DateTime.now().toUtc()),
      deletedAt: Value(payload['deleted_at'] != null ? DateTime.parse(payload['deleted_at'].toString()) : null),
      version: Value(payload['version'] as int? ?? 1),
      lastSyncedAt: Value(payload['last_synced_at'] != null ? DateTime.parse(payload['last_synced_at'].toString()) : null),
      sourceDeviceId: Value(payload['source_device_id']?.toString()),
    );
  }
  */

  PrayerLogsCompanion _prayerPayloadToCompanion(
    Map<String, dynamic> payload, {
    required String localId,
  }) {
    final remoteId =
        payload['remote_id']?.toString() ?? payload['id']?.toString() ?? '';
    final syncStatus = payload['sync_status']?.toString() ?? 'synced';
    final localDateStr =
        payload['local_date']?.toString() ?? payload['prayer_date']?.toString();
    final localDate = localDateStr != null
        ? DateTime.parse(localDateStr)
        : DateTime.now().toUtc();
    return PrayerLogsCompanion(
      id: Value(localId),
      remoteId: Value(remoteId),
      userId: Value(payload['user_id']?.toString()),
      createdAt: Value(
        payload['created_at'] != null
            ? DateTime.parse(payload['created_at'].toString())
            : DateTime.now().toUtc(),
      ),
      updatedAt: Value(
        payload['updated_at'] != null
            ? DateTime.parse(payload['updated_at'].toString())
            : DateTime.now().toUtc(),
      ),
      deletedAt: Value(
        payload['deleted_at'] != null
            ? DateTime.parse(payload['deleted_at'].toString())
            : null,
      ),
      version: Value(payload['version'] as int? ?? 1),
      sourceDeviceId: Value(payload['source_device_id']?.toString()),
      prayerDate: Value(localDate),
      prayerName: Value(
        payload['prayer_key']?.toString() ??
            payload['prayer_name']?.toString() ??
            'fajr',
      ),
      fardRakat: Value(payload['fard_rakat'] as int? ?? 2),
      fardStatus: Value(payload['fard_status']?.toString() ?? 'not_marked'),
      punctualityStatus: Value(
        payload['punctuality_status']?.toString() ?? 'not_marked',
      ),
      jamaatStatus: Value(payload['jamaat_status']?.toString() ?? 'not_marked'),
      sunnahBeforeRakat: Value(payload['sunnah_before_rakat'] as int? ?? 0),
      sunnahBeforeStatus: Value(
        payload['sunnah_before_status']?.toString() ?? 'not_marked',
      ),
      sunnahAfterRakat: Value(payload['sunnah_after_rakat'] as int? ?? 0),
      sunnahAfterStatus: Value(
        payload['sunnah_after_status']?.toString() ?? 'not_marked',
      ),
      witrRakat: Value(payload['witr_rakat'] as int? ?? 0),
      witrStatus: Value(payload['witr_status']?.toString() ?? 'not_marked'),
      isJumuah: Value(payload['is_jumuah'] as bool? ?? false),
      note: Value(payload['note']?.toString()),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(
        payload['last_synced_at'] != null
            ? DateTime.parse(payload['last_synced_at'].toString())
            : null,
      ),
    );
  }

  Future<void> _markOutboxPendingWithBaseVersion(
    String operationId,
    int baseVersion,
  ) async {
    await (database.update(
      database.syncOutbox,
    )..where((row) => row.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        status: const Value(SyncOutboxStatuses.pending),
        baseVersion: Value(baseVersion),
      ),
    );
  }

  Future<void> _updateOutboxPayloadAndSetPending(
    String operationId,
    Map<String, dynamic> mergedPayload,
    int baseVersion,
  ) async {
    await (database.update(
      database.syncOutbox,
    )..where((row) => row.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        payloadJson: Value(jsonEncode(mergedPayload)),
        createdAt: Value(DateTime.now().toUtc()),
        status: const Value(SyncOutboxStatuses.pending),
        baseVersion: Value(baseVersion),
      ),
    );
  }
}
