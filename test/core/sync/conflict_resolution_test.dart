import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_conflict_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SyncOutboxWriter outboxWriter;
  late SyncConflictResolver resolver;
  bool rescheduleCalled = false;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    outboxWriter = SyncOutboxWriter(outboxDao);
    rescheduleCalled = false;
    resolver = SyncConflictResolver(
      database: database,
      outboxWriter: outboxWriter,
      reminderRescheduler: () async {
        rescheduleCalled = true;
      },
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('SyncConflictResolver - Settings', () {
    test(
      'server-authoritative resolution updates local setting and marks outbox synced',
      () async {
        const remoteId = '11111111-1111-4111-a111-111111111111';
        final now = DateTime.now().toUtc();
        final localUpdated = now.subtract(const Duration(minutes: 5));
        final serverUpdated = now;

        // Insert local row
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(key: 'theme', value: 'dark').copyWith(
                remoteId: const Value(remoteId),
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(localUpdated),
                version: const Value(1),
              ),
            );

        // Insert outbox operation
        await outboxDao.insertOperation(
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'key': 'theme',
            'value': 'dark',
            'updated_at': localUpdated.toIso8601String(),
          }),
          baseVersion: 1,
        );

        final outboxOperations = await database
            .select(database.syncOutbox)
            .get();
        expect(outboxOperations, hasLength(1));
        final op = outboxOperations.first;

        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          serverUpdatedAt: serverUpdated,
          localPayload: {
            'key': 'theme',
            'value': 'dark',
            'updated_at': localUpdated.toIso8601String(),
          },
          serverPayload: {
            'key': 'theme',
            'value': 'light',
            'updated_at': serverUpdated.toIso8601String(),
            'created_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        await resolver.resolveConflict(conflict);

        // Check setting updated locally to server's 'light'
        final localRow = await (database.select(
          database.appSettings,
        )..where((row) => row.remoteId.equals(remoteId))).getSingle();
        expect(localRow.value, 'light');
        expect(localRow.syncStatus, SyncRecordStatuses.synced);
        expect(localRow.version, 2);
        expect(
          localRow.updatedAt.toUtc(),
          _sqliteStoredTimestamp(serverUpdated),
        );

        // Check outbox operation marked synced
        final updatedOp = await (database.select(
          database.syncOutbox,
        )..where((row) => row.operationId.equals(op.operationId))).getSingle();
        expect(updatedOp.status, SyncOutboxStatuses.synced);
      },
    );

    test(
      'future-skewed local clock cannot beat authoritative server version',
      () async {
        const remoteId = '22222222-2222-4222-a222-222222222222';
        final now = DateTime.now().toUtc();
        final localUpdated = now.add(const Duration(hours: 12));
        final serverUpdated = now.subtract(const Duration(minutes: 5));
        final authoritativeServerUpdated = now;

        // Insert local row
        await database
            .into(database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: 'font_size',
                value: 'large',
              ).copyWith(
                remoteId: const Value(remoteId),
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(localUpdated),
                version: const Value(1),
              ),
            );

        // Insert outbox operation
        await outboxDao.insertOperation(
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'key': 'font_size',
            'value': 'large',
            'updated_at': localUpdated.toIso8601String(),
          }),
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'app_settings',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          serverUpdatedAt: authoritativeServerUpdated,
          localPayload: {
            'key': 'font_size',
            'value': 'large',
            'updated_at': localUpdated.toIso8601String(),
          },
          serverPayload: {
            'key': 'font_size',
            'value': 'medium',
            'updated_at': serverUpdated.toIso8601String(),
            'created_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        await resolver.resolveConflict(conflict);

        // Server state wins even though the device clock is 12 hours ahead.
        final localRow = await (database.select(
          database.appSettings,
        )..where((row) => row.remoteId.equals(remoteId))).getSingle();
        expect(localRow.value, 'medium');
        expect(localRow.syncStatus, SyncRecordStatuses.synced);
        expect(localRow.version, 2);
        expect(
          localRow.updatedAt.toUtc(),
          _sqliteStoredTimestamp(authoritativeServerUpdated),
        );

        final updatedOp = await (database.select(
          database.syncOutbox,
        )..where((row) => row.operationId.equals(op.operationId))).getSingle();
        expect(updatedOp.status, SyncOutboxStatuses.synced);
      },
    );
  });

  group('SyncConflictResolver - Reminders & Rescheduling', () {
    test('Reminder rule updates trigger reminder rescheduling hook', () async {
      const remoteId = '33333333-3333-4333-a333-333333333333';
      final now = DateTime.now().toUtc();

      await database
          .into(database.reminderRules)
          .insert(
            ReminderRulesCompanion.insert(
              id: remoteId,
              title: 'Prayer Fajr',
              targetType: 'prayer',
              targetId: 'fajr',
            ).copyWith(
              remoteId: const Value(remoteId),
              syncStatus: const Value(SyncRecordStatuses.conflict),
              updatedAt: Value(now),
              version: const Value(1),
            ),
          );

      await outboxDao.insertOperation(
        tableName: 'reminder_rules',
        recordRemoteId: remoteId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: jsonEncode({
          'id': remoteId,
          'title': 'Prayer Fajr',
          'target_type': 'prayer',
          'target_id': 'fajr',
          'updated_at': now.toIso8601String(),
        }),
        baseVersion: 1,
      );

      final op = (await database.select(database.syncOutbox).get()).first;

      final conflict = SyncPushConflict(
        operationId: op.operationId,
        tableName: 'reminder_rules',
        recordRemoteId: remoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        serverVersion: 3,
        localPayload: {
          'id': remoteId,
          'title': 'Prayer Fajr',
          'target_type': 'prayer',
          'target_id': 'fajr',
          'updated_at': now.toIso8601String(),
        },
        serverPayload: {
          'id': remoteId,
          'title': 'Prayer Fajr Updated',
          'target_type': 'prayer',
          'target_id': 'fajr',
          'updated_at': now.add(const Duration(minutes: 5)).toIso8601String(),
          'created_at': now.toIso8601String(),
          'version': 3,
        },
        resolutionHint: 'version_mismatch',
      );

      await resolver.resolveConflict(conflict);

      // Verify rule updated locally
      final rule = await (database.select(
        database.reminderRules,
      )..where((row) => row.remoteId.equals(remoteId))).getSingle();
      expect(rule.title, 'Prayer Fajr Updated');

      // Verify that reminder rescheduler callback was executed!
      expect(rescheduleCalled, isTrue);
    });
  });

  group('SyncConflictResolver - Dhikr Logs', () {
    test(
      'Dhikr conflict resolution keeps the maximum count of completed count',
      () async {
        const remoteId = '44444444-4444-4444-a444-444444444444';
        final now = DateTime.now().toUtc();
        final serverUpdatedAt = now.add(const Duration(seconds: 1));

        await database
            .into(database.dhikrLogs)
            .insert(
              DhikrLogsCompanion.insert(
                id: 'dhikr-log-local-id',
                trackerItemId: 'item-1',
                logDate: now,
              ).copyWith(
                remoteId: const Value(remoteId),
                completedCount: const Value(15),
                sessionCount: const Value(2),
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(now),
                version: const Value(1),
              ),
            );

        await outboxDao.insertOperation(
          tableName: 'dhikr_logs',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'remote_id': remoteId,
            'completed_count': 15,
            'session_count': 2,
            'tracker_item_id': 'item-1',
            'log_date': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          }),
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'dhikr_logs',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          serverUpdatedAt: serverUpdatedAt,
          localPayload: {
            'remote_id': remoteId,
            'completed_count': 15,
            'session_count': 2,
            'tracker_item_id': 'item-1',
            'log_date': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          },
          serverPayload: {
            'id': remoteId,
            'remote_id': remoteId,
            'server_version': 2,
            'source_device_id': 'server-device',
            'serverUpdatedAt': serverUpdatedAt.toIso8601String(),
            'completed_count': 33,
            'session_count': 1,
            'tracker_item_id': 'item-1',
            'log_date': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
            'created_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        await resolver.resolveConflict(conflict);

        // Verify locally merged counts are: max completed count (33) and max session count (2)
        final log = await (database.select(
          database.dhikrLogs,
        )..where((row) => row.remoteId.equals(remoteId))).getSingle();
        expect(log.completedCount, 33);
        expect(log.sessionCount, 2);
        expect(log.updatedAt.toUtc(), _sqliteStoredTimestamp(serverUpdatedAt));

        final retry = await (database.select(
          database.syncOutbox,
        )..where((row) => row.operationId.equals(op.operationId))).getSingle();
        expect(retry.status, SyncOutboxStatuses.pending);
        expect(retry.baseVersion, 2);
        final retryPayload =
            jsonDecode(retry.payloadJson) as Map<String, dynamic>;
        expect(retryPayload['completed_count'], 33);
        expect(retryPayload['session_count'], 2);
        for (final metadataKey in const {
          'id',
          'server_version',
          'serverVersion',
          'serverUpdatedAt',
          'source_device_id',
          'sync_status',
          'last_synced_at',
          'user_id',
        }) {
          expect(retryPayload.containsKey(metadataKey), isFalse);
        }
      },
    );
  });

  group('SyncConflictResolver - Prayers Log Merging', () {
    test('prayer same-field conflict uses authoritative server state', () async {
      const remoteId = '55555555-5555-4555-a555-555555555555';
      final now = DateTime.now().toUtc();
      final serverUpdatedAt = now.add(const Duration(seconds: 1));

      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'prayer-local-id',
              prayerDate: now,
              prayerName: 'fajr',
              fardRakat: 2,
            ).copyWith(
              remoteId: const Value(remoteId),
              fardStatus: const Value('completed'),
              sunnahBeforeStatus: const Value('not_marked'),
              syncStatus: const Value(SyncRecordStatuses.conflict),
              updatedAt: Value(now),
              version: const Value(1),
            ),
          );

      await outboxDao.insertOperation(
        tableName: 'prayer_logs',
        recordRemoteId: remoteId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: jsonEncode({
          'remote_id': remoteId,
          'fard_status': 'completed',
          'sunnah_before_status': 'not_marked',
          'changedFields': ['fard_status'],
          'updated_at': now.toIso8601String(),
        }),
        baseVersion: 1,
      );

      final op = (await database.select(database.syncOutbox).get()).first;

      final conflict = SyncPushConflict(
        operationId: op.operationId,
        tableName: 'prayer_logs',
        recordRemoteId: remoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        serverVersion: 2,
        serverUpdatedAt: serverUpdatedAt,
        localPayload: {
          'remote_id': remoteId,
          'fard_status': 'completed',
          'sunnah_before_status': 'not_marked',
          'changedFields': ['fard_status'],
          'updated_at': now.toIso8601String(),
        },
        serverPayload: {
          'remote_id': remoteId,
          'fard_status': 'missed',
          'sunnah_before_status': 'completed',
          'prayer_key': 'fajr',
          'fard_rakat': 2,
          'local_date': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
          'created_at': now.toIso8601String(),
          'version': 2,
        },
        resolutionHint: 'version_mismatch',
      );

      await resolver.resolveConflict(conflict);

      // Same-field values use authoritative server state; no device-clock LWW.
      final log = await (database.select(
        database.prayerLogs,
      )..where((row) => row.remoteId.equals(remoteId))).getSingle();
      expect(log.fardStatus, 'missed');
      expect(log.sunnahBeforeStatus, 'completed');
      expect(log.updatedAt.toUtc(), _sqliteStoredTimestamp(serverUpdatedAt));

      final retry = await (database.select(
        database.syncOutbox,
      )..where((row) => row.operationId.equals(op.operationId))).getSingle();
      expect(retry.status, SyncOutboxStatuses.pending);
      expect(retry.baseVersion, 2);
    });
  });

  group('SyncConflictResolver - Tracker Categories & Items', () {
    test(
      'Server conflict resolution for tracker category maps remote_id to existing local id, preventing duplicates',
      () async {
        const remoteId = '11111111-1111-4111-a111-111111111111';
        const localId = '11111111-1111-4111-a111-111111111112';
        final now = DateTime.now().toUtc();

        // 1. Insert local row with localId but remoteId
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: localId,
                remoteId: const Value(remoteId),
                name: 'My Category',
                section: 'daily_amal',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 0,
              ).copyWith(
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(now),
              ),
            );

        // 2. Insert outbox operation
        await outboxDao.insertOperation(
          tableName: 'tracker_categories',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: '{}',
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        // 3. Create conflict payload
        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'tracker_categories',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          localPayload: {'remote_id': remoteId, 'name': 'My Category'},
          serverPayload: {
            'remote_id': remoteId,
            'name': 'My Category Updated',
            'section': 'daily_amal',
            'created_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        // 4. Resolve conflict
        await resolver.resolveConflict(conflict);

        // 5. Verify
        final rows = await database.select(database.trackerCategories).get();
        expect(rows, hasLength(1), reason: 'Should not create duplicate row');
        expect(rows.first.id, localId, reason: 'Must reuse local id');
        expect(rows.first.name, 'My Category Updated');
      },
    );

    test(
      'Server conflict resolution for tracker item maps remote_id to existing local id, preventing duplicates',
      () async {
        const remoteId = '22222222-2222-4222-a222-222222222222';
        const localId = '22222222-2222-4222-a222-222222222223';
        final now = DateTime.now().toUtc();

        // 1. Insert local row with localId but remoteId
        await database
            .into(database.trackerItems)
            .insert(
              TrackerItemsCompanion.insert(
                id: localId,
                remoteId: const Value(remoteId),
                categoryId: 'cat-1',
                section: 'daily_amal',
                title: 'My Item',
                trackerType: 'boolean',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 0,
              ).copyWith(
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(now),
              ),
            );

        // 2. Insert outbox operation
        await outboxDao.insertOperation(
          tableName: 'tracker_items',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: '{}',
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        // 3. Create conflict payload
        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'tracker_items',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          localPayload: {'remote_id': remoteId, 'title': 'My Item'},
          serverPayload: {
            'remote_id': remoteId,
            'title': 'My Item Updated',
            'category_id': 'cat-1',
            'section': 'daily_amal',
            'tracker_type': 'boolean',
            'icon_key': 'icon',
            'color_token': 'color',
            'created_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        // 4. Resolve conflict
        await resolver.resolveConflict(conflict);

        // 5. Verify
        final rows = await database.select(database.trackerItems).get();
        expect(rows, hasLength(1), reason: 'Should not create duplicate row');
        expect(rows.first.id, localId, reason: 'Must reuse local id');
        expect(rows.first.title, 'My Item Updated');
      },
    );

    test(
      'Server conflict resolution for tracker item maps category_remote_id to local category id',
      () async {
        const itemRemoteId = '33333333-3333-4333-a333-333333333333';
        const catRemoteId = '44444444-4444-4444-a444-444444444444';
        const catLocalId = '44444444-4444-4444-a444-444444444445';
        final now = DateTime.now().toUtc();

        // 1. Insert local category
        await database
            .into(database.trackerCategories)
            .insert(
              TrackerCategoriesCompanion.insert(
                id: catLocalId,
                remoteId: const Value(catRemoteId),
                name: 'My Category',
                section: 'daily_amal',
                iconKey: 'icon',
                colorToken: 'color',
                sortOrder: 0,
              ).copyWith(
                syncStatus: const Value(SyncRecordStatuses.synced),
                updatedAt: Value(now),
              ),
            );

        // 2. Insert outbox operation
        await outboxDao.insertOperation(
          tableName: 'tracker_items',
          recordRemoteId: itemRemoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: '{}',
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        // 3. Create conflict payload
        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'tracker_items',
          recordRemoteId: itemRemoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          localPayload: {'remote_id': itemRemoteId, 'title': 'Item'},
          serverPayload: {
            'remote_id': itemRemoteId,
            'title': 'Item Updated',
            'category_id': catRemoteId, // server uses remote id
            'section': 'daily_amal',
            'tracker_type': 'boolean',
            'icon_key': 'icon',
            'color_token': 'color',
            'created_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
            'version': 2,
          },
          resolutionHint: 'version_mismatch',
        );

        // 4. Resolve conflict
        await resolver.resolveConflict(conflict);

        // 5. Verify FK mapped
        final item = await (database.select(
          database.trackerItems,
        )..where((row) => row.remoteId.equals(itemRemoteId))).getSingle();
        expect(
          item.categoryId,
          catLocalId,
          reason: 'Must map category_id to local category id',
        );
      },
    );
  });

  group('SyncConflictResolver - Daily Amal Logs', () {
    test('keeps larger local progress and rebases the retry payload', () async {
      final fixture = await _seedDailyAmalConflict(
        database: database,
        outboxDao: outboxDao,
        localProgress: 5,
        serverProgress: 4,
      );

      final status = await resolver.resolveConflict(fixture.conflict);

      final log = await _dailyAmalLog(database, fixture.remoteId);
      expect(status, SyncConflictResolutionStatus.autoResolved);
      expect(log.completedValue, 5);
      expect(log.isCompleted, isFalse);
      expect(log.note, 'server note');
      expect(log.syncStatus, SyncRecordStatuses.pending);
      expect(log.version, 2);
      expect(
        log.updatedAt.toUtc(),
        _sqliteStoredTimestamp(fixture.serverUpdatedAt),
      );

      final retry = await _outboxOperation(database, fixture.operationId);
      final retryPayload =
          jsonDecode(retry.payloadJson) as Map<String, dynamic>;
      expect(retry.status, SyncOutboxStatuses.pending);
      expect(retry.baseVersion, 2);
      expect(retryPayload['completed_value'], 5);
      expect(retryPayload['is_completed'], isFalse);
      expect(retryPayload['note'], 'server note');
      expect(retryPayload, isNot(contains('server_version')));
      expect(retryPayload, isNot(contains('source_device_id')));
    });

    test(
      'keeps completion and its timestamp when local completed progress wins',
      () async {
        final localCompletedAt = DateTime.utc(2026, 6, 2, 10, 30);
        final fixture = await _seedDailyAmalConflict(
          database: database,
          outboxDao: outboxDao,
          localProgress: 5,
          serverProgress: 4,
          localCompleted: true,
          localCompletedAt: localCompletedAt,
        );

        await resolver.resolveConflict(fixture.conflict);

        final log = await _dailyAmalLog(database, fixture.remoteId);
        expect(log.completedValue, 5);
        expect(log.isCompleted, isTrue);
        expect(
          log.completedAt?.toUtc(),
          _sqliteStoredTimestamp(localCompletedAt),
        );

        final retry = await _outboxOperation(database, fixture.operationId);
        final retryPayload =
            jsonDecode(retry.payloadJson) as Map<String, dynamic>;
        expect(retryPayload['completed_value'], 5);
        expect(retryPayload['is_completed'], isTrue);
        expect(
          DateTime.parse(retryPayload['completed_at'] as String).toUtc(),
          localCompletedAt,
        );
      },
    );

    test('a lower local reset cannot erase larger server progress', () async {
      final serverCompletedAt = DateTime.utc(2026, 6, 2, 11, 15);
      final fixture = await _seedDailyAmalConflict(
        database: database,
        outboxDao: outboxDao,
        localProgress: 0,
        serverProgress: 7,
        serverCompleted: true,
        serverCompletedAt: serverCompletedAt,
      );

      await resolver.resolveConflict(fixture.conflict);

      final log = await _dailyAmalLog(database, fixture.remoteId);
      expect(log.completedValue, 7);
      expect(log.isCompleted, isTrue);
      expect(log.note, 'server note');
      expect(
        log.completedAt?.toUtc(),
        _sqliteStoredTimestamp(serverCompletedAt),
      );

      final retry = await _outboxOperation(database, fixture.operationId);
      final retryPayload =
          jsonDecode(retry.payloadJson) as Map<String, dynamic>;
      expect(retry.status, SyncOutboxStatuses.pending);
      expect(retryPayload['completed_value'], 7);
      expect(retryPayload['is_completed'], isTrue);
      expect(retryPayload['note'], 'server note');
    });

    test('resolving the same conflict twice is idempotent', () async {
      final fixture = await _seedDailyAmalConflict(
        database: database,
        outboxDao: outboxDao,
        localProgress: 8,
        serverProgress: 3,
        localCompleted: true,
        localCompletedAt: DateTime.utc(2026, 6, 2, 10, 45),
      );

      await resolver.resolveConflict(fixture.conflict);
      final firstRetry = await _outboxOperation(database, fixture.operationId);
      final firstPayload = jsonDecode(firstRetry.payloadJson);

      await resolver.resolveConflict(fixture.conflict);

      final log = await _dailyAmalLog(database, fixture.remoteId);
      final secondRetry = await _outboxOperation(database, fixture.operationId);
      expect(log.completedValue, 8);
      expect(log.isCompleted, isTrue);
      expect(jsonDecode(secondRetry.payloadJson), firstPayload);
      expect(await database.select(database.syncOutbox).get(), hasLength(1));
    });
  });

  group('SyncConflictResolver - Reading Logs', () {
    test('max progress wins', () async {
      const remoteId = '22222222-2222-4222-a222-222222222222';
      final now = DateTime.now().toUtc();

      await database
          .into(database.readingLogs)
          .insert(
            ReadingLogsCompanion.insert(
              id: 'local-id',
              trackerItemId: 'item-1',
              logDate: now,
            ).copyWith(
              remoteId: const Value(remoteId),
              completedValue: const Value(10), // Local is 10
              syncStatus: const Value(SyncRecordStatuses.conflict),
              updatedAt: Value(now),
            ),
          );

      await outboxDao.insertOperation(
        tableName: 'reading_logs',
        recordRemoteId: remoteId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: '{}',
        baseVersion: 1,
      );

      final op = (await database.select(database.syncOutbox).get()).first;

      final conflict = SyncPushConflict(
        operationId: op.operationId,
        tableName: 'reading_logs',
        recordRemoteId: remoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        serverVersion: 2,
        localPayload: {'completed_value': 10},
        serverPayload: {
          'completed_value': 15,
          'tracker_item_id': 'item-1',
          'log_date': now.toIso8601String(),
          'version': 2,
          'updated_at': now.toIso8601String(),
          'created_at': now.toIso8601String(),
        }, // Server is 15
        resolutionHint: 'version_mismatch',
      );

      await resolver.resolveConflict(conflict);

      final log = await (database.select(
        database.readingLogs,
      )..where((row) => row.remoteId.equals(remoteId))).getSingle();
      expect(log.completedValue, 15);
    });
  });

  group('SyncConflictResolver - Dua User States', () {
    test('favorite true is not lost', () async {
      const remoteId = '33333333-3333-4333-a333-333333333333';
      final now = DateTime.now().toUtc();

      await database
          .into(database.duaUserStates)
          .insert(
            DuaUserStatesCompanion.insert(
              id: 'local-id',
              duaId: 'dua-1',
            ).copyWith(
              remoteId: const Value(remoteId),
              isFavorite: const Value(true), // Local Fav
              syncStatus: const Value(SyncRecordStatuses.conflict),
              updatedAt: Value(now),
            ),
          );

      await outboxDao.insertOperation(
        tableName: 'dua_user_states',
        recordRemoteId: remoteId,
        operationType: SyncOperationTypes.upsert,
        payloadJson: '{}',
        baseVersion: 1,
      );

      final op = (await database.select(database.syncOutbox).get()).first;

      final conflict = SyncPushConflict(
        operationId: op.operationId,
        tableName: 'dua_user_states',
        recordRemoteId: remoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        serverVersion: 2,
        localPayload: {'is_favorite': true},
        serverPayload: {
          'is_favorite': false,
          'dua_id': 'dua-1',
          'version': 2,
          'updated_at': now.toIso8601String(),
          'created_at': now.toIso8601String(),
        },
        resolutionHint: 'version_mismatch',
      );

      await resolver.resolveConflict(conflict);

      final log = await (database.select(
        database.duaUserStates,
      )..where((row) => row.remoteId.equals(remoteId))).getSingle();
      expect(log.isFavorite, isTrue, reason: 'Local fav true should be kept');
    });
  });

  group('SyncConflictResolver - Tracker stale update vs delete', () {
    test('Server delete wins over local update', () async {
      const remoteId = '44444444-4444-4444-a444-444444444444';
      final now = DateTime.now().toUtc();

      await database
          .into(database.trackerItems)
          .insert(
            TrackerItemsCompanion.insert(
              id: 'local-id',
              categoryId: 'cat-1',
              section: 'daily_amal',
              title: 'My Item',
              trackerType: 'boolean',
              iconKey: 'icon',
              colorToken: 'color',
              sortOrder: 0,
            ).copyWith(
              remoteId: const Value(remoteId),
              syncStatus: const Value(SyncRecordStatuses.conflict),
              updatedAt: Value(now), // local update
            ),
          );

      await outboxDao.insertOperation(
        tableName: 'tracker_items',
        recordRemoteId: remoteId,
        operationType: SyncOperationTypes.upsert, // local was just updated
        payloadJson: '{}',
        baseVersion: 1,
      );

      final op = (await database.select(database.syncOutbox).get()).first;

      final conflict = SyncPushConflict(
        operationId: op.operationId,
        tableName: 'tracker_items',
        recordRemoteId: remoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        serverVersion: 2,
        localPayload: {
          'title': 'Updated Title',
          'updated_at': now.toIso8601String(),
        },
        serverPayload: {
          'sync_status': 'synced',
          'deleted_at': now.toIso8601String(),
          'deleted': true,
          'category_id': 'cat-1',
          'section': 'daily_amal',
          'title': 'My Item',
          'tracker_type': 'boolean',
          'icon_key': 'icon',
          'color_token': 'color',
          'version': 2,
          'updated_at': now.toIso8601String(),
          'created_at': now.toIso8601String(),
        }, // server deleted
        resolutionHint: 'version_mismatch',
      );

      final status = await resolver.resolveConflict(conflict);
      expect(status, SyncConflictResolutionStatus.autoResolved);

      final log = await (database.select(
        database.trackerItems,
      )..where((row) => row.remoteId.equals(remoteId))).getSingle();
      expect(log.deletedAt, isNotNull);
      expect(log.syncStatus, SyncRecordStatuses.synced);
    });
  });

  group('SyncConflictResolver - Prayer Logs', () {
    test(
      'same-field conflict ignores a future-skewed local updatedAt',
      () async {
        const remoteId = '55555555-5555-4555-a555-555555555555';
        final now = DateTime.now().toUtc();
        final localUpdated = now.add(const Duration(hours: 18));
        final serverUpdated = now.subtract(const Duration(minutes: 5));
        final authoritativeServerUpdated = now;

        await database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: 'local-id',
                prayerDate: now,
                prayerName: 'fajr',
                fardRakat: 2,
              ).copyWith(
                remoteId: const Value(remoteId),
                fardStatus: const Value('completed'), // Local wins
                syncStatus: const Value(SyncRecordStatuses.conflict),
                updatedAt: Value(localUpdated),
              ),
            );

        await outboxDao.insertOperation(
          tableName: 'prayer_logs',
          recordRemoteId: remoteId,
          operationType: SyncOperationTypes.upsert,
          payloadJson: jsonEncode({
            'fard_status': 'completed',
            'changedFields': ['fard_status'],
          }),
          baseVersion: 1,
        );

        final op = (await database.select(database.syncOutbox).get()).first;

        final conflict = SyncPushConflict(
          operationId: op.operationId,
          tableName: 'prayer_logs',
          recordRemoteId: remoteId,
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          serverVersion: 2,
          serverUpdatedAt: authoritativeServerUpdated,
          localPayload: {
            'fard_status': 'completed',
            'changedFields': ['fard_status'],
            'updated_at': localUpdated.toIso8601String(),
          },
          serverPayload: {
            'fard_status': 'missed',
            'version': 2,
            'updated_at': serverUpdated.toIso8601String(),
          }, // same field, older timestamp
          resolutionHint: 'version_mismatch',
        );

        final status = await resolver.resolveConflict(conflict);
        expect(status, SyncConflictResolutionStatus.autoResolved);

        final log = await (database.select(
          database.prayerLogs,
        )..where((row) => row.remoteId.equals(remoteId))).getSingle();
        expect(log.fardStatus, 'missed');
        expect(
          log.updatedAt.toUtc(),
          _sqliteStoredTimestamp(authoritativeServerUpdated),
        );
        expect(log.syncStatus, SyncRecordStatuses.pending);

        final retry = await (database.select(
          database.syncOutbox,
        )..where((row) => row.operationId.equals(op.operationId))).getSingle();
        expect(retry.baseVersion, 2);
      },
    );
  });
}

DateTime _sqliteStoredTimestamp(DateTime value) {
  final utc = value.toUtc();
  return DateTime.fromMillisecondsSinceEpoch(
    (utc.millisecondsSinceEpoch ~/ 1000) * 1000,
    isUtc: true,
  );
}

Future<_DailyAmalConflictFixture> _seedDailyAmalConflict({
  required AppDatabase database,
  required SyncOutboxDao outboxDao,
  required double localProgress,
  required double serverProgress,
  bool localCompleted = false,
  bool serverCompleted = false,
  DateTime? localCompletedAt,
  DateTime? serverCompletedAt,
}) async {
  const remoteId = '11111111-1111-4111-a111-111111111111';
  final createdAt = DateTime.utc(2026, 6, 2, 8);
  final localUpdatedAt = DateTime.utc(2026, 6, 2, 10);
  final serverUpdatedAt = DateTime.utc(2026, 6, 2, 12);
  final logDate = DateTime(2026, 6, 2);

  await database
      .into(database.dailyAmalLogs)
      .insert(
        DailyAmalLogsCompanion.insert(
          id: 'local-id',
          trackerItemId: 'item-1',
          logDate: logDate,
        ).copyWith(
          remoteId: const Value(remoteId),
          completedValue: Value(localProgress),
          isCompleted: Value(localCompleted),
          completedAt: Value(localCompletedAt),
          loggedAt: Value(localUpdatedAt),
          note: const Value('local note'),
          syncStatus: const Value(SyncRecordStatuses.conflict),
          createdAt: Value(createdAt),
          updatedAt: Value(localUpdatedAt),
          version: const Value(1),
        ),
      );

  await outboxDao.insertOperation(
    tableName: SyncTableNames.dailyAmalLogs,
    recordRemoteId: remoteId,
    operationType: SyncOperationTypes.upsert,
    payloadJson: jsonEncode({
      'remote_id': remoteId,
      'tracker_item_id': 'item-1',
      'local_date': '2026-06-02',
      'completed_value': localProgress,
      'is_completed': localCompleted,
      'completed_at': localCompletedAt?.toIso8601String(),
      'logged_at': localUpdatedAt.toIso8601String(),
      'note': 'local note',
      'created_at': createdAt.toIso8601String(),
      'updated_at': localUpdatedAt.toIso8601String(),
    }),
    baseVersion: 1,
  );
  final operation = (await database.select(database.syncOutbox).get()).single;

  return _DailyAmalConflictFixture(
    remoteId: remoteId,
    operationId: operation.operationId,
    serverUpdatedAt: serverUpdatedAt,
    conflict: SyncPushConflict(
      operationId: operation.operationId,
      tableName: SyncTableNames.dailyAmalLogs,
      recordRemoteId: remoteId,
      operationType: SyncOperationType.upsert,
      baseVersion: 1,
      serverVersion: 2,
      serverUpdatedAt: serverUpdatedAt,
      localPayload: {
        'remote_id': remoteId,
        'tracker_item_id': 'item-1',
        'local_date': '2026-06-02',
        'completed_value': localProgress,
        'is_completed': localCompleted,
        'completed_at': localCompletedAt?.toIso8601String(),
        'logged_at': localUpdatedAt.toIso8601String(),
        'note': 'local note',
        'created_at': createdAt.toIso8601String(),
        'updated_at': localUpdatedAt.toIso8601String(),
      },
      serverPayload: {
        'remote_id': remoteId,
        'tracker_item_id': 'item-1',
        'local_date': '2026-06-02',
        'completed_value': serverProgress,
        'is_completed': serverCompleted,
        'completed_at': serverCompletedAt?.toIso8601String(),
        'logged_at': serverUpdatedAt.toIso8601String(),
        'note': 'server note',
        'created_at': createdAt.toIso8601String(),
        'updated_at': serverUpdatedAt.toIso8601String(),
        'version': 2,
        'server_version': 2,
        'source_device_id': 'server-device',
      },
      resolutionHint: 'version_mismatch',
    ),
  );
}

Future<DailyAmalLog> _dailyAmalLog(AppDatabase database, String remoteId) {
  return (database.select(
    database.dailyAmalLogs,
  )..where((row) => row.remoteId.equals(remoteId))).getSingle();
}

Future<SyncOutboxData> _outboxOperation(
  AppDatabase database,
  String operationId,
) {
  return (database.select(
    database.syncOutbox,
  )..where((row) => row.operationId.equals(operationId))).getSingle();
}

final class _DailyAmalConflictFixture {
  const _DailyAmalConflictFixture({
    required this.remoteId,
    required this.operationId,
    required this.serverUpdatedAt,
    required this.conflict,
  });

  final String remoteId;
  final String operationId;
  final DateTime serverUpdatedAt;
  final SyncPushConflict conflict;
}
