import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../domain/phase6_sync_tables.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_limits.dart';
import '../domain/sync_push_models.dart';
import '../domain/sync_table_names.dart';
import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import 'sync_retry_policy.dart';

final class SyncBatcher {
  SyncBatcher(
    this._outboxDao, {
    this.includeFailed = false,
    SyncRetryPolicy retryPolicy = const SyncRetryPolicy(),
    DateTime Function()? clock,
    int batchSize = maxBatchSize,
    this.database,
  }) : _retryPolicy = retryPolicy,
       _clock = clock ?? _utcNow,
       batchSize = _validateBatchSize(batchSize);

  static const int maxBatchSize = SyncLimits.pushBatchSize;

  final SyncOutboxDao _outboxDao;
  final bool includeFailed;
  final SyncRetryPolicy _retryPolicy;
  final DateTime Function() _clock;
  final int batchSize;
  final AppDatabase? database;

  Future<SyncPushRequest> buildNextPushRequest({
    required String deviceId,
  }) async {
    final eligibleRows = <PendingSyncOperation>[];
    int currentOffset = 0;
    final int fetchLimit = batchSize;
    final now = _clock();
    final batchedRecordRemoteIds = <String>{};

    while (eligibleRows.length < batchSize) {
      final rows = await _outboxDao.getRetryableOperations(
        tableNames: Phase6SyncTables.allowed,
        includeFailed: includeFailed,
        limit: fetchLimit,
        offset: currentOffset,
      );

      if (rows.isEmpty) break;

      for (var row in rows) {
        if (_retryPolicy.isEligible(
          status: row.status,
          attemptCount: row.attemptCount,
          lastAttemptAt: row.lastAttemptAt,
          now: now,
        )) {
          
          if (database != null && row.recordTableName == SyncTableNames.dhikrLogs) {
            final updatedPayload = await _resolveDhikrLogsDependencies(row, now, batchedRecordRemoteIds);
            if (updatedPayload == null) {
              continue; // Dependency blocked
            }
            row = row.copyWith(payloadJson: updatedPayload);
          } else {
            if (!_hasValidForeignKeys(row.payloadJson)) {
              await _failDependency(
                row.operationId,
                'Dependency error: Invalid or missing remote tracker_item_id in payload.',
                now,
              );
              continue;
            }
          }

          eligibleRows.add(_toPendingSyncOperation(row));
          batchedRecordRemoteIds.add(row.recordRemoteId);
          if (eligibleRows.length == batchSize) break;
        }
      }

      currentOffset += fetchLimit;

      if (rows.length < fetchLimit) {
        break; // Reached the end of the table
      }
    }

    return SyncPushRequest(
      deviceId: deviceId,
      operations: eligibleRows,
    );
  }

  Future<String?> _resolveDhikrLogsDependencies(SyncOutboxData row, DateTime now, Set<String> batchedRecordRemoteIds) async {
    try {
      final map = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      final localParentId = map['tracker_item_local_id'] as String?;
      
      final trackerItem = localParentId != null 
          ? await (database!.select(database!.trackerItems)..where((t) => t.id.equals(localParentId))).getSingleOrNull() 
          : null;

      final remoteId = trackerItem?.remoteId;
      final syncStatus = trackerItem?.syncStatus;
      final isParentInBatch = remoteId != null && batchedRecordRemoteIds.contains(remoteId);

      if (kDebugMode) {
        print('--- DHIKR LOGS PUSH DEBUG ---');
        print('1. outbox row id: ${row.operationId}');
        print('2. table name: ${row.recordTableName}');
        print('3. operation type: ${row.operationType}');
        print('4. raw outbox payload JSON: ${row.payloadJson}');
        print('5. payload.tracker_item_id: ${map['tracker_item_id']}');
        print('6. payload.tracker_item_local_id: ${map['tracker_item_local_id']}');
        print('7. payload.tracker_item_remote_id: ${map['tracker_item_remote_id']}');
        print('8. payload.dhikr_item_id: ${map['dhikr_item_id']}');
        print('9. payload.dhikr_item_local_id: ${map['dhikr_item_local_id']}');
        print('10. payload.dhikr_item_remote_id: ${map['dhikr_item_remote_id']}');
        print('11. local tracker_items lookup key used: $localParentId');
        print('12. local tracker_items row found or not: ${trackerItem != null}');
        print('13. local tracker_items.local id: ${trackerItem?.id}');
        print('14. local tracker_items.remoteId: $remoteId');
        print('14a. local tracker_items.syncStatus: $syncStatus');
        print('14b. parent is in same push batch: $isParentInBatch');
      }
      
      if (localParentId == null) {
        if (kDebugMode) print('15. blocked: missing local parent id in payload');
        await _failDependency(row.operationId, 'Dependency error: Missing tracker_item_local_id in dhikr_logs payload', now);
        return null;
      }

      if (trackerItem == null) {
        if (kDebugMode) print('15. blocked: local parent row missing');
        await _failDependency(row.operationId, 'Dependency error: Local parent tracker item not found for ID: $localParentId', now);
        return null;
      }

      if (remoteId == null || !_uuidPattern.hasMatch(remoteId)) {
        if (kDebugMode) print('15. blocked: invalid remote id $remoteId');
        await _failDependency(row.operationId, 'Dependency error: Parent tracker item has invalid or missing remote ID: $remoteId', now);
        return null;
      }

      if (syncStatus != SyncStatus.synced.name && !isParentInBatch) {
        if (kDebugMode) print('15. blocked: parent not synced and not in batch');
        await _failDependency(row.operationId, 'Dependency blocked: tracker_items parent is not synced.', now);
        return null;
      }
      
      // Dhikr tracker items are synced to the remote dhikr_items table,
      // not the remote tracker_items table. Therefore this remoteId must
      // NOT be written into dhikr_logs.tracker_item_id, because that column
      // has an FK to public.tracker_items(id).
      map['tracker_item_id'] = null;

// Keep this populated because the remote dhikr_logs schema requires it.
// Do not use this field as the FK. The actual FK-safe dhikr parent is dhikr_item_id.
map['tracker_item_remote_id'] = remoteId;

// The real remote parent for dhikr_logs is dhikr_items.id.
map['dhikr_item_id'] = remoteId;
map['dhikr_item_remote_id'] = remoteId;

      if (kDebugMode) {
        print('15. final outgoing payload.tracker_item_id: ${map['tracker_item_id']}');
        print('16. final outgoing payload.dhikr_item_id: ${map['dhikr_item_id']}');
        print('17. status: ALLOWED');
        print('-----------------------------');
      }
      
      return jsonEncode(map);
    } catch (e) {
      await _failDependency(row.operationId, 'Error resolving dependencies: $e', now);
      return null;
    }
  }

  Future<void> _failDependency(String operationId, String message, DateTime now) async {
    await _outboxDao.updateOperationStatus(
      operationId: operationId,
      status: SyncOutboxStatuses.failed,
      errorMessage: message,
      lastAttemptAt: now,
      incrementAttempt: true,
    );
  }

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  static bool _hasValidForeignKeys(String payloadJson) {
    try {
      final map = jsonDecode(payloadJson) as Map<String, dynamic>;
      final trackerItemId = map['tracker_item_id'];
      if (trackerItemId != null) {
        if (trackerItemId is! String || !_uuidPattern.hasMatch(trackerItemId)) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static int _validateBatchSize(int value) {
    if (value < 1 || value > maxBatchSize) {
      throw ArgumentError.value(
        value,
        'batchSize',
        'Must be between 1 and $maxBatchSize.',
      );
    }
    return value;
  }

  static PendingSyncOperation _toPendingSyncOperation(SyncOutboxData row) {
    return PendingSyncOperation(
      operationId: row.operationId,
      tableName: row.recordTableName,
      recordRemoteId: row.recordRemoteId,
      operationType: SyncOperationType.fromWireName(row.operationType),
      baseVersion: row.baseVersion,
      payloadJson: row.payloadJson,
      createdAt: row.createdAt,
    );
  }
}

DateTime _utcNow() => DateTime.now().toUtc();

