import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  group('SyncConflicts', () {
    test(
      'insertOnConflictUpdate with same operationId updates existing row',
      () async {
        const operationId = 'op-123';

        // First insert
        final companion1 = SyncConflictsCompanion.insert(
          operationId: operationId,
          recordTableName: 'test_table',
          recordRemoteId: 'rec-1',
          operationType: 'upsert',
          serverVersion: 2,
          localPayloadJson: '{}',
          serverPayloadJson: '{}',
        );
        await database
            .into(database.syncConflicts)
            .insert(
              companion1,
              onConflict: DoUpdate(
                (old) => companion1,
                target: [database.syncConflicts.operationId],
              ),
            );

        var rows = await database.select(database.syncConflicts).get();
        expect(rows, hasLength(1));
        expect(rows.first.serverVersion, 2);
        final firstId = rows.first.id;

        // Second insert with same operationId
        final companion2 = SyncConflictsCompanion.insert(
          operationId: operationId,
          recordTableName: 'test_table',
          recordRemoteId: 'rec-1',
          operationType: 'upsert',
          serverVersion: 3, // updated
          localPayloadJson: '{"updated": true}',
          serverPayloadJson: '{}',
        );
        await database
            .into(database.syncConflicts)
            .insert(
              companion2,
              onConflict: DoUpdate(
                (old) => companion2,
                target: [database.syncConflicts.operationId],
              ),
            );

        rows = await database.select(database.syncConflicts).get();
        expect(
          rows,
          hasLength(1),
          reason: 'Should update existing row, not insert duplicate',
        );
        expect(rows.first.id, firstId, reason: 'ID should remain the same');
        expect(rows.first.serverVersion, 3, reason: 'Field should be updated');
        expect(
          rows.first.localPayloadJson,
          '{"updated": true}',
          reason: 'Field should be updated',
        );
      },
    );
  });
}
