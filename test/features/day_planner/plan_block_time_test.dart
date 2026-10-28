import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

const _today = PrayerMinutes(
  fajr: 4 * 60 + 50,
  sunrise: 6 * 60 + 5,
  dhuhr: 11 * 60 + 55,
  asr: 15 * 60 + 40,
  maghrib: 17 * 60 + 25,
  isha: 18 * 60 + 40,
);
const _tomorrow = PrayerMinutes(
  fajr: 4 * 60 + 51,
  sunrise: 6 * 60 + 6,
  dhuhr: 11 * 60 + 55,
  asr: 15 * 60 + 39,
  maghrib: 17 * 60 + 24,
  isha: 18 * 60 + 39,
);

PlanBlockSpan _span(PlanTimePoint start, PlanTimePoint end) =>
    resolvePlanBlockSpan(
      start: start,
      end: end,
      today: _today,
      tomorrow: _tomorrow,
    );

void main() {
  group('resolvePlanBlockSpan', () {
    test('fixed times', () {
      expect(
        _span(
          const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 9 * 60),
          const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 11 * 60),
        ),
        const PlanBlockSpan(540, 660),
      );
    });

    test('"Dhuhr + 20 until Asr" follows the prayer times', () {
      expect(
        _span(
          const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 20),
          const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 0),
        ),
        const PlanBlockSpan(11 * 60 + 75, 15 * 60 + 40),
      );
    });

    test('negative offset: 30 minutes before Fajr until Fajr', () {
      expect(
        _span(
          const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -30),
          const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 0),
        ),
        const PlanBlockSpan(4 * 60 + 20, 4 * 60 + 50),
      );
    });

    test('an end before the start runs into the next day', () {
      final sleep = _span(
        const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 23 * 60),
        const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -15),
      );
      expect(sleep, const PlanBlockSpan(23 * 60, 1440 + 4 * 60 + 36));
      expect(sleep.durationMinutes, 5 * 60 + 36);

      final night = _span(
        const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 22 * 60),
        const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 1 * 60),
      );
      expect(night, const PlanBlockSpan(22 * 60, 1440 + 60));
    });

    test('equal start and end is a whole day, not an empty block', () {
      final span = _span(
        const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
        const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
      );
      expect(span, const PlanBlockSpan(600, 2040));
    });
  });

  test('PrayerMinutes.fromDaily reads the clock times', () {
    final minutes = PrayerMinutes.fromDaily(
      DailyPrayerTimes(
        date: DateTime(2026, 10, 28),
        fajr: const TimeOfDay(hour: 4, minute: 50),
        sunrise: const TimeOfDay(hour: 6, minute: 5),
        dhuhr: const TimeOfDay(hour: 11, minute: 55),
        asr: const TimeOfDay(hour: 15, minute: 40),
        maghrib: const TimeOfDay(hour: 17, minute: 25),
        isha: const TimeOfDay(hour: 18, minute: 40),
        timezone: 'Asia/Dhaka',
        methodName: 'karachi',
      ),
    );
    expect(minutes.fajr, 290);
    expect(minutes.isha, 1120);
    expect(minutes.of(PlanAnchor.asr), 940);
  });

  group('PlanRepeat', () {
    test('weekdays and the stored mask', () {
      const repeat = PlanRepeat(weekdays: PlanRepeat.exceptFriday);
      expect(repeat.occursOn(DateTime(2026, 10, 30)), isFalse); // Friday
      expect(repeat.occursOn(DateTime(2026, 10, 31)), isTrue); // Saturday
      expect(repeat.mask, 0x6F);
      expect(PlanRepeat.weekdaysFromMask(repeat.mask), PlanRepeat.exceptFriday);
      expect(const PlanRepeat().mask, 0x7F);
    });

    test('a one-off block occurs only on its date', () {
      final repeat = PlanRepeat(onDate: DateTime(2026, 11, 2));
      expect(repeat.occursOn(DateTime(2026, 11, 2)), isTrue);
      expect(repeat.occursOn(DateTime(2026, 11, 9)), isFalse);
    });
  });

  group('prayer spots', () {
    test('Friday Dhuhr is Jumu\'ah and longer', () {
      final friday = prayerSpotsFor(_today, isFriday: true);
      expect(friday.map((s) => s.prayer), [
        'fajr',
        'jumuah',
        'asr',
        'maghrib',
        'isha',
      ]);
      expect(friday[1].span.durationMinutes, 60);
      expect(prayerSpotsFor(_today, isFriday: false)[1].prayer, 'dhuhr');
    });

    test('a block running into a prayer is reported', () {
      final spots = prayerSpotsFor(_today, isFriday: false);
      expect(prayersOverlapping(const PlanBlockSpan(15 * 60, 16 * 60), spots), [
        'asr',
      ]);
      // Ending right when Asr starts is fine.
      expect(
        prayersOverlapping(const PlanBlockSpan(14 * 60, 15 * 60 + 40), spots),
        isEmpty,
      );
    });
  });
}
