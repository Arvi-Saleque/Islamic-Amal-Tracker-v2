import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

class _MockAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthInitial();
}

void main() {
  group('Phase6ManualPushController', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authNotifierProvider.overrideWith(_MockAuthNotifier.new),
        ],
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
        tableName: SyncTableNames.reminderCategories,
        status: SyncOutboxStatuses.pending,
      );
      await _insertOutboxOperation(
        database,
        index: 5,
        tableName: SyncTableNames.trackerItems,
        status: SyncOutboxStatuses.failed,
        operationType: SyncOperationTypes.delete,
        errorMessage:
            'sync failed with token eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.not-safe-to-show',
      );
      final metadataDao = SyncMetadataDao(database);
      await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '99');
      await metadataDao.setValue(
        SyncMetadataKeys.lastSyncSuccessAt,
        DateTime.utc(2026, 6, 1, 14).toIso8601String(),
      );

      final state = await container.read(
        phase6ManualPushControllerProvider.future,
      );

      expect(state.counts.pending, 2);
      expect(state.counts.failed, 2);
      expect(state.counts.conflict, 1);
      expect(state.diagnostics.totalPendingOutboxCount, 2);
      expect(state.diagnostics.phase6PendingOutboxCount, 2);
      expect(
        state.diagnostics.pendingTableCounts.map((count) => count.label),
        [
          SyncTableNames.appSettings,
          SyncTableNames.reminderCategories,
        ].map((tableName) => '$tableName (1)'),
      );
      expect(
        state.diagnostics.pendingOperationTypeCounts.map(
          (count) => count.label,
        ),
        ['${SyncOperationTypes.upsert} (2)'],
      );
      expect(
        state.diagnostics.lastSafeErrorMessage,
        contains('<redacted_jwt>'),
      );
      expect(state.lastPullCursor, '99');
      expect(state.lastSyncSuccessAt, isNotNull);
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
            authNotifierProvider.overrideWith(_MockAuthNotifier.new),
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

    test('forcePull calls runPullOnce through controller boundary', () async {
      var calls = 0;
      container.dispose();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authNotifierProvider.overrideWith(_MockAuthNotifier.new),
          syncRunPullOnceProvider.overrideWithValue(() async {
            calls += 1;
            return const SyncPullRunResult(
              status: SyncPullRunStatus.pulled,
              changeCount: 2,
              serverCursor: '42',
            );
          }),
        ],
      );

      await container.read(phase6ManualPushControllerProvider.future);
      await container
          .read(phase6ManualPushControllerProvider.notifier)
          .forcePull();

      final state = container
          .read(phase6ManualPushControllerProvider)
          .asData!
          .value;
      final metadataDao = SyncMetadataDao(database);

      expect(calls, 1);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPullAt),
        isNotNull,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPullSuccessAt),
        isNotNull,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastSyncSuccessAt),
        isNotNull,
      );
      expect(state.lastPullResult?.changeCount, 2);
      expect(state.lastPullResult?.serverCursor, '42');
      expect(state.lastPullResult?.summary, 'Pulled 2 remote changes');
    });

    test('forceSync runs push first, then pull', () async {
      final calls = <String>[];
      container.dispose();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authNotifierProvider.overrideWith(_MockAuthNotifier.new),
          syncRunPushOnceProvider.overrideWithValue(() async {
            calls.add('push');
            return const SyncPushRunResult(
              status: SyncPushRunStatus.noOp,
              selectedCount: 0,
              acceptedCount: 0,
              conflictCount: 0,
              rejectedCount: 0,
            );
          }),
          syncRunPullOnceProvider.overrideWithValue(() async {
            calls.add('pull');
            return const SyncPullRunResult.noOp(serverCursor: '7');
          }),
        ],
      );

      await container.read(phase6ManualPushControllerProvider.future);
      await container
          .read(phase6ManualPushControllerProvider.notifier)
          .forceSync();

      final state = container
          .read(phase6ManualPushControllerProvider)
          .asData!
          .value;
      final metadataDao = SyncMetadataDao(database);

      expect(calls, ['push', 'pull']);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPushSuccessAt),
        isNotNull,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPullSuccessAt),
        isNotNull,
      );
      expect(state.lastResult?.status, SyncPushRunStatus.noOp);
      expect(state.lastPullResult?.status, SyncPullRunStatus.noOp);
    });

    test(
      'automatic sync metadata exposes a sanitized reactive health state',
      () async {
        final metadataDao = SyncMetadataDao(database);
        await metadataDao.setValue(
          SyncMetadataKeys.lastAutoSyncStatus,
          'failed',
        );
        await metadataDao.setValue(
          SyncMetadataKeys.lastAutoSyncError,
          'Authorization: Bearer unsafe-token',
        );

        await container.read(phase6ManualPushControllerProvider.future);
        final health = container.read(autoSyncHealthProvider);

        expect(health.status, AutoSyncHealthStatus.failed);
        expect(health.errorMessage, contains('<redacted>'));
        expect(health.errorMessage, isNot(contains('unsafe-token')));
      },
    );
  });
}

Future<void> _insertOutboxOperation(
  AppDatabase database, {
  required int index,
  required String tableName,
  required String status,
  String operationType = SyncOperationTypes.upsert,
  String? errorMessage,
}) {
  return database
      .into(database.syncOutbox)
      .insert(
        SyncOutboxCompanion.insert(
          id: Value(_rowId(index)),
          operationId: Value(_operationId(index)),
          recordTableName: tableName,
          recordRemoteId: _recordRemoteId(index),
          operationType: operationType,
          payloadJson: '{"index":$index}',
          baseVersion: const Value(1),
          createdAt: Value(
            DateTime.utc(2026, 6, 1).add(Duration(minutes: index)),
          ),
          status: Value(status),
          lastAttemptAt: errorMessage == null
              ? const Value.absent()
              : Value(
                  DateTime.utc(2026, 6, 1, 12).add(Duration(minutes: index)),
                ),
          errorMessage: Value(errorMessage),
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
