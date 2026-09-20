import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';

void main() {
  group('prayer notification reschedule outcome', () {
    test('reports a complete prayer window', () async {
      final outcome = await runPrayerWindowReschedule(
        () async => const PrayerWindowScheduleResult(
          attemptedDays: 7,
          scheduledDays: 7,
          failedDays: [],
        ),
      );

      expect(outcome.isComplete, isTrue);
      expect(outcome.hasPartialFailure, isFalse);
      expect(outcome.error, isNull);
    });

    test('reports an incomplete prayer window as partial failure', () async {
      final failedDay = DateTime(2026, 8, 27);
      final outcome = await runPrayerWindowReschedule(
        () async => PrayerWindowScheduleResult(
          attemptedDays: 7,
          scheduledDays: 6,
          failedDays: [failedDay],
        ),
      );

      expect(outcome.isComplete, isFalse);
      expect(outcome.hasPartialFailure, isTrue);
      expect(outcome.windowResult?.failedDays, [failedDay]);
      expect(outcome.error, isNull);
    });

    test('captures a thrown prayer-window failure', () async {
      final failure = StateError('scheduler unavailable');
      final outcome = await runPrayerWindowReschedule(() async {
        throw failure;
      });

      expect(outcome.hasPartialFailure, isTrue);
      expect(outcome.error, same(failure));
    });

    test('captures a thrown single-rule reschedule failure', () async {
      final failure = StateError('native scheduling failed');
      final outcome = await runPrayerRescheduleAction(() async {
        throw failure;
      });

      expect(outcome.hasPartialFailure, isTrue);
      expect(outcome.error, same(failure));
    });
  });
}
