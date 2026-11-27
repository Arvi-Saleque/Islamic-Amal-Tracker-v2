import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../../src/core/sync/sync_outbox_writer.dart';
import '../domain/device_only_settings.dart';
import '../domain/item_metadata_sync.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_push_models.dart';
import '../domain/sync_local_delta.dart';
import '../../restore/application/post_restore_rebuilder_provider.dart';
import '../../restore/domain/post_restore_rebuilder.dart';
import '../../../src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reading_sync_mapper.dart';
import '../../../src/features/tracker/data/sync/reflection_sync_mapper.dart';
import '../../../src/features/prayer/data/sync/kaza_sync_mapper.dart';
import '../../../src/features/day_planner/data/sync/planner_sync.dart';
import '../../../src/features/goals/data/sync/goals_sync.dart';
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

  /// Sent by the server (migration 0059, schemaVersion 2) when another row
  /// already has this row's natural key (same item and day, same prayer and
  /// day, same dua; since 0061 also the same built-in routine time of
  /// plan_blocks). Its serverPayload is that row, and its "id" is the id
  /// this phone must use from now on.
  static const naturalKeyConflictHint = 'natural_key_conflict';

  static const _naturalKeyTables = {
    'daily_amal_logs',
    'dhikr_logs',
    'reading_logs',
    'prayer_logs',
    'kaza_trackers',
    'kaza_logs',
    'dua_user_states',
    'plan_blocks',
    'block_day_statuses',
    'weekly_reviews',
  };

  Future<String> resolveConflict(SyncPushConflict original) async {
    String finalStatus = SyncConflictResolutionStatus.pending;

    try {
      await database.transaction(() async {
        final conflict = await _adoptServerRecordId(original);
        final tableName = conflict.tableName;
        final local = conflict.localPayload;
        final server = conflict.serverPayload;
        bool isAutoResolved = false;

        final serverRowDeleted =
            server['deleted_at'] != null || server['deletedAt'] != null;
        if (conflict.resolutionHint == naturalKeyConflictHint &&
            (conflict.operationType == SyncOperationType.delete ||
                serverRowDeleted)) {
          // A delete meant the same logical row, and a write onto a row the
          // other phone deleted is the newer intent: send it again as it is,
          // now for the server's id and version, instead of merging.
          await _markOutboxPendingWithBaseVersion(
            conflict.operationId,
            conflict.serverVersion,
          );
          await _updateLocalRowSyncStatus(
            tableName,
            conflict.recordRemoteId,
            SyncRecordStatuses.pending,
          );
          isAutoResolved = true;
        } else {
          switch (tableName) {
            case 'app_settings':
              await _resolveSettings(conflict, server);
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
              await _resolvePrayerLogs(conflict, server);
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
            case 'reflection_logs':
              await _resolveTrackerOrReminders(conflict, local, server);
              isAutoResolved = true;
              break;
            case 'dua_user_states':
              await _resolveDuaUserStates(conflict, local, server);
              isAutoResolved = true;
              break;
            case 'life_categories':
            case 'plan_blocks':
            case 'block_day_statuses':
            case 'goals':
            case 'goal_milestones':
            case 'plan_tasks':
            case 'weekly_reviews':
            case 'focus_sessions':
              // A local delete wins, otherwise the server's row (the other
              // phone's change) is kept, like categories and items.
              await _resolveTrackerOrReminders(conflict, local, server);
              isAutoResolved = true;
              break;
            case 'kaza_trackers':
              await _resolveCounterRow(
                conflict,
                server,
                counterFields: const {'pending_count', 'completed_count'},
              );
              isAutoResolved = true;
              break;
            case 'kaza_logs':
              await _resolveCounterRow(
                conflict,
                server,
                counterFields: const {'count'},
              );
              isAutoResolved = true;
              break;
            default:
              finalStatus = SyncConflictResolutionStatus.manualRequired;
              break;
          }
        }

        if (isAutoResolved) {
          finalStatus = SyncConflictResolutionStatus.autoResolved;
        }

        // Mark the SyncConflicts row as resolved
        await (database.update(
          database.syncConflicts,
        )..where((row) => row.operationId.equals(original.operationId))).write(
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
      )..where((row) => row.operationId.equals(original.operationId))).write(
        SyncConflictsCompanion(
          resolutionStatus: Value(finalStatus),
          resolvedAt: Value(DateTime.now().toUtc()),
        ),
      );
    }

    return finalStatus;
  }

  /// For a [naturalKeyConflictHint] conflict: gives the local row and its
  /// queued uploads the server row's id, and returns the conflict for that
  /// id, so the usual per-table merge runs against the right row. Any other
  /// conflict is returned unchanged.
  Future<SyncPushConflict> _adoptServerRecordId(
    SyncPushConflict conflict,
  ) async {
    if (conflict.resolutionHint != naturalKeyConflictHint) return conflict;
    final tableName = conflict.tableName;
    if (!_naturalKeyTables.contains(tableName)) return conflict;
    final serverId = conflict.serverPayload['id'];
    final localId = conflict.recordRemoteId;
    if (serverId is! String || serverId.isEmpty || serverId == localId) {
      return conflict;
    }

    final alreadyHere = await database
        .customSelect(
          'SELECT 1 FROM $tableName WHERE remote_id = ? LIMIT 1',
          variables: [Variable<String>(serverId)],
        )
        .get();
    if (alreadyHere.isEmpty) {
      await database.customUpdate(
        'UPDATE $tableName SET remote_id = ? WHERE remote_id = ?',
        variables: [Variable<String>(serverId), Variable<String>(localId)],
        updates: {_localTableFor(tableName)},
      );
    }

    final queued =
        await (database.select(database.syncOutbox)..where(
              (row) =>
                  row.recordTableName.equals(tableName) &
                  row.recordRemoteId.equals(localId) &
                  row.status.equals(SyncOutboxStatuses.synced).not(),
            ))
            .get();
    for (final operation in queued) {
      await (database.update(
        database.syncOutbox,
      )..where((row) => row.id.equals(operation.id))).write(
        SyncOutboxCompanion(
          recordRemoteId: Value(serverId),
          payloadJson: Value(
            operation.payloadJson.replaceAll(localId, serverId),
          ),
        ),
      );
    }

    return SyncPushConflict(
      operationId: conflict.operationId,
      tableName: tableName,
      recordRemoteId: serverId,
      operationType: conflict.operationType,
      baseVersion: conflict.baseVersion,
      serverVersion: conflict.serverVersion,
      serverUpdatedAt: conflict.serverUpdatedAt,
      localPayload: conflict.localPayload,
      serverPayload: conflict.serverPayload,
      resolutionHint: conflict.resolutionHint,
    );
  }

  TableInfo<Table, dynamic> _localTableFor(String tableName) {
    return switch (tableName) {
      'daily_amal_logs' => database.dailyAmalLogs,
      'dhikr_logs' => database.dhikrLogs,
      'reading_logs' => database.readingLogs,
      'prayer_logs' => database.prayerLogs,
      'kaza_trackers' => database.kazaTrackers,
      'kaza_logs' => database.kazaLogs,
      'dua_user_states' => database.duaUserStates,
      'plan_blocks' => database.planBlocks,
      'block_day_statuses' => database.blockDayStatuses,
      'weekly_reviews' => database.weeklyReviews,
      _ => throw ArgumentError.value(tableName, 'tableName'),
    };
  }

  Future<void> _resolveSettings(
    SyncPushConflict conflict,
    Map<String, dynamic> server,
  ) async {
    // An older build pushed the app language; the server's copy is not
    // taken (deviceOnlySettingKeys).
    if (isDeviceOnlySetting(server['key']?.toString())) {
      await outboxWriter.markSynced(conflict.operationId);
      return;
    }
    final authoritativeServer = _withAuthoritativeServerUpdatedAt(
      conflict,
      server,
    );
    await _applyServerPayload(
      conflict.tableName,
      conflict.recordRemoteId,
      authoritativeServer,
      conflict.serverVersion,
    );
    await outboxWriter.markSynced(conflict.operationId);
  }

  /// Kaza counts: the server row plus what this phone changed. Two phones
  /// that each completed a kaza offline both count, where "server wins" kept
  /// only one. The pending operations of the row are folded into this one,
  /// which keeps the summed change so a further conflict adds it again.
  /// An operation without a recorded change (a delete, the month-end move
  /// every phone computes the same, an op from an older version) keeps the
  /// server's values as before.
  Future<void> _resolveCounterRow(
    SyncPushConflict conflict,
    Map<String, dynamic> server, {
    required Set<String> counterFields,
  }) async {
    final operation =
        await (database.select(database.syncOutbox)
              ..where((row) => row.operationId.equals(conflict.operationId)))
            .getSingleOrNull();
    if (operation == null) {
      // Already folded into an earlier conflict of the same row, which will
      // push the merged values.
      await _updateLocalRowSyncStatus(
        conflict.tableName,
        conflict.recordRemoteId,
        SyncRecordStatuses.pending,
      );
      return;
    }
    final ownDelta = SyncLocalDelta.read(operation.payloadJson);
    if (conflict.operationType == SyncOperationType.delete ||
        ownDelta == null) {
      await _resolveSettings(conflict, server);
      return;
    }

    var delta = ownDelta;
    final later =
        await (database.select(database.syncOutbox)
              ..where(
                (row) =>
                    row.recordTableName.equals(conflict.tableName) &
                    (row.recordRemoteId.equals(conflict.recordRemoteId) |
                        row.recordRemoteId.equals(operation.recordRemoteId)) &
                    row.operationId.equals(operation.operationId).not() &
                    row.operationType.equals(SyncOperationTypes.upsert) &
                    row.status.isIn(const [
                      SyncOutboxStatuses.pending,
                      SyncOutboxStatuses.failed,
                      SyncOutboxStatuses.conflict,
                    ]),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.createdAt)]))
            .get();
    for (final next in later) {
      final nextDelta = SyncLocalDelta.read(next.payloadJson);
      // An absolute write after it keeps its own operation and order.
      if (nextDelta == null) break;
      delta = SyncLocalDelta.combine(delta, nextDelta, counterFields);
      await (database.delete(
        database.syncOutbox,
      )..where((row) => row.id.equals(next.id))).go();
    }

    final merged = mergeCounterPayload(
      _withAuthoritativeServerUpdatedAt(conflict, server),
      delta,
      counterFields: counterFields,
    );
    await _applyServerPayload(
      conflict.tableName,
      conflict.recordRemoteId,
      merged,
      conflict.serverVersion,
    );
    await _updateOutboxPayloadAndSetPending(
      conflict.operationId,
      SyncLocalDelta.attach(merged, delta),
      conflict.serverVersion,
    );
    await _updateLocalRowSyncStatus(
      conflict.tableName,
      conflict.recordRemoteId,
      SyncRecordStatuses.pending,
    );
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
          _withAuthoritativeServerUpdatedAt(conflict, server),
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
      await _resolveSettings(conflict, server);
    }
  }

  Future<void> _resolvePrayerLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> server,
  ) async {
    // In production RPC pushes, changedFields is stripped before transmission (toJson).
    // Version mismatch conflicts on prayer_logs resolve authoritatively to the server state.
    await _resolveSettings(conflict, server);
  }

  Future<void> _resolveDailyAmalLogs(
    SyncPushConflict conflict,
    Map<String, dynamic> local,
    Map<String, dynamic> server,
  ) async {
    final localProgress = _nonNegativeDouble(
      local['completed_value'] ?? local['completedValue'],
    );
    final serverProgress = _nonNegativeDouble(
      server['completed_value'] ?? server['completedValue'],
    );
    final bool localCompleted =
        local['is_completed'] == true || local['isCompleted'] == true;
    final bool serverCompleted =
        server['is_completed'] == true || server['isCompleted'] == true;
    final mergedCompleted = localCompleted || serverCompleted;
    final localProgressWins = localProgress > serverProgress;

    final merged = _withAuthoritativeServerUpdatedAt(conflict, server);
    merged['completed_value'] = localProgressWins
        ? localProgress
        : serverProgress;
    merged['is_completed'] = mergedCompleted;

    // Keep the event metadata that belongs to progress retained from the
    // local operation. Server scalar fields otherwise remain authoritative.
    if (localProgressWins) {
      final localLoggedAt = local['logged_at'] ?? local['loggedAt'];
      if (localLoggedAt != null) {
        merged['logged_at'] = _wireDateTimeValue(localLoggedAt);
      }
    }

    if (mergedCompleted) {
      final serverCompletedAt = server['completed_at'] ?? server['completedAt'];
      final localCompletedAt = local['completed_at'] ?? local['completedAt'];
      final completedAt = serverCompleted
          ? serverCompletedAt ?? localCompletedAt
          : localCompletedAt ?? serverCompletedAt;
      if (completedAt != null) {
        merged['completed_at'] = _wireDateTimeValue(completedAt);
      }
    } else {
      merged['completed_at'] = null;
    }

    // Retry payloads use the backend's canonical snake_case contract.
    merged.remove('completedValue');
    merged.remove('isCompleted');
    merged.remove('loggedAt');
    merged.remove('completedAt');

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

    final merged = _withAuthoritativeServerUpdatedAt(conflict, server);
    merged['completed_count'] = localCount > serverCount
        ? localCount
        : serverCount;
    merged['session_count'] = localSession > serverSession
        ? localSession
        : serverSession;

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

    final merged = _withAuthoritativeServerUpdatedAt(conflict, server);
    merged['completed_value'] = localProgress > serverProgress
        ? localProgress
        : serverProgress;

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

    final merged = _withAuthoritativeServerUpdatedAt(conflict, server);
    merged['favorite'] = localFav || serverFav;
    merged['is_favorite'] = localFav || serverFav;
    merged['read'] = localRead || serverRead;
    merged['is_read'] = localRead || serverRead;
    merged['completed'] = localComp || serverComp;
    merged['is_completed'] = localComp || serverComp;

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
        // The server row's metadata merged with the phone's; never `{}`
        // over it (CLAUDE.md section 82).
        effectivePayload['metadata_json'] = ItemMetadataSync.merge(
          existing?.metadataJson,
          ItemMetadataSync.fromRemote(payload, tableName: tableName),
        );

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
              trackerItemLocalId:
                  trackerItemLocalId ?? existing?.trackerItemId ?? '',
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
              trackerItemLocalId:
                  trackerItemLocalId ?? existing?.trackerItemId ?? '',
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
              trackerItemLocalId:
                  trackerItemLocalId ?? existing?.trackerItemId ?? '',
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.readingLogs)
            .insertOnConflictUpdate(companion);
        break;

      case 'reflection_logs':
        final existing =
            await (database.select(database.gunahLogs)
                  ..where((row) => row.remoteId.equals(recordRemoteId)))
                .getSingleOrNull();
        final localId = existing?.id ?? recordRemoteId;
        final trackerItemRemoteId = const ReflectionSyncMapper()
            .trackerItemRemoteIdFromPayload(effectivePayload);
        final trackerItemLocalIdHint = const ReflectionSyncMapper()
            .trackerItemLocalIdFromPayload(effectivePayload);
        String? trackerItemLocalId;
        if (trackerItemRemoteId != null) {
          final item =
              await (database.select(database.trackerItems)
                    ..where((row) => row.remoteId.equals(trackerItemRemoteId)))
                  .getSingleOrNull();
          trackerItemLocalId = item?.id;
        }
        if (trackerItemLocalId == null && trackerItemLocalIdHint != null) {
          final item =
              await (database.select(database.trackerItems)
                    ..where((row) => row.id.equals(trackerItemLocalIdHint)))
                  .getSingleOrNull();
          trackerItemLocalId = item?.id;
        }
        final companion = const ReflectionSyncMapper()
            .payloadToCompanion(
              effectivePayload,
              trackerItemLocalId:
                  trackerItemLocalId ?? existing?.trackerItemId ?? '',
            )
            .copyWith(id: Value(localId));
        await database
            .into(database.gunahLogs)
            .insertOnConflictUpdate(companion);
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

      case 'life_categories':
      case 'plan_blocks':
      case 'block_day_statuses':
        await PlannerRemoteWriter(database).write(
          tableName,
          effectivePayload,
          remoteId: recordRemoteId,
          version: serverVersion,
          lastSyncedAt: DateTime.now().toUtc(),
        );
        break;

      case 'goals':
      case 'goal_milestones':
      case 'plan_tasks':
      case 'weekly_reviews':
      case 'focus_sessions':
        await GoalsRemoteWriter(database).write(
          tableName,
          effectivePayload,
          remoteId: recordRemoteId,
          version: serverVersion,
          lastSyncedAt: DateTime.now().toUtc(),
        );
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
      case 'life_categories':
        await (database.update(database.lifeCategories)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(LifeCategoriesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'plan_blocks':
        await (database.update(database.planBlocks)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(PlanBlocksCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'block_day_statuses':
        await (database.update(database.blockDayStatuses)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(BlockDayStatusesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'goals':
        await (database.update(database.goals)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(GoalsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'goal_milestones':
        await (database.update(database.goalMilestones)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(GoalMilestonesCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'plan_tasks':
        await (database.update(database.planTasks)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(PlanTasksCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'weekly_reviews':
        await (database.update(database.weeklyReviews)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(WeeklyReviewsCompanion(syncStatus: Value(syncStatus)));
        break;
      case 'focus_sessions':
        await (database.update(database.focusSessions)
              ..where((row) => row.remoteId.equals(recordRemoteId)))
            .write(FocusSessionsCompanion(syncStatus: Value(syncStatus)));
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
      // Set by _applyServerPayload (ItemMetadataSync.merge).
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

  Map<String, dynamic> _withAuthoritativeServerUpdatedAt(
    SyncPushConflict conflict,
    Map<String, dynamic> serverPayload,
  ) {
    final payload = Map<String, dynamic>.from(serverPayload);
    final authoritativeUpdatedAt =
        conflict.serverUpdatedAt ??
        _tryParseDateTime(
          serverPayload['serverUpdatedAt'] ??
              serverPayload['server_updated_at'],
        );

    if (authoritativeUpdatedAt != null) {
      payload['updated_at'] = authoritativeUpdatedAt.toUtc().toIso8601String();
    }

    payload.remove('serverUpdatedAt');
    payload.remove('server_updated_at');
    return payload;
  }

  DateTime? _tryParseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  double _nonNegativeDouble(dynamic value) {
    final parsed = switch (value) {
      num number => number.toDouble(),
      String text => double.tryParse(text),
      _ => null,
    };
    if (parsed == null || !parsed.isFinite || parsed < 0) return 0;
    return parsed;
  }

  String _wireDateTimeValue(dynamic value) {
    if (value is DateTime) return value.toUtc().toIso8601String();
    return value.toString();
  }

  Map<String, dynamic> _retryPayload(Map<String, dynamic> mergedPayload) {
    final payload = Map<String, dynamic>.from(mergedPayload);
    for (final key in const {
      'id',
      'user_id',
      'userId',
      'server_version',
      'serverVersion',
      'server_updated_at',
      'serverUpdatedAt',
      'source_device_id',
      'sourceDeviceId',
      'sync_status',
      'syncStatus',
      'last_synced_at',
      'lastSyncedAt',
    }) {
      payload.remove(key);
    }
    return payload;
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
        ? DateTime.tryParse(localDateStr) ?? DateTime.now().toUtc()
        : DateTime.now().toUtc();
    final createdAtStr = payload['created_at']?.toString();
    final updatedAtStr = payload['updated_at']?.toString();
    final deletedAtStr = payload['deleted_at']?.toString();
    final lastSyncedAtStr = payload['last_synced_at']?.toString();

    return PrayerLogsCompanion(
      id: Value(localId),
      remoteId: Value(remoteId),
      userId: Value(payload['user_id']?.toString()),
      createdAt: Value(
        createdAtStr != null
            ? DateTime.tryParse(createdAtStr) ?? DateTime.now().toUtc()
            : DateTime.now().toUtc(),
      ),
      updatedAt: Value(
        updatedAtStr != null
            ? DateTime.tryParse(updatedAtStr) ?? DateTime.now().toUtc()
            : DateTime.now().toUtc(),
      ),
      deletedAt: Value(
        deletedAtStr != null ? DateTime.tryParse(deletedAtStr) : null,
      ),
      version: Value((payload['version'] as num?)?.toInt() ?? 1),
      sourceDeviceId: Value(payload['source_device_id']?.toString()),
      prayerDate: Value(localDate),
      prayerName: Value(
        payload['prayer_key']?.toString() ??
            payload['prayer_name']?.toString() ??
            'fajr',
      ),
      fardRakat: Value((payload['fard_rakat'] as num?)?.toInt() ?? 2),
      fardStatus: Value(payload['fard_status']?.toString() ?? 'not_marked'),
      punctualityStatus: Value(
        payload['punctuality_status']?.toString() ?? 'not_marked',
      ),
      jamaatStatus: Value(payload['jamaat_status']?.toString() ?? 'not_marked'),
      sunnahBeforeRakat: Value(
        (payload['sunnah_before_rakat'] as num?)?.toInt() ?? 0,
      ),
      sunnahBeforeStatus: Value(
        payload['sunnah_before_status']?.toString() ?? 'not_marked',
      ),
      sunnahAfterRakat: Value(
        (payload['sunnah_after_rakat'] as num?)?.toInt() ?? 0,
      ),
      sunnahAfterStatus: Value(
        payload['sunnah_after_status']?.toString() ?? 'not_marked',
      ),
      witrRakat: Value((payload['witr_rakat'] as num?)?.toInt() ?? 0),
      witrStatus: Value(payload['witr_status']?.toString() ?? 'not_marked'),
      isJumuah: Value(
        payload['is_jumuah'] == true || payload['is_jumuah'] == 'true',
      ),
      note: Value(payload['note']?.toString()),
      syncStatus: Value(syncStatus),
      lastSyncedAt: Value(
        lastSyncedAtStr != null ? DateTime.tryParse(lastSyncedAtStr) : null,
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
    final retryPayload = _retryPayload(mergedPayload);
    await (database.update(
      database.syncOutbox,
    )..where((row) => row.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        payloadJson: Value(jsonEncode(retryPayload)),
        createdAt: Value(DateTime.now().toUtc()),
        status: const Value(SyncOutboxStatuses.pending),
        baseVersion: Value(baseVersion),
      ),
    );
  }
}

/// [server] with the counter changes of [delta] added (never below 0) and
/// any other value [delta] set (a daily target) taken from it.
Map<String, dynamic> mergeCounterPayload(
  Map<String, dynamic> server,
  Map<String, Object?> delta, {
  required Set<String> counterFields,
}) {
  final merged = Map<String, dynamic>.from(server)
    ..remove(SyncLocalDelta.payloadKey);
  for (final entry in delta.entries) {
    if (counterFields.contains(entry.key)) {
      final base = server[entry.key];
      final change = entry.value;
      final value =
          (base is num ? base.toInt() : 0) +
          (change is num ? change.toInt() : 0);
      merged[entry.key] = value < 0 ? 0 : value;
    } else {
      merged[entry.key] = entry.value;
    }
  }
  return merged;
}
