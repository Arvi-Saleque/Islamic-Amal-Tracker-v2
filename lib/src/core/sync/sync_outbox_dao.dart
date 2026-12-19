import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_limits.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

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

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  Future<void> insertOperation({
    required String tableName,
    required String recordRemoteId,
    required String operationType,
    required String payloadJson,
    int? baseVersion,
    String? operationId,
    String? status,
  }) {
    if (tableName.trim().isEmpty) {
      throw ArgumentError.value(tableName, 'tableName', 'Must not be empty.');
    }
    if (!SyncTableNames.isAllowed(tableName)) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed for sync.',
      );
    }
    if (recordRemoteId.trim().isEmpty) {
      throw ArgumentError.value(
        recordRemoteId,
        'recordRemoteId',
        'Must not be empty.',
      );
    }
    if (!_uuidPattern.hasMatch(recordRemoteId)) {
      throw ArgumentError.value(
        recordRemoteId,
        'recordRemoteId',
        'Must be a valid UUID.',
      );
    }
    if (!SyncOperationTypes.allowed.contains(operationType)) {
      throw ArgumentError.value(
        operationType,
        'operationType',
        'Must be one of ${SyncOperationTypes.allowed.join(', ')}.',
      );
    }
    final resolvedStatus = status ?? SyncOutboxStatuses.pending;
    if (!SyncOutboxStatuses.allowed.contains(resolvedStatus)) {
      throw ArgumentError.value(
        resolvedStatus,
        'status',
        'Must be one of ${SyncOutboxStatuses.allowed.join(', ')}.',
      );
    }
    if (operationId != null && !_uuidPattern.hasMatch(operationId)) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'Must be a valid UUID v4.',
      );
    }
    if (baseVersion != null && baseVersion < 0) {
      throw ArgumentError.value(
        baseVersion,
        'baseVersion',
        'Must be non-negative.',
      );
    }

    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is! Map<String, dynamic>) {
        throw ArgumentError.value(
          payloadJson,
          'payloadJson',
          'Must decode to a JSON object.',
        );
      }
    } catch (e) {
      throw ArgumentError.value(
        payloadJson,
        'payloadJson',
        'Must be a valid JSON string: $e',
      );
    }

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
            status: Value(resolvedStatus),
          ),
        );
  }

  Future<List<SyncOutboxData>> getPendingOperations({
    int limit = SyncLimits.pushBatchSize,
  }) {
    final query = _database.select(_database.syncOutbox)
      ..where(
        (operation) => operation.status.equals(SyncOutboxStatuses.pending),
      )
      ..orderBy([(operation) => OrderingTerm.asc(operation.createdAt)])
      ..limit(limit);

    return query.get();
  }

  Future<List<SyncOutboxData>> getRetryableOperations({
    required Set<String> tableNames,
    bool includeFailed = false,
    int? limit = SyncLimits.pushBatchSize,
    int offset = 0,
  }) {
    if (tableNames.isEmpty) {
      return Future.value(const <SyncOutboxData>[]);
    }
    for (final tableName in tableNames) {
      if (!SyncTableNames.isAllowed(tableName)) {
        throw ArgumentError.value(
          tableName,
          'tableNames',
          'Table "$tableName" is not allowed for sync.',
        );
      }
    }
    if (limit != null && limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Must be positive.');
    }

    final statuses = {
      SyncOutboxStatuses.pending,
      if (includeFailed) SyncOutboxStatuses.failed,
    };
    final query = _database.select(_database.syncOutbox)
      ..where(
        (operation) =>
            operation.recordTableName.isIn(tableNames) &
            operation.status.isIn(statuses),
      )
      ..orderBy([(operation) => OrderingTerm.asc(operation.createdAt)]);
    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    return query.get();
  }

  Future<int> countPendingOperations() {
    return _countByStatus(SyncOutboxStatuses.pending);
  }

  Stream<int> watchPendingCount() {
    final countExpression = _database.syncOutbox.id.count();
    final query = _database.selectOnly(_database.syncOutbox)
      ..addColumns([countExpression])
      ..where(_database.syncOutbox.status.equals(SyncOutboxStatuses.pending));
    return query.watchSingle().map((row) => row.read(countExpression) ?? 0);
  }

  Future<int> countFailedOperations() {
    return _countByStatus(SyncOutboxStatuses.failed);
  }

  Future<int> countConflictOperations() {
    return _countByStatus(SyncOutboxStatuses.conflict);
  }

  Future<int> _countByStatus(String status) async {
    final countExpression = _database.syncOutbox.id.count();
    final query = _database.selectOnly(_database.syncOutbox)
      ..addColumns([countExpression])
      ..where(_database.syncOutbox.status.equals(status));
    final row = await query.getSingle();
    return row.read(countExpression) ?? 0;
  }

  Future<int> resetStaleSyncingOperations({required DateTime threshold}) async {
    final statement =
        await (_database.update(_database.syncOutbox)..where(
              (tbl) =>
                  tbl.status.equals(SyncOutboxStatuses.syncing) &
                  tbl.lastAttemptAt.isSmallerThanValue(threshold),
            ))
            .write(
              const SyncOutboxCompanion(
                status: Value(SyncOutboxStatuses.pending),
              ),
            );
    return statement;
  }

  Future<int> deletePermanentlyFailedOperations() async {
    const maxAttempts = 5; // Use same value as SyncRetryPolicy
    return (_database.delete(_database.syncOutbox)..where(
          (tbl) =>
              tbl.status.equals(SyncOutboxStatuses.failed) &
              tbl.attemptCount.isBiggerOrEqualValue(maxAttempts),
        ))
        .go();
  }

  Future<void> updateOperationStatus({
    required String operationId,
    required String status,
    String? errorMessage,
    DateTime? lastAttemptAt,
    bool incrementAttempt = false,
  }) async {
    if (operationId.trim().isEmpty) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'Must not be empty.',
      );
    }
    if (!_uuidPattern.hasMatch(operationId)) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'Must be a valid UUID.',
      );
    }
    if (!SyncOutboxStatuses.allowed.contains(status)) {
      throw ArgumentError.value(
        status,
        'status',
        'Must be one of ${SyncOutboxStatuses.allowed.join(', ')}.',
      );
    }

    final query = _database.select(_database.syncOutbox)
      ..where((tbl) => tbl.operationId.equals(operationId));
    final existing = await query.getSingleOrNull();
    if (existing == null) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'Operation not found.',
      );
    }

    final newAttemptCount = incrementAttempt
        ? existing.attemptCount + 1
        : existing.attemptCount;

    await (_database.update(
      _database.syncOutbox,
    )..where((tbl) => tbl.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        status: Value(status),
        errorMessage: Value(errorMessage),
        lastAttemptAt: Value(lastAttemptAt),
        attemptCount: Value(newAttemptCount),
      ),
    );
  }

  /// Finds an existing pending upsert operation for the given table and record ID.
  Future<SyncOutboxData?> getPendingUpsert({
    required String tableName,
    required String recordRemoteId,
  }) async {
    final query = _database.select(_database.syncOutbox)
      ..where(
        (tbl) =>
            tbl.recordTableName.equals(tableName) &
            tbl.recordRemoteId.equals(recordRemoteId) &
            tbl.operationType.equals(SyncOperationTypes.upsert) &
            tbl.status.equals(SyncOutboxStatuses.pending),
      )
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]);
    final rows = await query.get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> deletePendingUpsertDuplicates({
    required String tableName,
    required String recordRemoteId,
    required String keepOperationId,
  }) {
    return (_database.delete(_database.syncOutbox)..where(
          (tbl) =>
              tbl.recordTableName.equals(tableName) &
              tbl.recordRemoteId.equals(recordRemoteId) &
              tbl.operationType.equals(SyncOperationTypes.upsert) &
              tbl.status.equals(SyncOutboxStatuses.pending) &
              tbl.operationId.equals(keepOperationId).not(),
        ))
        .go();
  }

  /// Updates the JSON payload and timestamp of a specific outbox operation.
  Future<void> updatePayload({
    required String operationId,
    required String payloadJson,
  }) {
    return (_database.update(
      _database.syncOutbox,
    )..where((tbl) => tbl.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        payloadJson: Value(payloadJson),
        createdAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Checks if there are active pending or syncing operations for the given record.
  Future<bool> hasPendingOperationsForRecord({
    required String tableName,
    required String recordRemoteId,
    String? alternateRemoteId,
    String? excludeOperationId,
  }) async {
    final query = _database.select(_database.syncOutbox)
      ..where((tbl) {
        Expression<bool> predicate =
            tbl.recordTableName.equals(tableName) &
            (tbl.status.equals(SyncOutboxStatuses.pending) |
                tbl.status.equals(SyncOutboxStatuses.syncing));

        if (alternateRemoteId != null && alternateRemoteId != recordRemoteId) {
          predicate =
              predicate &
              (tbl.recordRemoteId.equals(recordRemoteId) |
                  tbl.recordRemoteId.equals(alternateRemoteId));
        } else {
          predicate = predicate & tbl.recordRemoteId.equals(recordRemoteId);
        }

        if (excludeOperationId != null) {
          predicate =
              predicate & tbl.operationId.equals(excludeOperationId).not();
        }

        return predicate;
      });

    final rows = await query.get();
    return rows.isNotEmpty;
  }

  /// Tables whose upserts always carry the row's whole current state (no
  /// counter deltas), so several queued upserts of one row can be sent as
  /// one. A dhikr tap queues one upsert; a burst of 33 taps would otherwise
  /// be 33 operations on the server.
  static const Set<String> coalescedUpsertTables = {SyncTableNames.dhikrLogs};

  /// Folds the pending upserts of each row of [tableNames] into one: the
  /// newest one (its payload is the row's latest state) is kept with the
  /// base version of the oldest (the version the server still has), and the
  /// older ones are removed. Runs before a push batch is built, in one
  /// transaction; new writes only ever insert rows, so nothing being typed
  /// meanwhile is lost. A row that also has a pending delete is left alone.
  /// Returns how many operations were removed.
  Future<int> coalescePendingUpserts({
    Set<String> tableNames = coalescedUpsertTables,
  }) {
    if (tableNames.isEmpty) return Future.value(0);
    return _database.transaction(() async {
      final rows =
          await (_database.select(_database.syncOutbox)
                ..where(
                  (tbl) =>
                      tbl.recordTableName.isIn(tableNames) &
                      tbl.status.equals(SyncOutboxStatuses.pending),
                )
                // Insertion order: several taps can share one createdAt.
                ..orderBy([
                  (_) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
                ]))
              .get();

      final byRecord = <String, List<SyncOutboxData>>{};
      for (final row in rows) {
        byRecord
            .putIfAbsent(
              '${row.recordTableName}|${row.recordRemoteId}',
              () => [],
            )
            .add(row);
      }

      var removed = 0;
      for (final ops in byRecord.values) {
        if (ops.length < 2) continue;
        if (ops.any((op) => op.operationType != SyncOperationTypes.upsert)) {
          continue;
        }
        final oldest = ops.first;
        final newest = ops.last;
        if (newest.baseVersion != oldest.baseVersion) {
          await (_database.update(
            _database.syncOutbox,
          )..where((tbl) => tbl.id.equals(newest.id))).write(
            SyncOutboxCompanion(baseVersion: Value(oldest.baseVersion)),
          );
        }
        final olderIds = [
          for (final op in ops)
            if (op.id != newest.id) op.id,
        ];
        removed += await (_database.delete(
          _database.syncOutbox,
        )..where((tbl) => tbl.id.isIn(olderIds))).go();
      }
      return removed;
    });
  }

  /// After an earlier operation for a record was accepted at [serverVersion],
  /// moves the later ones onto the server's version line while keeping their
  /// order: the next edit gets [serverVersion], the one after it
  /// [serverVersion] + 1, and so on. Setting them all to [serverVersion] made
  /// every edit after the first conflict and the newest one was lost.
  Future<void> rebasePendingOperationsAfterAccepted({
    required String tableName,
    required String recordRemoteId,
    String? alternateRemoteId,
    required int? acceptedBaseVersion,
    required int serverVersion,
    String? excludeOperationId,
  }) async {
    final query = _database.select(_database.syncOutbox)
      ..where((tbl) {
        Expression<bool> predicate =
            tbl.recordTableName.equals(tableName) &
            (tbl.status.equals(SyncOutboxStatuses.pending) |
                tbl.status.equals(SyncOutboxStatuses.syncing));
        if (alternateRemoteId != null && alternateRemoteId != recordRemoteId) {
          predicate =
              predicate &
              (tbl.recordRemoteId.equals(recordRemoteId) |
                  tbl.recordRemoteId.equals(alternateRemoteId));
        } else {
          predicate = predicate & tbl.recordRemoteId.equals(recordRemoteId);
        }
        if (excludeOperationId != null) {
          predicate =
              predicate & tbl.operationId.equals(excludeOperationId).not();
        }
        return predicate;
      });

    for (final row in await query.get()) {
      final newBase = rebasedBaseVersion(
        operationBaseVersion: row.baseVersion,
        acceptedBaseVersion: acceptedBaseVersion,
        serverVersion: serverVersion,
      );
      await (_database.update(_database.syncOutbox)
            ..where((tbl) => tbl.id.equals(row.id)))
          .write(SyncOutboxCompanion(baseVersion: Value(newBase)));
    }
  }

  /// Rebases the baseVersion of pending operations for a record when an earlier operation succeeds.
  Future<void> rebasePendingOperationsBaseVersion({
    required String tableName,
    required String recordRemoteId,
    String? alternateRemoteId,
    required int newBaseVersion,
    String? excludeOperationId,
  }) async {
    final query = _database.update(_database.syncOutbox)
      ..where((tbl) {
        Expression<bool> predicate =
            tbl.recordTableName.equals(tableName) &
            (tbl.status.equals(SyncOutboxStatuses.pending) |
                tbl.status.equals(SyncOutboxStatuses.syncing));

        if (alternateRemoteId != null && alternateRemoteId != recordRemoteId) {
          predicate =
              predicate &
              (tbl.recordRemoteId.equals(recordRemoteId) |
                  tbl.recordRemoteId.equals(alternateRemoteId));
        } else {
          predicate = predicate & tbl.recordRemoteId.equals(recordRemoteId);
        }

        if (excludeOperationId != null) {
          predicate =
              predicate & tbl.operationId.equals(excludeOperationId).not();
        }

        return predicate;
      });

    await query.write(SyncOutboxCompanion(baseVersion: Value(newBaseVersion)));
  }
}

/// The base version for a later operation of a record after an earlier one
/// (base [acceptedBaseVersion]) was accepted at [serverVersion].
int rebasedBaseVersion({
  required int? operationBaseVersion,
  required int? acceptedBaseVersion,
  required int serverVersion,
}) {
  if (operationBaseVersion == null || acceptedBaseVersion == null) {
    return serverVersion;
  }
  final editsInBetween = operationBaseVersion - acceptedBaseVersion - 1;
  return serverVersion + (editsInBetween > 0 ? editsInBetween : 0);
}
