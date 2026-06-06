import 'dart:convert';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

import '../database/database_enums.dart';
import 'sync_outbox_dao.dart';

class SyncOutboxWriter {
  const SyncOutboxWriter(this._outboxDao);

  final SyncOutboxDao _outboxDao;

  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) {
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }
    if (payloadJson.isEmpty) {
      throw ArgumentError.value(
        payloadJson,
        'payloadJson',
        'Must not be empty for an upsert.',
      );
    }

    final finalPayload = Map<String, dynamic>.from(payloadJson);

    return _outboxDao.insertOperation(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      operationType: SyncOperationTypes.upsert,
      payloadJson: jsonEncode(finalPayload),
      baseVersion: baseVersion,
    );
  }

  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    required int baseVersion,
    Map<String, dynamic>? payloadJson,
  }) {
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }

    final Map<String, dynamic> finalPayload =
        payloadJson ?? {'remoteId': recordRemoteId, 'deleted': true};

    return _outboxDao.insertOperation(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      operationType: SyncOperationTypes.delete,
      payloadJson: jsonEncode(finalPayload),
      baseVersion: baseVersion,
    );
  }

  Future<void> markSynced(String operationId) {
    return _outboxDao.updateOperationStatus(
      operationId: operationId,
      status: SyncOutboxStatuses.synced,
    );
  }

  Future<void> markFailed(String operationId, String error) {
    return _outboxDao.updateOperationStatus(
      operationId: operationId,
      status: SyncOutboxStatuses.failed,
      errorMessage: error,
      lastAttemptAt: DateTime.now().toUtc(),
      incrementAttempt: true,
    );
  }

  Future<void> markConflict(String operationId, String conflictData) {
    return _outboxDao.updateOperationStatus(
      operationId: operationId,
      status: SyncOutboxStatuses.conflict,
      errorMessage: conflictData,
      lastAttemptAt: DateTime.now().toUtc(),
      incrementAttempt: true,
    );
  }

  /// Enqueues a new pending upsert operation or replaces the payload of an existing pending upsert
  /// if one already exists for the same table and record ID.
  Future<void> enqueueOrReplacePendingUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }
    if (payloadJson.isEmpty) {
      throw ArgumentError.value(
        payloadJson,
        'payloadJson',
        'Must not be empty for an upsert.',
      );
    }

    final existing = await _outboxDao.getPendingUpsert(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
    );

    final finalPayload = Map<String, dynamic>.from(payloadJson);
    if (existing != null) {
      await _outboxDao.deletePendingUpsertDuplicates(
        tableName: tableName,
        recordRemoteId: recordRemoteId,
        keepOperationId: existing.operationId,
      );

      // Merge changedFields if both exist
      final newFieldsList = finalPayload['changedFields'];
      if (newFieldsList is List && newFieldsList.isNotEmpty) {
        var mergedChangedFields = List<String>.from(
          newFieldsList.cast<String>(),
        );
        try {
          final existingPayload = jsonDecode(existing.payloadJson) as Map;
          final existingFields = existingPayload['changedFields'] as List?;
          if (existingFields != null) {
            final union =
                (existingFields.cast<String>().toSet()
                      ..addAll(mergedChangedFields))
                    .toList();
            mergedChangedFields = union;
          }
        } catch (_) {}
        finalPayload['changedFields'] = mergedChangedFields;
      }

      await _outboxDao.updatePayload(
        operationId: existing.operationId,
        payloadJson: jsonEncode(finalPayload),
      );
    } else {
      await _outboxDao.insertOperation(
        tableName: tableName,
        recordRemoteId: recordRemoteId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: jsonEncode(finalPayload),
        baseVersion: baseVersion,
      );
    }
  }
}
