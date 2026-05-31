import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';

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
      final service = SyncDeviceIdService(metadataDao);

      final first = await service.getOrCreateDeviceId();
      final second = await service.getOrCreateDeviceId();

      expect(first, second);
      expect(_isUuid(first), isTrue);
      expect(await metadataDao.getValue(SyncMetadataKeys.deviceId), first);
    },
  );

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
    expect(operation.status, SyncStatus.pending.value);
    expect(operation.attemptCount, 0);
    expect(operation.createdAt, isNotNull);
    expect(jsonDecode(operation.payloadJson), {'title': 'Read Quran'});
    expect(await outboxDao.countPendingOperations(), 1);
    expect(await outboxDao.countFailedOperations(), 0);
    expect(await outboxDao.countConflictOperations(), 0);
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

      expect(version.read<int>('user_version'), 16);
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
      expect(prayer.sourceDeviceId, deviceId);
      expect(setting.sourceDeviceId, deviceId);
    },
  );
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
