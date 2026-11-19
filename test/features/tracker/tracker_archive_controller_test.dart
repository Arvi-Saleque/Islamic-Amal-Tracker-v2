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
        cancelPrayerRelativeReminder: (rule) async {
          events.add('cancel-prayer:${rule.id}');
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
        cancelPrayerRelativeReminder: (_) async => fail('fixed-time only'),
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
        cancelPrayerRelativeReminder: (_) async => fail('fixed-time only'),
      );

      await expectLater(
        controller.archiveTrackerItem('item-1'),
        throwsA(isA<StateError>()),
      );
      expect(attemptedRuleIds, ['rule-1', 'rule-2']);
    },
  );

  test(
    'prayer-relative reminders also cancel their rolling-window notifications',
    () async {
      final fixedRule = _rule('rule-fixed');
      final prayerRule = _rule(
        'rule-prayer',
        scheduleType: 'after_prayer_start',
      );
      final events = <String>[];

      final controller = TrackerArchiveController(
        archiveTrackerItem: (_) async => [fixedRule, prayerRule],
        archiveCategory: (_) async => const <ReminderRule>[],
        cancelReminder: (rule) async {
          events.add('cancel:${rule.id}');
        },
        cancelPrayerRelativeReminder: (rule) async {
          events.add('cancel-prayer:${rule.id}');
        },
      );

      await controller.archiveTrackerItem('item-1');

      expect(events, [
        'cancel:rule-fixed',
        'cancel:rule-prayer',
        'cancel-prayer:rule-prayer',
      ]);
    },
  );

  test(
    'a failed prayer-relative cancellation is reported after the rest ran',
    () async {
      final prayerRule = _rule(
        'rule-prayer',
        scheduleType: 'before_prayer_end',
      );
      final secondRule = _rule('rule-2');
      final events = <String>[];

      final controller = TrackerArchiveController(
        archiveTrackerItem: (_) async => [prayerRule, secondRule],
        archiveCategory: (_) async => const <ReminderRule>[],
        cancelReminder: (rule) async {
          events.add('cancel:${rule.id}');
        },
        cancelPrayerRelativeReminder: (rule) async {
          throw StateError('Prayer cancellation failed');
        },
      );

      await expectLater(
        controller.archiveTrackerItem('item-1'),
        throwsA(isA<StateError>()),
      );
      expect(events, ['cancel:rule-prayer', 'cancel:rule-2']);
    },
  );
}

ReminderRule _rule(String id, {String scheduleType = 'fixed_time'}) {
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
    scheduleType: scheduleType,
    tone: 'default',
    isEnabled: true,
    syncStatus: 'synced',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}
