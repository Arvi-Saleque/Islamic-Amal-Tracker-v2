import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/excused_period_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/excused_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

/// A sister's "ছাড়" switch (2026-11-18): 10 days from the day it was turned
/// on, only for "বোন".
void main() {
  final start = DateTime(2026, 11, 18);

  test('covers ten days from the start', () {
    expect(excusedPeriodCovers(start, DateTime(2026, 11, 17)), isFalse);
    expect(excusedPeriodCovers(start, DateTime(2026, 11, 18, 23)), isTrue);
    expect(excusedPeriodCovers(start, DateTime(2026, 11, 27)), isTrue);
    expect(excusedPeriodCovers(start, DateTime(2026, 11, 28)), isFalse);
    expect(excusedPeriodDaysLeft(start, start), 10);
    expect(excusedPeriodDaysLeft(start, DateTime(2026, 11, 27)), 1);
    expect(excusedPeriodDaysLeft(start, DateTime(2026, 11, 28)), 0);
    expect(parseExcusedPeriodStart(excusedPeriodDayValue(start)), start);
    expect(parseExcusedPeriodStart(null), isNull);
  });

  group('the scheduler check', () {
    late AppDatabase database;
    late SettingsRepository settings;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
      settings = SettingsRepository(
        database: database,
        outboxWriter: outboxWriter,
        deviceIdService: SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('a sister with the switch on: her days are excused', () async {
      await settings.setSettingValue(
        prayerGenderSettingKey,
        PrayerGender.female.value,
      );
      expect(await isExcusedPeriodDay(database, start), isFalse);

      await settings.setSettingValue(
        prayerExcusedPeriodSettingKey,
        excusedPeriodDayValue(start),
      );
      expect(await isExcusedPeriodDay(database, start), isTrue);
      expect(
        await isExcusedPeriodDay(database, DateTime(2026, 11, 28)),
        isFalse,
      );
    });

    test('never for a brother', () async {
      await settings.setSettingValue(
        prayerGenderSettingKey,
        PrayerGender.male.value,
      );
      await settings.setSettingValue(
        prayerExcusedPeriodSettingKey,
        excusedPeriodDayValue(start),
      );
      expect(await isExcusedPeriodDay(database, start), isFalse);
    });
  });
}
