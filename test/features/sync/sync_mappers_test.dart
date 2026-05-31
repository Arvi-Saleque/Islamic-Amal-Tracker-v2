import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/sync/prayer_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/daily_amal_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/sync/dhikr_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/sync/reminder_sync_mapper.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/sync/settings_sync_mapper.dart';

void main() {
  group('Sync Mappers Unit Tests', () {
    test('1. PrayerSyncMapper maps correctly', () {
      final now = DateTime.now().toUtc();
      final log = PrayerLog(
        id: '1',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        prayerDate: now,
        prayerName: 'fajr',
        fardRakat: 2,
        fardStatus: 'prayed',
        punctualityStatus: 'on_time',
        jamaatStatus: 'alone',
        sunnahBeforeRakat: 2,
        sunnahBeforeStatus: 'prayed',
        sunnahAfterRakat: 0,
        sunnahAfterStatus: 'not_applicable',
        witrRakat: 0,
        witrStatus: 'not_applicable',
        isJumuah: false,
        jumuahStatus: 'not_marked',
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        version: 5,
        sourceDeviceId: 'device_xyz',
        isArchived: false,
      );

      const mapper = PrayerSyncMapper();
      final payload = mapper.toPayload(log);

      expect(payload['remote_id'], '123e4567-e89b-42d3-a456-426614174000');
      expect(payload['user_id'], 'user_1');
      expect(payload['version'], 5);
      expect(payload['source_device_id'], 'device_xyz');
      expect(payload['created_at'], now.toIso8601String());
      expect(payload['updated_at'], now.toIso8601String());
      expect(payload['deleted_at'], isNull);
      expect(payload['local_date'], now.toIso8601String());
      expect(payload['prayer_key'], 'fajr');
      expect(payload['fard_rakat'], 2);
    });

    test('2. DailyAmalSyncMapper maps correctly', () {
      final now = DateTime.now().toUtc();
      final log = DailyAmalLog(
        id: '1',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        trackerItemId: 'item_1',
        logDate: now,
        isCompleted: true,
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        version: 1,
        sourceDeviceId: 'device_xyz',
      );

      const mapper = DailyAmalSyncMapper();
      final payload = mapper.toPayload(
        log,
        trackerItemRemoteId: '123e4567-e89b-42d3-a456-426614174001',
      );

      expect(payload['remote_id'], '123e4567-e89b-42d3-a456-426614174000');
      expect(payload['user_id'], 'user_1');
      expect(payload['version'], 1);
      expect(payload['source_device_id'], 'device_xyz');
      expect(payload['created_at'], now.toIso8601String());
      expect(payload['updated_at'], now.toIso8601String());
      expect(payload['deleted_at'], isNull);
      expect(
        payload['tracker_item_id'],
        '123e4567-e89b-42d3-a456-426614174001',
      );
      expect(payload['tracker_item_local_id'], 'item_1');
      expect(
        payload['tracker_item_remote_id'],
        '123e4567-e89b-42d3-a456-426614174001',
      );
      expect(payload['local_date'], now.toIso8601String());
    });

    test('3. DhikrSyncMapper maps correctly', () {
      final now = DateTime.now().toUtc();
      final log = DhikrLog(
        id: '1',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        trackerItemId: 'item_1',
        logDate: now,
        completedCount: 33,
        sessionCount: 1,
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        version: 2,
        sourceDeviceId: 'device_xyz',
      );

      const mapper = DhikrSyncMapper();
      final payload = mapper.toPayload(log);

      expect(payload['remote_id'], '123e4567-e89b-42d3-a456-426614174000');
      expect(payload['user_id'], 'user_1');
      expect(payload['version'], 2);
      expect(payload['source_device_id'], 'device_xyz');
      expect(payload['created_at'], now.toIso8601String());
      expect(payload['updated_at'], now.toIso8601String());
      expect(payload['deleted_at'], isNull);
      expect(payload['completed_count'], 33);
    });

    test('4. ReminderSyncMapper maps correctly', () {
      final now = DateTime.now().toUtc();
      final rule = ReminderRule(
        id: '1',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        targetType: 'prayer',
        targetId: 'fajr',
        title: 'Fajr Reminder',
        isCore: false,
        canDisable: true,
        deliveryMode: 'gentle_beep',
        snoozePolicy: 'disabled',
        vibrationEnabled: true,
        scheduleType: 'fixed_time',
        tone: 'gentle',
        isEnabled: true,
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        deletedAt: now,
        version: 3,
        sourceDeviceId: 'device_xyz',
      );

      const mapper = ReminderSyncMapper();
      final payloadRule = mapper.ruleToPayload(rule);

      expect(payloadRule['remote_id'], '123e4567-e89b-42d3-a456-426614174000');
      expect(payloadRule['user_id'], 'user_1');
      expect(payloadRule['version'], 3);
      expect(payloadRule['source_device_id'], 'device_xyz');
      expect(payloadRule['created_at'], now.toIso8601String());
      expect(payloadRule['updated_at'], now.toIso8601String());
      expect(payloadRule['deleted_at'], now.toIso8601String());
      expect(payloadRule['title'], 'Fajr Reminder');

      final category = ReminderCategory(
        id: 'cat_1',
        remoteId: '223e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        name: 'Islamic',
        isDefault: false,
        sortOrder: 0,
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        version: 1,
        sourceDeviceId: 'device_xyz',
      );

      final payloadCat = mapper.categoryToPayload(category);
      expect(payloadCat['remote_id'], '223e4567-e89b-42d3-a456-426614174000');
      expect(payloadCat['name'], 'Islamic');
    });

    test('5. SettingsSyncMapper maps correctly', () {
      final now = DateTime.now().toUtc();
      final setting = AppSetting(
        key: 'app.theme',
        value: 'dark',
        remoteId: '123e4567-e89b-42d3-a456-426614174000',
        userId: 'user_1',
        syncStatus: 'pending',
        createdAt: now,
        updatedAt: now,
        version: 1,
        sourceDeviceId: 'device_xyz',
      );

      const mapper = SettingsSyncMapper();
      final payload = mapper.toPayload(setting);

      expect(payload['key'], 'app.theme');
      expect(payload['value'], 'dark');
      expect(payload['remote_id'], '123e4567-e89b-42d3-a456-426614174000');
      expect(payload['user_id'], 'user_1');
      expect(payload['version'], 1);
      expect(payload['source_device_id'], 'device_xyz');
      expect(payload['created_at'], now.toIso8601String());
      expect(payload['updated_at'], now.toIso8601String());
      expect(payload['deleted_at'], isNull);
    });
  });
}
