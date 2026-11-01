import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/syncable_table_registry.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/local_sync_table_mapping.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_field_factory.dart';

void main() {
  late AppDatabase database;
  late SyncMetadataDao metadataDao;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    metadataDao = SyncMetadataDao(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('sync_metadata stores, updates, removes, and lists values', () async {
    expect(await metadataDao.getValue('missing'), isNull);

    await metadataDao.setValue('sample_key', 'first');
    expect(await metadataDao.getValue('sample_key'), 'first');

    await metadataDao.setValue('sample_key', 'second');
    expect(await metadataDao.getValue('sample_key'), 'second');

    await metadataDao.setValue(SyncMetadataKeys.deviceId, _uuid());
    expect(await metadataDao.getValue(SyncMetadataKeys.deviceId), isNotNull);

    final allMetadata = await metadataDao.getAllMetadata();
    expect(allMetadata, contains('sample_key'));
    expect(allMetadata, contains(SyncMetadataKeys.deviceId));

    await metadataDao.removeValue('sample_key');
    expect(await metadataDao.getValue('sample_key'), isNull);
  });

  test(
    'stable device id is generated once and persisted in metadata',
    () async {
      final localStore = _MemoryDeviceIdLocalStore();
      final service = SyncDeviceIdService(metadataDao, localStore: localStore);

      final first = await service.getOrCreateDeviceId();
      final second = await service.getOrCreateDeviceId();

      expect(first, second);
      expect(_isUuid(first), isTrue);
      expect(await metadataDao.getValue(SyncMetadataKeys.deviceId), first);
      expect(await localStore.readDeviceId(), first);
    },
  );

  test('device id lookup mirrors metadata and local storage', () async {
    final metadataDeviceId = _uuid();
    final localOnlyDeviceId = '123e4567-e89b-42d3-a456-426614174111';
    final metadataWinsDeviceId = '123e4567-e89b-42d3-a456-426614174222';
    final staleLocalDeviceId = '123e4567-e89b-42d3-a456-426614174333';

    final emptyLocalStore = _MemoryDeviceIdLocalStore();
    await metadataDao.setValue(SyncMetadataKeys.deviceId, metadataDeviceId);
    final metadataService = SyncDeviceIdService(
      metadataDao,
      localStore: emptyLocalStore,
    );

    expect(await metadataService.getExistingDeviceId(), metadataDeviceId);
    expect(await emptyLocalStore.readDeviceId(), metadataDeviceId);

    await metadataDao.removeValue(SyncMetadataKeys.deviceId);
    final localStore = _MemoryDeviceIdLocalStore(localOnlyDeviceId);
    final localService = SyncDeviceIdService(
      metadataDao,
      localStore: localStore,
    );

    expect(await localService.getOrCreateDeviceId(), localOnlyDeviceId);
    expect(
      await metadataDao.getValue(SyncMetadataKeys.deviceId),
      localOnlyDeviceId,
    );

    await metadataDao.setValue(SyncMetadataKeys.deviceId, metadataWinsDeviceId);
    final staleLocalStore = _MemoryDeviceIdLocalStore(staleLocalDeviceId);
    final staleRepairService = SyncDeviceIdService(
      metadataDao,
      localStore: staleLocalStore,
    );

    expect(
      await staleRepairService.getExistingDeviceId(),
      metadataWinsDeviceId,
    );
    expect(await staleLocalStore.readDeviceId(), metadataWinsDeviceId);
  });

  test('sync_outbox inserts operations with pending defaults', () async {
    final outboxDao = SyncOutboxDao(database);

    await outboxDao.insertOperation(
      tableName: 'tracker_items',
      recordRemoteId: _uuid(),
      operationType: SyncOperationTypes.upsert,
      payloadJson: jsonEncode({'title': 'Read Quran'}),
    );

    final operation = (await outboxDao.getPendingOperations()).single;

    expect(operation.operationId, isNotEmpty);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.status, SyncOutboxStatuses.pending);
    expect(operation.attemptCount, 0);
    expect(operation.createdAt, isNotNull);
    expect(jsonDecode(operation.payloadJson), {'title': 'Read Quran'});
    expect(await outboxDao.countPendingOperations(), 1);
    expect(await outboxDao.countFailedOperations(), 0);
    expect(await outboxDao.countConflictOperations(), 0);
  });

  test('sync_outbox helpers use operation statuses only', () async {
    final outboxDao = SyncOutboxDao(database);
    const misplacedRecordStatuses = {
      'local_only',
      'pending_create',
      'pending_update',
      'pending_delete',
    };

    expect(
      SyncOutboxStatuses.allowed.intersection(misplacedRecordStatuses),
      isEmpty,
    );
    expect(
      () => outboxDao.insertOperation(
        tableName: 'tracker_items',
        recordRemoteId: _uuid(),
        operationType: 'merge',
        payloadJson: jsonEncode({'title': 'Invalid'}),
      ),
      throwsArgumentError,
    );

    await database
        .into(database.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            recordTableName: 'tracker_items',
            recordRemoteId: _uuid(),
            operationType: SyncOperationTypes.upsert,
            payloadJson: jsonEncode({'title': 'Legacy status'}),
            status: const Value('pending_update'),
          ),
        );

    expect(await outboxDao.getPendingOperations(), isEmpty);
    expect(await outboxDao.countPendingOperations(), 0);
  });

  test(
    'sync_outbox deletePermanentlyFailedOperations removes only failed rows',
    () async {
      final outboxDao = SyncOutboxDao(database);

      await outboxDao.insertOperation(
        tableName: 'tracker_items',
        recordRemoteId: _uuid(),
        operationType: SyncOperationTypes.upsert,
        payloadJson: jsonEncode({'title': 'Pending'}),
        status: SyncOutboxStatuses.pending,
      );

      final failedOpId = _uuid();
      await database
          .into(database.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: Value(failedOpId),
              recordTableName: 'tracker_items',
              recordRemoteId: _uuid(),
              operationType: SyncOperationTypes.upsert,
              payloadJson: jsonEncode({'title': 'Failed'}),
              status: const Value(SyncOutboxStatuses.failed),
              attemptCount: const Value(5),
              createdAt: Value(DateTime.now()),
            ),
          );

      expect(await outboxDao.countPendingOperations(), 1);
      expect(await outboxDao.countFailedOperations(), 1);

      final deletedCount = await outboxDao.deletePermanentlyFailedOperations();
      expect(deletedCount, 1);

      expect(await outboxDao.countPendingOperations(), 1);
      expect(await outboxDao.countFailedOperations(), 0);
    },
  );

  test('pending upsert replacement collapses duplicate queued rows', () async {
    final outboxDao = SyncOutboxDao(database);
    final writer = SyncOutboxWriter(outboxDao);
    const recordRemoteId = '99999999-9999-4999-9999-999999999999';
    const keepOperationId = '11111111-1111-4111-8111-111111111111';
    const duplicateOperationId = '22222222-2222-4222-8222-222222222222';

    await database
        .into(database.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: const Value('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
            operationId: const Value(keepOperationId),
            recordTableName: 'app_settings',
            recordRemoteId: recordRemoteId,
            operationType: SyncOperationTypes.upsert,
            payloadJson: jsonEncode({'value': 'first'}),
            baseVersion: const Value(1),
            createdAt: Value(DateTime.utc(2026, 1, 1)),
          ),
        );
    await database
        .into(database.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            id: const Value('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
            operationId: const Value(duplicateOperationId),
            recordTableName: 'app_settings',
            recordRemoteId: recordRemoteId,
            operationType: SyncOperationTypes.upsert,
            payloadJson: jsonEncode({'value': 'duplicate'}),
            baseVersion: const Value(2),
            createdAt: Value(DateTime.utc(2026, 1, 2)),
          ),
        );

    await writer.enqueueOrReplacePendingUpsert(
      tableName: 'app_settings',
      recordRemoteId: recordRemoteId,
      payloadJson: {'value': 'final'},
      baseVersion: 3,
    );

    final matching = (await outboxDao.getPendingOperations())
        .where((op) => op.recordRemoteId == recordRemoteId)
        .toList();

    expect(matching, hasLength(1));
    expect(matching.single.operationId, keepOperationId);
    expect(matching.single.baseVersion, 1);
    expect(jsonDecode(matching.single.payloadJson), {'value': 'final'});
  });

  test('logical sync wire names map to existing local Drift storage', () {
    final requiredWireNames = SyncableTableRegistry.requiredTables
        .map((definition) => definition.wireName)
        .toSet();
    final localMappedWireNames = LocalSyncTableMappings.requiredMappings
        .map((mapping) => mapping.wireName)
        .toSet();

    expect(localMappedWireNames, requiredWireNames);
    expect(
      LocalSyncTableMappings.byWireName('dhikr_items').localTableName,
      'tracker_items',
    );
    expect(
      LocalSyncTableMappings.byWireName('dhikr_items').localSectionValue,
      TrackerSection.dhikr.value,
    );
    expect(
      LocalSyncTableMappings.byWireName('reading_items').localTableName,
      'tracker_items',
    );
    expect(
      LocalSyncTableMappings.byWireName('reading_items').localSectionValue,
      TrackerSection.reading.value,
    );
    expect(
      LocalSyncTableMappings.byWireName('reflection_logs').localTableName,
      'gunah_logs',
    );
    expect(
      LocalSyncTableMappings.trackerItemMatchesWireName(
        wireName: 'dhikr_items',
        section: TrackerSection.dhikr.value,
      ),
      isTrue,
    );
    expect(
      LocalSyncTableMappings.trackerItemMatchesWireName(
        wireName: 'dhikr_items',
        section: TrackerSection.reading.value,
      ),
      isFalse,
    );
    expect(
      LocalSyncTableMappings.logicalWireNameForTrackerSection(
        TrackerSection.reading.value,
      ),
      'reading_items',
    );
  });

  test('representative syncable tables populate local sync defaults', () async {
    final nowDate = DateTime(2026, 5, 31);

    await database
        .into(database.trackerCategories)
        .insert(
          TrackerCategoriesCompanion.insert(
            id: 'category_1',
            section: TrackerSection.dailyAmal.value,
            name: 'Daily',
            iconKey: 'check',
            colorToken: 'amal',
            sortOrder: 1,
          ),
        );
    await database
        .into(database.trackerItems)
        .insert(
          TrackerItemsCompanion.insert(
            id: 'tracker_item_1',
            section: TrackerSection.dailyAmal.value,
            categoryId: 'category_1',
            title: 'Morning dhikr',
            trackerType: TrackerType.counter.value,
            iconKey: 'repeat',
            colorToken: 'dhikr',
            sortOrder: 1,
          ),
        );
    await database
        .into(database.dailyAmalLogs)
        .insert(
          DailyAmalLogsCompanion.insert(
            id: 'daily_log_1',
            trackerItemId: 'tracker_item_1',
            logDate: nowDate,
          ),
        );
    await database
        .into(database.dhikrLogs)
        .insert(
          DhikrLogsCompanion.insert(
            id: 'dhikr_log_1',
            trackerItemId: 'tracker_item_1',
            logDate: nowDate,
          ),
        );
    await database
        .into(database.prayerLogs)
        .insert(
          PrayerLogsCompanion.insert(
            id: 'prayer_log_1',
            prayerDate: nowDate,
            prayerName: PrayerName.fajr.value,
            fardRakat: 2,
          ),
        );
    await database
        .into(database.reminderRules)
        .insert(
          ReminderRulesCompanion.insert(
            id: 'reminder_rule_1',
            targetType: ReminderTargetType.custom.value,
            targetId: 'custom',
            title: 'Stretch',
          ),
        );
    await database
        .into(database.appSettings)
        .insert(AppSettingsCompanion.insert(key: 'theme', value: 'light'));

    _expectSyncDefaults(
      await database.select(database.trackerItems).getSingle(),
    );
    _expectSyncDefaults(
      await database.select(database.dailyAmalLogs).getSingle(),
    );
    _expectSyncDefaults(await database.select(database.dhikrLogs).getSingle());
    _expectSyncDefaults(await database.select(database.prayerLogs).getSingle());
    _expectSyncDefaults(
      await database.select(database.reminderRules).getSingle(),
    );
    _expectSyncDefaults(
      await database.select(database.appSettings).getSingle(),
    );
  });

  test(
    'schema 15 migration backfills sync columns without data loss',
    () async {
      await database.close();
      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute('''
            CREATE TABLE prayer_logs (
              id TEXT NOT NULL PRIMARY KEY,
              remote_id TEXT,
              user_id TEXT,
              prayer_date INTEGER NOT NULL,
              prayer_name TEXT NOT NULL,
              fard_rakat INTEGER NOT NULL,
              fard_status TEXT NOT NULL DEFAULT 'not_marked',
              punctuality_status TEXT NOT NULL DEFAULT 'not_applicable',
              jamaat_status TEXT NOT NULL DEFAULT 'not_applicable',
              sunnah_before_rakat INTEGER NOT NULL DEFAULT 0,
              sunnah_before_status TEXT NOT NULL DEFAULT 'not_applicable',
              sunnah_after_rakat INTEGER NOT NULL DEFAULT 0,
              sunnah_after_status TEXT NOT NULL DEFAULT 'not_applicable',
              witr_rakat INTEGER NOT NULL DEFAULT 0,
              witr_status TEXT NOT NULL DEFAULT 'not_applicable',
              is_jumuah INTEGER NOT NULL DEFAULT 0,
              jumuah_status TEXT NOT NULL DEFAULT 'not_marked',
              note TEXT,
              logged_at INTEGER,
              completed_at INTEGER,
              sync_status TEXT NOT NULL DEFAULT 'local_only',
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL,
              deleted_at INTEGER,
              is_archived INTEGER NOT NULL DEFAULT 0,
              UNIQUE(prayer_date, prayer_name)
            )
          ''');
            sqliteDatabase.execute('''
            CREATE TABLE app_settings (
              key TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
            sqliteDatabase.execute('''
            INSERT INTO prayer_logs (
              id,
              prayer_date,
              prayer_name,
              fard_rakat,
              created_at,
              updated_at
            ) VALUES (
              'legacy_prayer',
              100,
              'fajr',
              2,
              100,
              100
            )
          ''');
            sqliteDatabase.execute('''
            INSERT INTO app_settings (key, value, updated_at)
            VALUES ('theme', 'dark', 100)
          ''');
            sqliteDatabase.execute('PRAGMA user_version = 15');
          },
        ),
      );
      metadataDao = SyncMetadataDao(database);

      final prayer = await database.select(database.prayerLogs).getSingle();
      final setting = await database.select(database.appSettings).getSingle();
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();
      final deviceId = await metadataDao.getValue(SyncMetadataKeys.deviceId);

      expect(version.read<int>('user_version'), database.schemaVersion);
      expect(prayer.id, 'legacy_prayer');
      expect(setting.key, 'theme');
      expect(setting.value, 'dark');
      expect(_isUuid(prayer.remoteId), isTrue);
      expect(_isUuid(setting.remoteId), isTrue);
      expect(prayer.syncStatus, SyncStatus.pending.value);
      expect(setting.syncStatus, SyncStatus.pending.value);
      expect(prayer.version, 1);
      expect(setting.version, 1);
      expect(deviceId, isNotNull);
      expect(_isUuid(deviceId!), isTrue);
      expect(prayer.sourceDeviceId, deviceId);
      expect(setting.sourceDeviceId, deviceId);
    },
  );

  group('Phase 1 Sync Foundation Hardening', () {
    test('1. Sync Status Model constraints and sets validation', () {
      expect(SyncRecordStatuses.allowed, {
        'local_only',
        'pending',
        'synced',
        'failed',
        'conflict',
      });
      expect(
        SyncRecordStatuses.allowed.intersection({
          'pending_create',
          'pending_update',
          'pending_delete',
        }),
        isEmpty,
      );

      expect(SyncOutboxStatuses.allowed, {
        'pending',
        'syncing',
        'synced',
        'failed',
        'conflict',
      });
      expect(
        SyncOutboxStatuses.allowed.intersection({
          'local_only',
          'pending_create',
          'pending_update',
          'pending_delete',
        }),
        isEmpty,
      );

      expect(SyncOperationTypes.allowed, {'upsert', 'delete'});
    });

    test(
      '2. Validated outbox writes inside SyncOutboxDao / SyncOutboxWriter',
      () async {
        final outboxDao = SyncOutboxDao(database);
        final writer = SyncOutboxWriter(outboxDao);

        final testRecordId = _uuid();

        // 1. enqueueUpsert inserts a valid pending outbox row
        await writer.enqueueUpsert(
          tableName: 'tracker_items',
          recordRemoteId: testRecordId,
          payloadJson: {'title': 'Upserted task'},
          baseVersion: 2,
        );

        final ops1 = await outboxDao.getPendingOperations();
        expect(ops1, hasLength(1));
        final op1 = ops1.first;
        expect(_isUuid(op1.operationId), isTrue);
        expect(op1.operationType, 'upsert');
        expect(op1.status, 'pending');
        expect(op1.attemptCount, 0);
        expect(jsonDecode(op1.payloadJson), {'title': 'Upserted task'});
        expect(op1.baseVersion, 2);
        expect(op1.createdAt, isNotNull);
        expect(op1.lastAttemptAt, isNull);
        expect(op1.errorMessage, isNull);

        final op1Id = op1.operationId;

        // 2. enqueueDelete inserts a valid pending outbox row
        final deleteRecordId = _uuid();
        await writer.enqueueDelete(
          tableName: 'prayer_logs',
          recordRemoteId: deleteRecordId,
          baseVersion: 0,
        );

        final ops2 = await outboxDao.getPendingOperations();
        expect(ops2, hasLength(2));
        final op2 = ops2.firstWhere((op) => op.operationType == 'delete');
        expect(_isUuid(op2.operationId), isTrue);
        expect(op2.status, 'pending');
        expect(op2.attemptCount, 0);
        expect(jsonDecode(op2.payloadJson)['deleted'], isTrue);
        expect(op2.baseVersion, 0);

        // 3. invalid tableName throws
        expect(
          () => writer.enqueueUpsert(
            tableName: 'unsafe_table_name',
            recordRemoteId: _uuid(),
            payloadJson: {'a': 1},
            baseVersion: 1,
          ),
          throwsArgumentError,
        );

        // 4. empty or non-UUID remoteId throws
        expect(
          () => writer.enqueueUpsert(
            tableName: 'tracker_items',
            recordRemoteId: '',
            payloadJson: {'a': 1},
            baseVersion: 1,
          ),
          throwsArgumentError,
        );
        expect(
          () => writer.enqueueUpsert(
            tableName: 'tracker_items',
            recordRemoteId: 'not-a-uuid',
            payloadJson: {'a': 1},
            baseVersion: 1,
          ),
          throwsArgumentError,
        );

        // 5. empty payload for upsert throws
        expect(
          () => writer.enqueueUpsert(
            tableName: 'tracker_items',
            recordRemoteId: _uuid(),
            payloadJson: {},
            baseVersion: 1,
          ),
          throwsArgumentError,
        );

        // 6. markSynced updates status correctly
        await writer.markSynced(op1Id);
        final syncedOp = await (database.select(
          database.syncOutbox,
        )..where((tbl) => tbl.operationId.equals(op1Id))).getSingle();
        expect(syncedOp.status, 'synced');
        expect(syncedOp.errorMessage, isNull);
        expect(syncedOp.attemptCount, 0);

        // 7. markFailed stores error metadata
        final op2Id = op2.operationId;
        await writer.markFailed(op2Id, 'Network Timeout');
        final failedOp = await (database.select(
          database.syncOutbox,
        )..where((tbl) => tbl.operationId.equals(op2Id))).getSingle();
        expect(failedOp.status, 'failed');
        expect(failedOp.errorMessage, 'Network Timeout');
        expect(failedOp.attemptCount, 1);
        expect(failedOp.lastAttemptAt, isNotNull);

        // 8. markConflict stores conflict metadata
        await writer.markConflict(op2Id, 'Version conflict on field title');
        final conflictOp = await (database.select(
          database.syncOutbox,
        )..where((tbl) => tbl.operationId.equals(op2Id))).getSingle();
        expect(conflictOp.status, 'conflict');
        expect(conflictOp.errorMessage, 'Version conflict on field title');
        expect(conflictOp.attemptCount, 2); // Incremented again
        expect(conflictOp.lastAttemptAt, isNotNull);

        // 9. writer works correctly inside a Drift transaction
        // Success case
        await database.transaction(() async {
          await writer.enqueueUpsert(
            tableName: 'tracker_items',
            recordRemoteId: _uuid(),
            payloadJson: {'title': 'Tx task'},
            baseVersion: 1,
          );
        });
        final opsAfterTx = await outboxDao.getPendingOperations();
        expect(
          opsAfterTx.any((op) => op.payloadJson.contains('Tx task')),
          isTrue,
        );

        // Rollback case
        try {
          await database.transaction(() async {
            await writer.enqueueUpsert(
              tableName: 'tracker_items',
              recordRemoteId: _uuid(),
              payloadJson: {'title': 'Rolled back task'},
              baseVersion: 1,
            );
            throw Exception('Simulated rollback');
          });
        } catch (_) {}
        final opsAfterRollback = await outboxDao.getPendingOperations();
        expect(
          opsAfterRollback.any(
            (op) => op.payloadJson.contains('Rolled back task'),
          ),
          isFalse,
        );

        // Invalid operation type throws if low-level insert is called directly
        expect(
          () => outboxDao.insertOperation(
            tableName: 'tracker_items',
            recordRemoteId: _uuid(),
            operationType: 'invalid_op',
            payloadJson: '{}',
          ),
          throwsArgumentError,
        );

        // Invalid outbox status throws if low-level insert is called directly
        expect(
          () => outboxDao.insertOperation(
            tableName: 'tracker_items',
            recordRemoteId: _uuid(),
            operationType: 'upsert',
            payloadJson: '{}',
            status: 'invalid_status',
          ),
          throwsArgumentError,
        );
      },
    );

    test('3. SyncFieldFactory behaves correctly', () {
      final stableDeviceId = _uuid();
      final factory = SyncFieldFactory(sourceDeviceId: stableDeviceId);

      // createInsertFields checks
      final insert = factory.createInsertFields(userId: 'user_123');
      expect(_isUuid(insert.remoteId), isTrue);
      expect(insert.userId, 'user_123');
      expect(insert.syncStatus, 'pending');
      expect(insert.version, 1);
      expect(insert.createdAt.isUtc, isTrue);
      expect(insert.updatedAt.isUtc, isTrue);
      expect(insert.deletedAt, isNull);
      expect(insert.lastSyncedAt, isNull);
      expect(insert.sourceDeviceId, stableDeviceId);

      // createUpdateFields checks
      final update = factory.createUpdateFields(
        currentVersion: 5,
        userId: 'user_123',
      );
      expect(update.userId, 'user_123');
      expect(update.syncStatus, 'pending');
      expect(update.version, 6);
      expect(update.updatedAt.isUtc, isTrue);
      expect(update.sourceDeviceId, stableDeviceId);

      // createDeleteFields checks
      final delete = factory.createDeleteFields(
        currentVersion: 2,
        userId: 'user_123',
      );
      expect(delete.syncStatus, 'pending');
      expect(delete.version, 3);
      expect(delete.updatedAt.isUtc, isTrue);
      expect(delete.deletedAt.isUtc, isTrue);
      expect(delete.sourceDeviceId, stableDeviceId);

      // Invalid negative currentVersion throws
      expect(
        () => factory.createUpdateFields(currentVersion: -1),
        throwsArgumentError,
      );
      expect(
        () => factory.createDeleteFields(currentVersion: -5),
        throwsArgumentError,
      );

      // Empty sourceDeviceId throws
      expect(() => SyncFieldFactory(sourceDeviceId: ' '), throwsArgumentError);
    });

    test('4. Strengthened logical sync table mapping', () {
      // Known required wire names resolve successfully
      final wireNames = [
        'prayer_logs',
        'tracker_categories',
        'tracker_items',
        'daily_amal_logs',
        'dhikr_items',
        'dhikr_logs',
        'reading_items',
        'reading_logs',
        'reflection_logs',
        'kaza_trackers',
        'kaza_logs',
        'reminder_categories',
        'reminder_rules',
        'dua_user_states',
        'app_settings',
        'life_categories',
        'plan_blocks',
        'block_day_statuses',
        'goals',
        'goal_milestones',
        'plan_tasks',
        'weekly_reviews',
        'focus_sessions',
      ];

      for (final wire in wireNames) {
        expect(LocalSyncTableMappings.supports(wire), isTrue);
        final resolved = LocalSyncTableMappings.resolve(wire);
        expect(resolved, isNotNull);
        expect(LocalSyncTableMappings.requireResolve(wire), isNotNull);
      }

      // Special mappings check
      // dhikr_items -> tracker_items with section = dhikr
      final dhikr = LocalSyncTableMappings.resolve('dhikr_items')!;
      expect(dhikr.localTableName, 'tracker_items');
      expect(dhikr.discriminatorField, 'section');
      expect(dhikr.discriminatorValue, 'dhikr');

      // reading_items -> tracker_items with section = reading
      final reading = LocalSyncTableMappings.resolve('reading_items')!;
      expect(reading.localTableName, 'tracker_items');
      expect(reading.discriminatorField, 'section');
      expect(reading.discriminatorValue, 'reading');

      // reflection_logs -> gunah_logs
      final reflection = LocalSyncTableMappings.resolve('reflection_logs')!;
      expect(reflection.localTableName, 'gunah_logs');

      // Unknown name behavior
      expect(LocalSyncTableMappings.supports('unknown_table'), isFalse);
      expect(LocalSyncTableMappings.resolve('unknown_table'), isNull);
      expect(
        () => LocalSyncTableMappings.requireResolve('unknown_table'),
        throwsArgumentError,
      );

      // allRequiredMappings check
      final all = LocalSyncTableMappings.allRequiredMappings;
      expect(all.length, wireNames.length);
    });

    test('5. Centralized Sync Table Names validation', () async {
      final expectedNames = {
        'prayer_logs',
        'tracker_categories',
        'tracker_items',
        'daily_amal_logs',
        'dhikr_items',
        'dhikr_logs',
        'reading_items',
        'reading_logs',
        'reflection_logs',
        'kaza_trackers',
        'kaza_logs',
        'reminder_categories',
        'reminder_rules',
        'dua_user_states',
        'app_settings',
        'life_categories',
        'plan_blocks',
        'block_day_statuses',
        'goals',
        'goal_milestones',
        'plan_tasks',
        'weekly_reviews',
        'focus_sessions',
      };

      expect(SyncTableNames.all, expectedNames);
      expect(SyncTableNames.prayerLogs, 'prayer_logs');
      expect(SyncTableNames.trackerCategories, 'tracker_categories');
      expect(SyncTableNames.trackerItems, 'tracker_items');
      expect(SyncTableNames.dailyAmalLogs, 'daily_amal_logs');
      expect(SyncTableNames.dhikrItems, 'dhikr_items');
      expect(SyncTableNames.dhikrLogs, 'dhikr_logs');
      expect(SyncTableNames.readingItems, 'reading_items');
      expect(SyncTableNames.readingLogs, 'reading_logs');
      expect(SyncTableNames.reflectionLogs, 'reflection_logs');
      expect(SyncTableNames.kazaTrackers, 'kaza_trackers');
      expect(SyncTableNames.kazaLogs, 'kaza_logs');
      expect(SyncTableNames.reminderCategories, 'reminder_categories');
      expect(SyncTableNames.reminderRules, 'reminder_rules');
      expect(SyncTableNames.duaUserStates, 'dua_user_states');
      expect(SyncTableNames.appSettings, 'app_settings');

      for (final table in expectedNames) {
        expect(SyncTableNames.isAllowed(table), isTrue);
      }

      expect(SyncTableNames.isAllowed('unknown_table'), isFalse);
      expect(SyncTableNames.isAllowed(''), isFalse);
      expect(SyncTableNames.isAllowed(' '), isFalse);
      expect(SyncTableNames.isAllowed('prayer_time_cache'), isFalse);

      final outboxDao = SyncOutboxDao(database);
      final writer = SyncOutboxWriter(outboxDao);

      expect(
        () => writer.enqueueUpsert(
          tableName: 'unsafe_table',
          recordRemoteId: _uuid(),
          payloadJson: {'test': 1},
          baseVersion: 1,
        ),
        throwsArgumentError,
      );

      expect(
        () => writer.enqueueDelete(
          tableName: 'unsafe_table',
          recordRemoteId: _uuid(),
          baseVersion: 1,
        ),
        throwsArgumentError,
      );

      expect(
        () => outboxDao.insertOperation(
          tableName: 'unsafe_table',
          recordRemoteId: _uuid(),
          operationType: 'upsert',
          payloadJson: '{"test": 1}',
        ),
        throwsArgumentError,
      );
    });
  });
}

void _expectSyncDefaults(dynamic row) {
  expect(_isUuid(row.remoteId as String), isTrue);
  expect(row.userId, isNull);
  expect(row.syncStatus, SyncStatus.pending.value);
  expect(row.createdAt, isNotNull);
  expect(row.updatedAt, isNotNull);
  expect(row.deletedAt, isNull);
  expect(row.version, 1);
  expect(row.lastSyncedAt, isNull);
}

String _uuid() => '123e4567-e89b-42d3-a456-426614174000';

bool _isUuid(String value) {
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}

class _MemoryDeviceIdLocalStore implements SyncDeviceIdLocalStore {
  _MemoryDeviceIdLocalStore([this.value]);

  String? value;

  @override
  Future<String?> readDeviceId() async => value;

  @override
  Future<void> writeDeviceId(String deviceId) async {
    value = deviceId;
  }
}
