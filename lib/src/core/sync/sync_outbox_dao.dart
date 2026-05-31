import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/database_enums.dart';
import 'sync_id_generator.dart';

class SyncOutboxDao {
  SyncOutboxDao(
    this._database, {
    SyncIdGenerator idGenerator = const SyncIdGenerator(),
  }) : _idGenerator = idGenerator;

  final AppDatabase _database;
  final SyncIdGenerator _idGenerator;

  Future<void> insertOperation({
    required String tableName,
    required String recordRemoteId,
    required String operationType,
    required String payloadJson,
    int? baseVersion,
    String? operationId,
  }) {
    final resolvedOperationId = operationId ?? _idGenerator.newOperationId();
    return _database
        .into(_database.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: Value(_idGenerator.newOperationId()),
            operationId: Value(resolvedOperationId),
            recordTableName: tableName,
            recordRemoteId: recordRemoteId,
            operationType: operationType,
            payloadJson: payloadJson,
            baseVersion: Value(baseVersion),
            createdAt: Value(DateTime.now().toUtc()),
            status: Value(SyncStatus.pending.value),
          ),
        );
  }

  Future<List<SyncOutboxData>> getPendingOperations({int limit = 50}) {
    final query = _database.select(_database.syncOutbox)
      ..where((operation) => operation.status.equals(SyncStatus.pending.value))
      ..orderBy([(operation) => OrderingTerm.asc(operation.createdAt)])
      ..limit(limit);

    return query.get();
  }

  Future<int> countPendingOperations() {
    return _countByStatus(SyncStatus.pending.value);
  }

  Future<int> countFailedOperations() {
    return _countByStatus(SyncStatus.failed.value);
  }

  Future<int> countConflictOperations() {
    return _countByStatus(SyncStatus.conflict.value);
  }

  Future<int> _countByStatus(String status) async {
    final countExpression = _database.syncOutbox.id.count();
    final query = _database.selectOnly(_database.syncOutbox)
      ..addColumns([countExpression])
      ..where(_database.syncOutbox.status.equals(status));
    final row = await query.getSingle();
    return row.read(countExpression) ?? 0;
  }
}

