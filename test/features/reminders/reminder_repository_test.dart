import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_category_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late SyncOutboxDao outboxDao;
  late TrackerRepository trackerRepository;
  late ReminderRepository reminderRepository;
  late ReminderCategoryRepository categoryRepository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final idGenerator = IdGenerator();
    outboxDao = SyncOutboxDao(database);
    final outboxWriter = SyncOutboxWriter(outboxDao);
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    trackerRepository = buildTestTrackerRepository(
      database: database,
      idGenerator: idGenerator,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    reminderRepository = ReminderRepository(
      database: database,
      idGenerator: idGenerator,
      trackerRepository: trackerRepository,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    categoryRepository = ReminderCategoryRepository(
      database: database,
      idGenerator: idGenerator,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> clearOutbox() => database.delete(database.syncOutbox).go();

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
      tone: ReminderTone.defaultTone,
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((item) => item.id == itemId);
    final trackerItemOperations =
        (await database.select(database.syncOutbox).get())
            .where(
              (operation) =>
                  operation.recordTableName == SyncTableNames.trackerItems,
            )
            .toList();
    final reminderFlagOperation = trackerItemOperations.singleWhere(
      (operation) => operation.baseVersion == 1,
    );

    expect(rule.targetType, ReminderTargetType.trackerItem.value);
    expect(rule.scheduleType, ReminderScheduleType.fixedTime.value);
    expect(rule.hour, 21);
    expect(rule.minute, 15);
    expect(rule.daysOfWeek, '1,5');
    expect(rule.tone, ReminderTone.defaultTone.value);
    expect(rule.isEnabled, isTrue);
    expect(rule.syncStatus, SyncStatus.pending.value);
    expect(item.reminderEnabled, isTrue);
    expect(item.version, 2);
    expect(item.sourceDeviceId, isNotNull);
    expect(trackerItemOperations, hasLength(2));
    expect(reminderFlagOperation.operationType, SyncOperationTypes.upsert);
  });

  test('creates reminder rule and enqueues reminder_rules upsert', () async {
    final rule = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'hydrate',
      title: 'Hydrate',
      hour: 9,
      minute: 0,
    );

    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(rule.syncStatus, SyncRecordStatuses.pending);
    expect(rule.version, 1);
    expect(rule.sourceDeviceId, isNotNull);
    expect(operation.recordTableName, SyncTableNames.reminderRules);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.recordRemoteId, rule.remoteId);
    expect(operation.baseVersion, 0);
    expect(payload['remote_id'], rule.remoteId);
    expect(payload['target_id'], 'hydrate');
    expect(payload['version'], 1);
  });

  test('updates reminder rule and enqueues reminder_rules upsert', () async {
    final rule = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'study',
      title: 'Study',
      hour: 8,
      minute: 0,
    );
    await clearOutbox();

    final updated = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'study',
      title: 'Study updated',
      hour: 10,
      minute: 15,
    );

    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(updated.id, rule.id);
    expect(updated.version, 2);
    expect(updated.syncStatus, SyncRecordStatuses.pending);
    expect(operation.recordTableName, SyncTableNames.reminderRules);
    expect(operation.operationType, SyncOperationTypes.upsert);
    expect(operation.recordRemoteId, rule.remoteId);
    expect(operation.baseVersion, 1);
    expect(payload['title'], 'Study updated');
    expect(payload['version'], 2);
  });

  test('deletes reminder rule with soft delete and delete outbox', () async {
    final rule = await reminderRepository.saveFixedTimeReminder(
      targetType: ReminderTargetType.custom,
      targetId: 'temporary',
      title: 'Temporary',
      hour: 13,
      minute: 0,
    );
    await clearOutbox();

    await reminderRepository.disableReminderForTarget(
      targetType: ReminderTargetType.custom,
      targetId: 'temporary',
    );

    final deleted = (await database.select(database.reminderRules).get())
        .singleWhere((row) => row.id == rule.id);
    final operation = (await outboxDao.getPendingOperations()).single;
    final payload = jsonDecode(operation.payloadJson) as Map<String, dynamic>;

    expect(deleted.isEnabled, isFalse);
    expect(deleted.deletedAt, isNotNull);
    expect(deleted.syncStatus, SyncRecordStatuses.pending);
    expect(deleted.version, 2);
    expect(operation.recordTableName, SyncTableNames.reminderRules);
    expect(operation.operationType, SyncOperationTypes.delete);
    expect(operation.recordRemoteId, rule.remoteId);
    expect(operation.baseVersion, 1);
    expect(payload['deleted_at'], isNotNull);
    expect(payload['version'], 2);
  });

  test(
    'creates updates and deletes reminder category with outbox operations',
    () async {
      final categoryId = await categoryRepository.createReminderCategory(
        name: 'Errands',
        iconKey: 'task_alt',
        colorToken: 'settings',
      );
      await categoryRepository.updateReminderCategory(
        id: categoryId,
        name: 'Errands updated',
        iconKey: 'task_alt',
        colorToken: 'amal',
        sortOrder: 2,
      );
      await categoryRepository.softDeleteReminderCategory(categoryId);

      final category =
          (await database.select(database.reminderCategories).get()).single;
      final operations = await outboxDao.getPendingOperations();
      final createPayload =
          jsonDecode(operations[0].payloadJson) as Map<String, dynamic>;
      final updatePayload =
          jsonDecode(operations[1].payloadJson) as Map<String, dynamic>;
      final deletePayload =
          jsonDecode(operations[2].payloadJson) as Map<String, dynamic>;

      expect(category.deletedAt, isNotNull);
      expect(category.syncStatus, SyncRecordStatuses.pending);
      expect(category.version, 3);
      expect(
        operations.map((operation) => operation.recordTableName),
        everyElement(SyncTableNames.reminderCategories),
      );
      expect(operations.map((operation) => operation.operationType), [
        SyncOperationTypes.upsert,
        SyncOperationTypes.upsert,
        SyncOperationTypes.delete,
      ]);
      expect(operations.map((operation) => operation.baseVersion), [0, 1, 2]);
      expect(createPayload['name'], 'Errands');
      expect(updatePayload['name'], 'Errands updated');
      expect(deletePayload['deleted_at'], isNotNull);
    },
  );

  test('rolls back reminder rule when outbox enqueue throws', () async {
    final failingRepository = ReminderRepository(
      database: database,
      idGenerator: IdGenerator(),
      trackerRepository: trackerRepository,
      outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: MemorySyncDeviceIdLocalStore(),
      ),
    );

    await expectLater(
      failingRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.custom,
        targetId: 'rollback',
        title: 'Rollback',
        hour: 6,
        minute: 30,
      ),
      throwsStateError,
    );

    final rollbackRows = (await database.select(database.reminderRules).get())
        .where((row) => row.targetId == 'rollback');
    expect(rollbackRows, isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test(
    'does not run scheduling callback when repository transaction fails',
    () async {
      final failingRepository = ReminderRepository(
        database: database,
        idGenerator: IdGenerator(),
        trackerRepository: trackerRepository,
        outboxWriter: _ThrowingSyncOutboxWriter(outboxDao),
        deviceIdService: SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      var schedulingCallbackRan = false;

      Future<void> saveThenSchedule() async {
        await failingRepository.saveFixedTimeReminder(
          targetType: ReminderTargetType.custom,
          targetId: 'schedule_rollback',
          title: 'Schedule rollback',
          hour: 7,
          minute: 45,
        );
        schedulingCallbackRan = true;
      }

      await expectLater(saveThenSchedule(), throwsStateError);

      expect(schedulingCallbackRan, isFalse);
      final rollbackRows = (await database.select(database.reminderRules).get())
          .where((row) => row.targetId == 'schedule_rollback');
      expect(rollbackRows, isEmpty);
      expect(await outboxDao.getPendingOperations(), isEmpty);
    },
  );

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
    expect(updated.syncStatus, SyncStatus.pending.value);
  });

  test(
    'saving a target with legacy duplicate rules leaves one active rule',
    () async {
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
              createdAt: drift.Value(
                first.createdAt.add(const Duration(minutes: 1)),
              ),
              updatedAt: drift.Value(
                first.updatedAt.add(const Duration(minutes: 1)),
              ),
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
                createdAt: drift.Value(now.add(Duration(minutes: i))),
                updatedAt: drift.Value(now.add(Duration(minutes: i))),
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
              createdAt: drift.Value(now.add(Duration(minutes: i))),
              updatedAt: drift.Value(now.add(Duration(minutes: i))),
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
    final duplicateGroups = await reminderRepository
        .getActiveDuplicateRuleGroups();

    expect(fixedCount, 2);
    expect(activeRules, hasLength(1));
    expect(activeRules.single.id, 'repair_duplicate_2');
    expect(allRules.where((rule) => rule.deletedAt != null), hasLength(2));
    expect(duplicateGroups, isEmpty);
  });

  group('getActiveDuplicateRuleGroups', () {
    test(
      'returns exactly one duplicate group when two active rules exist for same target',
      () async {
        final now = DateTime.now();
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'dup1',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetA',
                title: 'Title A',
                hour: const drift.Value(1),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                isEnabled: const drift.Value(true),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'dup2',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetA',
                title: 'Title B',
                hour: const drift.Value(2),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now.add(const Duration(seconds: 1))),
                updatedAt: drift.Value(now.add(const Duration(seconds: 1))),
                isEnabled: const drift.Value(true),
              ),
            );

        final groups = await reminderRepository.getActiveDuplicateRuleGroups();

        expect(groups, hasLength(1));
        expect(groups.first.keeper.id, 'dup2');
        expect(groups.first.duplicates, hasLength(1));
        expect(groups.first.duplicates.first.id, 'dup1');
        expect(groups.first.duplicates.length + 1, 2);
      },
    );

    test(
      'returns no duplicate group when one rule is disabled or soft-deleted',
      () async {
        final now = DateTime.now();
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'dup_disabled',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetB',
                title: 'Disabled Rule',
                hour: const drift.Value(1),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                isEnabled: const drift.Value(false),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'dup_deleted',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetB',
                title: 'Deleted Rule',
                hour: const drift.Value(2),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                deletedAt: drift.Value(now),
                isEnabled: const drift.Value(true),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'dup_active',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetB',
                title: 'Active Rule',
                hour: const drift.Value(3),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                isEnabled: const drift.Value(true),
              ),
            );

        final groups = await reminderRepository.getActiveDuplicateRuleGroups();

        expect(groups, isEmpty);
      },
    );

    test(
      'returns no duplicate group when reminders have different targetIds',
      () async {
        final now = DateTime.now();
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'diff1',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetX',
                title: 'Target X Rule',
                hour: const drift.Value(1),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                isEnabled: const drift.Value(true),
              ),
            );
        await database
            .into(database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: 'diff2',
                targetType: ReminderTargetType.custom.value,
                targetId: 'targetY',
                title: 'Target Y Rule',
                hour: const drift.Value(2),
                minute: const drift.Value(0),
                scheduleType: const drift.Value('fixed_time'),
                createdAt: drift.Value(now),
                updatedAt: drift.Value(now),
                isEnabled: const drift.Value(true),
              ),
            );

        final groups = await reminderRepository.getActiveDuplicateRuleGroups();

        expect(groups, isEmpty);
      },
    );
  });

  test(
    'archiving a tracker item also soft-deletes its linked reminder',
    () async {
      final category = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).first;

      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Temporary reminder item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final reminder = await reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
        title: 'Temporary reminder item',
        hour: 9,
        minute: 30,
      );

      await clearOutbox();
      final rulesToCancel = await trackerRepository.archiveTrackerItem(itemId);

      final archivedItem = (await database.select(database.trackerItems).get())
          .singleWhere((item) => item.id == itemId);

      final deletedReminder =
          (await database.select(database.reminderRules).get()).singleWhere(
            (rule) => rule.id == reminder.id,
          );

      final operations = await outboxDao.getPendingOperations();
      final reminderDeletes = operations.where(
        (operation) =>
            operation.recordTableName == SyncTableNames.reminderRules &&
            operation.operationType == SyncOperationTypes.delete,
      );

      expect(archivedItem.deletedAt, isNotNull);
      expect(archivedItem.reminderEnabled, isFalse);
      expect(deletedReminder.isEnabled, isFalse);
      expect(deletedReminder.deletedAt, isNotNull);
      expect(deletedReminder.version, reminder.version + 1);
      expect(reminderDeletes, hasLength(1));
      expect(rulesToCancel, hasLength(1));
      expect(rulesToCancel.single, reminder);
    },
  );

  test(
    'archiving a category soft-deletes reminders of all child items',
    () async {
      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Temporary reminder category',
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final firstItemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'First temporary item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final secondItemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Second temporary item',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      final firstReminder = await reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: firstItemId,
        title: 'First temporary item',
        hour: 10,
        minute: 0,
      );

      final secondReminder = await reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: secondItemId,
        title: 'Second temporary item',
        hour: 11,
        minute: 0,
      );

      await clearOutbox();
      final rulesToCancel = await trackerRepository.archiveCategory(categoryId);

      final reminderRows = await database.select(database.reminderRules).get();
      final deletedReminders = reminderRows.where(
        (rule) => rule.id == firstReminder.id || rule.id == secondReminder.id,
      );

      final childItems = (await database.select(database.trackerItems).get())
          .where((item) => item.id == firstItemId || item.id == secondItemId);

      final operations = await outboxDao.getPendingOperations();
      final reminderDeletes = operations.where(
        (operation) =>
            operation.recordTableName == SyncTableNames.reminderRules &&
            operation.operationType == SyncOperationTypes.delete,
      );

      expect(childItems, hasLength(2));
      expect(childItems.every((item) => item.deletedAt != null), isTrue);
      expect(childItems.every((item) => item.reminderEnabled == false), isTrue);

      expect(deletedReminders, hasLength(2));
      expect(
        deletedReminders.every(
          (rule) => !rule.isEnabled && rule.deletedAt != null,
        ),
        isTrue,
      );
      expect(reminderDeletes, hasLength(2));
      expect(
        rulesToCancel.map((rule) => rule.id),
        unorderedEquals([firstReminder.id, secondReminder.id]),
      );
    },
  );

  test('archived tracker item rejects creating a new reminder', () async {
    final category = (await trackerRepository.getCategories(
      TrackerSection.dailyAmal,
    )).first;

    final itemId = await trackerRepository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: 'Archived reminder target',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );

    await trackerRepository.archiveTrackerItem(itemId);
    await clearOutbox();

    await expectLater(
      reminderRepository.saveFixedTimeReminder(
        targetType: ReminderTargetType.trackerItem,
        targetId: itemId,
        title: 'Archived reminder target',
        hour: 8,
        minute: 30,
      ),
      throwsArgumentError,
    );

    final item = (await database.select(database.trackerItems).get())
        .singleWhere((row) => row.id == itemId);

    final rules = (await database.select(database.reminderRules).get()).where(
      (rule) =>
          rule.targetType == ReminderTargetType.trackerItem.value &&
          rule.targetId == itemId,
    );

    expect(item.deletedAt, isNotNull);
    expect(item.reminderEnabled, isFalse);
    expect(rules, isEmpty);
    expect(await outboxDao.getPendingOperations(), isEmpty);
  });

  test(
    'archived tracker item rejects creating a prayer-relative reminder',
    () async {
      final category = (await trackerRepository.getCategories(
        TrackerSection.dailyAmal,
      )).first;

      final itemId = await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: category.id,
        title: 'Archived prayer-relative target',
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );

      await trackerRepository.archiveTrackerItem(itemId);
      await clearOutbox();

      await expectLater(
        reminderRepository.savePrayerRelativeReminder(
          targetType: ReminderTargetType.trackerItem,
          targetId: itemId,
          title: 'Archived prayer-relative target',
          scheduleType: ReminderScheduleType.beforePrayerStart,
          anchorPrayer: PrayerName.fajr.value,
          anchorOffset: 10,
        ),
        throwsArgumentError,
      );

      final rules = (await database.select(database.reminderRules).get()).where(
        (rule) =>
            rule.targetType == ReminderTargetType.trackerItem.value &&
            rule.targetId == itemId,
      );

      expect(rules, isEmpty);
      expect(await outboxDao.getPendingOperations(), isEmpty);
    },
  );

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
    expect(rule.syncStatus, SyncStatus.pending.value);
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

class _ThrowingSyncOutboxWriter extends SyncOutboxWriter {
  const _ThrowingSyncOutboxWriter(super.outboxDao);

  @override
  Future<void> enqueueUpsert({
    required String tableName,
    required String recordRemoteId,
    required Map<String, dynamic> payloadJson,
    required int baseVersion,
  }) async {
    throw StateError('forced outbox failure');
  }

  @override
  Future<void> enqueueDelete({
    required String tableName,
    required String recordRemoteId,
    required int baseVersion,
    Map<String, dynamic>? payloadJson,
  }) async {
    throw StateError('forced outbox failure');
  }
}
