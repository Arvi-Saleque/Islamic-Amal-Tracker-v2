import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_date_formatter.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/hijri_calendar.dart';
import 'package:islamic_amal_tracker_v2/src/shared/providers/hijri_offset_provider.dart';

void main() {
  group('HijriCalendar.fromGregorian', () {
    test('matches Umm al-Qura with no offset', () {
      expect(
        HijriCalendar.fromGregorian(DateTime(2026, 11, 23), offsetDays: 0),
        (1448, 6, 13),
      );
      expect(HijriCalendar.fromGregorian(DateTime(2025, 3, 1), offsetDays: 0), (
        1446,
        9,
        1,
      ));
    });

    // Dates announced by Bangladesh's national moon-sighting committee.
    test('Bangladesh (-1) gives the locally announced dates', () {
      const bd = -1;
      // 23 Nov 2026: 12 Jumada al-Thani 1448 (month began 12 Nov).
      expect(
        HijriCalendar.fromGregorian(DateTime(2026, 11, 23), offsetDays: bd),
        (1448, 6, 12),
      );
      expect(
        HijriCalendar.fromGregorian(DateTime(2026, 11, 12), offsetDays: bd),
        (1448, 6, 1),
      );
      // Ashura 1448 was on 26 Jun 2026 in Bangladesh.
      expect(
        HijriCalendar.fromGregorian(DateTime(2026, 6, 26), offsetDays: bd),
        (1448, 1, 10),
      );
      // Ramadan 1446 began on 2 Mar 2025 in Bangladesh.
      expect(
        HijriCalendar.fromGregorian(DateTime(2025, 3, 2), offsetDays: bd),
        (1446, 9, 1),
      );
    });

    test('ignores the time of day', () {
      expect(
        HijriCalendar.fromGregorian(
          DateTime(2026, 11, 23, 23, 59),
          offsetDays: -1,
        ),
        HijriCalendar.fromGregorian(DateTime(2026, 11, 23), offsetDays: -1),
      );
    });

    test('every day in the table follows the one before it', () {
      var previous = HijriCalendar.fromGregorian(
        DateTime(1979, 11, 21),
        offsetDays: 0,
      );
      expect(previous, (1400, 1, 1));
      for (
        var date = DateTime(1979, 11, 22);
        date.isBefore(DateTime(2077, 11, 17));
        date = DateTime(date.year, date.month, date.day + 1)
      ) {
        final current = HijriCalendar.fromGregorian(date, offsetDays: 0);
        final (py, pm, pd) = previous;
        final (cy, cm, cd) = current;
        if (cd == 1) {
          expect(pd, inInclusiveRange(29, 30), reason: '$date');
          expect(
            (cy, cm),
            pm == 12 ? (py + 1, 1) : (py, pm + 1),
            reason: '$date',
          );
        } else {
          expect((cy, cm, cd), (py, pm, pd + 1), reason: '$date');
        }
        previous = current;
      }
    });

    test('falls back to the tabular calendar outside the table', () {
      expect(HijriCalendar.fromGregorian(DateTime(1970, 1, 1), offsetDays: 0), (
        1389,
        10,
        22,
      ));
    });

    test('AppDateFormatter uses the current offset by default', () {
      final saved = HijriCalendar.currentOffset;
      addTearDown(() => HijriCalendar.currentOffset = saved);
      HijriCalendar.currentOffset = -1;
      expect(AppDateFormatter.gregorianToHijri(DateTime(2026, 11, 23)), (
        1448,
        6,
        12,
      ));
      HijriCalendar.currentOffset = 0;
      expect(AppDateFormatter.gregorianToHijri(DateTime(2026, 11, 23)), (
        1448,
        6,
        13,
      ));
    });
  });

  group('the Hijri day starts at Maghrib', () {
    final maghrib = DateTime(2026, 11, 23, 17, 13);

    test('before Maghrib it is the civil day', () {
      expect(
        hijriCivilDay(DateTime(2026, 11, 23, 17, 12), maghrib),
        DateTime(2026, 11, 23),
      );
    });

    test('from Maghrib on it is the next day', () {
      final day = hijriCivilDay(DateTime(2026, 11, 23, 17, 13), maghrib);
      expect(day, DateTime(2026, 11, 24));
      expect(
        HijriCalendar.fromGregorian(day, offsetDays: -1),
        (1448, 6, 13),
      );
      expect(
        hijriCivilDay(DateTime(2026, 11, 23, 23, 59), maghrib),
        DateTime(2026, 11, 24),
      );
    });

    test('without prayer times it changes at midnight', () {
      expect(
        hijriCivilDay(DateTime(2026, 11, 23, 22), null),
        DateTime(2026, 11, 23),
      );
    });

    test('the last day of a month rolls into the next month', () {
      expect(
        hijriCivilDay(
          DateTime(2026, 12, 31, 18),
          DateTime(2026, 12, 31, 17, 20),
        ),
        DateTime(2027, 1, 1),
      );
    });
  });

  group('HijriCalendar offsets', () {
    test('South Asian zones are one day behind Umm al-Qura', () {
      for (final zone in [
        'Asia/Dhaka',
        'Asia/Kolkata',
        'Asia/Calcutta',
        'Asia/Karachi',
        'Asia/Kathmandu',
        'Asia/Colombo',
      ]) {
        expect(HijriCalendar.autoOffsetForTimeZone(zone), -1, reason: zone);
      }
      for (final zone in ['Asia/Riyadh', 'Europe/London', 'Asia/Dubai']) {
        expect(HijriCalendar.autoOffsetForTimeZone(zone), 0, reason: zone);
      }
    });

    test('without a zone name the UTC offset decides', () {
      expect(
        HijriCalendar.autoOffsetForTimeZone(
          null,
          utcOffset: const Duration(hours: 6),
        ),
        -1,
      );
      expect(
        HijriCalendar.autoOffsetForTimeZone(
          '',
          utcOffset: const Duration(hours: 5, minutes: 30),
        ),
        -1,
      );
      expect(
        HijriCalendar.autoOffsetForTimeZone(
          null,
          utcOffset: const Duration(hours: 3),
        ),
        0,
      );
    });

    test('the user adjustment is added and clamped', () {
      expect(HijriCalendar.offsetFor(timeZone: 'Asia/Dhaka'), -1);
      expect(HijriCalendar.offsetFor(timeZone: 'Asia/Dhaka', adjustment: 1), 0);
      expect(
        HijriCalendar.offsetFor(timeZone: 'Asia/Riyadh', adjustment: 9),
        2,
      );
      expect(HijriCalendar.parseAdjustment('-1'), -1);
      expect(HijriCalendar.parseAdjustment('-7'), -2);
      expect(HijriCalendar.parseAdjustment('x'), 0);
      expect(HijriCalendar.parseAdjustment(null), 0);
    });
  });
}
