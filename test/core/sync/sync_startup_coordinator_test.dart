import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_client.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_models.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/post_restore_rebuilder.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_startup_coordinator.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/bootstrap_restore_applicator.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';

void main() {
  group('SyncStartupCoordinator', () {
    late AppDatabase database;
    late SyncMetadataDao metadataDao;
    late SyncMetadataRepository metadataRepository;
    late _FakeBootstrapRestoreClient restoreClient;
    late _FakeConnectivityChecker connectivityChecker;
    late _FakePostRestoreRebuilder postRestoreRebuilder;
    late _PullRecorder pullRecorder;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      metadataDao = SyncMetadataDao(database);
      metadataRepository = SyncMetadataRepository(
        metadataDao,
        SyncDeviceIdService(
          metadataDao,
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      restoreClient = _FakeBootstrapRestoreClient();
      connectivityChecker = _FakeConnectivityChecker(isOnlineValue: true);
      postRestoreRebuilder = _FakePostRestoreRebuilder();
      pullRecorder = _PullRecorder();
    });

    tearDown(() async {
      await database.close();
    });

    test('sign-in fresh DB triggers bootstrap once', () async {
      restoreClient.completer = Completer<BootstrapRestoreResponse>();
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final first = coordinator.handleSuccessfulLogin(userId: _userId);
      await Future<void>.delayed(Duration.zero);
      final second = coordinator.handleSuccessfulLogin(userId: _userId);
      restoreClient.completer!.complete(_bootstrapResponse());

      final firstResult = await first;
      final secondResult = await second;

      expect(firstResult.status, SyncStartupStatus.bootstrapRestored);
      expect(secondResult.status, SyncStartupStatus.bootstrapRestored);
      expect(restoreClient.calls, 1);
      expect(postRestoreRebuilder.calls, 1);
      expect(pullRecorder.calls, 0);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.currentUserId),
        _userId,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        isNotNull,
      );
      expect(await metadataDao.getValue(SyncMetadataKeys.lastPullCursor), '77');
    });

    test(
      'reopening app after successful restore does not bootstrap again',
      () async {
        final coordinator = _buildCoordinator(
          database: database,
          metadataDao: metadataDao,
          metadataRepository: metadataRepository,
          restoreClient: restoreClient,
          connectivityChecker: connectivityChecker,
          postRestoreRebuilder: postRestoreRebuilder,
          pullRecorder: pullRecorder,
        );

        final first = await coordinator.handleSuccessfulLogin(userId: _userId);
        final second = await coordinator.handleSuccessfulLogin(userId: _userId);

        expect(first.status, SyncStartupStatus.bootstrapRestored);
        expect(second.status, SyncStartupStatus.normalPullRan);
        expect(
          second.eligibilityState,
          BootstrapRestoreEligibilityState.sameUserAlreadyRestored,
        );
        expect(restoreClient.calls, 1);
        expect(pullRecorder.calls, 1);
      },
    );

    test('same user with cursor but no real data runs bootstrap', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestored);
      expect(
        result.eligibilityState,
        BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      expect(restoreClient.calls, 1);
      expect(pullRecorder.calls, 0);
    });

    test('same user with real local data runs normal pull', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
      await _insertSetting(database, userId: _userId);
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.normalPullRan);
      expect(
        result.eligibilityState,
        BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
      );
      expect(restoreClient.calls, 0);
      expect(pullRecorder.calls, 1);
    });

    test('same user with last_full_restore_at runs normal pull', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastFullRestoreAt, 'date');
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.normalPullRan);
      expect(
        result.eligibilityState,
        BootstrapRestoreEligibilityState.sameUserAlreadyRestored,
      );
      expect(restoreClient.calls, 0);
      expect(pullRecorder.calls, 1);
    });

    test('different user local data does not clear data', () async {
      await _insertSetting(database, userId: _otherUserId);
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);
      final settings = await database.select(database.appSettings).get();

      expect(result.status, SyncStartupStatus.differentUserLocalDataExists);
      expect(settings, hasLength(1));
      expect(settings.single.userId, _otherUserId);
      expect(restoreClient.calls, 0);
      expect(pullRecorder.calls, 0);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoreError),
        contains('different cloud account'),
      );
    });

    test('offline sign-in does not crash and marks restore pending', () async {
      connectivityChecker.isOnlineValue = false;
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestorePendingOffline);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.currentUserId),
        _userId,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.bootstrapRestorePending),
        'true',
      );
      expect(restoreClient.calls, 0);
      expect(pullRecorder.calls, 0);
    });

    test('pending bootstrap restore runs when connectivity returns', () async {
      final onlineEvents = StreamController<void>();
      addTearDown(onlineEvents.close);
      connectivityChecker.isOnlineValue = false;
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
        onlineEvents: onlineEvents.stream,
      );

      final offlineResult = await coordinator.handleSuccessfulLogin(
        userId: _userId,
      );
      connectivityChecker.isOnlineValue = true;
      onlineEvents.add(null);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(
        offlineResult.status,
        SyncStartupStatus.bootstrapRestorePendingOffline,
      );
      expect(restoreClient.calls, 1);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.bootstrapRestorePending),
        'false',
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        isNotNull,
      );
    });

    test('post-restore rebuilder is not called if local apply fails', () async {
      restoreClient.response = BootstrapRestoreResponse(
        serverCursor: '78',
        tables: BootstrapRestoreTables(
          appSettings: [
            {
              'remote_id': _settingRemoteId,
              'server_version': 7,
              'value': 'missing key',
              'created_at': '2026-06-03T09:00:00.000Z',
              'updated_at': '2026-06-03T09:00:00.000Z',
              'version': 1,
            },
          ],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
          dhikrItems: const [],
          dhikrLogs: const [],
          readingItems: const [],
          readingLogs: const [],
          duaUserStates: const [],
          reminderCategories: const [],
          reminderRules: const [],
          prayerLogs: const [],
          kazaTrackers: const [],
          kazaLogs: const [],
        ),
      );
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestoreFailed);
      expect(postRestoreRebuilder.calls, 0);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        isNull,
      );
    });

    test('failed bootstrap does not write last_full_restore_at', () async {
      restoreClient.response = BootstrapRestoreResponse(
        serverCursor: '79',
        tables: BootstrapRestoreTables(
          appSettings: [
            {
              'remote_id': _settingRemoteId,
              'server_version': 7,
              'value': 'missing required key',
              'created_at': '2026-06-03T09:00:00.000Z',
              'updated_at': '2026-06-03T09:00:00.000Z',
              'version': 1,
            },
          ],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
          dhikrItems: const [],
          dhikrLogs: const [],
          readingItems: const [],
          readingLogs: const [],
          duaUserStates: const [],
          reminderCategories: const [],
          reminderRules: const [],
          prayerLogs: const [],
          kazaTrackers: const [],
          kazaLogs: const [],
        ),
      );
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestoreFailed);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        isNull,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastPullCursor),
        isNull,
      );
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoreError),
        isNotNull,
      );
    });

    test('successful bootstrap writes last_full_restore_at', () async {
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestored);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        DateTime.utc(2026, 6, 3, 10).toIso8601String(),
      );
      expect(await metadataDao.getValue(SyncMetadataKeys.lastPullCursor), '77');
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _otherUserId = '123e4567-e89b-42d3-a456-426614174088';
const _settingRemoteId = '30000000-0000-4000-8000-000000000010';

SyncStartupCoordinator _buildCoordinator({
  required AppDatabase database,
  required SyncMetadataDao metadataDao,
  required SyncMetadataRepository metadataRepository,
  required _FakeBootstrapRestoreClient restoreClient,
  required _FakeConnectivityChecker connectivityChecker,
  required _FakePostRestoreRebuilder postRestoreRebuilder,
  required _PullRecorder pullRecorder,
  Stream<void>? onlineEvents,
}) {
  return SyncStartupCoordinator(
    metadataRepository: metadataRepository,
    metadataDao: metadataDao,
    restoreGate: BootstrapRestoreGate(
      database: database,
      metadataDao: metadataDao,
    ),
    restoreClient: restoreClient,
    restoreApplicator: BootstrapRestoreApplicator(
      database: database,
      metadataDao: metadataDao,
      clock: () => DateTime.utc(2026, 6, 3, 10),
    ),
    connectivityChecker: connectivityChecker,
    pullRunner: pullRecorder.call,
    postRestoreRebuilder: postRestoreRebuilder,
    onlineEvents: onlineEvents,
  );
}

BootstrapRestoreResponse _bootstrapResponse() {
  return BootstrapRestoreResponse(
    serverCursor: '77',
    tables: BootstrapRestoreTables(
      appSettings: [
        {
          'remote_id': _settingRemoteId,
          'server_version': 7,
          'key': 'app.theme',
          'value': 'iamLight',
          'created_at': '2026-06-03T09:00:00.000Z',
          'updated_at': '2026-06-03T09:00:00.000Z',
          'version': 1,
        },
      ],
      trackerCategories: const [],
      trackerItems: const [],
      dailyAmalLogs: const [],
      dhikrItems: const [],
      dhikrLogs: const [],
      readingItems: const [],
      readingLogs: const [],
      duaUserStates: const [],
      reminderCategories: const [],
      reminderRules: const [],
      prayerLogs: const [],
      kazaTrackers: const [],
      kazaLogs: const [],
    ),
  );
}

Future<void> _insertSetting(AppDatabase database, {required String userId}) {
  return database
      .into(database.appSettings)
      .insert(
        AppSettingsCompanion.insert(
          key: 'foreign.theme',
          remoteId: const Value(_settingRemoteId),
          value: 'foreign',
          userId: Value(userId),
          sourceDeviceId: const Value('foreign-device'),
        ),
      );
}

final class _FakeBootstrapRestoreClient implements BootstrapRestoreClient {
  int calls = 0;
  Completer<BootstrapRestoreResponse>? completer;
  BootstrapRestoreResponse? response;

  @override
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
  }) {
    calls += 1;
    final completer = this.completer;
    if (completer != null) return completer.future;
    return Future.value(response ?? _bootstrapResponse());
  }
}

final class _FakeConnectivityChecker implements SyncConnectivityChecker {
  _FakeConnectivityChecker({required this.isOnlineValue});

  bool isOnlineValue;

  @override
  Future<bool> isOnline() async => isOnlineValue;
}

final class _FakePostRestoreRebuilder implements PostRestoreRebuilder {
  int calls = 0;

  @override
  Future<PostRestoreRebuildResult> rebuildAfterBootstrapRestore() {
    return rebuildAfterRestore(
      PostRestoreRebuildRequest.fullBootstrapRestore(),
    );
  }

  @override
  Future<PostRestoreRebuildResult> rebuildAfterRestore(
    PostRestoreRebuildRequest request,
  ) async {
    calls += 1;
    return const PostRestoreRebuildResult(
      dashboardRebuilt: true,
      remindersRescheduled: false,
      prayerAlarmsRescheduled: false,
      widgetsRefreshed: true,
      providerInvalidationDone: true,
      warnings: [],
    );
  }
}

final class _PullRecorder {
  int calls = 0;

  Future<SyncPullRunResult> call() async {
    calls += 1;
    return const SyncPullRunResult.noOp(serverCursor: '88');
  }
}
