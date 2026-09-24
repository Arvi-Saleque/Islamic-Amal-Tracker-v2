import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_schedule_time_resolver.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  tz_data.initializeTimeZones();
  final newYork = tz.getLocation('America/New_York');

  group('nextReminderWallClockTime', () {
    test('keeps the selected hour across the spring DST transition', () {
      final now = tz.TZDateTime(newYork, 2026, 3, 7, 10);

      final result = nextReminderWallClockTime(
        location: newYork,
        now: now,
        hour: 9,
        minute: 30,
      );

      expect((result.year, result.month, result.day), (2026, 3, 8));
      expect((result.hour, result.minute), (9, 30));
      expect(result.timeZoneOffset, const Duration(hours: -4));
    });

    test('keeps the selected hour across the fall DST transition', () {
      final now = tz.TZDateTime(newYork, 2026, 10, 31, 10);

      final result = nextReminderWallClockTime(
        location: newYork,
        now: now,
        hour: 9,
        minute: 30,
      );

      expect((result.year, result.month, result.day), (2026, 11, 1));
      expect((result.hour, result.minute), (9, 30));
      expect(result.timeZoneOffset, const Duration(hours: -5));
    });
  });

  group('nextFixedReminderOccurrences', () {
    test('uses consecutive calendar dates across spring DST', () {
      final results = nextFixedReminderOccurrences(
        location: newYork,
        now: tz.TZDateTime(newYork, 2026, 3, 6, 12),
        hour: 9,
        minute: 15,
        weekdays: const {},
        maxOccurrences: 4,
      );

      expect(results.map((date) => (date.month, date.day)).toList(), [
        (3, 7),
        (3, 8),
        (3, 9),
        (3, 10),
      ]);
      expect(
        results.every((date) => date.hour == 9 && date.minute == 15),
        isTrue,
      );
      expect(results[1].difference(results[0]), const Duration(hours: 23));
    });

    test('uses consecutive calendar dates across fall DST', () {
      final results = nextFixedReminderOccurrences(
        location: newYork,
        now: tz.TZDateTime(newYork, 2026, 10, 30, 12),
        hour: 9,
        minute: 15,
        weekdays: const {},
        maxOccurrences: 4,
      );

      expect(results.map((date) => (date.month, date.day)).toList(), [
        (10, 31),
        (11, 1),
        (11, 2),
        (11, 3),
      ]);
      expect(
        results.every((date) => date.hour == 9 && date.minute == 15),
        isTrue,
      );
      expect(results[1].difference(results[0]), const Duration(hours: 25));
    });

    test('honors selected weekdays without changing the wall-clock time', () {
      final results = nextFixedReminderOccurrences(
        location: newYork,
        now: tz.TZDateTime(newYork, 2026, 3, 6, 12),
        hour: 9,
        minute: 15,
        weekdays: const {DateTime.sunday},
        maxOccurrences: 2,
      );

      expect(
        results.map((date) => (date.month, date.day, date.weekday)).toList(),
        [(3, 8, DateTime.sunday), (3, 15, DateTime.sunday)],
      );
      expect(
        results.every((date) => date.hour == 9 && date.minute == 15),
        isTrue,
      );
    });

    test('returns no occurrences when the requested count is zero', () {
      expect(
        nextFixedReminderOccurrences(
          location: newYork,
          now: tz.TZDateTime(newYork, 2026, 3, 6, 12),
          hour: 9,
          minute: 15,
          weekdays: const {},
          maxOccurrences: 0,
        ),
        isEmpty,
      );
    });
  });
}
