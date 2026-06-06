import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase6_sync_local_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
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
      engine = _buildEngine(
        database: database,
        outboxDao: outboxDao,
        metadataRepository: metadataRepository,
        authRepository: authRepository,
        connectivityChecker: connectivityChecker,
        pushClient: pushClient,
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

    test('accepted marks local row synced', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
      pushClient.response = SyncPushResponse(
        accepted: [
          SyncPushAccepted(operationId: _operationId(1), serverVersion: 7),
        ],
        conflicts: const [],
        rejected: const [],
      );

      await engine.runPushOnce();

      final setting = await _setting(database, 1);
      expect(setting.syncStatus, SyncRecordStatuses.synced);
      expect(setting.lastSyncedAt?.toUtc(), _now);
      expect(setting.version, 7);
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
        expect(
          operation.errorMessage,
          'invalid_payload: Payload was rejected.',
        );
        expect(operation.attemptCount, 1);
        expect(setting.syncStatus, SyncRecordStatuses.pending);
      },
    );

    test('conflict marks outbox and local row conflict', () async {
      await _persistDeviceId(metadataRepository);
      await _insertSetting(database, index: 1);
      await _insertOutboxOperation(database, index: 1);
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
            localPayload: const {'key': 'app.setting.1', 'value': 'value-1'},
            serverPayload: const {'key': 'app.setting.1', 'value': 'server'},
            resolutionHint: 'version_mismatch',
          ),
        ],
        rejected: const [],
      );

      final result = await engine.runPushOnce();

      final operation = await _operation(database, 1);
      final setting = await _setting(database, 1);
      expect(result.conflictCount, 1);
      expect(operation.status, SyncOutboxStatuses.pending);
      expect(setting.syncStatus, SyncRecordStatuses.pending);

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

      expect(result.selectedCount, SyncBatcher.maxBatchSize);
      expect(pushClient.requests.single.operations, hasLength(50));
    });

    test('non-Phase-6 table is not pushed', () async {
      await _persistDeviceId(metadataRepository);
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.reflectionLogs,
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
      await _insertOutboxOperation(
        database,
        index: 1,
        tableName: SyncTableNames.dailyAmalLogs,
      );
      pushClient.response = SyncPushResponse(
        accepted: const [],
        conflicts: [
          SyncPushConflict(
            operationId: _operationId(1),
            tableName: SyncTableNames.dailyAmalLogs,
            recordRemoteId: _recordRemoteId(1),
            operationType: SyncOperationType.upsert,
            baseVersion: 1,
            serverVersion: 8,
            localPayload: {
              'remote_id': _recordRemoteId(1),
              'user_id': _userId,
              'notes': 'Super secret local note',
            },
            serverPayload: {
              'remote_id': _recordRemoteId(1),
              'user_id': _userId,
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

      // outbox errorMessage should be redacted
      expect(operation.errorMessage, isNot(contains('Super secret')));
      expect(operation.errorMessage, contains('[REDACTED]'));

      final conflictRecord = await database
          .select(database.syncConflicts)
          .getSingle();
      expect(conflictRecord.recordTableName, SyncTableNames.dailyAmalLogs);
      expect(
        conflictRecord.resolutionStatus,
        SyncConflictResolutionStatus.autoResolved,
      );

      // localPayloadJson and serverPayloadJson should be redacted
      expect(conflictRecord.localPayloadJson, isNot(contains('Super secret')));
      expect(conflictRecord.localPayloadJson, contains('[REDACTED]'));
      expect(conflictRecord.serverPayloadJson, isNot(contains('Super secret')));
      expect(conflictRecord.serverPayloadJson, contains('[REDACTED]'));
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _operationIdOne = '20000000-0000-4000-8000-000000000001';
final _now = DateTime.utc(2026, 6, 2, 12);
const _authUser = AuthUser(id: _userId, email: 'test@example.com');

SyncEngine _buildEngine({
  required AppDatabase database,
  required SyncOutboxDao outboxDao,
  required SyncMetadataRepository metadataRepository,
  required _FakeAuthRepository authRepository,
  required _FakeConnectivityChecker connectivityChecker,
  required _FakeSyncPushClient pushClient,
  DateTime Function()? clock,
}) {
  final resolvedClock = clock ?? () => _now;
  return SyncEngine(
    authRepository: authRepository,
    metadataRepository: metadataRepository,
    connectivityChecker: connectivityChecker,
    batcher: SyncBatcher(outboxDao, includeFailed: true, clock: resolvedClock),
    pushClient: pushClient,
    pullClient: const _FakeSyncPullClient(),
    outboxDao: outboxDao,
    localApplier: Phase6SyncLocalApplier(database),
    remoteApplier: Phase7SyncRemoteApplier(database),
    database: database,
    conflictResolver: SyncConflictResolver(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    ),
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
}

final class _FakeConnectivityChecker implements SyncConnectivityChecker {
  _FakeConnectivityChecker({required this.isOnlineValue});

  bool isOnlineValue;

  @override
  Future<bool> isOnline() async => isOnlineValue;
}

final class _FakeSyncPushClient implements SyncPushClient {
  SyncPushResponse? response;
  SyncPushResponse Function(SyncPushRequest request)? responseFactory;
  Object? error;
  final requests = <SyncPushRequest>[];

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    requests.add(request);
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
  const _FakeSyncPullClient();

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) {
    throw UnimplementedError();
  }
}
