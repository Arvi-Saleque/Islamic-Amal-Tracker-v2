import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/jamaah_core_reminders.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// "Jamaat first": a prayer with a jamaat time gets its core reminder
/// before the jamaat (no second reminder), and its own time back after.
void main() {
  late AppDatabase database;
  late ReminderRepository reminders;
  late JamaahSettingsRepository jamaah;
  late SettingsRepository settings;
  late JamaahCoreReminders link;
  late List<(String, String)> rescheduled;
  late List<String> turnedOff;
  late bool jamaatApplies;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    reminders = ReminderRepository(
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
    settings = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    jamaah = JamaahSettingsRepository(
      database: database,
      settingsRepository: settings,
    );
    await reminders.ensureCoreReminderRules(const [
      ReminderCoreDefinition(
        id: 'core_prayer_fajr',
        targetType: 'prayer',
        targetId: 'fajr',
        title: 'Fajr Prayer',
        titleKey: 'core_reminder_fajr',
        scheduleType: 'after_prayer_start',
        prayerName: 'fajr',
        offsetMinutes: 30,
        deliveryMode: 'gentle_full_screen',
      ),
      ReminderCoreDefinition(
        id: 'core_prayer_dhuhr',
        targetType: 'prayer',
        targetId: 'dhuhr',
        title: 'Dhuhr Prayer',
        titleKey: 'core_reminder_dhuhr',
        scheduleType: 'fixed_time',
        fixedTimeMinutes: 13 * 60,
        hour: 13,
        minute: 0,
        deliveryMode: 'gentle_full_screen',
      ),
    ]);
    rescheduled = [];
    turnedOff = [];
    jamaatApplies = true;
    link = JamaahCoreReminders(
      jamaatApplies: () async => jamaatApplies,
      reminders: reminders,
      jamaah: jamaah,
      settings: settings,
      reschedule: (before, after) async =>
          rescheduled.add((before.scheduleType, after.scheduleType)),
      turnOff: (rule) async {
        turnedOff.add(rule.targetId);
        await reminders.disableReminderForTarget(
          targetType: ReminderTargetType.prayer,
          targetId: rule.targetId,
        );
      },
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<ReminderRule> core(String prayer) async =>
      (await link.coreRuleFor(prayer))!;

  test('a jamaat time moves the core reminder before it, and back', () async {
    expect(await link.follow('fajr'), isFalse);

    await jamaah.saveRegularTime('fajr', const TimeOfDay(hour: 5, minute: 15));
    expect(await link.follow('fajr', userSetJamaah: true), isTrue);
    var fajr = await core('fajr');
    expect(fajr.scheduleType, 'before_jamaah');
    expect(fajr.offsetMinutes, JamaahCoreReminders.defaultLeadMinutes);
    expect(fajr.isCore, isTrue);
    expect(fajr.titleKey, 'core_reminder_fajr');
    expect(fajr.deliveryMode, 'gentle_full_screen');
    expect(rescheduled.last, ('after_prayer_start', 'before_jamaah'));

    expect(await link.setLead('fajr', 15), isTrue);
    expect((await core('fajr')).offsetMinutes, 15);

    await jamaah.saveRegularTime('fajr', null);
    expect(await link.follow('fajr'), isTrue);
    fajr = await core('fajr');
    expect(fajr.scheduleType, 'after_prayer_start');
    expect(fajr.offsetMinutes, 30);
  });

  test('Dhuhr goes back to its fixed 1 pm', () async {
    await jamaah.saveRegularTime(
      'dhuhr',
      const TimeOfDay(hour: 13, minute: 30),
    );
    await link.followAll();
    expect((await core('dhuhr')).scheduleType, 'before_jamaah');

    await jamaah.saveRegularTime('dhuhr', null);
    await link.followAll();
    final dhuhr = await core('dhuhr');
    expect(dhuhr.scheduleType, 'fixed_time');
    expect(dhuhr.hour, 13);
    expect(dhuhr.minute, 0);
  });

  test('an old separate jamaat reminder hands over its minutes', () async {
    await reminders.savePrayerRelativeReminder(
      targetType: ReminderTargetType.prayer,
      targetId: 'fajr_jamaah',
      title: 'Fajr Jamaah',
      scheduleType: ReminderScheduleType.beforeJamaah,
      anchorPrayer: 'fajr',
      anchorOffset: 20,
    );
    await jamaah.saveRegularTime('fajr', const TimeOfDay(hour: 5, minute: 15));
    await link.follow('fajr', userSetJamaah: true);

    expect((await core('fajr')).offsetMinutes, 20);
    expect(turnedOff, ['fajr_jamaah']);
  });

  test('app starts leave a time the user chose by hand alone', () async {
    await jamaah.saveRegularTime('fajr', const TimeOfDay(hour: 5, minute: 15));
    await link.followAll();
    // The user moves it back to its own time on the reminder page.
    final fajr = await core('fajr');
    await reminders.replaceReminderSchedule(
      ruleId: fajr.id,
      schedule: JamaahCoreReminders.defaultScheduleFor('fajr'),
    );

    expect(await link.followAll(), isFalse);
    expect((await core('fajr')).scheduleType, 'after_prayer_start');
  });

  // Gender plan G3 (2026-11-17): for a woman the jamaat does not move the
  // core reminders, and the separate jamaat reminders are turned off.
  test('a woman: core reminders keep their own time', () async {
    await jamaah.saveRegularTime('fajr', const TimeOfDay(hour: 5, minute: 15));
    await link.followAll();
    expect((await core('fajr')).scheduleType, 'before_jamaah');

    jamaatApplies = false;
    expect(await link.followAll(), isTrue);
    expect((await core('fajr')).scheduleType, 'after_prayer_start');
    // The jamaat time itself stays (it is hers to clear).
    expect((await jamaah.getJamaahSettings()).getRegular('fajr'), isNotNull);

    jamaatApplies = true;
    await link.followAll();
    expect((await core('fajr')).scheduleType, 'before_jamaah');
  });

  test('the separate jamaat reminders are turned off, not deleted', () async {
    for (final (target, type) in [
      ('asr_jamaah', ReminderScheduleType.beforeJamaah),
      ('jumuah_jamaah', ReminderScheduleType.afterJamaah),
    ]) {
      await reminders.savePrayerRelativeReminder(
        targetType: ReminderTargetType.prayer,
        targetId: target,
        title: target,
        scheduleType: type,
        anchorPrayer: 'asr',
        anchorOffset: 10,
      );
    }

    expect(await link.turnOffSeparateReminders(), 2);
    final asr = await reminders.getRulesForTarget(
      targetType: ReminderTargetType.prayer,
      targetId: 'asr_jamaah',
    );
    expect(asr, hasLength(1));
    expect(asr.single.isEnabled, isFalse);
    expect(asr.single.deletedAt, isNull);
    // The core reminders are left alone.
    expect((await core('fajr')).isEnabled, isTrue);
  });
}
