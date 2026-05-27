import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository trackerRepository;
  late ReminderRepository reminderRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    trackerRepository = TrackerRepository(
      database: database,
      idGenerator: idGenerator,
    );
    reminderRepository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('saves a fixed-time reminder for a tracker item', () async {
    final category = (await trackerRepository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Read Surah Mulk',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    final rule = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
      title: 'Read Surah Mulk',
      hour: 21,
      minute: 15,
      daysOfWeek: const [DateTime.friday, DateTime.monday, DateTime.friday],
      tone: ReminderTone.normal,
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);

    expect(rule.targetType, ReminderTargetType.trackerItem.value);
    expect(rule.scheduleType, ReminderScheduleType.fixedTime.value);
    expect(rule.hour, 21);
    expect(rule.minute, 15);
    expect(rule.daysOfWeek, '1,5');
    expect(rule.tone, ReminderTone.normal.value);
    expect(rule.isEnabled, isTrue);
    expect(rule.syncStatus, SyncStatus.pendingCreate.value);
    expect(item.reminderEnabled, isTrue);
  });

  test('updates an existing reminder instead of duplicating it', () async {
    final category = (await trackerRepository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Morning azkar',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
      title: 'Morning azkar',
      hour: 7,
      minute: 0,
    );
    final updated = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
      title: 'Morning azkar after Fajr',
      hour: 6,
      minute: 30,
    );

    final rules = (await database.select(database.reminderRules).get())
        .where((rule) => rule.targetId == itemId)
        .toList();

    expect(rules, hasLength(1));
    expect(updated.title, 'Morning azkar after Fajr');
    expect(updated.hour, 6);
    expect(updated.minute, 30);
    expect(updated.syncStatus, SyncStatus.pendingUpdate.value);
  });

  test('disables a tracker item reminder and clears the item flag', () async {
    final category = (await trackerRepository.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final itemId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Give sadaqah',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
      title: 'Give sadaqah',
      hour: 12,
      minute: 0,
    );
    await reminderRepository.disableReminderForTarget(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
    );

    final rule = await reminderRepository.getRuleForTarget(
      targetType: ReminderTargetType.trackerItem,
      targetId: itemId,
    );
    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);

    expect(rule, isNotNull);
    expect(rule!.isEnabled, isFalse);
    expect(rule.syncStatus, SyncStatus.pendingUpdate.value);
    expect(item.reminderEnabled, isFalse);
  });

  test('rejects invalid reminder time values', () {
    expect(
      () => reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: 'item',
        title: 'Bad reminder',
        hour: 24,
        minute: 0,
      ),
      throwsArgumentError,
    );
  });
}
