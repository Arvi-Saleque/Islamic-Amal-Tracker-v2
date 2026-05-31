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
    required Map<String, dynamic> payload,
    int? baseVersion,
  }) {
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }
    if (payload.isEmpty) {
      throw ArgumentError.value(payload, 'payload', 'Must not be empty for an upsert.');
    }
    return _outboxDao.insertOperation(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      operationType: SyncOperationTypes.upsert,
      payloadJson: jsonEncode(payload),
      baseVersion: baseVersion,
    );
  }

  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    int? baseVersion,
  }) {
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }
    return _outboxDao.insertOperation(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      operationType: SyncOperationTypes.delete,
      payloadJson: jsonEncode({
        'remoteId': recordRemoteId,
        'deleted': true,
      }),
      baseVersion: baseVersion,
    );
  }
}

