import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Smart suggestions ("move this reminder to 10:30", "bundle these three")
/// change only the time. Everything else the user chose must survive.
void main() {
  late AppDatabase database;
  late ReminderRepository repository;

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

  test('updateFixedTimeReminderTime changes only the time', () async {
    final saved = await repository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'smart_time_test',
      title: 'Tahajjud',
      titleKey: 'preset_tahajjud_title',
      descriptionKey: 'preset_tahajjud_note',
      hour: 3,
      minute: 30,
      daysOfWeek: const [DateTime.friday, DateTime.monday],
      tone: ReminderTone.azan,
      deliveryMode: DeliveryMode.strongAlarm,
      vibrationEnabled: false,
      missionType: 'dhikr',
      missionTarget: 33,
      missionDhikrText: 'SubhanAllah',
      note: 'Wake up',
    );

    final updated = await repository.updateFixedTimeReminderTime(
      ruleId: saved.id,
      hour: 4,
      minute: 10,
    );

    expect(updated, isNotNull);
    final stored = (await repository.getRuleForTarget(
      targetType: ReminderTargetType.custom,
      targetId: 'smart_time_test',
    ))!;
    for (final rule in [updated!, stored]) {
      expect(rule.id, saved.id);
      expect(rule.hour, 4);
      expect(rule.minute, 10);
      expect(rule.fixedTimeMinutes, 4 * 60 + 10);
      expect(rule.version, saved.version + 1);

      expect(rule.title, saved.title);
      expect(rule.titleKey, 'preset_tahajjud_title');
      expect(rule.descriptionKey, 'preset_tahajjud_note');
      expect(rule.tone, ReminderTone.azan.value);
      expect(rule.deliveryMode, DeliveryMode.strongAlarm.value);
      expect(rule.snoozePolicy, saved.snoozePolicy);
      expect(rule.vibrationEnabled, isFalse);
      expect(rule.missionType, 'dhikr');
      expect(rule.missionTarget, 33);
      expect(rule.missionDhikrText, 'SubhanAllah');
      expect(rule.repeatDays, saved.repeatDays);
      expect(rule.daysOfWeek, saved.daysOfWeek);
      expect(rule.note, 'Wake up');
      expect(rule.isEnabled, isTrue);
    }
  });

  test(
    'updateFixedTimeReminderTime ignores missing rules and bad times',
    () async {
      expect(
        await repository.updateFixedTimeReminderTime(
          ruleId: 'missing',
          hour: 4,
          minute: 0,
        ),
        isNull,
      );
      expect(
        () => repository.updateFixedTimeReminderTime(
          ruleId: 'missing',
          hour: 24,
          minute: 0,
        ),
        throwsArgumentError,
      );
    },
  );
}
