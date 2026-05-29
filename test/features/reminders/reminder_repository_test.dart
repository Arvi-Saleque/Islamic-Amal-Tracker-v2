import 'package:drift/drift.dart' as drift;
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

  test(
    'saving a target with legacy duplicate rules leaves one active rule',
    () async {
      await _dropReminderTargetUniqueConstraint(database);
      final category = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Legacy duplicate target',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final first = await reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
        title: 'Original',
        hour: 7,
        minute: 0,
      );
      await database
          .into(database.reminderRules)
          .insert(
            ReminderRulesCompanion.insert(
              id: 'legacy_duplicate_rule',
              targetType: ReminderTargetType.trackerItem.value,
              targetId: itemId,
              title: 'Duplicate',
              hour: const drift.Value(8),
              minute: const drift.Value(0),
              scheduleType: drift.Value(ReminderScheduleType.fixedTime.value),
              createdAt: first.createdAt.add(const Duration(minutes: 1)),
              updatedAt: first.updatedAt.add(const Duration(minutes: 1)),
            ),
          );

      final saved = await reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
        title: 'Final',
        hour: 9,
        minute: 30,
      );

      final allRules = await reminderRepository.getRulesForTarget(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
      );
      final activeRules = await reminderRepository.getActiveRulesForTarget(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
      );

      expect(allRules, hasLength(2));
      expect(activeRules, hasLength(1));
      expect(activeRules.single.id, saved.id);
      expect(activeRules.single.title, 'Final');
      expect(activeRules.single.hour, 9);
      expect(activeRules.single.minute, 30);
      expect(
        allRules.singleWhere((rule) => rule.id != saved.id).deletedAt,
        isNotNull,
      );
    },
  );

  test(
    'disabling a target with legacy duplicate rules disables all active rules',
    () async {
      await _dropReminderTargetUniqueConstraint(database);
      final category = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).first;
      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Disable duplicates target',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final now = DateTime.now();

      for (var i = 0; i < 2; i++) {
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'disable_duplicate_$i',
                targetType: ReminderTargetType.trackerItem.value,
                targetId: itemId,
                title: 'Duplicate $i',
                hour: drift.Value(7 + i),
                minute: const drift.Value(0),
                scheduleType: drift.Value(ReminderScheduleType.fixedTime.value),
                createdAt: now.add(Duration(minutes: i)),
                updatedAt: now.add(Duration(minutes: i)),
              ),
            );
      }

      await reminderRepository.disableReminderForTarget(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
      );

      final activeRules = await reminderRepository.getActiveRulesForTarget(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
      );
      final item = (await database.select(database.trackerItems).get())
          .singleWhere((item) => item.id == itemId);

      expect(activeRules, isEmpty);
      expect(item.reminderEnabled, isFalse);
    },
  );

  test('duplicate repair keeps the newest active rule', () async {
    await _dropReminderTargetUniqueConstraint(database);
    final now = DateTime.now();

    for (var i = 0; i < 3; i++) {
      await database
          .into(database.reminderRules)
          .insert(
            ReminderRulesCompanion.insert(
              id: 'repair_duplicate_$i',
              targetType: ReminderTargetType.prayer.value,
              targetId: 'legacy_dhuhr',
              title: 'Dhuhr duplicate $i',
              scheduleType: drift.Value(
                ReminderScheduleType.beforePrayerStart.value,
              ),
              anchorPrayer: const drift.Value('dhuhr'),
              anchorOffset: drift.Value(i),
              createdAt: now.add(Duration(minutes: i)),
              updatedAt: now.add(Duration(minutes: i)),
            ),
          );
    }

    final fixedCount = await reminderRepository.repairDuplicateReminderRules();

    final activeRules = await reminderRepository.getActiveRulesForTarget(
      targetType: ReminderTargetType.prayer,
      targetId: 'legacy_dhuhr',
    );
    final allRules = await reminderRepository.getRulesForTarget(
      targetType: ReminderTargetType.prayer,
      targetId: 'legacy_dhuhr',
    );

    expect(fixedCount, 2);
    expect(activeRules, hasLength(1));
    expect(activeRules.single.id, 'repair_duplicate_2');
    expect(allRules.where((rule) => rule.deletedAt != null), hasLength(2));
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

Future<void> _dropReminderTargetUniqueConstraint(AppDatabase database) async {
  final row = await database
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'reminder_rules'",
      )
      .getSingle();
  final createSql = row.data['sql'] as String;
  final legacyCreateSql = createSql.replaceAll(
    RegExp(r',\s*UNIQUE\s*\(\s*target_type\s*,\s*target_id\s*\)'),
    '',
  );

  await database.customStatement(
    'ALTER TABLE reminder_rules RENAME TO old_reminder_rules',
  );
  await database.customStatement(legacyCreateSql);
  await database.customStatement(
    'INSERT INTO reminder_rules SELECT * FROM old_reminder_rules',
  );
  await database.customStatement('DROP TABLE old_reminder_rules');
}
