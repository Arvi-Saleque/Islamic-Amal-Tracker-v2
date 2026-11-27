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
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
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

    test('successful bootstrap runs best-effort push after restore', () async {
      var pushCalls = 0;
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
        pushRunner: () async {
          pushCalls += 1;
          return const SyncPushRunResult.noOp();
        },
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, SyncStartupStatus.bootstrapRestored);
      expect(pushCalls, 1);
    });

    test('same user with real local data runs normal pull', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
      await _insertSignificantData(database, userId: _userId);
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

    test('a sync while sign-out paused it records no error', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
      await _insertSignificantData(database, userId: _userId);
      final coordinator = _buildCoordinator(
        database: database,
        metadataDao: metadataDao,
        metadataRepository: metadataRepository,
        restoreClient: restoreClient,
        connectivityChecker: connectivityChecker,
        postRestoreRebuilder: postRestoreRebuilder,
        pullRecorder: pullRecorder,
        pushRunner: () async => const SyncPushRunResult.pausedForSignOut(),
      );

      final result = await coordinator.handleSuccessfulLogin(userId: _userId);

      expect(result.status, isNot(SyncStartupStatus.normalSyncFailed));
      expect(result.errorMessage, isNull);
      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoreError),
        isNull,
      );
    });

    test('same user with last_full_restore_at runs normal pull', () async {
      await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
      await metadataDao.setValue(SyncMetadataKeys.lastFullRestoreAt, 'date');
      await _insertSignificantData(database, userId: _userId);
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

    test(
      'normal sync reports push failure instead of normal pull success',
      () async {
        await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
        await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
        await _insertSignificantData(database, userId: _userId);
        final coordinator = _buildCoordinator(
          database: database,
          metadataDao: metadataDao,
          metadataRepository: metadataRepository,
          restoreClient: restoreClient,
          connectivityChecker: connectivityChecker,
          postRestoreRebuilder: postRestoreRebuilder,
          pullRecorder: pullRecorder,
          pushRunner: () async => const SyncPushRunResult(
            status: SyncPushRunStatus.failed,
            selectedCount: 1,
            acceptedCount: 0,
            conflictCount: 0,
            rejectedCount: 0,
            errorMessage: 'push unavailable',
          ),
        );

        final result = await coordinator.handleSuccessfulLogin(userId: _userId);

        expect(result.status, SyncStartupStatus.normalSyncFailed);
        expect(result.errorMessage, contains('push unavailable'));
        expect(result.pullResult?.status, SyncPullRunStatus.noOp);
        expect(pullRecorder.calls, 1);
        expect(
          await metadataDao.getValue(
            SyncMetadataKeys.lastBootstrapRestoreStatus,
          ),
          SyncStartupStatus.normalSyncFailed.name,
        );
      },
    );

    test(
      'normal sync reports pull failure instead of normal pull success',
      () async {
        await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
        await metadataDao.setValue(SyncMetadataKeys.lastPullCursor, '42');
        await _insertSignificantData(database, userId: _userId);
        pullRecorder.result = const SyncPullRunResult(
          status: SyncPullRunStatus.failed,
          changeCount: 0,
          errorMessage: 'pull unavailable',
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

        expect(result.status, SyncStartupStatus.normalSyncFailed);
        expect(result.errorMessage, contains('pull unavailable'));
        expect(pullRecorder.calls, 1);
      },
    );

    test('different user local data does not clear data', () async {
      await _insertSignificantData(database, userId: _otherUserId);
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
      final settings = await database.select(database.trackerItems).get();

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
        pushRunner: () async => const SyncPushRunResult.skippedNoAuth(),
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
        snapshotCursor: '78',
        nextSinceCursor: '78',
        hasMore: false,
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
          reflectionLogs: const [],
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
        snapshotCursor: '79',
        nextSinceCursor: '79',
        hasMore: false,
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
          reflectionLogs: const [],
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

    test(
      'failed bootstrap can resume safely on next run without wiping local tables',
      () async {
        // 1. Initial run: fail on page 2
        var pageCount = 0;
        restoreClient.responseFactory = () {
          pageCount++;
          if (pageCount == 2) {
            throw const FormatException('Simulated network error on page 2');
          }
          return BootstrapRestoreResponse(
            snapshotCursor: 'cursor_page_$pageCount',
            nextSinceCursor: 'since_page_$pageCount',
            hasMore: true,
            tables: BootstrapRestoreTables(
              appSettings: [
                {
                  'remote_id': '00000000-0000-4000-8000-00000000000$pageCount',
                  'key': 'test.key.$pageCount',
                  'value': 'val',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                  'version': 1,
                  'server_version': 1,
                },
              ],
              trackerCategories: const [],
              trackerItems: const [],
              dailyAmalLogs: const [],
              dhikrItems: const [],
              dhikrLogs: const [],
              readingItems: const [],
              readingLogs: const [],
              reflectionLogs: const [],
              duaUserStates: const [],
              prayerLogs: const [],
              kazaTrackers: const [],
              kazaLogs: const [],
              reminderCategories: const [],
              reminderRules: const [],
            ),
          );
        };

        final coordinator = _buildCoordinator(
          database: database,
          metadataDao: metadataDao,
          metadataRepository: metadataRepository,
          restoreClient: restoreClient,
          connectivityChecker: connectivityChecker,
          postRestoreRebuilder: postRestoreRebuilder,
          pullRecorder: pullRecorder,
        );

        final result1 = await coordinator.handleSuccessfulLogin(
          userId: _userId,
        );
        expect(result1.status, SyncStartupStatus.bootstrapRestoreFailed);

        // 2. Next run: starts from scratch
        pageCount = 0; // reset so next is 1
        restoreClient.responseFactory = () {
          pageCount++;
          return BootstrapRestoreResponse(
            snapshotCursor: 'cursor_page_final',
            nextSinceCursor: 'since_page_final',
            hasMore: false,
            tables: BootstrapRestoreTables(
              appSettings: [
                {
                  'remote_id': '00000000-0000-4000-8000-00000000000$pageCount',
                  'key': 'test.key.$pageCount',
                  'value': 'val',
                  'created_at': '2026-06-01T00:00:00Z',
                  'updated_at': '2026-06-01T00:00:00Z',
                  'user_id': _userId,
                  'version': 1,
                  'server_version': 1,
                },
              ],
              trackerCategories: const [],
              trackerItems: const [],
              dailyAmalLogs: const [],
              dhikrItems: const [],
              dhikrLogs: const [],
              readingItems: const [],
              readingLogs: const [],
              reflectionLogs: const [],
              duaUserStates: const [],
              prayerLogs: const [],
              kazaTrackers: const [],
              kazaLogs: const [],
              reminderCategories: const [],
              reminderRules: const [],
            ),
          );
        };

        final coordinator2 = _buildCoordinator(
          database: database,
          metadataDao: metadataDao,
          metadataRepository: metadataRepository,
          restoreClient: restoreClient,
          connectivityChecker: connectivityChecker,
          postRestoreRebuilder: postRestoreRebuilder,
          pullRecorder: pullRecorder,
        );

        final result2 = await coordinator2.handleSuccessfulLogin(
          userId: _userId,
        );
        expect(result2.status, SyncStartupStatus.bootstrapRestored);

        // 3. Verify it fetched the correct pages
        expect(
          restoreClient.calls,
          3,
        ); // page 1, page 2 (failed), then page 1 (success)

        // 4. Verify resume cursors were cleaned up
        expect(
          await metadataDao.getValue('bootstrap_resume_snapshot_cursor'),
          isNull,
        );
      },
    );

    test('bootstrap failure does not mark restore complete', () async {
      var pageCount = 0;
      restoreClient.responseFactory = () {
        pageCount++;
        if (pageCount == 2) {
          throw const FormatException('Simulated network error on page 2');
        }
        return BootstrapRestoreResponse(
          snapshotCursor: 'cursor_page_$pageCount',
          nextSinceCursor: 'since_page_$pageCount',
          hasMore: true,
          tables: BootstrapRestoreTables(
            appSettings: [
              {
                'remote_id': '00000000-0000-4000-8000-00000000000$pageCount',
                'key': 'test.key.$pageCount',
                'value': 'val',
                'created_at': '2026-06-01T00:00:00Z',
                'updated_at': '2026-06-01T00:00:00Z',
                'user_id': _userId,
                'version': 1,
                'server_version': 1,
              },
            ],
            trackerCategories: const [],
            trackerItems: const [],
            dailyAmalLogs: const [],
            dhikrItems: const [],
            dhikrLogs: const [],
            readingItems: const [],
            readingLogs: const [],
            reflectionLogs: const [],
            duaUserStates: const [],
            prayerLogs: const [],
            kazaTrackers: const [],
            kazaLogs: const [],
            reminderCategories: const [],
            reminderRules: const [],
          ),
        );
      };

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
      expect(postRestoreRebuilder.calls, 0);
    });

    test('bootstrap restores large table in pages', () async {
      var pageCount = 0;
      restoreClient.responseFactory = () {
        pageCount++;
        final isLastPage = pageCount == 3;
        final rowsCount = isLastPage ? 200 : 500;

        final dailyAmalLogs = List.generate(rowsCount, (i) {
          final id = (pageCount - 1) * 500 + i;
          final paddedId = id.toString().padLeft(12, '0');
          final uniqueDate = DateTime.utc(
            2020,
            1,
            1,
          ).add(Duration(days: id)).toIso8601String().substring(0, 10);
          return {
            'remote_id': '00000000-0000-4000-8000-$paddedId',
            'tracker_item_remote_id': '00000000-0000-4000-8000-000000000002',
            'local_date': uniqueDate,
            'completed_value': 1.0,
            'is_completed': true,
            'created_at': '2026-06-01T00:00:00Z',
            'updated_at': '2026-06-01T00:00:00Z',
            'user_id': _userId,
            'version': 1,
            'server_version': 1,
          };
        });

        return BootstrapRestoreResponse(
          snapshotCursor: 'cursor_page_$pageCount',
          nextSinceCursor: 'since_page_$pageCount',
          hasMore: !isLastPage,
          tables: BootstrapRestoreTables(
            appSettings: const [],
            trackerCategories: pageCount == 1
                ? [
                    {
                      'remote_id': '00000000-0000-4000-8000-000000000001',
                      'name': 'Test Category',
                      'created_at': '2026-06-01T00:00:00Z',
                      'updated_at': '2026-06-01T00:00:00Z',
                      'user_id': _userId,
                      'version': 1,
                      'server_version': 1,
                    },
                  ]
                : const [],
            trackerItems: pageCount == 1
                ? [
                    {
                      'remote_id': '00000000-0000-4000-8000-000000000002',
                      'category_remote_id':
                          '00000000-0000-4000-8000-000000000001',
                      'title': 'Test Item',
                      'tracking_type': 'boolean',
                      'created_at': '2026-06-01T00:00:00Z',
                      'updated_at': '2026-06-01T00:00:00Z',
                      'user_id': _userId,
                      'version': 1,
                      'server_version': 1,
                    },
                  ]
                : const [],
            dailyAmalLogs: dailyAmalLogs,
            dhikrItems: const [],
            dhikrLogs: const [],
            readingItems: const [],
            readingLogs: const [],
            reflectionLogs: const [],
            duaUserStates: const [],
            prayerLogs: const [],
            kazaTrackers: const [],
            kazaLogs: const [],
            reminderCategories: const [],
            reminderRules: const [],
          ),
        );
      };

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

      expect(restoreClient.calls, 3);

      final count = await database
          .customSelect('SELECT COUNT(*) FROM daily_amal_logs')
          .getSingle();
      expect(count.read<int>('COUNT(*)'), 1200);

      expect(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
        isNotNull,
      );
      expect(postRestoreRebuilder.calls, 1);
    });

    test('bootstrap is idempotent by remoteId', () async {
      final response = BootstrapRestoreResponse(
        snapshotCursor: 'cursor',
        nextSinceCursor: 'cursor',
        hasMore: false,
        tables: BootstrapRestoreTables(
          appSettings: [
            {
              'remote_id': '00000000-0000-4000-8000-000000000001',
              'key': 'test.key',
              'value': 'val',
              'created_at': '2026-06-01T00:00:00Z',
              'updated_at': '2026-06-01T00:00:00Z',
              'user_id': _userId,
              'version': 1,
              'server_version': 1,
            },
          ],
          trackerCategories: const [],
          trackerItems: const [],
          dailyAmalLogs: const [],
          dhikrItems: const [],
          dhikrLogs: const [],
          readingItems: const [],
          readingLogs: const [],
          reflectionLogs: const [],
          duaUserStates: const [],
          prayerLogs: const [],
          kazaTrackers: const [],
          kazaLogs: const [],
          reminderCategories: const [],
          reminderRules: const [],
        ),
      );

      final applicator = BootstrapRestoreApplicator(
        database: database,
        metadataDao: metadataDao,
        remoteApplier: Phase7SyncRemoteApplier(database),
        clock: () => DateTime.now(),
      );

      // Apply first time
      await applicator.applyBootstrapRestore(
        response: response,
        userId: _userId,
        deviceId: '11111111-1111-4111-8111-111111111111',
        clearLocalDatabase: true,
      );

      var count = await database
          .customSelect('SELECT COUNT(*) FROM app_settings')
          .getSingle();
      expect(count.read<int>('COUNT(*)'), 1);

      // Apply second time (without clearing db)
      await applicator.applyBootstrapRestore(
        response: response,
        userId: _userId,
        deviceId: '11111111-1111-4111-8111-111111111111',
        clearLocalDatabase: false,
      );

      count = await database
          .customSelect('SELECT COUNT(*) FROM app_settings')
          .getSingle();
      expect(count.read<int>('COUNT(*)'), 1); // No duplicates!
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
  Future<SyncPushRunResult> Function()? pushRunner,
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
      remoteApplier: Phase7SyncRemoteApplier(database),
      clock: () => DateTime.utc(2026, 6, 3, 10),
    ),
    connectivityChecker: connectivityChecker,
    pushRunner: pushRunner ?? () async => const SyncPushRunResult.noOp(),
    pullRunner: pullRecorder.call,
    postRestoreRebuilder: postRestoreRebuilder,
    onlineEvents: onlineEvents,
  );
}

BootstrapRestoreResponse _bootstrapResponse() {
  return BootstrapRestoreResponse(
    snapshotCursor: '77',
    nextSinceCursor: '77',
    hasMore: false,
    tables: BootstrapRestoreTables(
      appSettings: [
        {
          'remote_id': _settingRemoteId,
          'server_version': 7,
          'key': 'app.week_start',
          'value': 'iamLight',
          'created_at': '2026-06-03T09:00:00.000Z',
          'updated_at': '2026-06-03T09:00:00.000Z',
          'version': 1,
        },
      ],
      trackerCategories: [
        {
          'id': 'mock-cat',
          'remote_id': '30000000-0000-4000-8000-000000000030',
          'user_id': _userId,
          'name': 'Test Cat',
          'section': 'custom',
          'icon_key': 'icon',
          'color_token': 'color',
          'sort_order': 1,
          'is_default': false,
          'server_version': 7,
          'created_at': '2026-06-03T09:00:00.000Z',
          'updated_at': '2026-06-03T09:00:00.000Z',
          'version': 1,
        },
      ],
      trackerItems: [
        {
          'id': 'mock-tracker',
          'server_version': 7,
          'remote_id': '30000000-0000-4000-8000-000000000020',
          'user_id': _userId,
          'title': 'Test',
          'section': 'custom',
          'category_remote_id': '30000000-0000-4000-8000-000000000030',
          'tracker_type': 'daily',
          'icon_key': 'icon',
          'color_token': 'color',
          'sort_order': 1,
          'is_default': false,
          'created_at': '2026-06-03T09:00:00.000Z',
          'updated_at': '2026-06-03T09:00:00.000Z',
          'version': 1,
        },
      ],
      dailyAmalLogs: const [],
      dhikrItems: const [],
      dhikrLogs: const [],
      readingItems: const [],
      readingLogs: const [],
      reflectionLogs: const [],
      duaUserStates: const [],
      reminderCategories: const [],
      reminderRules: const [],
      prayerLogs: const [],
      kazaTrackers: const [],
      kazaLogs: const [],
    ),
  );
}

Future<void> _insertSignificantData(
  AppDatabase database, {
  required String userId,
}) {
  return database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: 'test-tracker-item',
          remoteId: const Value(_settingRemoteId),
          title: 'foreign',
          userId: Value(userId),
          section: 'custom',
          categoryId: 'some-cat',
          trackerType: 'daily',
          iconKey: 'icon',
          colorToken: 'color',
          sortOrder: 1,
          isDefault: const Value(false),
          sourceDeviceId: const Value('foreign-device'),
          syncStatus: const Value(SyncRecordStatuses.pending),
        ),
      );
}

final class _FakeBootstrapRestoreClient implements BootstrapRestoreClient {
  int calls = 0;
  final List<BootstrapRestoreRequest> requests = [];
  Completer<BootstrapRestoreResponse>? completer;
  BootstrapRestoreResponse? response;
  BootstrapRestoreResponse Function()? responseFactory;

  @override
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
    String? snapshotCursor,
    String? sinceCursor,
  }) {
    calls += 1;
    requests.add(
      BootstrapRestoreRequest(
        deviceId: deviceId,
        schemaVersion: schemaVersion,
        snapshotCursor: snapshotCursor,
        sinceCursor: sinceCursor,
      ),
    );
    final completer = this.completer;
    if (completer != null) return completer.future;

    final factory = responseFactory;
    if (factory != null) return Future.value(factory());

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
  SyncPullRunResult result = const SyncPullRunResult.noOp(serverCursor: '88');

  Future<SyncPullRunResult> call() async {
    calls += 1;
    return result;
  }
}
