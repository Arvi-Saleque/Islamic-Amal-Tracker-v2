import 'dart:convert';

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
    return _outboxDao.insertOperation(
      tableName: tableName,
      recordRemoteId: recordRemoteId,
      operationType: SyncOperationTypes.delete,
      payloadJson: const JsonEncoder().convert({'deleted': true}),
      baseVersion: baseVersion,
    );
  }
}

