import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_ios_notifications.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_ios_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';

void main() {
  const fajr = 5 * 60;
  const durood = DhikrIntervalSettings(kind: DhikrIntervalKind.durood);
  const istighfar = DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar);

  group('dhikrOccurrenceMinutes', () {
    test('from Fajr, every interval, until the sleep time', () {
      final minutes = dhikrOccurrenceMinutes(durood, fajrMinute: fajr);
      // Defaults: every 30 minutes until 22:00.
      expect(minutes.first, 5 * 60 + 30);
      expect(minutes.last, 22 * 60);
      expect(minutes, hasLength(34));
    });

    test('a turned-off kind has none', () {
      expect(
        dhikrOccurrenceMinutes(
          durood.copyWith(enabled: false),
          fajrMinute: fajr,
        ),
        isEmpty,
      );
    });

    test('nothing within 10 minutes of a prayer start', () {
      final minutes = dhikrOccurrenceMinutes(
        durood,
        fajrMinute: fajr,
        prayerStartMinutes: const [12 * 60 + 5],
      );
      expect(minutes, isNot(contains(12 * 60)));
      expect(minutes, contains(11 * 60 + 30));
      expect(minutes, contains(12 * 60 + 30));
    });

    test('quiet slots are left out, their end is not', () {
      final minutes = dhikrOccurrenceMinutes(
        durood.copyWith(
          quietSlots: const [
            DhikrQuietSlot(startMinute: 13 * 60, endMinute: 15 * 60),
          ],
        ),
        fajrMinute: fajr,
      );
      expect(minutes, isNot(contains(13 * 60)));
      expect(minutes, isNot(contains(14 * 60 + 30)));
      expect(minutes, contains(12 * 60 + 30));
      expect(minutes, contains(15 * 60));
    });

    test('a sleep time after midnight runs into the next day', () {
      final minutes = dhikrOccurrenceMinutes(
        durood.copyWith(endMinute: 30),
        fajrMinute: fajr,
      );
      expect(minutes.last, 30);
      expect(minutes, contains(0));
      expect(minutes, contains(23 * 60 + 30));
    });
  });

  group('planDhikrIosSlots', () {
    test('kinds at the same minute ring as one', () {
      final slots = planDhikrIosSlots(
        [
          durood.copyWith(intervalMinutes: 60),
          istighfar.copyWith(intervalMinutes: 90),
        ],
        fajrMinute: fajr,
        limit: 100,
      );
      final at8 = slots.firstWhere((s) => s.minuteOfDay == 8 * 60);
      expect(at8.kinds, [
        DhikrIntervalKind.durood,
        DhikrIntervalKind.istighfar,
      ]);
      final at6 = slots.firstWhere((s) => s.minuteOfDay == 6 * 60);
      expect(at6.kinds, [DhikrIntervalKind.durood]);
      final at630 = slots.firstWhere((s) => s.minuteOfDay == 6 * 60 + 30);
      expect(at630.kinds, [DhikrIntervalKind.istighfar]);
    });

    test('a full day is thinned to the limit, first and last kept', () {
      final slots = planDhikrIosSlots(
        [durood, istighfar],
        fajrMinute: fajr,
        limit: 14,
      );
      expect(slots, hasLength(14));
      expect(slots.first.minuteOfDay, 5 * 60 + 30);
      expect(slots.last.minuteOfDay, 22 * 60);
      final minutes = [for (final s in slots) s.minuteOfDay];
      expect(minutes, [...minutes]..sort());
      // Spread out: no two neighbours closer than the interval, none
      // further apart than three of them.
      for (var i = 1; i < minutes.length; i++) {
        final gap = minutes[i] - minutes[i - 1];
        expect(gap, greaterThanOrEqualTo(30));
        expect(gap, lessThanOrEqualTo(90));
      }
    });

    test('a day that fits is kept whole, in day order', () {
      final slots = planDhikrIosSlots(
        [durood.copyWith(intervalMinutes: 180, endMinute: 30)],
        fajrMinute: fajr,
        limit: 14,
      );
      expect(
        [for (final s in slots) s.minuteOfDay],
        [8 * 60, 11 * 60, 14 * 60, 17 * 60, 20 * 60, 23 * 60],
      );
    });

    test('nothing is planned when every kind is off', () {
      expect(
        planDhikrIosSlots(
          [durood.copyWith(enabled: false), istighfar.copyWith(enabled: false)],
          fajrMinute: fajr,
          limit: 14,
        ),
        isEmpty,
      );
    });
  });

  group('payload', () {
    test('carries what a tap adds per kind', () {
      final payload = encodeDhikrIosPayload(
        const [DhikrIntervalKind.durood, DhikrIntervalKind.istighfar],
        const {DhikrIntervalKind.durood: 11, DhikrIntervalKind.istighfar: 33},
      );
      expect(dhikrIosAmountOf(payload, DhikrIntervalKind.durood), 11);
      expect(dhikrIosAmountOf(payload, DhikrIntervalKind.istighfar), 33);
      expect(dhikrIosAmountOf('other', DhikrIntervalKind.durood), isNull);
      expect(dhikrIosAmountOf(null, DhikrIntervalKind.durood), isNull);
    });

    test('a kind that is not in the notification adds nothing', () {
      final payload = encodeDhikrIosPayload(
        const [DhikrIntervalKind.durood],
        const {DhikrIntervalKind.durood: 11},
      );
      expect(dhikrIosAmountOf(payload, DhikrIntervalKind.istighfar), isNull);
    });

    test('a stored tap survives encoding', () {
      final tap = DhikrIosPendingTap(
        kind: DhikrIntervalKind.istighfar,
        amount: 7,
        at: DateTime(2026, 11, 11, 9, 30),
      );
      final back = DhikrIosPendingTap.tryDecode(tap.encode());
      expect(back?.kind, DhikrIntervalKind.istighfar);
      expect(back?.amount, 7);
      expect(back?.at, DateTime(2026, 11, 11, 9, 30));
      expect(DhikrIosPendingTap.tryDecode('nonsense'), isNull);
    });
  });
}
