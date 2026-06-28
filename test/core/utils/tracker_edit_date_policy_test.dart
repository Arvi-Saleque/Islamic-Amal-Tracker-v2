import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/tracker_edit_date_policy.dart';

void main() {
  group('TrackerEditDatePolicy', () {
    final now = DateTime(2026, 6, 27, 18, 30);

    test('allows today and the previous 6 calendar days', () {
      for (var offset = 0; offset < 7; offset++) {
        final date = DateTime(2026, 6, 27).subtract(Duration(days: offset));
        expect(
          TrackerEditDatePolicy.canEdit(date, now: now),
          isTrue,
          reason: 'Expected offset $offset to be editable.',
        );
      }
    });

    test('rejects future dates and dates older than the 7-day window', () {
      expect(
        TrackerEditDatePolicy.canEdit(DateTime(2026, 6, 28), now: now),
        isFalse,
      );
      expect(
        TrackerEditDatePolicy.canEdit(DateTime(2026, 6, 20), now: now),
        isFalse,
      );
    });

    test('returns seven dates from today to six days ago', () {
      final dates = TrackerEditDatePolicy.editableDates(now);

      expect(dates, hasLength(7));
      expect(dates.first, DateTime(2026, 6, 27));
      expect(dates.last, DateTime(2026, 6, 21));
    });

    test('throws when a write date is outside the editable window', () {
      expect(
        () => TrackerEditDatePolicy.requireEditable(
          DateTime(2026, 6, 20),
          now: now,
        ),
        throwsArgumentError,
      );
    });

    test('calculates the editable window across a month boundary', () {
      final boundaryNow = DateTime(2026, 3, 2, 18, 30);

      expect(
        TrackerEditDatePolicy.earliestEditableDate(boundaryNow),
        DateTime(2026, 2, 24),
      );

      expect(TrackerEditDatePolicy.editableDates(boundaryNow), <DateTime>[
        DateTime(2026, 3, 2),
        DateTime(2026, 3, 1),
        DateTime(2026, 2, 28),
        DateTime(2026, 2, 27),
        DateTime(2026, 2, 26),
        DateTime(2026, 2, 25),
        DateTime(2026, 2, 24),
      ]);
    });

    test('calculates the editable window across a year boundary', () {
      final boundaryNow = DateTime(2026, 1, 3, 23, 45);

      expect(
        TrackerEditDatePolicy.earliestEditableDate(boundaryNow),
        DateTime(2025, 12, 28),
      );

      expect(
        TrackerEditDatePolicy.canEdit(
          DateTime(2025, 12, 28, 23, 59),
          now: boundaryNow,
        ),
        isTrue,
      );

      expect(
        TrackerEditDatePolicy.canEdit(
          DateTime(2025, 12, 27, 23, 59),
          now: boundaryNow,
        ),
        isFalse,
      );
    });
  });
}
