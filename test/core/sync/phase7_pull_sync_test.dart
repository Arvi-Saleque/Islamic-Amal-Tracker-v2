import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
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
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  group('Backend Phase 7 pull sync', () {
    late AppDatabase database;
    late SyncMetadataDao metadataDao;
    late SyncMetadataRepository metadataRepository;
    late _FakeSyncPullClient pullClient;
    late SyncEngine engine;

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
      pullClient = _FakeSyncPullClient();
      engine = _buildEngine(
        database: database,
        metadataRepository: metadataRepository,
        pullClient: pullClient,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('empty pull does not crash and does not duplicate rows', () async {
      pullClient.response = SyncPullResponse(
        serverCursor: '0',
        changes: const [],
      );

      final first = await engine.runPullOnce();
      final second = await engine.runPullOnce();

      expect(first.status, SyncPullRunStatus.noOp);
      expect(second.status, SyncPullRunStatus.noOp);
      expect(await database.select(database.appSettings).get(), isEmpty);
      expect(await database.select(database.trackerCategories).get(), isEmpty);
      expect(await database.select(database.trackerItems).get(), isEmpty);
    });

    test('remote inserted tracker category pulls into local Drift', () async {
      pullClient.response = SyncPullResponse(
        serverCursor: '11',
        changes: [_categoryChange(serverVersion: 11)],
      );

      final result = await engine.runPullOnce();

      final category = await _categoryByRemoteId(database, _categoryRemoteId);
      expect(result.status, SyncPullRunStatus.pulled);
      expect(category.name, 'Remote category');
      expect(category.syncStatus, SyncRecordStatuses.synced);
      expect(category.version, 3);
      expect(await metadataRepository.getLastPullCursor(), '11');
    });

    test('remote inserted tracker item pulls into local Drift', () async {
      pullClient.response = SyncPullResponse(
        serverCursor: '12',
        changes: [
          _categoryChange(serverVersion: 11),
          _itemChange(serverVersion: 12),
        ],
      );

      await engine.runPullOnce();

      final category = await _categoryByRemoteId(database, _categoryRemoteId);
      final item = await _itemByRemoteId(database, _itemRemoteId);
      expect(item.title, 'Remote item');
      expect(item.categoryId, category.id);
      expect(item.syncStatus, SyncRecordStatuses.synced);
    });

    test(
      'remote inserted daily amal log resolves tracker item remote ID locally',
      () async {
        pullClient.response = SyncPullResponse(
          serverCursor: '13',
          changes: [
            _categoryChange(serverVersion: 11),
            _itemChange(serverVersion: 12),
            _dailyAmalLogChange(serverVersion: 13),
          ],
        );

        await engine.runPullOnce();

        final item = await _itemByRemoteId(database, _itemRemoteId);
        final logs = await database.select(database.dailyAmalLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, _dailyLogRemoteId);
        expect(logs.single.trackerItemId, item.id);
        expect(logs.single.logDate.year, _logDate.year);
        expect(logs.single.logDate.month, _logDate.month);
        expect(logs.single.logDate.day, _logDate.day);
        expect(logs.single.isCompleted, isTrue);
        expect(logs.single.syncStatus, SyncRecordStatuses.synced);
      },
    );

    test(
      'remote daily amal log with same item and date updates existing row',
      () async {
        await _insertSyncedCategory(database);
        await _insertSyncedItem(database, title: 'Local item');
        await _insertSyncedDailyAmalLog(database, remoteId: _dailyLogRemoteId);
        pullClient.response = SyncPullResponse(
          serverCursor: '14',
          changes: [
            _dailyAmalLogChange(
              remoteId: _otherDailyLogRemoteId,
              serverVersion: 14,
              completedValue: 0,
              isCompleted: false,
            ),
          ],
        );

        await engine.runPullOnce();

        final logs = await database.select(database.dailyAmalLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, _otherDailyLogRemoteId);
        expect(logs.single.completedValue, 0);
        expect(logs.single.isCompleted, isFalse);
      },
    );

    test(
      'remote soft-deleted daily amal log marks local row deleted',
      () async {
        await _insertSyncedCategory(database);
        await _insertSyncedItem(database, title: 'Local item');
        await _insertSyncedDailyAmalLog(database, remoteId: _dailyLogRemoteId);
        pullClient.response = SyncPullResponse(
          serverCursor: '15',
          changes: [
            _dailyAmalLogChange(
              operation: SyncOperationType.delete,
              serverVersion: 15,
              deletedAt: _deletedAt,
            ),
          ],
        );

        await engine.runPullOnce();

        final log = await _dailyAmalLogByRemoteId(database, _dailyLogRemoteId);
        expect(log.deletedAt?.toUtc(), _deletedAt);
        expect(log.syncStatus, SyncRecordStatuses.synced);
      },
    );

    test(
      'remote inserted dhikr log resolves dhikr item remote ID locally',
      () async {
        pullClient.response = SyncPullResponse(
          serverCursor: '16',
          changes: [
            _categoryChange(
              serverVersion: 11,
              section: TrackerSection.dhikr.value,
            ),
            _dhikrItemChange(serverVersion: 12),
            _dhikrLogChange(serverVersion: 16),
          ],
        );

        await engine.runPullOnce();

        final item = await _itemByRemoteId(database, _dhikrItemRemoteId);
        final logs = await database.select(database.dhikrLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, _dhikrLogRemoteId);
        expect(logs.single.trackerItemId, item.id);
        expect(logs.single.logDate.year, _logDate.year);
        expect(logs.single.completedCount, 33);
        expect(logs.single.targetCount, 99);
        expect(logs.single.syncStatus, SyncRecordStatuses.synced);
      },
    );

    test(
      'remote dhikr log with same item and date updates existing row',
      () async {
        await _insertSyncedCategory(
          database,
          section: TrackerSection.dhikr.value,
        );
        await _insertSyncedDhikrItem(database, title: 'Local dhikr');
        await _insertSyncedDhikrLog(database, remoteId: _dhikrLogRemoteId);
        pullClient.response = SyncPullResponse(
          serverCursor: '17',
          changes: [
            _dhikrLogChange(
              remoteId: _otherDhikrLogRemoteId,
              serverVersion: 17,
              completedCount: 77,
            ),
          ],
        );

        await engine.runPullOnce();

        final logs = await database.select(database.dhikrLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, _otherDhikrLogRemoteId);
        expect(logs.single.completedCount, 77);
      },
    );

    test('remote soft-deleted dhikr log marks local row deleted', () async {
      await _insertSyncedCategory(
        database,
        section: TrackerSection.dhikr.value,
      );
      await _insertSyncedDhikrItem(database, title: 'Local dhikr');
      await _insertSyncedDhikrLog(database, remoteId: _dhikrLogRemoteId);
      pullClient.response = SyncPullResponse(
        serverCursor: '18',
        changes: [
          _dhikrLogChange(
            operation: SyncOperationType.delete,
            serverVersion: 18,
            deletedAt: _deletedAt,
          ),
        ],
      );

      await engine.runPullOnce();

      final log = await _dhikrLogByRemoteId(database, _dhikrLogRemoteId);
      expect(log.deletedAt?.toUtc(), _deletedAt);
      expect(log.syncStatus, SyncRecordStatuses.synced);
    });

    test(
      'remote inserted reflection log resolves tracker item remote ID locally',
      () async {
        pullClient.response = SyncPullResponse(
          serverCursor: '18.5',
          changes: [
            _categoryChange(
              serverVersion: 18,
              section: TrackerSection.gunah.value,
            ),
            _itemChange(
              serverVersion: 18,
              remoteId: _reflectionItemRemoteId,
              section: TrackerSection.gunah.value,
              trackerType: TrackerType.reflection.value,
              title: 'Remote reflection item',
              iconKey: 'lock',
              colorToken: 'reflection',
            ),
            _reflectionLogChange(serverVersion: 19),
          ],
        );

        await engine.runPullOnce();

        final item = await _itemByRemoteId(database, _reflectionItemRemoteId);
        final logs = await database.select(database.gunahLogs).get();
        expect(logs, hasLength(1));
        expect(logs.single.remoteId, _reflectionLogRemoteId);
        expect(logs.single.trackerItemId, item.id);
        expect(logs.single.status, GunahStatus.repented.value);
        expect(logs.single.resistanceCount, 2);
        expect(logs.single.note, 'remote private reflection');
        expect(logs.single.syncStatus, SyncRecordStatuses.synced);
      },
    );

    test(
      'remote inserted reminder rule resolves category remote ID locally',
      () async {
        pullClient.response = SyncPullResponse(
          serverCursor: '19',
          changes: [
            _reminderCategoryChange(serverVersion: 19),
            _reminderRuleChange(serverVersion: 20),
          ],
        );

        await engine.runPullOnce();

        final category = await _reminderCategoryByRemoteId(
          database,
          _reminderCategoryRemoteId,
        );
        final rules = await database.select(database.reminderRules).get();
        expect(rules, hasLength(1));
        expect(rules.single.remoteId, _reminderRuleRemoteId);
        expect(rules.single.categoryId, category.id);
        expect(rules.single.isEnabled, isTrue);
        expect(rules.single.syncStatus, SyncRecordStatuses.synced);
      },
    );

    test('remote soft-deleted reminder rule disables local row', () async {
      await _insertSyncedReminderCategory(database);
      await _insertSyncedReminderRule(database);
      pullClient.response = SyncPullResponse(
        serverCursor: '20',
        changes: [
          _reminderRuleChange(
            operation: SyncOperationType.delete,
            serverVersion: 21,
            deletedAt: _deletedAt,
            isEnabled: false,
          ),
        ],
      );

      await engine.runPullOnce();

      final rule = await _reminderRuleByRemoteId(
        database,
        _reminderRuleRemoteId,
      );
      expect(rule.deletedAt?.toUtc(), _deletedAt);
      expect(rule.isEnabled, isFalse);
      expect(rule.syncStatus, SyncRecordStatuses.synced);
    });

    test(
      'pull with duplicate remote_ids collapses correctly and updates only canonical row during delete',
      () async {
        await _insertSyncedReminderCategory(database);

        // Insert duplicate 1: soft-deleted core row
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'core_prayer_fajr',
                remoteId: const Value(_reminderRuleRemoteId),
                userId: const Value(_userId),
                targetType: ReminderTargetType.custom.value,
                targetId: 'fajr_target',
                title: 'Core Fajr Reminder',
                deletedAt: Value(DateTime.utc(2026, 6, 1)),
                isEnabled: const Value(false),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(DateTime.utc(2026, 6, 1)),
                updatedAt: Value(DateTime.utc(2026, 6, 1)),
                deliveryMode: Value(DeliveryMode.gentleBeep.value),
                snoozePolicy: Value(SnoozePolicy.disabled.value),
                vibrationEnabled: const Value(true),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(ReminderTone.defaultTone.value),
                categoryId: const Value(_localReminderCategoryId),
              ),
            );

        // Insert duplicate 2: active UUID row (canonical, more recently updated)
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'uuid_active_rule',
                remoteId: const Value(_reminderRuleRemoteId),
                userId: const Value(_userId),
                targetType: ReminderTargetType.custom.value,
                targetId: 'fajr_target',
                title: 'Active Fajr Reminder',
                isEnabled: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(DateTime.utc(2026, 6, 2)),
                updatedAt: Value(DateTime.utc(2026, 6, 2)),
                deliveryMode: Value(DeliveryMode.gentleBeep.value),
                snoozePolicy: Value(SnoozePolicy.disabled.value),
                vibrationEnabled: const Value(true),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(ReminderTone.defaultTone.value),
                categoryId: const Value(_localReminderCategoryId),
              ),
            );

        pullClient.response = SyncPullResponse(
          serverCursor: '25',
          changes: [
            _reminderRuleChange(
              operation: SyncOperationType.delete,
              serverVersion: 25,
              deletedAt: _deletedAt,
              isEnabled: false,
            ),
          ],
        );

        final result = await engine.runPullOnce();
        expect(result.status, SyncPullRunStatus.pulled);

        // Verify active canonical rule is soft-deleted
        final activeRule = await (database.select(
          database.reminderRules,
        )..where((row) => row.id.equals('uuid_active_rule'))).getSingle();
        expect(activeRule.deletedAt?.toUtc(), _deletedAt);
        expect(activeRule.isEnabled, isFalse);
        expect(activeRule.remoteId, _reminderRuleRemoteId);

        // Verify core row is tombstoned and stays soft-deleted
        final coreRule = await (database.select(
          database.reminderRules,
        )..where((row) => row.id.equals('core_prayer_fajr'))).getSingle();
        expect(coreRule.remoteId, startsWith('tombstone_'));
        expect(coreRule.deletedAt?.toUtc(), DateTime.utc(2026, 6, 1));
        expect(coreRule.isEnabled, isFalse);
      },
    );

    test(
      'pull with duplicate remote_ids collapses correctly and updates only canonical row during upsert',
      () async {
        await _insertSyncedReminderCategory(database);

        // Insert duplicate 1: soft-deleted core row
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'core_prayer_fajr',
                remoteId: const Value(_reminderRuleRemoteId),
                userId: const Value(_userId),
                targetType: ReminderTargetType.custom.value,
                targetId: 'fajr_target',
                title: 'Core Fajr Reminder',
                deletedAt: Value(DateTime.utc(2026, 6, 1)),
                isEnabled: const Value(false),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(DateTime.utc(2026, 6, 1)),
                updatedAt: Value(DateTime.utc(2026, 6, 1)),
                deliveryMode: Value(DeliveryMode.gentleBeep.value),
                snoozePolicy: Value(SnoozePolicy.disabled.value),
                vibrationEnabled: const Value(true),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(ReminderTone.defaultTone.value),
                categoryId: const Value(_localReminderCategoryId),
              ),
            );

        // Insert duplicate 2: active UUID row (canonical, more recently updated)
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'uuid_active_rule',
                remoteId: const Value(_reminderRuleRemoteId),
                userId: const Value(_userId),
                targetType: ReminderTargetType.custom.value,
                targetId: 'fajr_target',
                title: 'Active Fajr Reminder',
                isEnabled: const Value(true),
                syncStatus: const Value(SyncRecordStatuses.synced),
                createdAt: Value(DateTime.utc(2026, 6, 2)),
                updatedAt: Value(DateTime.utc(2026, 6, 2)),
                deliveryMode: Value(DeliveryMode.gentleBeep.value),
                snoozePolicy: Value(SnoozePolicy.disabled.value),
                vibrationEnabled: const Value(true),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(ReminderTone.defaultTone.value),
                categoryId: const Value(_localReminderCategoryId),
              ),
            );

        pullClient.response = SyncPullResponse(
          serverCursor: '26',
          changes: [
            _reminderRuleChange(
              operation: SyncOperationType.upsert,
              serverVersion: 26,
              isEnabled: true,
              title: 'Updated Title',
            ),
          ],
        );

        final result = await engine.runPullOnce();
        expect(result.status, SyncPullRunStatus.pulled);

        // Verify active canonical rule is updated
        final activeRule = await (database.select(
          database.reminderRules,
        )..where((row) => row.id.equals('uuid_active_rule'))).getSingle();
        expect(activeRule.title, 'Updated Title');
        expect(activeRule.remoteId, _reminderRuleRemoteId);

        // Verify core row is tombstoned and not updated
        final coreRule = await (database.select(
          database.reminderRules,
        )..where((row) => row.id.equals('core_prayer_fajr'))).getSingle();
        expect(coreRule.remoteId, startsWith('tombstone_'));
        expect(coreRule.title, 'Core Fajr Reminder');
      },
    );

    test('post-pull hook runs after reminder changes apply', () async {
      final calls = <List<SyncPullChange>>[];
      engine = _buildEngine(
        database: database,
        metadataRepository: metadataRepository,
        pullClient: pullClient,
        postPullChangeHandler: (changes) async => calls.add(changes),
      );
      pullClient.response = SyncPullResponse(
        serverCursor: '21',
        changes: [
          _reminderCategoryChange(serverVersion: 21),
          _reminderRuleChange(serverVersion: 22),
        ],
      );

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.pulled);
      expect(calls, hasLength(1));
      expect(calls.single.map((change) => change.tableName), [
        SyncTableNames.reminderCategories,
        SyncTableNames.reminderRules,
      ]);
      expect(await metadataRepository.getLastPullCursor(), '21');
    });

    test(
      'remote updated tracker item updates existing local row by remoteId',
      () async {
        await _insertSyncedCategory(database);
        await _insertSyncedItem(database, title: 'Old local title');
        pullClient.response = SyncPullResponse(
          serverCursor: '20',
          changes: [
            _itemChange(
              serverVersion: 20,
              version: 5,
              title: 'Updated remote title',
            ),
          ],
        );

        await engine.runPullOnce();

        final rows = await database.select(database.trackerItems).get();
        final item = await _itemByRemoteId(database, _itemRemoteId);
        expect(rows, hasLength(1));
        expect(item.id, _localItemId);
        expect(item.title, 'Updated remote title');
        expect(item.version, 5);
      },
    );

    test(
      'remote soft-deleted tracker item sets local deletedAt and disappears from active UI queries',
      () async {
        await _insertSyncedCategory(database);
        await _insertSyncedItem(database, title: 'To delete');
        pullClient.response = SyncPullResponse(
          serverCursor: '21',
          changes: [
            _itemChange(
              operation: SyncOperationType.delete,
              serverVersion: 21,
              deletedAt: _deletedAt,
              title: 'To delete',
            ),
          ],
        );
        final repository = buildTestTrackerRepository(database: database);

        await engine.runPullOnce();

        final item = await _itemByRemoteId(database, _itemRemoteId);
        final activeItems = await repository.getItems(TrackerSection.dailyAmal);
        expect(item.deletedAt?.toUtc(), _deletedAt);
        expect(item.isArchived, isTrue);
        expect(activeItems, isEmpty);
      },
    );

    test('local pending row is not overwritten by remote pull', () async {
      await _insertSyncedCategory(database);
      await _insertSyncedItem(
        database,
        title: 'Local pending title',
        syncStatus: SyncRecordStatuses.pending,
        version: 2,
      );
      pullClient.response = SyncPullResponse(
        serverCursor: '22',
        changes: [
          _itemChange(
            serverVersion: 22,
            version: 7,
            title: 'Remote should not win',
          ),
        ],
      );

      await engine.runPullOnce();

      final item = await _itemByRemoteId(database, _itemRemoteId);
      final diagnostic = await metadataDao.getValue(
        Phase7SyncRemoteApplier.protectedRemoteChangeMetadataKey,
      );
      final diagnosticJson = jsonDecode(diagnostic!) as Map<String, dynamic>;

      expect(item.title, 'Local pending title');
      expect(item.version, 2);
      expect(item.syncStatus, SyncRecordStatuses.pending);
      expect(diagnosticJson['table'], SyncTableNames.trackerItems);
      expect(diagnosticJson['remoteId'], _itemRemoteId);
      expect(diagnosticJson['operation'], 'upsert');
      expect(diagnosticJson['serverVersion'], 22);
      expect(diagnosticJson['localSyncStatus'], SyncRecordStatuses.pending);
      expect(diagnosticJson['reason'], 'local_row_not_synced');
      expect(diagnostic, isNot(contains('Remote should not win')));
    });

    test(
      'pull is idempotent: same pull twice does not duplicate rows',
      () async {
        pullClient.response = SyncPullResponse(
          serverCursor: '12',
          changes: [
            _categoryChange(serverVersion: 11),
            _itemChange(serverVersion: 12),
          ],
        );

        await engine.runPullOnce();
        await engine.runPullOnce();

        expect(
          await database.select(database.trackerCategories).get(),
          hasLength(1),
        );
        expect(
          await database.select(database.trackerItems).get(),
          hasLength(1),
        );
      },
    );

    test('cursor is only updated after successful local transaction', () async {
      await metadataRepository.setLastPullCursor('5');
      // A broken row (no title) fails the page.
      final valid = _itemChange(serverVersion: 30);
      final broken = SyncPullChange(
        tableName: valid.tableName,
        remoteId: valid.remoteId,
        operation: valid.operation,
        serverVersion: valid.serverVersion,
        version: valid.version,
        deletedAt: valid.deletedAt,
        payload: {...valid.payload}..remove('title'),
      );
      pullClient.response = SyncPullResponse(
        serverCursor: '30',
        changes: [_categoryChange(serverVersion: 29), broken],
      );

      final result = await engine.runPullOnce();

      expect(result.status, SyncPullRunStatus.failed);
      expect(await metadataRepository.getLastPullCursor(), '5');
      expect(await database.select(database.trackerItems).get(), isEmpty);
    });

    // 2026-11-16: a log whose item was not on the phone failed every pull
    // and kept the cursor in place, so sync stayed broken.
    test(
      'a row whose parent is missing waits instead of failing the pull',
      () async {
        await metadataRepository.setLastPullCursor('5');
        pullClient.response = SyncPullResponse(
          serverCursor: '30',
          changes: [
            _itemChange(serverVersion: 30),
            _dailyAmalLogChange(serverVersion: 31),
          ],
        );

        final first = await engine.runPullOnce();

        expect(first.status, isNot(SyncPullRunStatus.failed));
        expect(await metadataRepository.getLastPullCursor(), '30');
        expect(await database.select(database.trackerItems).get(), isEmpty);
        expect(await database.select(database.dailyAmalLogs).get(), isEmpty);
        final waiting = await metadataDao.getValue(
          Phase7SyncRemoteApplier.deferredChangesMetadataKey,
        );
        expect(jsonDecode(waiting!) as List<dynamic>, hasLength(2));

        // The category comes in a later page: the item and its log follow.
        pullClient.response = SyncPullResponse(
          serverCursor: '40',
          changes: [_categoryChange(serverVersion: 40)],
        );
        final second = await engine.runPullOnce();

        expect(second.status, SyncPullRunStatus.pulled);
        expect(
          await database.select(database.trackerItems).get(),
          hasLength(1),
        );
        final log = await _dailyAmalLogByRemoteId(database, _dailyLogRemoteId);
        expect(log.isCompleted, isTrue);
        expect(
          await metadataDao.getValue(
            Phase7SyncRemoteApplier.deferredChangesMetadataKey,
          ),
          isNull,
        );
      },
    );

    test('a newer copy of a waiting row replaces it', () async {
      pullClient.response = SyncPullResponse(
        serverCursor: '31',
        changes: [_dailyAmalLogChange(serverVersion: 31, completedValue: 1)],
      );
      await engine.runPullOnce();

      pullClient.response = SyncPullResponse(
        serverCursor: '50',
        changes: [
          _categoryChange(serverVersion: 40),
          _itemChange(serverVersion: 41),
          _dailyAmalLogChange(
            serverVersion: 50,
            version: 3,
            completedValue: 0,
            isCompleted: false,
          ),
        ],
      );
      await engine.runPullOnce();

      final log = await _dailyAmalLogByRemoteId(database, _dailyLogRemoteId);
      expect(log.isCompleted, isFalse);
      expect(
        await metadataDao.getValue(
          Phase7SyncRemoteApplier.deferredChangesMetadataKey,
        ),
        isNull,
      );
    });
  });
}

const _userId = '123e4567-e89b-42d3-a456-426614174099';
const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _categoryRemoteId = '30000000-0000-4000-8000-000000000001';
const _itemRemoteId = '30000000-0000-4000-8000-000000000002';
const _dailyLogRemoteId = '30000000-0000-4000-8000-000000000003';
const _otherDailyLogRemoteId = '30000000-0000-4000-8000-000000000004';
const _dhikrItemRemoteId = '30000000-0000-4000-8000-000000000005';
const _dhikrLogRemoteId = '30000000-0000-4000-8000-000000000006';
const _otherDhikrLogRemoteId = '30000000-0000-4000-8000-000000000007';
const _reflectionItemRemoteId = '30000000-0000-4000-8000-000000000010';
const _reflectionLogRemoteId = '30000000-0000-4000-8000-000000000011';
const _reminderCategoryRemoteId = '30000000-0000-4000-8000-000000000008';
const _reminderRuleRemoteId = '30000000-0000-4000-8000-000000000009';
const _localCategoryId = 'local-category';
const _localItemId = 'local-item';
const _localDhikrItemId = 'local-dhikr-item';
const _localReminderCategoryId = 'local-reminder-category';
const _localReminderRuleId = 'local-reminder-rule';
final _now = DateTime.utc(2026, 6, 2, 12);
final _deletedAt = DateTime.utc(2026, 6, 2, 13);
final _logDate = DateTime.utc(2026, 6, 2);
const _authUser = AuthUser(id: _userId, email: 'test@example.com');

SyncEngine _buildEngine({
  required AppDatabase database,
  required SyncMetadataRepository metadataRepository,
  required _FakeSyncPullClient pullClient,
  Future<void> Function(List<SyncPullChange> changes)? postPullChangeHandler,
}) {
  final outboxDao = SyncOutboxDao(database);
  return SyncEngine(
    authRepository: _FakeAuthRepository(user: _authUser),
    metadataRepository: metadataRepository,
    connectivityChecker: _FakeConnectivityChecker(isOnlineValue: true),
    batcher: SyncBatcher(outboxDao),
    pushClient: const _FakeSyncPushClient(),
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
    postPullChangeHandler: postPullChangeHandler == null
        ? null
        : (changes, _) => postPullChangeHandler(changes),
    clock: () => _now,
  );
}

SyncPullChange _categoryChange({
  required int serverVersion,
  String section = 'daily_amal',
}) {
  return SyncPullChange(
    tableName: SyncTableNames.trackerCategories,
    remoteId: _categoryRemoteId,
    operation: SyncOperationType.upsert,
    serverVersion: serverVersion,
    version: 3,
    deletedAt: null,
    payload: {
      'remote_id': _categoryRemoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': null,
      'version': 3,
      'source_device_id': _deviceId,
      'section': section,
      'name': 'Remote category',
      'description': null,
      'icon_key': 'school',
      'color_token': 'amal',
      'sort_order': 1,
      'is_default': false,
      'is_archived': false,
    },
  );
}

SyncPullChange _itemChange({
  required int serverVersion,
  SyncOperationType operation = SyncOperationType.upsert,
  int version = 4,
  String title = 'Remote item',
  String categoryRemoteId = _categoryRemoteId,
  String tableName = SyncTableNames.trackerItems,
  String remoteId = _itemRemoteId,
  String section = 'daily_amal',
  String trackerType = 'boolean',
  String iconKey = 'checklist',
  String colorToken = 'amal',
  DateTime? deletedAt,
}) {
  return SyncPullChange(
    tableName: tableName,
    remoteId: remoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: version,
    deletedAt: deletedAt,
    payload: {
      'remote_id': remoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'source_device_id': _deviceId,
      'section': section,
      'category_id': categoryRemoteId,
      'category_remote_id': categoryRemoteId,
      'title': title,
      'description': null,
      'tracker_type': trackerType,
      'target_value': null,
      'unit': null,
      'icon_key': iconKey,
      'color_token': colorToken,
      'sort_order': 1,
      'is_default': false,
      'is_favorite': false,
      'is_archived': deletedAt != null,
      'reminder_enabled': false,
      'routine_slot': null,
      'metadata_json': null,
    },
  );
}

SyncPullChange _dailyAmalLogChange({
  int serverVersion = 13,
  SyncOperationType operation = SyncOperationType.upsert,
  String remoteId = _dailyLogRemoteId,
  int version = 2,
  double completedValue = 1,
  bool isCompleted = true,
  DateTime? deletedAt,
}) {
  return SyncPullChange(
    tableName: SyncTableNames.dailyAmalLogs,
    remoteId: remoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: version,
    deletedAt: deletedAt,
    payload: {
      'remote_id': remoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'source_device_id': _deviceId,
      'tracker_item_id': _itemRemoteId,
      'tracker_item_remote_id': _itemRemoteId,
      'local_date': _logDate.toIso8601String(),
      'completed_value': completedValue,
      'logged_at': '2026-06-02T11:00:00.000Z',
      'completed_at': isCompleted ? '2026-06-02T11:00:00.000Z' : null,
      'is_completed': isCompleted,
      'note': 'remote daily completion',
    },
  );
}

SyncPullChange _dhikrItemChange({required int serverVersion}) {
  return _itemChange(
    serverVersion: serverVersion,
    tableName: SyncTableNames.dhikrItems,
    remoteId: _dhikrItemRemoteId,
    section: TrackerSection.dhikr.value,
    title: 'Remote dhikr',
    trackerType: TrackerType.counter.value,
    iconKey: 'beads',
    colorToken: 'dhikr',
  );
}

SyncPullChange _dhikrLogChange({
  int serverVersion = 16,
  SyncOperationType operation = SyncOperationType.upsert,
  String remoteId = _dhikrLogRemoteId,
  int version = 2,
  int completedCount = 33,
  int targetCount = 99,
  DateTime? deletedAt,
}) {
  return SyncPullChange(
    tableName: SyncTableNames.dhikrLogs,
    remoteId: remoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: version,
    deletedAt: deletedAt,
    payload: {
      'remote_id': remoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'source_device_id': _deviceId,
      'dhikr_item_id': _dhikrItemRemoteId,
      'dhikr_item_remote_id': _dhikrItemRemoteId,
      'tracker_item_id': _dhikrItemRemoteId,
      'tracker_item_remote_id': _dhikrItemRemoteId,
      'local_date': _logDate.toIso8601String(),
      'log_date': _logDate.toIso8601String(),
      'target_count': targetCount,
      'completed_count': completedCount,
      'current_count': completedCount,
      'session_count': 4,
      'logged_at': '2026-06-02T11:00:00.000Z',
      'completed_at': completedCount >= targetCount
          ? '2026-06-02T11:00:00.000Z'
          : null,
      'is_completed': completedCount >= targetCount,
      'note': 'remote dhikr count',
    },
  );
}

SyncPullChange _reflectionLogChange({
  required int serverVersion,
  SyncOperationType operation = SyncOperationType.upsert,
  String remoteId = _reflectionLogRemoteId,
  int version = 2,
  DateTime? deletedAt,
}) {
  return SyncPullChange(
    tableName: SyncTableNames.reflectionLogs,
    remoteId: remoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: version,
    deletedAt: deletedAt,
    payload: {
      'remote_id': remoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'source_device_id': _deviceId,
      'local_date': _logDate.toIso8601String(),
      'content': 'remote private reflection',
      'is_private': true,
      'metadata_json': {
        'tracker_item_remote_id': _reflectionItemRemoteId,
        'status': GunahStatus.repented.value,
        'resistance_count': 2,
        'note': 'remote private reflection',
        'logged_at': '2026-06-02T11:00:00.000Z',
      },
    },
  );
}

SyncPullChange _reminderCategoryChange({
  required int serverVersion,
  SyncOperationType operation = SyncOperationType.upsert,
  DateTime? deletedAt,
}) {
  return SyncPullChange(
    tableName: SyncTableNames.reminderCategories,
    remoteId: _reminderCategoryRemoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: 3,
    deletedAt: deletedAt,
    payload: {
      'remote_id': _reminderCategoryRemoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': 3,
      'source_device_id': _deviceId,
      'name': 'Remote reminder category',
      'icon_key': 'alarm',
      'color_token': 'reminder',
      'is_default': false,
      'sort_order': 2,
    },
  );
}

SyncPullChange _reminderRuleChange({
  int serverVersion = 20,
  SyncOperationType operation = SyncOperationType.upsert,
  bool isEnabled = true,
  DateTime? deletedAt,
  String title = 'Remote reminder',
}) {
  return SyncPullChange(
    tableName: SyncTableNames.reminderRules,
    remoteId: _reminderRuleRemoteId,
    operation: operation,
    serverVersion: serverVersion,
    version: 4,
    deletedAt: deletedAt,
    payload: {
      'remote_id': _reminderRuleRemoteId,
      'user_id': _userId,
      'created_at': '2026-06-02T10:00:00.000Z',
      'updated_at': '2026-06-02T11:00:00.000Z',
      'deleted_at': deletedAt?.toIso8601String(),
      'version': 4,
      'source_device_id': _deviceId,
      'target_type': ReminderTargetType.custom.value,
      'target_id': 'remote_reminder',
      'title': title,
      'title_key': null,
      'description_key': null,
      'is_core': false,
      'can_disable': true,
      'delivery_mode': DeliveryMode.gentleBeep.value,
      'prayer_name': null,
      'fixed_time_minutes': 9 * 60,
      'offset_minutes': null,
      'repeat_days': '1,2,3,4,5,6,7',
      'snooze_policy': SnoozePolicy.disabled.value,
      'vibration_enabled': true,
      'sound_key': 'gentle',
      'schedule_type': ReminderScheduleType.fixedTime.value,
      'hour': 9,
      'minute': 0,
      'days_of_week': '1,2,3,4,5,6,7',
      'anchor_prayer': null,
      'anchor_offset': null,
      'tone': ReminderTone.defaultTone.value,
      'is_enabled': isEnabled,
      'note': 'remote reminder note',
      'category_id': _reminderCategoryRemoteId,
      'category_remote_id': _reminderCategoryRemoteId,
      'reminder_category_remote_id': _reminderCategoryRemoteId,
    },
  );
}

Future<void> _insertSyncedCategory(
  AppDatabase database, {
  String section = 'daily_amal',
}) {
  return database
      .into(database.trackerCategories)
      .insert(
        TrackerCategoriesCompanion.insert(
          id: _localCategoryId,
          remoteId: const Value(_categoryRemoteId),
          userId: const Value(_userId),
          section: section,
          name: 'Local category',
          iconKey: 'school',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: const Value(SyncRecordStatuses.synced),
          version: const Value(3),
        ),
      );
}

Future<void> _insertSyncedDhikrItem(
  AppDatabase database, {
  required String title,
  String syncStatus = SyncRecordStatuses.synced,
  int version = 4,
}) {
  return database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: _localDhikrItemId,
          remoteId: const Value(_dhikrItemRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dhikr.value,
          categoryId: _localCategoryId,
          title: title,
          trackerType: TrackerType.counter.value,
          iconKey: 'beads',
          colorToken: 'dhikr',
          sortOrder: 1,
          syncStatus: Value(syncStatus),
          version: Value(version),
        ),
      );
}

Future<void> _insertSyncedItem(
  AppDatabase database, {
  required String title,
  String syncStatus = SyncRecordStatuses.synced,
  int version = 4,
}) {
  return database
      .into(database.trackerItems)
      .insert(
        TrackerItemsCompanion.insert(
          id: _localItemId,
          remoteId: const Value(_itemRemoteId),
          userId: const Value(_userId),
          section: TrackerSection.dailyAmal.value,
          categoryId: _localCategoryId,
          title: title,
          trackerType: TrackerType.boolean.value,
          iconKey: 'checklist',
          colorToken: 'amal',
          sortOrder: 1,
          syncStatus: Value(syncStatus),
          version: Value(version),
        ),
      );
}

Future<void> _insertSyncedDailyAmalLog(
  AppDatabase database, {
  required String remoteId,
  String syncStatus = SyncRecordStatuses.synced,
}) {
  return database
      .into(database.dailyAmalLogs)
      .insert(
        DailyAmalLogsCompanion.insert(
          id: remoteId,
          remoteId: Value(remoteId),
          userId: const Value(_userId),
          trackerItemId: _localItemId,
          logDate: _logDate,
          completedValue: const Value(1),
          isCompleted: const Value(true),
          syncStatus: Value(syncStatus),
          version: const Value(2),
        ),
      );
}

Future<void> _insertSyncedDhikrLog(
  AppDatabase database, {
  required String remoteId,
  String syncStatus = SyncRecordStatuses.synced,
}) {
  return database
      .into(database.dhikrLogs)
      .insert(
        DhikrLogsCompanion.insert(
          id: remoteId,
          remoteId: Value(remoteId),
          userId: const Value(_userId),
          trackerItemId: _localDhikrItemId,
          logDate: _logDate,
          targetCount: const Value(99),
          completedCount: const Value(33),
          sessionCount: const Value(4),
          syncStatus: Value(syncStatus),
          version: const Value(2),
        ),
      );
}

Future<void> _insertSyncedReminderCategory(AppDatabase database) {
  return database
      .into(database.reminderCategories)
      .insert(
        ReminderCategoriesCompanion.insert(
          id: _localReminderCategoryId,
          remoteId: const Value(_reminderCategoryRemoteId),
          userId: const Value(_userId),
          name: 'Local reminder category',
          iconKey: const Value('alarm'),
          colorToken: const Value('reminder'),
          syncStatus: const Value(SyncRecordStatuses.synced),
          version: const Value(3),
        ),
      );
}

Future<void> _insertSyncedReminderRule(AppDatabase database) {
  return database
      .into(database.reminderRules)
      .insert(
        ReminderRulesCompanion.insert(
          id: _localReminderRuleId,
          remoteId: const Value(_reminderRuleRemoteId),
          userId: const Value(_userId),
          targetType: ReminderTargetType.custom.value,
          targetId: 'remote_reminder',
          title: 'Local reminder',
          deliveryMode: Value(DeliveryMode.gentleBeep.value),
          snoozePolicy: Value(SnoozePolicy.disabled.value),
          vibrationEnabled: const Value(true),
          scheduleType: Value(ReminderScheduleType.fixedTime.value),
          hour: const Value(9),
          minute: const Value(0),
          tone: Value(ReminderTone.defaultTone.value),
          isEnabled: const Value(true),
          categoryId: const Value(_localReminderCategoryId),
          syncStatus: const Value(SyncRecordStatuses.synced),
          version: const Value(4),
        ),
      );
}

Future<TrackerCategory> _categoryByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.trackerCategories,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<TrackerItem> _itemByRemoteId(AppDatabase database, String remoteId) {
  return (database.select(
    database.trackerItems,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<DailyAmalLog> _dailyAmalLogByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.dailyAmalLogs,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<DhikrLog> _dhikrLogByRemoteId(AppDatabase database, String remoteId) {
  return (database.select(
    database.dhikrLogs,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<ReminderCategory> _reminderCategoryByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.reminderCategories,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<ReminderRule> _reminderRuleByRemoteId(
  AppDatabase database,
  String remoteId,
) {
  return (database.select(
    database.reminderRules,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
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

  @override
  Future<bool> isOnline() async => isOnlineValue;
}

final class _FakeSyncPullClient implements SyncPullClient {
  SyncPullResponse? response;
  final requests = <SyncPullRequest>[];

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) async {
    requests.add(request);
    return response ??
        SyncPullResponse(
          serverCursor: request.sinceCursor ?? '0',
          changes: const [],
        );
  }
}

final class _FakeSyncPushClient implements SyncPushClient {
  const _FakeSyncPushClient();

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) {
    throw UnimplementedError();
  }
}
