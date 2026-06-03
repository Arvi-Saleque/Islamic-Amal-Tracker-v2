import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';

void main() {
  group('SyncBatcher', () {
    late AppDatabase database;
    late SyncOutboxDao outboxDao;
    late SyncBatcher batcher;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      outboxDao = SyncOutboxDao(database);
      batcher = SyncBatcher(outboxDao);
    });

    tearDown(() async {
      await database.close();
    });

    test('handles empty outbox', () async {
      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.deviceId, _deviceId);
      expect(request.operations, isEmpty);
    });

    test('returns max 50 operations', () async {
      final oldest = DateTime.utc(2026, 6, 1);
      for (var index = 0; index < 55; index += 1) {
        await _insertOutboxOperation(
          database,
          index: index,
          tableName: SyncTableNames.trackerItems,
          createdAt: oldest.add(Duration(minutes: index)),
        );
      }

      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.operations, hasLength(SyncBatcher.maxBatchSize));
      expect(request.operations.first.operationId, _operationId(0));
      expect(request.operations.last.operationId, _operationId(49));
    });

    test('orders oldest first', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.appSettings,
        createdAt: DateTime.utc(2026, 6, 1, 12),
      );
      await _insertOutboxOperation(
        database,
        index: 2,
        tableName: SyncTableNames.trackerCategories,
        createdAt: DateTime.utc(2026, 6, 1, 10),
      );
      await _insertOutboxOperation(
        database,
        index: 3,
        tableName: SyncTableNames.trackerItems,
        createdAt: DateTime.utc(2026, 6, 1, 11),
      );

      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.operations.map((operation) => operation.operationId), [
        _operationId(2),
        _operationId(3),
        _operationId(1),
      ]);
    });

    test('includes Phase 9 tables and excludes unsupported tables', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.reminderCategories,
        createdAt: DateTime.utc(2026, 6, 1, 9),
      );
      await _insertOutboxOperation(
        database,
        index: 2,
        tableName: SyncTableNames.readingLogs,
        createdAt: DateTime.utc(2026, 6, 1, 10),
      );
      await _insertOutboxOperation(
        database,
        index: 3,
        tableName: SyncTableNames.reflectionLogs,
        createdAt: DateTime.utc(2026, 6, 1, 11),
      );
      await _insertOutboxOperation(
        database,
        index: 4,
        tableName: SyncTableNames.reminderRules,
        createdAt: DateTime.utc(2026, 6, 1, 12),
      );
      await _insertOutboxOperation(
        database,
        index: 5,
        tableName: SyncTableNames.appSettings,
        createdAt: DateTime.utc(2026, 6, 1, 13),
      );

      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.operations.map((operation) => operation.tableName), [
        SyncTableNames.reminderCategories,
        SyncTableNames.readingLogs,
        SyncTableNames.reminderRules,
        SyncTableNames.appSettings,
      ]);
      expect(request.operations.map((operation) => operation.operationId), [
        _operationId(1),
        _operationId(2),
        _operationId(4),
        _operationId(5),
      ]);
    });

    test('excludes synced operations', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.appSettings,
        status: SyncOutboxStatuses.synced,
        createdAt: DateTime.utc(2026, 6, 1, 9),
      );
      await _insertOutboxOperation(
        database,
        index: 2,
        tableName: SyncTableNames.trackerItems,
        status: SyncOutboxStatuses.pending,
        createdAt: DateTime.utc(2026, 6, 1, 10),
      );

      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.operations, hasLength(1));
      expect(request.operations.single.operationId, _operationId(2));
    });

    test('excludes conflict operations', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.appSettings,
        status: SyncOutboxStatuses.conflict,
        createdAt: DateTime.utc(2026, 6, 1, 9),
      );

      final request = await batcher.buildNextPushRequest(deviceId: _deviceId);

      expect(request.operations, isEmpty);
    });

    test('includes failed operations only when retry policy allows', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.appSettings,
        status: SyncOutboxStatuses.failed,
        createdAt: DateTime.utc(2026, 6, 1, 9),
      );

      final defaultRequest = await batcher.buildNextPushRequest(
        deviceId: _deviceId,
      );
      final retryingBatcher = SyncBatcher(outboxDao, includeFailed: true);
      final retryRequest = await retryingBatcher.buildNextPushRequest(
        deviceId: _deviceId,
      );

      expect(defaultRequest.operations, isEmpty);
      expect(retryRequest.operations, hasLength(1));
      expect(retryRequest.operations.single.operationId, _operationId(1));
    });

    test(
      'ineligible failed operations do not crowd out pending rows',
      () async {
        final now = DateTime.utc(2026, 6, 1, 12);
        final oldest = DateTime.utc(2026, 6, 1, 9);
        for (var index = 0; index < 50; index += 1) {
          await _insertOutboxOperation(
            database,
            index: index,
            tableName: SyncTableNames.appSettings,
            status: SyncOutboxStatuses.failed,
            createdAt: oldest.add(Duration(minutes: index)),
            attemptCount: 1,
            lastAttemptAt: now.subtract(const Duration(seconds: 5)),
          );
        }
        await _insertOutboxOperation(
          database,
          index: 99,
          tableName: SyncTableNames.trackerItems,
          createdAt: now,
        );

        final retryingBatcher = SyncBatcher(
          outboxDao,
          includeFailed: true,
          clock: () => now,
        );
        final request = await retryingBatcher.buildNextPushRequest(
          deviceId: _deviceId,
        );

        expect(request.operations, hasLength(1));
        expect(request.operations.single.operationId, _operationId(99));
      },
    );
  });
}

const _deviceId = '123e4567-e89b-42d3-a456-426614174001';

Future<void> _insertOutboxOperation(
  AppDatabase database, {
  required int index,
  required String tableName,
  required DateTime createdAt,
  String status = SyncOutboxStatuses.pending,
  int attemptCount = 0,
  DateTime? lastAttemptAt,
}) {
  return database
      .into(database.syncOutbox)
      .insert(
        SyncOutboxCompanion.insert(
          id: Value(_rowId(index)),
          operationId: Value(_operationId(index)),
          recordTableName: tableName,
          recordRemoteId: _recordRemoteId(index),
          operationType: SyncOperationTypes.upsert,
          payloadJson: '{"index":$index}',
          baseVersion: Value(index),
          createdAt: Value(createdAt),
          attemptCount: Value(attemptCount),
          lastAttemptAt: Value(lastAttemptAt),
          status: Value(status),
        ),
      );
}

String _rowId(int index) {
  return '10000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';
}

String _operationId(int index) {
  return '20000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';
}

String _recordRemoteId(int index) {
  return '30000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';
}
