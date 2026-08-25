import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/controllers/tracker_archive_controller.dart';

void main() {
  test(
    'item archive cancels every reminder returned by the repository',
    () async {
      final firstRule = _rule('rule-1');
      final secondRule = _rule('rule-2');
      final events = <String>[];

      final controller = TrackerArchiveController(
        archiveTrackerItem: (id) async {
          events.add('archive-item:$id');
          return [firstRule, secondRule];
        },
        archiveCategory: (_) async => const <ReminderRule>[],
        cancelReminder: (rule) async {
          events.add('cancel:${rule.id}');
        },
      );

      await controller.archiveTrackerItem('item-1');

      expect(events, ['archive-item:item-1', 'cancel:rule-1', 'cancel:rule-2']);
    },
  );

  test(
    'category archive cancels reminders for all archived children',
    () async {
      final firstRule = _rule('rule-1');
      final secondRule = _rule('rule-2');
      final cancelledRuleIds = <String>[];

      final controller = TrackerArchiveController(
        archiveTrackerItem: (_) async => const <ReminderRule>[],
        archiveCategory: (id) async {
          expect(id, 'category-1');
          return [firstRule, secondRule];
        },
        cancelReminder: (rule) async {
          cancelledRuleIds.add(rule.id);
        },
      );

      await controller.archiveCategory('category-1');

      expect(cancelledRuleIds, ['rule-1', 'rule-2']);
    },
  );

  test(
    'cancellation continues after one failure and reports the failure',
    () async {
      final firstRule = _rule('rule-1');
      final secondRule = _rule('rule-2');
      final attemptedRuleIds = <String>[];

      final controller = TrackerArchiveController(
        archiveTrackerItem: (_) async => [firstRule, secondRule],
        archiveCategory: (_) async => const <ReminderRule>[],
        cancelReminder: (rule) async {
          attemptedRuleIds.add(rule.id);
          if (rule.id == firstRule.id) {
            throw StateError('Cancellation failed');
          }
        },
      );

      await expectLater(
        controller.archiveTrackerItem('item-1'),
        throwsA(isA<StateError>()),
      );
      expect(attemptedRuleIds, ['rule-1', 'rule-2']);
    },
  );
}

ReminderRule _rule(String id) {
  final now = DateTime.utc(2026, 8, 26);
  return ReminderRule(
    id: id,
    remoteId: id,
    targetType: 'tracker_item',
    targetId: 'item-1',
    title: id,
    isCore: false,
    canDisable: true,
    deliveryMode: 'standard',
    snoozePolicy: 'enabled',
    vibrationEnabled: true,
    scheduleType: 'fixed_time',
    tone: 'default',
    isEnabled: true,
    syncStatus: 'synced',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}
