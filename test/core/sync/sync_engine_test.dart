import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase6_sync_local_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_limits.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';

void main() {
  group('SyncEngine.runPushOnce', () {
    late AppDatabase database;
    late SyncOutboxDao outboxDao;
    late SyncMetadataDao metadataDao;
    late SyncMetadataRepository metadataRepository;
    late _FakeAuthRepository authRepository;
    late _FakeConnectivityChecker connectivityChecker;
    late _FakeSyncPushClient pushClient;
    late SyncAccountGenerationGuard accountGenerationGuard;
    late SyncEngine engine;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      outboxDao = SyncOutboxDao(database);
      metadataDao = SyncMetadataDao(database);
      metadataRepository = SyncMetadataRepository(
        metadataDao,
        SyncDeviceIdService(
          metadataDao,
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      authRepository = _FakeAuthRepository(user: _authUser);
      connectivityChecker = _FakeConnectivityChecker(isOnlineValue: true);
      pushClient = _FakeSyncPushClient();
      accountGenerationGuard = SyncAccountGenerationGuard();
      engine = _buildEngine(
        database: database,
        outboxDao: outboxDao,
        metadataRepository: metadataRepository,
        authRepository: authRepository,
        connectivityChecker: connectivityChecker,
        pushClient: pushClient,
        accountGenerationGuard: accountGenerationGuard,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('no auth skips without marking operations failed', () async {
      authRepository.user = null;
      await _persistDeviceId(metadataRepository);
      await _insertOutboxOperation(database, index: 1);

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      expect(result.status, SyncPushRunStatus.skippedNoAuth);
      expect(pushClient.requests, isEmpty);
      expect(operation.status, SyncOutboxStatuses.pending);
      expect(operation.attemptCount, 0);
    });

    test('offline skips without marking operations failed', () async {
      connectivityChecker.isOnlineValue = false;
      await _persistDeviceId(metadataRepository);
      await _insertOutboxOperation(database, index: 1);

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      expect(result.status, SyncPushRunStatus.skippedOffline);
      expect(pushClient.requests, isEmpty);
      expect(operation.status, SyncOutboxStatuses.pending);
      expect(operation.attemptCount, 0);
    });

    test(
      'logout pause drains a running push and skips new engine work',
      () async {
        await _persistDeviceId(metadataRepository);
        connectivityChecker.onlineEntered = Completer<void>();
        connectivityChecker.onlineGate = Completer<void>();

        final running = engine.runPushOnce();
        await connectivityChecker.onlineEntered!.future;
        var drained = false;
        final pause = engine.pauseForSignOut().then((_) => drained = true);
        expect(
          (await engine.runPullOnce()).status,
          SyncPullRunStatus.skippedNoAuth,
        );
        expect(drained, isFalse);

        connectivityChecker.onlineGate!.complete();
        await running;
        await pause;
        expect(drained, isTrue);
        engine.resumeAfterSignOutAttempt();
        expect((await engine.runPushOnce()).status, SyncPushRunStatus.noOp);
      },
    );

    test('empty batch returns clean no-op result', () async {
      await _persistDeviceId(metadataRepository);

      final result = await engine.runPushOnce();

      expect(result.status, SyncPushRunStatus.noOp);
      expect(result.selectedCount, 0);
      expect(pushClient.requests, isEmpty);
    });

    test('accepted marks outbox synced', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.response = SyncPushResponse(
        accepted: [
          SyncPushAccepted(
            operationId: _operationId(1),
            tableName: SyncTableNames.appSettings,
            recordRemoteId: _recordRemoteId(1),
            serverVersion: 9,
          ),
        ],
        conflicts: const [],
        rejected: const [],
      );

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      expect(result.status, SyncPushRunStatus.pushed);
      expect(operation.status, SyncOutboxStatuses.synced);
      expect(operation.errorMessage, isNull);
      expect(operation.attemptCount, 1);
      expect(operation.lastAttemptAt?.toUtc(), _now);
    });

    test('accepted marks local row synced with server timestamp', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      final serverUpdatedAt = DateTime.utc(2026, 6, 2, 11, 59);
      pushClient.response = SyncPushResponse(
        accepted: [
          SyncPushAccepted(
            operationId: _operationId(1),
            serverVersion: 7,
            serverUpdatedAt: serverUpdatedAt,
          ),
        ],
        conflicts: const [],
        rejected: const [],
      );

      await engine.runPushOnce();

      final setting = await _setting(database, 1);
      expect(setting.syncStatus, SyncRecordStatuses.synced);
      expect(setting.lastSyncedAt?.toUtc(), _now);
      expect(setting.version, 7);
      expect(setting.updatedAt.toUtc(), serverUpdatedAt);
    });

    test(
      'rejected marks outbox failed and leaves local row unsynced',
      () async {
        await _persistDeviceId(metadataRepository);
        await _insertSetting(database, index: 1);
        await _insertOutboxOperation(database, index: 1);
        pushClient.response = SyncPushResponse(
          accepted: const [],
          conflicts: const [],
          rejected: [
            const SyncPushRejected(
              operationId: _operationIdOne,
              reasonCode: 'invalid_payload',
              message: 'Payload was rejected.',
            ),
          ],
        );

        final result = await engine.runPushOnce();

        final operation = await _operation(database, 1);
        final setting = await _setting(database, 1);
        expect(result.rejectedCount, 1);
        expect(operation.status, SyncOutboxStatuses.failed);
        // Server refusals are marked, so they can be told apart from
        // network failures (Y8).
        expect(
          operation.errorMessage,
          'server_rejected:invalid_payload: Payload was rejected.',
        );
        expect(operation.attemptCount, 1);
        expect(setting.syncStatus, SyncRecordStatuses.pending);
      },
    );

    test('scalar conflict applies authoritative server state', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      final serverUpdatedAt = DateTime.utc(2026, 6, 2, 12, 1);
      pushClient.response = SyncPushResponse(
        accepted: const [],
        conflicts: [
          SyncPushConflict(
            operationId: _operationId(1),
            tableName: SyncTableNames.appSettings,
            recordRemoteId: _recordRemoteId(1),
            operationType: SyncOperationType.upsert,
            baseVersion: 1,
            serverVersion: 8,
            serverUpdatedAt: serverUpdatedAt,
            localPayload: const {'key': 'app.setting.1', 'value': 'value-1'},
            serverPayload: const {
              'key': 'app.setting.1',
              'value': 'server',
              'version': 8,
            },
            resolutionHint: 'version_mismatch',
          ),
        ],
        rejected: const [],
      );

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      final setting = await _setting(database, 1);
      expect(result.conflictCount, 1);
      expect(operation.status, SyncOutboxStatuses.synced);
      expect(operation.errorMessage, isNull);
      expect(setting.value, 'server');
      expect(setting.syncStatus, SyncRecordStatuses.synced);
      expect(setting.version, 8);
      expect(setting.updatedAt.toUtc(), serverUpdatedAt);

      final conflictRecord = await database
          .select(database.syncConflicts)
          .getSingle();
      expect(conflictRecord.recordTableName, SyncTableNames.appSettings);
      expect(conflictRecord.recordRemoteId, _recordRemoteId(1));
      expect(
        conflictRecord.resolutionStatus,
        SyncConflictResolutionStatus.autoResolved,
      );
    });

    test(
      'daily amal conflict retries merged maximum progress and syncs it',
      () async {
        await _persistDeviceId(metadataRepository);
        await _insertDailyAmalSyncFixture(database, localProgress: 5);

        final serverUpdatedAt = DateTime.utc(2026, 6, 2, 12, 1);
        pushClient.responseFactory = (request) {
          final operation = request.operations.single;
          if (pushClient.requests.length == 1) {
            return SyncPushResponse(
              accepted: const [],
              conflicts: [
                SyncPushConflict(
                  operationId: operation.operationId,
                  tableName: SyncTableNames.dailyAmalLogs,
                  recordRemoteId: operation.recordRemoteId,
                  operationType: SyncOperationType.upsert,
                  baseVersion: 1,
                  serverVersion: 2,
                  serverUpdatedAt: serverUpdatedAt,
                  localPayload:
                      jsonDecode(operation.payloadJson) as Map<String, dynamic>,
                  serverPayload: {
                    'remote_id': operation.recordRemoteId,
                    'tracker_item_id': _dailyAmalItemRemoteId,
                    'local_date': '2026-06-02',
                    'completed_value': 4,
                    'is_completed': false,
                    'completed_at': null,
                    'logged_at': '2026-06-02T11:00:00.000Z',
                    'note': 'server note',
                    'created_at': '2026-06-02T08:00:00.000Z',
                    'updated_at': '2026-06-02T11:00:00.000Z',
                    'version': 2,
                    'server_version': 2,
                    'source_device_id': 'server-device',
                  },
                  resolutionHint: 'version_mismatch',
                ),
              ],
              rejected: const [],
            );
          }
          return SyncPushResponse(
            accepted: [
              SyncPushAccepted(
                operationId: operation.operationId,
                tableName: SyncTableNames.dailyAmalLogs,
                recordRemoteId: operation.recordRemoteId,
                serverVersion: 3,
                serverUpdatedAt: DateTime.utc(2026, 6, 2, 12, 2),
              ),
            ],
            conflicts: const [],
            rejected: const [],
          );
        };

        final conflictResult = await engine.runPushOnce();

        expect(conflictResult.conflictCount, 1);
        final pendingRetry = await _operation(database, 1);
        final pendingPayload =
            jsonDecode(pendingRetry.payloadJson) as Map<String, dynamic>;
        expect(pendingRetry.status, SyncOutboxStatuses.pending);
        expect(pendingRetry.baseVersion, 2);
        expect(pendingPayload['completed_value'], 5);
        expect(pendingPayload['is_completed'], isFalse);
        expect(pendingPayload, isNot(contains('isCompleted')));
        expect(pendingPayload, isNot(contains('server_version')));

        final retryEngine = _buildEngine(
          database: database,
          outboxDao: outboxDao,
          metadataRepository: metadataRepository,
          authRepository: authRepository,
          connectivityChecker: connectivityChecker,
          pushClient: pushClient,
          accountGenerationGuard: accountGenerationGuard,
          clock: () => _now.add(const Duration(seconds: 11)),
        );
        final retryResult = await retryEngine.runPushOnce();

        expect(retryResult.acceptedCount, 1);
        expect(pushClient.requests, hasLength(2));
        final sentRetryPayload =
            jsonDecode(pushClient.requests.last.operations.single.payloadJson)
                as Map<String, dynamic>;
        expect(sentRetryPayload['completed_value'], 5);
        expect(sentRetryPayload['is_completed'], isFalse);
        expect(sentRetryPayload, isNot(contains('isCompleted')));

        final syncedOperation = await _operation(database, 1);
        final syncedLog = await (database.select(
          database.dailyAmalLogs,
        )..where((row) => row.remoteId.equals(_recordRemoteId(1)))).getSingle();
        expect(syncedOperation.status, SyncOutboxStatuses.synced);
        expect(syncedOperation.attemptCount, 2);
        expect(syncedLog.completedValue, 5);
        expect(syncedLog.syncStatus, SyncRecordStatuses.synced);
        expect(syncedLog.version, 3);
        expect(syncedLog.updatedAt.toUtc(), DateTime.utc(2026, 6, 2, 12, 2));
      },
    );

    test('transient error preserves retryable operation payload', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.error = const TransientSyncPushException('offline timeout');

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      expect(result.status, SyncPushRunStatus.failed);
      expect(operation.status, SyncOutboxStatuses.failed);
      expect(operation.errorMessage, 'offline timeout');
      expect(operation.attemptCount, 1);
      expect(operation.lastAttemptAt?.toUtc(), _now);
      expect(jsonDecode(operation.payloadJson), {'index': 1});
    });

    test(
      'omitted backend result marks operation failed and retryable',
      () async {
        await _persistDeviceId(metadataRepository);
        await _insertSetting(database, index: 1);
        await _insertSetting(database, index: 2);
        await _insertOutboxOperation(database, index: 1);
        await _insertOutboxOperation(database, index: 2);
        pushClient.response = SyncPushResponse(
          accepted: [SyncPushAccepted(operationId: _operationId(1))],
          conflicts: const [],
          rejected: const [],
        );

        final result = await engine.runPushOnce();

        final acceptedOperation = await _operation(database, 1);
        final omittedOperation = await _operation(database, 2);
        expect(result.status, SyncPushRunStatus.pushed);
        expect(acceptedOperation.status, SyncOutboxStatuses.synced);
        expect(omittedOperation.status, SyncOutboxStatuses.failed);
        expect(
          omittedOperation.errorMessage,
          SyncEngine.omittedOperationResultMessage,
        );
        expect(omittedOperation.attemptCount, 1);
        expect(omittedOperation.lastAttemptAt?.toUtc(), _now);

        pushClient.responseFactory = (request) {
          return SyncPushResponse(
            accepted: [
              for (final operation in request.operations)
                SyncPushAccepted(operationId: operation.operationId),
            ],
            conflicts: const [],
            rejected: const [],
          );
        };
        pushClient.response = null;

        final retryEngine = _buildEngine(
          database: database,
          outboxDao: outboxDao,
          metadataRepository: metadataRepository,
          authRepository: authRepository,
          connectivityChecker: connectivityChecker,
          pushClient: pushClient,
          clock: () => _now.add(const Duration(seconds: 11)),
        );

        await retryEngine.runPushOnce();

        expect(pushClient.requests.last.operations, hasLength(1));
        expect(
          pushClient.requests.last.operations.single.operationId,
          _operationId(2),
        );
        expect(
          (await _operation(database, 2)).status,
          SyncOutboxStatuses.synced,
        );
      },
    );

    test('pushes max batch size 50', () async {
      await _persistDeviceId(metadataRepository);
      for (var index = 0; index < 55; index += 1) {
        await _insertOutboxOperation(
          database,
          index: index,
          tableName: SyncTableNames.trackerItems,
        );
      }
      pushClient.responseFactory = (request) {
        return SyncPushResponse(
          accepted: [
            for (final operation in request.operations)
              SyncPushAccepted(operationId: operation.operationId),
          ],
          conflicts: const [],
          rejected: const [],
        );
      };

      final result = await engine.runPushOnce();

      expect(result.selectedCount, 55);
      expect(pushClient.requests, hasLength(2));
      expect(pushClient.requests.first.operations, hasLength(50));
      expect(pushClient.requests.last.operations, hasLength(5));
    });

    test('non-Phase-6 table is not pushed', () async {
      await _persistDeviceId(metadataRepository);
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: 'fake_unsupported_table',
      );
      await _insertOutboxOperation(
        database,
        index: 2,
        tableName: SyncTableNames.appSettings,
      );
      pushClient.response = SyncPushResponse(
        accepted: [SyncPushAccepted(operationId: _operationId(2))],
        conflicts: const [],
        rejected: const [],
      );

      final result = await engine.runPushOnce();

      final nonPhase6Operation = await _operation(database, 1);
      expect(result.selectedCount, 1);
      expect(
        pushClient.requests.single.operations.single.tableName,
        SyncTableNames.appSettings,
      );
      expect(nonPhase6Operation.status, SyncOutboxStatuses.pending);
    });

    test('sensitive conflict fields are redacted', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      final serverUpdatedAt = DateTime.utc(2026, 6, 2, 12, 2);
      pushClient.response = SyncPushResponse(
        accepted: const [],
        conflicts: [
          SyncPushConflict(
            operationId: _operationId(1),
            tableName: SyncTableNames.appSettings,
            recordRemoteId: _recordRemoteId(1),
            operationType: SyncOperationType.upsert,
            baseVersion: 1,
            serverVersion: 8,
            serverUpdatedAt: serverUpdatedAt,
            localPayload: const {
              'key': 'app.setting.1',
              'value': 'value-1',
              'notes': 'Super secret local note',
            },
            serverPayload: const {
              'key': 'app.setting.1',
              'value': 'server',
              'version': 8,
              'notes': 'Super secret server note',
            },
            resolutionHint: 'version_mismatch',
          ),
        ],
        rejected: const [],
      );

      final result = await engine.runPushOnce();

      expect(result.conflictCount, 1);
      final operation = await _operation(database, 1);
      expect(operation.status, SyncOutboxStatuses.synced);
      expect(operation.errorMessage, isNull);

      final conflictRecord = await database
          .select(database.syncConflicts)
          .getSingle();
      expect(conflictRecord.recordTableName, SyncTableNames.appSettings);
      expect(
        conflictRecord.resolutionStatus,
        SyncConflictResolutionStatus.autoResolved,
      );

      // Persisted conflict diagnostics stay redacted even when the conflict is
      // auto-resolved immediately.
      expect(conflictRecord.localPayloadJson, isNot(contains('Super secret')));
      expect(conflictRecord.localPayloadJson, contains('[REDACTED]'));
      expect(conflictRecord.serverPayloadJson, isNot(contains('Super secret')));
      expect(conflictRecord.serverPayloadJson, contains('[REDACTED]'));
    });
    test('push sync sends pending operations in batches of 50', () async {
      await _persistDeviceId(metadataRepository);
      for (int i = 0; i < 120; i++) {
        await _insertSetting(database, index: i);
        await _insertOutboxOperation(database, index: i);
      }

      pushClient.responseFactory = (request) {
        return SyncPushResponse(
          accepted: request.operations
              .map((op) => SyncPushAccepted(operationId: op.operationId))
              .toList(),
          conflicts: const [],
          rejected: const [],
        );
      };

      final result = await engine.runPushOnce();

      expect(pushClient.requests, hasLength(3));
      expect(pushClient.requests[0].operations, hasLength(50));
      expect(pushClient.requests[1].operations, hasLength(50));
      expect(pushClient.requests[2].operations, hasLength(20));

      expect(result.status, SyncPushRunStatus.pushed);
      expect(result.selectedCount, 120);
      expect(result.acceptedCount, 120);

      final pendingCount = await outboxDao.countPendingOperations();
      expect(pendingCount, 0);

      final syncingCount =
          await (database.select(database.syncOutbox)
                ..where((tbl) => tbl.status.equals(SyncOutboxStatuses.syncing)))
              .get()
              .then((rows) => rows.length);
      expect(syncingCount, 0);
    });

    test('push sync does not load unlimited operations', () async {
      await _persistDeviceId(metadataRepository);
      for (int i = 0; i < 51; i++) {
        await _insertSetting(database, index: i);
        await _insertOutboxOperation(database, index: i);
      }

      await engine.runPushOnce();

      expect(pushClient.requests, isNotEmpty);
      expect(
        pushClient.requests.first.operations.length,
        lessThanOrEqualTo(50),
      );
    });

    test('stale syncing operations are recovered', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(
        database,
        index: 1,
        status: SyncOutboxStatuses.syncing,
      );
      await database
          .update(database.syncOutbox)
          .write(
            SyncOutboxCompanion(
              lastAttemptAt: Value(_now.subtract(const Duration(minutes: 20))),
            ),
          );

      await engine.runPushOnce();

      final operation = await _operation(database, 1);
      expect(operation.status, SyncOutboxStatuses.failed);
      expect(operation.attemptCount, 1);
    });

    test('conflict operations are not auto-retried as pending', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(
        database,
        index: 1,
        status: SyncOutboxStatuses.conflict,
      );

      final result = await engine.runPushOnce();

      expect(result.status, SyncPushRunStatus.noOp);
      expect(pushClient.requests, isEmpty);

      final operation = await _operation(database, 1);
      expect(operation.status, SyncOutboxStatuses.conflict);
    });

    test('network failure does not lose operations', () async {
      await _persistDeviceId(metadataRepository);
      for (int i = 0; i < 60; i++) {
        await _insertSetting(database, index: i);
        await _insertOutboxOperation(database, index: i);
      }

      pushClient.error = const TransientSyncPushException('Network error');

      final result = await engine.runPushOnce();

      expect(result.status, SyncPushRunStatus.failed);
      expect(result.selectedCount, 50);

      final pendingCount = await outboxDao.countPendingOperations();
      final failedCount = await outboxDao.countFailedOperations();

      expect(pendingCount, 10);
      expect(failedCount, 50);

      final totalRows = await database
          .select(database.syncOutbox)
          .get()
          .then((rows) => rows.length);
      expect(totalRows, 60);
    });

    test('late push response is rejected after account switch', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.entered = Completer<void>();
      pushClient.gate = Completer<void>();
      pushClient.response = SyncPushResponse(
        accepted: const [SyncPushAccepted(operationId: _operationIdOne)],
        conflicts: const [],
        rejected: const [],
      );

      final running = engine.runPushOnce();
      await pushClient.entered!.future;
      const nextUser = AuthUser(
        id: '123e4567-e89b-42d3-a456-426614174100',
        email: 'next@example.com',
      );
      authRepository.user = nextUser;
      accountGenerationGuard.activateUser(nextUser.id);
      pushClient.gate!.complete();

      final result = await running;
      final operation = await _operation(database, 1);
      final setting = await _setting(database, 1);
      expect(result.status, SyncPushRunStatus.skippedStaleAccount);
      expect(operation.status, SyncOutboxStatuses.syncing);
      expect(setting.syncStatus, SyncRecordStatuses.pending);
    });

    test('same-account reauthentication invalidates an older push', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.entered = Completer<void>();
      pushClient.gate = Completer<void>();

      final running = engine.runPushOnce();
      await pushClient.entered!.future;
      accountGenerationGuard
        ..invalidate()
        ..activateUser(_userId);
      pushClient.gate!.complete();

      final result = await running;
      expect(result.status, SyncPushRunStatus.skippedStaleAccount);
      expect(
        (await _operation(database, 1)).status,
        SyncOutboxStatuses.syncing,
      );
    });

    test('concurrent push requests share one network run', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.entered = Completer<void>();
      pushClient.gate = Completer<void>();
      pushClient.response = SyncPushResponse(
        accepted: const [SyncPushAccepted(operationId: _operationIdOne)],
        conflicts: const [],
        rejected: const [],
      );

      final first = engine.runPushOnce();
      await pushClient.entered!.future;
      final second = engine.runPushOnce();
      expect(identical(first, second), isTrue);
      pushClient.gate!.complete();

      final results = await Future.wait([first, second]);
      expect(pushClient.requests, hasLength(1));
      expect(
        results.every((result) => result.status == SyncPushRunStatus.pushed),
        isTrue,
      );
    });

    test('push and pull network runs are serialized', () async {
      final pullClient = _FakeSyncPullClient()..entered = Completer<void>();
      engine = _buildEngine(
        database: database,
        outboxDao: outboxDao,
        metadataRepository: metadataRepository,
        authRepository: authRepository,
        connectivityChecker: connectivityChecker,
        pushClient: pushClient,
        pullClient: pullClient,
        accountGenerationGuard: accountGenerationGuard,
      );
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.entered = Completer<void>();
      pushClient.gate = Completer<void>();
      pushClient.response = SyncPushResponse(
        accepted: const [SyncPushAccepted(operationId: _operationIdOne)],
        conflicts: const [],
        rejected: const [],
      );

      final push = engine.runPushOnce();
      await pushClient.entered!.future;
      final pull = engine.runPullOnce();
      await Future<void>.delayed(Duration.zero);
      expect(pullClient.requests, isEmpty);

      pushClient.gate!.complete();
      await push;
      await pullClient.entered!.future;
      await pull;
      expect(pullClient.requests, hasLength(1));
    });

    test(
      'hitting max push loop limit with remaining operations reports pushed with hasMore true',
      () async {
        await _persistDeviceId(metadataRepository);
        final totalOps = (SyncLimits.maxPushBatchesPerRun + 1) * 50;
        for (int i = 0; i < totalOps; i++) {
          await _insertSetting(database, index: i);
          await _insertOutboxOperation(database, index: i);
        }

        pushClient.responseFactory = (request) {
          return SyncPushResponse(
            accepted: request.operations
                .map((op) => SyncPushAccepted(operationId: op.operationId))
                .toList(),
            conflicts: const [],
            rejected: const [],
          );
        };

        final firstResult = await engine.runPushOnce();

        expect(firstResult.status, SyncPushRunStatus.pushed);
        expect(firstResult.selectedCount, 1000);
        expect(firstResult.acceptedCount, 1000);
        expect(firstResult.hasMore, isTrue);
        expect(firstResult.hasMoreWork, isTrue);
        expect(pushClient.requests, hasLength(20));

        final pendingAfterFirst = await outboxDao.countPendingOperations();
        expect(pendingAfterFirst, 50);

        final secondResult = await engine.runPushOnce();
        expect(secondResult.status, SyncPushRunStatus.pushed);
        expect(secondResult.selectedCount, 50);
        expect(secondResult.acceptedCount, 50);
        expect(secondResult.hasMore, isFalse);
        expect(secondResult.hasMoreWork, isFalse);

        final pendingAfterSecond = await outboxDao.countPendingOperations();
        expect(pendingAfterSecond, 0);
      },
    );

    test(
      'interleaved local edit during push preserves row pending status and rebases newer operation',
      () async {
        await _persistDeviceId(metadataRepository);
        // 1. Initial setting created and Op 1 queued
        await _insertSetting(database, index: 1);
        await _insertOutboxOperation(database, index: 1);

        pushClient.entered = Completer<void>();
        pushClient.gate = Completer<void>();
        final serverUpdatedOp1 = DateTime.utc(2026, 6, 2, 11, 59);
        pushClient.response = SyncPushResponse(
          accepted: [
            SyncPushAccepted(
              operationId: _operationId(1),
              tableName: SyncTableNames.appSettings,
              recordRemoteId: _recordRemoteId(1),
              serverVersion: 1,
              serverUpdatedAt: serverUpdatedOp1,
            ),
          ],
          conflicts: const [],
          rejected: const [],
        );

        // 2. Start push (Op 1 enters pushClient)
        final pushFuture = engine.runPushOnce();
        await pushClient.entered!.future;

        // 3. User edits the same setting locally while push is in flight
        final localEditTimestamp = DateTime.utc(2026, 6, 2, 12, 5);
        await (database.update(
          database.appSettings,
        )..where((row) => row.remoteId.equals(_recordRemoteId(1)))).write(
          AppSettingsCompanion(
            value: const Value('newer_local_value'),
            syncStatus: const Value(SyncRecordStatuses.pending),
            updatedAt: Value(localEditTimestamp),
            version: const Value(2),
          ),
        );

        // Enqueue Op 2 for this second edit (index: 2, same recordRemoteId)
        await database
            .into(database.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                id: Value(_rowId(2)),
                operationId: Value(_operationId(2)),
                recordTableName: SyncTableNames.appSettings,
                recordRemoteId: _recordRemoteId(1),
                operationType: SyncOperationTypes.upsert,
                payloadJson:
                    '{"key":"app.setting.1","value":"newer_local_value"}',
                baseVersion: const Value(0),
                createdAt: Value(localEditTimestamp),
                status: const Value(SyncOutboxStatuses.pending),
              ),
            );

        // 4. Release Op 1 push response
        pushClient.gate!.complete();
        final firstResult = await pushFuture;
        expect(firstResult.status, SyncPushRunStatus.pushed);

        // Op 1 is now marked synced in outbox
        final op1 = await _operation(database, 1);
        expect(op1.status, SyncOutboxStatuses.synced);

        // Op 2 has its baseVersion rebased to Op 1's serverVersion (1)
        final op2 = await _operation(database, 2);
        expect(op2.status, SyncOutboxStatuses.pending);
        expect(op2.baseVersion, 1);

        // The local row MUST still be pending with its newer local value and timestamp!
        final settingAfterOp1 = await _setting(database, 1);
        expect(settingAfterOp1.syncStatus, SyncRecordStatuses.pending);
        expect(settingAfterOp1.value, 'newer_local_value');
        expect(settingAfterOp1.updatedAt.toUtc(), localEditTimestamp);

        // 5. Subsequent push runs Op 2
        pushClient.entered = null;
        pushClient.gate = null;
        pushClient.response = SyncPushResponse(
          accepted: [
            SyncPushAccepted(
              operationId: _operationId(2),
              tableName: SyncTableNames.appSettings,
              recordRemoteId: _recordRemoteId(1),
              serverVersion: 2,
              serverUpdatedAt: DateTime.utc(2026, 6, 2, 12, 6),
            ),
          ],
          conflicts: const [],
          rejected: const [],
        );

        final secondResult = await engine.runPushOnce();
        expect(secondResult.status, SyncPushRunStatus.pushed);

        // Now both ops are synced and local row is finally synced!
        final op2After = await _operation(database, 2);
        expect(op2After.status, SyncOutboxStatuses.synced);

        final settingAfterOp2 = await _setting(database, 1);
        expect(settingAfterOp2.syncStatus, SyncRecordStatuses.synced);
        expect(settingAfterOp2.version, 2);
      },
    );
  });

  group('SyncEngine.runPullOnce', () {
    late AppDatabase database;
    late SyncOutboxDao outboxDao;
    late SyncMetadataDao metadataDao;
    late SyncMetadataRepository metadataRepository;
    late _FakeAuthRepository authRepository;
    late _FakeConnectivityChecker connectivityChecker;
    late _FakeSyncPushClient pushClient;
    late _FakeSyncPullClient pullClient;
    late SyncAccountGenerationGuard accountGenerationGuard;
    late SyncEngine engine;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      outboxDao = SyncOutboxDao(database);
      metadataDao = SyncMetadataDao(database);
      metadataRepository = SyncMetadataRepository(
        metadataDao,
        SyncDeviceIdService(
          metadataDao,
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      authRepository = _FakeAuthRepository(user: _authUser);
      connectivityChecker = _FakeConnectivityChecker(isOnlineValue: true);
      pushClient = _FakeSyncPushClient();
      pullClient = _FakeSyncPullClient();
      accountGenerationGuard = SyncAccountGenerationGuard();
      engine = _buildEngine(
        database: database,
        outboxDao: outboxDao,
        metadataRepository: metadataRepository,
        authRepository: authRepository,
        connectivityChecker: connectivityChecker,
        pushClient: pushClient,
        pullClient: pullClient,
        accountGenerationGuard: accountGenerationGuard,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('pull sync processes multiple pages when hasMore is true', () async {
      await _persistDeviceId(metadataRepository);
      await metadataRepository.setLastPullCursor('initial_cursor');

      var pageCount = 0;
      pullClient.responseFactory = (request) {
        pageCount++;
        final hasMore = pageCount < 3;
        final serverCursor = 'cursor_page_$pageCount';
        return SyncPullResponse(
          serverCursor: serverCursor,
          changes: [
            if (pageCount == 1)
              SyncPullChange(
                tableName: SyncTableNames.appSettings,
                remoteId: 'remote_$pageCount',
                operation: SyncOperationType.upsert,
                serverVersion: pageCount,
                version: pageCount,
                deletedAt: null,
                payload: {
                  'key': 'key_$pageCount',
                  'value': 'val',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                },
              ),
            if (pageCount == 2)
              SyncPullChange(
                tableName: SyncTableNames.trackerCategories,
                remoteId: 'cat_$pageCount',
                operation: SyncOperationType.upsert,
                serverVersion: pageCount,
                version: pageCount,
                deletedAt: null,
                payload: {
                  'name': 'Category $pageCount',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                },
              ),
            if (pageCount == 3)
              SyncPullChange(
                tableName: SyncTableNames.appSettings,
                remoteId: 'remote_$pageCount',
                operation: SyncOperationType.upsert,
                serverVersion: pageCount,
                version: pageCount,
                deletedAt: null,
                payload: {
                  'key': 'key_$pageCount',
                  'value': 'val',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                },
              ),
          ],
          hasMore: hasMore,
        );
      };

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.pulled);
      expect(result.changeCount, 3);
      expect(pullClient.requests, hasLength(3));

      expect(pullClient.requests[0].sinceCursor, 'initial_cursor');
      expect(pullClient.requests[1].sinceCursor, 'cursor_page_1');
      expect(pullClient.requests[2].sinceCursor, 'cursor_page_2');

      final finalCursor = await metadataRepository.getLastPullCursor();
      expect(finalCursor, 'cursor_page_3');
    });

    test('pull sync breaks loop when hasMore is false', () async {
      await _persistDeviceId(metadataRepository);

      pullClient.responseFactory = (request) {
        return SyncPullResponse(
          serverCursor: 'final_cursor',
          changes: const [],
          hasMore: false,
        );
      };

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.noOp);
      expect(pullClient.requests, hasLength(1));
    });

    test('pull sync does not advance cursor if local apply fails', () async {
      await _persistDeviceId(metadataRepository);
      await metadataRepository.setLastPullCursor('safe_cursor');

      var pageCount = 0;
      pullClient.responseFactory = (request) {
        pageCount++;
        return SyncPullResponse(
          serverCursor: 'cursor_page_$pageCount',
          changes: [
            SyncPullChange(
              tableName: SyncTableNames.appSettings,
              remoteId: 'remote_1',
              operation: SyncOperationType.upsert,
              serverVersion: 1,
              version: 1,
              deletedAt: null,
              payload: {
                'key': 'k_$pageCount',
                'value': 'v1',
                // Page 2 has an invalid date to cause a local apply crash
                'created_at': pageCount == 2
                    ? 'invalid_date'
                    : '2026-06-01T00:00:00Z',
                'updated_at': '2026-06-01T00:00:00Z',
                'user_id': _userId,
              },
            ),
          ],
          hasMore: true,
        );
      };

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.failed);
      expect(pullClient.requests, hasLength(2));

      // The cursor should be safe at cursor_page_1 since the first page succeeded
      final cursor = await metadataRepository.getLastPullCursor();
      expect(cursor, 'cursor_page_1');
    });

    test('pull does not overwrite pending local row', () async {
      await _persistDeviceId(metadataRepository);

      // 1. Insert a local row with status = pending
      await _insertSetting(database, index: 99);
      final localBefore = await database
          .select(database.appSettings)
          .getSingle();
      expect(localBefore.syncStatus, SyncRecordStatuses.pending);

      // 2. Mock a pull response that updates this same row
      pullClient.responseFactory = (request) {
        return SyncPullResponse(
          serverCursor: 'final_cursor',
          changes: [
            SyncPullChange(
              tableName: SyncTableNames.appSettings,
              remoteId: _recordRemoteId(99),
              operation: SyncOperationType.upsert,
              serverVersion: 2,
              version: 2,
              deletedAt: null,
              payload: {
                'key': 'app.setting.99',
                'value': 'remote_value_should_not_overwrite',
                'created_at': '2026-06-01T00:00:00Z',
                'updated_at': '2026-06-01T00:00:00Z',
                'user_id': _userId,
              },
            ),
          ],
          hasMore: false,
        );
      };

      final result = await engine.runPullOnce();
      expect(result.status, SyncPullRunStatus.pulled);

      // 3. Verify the local row was NOT overwritten
      final localAfter = await database
          .select(database.appSettings)
          .getSingle();
      expect(localAfter.value, 'value-99'); // original local value
      expect(
        localAfter.syncStatus,
        SyncRecordStatuses.pending,
      ); // still pending

      // 4. Verify it was recorded as a protected remote change (conflict)
      final protectedChanges = await database
          .select(database.syncMetadata)
          .get();
      expect(
        protectedChanges.any(
          (m) =>
              m.key == Phase7SyncRemoteApplier.protectedRemoteChangeMetadataKey,
        ),
        isTrue,
      );
    });

    test(
      'late pull response cannot update rows, cursor, or side effects',
      () async {
        await _persistDeviceId(metadataRepository);
        await metadataRepository.setLastPullCursor('safe_cursor');
        pullClient.entered = Completer<void>();
        pullClient.gate = Completer<void>();
        pullClient.response = SyncPullResponse(
          serverCursor: 'stale_cursor',
          changes: [
            SyncPullChange(
              tableName: SyncTableNames.appSettings,
              remoteId: _recordRemoteId(1),
              operation: SyncOperationType.upsert,
              serverVersion: 1,
              version: 1,
              deletedAt: null,
              payload: const {
                'key': 'stale.setting',
                'value': 'must_not_apply',
                'created_at': '2026-06-01T00:00:00Z',
                'updated_at': '2026-06-01T00:00:00Z',
                'user_id': _userId,
              },
            ),
          ],
          hasMore: false,
        );
        var sideEffectCalled = false;
        engine = _buildEngine(
          database: database,
          outboxDao: outboxDao,
          metadataRepository: metadataRepository,
          authRepository: authRepository,
          connectivityChecker: connectivityChecker,
          pushClient: pushClient,
          pullClient: pullClient,
          accountGenerationGuard: accountGenerationGuard,
          postPullChangeHandler: (changes, isCurrent) async {
            sideEffectCalled = true;
          },
        );

        final running = engine.runPullOnce();
        await pullClient.entered!.future;
        const nextUser = AuthUser(
          id: '123e4567-e89b-42d3-a456-426614174100',
          email: 'next@example.com',
        );
        authRepository.user = nextUser;
        accountGenerationGuard.activateUser(nextUser.id);
        pullClient.gate!.complete();

        final result = await running;
        expect(result.status, SyncPullRunStatus.skippedStaleAccount);
        expect(await metadataRepository.getLastPullCursor(), 'safe_cursor');
        expect(await database.select(database.appSettings).get(), isEmpty);
        expect(sideEffectCalled, isFalse);
      },
    );

    test(
      'hitting max pull loop limit with hasMore true reports pulled with hasMore true',
      () async {
        await _persistDeviceId(metadataRepository);
        var pageCount = 0;

        pullClient.responseFactory = (request) {
          pageCount++;
          final hasMore = pageCount < 25;
          return SyncPullResponse(
            serverCursor: 'cursor_page_$pageCount',
            changes: [
              SyncPullChange(
                tableName: SyncTableNames.appSettings,
                remoteId: 'remote_$pageCount',
                operation: SyncOperationType.upsert,
                serverVersion: 1,
                version: 1,
                deletedAt: null,
                payload: {
                  'key': 'k_$pageCount',
                  'value': 'v_$pageCount',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                },
              ),
            ],
            hasMore: hasMore,
          );
        };

        final firstResult = await engine.runPullOnce();

        expect(firstResult.status, SyncPullRunStatus.pulled);
        expect(firstResult.changeCount, 20);
        expect(firstResult.hasMore, isTrue);
        expect(firstResult.hasMoreWork, isTrue);
        expect(firstResult.serverCursor, 'cursor_page_20');
        expect(pullClient.requests, hasLength(20));

        final secondResult = await engine.runPullOnce();
        expect(secondResult.status, SyncPullRunStatus.pulled);
        expect(secondResult.changeCount, 5);
        expect(secondResult.hasMore, isFalse);
        expect(secondResult.hasMoreWork, isFalse);
        expect(secondResult.serverCursor, 'cursor_page_25');
      },
    );
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _operationIdOne = '20000000-0000-4000-8000-000000000001';
const _dailyAmalCategoryLocalId = 'daily-amal-category-local';
const _dailyAmalCategoryRemoteId = '40000000-0000-4000-8000-000000000001';
const _dailyAmalItemLocalId = 'daily-amal-item-local';
const _dailyAmalItemRemoteId = '50000000-0000-4000-8000-000000000001';
final _now = DateTime.utc(2026, 6, 2, 12);
const _authUser = AuthUser(id: _userId, email: 'test@example.com');

SyncEngine _buildEngine({
  required AppDatabase database,
  required SyncOutboxDao outboxDao,
  required SyncMetadataRepository metadataRepository,
  required _FakeAuthRepository authRepository,
  required _FakeConnectivityChecker connectivityChecker,
  required _FakeSyncPushClient pushClient,
  _FakeSyncPullClient? pullClient,
  SyncAccountGenerationGuard? accountGenerationGuard,
  Future<void> Function(
    List<SyncPullChange> changes,
    bool Function() isCurrent,
  )?
  postPullChangeHandler,
  DateTime Function()? clock,
}) {
  final resolvedClock = clock ?? () => _now;
  return SyncEngine(
    authRepository: authRepository,
    metadataRepository: metadataRepository,
    connectivityChecker: connectivityChecker,
    batcher: SyncBatcher(outboxDao, includeFailed: true, clock: resolvedClock),
    pushClient: pushClient,
    pullClient: pullClient ?? _FakeSyncPullClient(),
    outboxDao: outboxDao,
    localApplier: Phase6SyncLocalApplier(database),
    remoteApplier: Phase7SyncRemoteApplier(database),
    database: database,
    conflictResolver: SyncConflictResolver(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    ),
    accountGenerationGuard:
        accountGenerationGuard ?? SyncAccountGenerationGuard(),
    postPullChangeHandler: postPullChangeHandler,
    clock: resolvedClock,
  );
}

Future<void> _persistDeviceId(SyncMetadataRepository repository) async {
  await repository.ensureDeviceId();
}

Future<void> _insertSetting(AppDatabase database, {required int index}) {
  return database
      .into(database.appSettings)
      .insert(
        AppSettingsCompanion.insert(
          key: 'app.setting.$index',
          remoteId: Value(_recordRemoteId(index)),
          value: 'value-$index',
          syncStatus: const Value(SyncRecordStatuses.pending),
          version: const Value(1),
        ),
      );
}

Future<void> _insertDailyAmalSyncFixture(
  AppDatabase database, {
  required double localProgress,
}) async {
  await database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: _dailyAmalCategoryLocalId,
          remoteId: const Value(_dailyAmalCategoryRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dailyAmal.value,
          name: 'Daily Amal',
          iconKey: 'checklist',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: const Value(SyncRecordStatuses.synced),
        ),
      );
  await database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: _dailyAmalItemLocalId,
          remoteId: const Value(_dailyAmalItemRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dailyAmal.value,
          categoryId: _dailyAmalCategoryLocalId,
          title: 'Quran pages',
          trackerType: TrackerType.counter.value,
          targetValue: const Value(10),
          iconKey: 'book',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: const Value(SyncRecordStatuses.synced),
        ),
      );
  await database
      .into(database.dailyAmalLogs)
      .insert(
        DailyAmalLogsCompanion.insert(
          id: 'daily-amal-log-local',
          remoteId: Value(_recordRemoteId(1)),
          userId: const Value(_userId),
          trackerItemId: _dailyAmalItemLocalId,
          logDate: DateTime(2026, 6, 2),
          completedValue: Value(localProgress),
          isCompleted: const Value(false),
          note: const Value('local note'),
          loggedAt: const Value(null),
          syncStatus: const Value(SyncRecordStatuses.pending),
          createdAt: Value(DateTime.utc(2026, 6, 2, 8)),
          updatedAt: Value(DateTime.utc(2026, 6, 2, 10)),
          version: const Value(1),
        ),
      );
  await database
      .into(database.syncOutbox)
      .insert(
        SyncOutboxCompanion.insert(
          id: Value(_rowId(1)),
          operationId: Value(_operationId(1)),
          recordTableName: SyncTableNames.dailyAmalLogs,
          recordRemoteId: _recordRemoteId(1),
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'remote_id': _recordRemoteId(1),
            'tracker_item_id': _dailyAmalItemRemoteId,
            'local_date': '2026-06-02',
            'completed_value': localProgress,
            'is_completed': false,
            'completed_at': null,
            'logged_at': '2026-06-02T10:00:00.000Z',
            'note': 'local note',
            'created_at': '2026-06-02T08:00:00.000Z',
            'updated_at': '2026-06-02T10:00:00.000Z',
          }),
          baseVersion: const Value(1),
          createdAt: Value(DateTime.utc(2026, 6, 2, 10)),
          status: const Value(SyncOutboxStatuses.pending),
        ),
      );
}

Future<void> _insertOutboxOperation(
  AppDatabase database, {
  required int index,
  String tableName = SyncTableNames.appSettings,
  String status = SyncOutboxStatuses.pending,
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

Future<SyncOutboxData> _operation(AppDatabase database, int index) {
  return (database.select(
    database.syncOutbox,
  )..where((row) => row.operationId.equals(_operationId(index)))).getSingle();
}

Future<AppSetting> _setting(AppDatabase database, int index) {
  return (database.select(
    database.appSettings,
  )..where((row) => row.remoteId.equals(_recordRemoteId(index)))).getSingle();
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

final class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.user});

  AuthUser? user;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(user);

  @override
  Future<AuthUser?> refreshSession() async => user;

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> resetPassword(String email) async {
    throw UnimplementedError();
  }

  @override
  Future<void> resendSignUpConfirmation(String email) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthUser?> signInWithGoogle() async {
    throw UnimplementedError();
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    throw UnimplementedError();
  }
}

final class _FakeConnectivityChecker implements SyncConnectivityChecker {
  _FakeConnectivityChecker({required this.isOnlineValue});

  bool isOnlineValue;
  Completer<void>? onlineGate;
  Completer<void>? onlineEntered;

  @override
  Future<bool> isOnline() async {
    final entered = onlineEntered;
    if (entered != null && !entered.isCompleted) entered.complete();
    await onlineGate?.future;
    return isOnlineValue;
  }
}

final class _FakeSyncPushClient implements SyncPushClient {
  SyncPushResponse? response;
  SyncPushResponse Function(SyncPushRequest request)? responseFactory;
  Object? error;
  final requests = <SyncPushRequest>[];
  Completer<void>? entered;
  Completer<void>? gate;

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    requests.add(request);
    final entered = this.entered;
    if (entered != null && !entered.isCompleted) entered.complete();
    await gate?.future;
    final error = this.error;
    if (error != null) {
      throw error;
    }
    final responseFactory = this.responseFactory;
    if (responseFactory != null) {
      return responseFactory(request);
    }
    return response ??
        SyncPushResponse(
          accepted: const [],
          conflicts: const [],
          rejected: const [],
        );
  }
}

final class _FakeSyncPullClient implements SyncPullClient {
  SyncPullResponse? response;
  SyncPullResponse Function(SyncPullRequest request)? responseFactory;
  Object? error;
  final requests = <SyncPullRequest>[];
  Completer<void>? entered;
  Completer<void>? gate;

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) async {
    requests.add(request);
    final entered = this.entered;
    if (entered != null && !entered.isCompleted) entered.complete();
    await gate?.future;
    final error = this.error;
    if (error != null) {
      throw error;
    }
    final responseFactory = this.responseFactory;
    if (responseFactory != null) {
      return responseFactory(request);
    }
    return response ??
        SyncPullResponse(
          serverCursor: 'default_cursor',
          changes: const [],
          hasMore: false,
        );
  }
}
