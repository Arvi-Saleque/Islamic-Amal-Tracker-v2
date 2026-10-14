import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late SettingsRepository settingsRepository;
  late PrayerSettingsRepository repository;
  late JamaahSettingsRepository jamaahRepository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    outboxDao = SyncOutboxDao(database);
    settingsRepository = SettingsRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(outboxDao),
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );
    repository = PrayerSettingsRepository(
      database: database,
      settingsRepository: settingsRepository,
    );
    jamaahRepository = JamaahSettingsRepository(
      database: database,
      settingsRepository: settingsRepository,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('saves and reads prayer time settings', () async {
    await repository.savePrayerTimeSettings(
      const PrayerTimeSettings(
        latitude: 23.8103,
        longitude: 90.4125,
        locationLabel: 'Dhaka',
        calculationMethod: PrayerCalculationMethod.karachi,
        madhab: PrayerMadhab.hanafi,
        highLatitudeRule: HighLatitudeRule.oneSeventh,
      ),
    );

    final settings = await repository.getPrayerTimeSettings();

    expect(settings.latitude, 23.8103);
    expect(settings.longitude, 90.4125);
    expect(settings.locationLabel, 'Dhaka');
    expect(settings.calculationMethod, PrayerCalculationMethod.karachi);
    expect(settings.madhab, PrayerMadhab.hanafi);
    expect(settings.highLatitudeRule, HighLatitudeRule.oneSeventh);
  });

  test(
    'prayer time settings batch write enqueues outbox for each key',
    () async {
      await repository.savePrayerTimeSettings(
        const PrayerTimeSettings(
          latitude: 23.8103,
          longitude: 90.4125,
          locationLabel: 'Dhaka',
          calculationMethod: PrayerCalculationMethod.karachi,
          madhab: PrayerMadhab.hanafi,
          highLatitudeRule: HighLatitudeRule.oneSeventh,
        ),
      );

      final ops = await outboxDao.getPendingOperations();
      // 6 core keys + 6 per-prayer offset keys.
      expect(ops, hasLength(12));
      expect(ops.map((op) => op.operationType), everyElement('upsert'));

      final keys = ops
          .map((op) => jsonDecode(op.payloadJson) as Map<String, dynamic>)
          .map((payload) => payload['key'])
          .toSet();
      expect(
        keys,
        containsAll({
          'prayer.time.latitude',
          'prayer.time.longitude',
          'prayer.time.location_label',
          'prayer.time.calculation_method',
          'prayer.time.madhab',
          'prayer.time.high_latitude_rule',
          'prayer.time.offset.fajr',
          'prayer.time.offset.sunrise',
          'prayer.time.offset.dhuhr',
          'prayer.time.offset.asr',
          'prayer.time.offset.maghrib',
          'prayer.time.offset.isha',
        }),
      );
    },
  );

  test('offsets round-trip and default to the Bangladesh preset', () async {
    final initial = await repository.getPrayerTimeSettings();
    expect(initial.offsets, PrayerTimeOffsets.bangladesh);
    expect(initial.calculationMethod, PrayerCalculationMethod.karachi);

    const custom = PrayerTimeOffsets(
      fajr: 1,
      sunrise: -2,
      dhuhr: 3,
      asr: 4,
      maghrib: 5,
      isha: 6,
    );
    await repository.savePrayerTimeSettings(
      const PrayerTimeSettings(
        latitude: 23.8103,
        longitude: 90.4125,
        offsets: custom,
      ),
    );

    final saved = await repository.getPrayerTimeSettings();
    expect(saved.offsets, custom);
  });

  test('jamaah settings write enqueues outbox', () async {
    await jamaahRepository.saveRegularTime(
      'fajr',
      const TimeOfDay(hour: 5, minute: 15),
    );

    final ops = await outboxDao.getPendingOperations();
    expect(ops, hasLength(1));
    expect(ops.single.operationType, 'upsert');

    final payload = jsonDecode(ops.single.payloadJson) as Map<String, dynamic>;
    expect(payload['key'], 'prayer.jamaah.time.fajr');
    expect(payload['value'], '05:15');
  });

  test('clearing jamaah override soft deletes and enqueues delete', () async {
    await jamaahRepository.saveOverrideTime(
      DateTime(2026, 6, 1),
      'isha',
      const TimeOfDay(hour: 21, minute: 5),
    );
    await jamaahRepository.saveOverrideTime(DateTime(2026, 6, 1), 'isha', null);

    final overrideRow =
        await (database.select(database.appSettings)..where(
              (row) => row.key.equals('prayer.jamaah.override.time.isha'),
            ))
            .getSingle();
    final ops = await outboxDao.getPendingOperations();

    expect(overrideRow.deletedAt, isNotNull);
    expect(ops.where((op) => op.operationType == 'delete'), hasLength(1));
    expect(
      ops
          .map((op) => jsonDecode(op.payloadJson) as Map<String, dynamic>)
          .where(
            (payload) => payload['key'] == 'prayer.jamaah.override.time.isha',
          )
          .last['deleted_at'],
      isNotNull,
    );
  });
}
