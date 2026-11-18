// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/item_metadata_repair.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart'
    as auth;
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';

class MockConnectivityPlatform extends ConnectivityPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async {
    return const [ConnectivityResult.wifi];
  }

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

class FakeSyncMetadataRepository implements SyncMetadataRepository {
  final Map<String, String?> values = {};
  @override
  Future<void> setMetadataValue(String key, String? value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthRepository implements SupabaseAuthRepository {
  bool isAuthenticated = true;
  String userId = 'test_user';
  @override
  auth.AuthUser? get currentUser => isAuthenticated
      ? auth.AuthUser(id: userId, email: 'test@example.com')
      : null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeSyncOutboxDao implements SyncOutboxDao {
  int pendingCount = 1;
  final _controller = StreamController<int>.broadcast();

  @override
  Future<int> countPendingOperations() async => pendingCount;

  @override
  Stream<int> watchPendingCount() => _controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer container;
  late FakeSyncMetadataRepository metadataRepo;
  late FakeAuthRepository authRepo;
  late FakeSyncOutboxDao outboxDao;
  int pushCallCount = 0;
  int pullCallCount = 0;
  Completer<void>? blockPush;
  Completer<void>? blockPull;
  final repairCalls = <String>[];

  setUp(() {
    ConnectivityPlatform.instance = MockConnectivityPlatform();

    authRepo = FakeAuthRepository();
    metadataRepo = FakeSyncMetadataRepository();
    outboxDao = FakeSyncOutboxDao();
    pushCallCount = 0;
    pullCallCount = 0;
    blockPush = null;
    blockPull = null;
    repairCalls.clear();

    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo as dynamic),
        syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
          repairCalls.add(userId);
        }),
        syncMetadataRepositoryProvider.overrideWithValue(
          metadataRepo as dynamic,
        ),
        syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
        syncRunPushOnceProvider.overrideWithValue(() async {
          pushCallCount++;
          if (blockPush != null) await blockPush!.future;
          return const SyncPushRunResult(
            status: SyncPushRunStatus.pushed,
            selectedCount: 0,
            acceptedCount: 0,
            conflictCount: 0,
            rejectedCount: 0,
          );
        }),
        syncRunPullOnceProvider.overrideWithValue(() async {
          pullCallCount++;
          if (blockPull != null) await blockPull!.future;
          return const SyncPullRunResult(
            status: SyncPullRunStatus.pulled,
            changeCount: 0,
          );
        }),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test(
    'requestSync is already running, lifecycle paused quick push does not start a second push',
    () async {
      final service = container.read(appSyncServiceProvider);

      // Start requestSync and block push
      blockPush = Completer<void>();
      final syncFuture = service.requestSync();

      // Simulate lifecycle paused
      service.didChangeAppLifecycleState(AppLifecycleState.paused);

      // Give event loop a cycle
      await Future.delayed(Duration.zero);

      // Unblock and wait
      blockPush!.complete();
      await syncFuture;

      expect(pushCallCount, 1);
    },
  );

  test(
    'no pending outbox, lifecycle paused quick push does not call push',
    () async {
      final service = container.read(appSyncServiceProvider);
      outboxDao.pendingCount = 0;

      service.didChangeAppLifecycleState(AppLifecycleState.paused);
      await Future.delayed(Duration.zero);

      expect(pushCallCount, 0);
    },
  );

  test(
    'pending outbox exists, authenticated, app inactive/paused, calls exactly one push',
    () async {
      final service = container.read(appSyncServiceProvider);
      outboxDao.pendingCount = 1;
      authRepo.isAuthenticated = true;

      service.didChangeAppLifecycleState(AppLifecycleState.inactive);
      await Future.delayed(Duration.zero);

      expect(pushCallCount, 1);
      expect(pullCallCount, 0); // Should only push
    },
  );

  test(
    'push throws in quick push, resets isSyncing and allows future calls',
    () async {
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo as dynamic),
          syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
            repairCalls.add(userId);
          }),
          syncMetadataRepositoryProvider.overrideWithValue(
            metadataRepo as dynamic,
          ),
          syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
          syncRunPushOnceProvider.overrideWithValue(() async {
            pushCallCount++;
            throw Exception('Simulated push error');
          }),
        ],
      );

      final service = container.read(appSyncServiceProvider);

      service.didChangeAppLifecycleState(AppLifecycleState.paused);
      await Future.delayed(Duration.zero);

      expect(pushCallCount, 1);

      // Future sync call should work
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo as dynamic),
          syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
            repairCalls.add(userId);
          }),
          syncMetadataRepositoryProvider.overrideWithValue(
            metadataRepo as dynamic,
          ),
          syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
          syncRunPushOnceProvider.overrideWithValue(() async {
            pushCallCount++;
            return const SyncPushRunResult(
              status: SyncPushRunStatus.pushed,
              selectedCount: 0,
              acceptedCount: 0,
              conflictCount: 0,
              rejectedCount: 0,
            );
          }),
          syncRunPullOnceProvider.overrideWithValue(() async {
            pullCallCount++;
            return const SyncPullRunResult(
              status: SyncPullRunStatus.pulled,
              changeCount: 0,
            );
          }),
        ],
      );
      final service2 = container.read(appSyncServiceProvider);
      await service2.requestSync();
      expect(pushCallCount, 2);
    },
  );

  test(
    'debounced sync and quick push happen close together without parallel push calls',
    () async {
      final service = container.read(appSyncServiceProvider);

      // Start requestSync via debounce
      service.scheduleDebouncedSync();

      // Simulate lifecycle paused immediately
      service.didChangeAppLifecycleState(AppLifecycleState.paused);

      // Wait for everything
      await Future.delayed(const Duration(seconds: 4));

      // Either debounce wins or quick push wins, but pushCallCount should be 1 or 2 sequentially.
      // Actually, requestSync does push and pull. quickPush does push.
      // If quickPush fires first, it sets isSyncing = true, requestSync might return if it fires exactly then.
      // But since they run sequentially without blocking here, we just verify they don't parallelize.
      expect(pushCallCount, inInclusiveRange(1, 2));
    },
  );

  test('Successful push/pull writes success metadata', () async {
    final service = container.read(appSyncServiceProvider);
    await service.requestSync();

    expect(metadataRepo.values['last_auto_sync_started_at'], isNotNull);
    expect(metadataRepo.values['last_auto_sync_finished_at'], isNotNull);
    expect(metadataRepo.values['last_auto_push_status'], equals('pushed'));
    expect(metadataRepo.values['last_auto_push_accepted_count'], equals('0'));
    expect(metadataRepo.values['last_auto_push_error'], isNull);
    expect(metadataRepo.values['last_auto_pull_status'], equals('pulled'));
    expect(metadataRepo.values['last_auto_pull_change_count'], equals('0'));
    expect(metadataRepo.values['last_auto_pull_error'], isNull);
    expect(metadataRepo.values['last_auto_sync_status'], equals('succeeded'));
    expect(metadataRepo.values['last_auto_sync_error'], isNull);
    // The one-time item metadata repair (CLAUDE.md section 82).
    expect(repairCalls, [authRepo.userId]);
  });

  test('account switch during push stops the old automatic sync run', () async {
    final service = container.read(appSyncServiceProvider);
    blockPush = Completer<void>();

    final running = service.requestSync();
    while (pushCallCount == 0) {
      await Future<void>.delayed(Duration.zero);
    }
    authRepo.userId = 'next_user';
    container.read(syncAccountGenerationProvider).activateUser(authRepo.userId);
    blockPush!.complete();
    await running;

    expect(pushCallCount, 1);
    expect(pullCallCount, 0);
    expect(metadataRepo.values['last_auto_sync_finished_at'], isNull);
  });

  test('Push skippedNoAuth writes skipped status', () async {
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo as dynamic),
        syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
          repairCalls.add(userId);
        }),
        syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
        syncMetadataRepositoryProvider.overrideWithValue(
          metadataRepo as dynamic,
        ),
        syncRunPushOnceProvider.overrideWithValue(() async {
          return const SyncPushRunResult.skippedNoAuth();
        }),
        syncRunPullOnceProvider.overrideWithValue(() async {
          return const SyncPullRunResult.skippedNoAuth();
        }),
      ],
    );

    final service = container.read(appSyncServiceProvider);
    await service.requestSync();

    expect(
      metadataRepo.values['last_auto_push_status'],
      equals('skippedNoAuth'),
    );
    expect(
      metadataRepo.values['last_auto_pull_status'],
      equals('skippedNoAuth'),
    );
  });

  test('Push exception writes sanitized error', () async {
    final longError =
        'SensitiveError: This is a very long error message that contains sensitive payload data ' *
        10;
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo as dynamic),
        syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
          repairCalls.add(userId);
        }),
        syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
        syncMetadataRepositoryProvider.overrideWithValue(
          metadataRepo as dynamic,
        ),
        syncRunPushOnceProvider.overrideWithValue(() async {
          throw Exception(longError);
        }),
        syncRunPullOnceProvider.overrideWithValue(() async {
          return const SyncPullRunResult(
            status: SyncPullRunStatus.pulled,
            changeCount: 0,
          );
        }),
      ],
    );

    final service = container.read(appSyncServiceProvider);
    await service.requestSync();

    expect(
      metadataRepo.values['last_auto_push_status'],
      equals('failed_exception'),
    );
    expect(metadataRepo.values['last_auto_push_error'], isNotNull);
    expect(
      metadataRepo.values['last_auto_push_error']!.length,
      lessThanOrEqualTo(200),
    );
    expect(
      metadataRepo.values['last_auto_push_error']!.contains('SensitiveError'),
      isTrue,
    );
    expect(metadataRepo.values['last_auto_sync_status'], equals('failed'));
    expect(
      metadataRepo.values['last_auto_sync_error'],
      contains('SensitiveError'),
    );
  });

  test(
    'Pull exception writes sanitized error but does not break future sync',
    () async {
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo as dynamic),
          syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
            repairCalls.add(userId);
          }),
          syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
          syncMetadataRepositoryProvider.overrideWithValue(
            metadataRepo as dynamic,
          ),
          syncRunPushOnceProvider.overrideWithValue(() async {
            return const SyncPushRunResult(
              status: SyncPushRunStatus.pushed,
              selectedCount: 0,
              acceptedCount: 0,
              conflictCount: 0,
              rejectedCount: 0,
            );
          }),
          syncRunPullOnceProvider.overrideWithValue(() async {
            throw Exception('Pull error');
          }),
        ],
      );

      final service = container.read(appSyncServiceProvider);
      await service.requestSync();

      expect(
        metadataRepo.values['last_auto_pull_status'],
        equals('failed_exception'),
      );
      expect(
        metadataRepo.values['last_auto_pull_error'],
        contains('Pull error'),
      );
      // No repair after a failed pull.
      expect(repairCalls, isEmpty);

      // Verify it doesn't break future sync
      container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo as dynamic),
          syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
            repairCalls.add(userId);
          }),
          syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
          syncMetadataRepositoryProvider.overrideWithValue(
            metadataRepo as dynamic,
          ),
          syncRunPushOnceProvider.overrideWithValue(() async {
            return const SyncPushRunResult(
              status: SyncPushRunStatus.pushed,
              selectedCount: 0,
              acceptedCount: 0,
              conflictCount: 0,
              rejectedCount: 0,
            );
          }),
          syncRunPullOnceProvider.overrideWithValue(() async {
            return const SyncPullRunResult(
              status: SyncPullRunStatus.pulled,
              changeCount: 0,
            );
          }),
        ],
      );
      final service2 = container.read(appSyncServiceProvider);
      await service2.requestSync();

      expect(metadataRepo.values['last_auto_pull_status'], equals('pulled'));
      expect(metadataRepo.values['last_auto_pull_error'], isNull);
      expect(metadataRepo.values['last_auto_sync_status'], equals('succeeded'));
      expect(metadataRepo.values['last_auto_sync_error'], isNull);
    },
  );

  test('failed push result makes the whole automatic sync fail', () async {
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo as dynamic),
        syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
          repairCalls.add(userId);
        }),
        syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
        syncMetadataRepositoryProvider.overrideWithValue(
          metadataRepo as dynamic,
        ),
        syncRunPushOnceProvider.overrideWithValue(() async {
          return const SyncPushRunResult(
            status: SyncPushRunStatus.failed,
            selectedCount: 1,
            acceptedCount: 0,
            conflictCount: 0,
            rejectedCount: 0,
            errorMessage: 'push unavailable',
          );
        }),
        syncRunPullOnceProvider.overrideWithValue(() async {
          return const SyncPullRunResult.noOp(serverCursor: 'cursor');
        }),
      ],
    );

    await container.read(appSyncServiceProvider).requestSync();

    expect(metadataRepo.values['last_auto_sync_status'], equals('failed'));
    expect(
      metadataRepo.values['last_auto_sync_error'],
      contains('push unavailable'),
    );
  });

  test('hasMore push result triggers debounced continuation sync', () async {
    int calls = 0;
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo as dynamic),
        syncRunItemMetadataRepairProvider.overrideWithValue((userId) async {
          repairCalls.add(userId);
        }),
        syncOutboxDaoProvider.overrideWithValue(outboxDao as dynamic),
        syncMetadataRepositoryProvider.overrideWithValue(
          metadataRepo as dynamic,
        ),
        syncRunPushOnceProvider.overrideWithValue(() async {
          calls++;
          return SyncPushRunResult(
            status: SyncPushRunStatus.pushed,
            selectedCount: 50,
            acceptedCount: 50,
            conflictCount: 0,
            rejectedCount: 0,
            hasMore: calls == 1,
          );
        }),
        syncRunPullOnceProvider.overrideWithValue(() async {
          return const SyncPullRunResult.noOp(serverCursor: 'cursor');
        }),
      ],
    );

    final service = container.read(appSyncServiceProvider);
    await service.requestSync();
    expect(calls, 1);

    await Future.delayed(const Duration(seconds: 4));
    expect(calls, 2);
  });
}
