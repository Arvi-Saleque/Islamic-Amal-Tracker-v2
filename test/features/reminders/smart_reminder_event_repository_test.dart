import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/smart_reminder_event_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  late AppDatabase database;
  late SmartReminderEventRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = SmartReminderEventRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('records scheduled reminder and lifecycle timestamps', () async {
    final scheduledFor = DateTime(2026, 5, 16, 6);
    final firedAt = scheduledFor.add(const Duration(minutes: 1));
    final openedAt = scheduledFor.add(const Duration(minutes: 2));
    final completedAt = openedAt.add(const Duration(minutes: 8));

    final id = await repository.recordScheduled(
      id: 'reminder_1',
      userId: 'user_1',
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      reminderType: SmartReminderType.fixedTime,
      scheduledFor: scheduledFor,
      relatedPrayer: 'fajr',
      routineSlot: SmartRoutineSlot.afterFajr,
      sourceVersion: 'reminder_engine_v1',
    );
    final didFire = await repository.markFired(id, firedAt: firedAt);
    final didOpen = await repository.markOpened(id, openedAt: openedAt);
    final didComplete = await repository.markCompletedAfter(id, completedAt);

    final event = await database
        .select(database.smartReminderEvents)
        .getSingle();

    expect(id, 'reminder_1');
    expect(didFire, isTrue);
    expect(didOpen, isTrue);
    expect(didComplete, isTrue);
    expect(event.firedAt, firedAt);
    expect(event.openedAt, openedAt);
    expect(event.completedAfterAt, completedAt);
    expect(event.completedWithinMinutes, 8);
    expect(event.actionTaken, SmartReminderActionTaken.completed.value);
    expect(event.syncStatus, SyncStatus.pendingCreate.value);
  });

  test(
    'queries reminder history and calculates adaptive reminder analytics',
    () async {
      await _insertReminder(
        repository,
        id: 'completed_morning',
        scheduledFor: DateTime(2026, 5, 14, 6),
        reminderType: SmartReminderType.fixedTime,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        userId: 'user_1',
        effectivenessScore: 0.9,
      );
      await repository.markFired(
        'completed_morning',
        firedAt: DateTime(2026, 5, 14, 6, 1),
      );
      await repository.markOpened(
        'completed_morning',
        openedAt: DateTime(2026, 5, 14, 6, 2),
      );
      await repository.markCompletedAfter(
        'completed_morning',
        DateTime(2026, 5, 14, 6, 12),
      );
      await _insertReminder(
        repository,
        id: 'ignored_afternoon',
        scheduledFor: DateTime(2026, 5, 15, 14),
        reminderType: SmartReminderType.fixedTime,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        userId: 'user_1',
        effectivenessScore: 0.1,
      );
      await repository.markFired(
        'ignored_afternoon',
        firedAt: DateTime(2026, 5, 15, 14, 1),
      );
      await _insertReminder(
        repository,
        id: 'snoozed_prayer',
        scheduledFor: DateTime(2026, 5, 16, 12),
        reminderType: SmartReminderType.prayerRelative,
        targetType: SmartItemType.prayer,
        targetId: 'dhuhr',
        userId: 'user_1',
      );
      await repository.markSnoozed(
        'snoozed_prayer',
        snoozedAt: DateTime(2026, 5, 16, 12, 1),
      );
      await _insertReminder(
        repository,
        id: 'dismissed_recovery',
        scheduledFor: DateTime(2026, 5, 16, 21),
        reminderType: SmartReminderType.habitRecovery,
        targetType: SmartItemType.dhikr,
        targetId: 'dhikr_1',
        userId: 'user_1',
      );
      await repository.markDismissed(
        'dismissed_recovery',
        dismissedAt: DateTime(2026, 5, 16, 21, 1),
      );
      await _insertReminder(
        repository,
        id: 'other_user',
        scheduledFor: DateTime(2026, 5, 16, 8),
        reminderType: SmartReminderType.fixedTime,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        userId: 'user_2',
      );

      final range = await repository.getEventsForDateRange(
        startDate: DateTime(2026, 5, 15),
        endDate: DateTime(2026, 5, 16),
        userId: 'user_1',
      );
      final effectiveness = await repository.getEffectivenessByType(
        startDate: DateTime(2026, 5, 14),
        endDate: DateTime(2026, 5, 16),
        userId: 'user_1',
      );
      final ignored = await repository.getIgnoredReminderPatterns(
        startDate: DateTime(2026, 5, 14),
        endDate: DateTime(2026, 5, 16),
        userId: 'user_1',
      );
      final bestWindows = await repository.getBestReminderWindowsForTarget(
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        startDate: DateTime(2026, 5, 14),
        endDate: DateTime(2026, 5, 16),
        userId: 'user_1',
      );

      expect(range.map((event) => event.id), [
        'dismissed_recovery',
        'snoozed_prayer',
        'ignored_afternoon',
      ]);

      final fixedTime = effectiveness.singleWhere(
        (stats) => stats.reminderType == SmartReminderType.fixedTime.value,
      );
      expect(fixedTime.scheduledCount, 2);
      expect(fixedTime.firedCount, 2);
      expect(fixedTime.openedCount, 1);
      expect(fixedTime.completedCount, 1);
      expect(fixedTime.ignoredCount, 1);
      expect(fixedTime.averageEffectiveness, closeTo(0.5, 0.001));
      expect(
        effectiveness
            .singleWhere(
              (stats) =>
                  stats.reminderType == SmartReminderType.prayerRelative.value,
            )
            .snoozedCount,
        1,
      );
      expect(
        effectiveness
            .singleWhere(
              (stats) =>
                  stats.reminderType == SmartReminderType.habitRecovery.value,
            )
            .dismissedCount,
        1,
      );

      expect(ignored, hasLength(1));
      expect(ignored.single.reminderType, SmartReminderType.fixedTime.value);
      expect(ignored.single.ignoredCount, 1);

      expect(bestWindows, hasLength(2));
      expect(bestWindows.first.completedCount, 1);
      expect(bestWindows.first.completionRate, 1);
      expect(bestWindows.last.completedCount, 0);
      expect(bestWindows.last.completionRate, 0);
    },
  );

  test('lifecycle updates return false for missing reminders', () async {
    expect(await repository.markFired('missing'), isFalse);
    expect(await repository.markOpened('missing'), isFalse);
    expect(await repository.markSnoozed('missing'), isFalse);
    expect(await repository.markDismissed('missing'), isFalse);
    expect(
      await repository.markCompletedAfter('missing', DateTime(2026, 5, 16)),
      isFalse,
    );
  });

  test(
    'records duplicate native lifecycle events idempotently by occurrence',
    () async {
      final scheduledFor = DateTime(2026, 6, 1, 13, 15);
      final firedAt = scheduledFor.add(const Duration(seconds: 2));

      for (var attempt = 0; attempt < 2; attempt++) {
        await repository.recordLifecycle(
          occurrenceId: 'rule_1:${scheduledFor.millisecondsSinceEpoch}',
          reminderRuleId: 'rule_1',
          targetType: SmartItemType.reminder,
          targetId: 'target_1',
          reminderType: SmartReminderType.fixedTime,
          scheduledFor: scheduledFor,
          lifecycleType: ReminderLifecycleType.fired,
          eventAt: firedAt,
        );
      }

      final events = await database.select(database.smartReminderEvents).get();
      expect(events, hasLength(1));
      expect(events.single.firedAt, firedAt);
    },
  );
}

Future<void> _insertReminder(
  SmartReminderEventRepository repository, {
  required String id,
  required DateTime scheduledFor,
  required SmartReminderType reminderType,
  required SmartItemType targetType,
  required String targetId,
  required String userId,
  double? effectivenessScore,
}) {
  return repository.recordScheduled(
    id: id,
    scheduledFor: scheduledFor,
    reminderType: reminderType,
    targetType: targetType,
    targetId: targetId,
    userId: userId,
    effectivenessScore: effectivenessScore,
  );
}
