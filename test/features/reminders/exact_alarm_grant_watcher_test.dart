import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';

/// Reminders scheduled without the exact-alarm permission stay inexact until
/// scheduled again, so everything is rescheduled once the permission flips
/// from denied to allowed — and only then.
void main() {
  late List<bool> answers;
  late int reschedules;
  bool? stored;

  ExactAlarmGrantWatcher watcher({bool persist = false}) =>
      ExactAlarmGrantWatcher(
        canScheduleExactAlarms: () async => answers.removeAt(0),
        rescheduleAll: () async => reschedules++,
        readLastKnown: persist ? () async => stored : null,
        writeLastKnown: persist ? (allowed) async => stored = allowed : null,
      );

  setUp(() {
    reschedules = 0;
    stored = null;
  });

  test('the first check only records the starting state', () async {
    answers = [false];
    expect(await watcher().check(), isFalse);

    answers = [true];
    expect(await watcher().check(), isFalse);
    expect(reschedules, 0);
  });

  test('denied then allowed reschedules once', () async {
    answers = [false, true, true];
    final w = watcher();

    expect(await w.check(), isFalse);
    expect(await w.check(), isTrue);
    expect(await w.check(), isFalse);
    expect(reschedules, 1);
  });

  test('allowed, revoked and allowed again reschedules again', () async {
    answers = [true, false, true];
    final w = watcher();

    for (var i = 0; i < 3; i++) {
      await w.check();
    }
    expect(reschedules, 1);
  });

  test(
    'a grant while the app was closed is noticed on the next start',
    () async {
      answers = [false];
      await watcher(persist: true).check();
      expect(stored, isFalse);

      // New app process: the stored value is the starting point.
      answers = [true];
      expect(await watcher(persist: true).check(), isTrue);
      expect(stored, isTrue);
      expect(reschedules, 1);
    },
  );
}
