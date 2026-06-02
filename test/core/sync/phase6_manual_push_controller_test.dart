import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';

void main() {
  group('Phase6ManualPushController', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    test('loads Phase 6 outbox counts only', () async {
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.appSettings,
        status: SyncOutboxStatuses.pending,
      );
      await _insertOutboxOperation(
        database,
        index: 2,
        tableName: SyncTableNames.trackerCategories,
        status: SyncOutboxStatuses.failed,
      );
      await _insertOutboxOperation(
        database,
        index: 3,
        tableName: SyncTableNames.trackerItems,
        status: SyncOutboxStatuses.conflict,
      );
      await _insertOutboxOperation(
        database,
        index: 4,
        tableName: SyncTableNames.prayerLogs,
        status: SyncOutboxStatuses.pending,
      );

      final state = await container.read(
        phase6ManualPushControllerProvider.future,
      );

      expect(state.counts.pending, 1);
      expect(state.counts.failed, 1);
      expect(state.counts.conflict, 1);
      expect(state.lastPushAttemptAt, isNull);
      expect(state.lastPushSuccessAt, isNull);
    });

    test(
      'forcePush calls runner and records sanitized result summary',
      () async {
        var calls = 0;
        container.dispose();
        container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            syncRunPushOnceProvider.overrideWithValue(() async {
              calls += 1;
              return const SyncPushRunResult(
                status: SyncPushRunStatus.pushed,
                selectedCount: 3,
                acceptedCount: 2,
                conflictCount: 1,
                rejectedCount: 0,
              );
            }),
          ],
        );

        await container.read(phase6ManualPushControllerProvider.future);
        await container
            .read(phase6ManualPushControllerProvider.notifier)
            .forcePush();

        final state = container
            .read(phase6ManualPushControllerProvider)
            .asData!
            .value;
        final metadataDao = SyncMetadataDao(database);

        expect(calls, 1);
        expect(
          await metadataDao.getValue(SyncMetadataKeys.lastPushAt),
          isNotNull,
        );
        expect(
          await metadataDao.getValue(SyncMetadataKeys.lastSyncSuccessAt),
          isNotNull,
        );
        expect(state.lastResult?.acceptedCount, 2);
        expect(state.lastResult?.conflictCount, 1);
        expect(
          state.lastResult?.summary,
          'Accepted 2, rejected 0, conflicts 1',
        );
      },
    );
  });
}

Future<void> _insertOutboxOperation(
  AppDatabase database, {
  required int index,
  required String tableName,
  required String status,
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
          baseVersion: const Value(1),
          createdAt: Value(
            DateTime.utc(2026, 6, 1).add(Duration(minutes: index)),
          ),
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
