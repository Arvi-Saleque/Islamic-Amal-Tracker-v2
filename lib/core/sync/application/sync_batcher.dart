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
    // Many taps on one dhikr queue many upserts of the same row; send only
    // its latest state.
    await _outboxDao.coalescePendingUpserts();

    final eligibleRows = <PendingSyncOperation>[];
    final now = _clock();
    final batchedRecordRemoteIds = <String>{};

    for (final tableName in Phase6SyncTables.hierarchy) {
      int currentOffset = 0;

      while (eligibleRows.length < batchSize) {
        final fetchLimit = batchSize - eligibleRows.length;
        final rows = await _outboxDao.getRetryableOperations(
          tableNames: {tableName},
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
            errorMessage: row.errorMessage,
          )) {
            if (database != null &&
                row.recordTableName == SyncTableNames.dhikrLogs) {
              final updatedPayload = await _resolveDhikrLogsDependencies(
                row,
                now,
                batchedRecordRemoteIds,
              );
              if (updatedPayload == null) {
                continue; // Dependency blocked
              }
              row = row.copyWith(payloadJson: updatedPayload);
            } else if (database != null &&
                (row.recordTableName == SyncTableNames.trackerItems ||
                    row.recordTableName == SyncTableNames.dhikrItems ||
                    row.recordTableName == SyncTableNames.readingItems)) {
              final updatedPayload = await _resolveTrackerItemsDependencies(
                row,
                now,
                batchedRecordRemoteIds,
              );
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

        currentOffset += rows.length;

        if (rows.length < fetchLimit) {
          break; // Reached the end of the table
        }
      }

      if (eligibleRows.length == batchSize) break;
    }

    return SyncPushRequest(deviceId: deviceId, operations: eligibleRows);
  }

  Future<String?> _resolveDhikrLogsDependencies(
    SyncOutboxData row,
    DateTime now,
    Set<String> batchedRecordRemoteIds,
  ) async {
    try {
      final map = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      final localParentId = map['tracker_item_local_id'] as String?;

      final trackerItem = localParentId != null
          ? await (database!.select(
              database!.trackerItems,
            )..where((t) => t.id.equals(localParentId))).getSingleOrNull()
          : null;

      final remoteId = trackerItem?.remoteId;
      final syncStatus = trackerItem?.syncStatus;
      final isParentInBatch =
          remoteId != null && batchedRecordRemoteIds.contains(remoteId);

      if (localParentId == null) {
        await _failDependency(
          row.operationId,
          'Dependency error: Missing tracker_item_local_id in dhikr_logs payload',
          now,
        );
        return null;
      }

      if (trackerItem == null) {
        await _failDependency(
          row.operationId,
          'Dependency error: Local parent tracker item not found for ID: $localParentId',
          now,
        );
        return null;
      }

      if (remoteId == null || !_uuidPattern.hasMatch(remoteId)) {
        if (kDebugMode) print('15. blocked: invalid remote id $remoteId');
        await _failDependency(
          row.operationId,
          'Dependency error: Parent tracker item has invalid or missing remote ID: $remoteId',
          now,
        );
        return null;
      }

      if (syncStatus != SyncStatus.synced.name && !isParentInBatch) {
        if (kDebugMode) {
          print('15. blocked: parent not synced and not in batch');
        }
        await _failDependency(
          row.operationId,
          'Dependency blocked: tracker_items parent is not synced.',
          now,
        );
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
        print(
          '15. final outgoing payload.tracker_item_id: ${map['tracker_item_id']}',
        );
        print(
          '16. final outgoing payload.dhikr_item_id: ${map['dhikr_item_id']}',
        );
        print('17. status: ALLOWED');
        print('-----------------------------');
      }

      return jsonEncode(map);
    } catch (e) {
      await _failDependency(
        row.operationId,
        'Error resolving dependencies: $e',
        now,
      );
      return null;
    }
  }

  Future<String?> _resolveTrackerItemsDependencies(
    SyncOutboxData row,
    DateTime now,
    Set<String> batchedRecordRemoteIds,
  ) async {
    try {
      final map = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      final localCategoryId = map['category_local_id'] as String?;

      if (localCategoryId != null) {
        final category = await (database!.select(
          database!.trackerCategories,
        )..where((t) => t.id.equals(localCategoryId))).getSingleOrNull();
        if (category != null) {
          final remoteId = category.remoteId;
          final syncStatus = category.syncStatus;
          final isParentInBatch = batchedRecordRemoteIds.contains(remoteId);

          if (!_uuidPattern.hasMatch(remoteId)) {
            await _failDependency(
              row.operationId,
              'Dependency error: Parent category has invalid or missing remote ID: $remoteId',
              now,
            );
            return null;
          }

          if (syncStatus != SyncStatus.synced.name && !isParentInBatch) {
            await _failDependency(
              row.operationId,
              'Dependency blocked: tracker_categories parent is not synced.',
              now,
            );
            return null;
          }

          map['category_id'] = remoteId;
          map['category_remote_id'] = remoteId;
        }
      }

      return jsonEncode(map);
    } catch (e) {
      await _failDependency(
        row.operationId,
        'Error resolving tracker item dependencies: $e',
        now,
      );
      return null;
    }
  }

  Future<void> _failDependency(
    String operationId,
    String message,
    DateTime now,
  ) async {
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
