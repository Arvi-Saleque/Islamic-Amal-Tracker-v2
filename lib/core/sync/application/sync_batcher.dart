import '../domain/phase6_sync_tables.dart';
import '../domain/sync_enums.dart';
import '../domain/sync_push_models.dart';
import '../../../src/core/database/app_database.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';

final class SyncBatcher {
  SyncBatcher(
    this._outboxDao, {
    this.includeFailed = false,
    int batchSize = maxBatchSize,
  }) : batchSize = _validateBatchSize(batchSize);

  static const int maxBatchSize = 50;

  final SyncOutboxDao _outboxDao;
  final bool includeFailed;
  final int batchSize;

  Future<SyncPushRequest> buildNextPushRequest({
    required String deviceId,
  }) async {
    final rows = await _outboxDao.getRetryableOperations(
      tableNames: Phase6SyncTables.allowed,
      includeFailed: includeFailed,
      limit: batchSize,
    );

    return SyncPushRequest(
      deviceId: deviceId,
      operations: rows.map(_toPendingSyncOperation).toList(growable: false),
    );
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
