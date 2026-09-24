import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_date_utils.dart';

void main() {
  group('AppDateUtils.addCalendarDays', () {
    test('preserves wall-clock components across month and year rollover', () {
      final result = AppDateUtils.addCalendarDays(
        DateTime(2025, 12, 31, 23, 45, 12, 345, 678),
        1,
      );

      expect(result, DateTime(2026, 1, 1, 23, 45, 12, 345, 678));
    });

    test('preserves UTC and supports moving backwards', () {
      final result = AppDateUtils.addCalendarDays(
        DateTime.utc(2026, 1, 1, 6, 30),
        -1,
      );

      expect(result, DateTime.utc(2025, 12, 31, 6, 30));
      expect(result.isUtc, isTrue);
    });
  });

  group('AppDateUtils.consecutiveCalendarMonths', () {
    test('returns empty list for zero or negative count', () {
      final baseDate = DateTime(2023, 1, 1);
      expect(AppDateUtils.consecutiveCalendarMonths(baseDate, 0), isEmpty);
      expect(AppDateUtils.consecutiveCalendarMonths(baseDate, -5), isEmpty);
    });

    test('sequence beginning on January 31', () {
      final baseDate = DateTime(2023, 1, 31);
      final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 3);

      expect(result.length, 3);
      expect(result[0], (2023, 1));
      expect(result[1], (2023, 2));
      expect(result[2], (2023, 3));
    });

    test('sequence beginning on February 28', () {
      final baseDate = DateTime(2023, 2, 28);
      final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 3);

      expect(result.length, 3);
      expect(result[0], (2023, 2));
      expect(result[1], (2023, 3));
      expect(result[2], (2023, 4));
    });

    test('sequence beginning on February 29 in a leap year', () {
      final baseDate = DateTime(2024, 2, 29);
      final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 3);

      expect(result.length, 3);
      expect(result[0], (2024, 2));
      expect(result[1], (2024, 3));
      expect(result[2], (2024, 4));
    });

    test('sequence beginning on March 31', () {
      final baseDate = DateTime(2023, 3, 31);
      final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 3);

      expect(result.length, 3);
      expect(result[0], (2023, 3));
      expect(result[1], (2023, 4));
      expect(result[2], (2023, 5));
    });

    test(
      'sequence beginning on December 31 correctly transitions to January of the next year',
      () {
        final baseDate = DateTime(2023, 12, 31);
        final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 3);

        expect(result.length, 3);
        expect(result[0], (2023, 12));
        expect(result[1], (2024, 1));
        expect(result[2], (2024, 2));
      },
    );

    test(
      'verifies every calendar month is consecutive, no month is skipped or duplicated',
      () {
        final baseDate = DateTime(2023, 8, 15);
        final result = AppDateUtils.consecutiveCalendarMonths(baseDate, 12);

        expect(result.length, 12);

        for (int i = 0; i < result.length - 1; i++) {
          final current = result[i];
          final next = result[i + 1];

          if (current.$2 == 12) {
            expect(next.$2, 1);
            expect(next.$1, current.$1 + 1);
          } else {
            expect(next.$2, current.$2 + 1);
            expect(next.$1, current.$1);
          }
        }
      },
    );
  });
}
