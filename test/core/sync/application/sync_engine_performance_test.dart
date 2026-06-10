import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_id_generator.dart';
import 'package:drift/native.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncBatcher batcher;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database, idGenerator: const SyncIdGenerator());
    batcher = SyncBatcher(outboxDao, batchSize: 50);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'SyncBatcher efficiently processes 1000 pending operations without fetching all at once',
    () async {
      // Insert 1000 pending operations
      for (int i = 0; i < 1000; i++) {
        // Create a valid record UUID
        final recordRemoteId =
            '11111111-2222-4333-8444-55555555${i.toString().padLeft(4, '0')}';
        await outboxDao.insertOperation(
          tableName: 'tracker_items',
          recordRemoteId: recordRemoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: '{"id": "$recordRemoteId"}',
        );
      }

      // Verify 1000 pending operations exist
      final totalCount = await outboxDao.countPendingOperations();
      expect(totalCount, 1000);

      // Run batcher
      final request = await batcher.buildNextPushRequest(
        deviceId: 'test-device',
      );

      // Should return exactly 50
      expect(request.operations.length, 50);
    },
  );
}
