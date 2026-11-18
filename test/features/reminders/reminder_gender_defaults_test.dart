import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/jamaah_core_reminders.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_message_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_schedule_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Reminder plan (2026-11-18): core prayer reminders by ভাই/বোন (awal for
/// a woman, Dhuhr no longer a fixed 1 pm), the evening azkar before Maghrib,
/// and the reminder texts by ভাই/বোন.
void main() {
  late AppDatabase database;
  late ReminderRepository reminders;
  late JamaahSettingsRepository jamaah;
  late SettingsRepository settings;
  late JamaahCoreReminders link;
  PrayerGender? gender;
  late List<String> changes;

  ReminderCoreDefinition prayerRule(
    String prayer, {
    String type = 'after_prayer_start',
    int? offset = 30,
    int? fixed,
  }) => ReminderCoreDefinition(
    id: 'core_prayer_$prayer',
    targetType: 'prayer',
    targetId: prayer,
    title: prayer,
    titleKey: 'core_reminder_$prayer',
    scheduleType: type,
    prayerName: fixed == null ? prayer : null,
    offsetMinutes: fixed == null ? offset : null,
    fixedTimeMinutes: fixed,
    hour: fixed == null ? null : fixed ~/ 60,
    minute: fixed == null ? null : fixed % 60,
    deliveryMode: 'gentle_full_screen',
  );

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
    await reminders.ensureCoreReminderRules([
      prayerRule('fajr'),
      prayerRule('dhuhr', type: 'fixed_time', fixed: 13 * 60),
      prayerRule('asr', offset: 45), // chosen by the user
      prayerRule('maghrib', offset: 5),
      prayerRule('isha'),
      const ReminderCoreDefinition(
        id: 'core_azkar_evening',
        targetType: 'custom',
        targetId: 'evening_azkar',
        title: 'Evening Dhikr',
        titleKey: 'core_reminder_evening_azkar',
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        offsetMinutes: 30,
        deliveryMode: 'silent_notification',
      ),
    ]);
    gender = null;
    changes = [];
    link = JamaahCoreReminders(
      jamaatApplies: () async => gender != PrayerGender.female,
      gender: () async => gender,
      reminders: reminders,
      jamaah: jamaah,
      settings: settings,
      reschedule: (before, after) async => changes.add(
        '${before.targetId}: ${before.scheduleType} '
        '${before.offsetMinutes}/${before.anchorOffset}/${before.fixedTimeMinutes}'
        ' -> ${after.scheduleType} '
        '${after.offsetMinutes}/${after.anchorOffset}/${after.fixedTimeMinutes}',
      ),
      turnOff: (rule) async {},
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<ReminderScheduleSnapshot> schedule(String prayer) async =>
      ReminderScheduleSnapshot.of((await link.coreRuleFor(prayer))!);

  int? offsetOf(ReminderScheduleSnapshot s) =>
      s.offsetMinutes ?? s.anchorOffset;

  test('a woman: app times move to awal, her own choice stays', () async {
    gender = PrayerGender.female;
    expect(await link.followGenderDefaults(), isTrue);

    for (final prayer in ['fajr', 'dhuhr', 'isha']) {
      final s = await schedule(prayer);
      expect(s.scheduleType, 'after_prayer_start', reason: prayer);
      expect(
        offsetOf(s),
        JamaahCoreReminders.awalOffsetMinutes,
        reason: prayer,
      );
    }
    expect(offsetOf(await schedule('asr')), 45);
    // Maghrib: 5 minutes after the start for everyone.
    expect(offsetOf(await schedule('maghrib')), 5);

    // Nothing left to change.
    changes.clear();
    final again = await link.followGenderDefaults();
    expect(changes, isEmpty);
    expect(again, isFalse);
  });

  test('a man: 30 minutes after the start, Maghrib 5, Dhuhr no 1 pm', () async {
    gender = PrayerGender.female;
    await link.followGenderDefaults();
    gender = PrayerGender.male;
    expect(await link.followGenderDefaults(), isTrue);

    expect(offsetOf(await schedule('fajr')), 30);
    expect(offsetOf(await schedule('maghrib')), 5);
    final dhuhr = await schedule('dhuhr');
    expect(dhuhr.scheduleType, 'after_prayer_start');
    expect(offsetOf(dhuhr), 30);
  });

  test('a clock-time Dhuhr moves at any minute (old 1 pm default)', () async {
    final dhuhr = (await link.coreRuleFor('dhuhr'))!;
    await reminders.replaceReminderSchedule(
      ruleId: dhuhr.id,
      schedule: const ReminderScheduleSnapshot(
        scheduleType: 'fixed_time',
        hour: 13,
        minute: 15,
        fixedTimeMinutes: 13 * 60 + 15,
      ),
    );
    gender = PrayerGender.female;
    expect(await link.followGenderDefaults(), isTrue);
    final moved = await schedule('dhuhr');
    expect(moved.scheduleType, 'after_prayer_start');
    expect(offsetOf(moved), JamaahCoreReminders.awalOffsetMinutes);
  });

  test('a reminder before the jamaat is left alone', () async {
    gender = PrayerGender.male;
    await jamaah.saveRegularTime('fajr', const TimeOfDay(hour: 5, minute: 15));
    await link.follow('fajr', userSetJamaah: true);
    await link.followGenderDefaults();
    expect((await schedule('fajr')).scheduleType, 'before_jamaah');
  });

  test('once per install: evening azkar 25 minutes after Maghrib', () async {
    expect(await link.applyDefaultsV3Once(), isTrue);
    final rule = (await reminders.getRulesForTarget(
      targetType: ReminderTargetType.custom,
      targetId: 'evening_azkar',
    )).single;
    expect(rule.scheduleType, 'after_prayer_start');
    expect(rule.prayerName ?? rule.anchorPrayer, 'maghrib');
    expect(rule.offsetMinutes ?? rule.anchorOffset, 25);
    // Dhuhr also left its fixed 1 pm (no gender: 30 minutes after).
    expect((await schedule('dhuhr')).scheduleType, 'after_prayer_start');

    // The user puts it back after Maghrib: a later start leaves it.
    await reminders.replaceReminderSchedule(
      ruleId: rule.id,
      schedule: const ReminderScheduleSnapshot(
        scheduleType: 'after_prayer_start',
        prayerName: 'maghrib',
        anchorPrayer: 'maghrib',
        offsetMinutes: 30,
        anchorOffset: 30,
      ),
    );
    expect(await link.applyDefaultsV3Once(), isFalse);
  });

  group('texts', () {
    final bn = lookupAppLocalizations(const Locale('bn'));
    final wednesday = DateTime(2026, 11, 18, 13);
    final friday = DateTime(2026, 11, 20, 13);

    test('a woman: awal, with the time left', () {
      expect(
        coreReminderBody(
          bn,
          'core_reminder_asr',
          notifyAt: wednesday,
          windowEnd: wednesday.add(const Duration(minutes: 50)),
          gender: PrayerGender.female,
        ),
        bn.coreReminderAwalBody('৫০ মিনিট'),
      );
    });

    test('a man: the jamaat; Dhuhr on a Friday is Jumu\'ah', () {
      expect(
        coreReminderBody(
          bn,
          'core_reminder_dhuhr',
          notifyAt: wednesday,
          gender: PrayerGender.male,
        ),
        bn.coreReminderJamaatBodyPlain,
      );
      expect(
        coreReminderBody(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          gender: PrayerGender.male,
        ),
        bn.coreReminderJumuahBody,
      );
      expect(
        coreReminderBody(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          gender: PrayerGender.female,
        ),
        bn.coreReminderAwalBodyPlain,
      );
    });

    test('not answered, and the azkar: as before', () {
      expect(
        coreReminderBody(bn, 'core_reminder_isha'),
        bn.core_reminder_isha_body,
      );
      expect(
        coreReminderBody(
          bn,
          'core_reminder_evening_azkar',
          gender: PrayerGender.male,
        ),
        bn.core_reminder_evening_azkar_body,
      );
    });
  });
}
