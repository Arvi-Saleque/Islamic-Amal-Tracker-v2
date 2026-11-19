import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';

/// A daily/weekly plugin notification is scheduled once and keeps the first
/// occurrence in its payload; events must land on the day they happened.
void main() {
  ReminderOccurrenceMetadata meta(DateTime first, {String? repeat}) =>
      ReminderOccurrenceMetadata(
        ruleId: 'rule',
        occurrenceId: reminderOccurrenceId('rule', first),
        scheduledTriggerMillis: first.millisecondsSinceEpoch,
        deliveryMode: 'gentle_beep',
        scheduleType: 'fixed_time',
        targetType: 'custom',
        targetId: 't',
        notificationId: 42,
        repeat: repeat,
      );

  final first = DateTime(2026, 10, 1, 5, 30);

  test('daily: the latest repeat at or before the event', () {
    final m = meta(first, repeat: reminderRepeatDaily);
    final at = DateTime(2026, 10, 5, 5, 31);
    final rebased = m.forLatestRepeatAtOrBefore(at);
    final expected = DateTime(2026, 10, 5, 5, 30);
    expect(rebased.scheduledTrigger, expected);
    expect(rebased.occurrenceId, reminderOccurrenceId('rule', expected));
    expect(rebased.repeat, reminderRepeatDaily);
    expect(rebased.notificationId, 42);
  });

  test('daily: opened before today\'s time counts for yesterday', () {
    final m = meta(first, repeat: reminderRepeatDaily);
    final rebased = m.forLatestRepeatAtOrBefore(DateTime(2026, 10, 5, 5, 0));
    expect(rebased.scheduledTrigger, DateTime(2026, 10, 4, 5, 30));
  });

  test('weekly: steps whole weeks', () {
    final m = meta(first, repeat: reminderRepeatWeekly);
    final rebased = m.forLatestRepeatAtOrBefore(DateTime(2026, 10, 20, 9));
    expect(rebased.scheduledTrigger, DateTime(2026, 10, 15, 5, 30));
  });

  test('before or at the first occurrence nothing changes', () {
    final m = meta(first, repeat: reminderRepeatDaily);
    expect(m.forLatestRepeatAtOrBefore(first), same(m));
    expect(
      m.forLatestRepeatAtOrBefore(first.subtract(const Duration(hours: 1))),
      same(m),
    );
  });

  test('single occurrences are not touched', () {
    final m = meta(first);
    expect(m.forLatestRepeatAtOrBefore(DateTime(2026, 12, 1)), same(m));
  });

  test('repeat survives the payload round trip', () {
    final m = meta(first, repeat: reminderRepeatWeekly);
    final decoded = ReminderOccurrenceMetadata.tryDecodePayload(
      m.encodePayload(),
    );
    expect(decoded?.repeat, reminderRepeatWeekly);
    expect(
      ReminderOccurrenceMetadata.tryDecodePayload(
        meta(first).encodePayload(),
      )?.repeat,
      isNull,
    );
  });
}
