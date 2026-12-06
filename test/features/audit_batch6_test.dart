import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/local_account_data_cleanup_service.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/post_pull_reminder_rebuild.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_batcher.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_retry_policy.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/adopted_defaults_merger.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase6_sync_local_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/phase7_sync_remote_applier.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/home_widget_update_service.dart';

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _guestCategoryRemoteId = '40000000-0000-4000-8000-000000000001';
const _cloudCategoryRemoteId = '40000000-0000-4000-8000-000000000002';
const _guestItemRemoteId = '40000000-0000-4000-8000-000000000003';
const _guestRuleRemoteId = '40000000-0000-4000-8000-000000000004';
const _cloudRuleRemoteId = '40000000-0000-4000-8000-000000000005';
const _guestReminderCategoryRemoteId = '40000000-0000-4000-8000-000000000006';
const _cloudReminderCategoryRemoteId = '40000000-0000-4000-8000-000000000007';
const _authUser = AuthUser(id: _userId, email: 'test@example.com');
final _now = DateTime.utc(2026, 10, 26, 12);

void main() {
  late AppDatabase database;
  late SyncMetadataDao metadataDao;
  late SyncMetadataRepository metadataRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    metadataDao = SyncMetadataDao(database);
    metadataRepository = SyncMetadataRepository(
      metadataDao,
      SyncDeviceIdService(
        metadataDao,
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );
    await metadataDao.setValue(SyncMetadataKeys.deviceId, _deviceId);
  });

  tearDown(() async {
    await database.close();
  });

  group('Y3 guest defaults merged into the account after the first pull', () {
    test('merger keeps the cloud copies and moves guest references', () async {
      await _insertGuestDefaults(database);
      await _insertCloudTwins(database);

      final result = await database.transaction(
        () => AdoptedDefaultsMerger(database).merge(userId: _userId, now: _now),
      );

      expect(result.trackerCategories, 1);
      expect(result.reminderCategories, 1);
      expect(result.reminderRules, 1);
      expect(result.changedReminders, isTrue);

      final categories = await database
          .select(database.trackerCategories)
          .get();
      expect(categories.map((row) => row.remoteId), [_cloudCategoryRemoteId]);

      final item = await database.select(database.trackerItems).getSingle();
      expect(item.categoryId, 'cloud-category');

      final reminderCategories = await database
          .select(database.reminderCategories)
          .get();
      expect(reminderCategories.map((row) => row.remoteId), [
        _cloudReminderCategoryRemoteId,
      ]);

      final guestRule = await (database.select(
        database.reminderRules,
      )..where((row) => row.id.equals('core_prayer_fajr'))).getSingle();
      expect(guestRule.isEnabled, isFalse);
      expect(guestRule.deletedAt, isNotNull);
      expect(guestRule.syncStatus, SyncRecordStatuses.localOnly);
      expect(guestRule.categoryId, 'cloud-reminder-category');
      final cloudRule = await (database.select(
        database.reminderRules,
      )..where((row) => row.id.equals('cloud-rule'))).getSingle();
      expect(cloudRule.isEnabled, isTrue);

      final outbox = await database.select(database.syncOutbox).get();
      expect(outbox.map((row) => row.recordRemoteId), [_guestItemRemoteId]);
      final payload =
          jsonDecode(outbox.single.payloadJson) as Map<String, dynamic>;
      expect(payload['category_remote_id'], _cloudCategoryRemoteId);
    });

    test('a guest default without a cloud twin is left alone', () async {
      await _insertGuestDefaults(database);

      final result = await database.transaction(
        () => AdoptedDefaultsMerger(database).merge(userId: _userId, now: _now),
      );

      expect(result.total, 0);
      expect(
        await database.select(database.trackerCategories).get(),
        hasLength(1),
      );
      expect(await database.select(database.syncOutbox).get(), hasLength(3));
    });

    test(
      'push waits for the first pull, which merges and then frees the push',
      () async {
        await _insertGuestDefaults(database);
        await metadataDao.setValue(SyncMetadataKeys.pullBeforePushPending, '1');
        final rebuilds = <int>[];
        final reminderRebuild = PostPullReminderRebuild(
          metadataRepository: metadataRepository,
          rebuild: (_) async {
            rebuilds.add(rebuilds.length);
            return true;
          },
        );
        final pullClient = _FakeSyncPullClient()
          ..response = SyncPullResponse(
            serverCursor: '50',
            changes: [_cloudCategoryChange(), _cloudCoreRuleChange()],
          );
        final pushClient = _RecordingPushClient();
        final engine = _buildEngine(
          database: database,
          metadataRepository: metadataRepository,
          pullClient: pullClient,
          pushClient: pushClient,
          postPullChangeHandler: reminderRebuild.onPulledChanges,
          postPullRunHandler: reminderRebuild.retryIfPending,
        );

        final held = await engine.runPushOnce();
        expect(held.heldForFirstPull, isTrue);
        expect(pushClient.requests, isEmpty);

        final pulled = await engine.runPullOnce();
        expect(pulled.status, SyncPullRunStatus.pulled);
        expect(pulled.hasMore, isTrue, reason: 'the held push should follow');
        expect(
          await metadataDao.getValue(SyncMetadataKeys.pullBeforePushPending),
          isNull,
        );
        // The reminder rebuild waited for the merge and ran once after it.
        expect(rebuilds, hasLength(1));
        expect(await reminderRebuild.isPending(), isFalse);

        final categories = await database
            .select(database.trackerCategories)
            .get();
        expect(categories.map((row) => row.remoteId), [_cloudCategoryRemoteId]);
        final item = await database.select(database.trackerItems).getSingle();
        expect(item.categoryId, _cloudCategoryRemoteId);

        final pushed = await engine.runPushOnce();
        expect(pushed.heldForFirstPull, isFalse);
        final sentIds = pushClient.requests
            .expand((request) => request.operations)
            .map((operation) => operation.recordRemoteId)
            .toSet();
        expect(sentIds, contains(_guestItemRemoteId));
        expect(sentIds, isNot(contains(_guestCategoryRemoteId)));
        expect(sentIds, isNot(contains(_guestRuleRemoteId)));
      },
    );
  });

  group('Y9 reminder rebuild after a pull is retried', () {
    test('a failed rebuild stays pending until one succeeds', () async {
      var succeed = false;
      var calls = 0;
      final rebuild = PostPullReminderRebuild(
        metadataRepository: metadataRepository,
        rebuild: (_) async {
          calls++;
          return succeed;
        },
      );

      await rebuild.onPulledChanges([_cloudCoreRuleChange()], () => true);
      expect(calls, 1);
      expect(await rebuild.isPending(), isTrue);

      // A later pull without reminder changes still retries.
      await rebuild.onPulledChanges(const [], () => true);
      expect(calls, 1);
      succeed = true;
      await rebuild.retryIfPending(() => true);
      expect(calls, 2);
      expect(await rebuild.isPending(), isFalse);

      await rebuild.retryIfPending(() => true);
      expect(calls, 2, reason: 'nothing left to retry');
    });

    test('the engine runs the retry after a pull without changes', () async {
      final rebuild = PostPullReminderRebuild(
        metadataRepository: metadataRepository,
        rebuild: (_) async => true,
      );
      await rebuild.markPending();
      final engine = _buildEngine(
        database: database,
        metadataRepository: metadataRepository,
        pullClient: _FakeSyncPullClient(),
        pushClient: _RecordingPushClient(),
        postPullChangeHandler: rebuild.onPulledChanges,
        postPullRunHandler: rebuild.retryIfPending,
      );

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.noOp);
      expect(await rebuild.isPending(), isFalse);
    });
  });

  group('Y8 changes the server keeps refusing', () {
    const policy = SyncRetryPolicy();
    const refused = '${SyncRetryPolicy.serverRejectedPrefix}invalid_payload: x';

    test('after five refusals they retry once a day', () {
      final lastAttempt = _now;
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 5,
          lastAttemptAt: lastAttempt,
          now: lastAttempt.add(const Duration(hours: 2)),
          errorMessage: refused,
        ),
        isFalse,
      );
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 5,
          lastAttemptAt: lastAttempt,
          now: lastAttempt.add(const Duration(hours: 24)),
          errorMessage: refused,
        ),
        isTrue,
      );
      // Network failures keep the normal 30-minute backoff.
      expect(
        policy.isEligible(
          status: SyncOutboxStatuses.failed,
          attemptCount: 5,
          lastAttemptAt: lastAttempt,
          now: lastAttempt.add(const Duration(hours: 2)),
          errorMessage: 'offline timeout',
        ),
        isTrue,
      );
    });

    test('sign-out sees when only refused changes are left', () async {
      final cleanup = LocalAccountDataCleanupService(database: database);
      await _insertCategory(
        database,
        id: 'refused-category',
        remoteId: _guestCategoryRemoteId,
        syncStatus: SyncRecordStatuses.pending,
      );
      await database
          .into(database.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              recordTableName: SyncTableNames.trackerCategories,
              recordRemoteId: _guestCategoryRemoteId,
              operationType: SyncOperationType.upsert.wireName,
              payloadJson: '{}',
              status: const Value(SyncOutboxStatuses.failed),
              attemptCount: const Value(5),
              errorMessage: const Value(refused),
            ),
          );

      expect(await cleanup.hasUnsyncedAccountWork(), isTrue);
      expect(await cleanup.countUnsyncableOperations(), 1);
      expect(await cleanup.hasOnlyUnsyncableAccountWork(), isTrue);
      expect(
        await cleanup.hasUnsyncedAccountWork(ignoreUnsyncable: true),
        isFalse,
      );

      await database
          .into(database.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              recordTableName: SyncTableNames.trackerCategories,
              recordRemoteId: _cloudCategoryRemoteId,
              operationType: SyncOperationType.upsert.wireName,
              payloadJson: '{}',
            ),
          );
      expect(await cleanup.hasOnlyUnsyncableAccountWork(), isFalse);
      expect(
        await cleanup.hasUnsyncedAccountWork(ignoreUnsyncable: true),
        isTrue,
      );
    });
  });

  group('Y2 natural-key conflicts adopt the server row', () {
    const localLogRemoteId = '40000000-0000-4000-8000-000000000011';
    const serverLogRemoteId = '40000000-0000-4000-8000-000000000012';

    Future<SyncOutboxData> seedLocalLog() async {
      await _insertCategory(
        database,
        id: 'cat',
        remoteId: _cloudCategoryRemoteId,
        syncStatus: SyncRecordStatuses.synced,
        lastSyncedAt: _now,
      );
      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'item',
              section: TrackerSection.dailyAmal.value,
              categoryId: 'cat',
              title: 'Read one page',
              trackerType: 'boolean',
              iconKey: 'checklist',
              colorToken: 'amal',
              sortOrder: 1,
            ).copyWith(
              remoteId: const Value(_guestItemRemoteId),
              userId: const Value(_userId),
              syncStatus: const Value(SyncRecordStatuses.synced),
            ),
          );
      await database
          .into(database.dailyAmalLogs)
          .insert(
            DailyAmalLogsCompanion.insert(
              id: 'local-log',
              trackerItemId: 'item',
              logDate: DateTime(2026, 10, 25),
            ).copyWith(
              remoteId: const Value(localLogRemoteId),
              userId: const Value(_userId),
              completedValue: const Value(1),
              isCompleted: const Value(true),
              syncStatus: const Value(SyncRecordStatuses.conflict),
            ),
          );
      await SyncOutboxWriter(SyncOutboxDao(database)).enqueueUpsert(
        tableName: SyncTableNames.dailyAmalLogs,
        recordRemoteId: localLogRemoteId,
        payloadJson: _localLogPayload(localLogRemoteId),
        baseVersion: 0,
      );
      return database.select(database.syncOutbox).getSingle();
    }

    SyncPushConflict conflictFor(
      SyncOutboxData operation, {
      SyncOperationType type = SyncOperationType.upsert,
      DateTime? serverDeletedAt,
    }) {
      return SyncPushConflict(
        operationId: operation.operationId,
        tableName: SyncTableNames.dailyAmalLogs,
        recordRemoteId: localLogRemoteId,
        operationType: type,
        baseVersion: 0,
        serverVersion: 4,
        localPayload: _localLogPayload(localLogRemoteId),
        serverPayload: {
          'id': serverLogRemoteId,
          'created_at': '2026-10-25T05:00:00.000Z',
          'updated_at': '2026-10-25T06:00:00.000Z',
          'deleted_at': serverDeletedAt?.toIso8601String(),
          'version': 4,
          'source_device_id': 'other-phone',
          'tracker_item_id': _guestItemRemoteId,
          'tracker_item_remote_id': _guestItemRemoteId,
          'local_date': '2026-10-25',
          'is_completed': false,
          'completed_value': 0,
        },
        resolutionHint: SyncConflictResolver.naturalKeyConflictHint,
      );
    }

    SyncConflictResolver resolver() => SyncConflictResolver(
      database: database,
      outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
    );

    test(
      'the local row and its upload take the server id, then merge',
      () async {
        final operation = await seedLocalLog();

        final status = await resolver().resolveConflict(conflictFor(operation));

        expect(status, SyncConflictResolutionStatus.autoResolved);
        final log = await database.select(database.dailyAmalLogs).getSingle();
        expect(log.id, 'local-log');
        expect(log.remoteId, serverLogRemoteId);
        expect(log.isCompleted, isTrue, reason: 'local progress was higher');
        final retry = await database.select(database.syncOutbox).getSingle();
        expect(retry.recordRemoteId, serverLogRemoteId);
        expect(retry.status, SyncOutboxStatuses.pending);
        expect(retry.baseVersion, 4);
        expect(retry.payloadJson, isNot(contains(localLogRemoteId)));
        final payload = jsonDecode(retry.payloadJson) as Map<String, dynamic>;
        expect(payload.containsKey('id'), isFalse);
      },
    );

    test(
      'a write onto a row the other phone deleted is sent again as it is',
      () async {
        final operation = await seedLocalLog();

        await resolver().resolveConflict(
          conflictFor(operation, serverDeletedAt: _now),
        );

        final log = await database.select(database.dailyAmalLogs).getSingle();
        expect(log.remoteId, serverLogRemoteId);
        expect(log.deletedAt, isNull);
        final retry = await database.select(database.syncOutbox).getSingle();
        expect(retry.recordRemoteId, serverLogRemoteId);
        expect(retry.baseVersion, 4);
        final payload = jsonDecode(retry.payloadJson) as Map<String, dynamic>;
        expect(payload['remote_id'], serverLogRemoteId);
        expect(payload['completed_value'], 1);
      },
    );

    test('other conflicts keep their id', () async {
      final operation = await seedLocalLog();
      final plain = conflictFor(operation);

      await resolver().resolveConflict(
        SyncPushConflict(
          operationId: plain.operationId,
          tableName: plain.tableName,
          recordRemoteId: plain.recordRemoteId,
          operationType: plain.operationType,
          baseVersion: plain.baseVersion,
          serverVersion: plain.serverVersion,
          localPayload: plain.localPayload,
          serverPayload: {...plain.serverPayload, 'id': localLogRemoteId},
          resolutionHint: 'version_mismatch',
        ),
      );

      final log = await database.select(database.dailyAmalLogs).getSingle();
      expect(log.remoteId, localLogRemoteId);
    });
  });

  group('A10 widget refresh requests are not dropped', () {
    test(
      'a request during a running refresh runs once more after it',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final service = container.read(homeWidgetUpdateServiceProvider);
        var runs = 0;
        final gate = Completer<void>();
        service.debugSyncAndRefreshOverride = () async {
          runs++;
          if (runs == 1) await gate.future;
        };

        final first = service.syncAndRefresh();
        final second = service.syncAndRefresh();
        final third = service.syncAndRefresh();
        gate.complete();
        await Future.wait([first, second, third]);

        expect(runs, 2, reason: 'the two late requests share one extra run');
      },
    );
  });
}

Map<String, dynamic> _localLogPayload(String remoteId) => {
  'remote_id': remoteId,
  'created_at': '2026-10-25T07:00:00.000Z',
  'updated_at': '2026-10-25T07:00:00.000Z',
  'deleted_at': null,
  'version': 1,
  'tracker_item_remote_id': _guestItemRemoteId,
  'local_date': '2026-10-25',
  'is_completed': true,
  'completed_value': 1,
};

Future<void> _insertCategory(
  AppDatabase database, {
  required String id,
  required String remoteId,
  required String syncStatus,
  bool isDefault = true,
  String name = 'Quran',
  DateTime? lastSyncedAt,
}) {
  return database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: id,
          section: TrackerSection.dailyAmal.value,
          name: name,
          iconKey: 'checklist',
          colorToken: 'amal',
          sortOrder: 3,
        ).copyWith(
          remoteId: Value(remoteId),
          userId: const Value(_userId),
          isDefault: Value(isDefault),
          syncStatus: Value(syncStatus),
          lastSyncedAt: Value(lastSyncedAt),
        ),
      );
}

/// What adoption leaves behind: pending default rows with queued uploads.
Future<void> _insertGuestDefaults(AppDatabase database) async {
  await _insertCategory(
    database,
    id: 'category_daily_amal_quran',
    remoteId: _guestCategoryRemoteId,
    syncStatus: SyncRecordStatuses.pending,
  );
  await database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: 'guest-item',
          section: TrackerSection.dailyAmal.value,
          categoryId: 'category_daily_amal_quran',
          title: 'Read one page',
          trackerType: 'boolean',
          iconKey: 'checklist',
          colorToken: 'amal',
          sortOrder: 1,
        ).copyWith(
          remoteId: const Value(_guestItemRemoteId),
          userId: const Value(_userId),
          syncStatus: const Value(SyncRecordStatuses.pending),
        ),
      );
  await database
      .into(database.reminderCategories)
      .insert(
        ReminderCategoriesCompanion.insert(
          id: 'guest-reminder-category',
          name: 'Worship',
        ).copyWith(
          remoteId: const Value(_guestReminderCategoryRemoteId),
          userId: const Value(_userId),
          isDefault: const Value(true),
          syncStatus: const Value(SyncRecordStatuses.pending),
        ),
      );
  await database
      .into(database.reminderRules)
      .insert(
        ReminderRulesCompanion.insert(
          id: 'core_prayer_fajr',
          targetType: ReminderTargetType.prayer.value,
          targetId: 'fajr',
          title: 'Fajr',
        ).copyWith(
          remoteId: const Value(_guestRuleRemoteId),
          userId: const Value(_userId),
          isCore: const Value(true),
          categoryId: const Value('guest-reminder-category'),
          syncStatus: const Value(SyncRecordStatuses.pending),
        ),
      );

  final writer = SyncOutboxWriter(SyncOutboxDao(database));
  await writer.enqueueOrReplacePendingUpsert(
    tableName: SyncTableNames.trackerCategories,
    recordRemoteId: _guestCategoryRemoteId,
    payloadJson: {'remote_id': _guestCategoryRemoteId, 'name': 'Quran'},
    baseVersion: 1,
  );
  await writer.enqueueOrReplacePendingUpsert(
    tableName: SyncTableNames.trackerItems,
    recordRemoteId: _guestItemRemoteId,
    payloadJson: {
      'remote_id': _guestItemRemoteId,
      'category_remote_id': _guestCategoryRemoteId,
      'title': 'Read one page',
    },
    baseVersion: 1,
  );
  await writer.enqueueOrReplacePendingUpsert(
    tableName: SyncTableNames.reminderRules,
    recordRemoteId: _guestRuleRemoteId,
    payloadJson: {'remote_id': _guestRuleRemoteId, 'target_id': 'fajr'},
    baseVersion: 1,
  );
}

/// The account's own copies, as a pull leaves them.
Future<void> _insertCloudTwins(AppDatabase database) async {
  await _insertCategory(
    database,
    id: 'cloud-category',
    remoteId: _cloudCategoryRemoteId,
    syncStatus: SyncRecordStatuses.synced,
    name: 'quran ',
    lastSyncedAt: _now,
  );
  await database
      .into(database.reminderCategories)
      .insert(
        ReminderCategoriesCompanion.insert(
          id: 'cloud-reminder-category',
          name: 'Worship',
        ).copyWith(
          remoteId: const Value(_cloudReminderCategoryRemoteId),
          userId: const Value(_userId),
          isDefault: const Value(true),
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(_now),
        ),
      );
  await database
      .into(database.reminderRules)
      .insert(
        ReminderRulesCompanion.insert(
          id: 'cloud-rule',
          targetType: ReminderTargetType.prayer.value,
          targetId: 'fajr',
          title: 'Fajr',
        ).copyWith(
          remoteId: const Value(_cloudRuleRemoteId),
          userId: const Value(_userId),
          isCore: const Value(true),
          syncStatus: const Value(SyncRecordStatuses.synced),
          lastSyncedAt: Value(_now),
        ),
      );
}

SyncPullChange _cloudCategoryChange() {
  return SyncPullChange(
    tableName: SyncTableNames.trackerCategories,
    remoteId: _cloudCategoryRemoteId,
    operation: SyncOperationType.upsert,
    serverVersion: 40,
    version: 2,
    deletedAt: null,
    payload: {
      'remote_id': _cloudCategoryRemoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': null,
      'version': 2,
      'source_device_id': 'other-phone',
      'section': 'daily_amal',
      'name': 'Quran',
      'description': null,
      'icon_key': 'checklist',
      'color_token': 'amal',
      'sort_order': 3,
      'is_default': true,
      'is_archived': false,
    },
  );
}

SyncPullChange _cloudCoreRuleChange() {
  return SyncPullChange(
    tableName: SyncTableNames.reminderRules,
    remoteId: _cloudRuleRemoteId,
    operation: SyncOperationType.upsert,
    serverVersion: 41,
    version: 2,
    deletedAt: null,
    payload: {
      'remote_id': _cloudRuleRemoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': null,
      'version': 2,
      'source_device_id': 'other-phone',
      'target_type': ReminderTargetType.prayer.value,
      'target_id': 'fajr',
      'title': 'Fajr',
      'title_key': null,
      'description_key': null,
      'is_core': true,
      'can_disable': false,
      'delivery_mode': DeliveryMode.gentleBeep.value,
      'prayer_name': 'fajr',
      'fixed_time_minutes': null,
      'offset_minutes': 0,
      'repeat_days': null,
      'snooze_policy': SnoozePolicy.disabled.value,
      'vibration_enabled': true,
      'sound_key': null,
      'schedule_type': ReminderScheduleType.afterPrayerStart.value,
      'hour': null,
      'minute': null,
      'days_of_week': null,
      'anchor_prayer': 'fajr',
      'anchor_offset': 0,
      'tone': ReminderTone.defaultTone.value,
      'is_enabled': true,
      'note': null,
      'category_id': null,
      'category_remote_id': null,
      'reminder_category_remote_id': null,
    },
  );
}

SyncEngine _buildEngine({
  required AppDatabase database,
  required SyncMetadataRepository metadataRepository,
  required _FakeSyncPullClient pullClient,
  required SyncPushClient pushClient,
  Future<void> Function(List<SyncPullChange>, bool Function())?
  postPullChangeHandler,
  Future<void> Function(bool Function())? postPullRunHandler,
}) {
  final outboxDao = SyncOutboxDao(database);
  return SyncEngine(
    authRepository: _FakeAuthRepository(),
    metadataRepository: metadataRepository,
    connectivityChecker: const _OnlineChecker(),
    batcher: SyncBatcher(outboxDao, includeFailed: true, clock: () => _now),
    pushClient: pushClient,
    pullClient: pullClient,
    outboxDao: outboxDao,
    localApplier: Phase6SyncLocalApplier(database),
    remoteApplier: Phase7SyncRemoteApplier(database),
    database: database,
    conflictResolver: SyncConflictResolver(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
    ),
    accountGenerationGuard: SyncAccountGenerationGuard(),
    postPullChangeHandler: postPullChangeHandler,
    postPullRunHandler: postPullRunHandler,
    clock: () => _now,
  );
}

final class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => _authUser;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(_authUser);

  @override
  Future<AuthUser?> refreshSession() async => _authUser;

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

final class _OnlineChecker implements SyncConnectivityChecker {
  const _OnlineChecker();

  @override
  Future<bool> isOnline() async => true;
}

final class _FakeSyncPullClient implements SyncPullClient {
  SyncPullResponse? response;
  var _served = false;

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) async {
    final next = response;
    if (next == null || _served) {
      return SyncPullResponse(
        serverCursor: request.sinceCursor ?? '0',
        changes: const [],
      );
    }
    _served = true;
    return next;
  }
}

final class _RecordingPushClient implements SyncPushClient {
  final requests = <SyncPushRequest>[];

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    requests.add(request);
    return SyncPushResponse(
      accepted: [
        for (final operation in request.operations)
          SyncPushAccepted(
            operationId: operation.operationId,
            tableName: operation.tableName,
            recordRemoteId: operation.recordRemoteId,
            serverVersion: 100,
          ),
      ],
      conflicts: const [],
      rejected: const [],
    );
  }
}
