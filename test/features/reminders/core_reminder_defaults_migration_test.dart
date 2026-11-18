import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Core defaults changed: Dhuhr 14:00 -> 13:00, Maghrib +10 -> +5.
/// Existing installs that still carry the old default move once; anything
/// the user picked themselves stays.
void main() {
  late AppDatabase database;
  late ReminderRepository repository;

  ReminderCoreDefinition dhuhr({required int minutes}) =>
      ReminderCoreDefinition(
        id: 'core_prayer_dhuhr',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'dhuhr',
        title: 'Dhuhr Prayer',
        titleKey: 'core_reminder_dhuhr',
        scheduleType: 'fixed_time',
        fixedTimeMinutes: minutes,
        hour: minutes ~/ 60,
        minute: minutes % 60,
        deliveryMode: DeliveryMode.gentleBeep.value,
      );

  ReminderCoreDefinition maghrib({required int offset}) =>
      ReminderCoreDefinition(
        id: 'core_prayer_maghrib',
        targetType: ReminderTargetType.prayer.value,
        targetId: 'maghrib',
        title: 'Maghrib Prayer',
        titleKey: 'core_reminder_maghrib',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: offset,
        deliveryMode: DeliveryMode.gentleBeep.value,
      );

  Future<ReminderRule> stored(String id) async {
    return (await (database.select(
      database.reminderRules,
    )..where((rule) => rule.id.equals(id))).getSingle());
  }

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    repository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
      trackerRepository: buildTestTrackerRepository(
        database: database,
        idGenerator: idGenerator,
        outboxWriter: outboxWriter,
        deviceIdService: deviceIdService,
      ),
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('new defaults are Dhuhr 13:00 and Maghrib +5', () {
    expect(coreDhuhrFixedTimeMinutes, 13 * 60);
    expect(coreMaghribOffsetMinutes, 5);
  });

  test('old defaults move to the new defaults once', () async {
    await repository.ensureCoreReminderRules([
      dhuhr(minutes: legacyCoreDhuhrFixedTimeMinutes),
      maghrib(offset: legacyCoreMaghribOffsetMinutes),
    ]);

    final previous = await repository.migrateLegacyCoreReminderDefaults();

    expect(previous.map((rule) => rule.id), [
      'core_prayer_dhuhr',
      'core_prayer_maghrib',
    ]);
    expect(previous.first.hour, 14);

    final newDhuhr = await stored('core_prayer_dhuhr');
    expect(newDhuhr.hour, 13);
    expect(newDhuhr.minute, 0);
    expect(newDhuhr.fixedTimeMinutes, 13 * 60);
    expect(newDhuhr.isCore, isTrue);
    expect(newDhuhr.isEnabled, isTrue);

    final newMaghrib = await stored('core_prayer_maghrib');
    expect(newMaghrib.offsetMinutes, 5);
    expect(newMaghrib.anchorOffset, 5);
    expect(newMaghrib.prayerName, 'maghrib');
  });

  test('times the user picked are left alone', () async {
    await repository.ensureCoreReminderRules([
      dhuhr(minutes: 14 * 60 + 30),
      maghrib(offset: 15),
    ]);

    final previous = await repository.migrateLegacyCoreReminderDefaults();

    expect(previous, isEmpty);
    expect((await stored('core_prayer_dhuhr')).fixedTimeMinutes, 14 * 60 + 30);
    expect((await stored('core_prayer_maghrib')).offsetMinutes, 15);
  });

  test('runs only once, so a later choice of 14:00 stays', () async {
    await repository.ensureCoreReminderRules([
      dhuhr(minutes: coreDhuhrFixedTimeMinutes),
      maghrib(offset: coreMaghribOffsetMinutes),
    ]);
    expect(await repository.migrateLegacyCoreReminderDefaults(), isEmpty);

    // The user now sets Dhuhr back to 14:00 on purpose.
    await repository.updateFixedTimeReminderTime(
      ruleId: 'core_prayer_dhuhr',
      hour: 14,
      minute: 0,
    );

    expect(await repository.migrateLegacyCoreReminderDefaults(), isEmpty);
    expect((await stored('core_prayer_dhuhr')).hour, 14);
  });

  test('fresh install seed: prayers Gentle full-screen, Dhuhr 13:00, '
      'Maghrib +5', () async {
    await database.seedInitialData();

    for (final prayer in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      expect(
        (await stored('core_prayer_$prayer')).deliveryMode,
        DeliveryMode.gentleFullScreen.value,
        reason: prayer,
      );
    }
    for (final id in [
      'core_azkar_morning',
      'core_azkar_evening',
      'core_night_amal',
    ]) {
      expect(
        (await stored(id)).deliveryMode,
        DeliveryMode.silentNotification.value,
        reason: id,
      );
    }
    // Since 2026-11-18 a new install's Dhuhr is 30 minutes after its start.
    final dhuhr = await stored('core_prayer_dhuhr');
    expect(dhuhr.scheduleType, 'after_prayer_start');
    expect(dhuhr.offsetMinutes ?? dhuhr.anchorOffset, 30);
    expect((await stored('core_prayer_maghrib')).offsetMinutes, 5);
  });
}
