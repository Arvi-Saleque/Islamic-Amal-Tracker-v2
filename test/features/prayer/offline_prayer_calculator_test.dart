import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/offline_prayer_calculator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

const _dhakaLat = 23.8103;
const _dhakaLng = 90.4125;
const _dhakaOffset = Duration(hours: 6);

int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

int _parse(String hhmm) {
  final parts = hhmm.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

DailyPrayerTimes _dhaka(
  DateTime date, {
  PrayerTimeOffsets offsets = PrayerTimeOffsets.none,
  PrayerCalculationMethod method = PrayerCalculationMethod.karachi,
}) {
  return OfflinePrayerCalculator.calculateTimes(
    date: date,
    latitude: _dhakaLat,
    longitude: _dhakaLng,
    method: method,
    madhab: PrayerMadhab.hanafi,
    highLatitudeRule: HighLatitudeRule.angleBased,
    offsets: offsets,
    utcOffset: _dhakaOffset,
  );
}

void main() {
  group('OfflinePrayerCalculator', () {
    test('matches the adhan reference for Dhaka without offsets', () {
      // Reference values computed with adhan-js 4.4.3 (same algorithm),
      // Karachi 18°/18°, Hanafi Asr, Dhaka, 14 Oct 2026.
      final t = _dhaka(DateTime(2026, 10, 14));
      expect(_minutes(t.fajr), _parse('04:40'));
      expect(_minutes(t.sunrise), _parse('05:55'));
      expect(_minutes(t.dhuhr), _parse('11:45'));
      expect(_minutes(t.asr), _parse('15:55'));
      expect(_minutes(t.maghrib), _parse('17:33'));
      expect(_minutes(t.isha), _parse('18:49'));
      // An explicit UTC offset carries no zone name.
      expect(t.timezone, isEmpty);
      expect(t.date, DateTime(2026, 10, 14));
    });

    // Islamic Foundation Bangladesh permanent timetable, Dhaka, Oct 2026
    // (as republished on kivabe.com/namaz): fajr, sunrise, dhuhr, asr,
    // maghrib, isha.
    const ifbDhakaOctober = <String, List<String>>{
      '2026-10-01': ['04:37', '05:49', '11:51', '16:06', '17:49', '19:02'],
      '2026-10-07': ['04:39', '05:51', '11:50', '16:01', '17:43', '18:56'],
      '2026-10-14': ['04:42', '05:54', '11:48', '15:55', '17:37', '18:50'],
      '2026-10-15': ['04:42', '05:55', '11:48', '15:55', '17:36', '18:49'],
      '2026-10-21': ['04:45', '05:58', '11:46', '15:50', '17:30', '18:45'],
      '2026-10-30': ['04:48', '06:03', '11:45', '15:44', '17:24', '18:39'],
      '2026-10-31': ['04:49', '06:04', '11:45', '15:44', '17:24', '18:38'],
    };

    test('Bangladesh preset stays within one minute of the IFB timetable '
        'and never starts a prayer before it', () {
      for (final entry in ifbDhakaOctober.entries) {
        final date = DateTime.parse(entry.key);
        final t = _dhaka(date, offsets: PrayerTimeOffsets.bangladesh);
        final expected = entry.value.map(_parse).toList();
        final actual = [
          _minutes(t.fajr),
          _minutes(t.sunrise),
          _minutes(t.dhuhr),
          _minutes(t.asr),
          _minutes(t.maghrib),
          _minutes(t.isha),
        ];
        const names = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
        for (var i = 0; i < names.length; i++) {
          final diff = actual[i] - expected[i];
          expect(
            diff.abs(),
            lessThanOrEqualTo(1),
            reason: '${entry.key} ${names[i]} differs by $diff min',
          );
          if (names[i] == 'sunrise') {
            // Sunrise ends Fajr, so it must never be later than published.
            expect(diff, lessThanOrEqualTo(0), reason: '${entry.key} sunrise');
          } else {
            expect(
              diff,
              greaterThanOrEqualTo(0),
              reason: '${entry.key} ${names[i]} starts before IFB time',
            );
          }
        }
      }
    });

    test('offsets shift each time by exactly the configured minutes', () {
      final date = DateTime(2026, 6, 21);
      final base = _dhaka(date);
      final shifted = _dhaka(
        date,
        offsets: const PrayerTimeOffsets(
          fajr: 1,
          sunrise: -2,
          dhuhr: 3,
          asr: 4,
          maghrib: 5,
          isha: -6,
        ),
      );
      expect(_minutes(shifted.fajr) - _minutes(base.fajr), 1);
      expect(_minutes(shifted.sunrise) - _minutes(base.sunrise), -2);
      expect(_minutes(shifted.dhuhr) - _minutes(base.dhuhr), 3);
      expect(_minutes(shifted.asr) - _minutes(base.asr), 4);
      expect(_minutes(shifted.maghrib) - _minutes(base.maghrib), 5);
      expect(_minutes(shifted.isha) - _minutes(base.isha), -6);
    });

    test('Muslim World League gives an earlier Isha than Karachi', () {
      final date = DateTime(2026, 10, 14);
      final karachi = _dhaka(date);
      final mwl = _dhaka(
        date,
        method: PrayerCalculationMethod.muslimWorldLeague,
      );
      expect(_minutes(karachi.isha) - _minutes(mwl.isha), 5);
      expect(_minutes(karachi.fajr), _minutes(mwl.fajr));
    });

    test('Gulf method uses Isha 90 minutes after Maghrib', () {
      final t = _dhaka(
        DateTime(2026, 10, 14),
        method: PrayerCalculationMethod.gulf,
      );
      expect(_minutes(t.isha) - _minutes(t.maghrib), 90);
    });

    test('saved location timezone sets the clock and the result zone', () {
      const base = PrayerTimeSettings(
        latitude: _dhakaLat,
        longitude: _dhakaLng,
        offsets: PrayerTimeOffsets.none,
      );
      final date = DateTime(2026, 10, 14);
      final dhaka = OfflinePrayerCalculator.forSettings(
        base.copyWith(timezone: 'Asia/Dhaka'),
        date,
      );
      expect(dhaka.timezone, 'Asia/Dhaka');
      expect(_minutes(dhaka.fajr), _parse('04:40'));
      expect(_minutes(dhaka.isha), _parse('18:49'));

      // The same instants on another zone's clock (Dhaka is UTC+6,
      // New York UTC-4 in October): ten hours earlier.
      final newYork = OfflinePrayerCalculator.forSettings(
        base.copyWith(timezone: 'America/New_York'),
        date,
      );
      expect(newYork.timezone, 'America/New_York');
      expect(
        (_minutes(dhaka.fajr) - _minutes(newYork.fajr)) % (24 * 60),
        10 * 60,
      );
    });

    test('unknown timezone falls back to the device clock', () {
      final t = OfflinePrayerCalculator.forSettings(
        const PrayerTimeSettings(
          latitude: _dhakaLat,
          longitude: _dhakaLng,
          timezone: 'Not/AZone',
        ),
        DateTime(2026, 10, 14),
      );
      expect(t.timezone, isEmpty);
    });

    test('interval-based methods work with every high-latitude rule', () {
      // Umm al-Qura and Qatar define no Isha angle; the default angle-based
      // rule used to throw for them.
      for (final method in [
        PrayerCalculationMethod.ummAlQura,
        PrayerCalculationMethod.qatar,
      ]) {
        for (final rule in HighLatitudeRule.values) {
          final t = OfflinePrayerCalculator.forSettings(
            PrayerTimeSettings(
              latitude: _dhakaLat,
              longitude: _dhakaLng,
              calculationMethod: method,
              highLatitudeRule: rule,
              offsets: PrayerTimeOffsets.none,
            ),
            DateTime(2026, 10, 14),
          );
          expect(
            _minutes(t.isha) - _minutes(t.maghrib),
            90,
            reason: '${method.name} / ${rule.name}',
          );
        }
      }
    });

    test('forSettings applies saved offsets and requires a location', () {
      const settings = PrayerTimeSettings(
        latitude: _dhakaLat,
        longitude: _dhakaLng,
      );
      final t = OfflinePrayerCalculator.forSettings(
        settings,
        DateTime(2026, 10, 14),
        utcOffset: _dhakaOffset,
      );
      // Defaults: Karachi + Hanafi + Bangladesh preset.
      expect(_minutes(t.maghrib), _parse('17:37'));
      expect(
        () => OfflinePrayerCalculator.forSettings(
          const PrayerTimeSettings(),
          DateTime(2026, 10, 14),
        ),
        throwsStateError,
      );
    });

    test('rejects invalid coordinates', () {
      expect(
        () => OfflinePrayerCalculator.calculateTimes(
          date: DateTime(2026, 10, 14),
          latitude: 123,
          longitude: 90,
          method: PrayerCalculationMethod.karachi,
          madhab: PrayerMadhab.hanafi,
          highLatitudeRule: HighLatitudeRule.angleBased,
        ),
        throwsArgumentError,
      );
    });

    test('calculateRange returns consecutive unique dates', () {
      const settings = PrayerTimeSettings(
        latitude: _dhakaLat,
        longitude: _dhakaLng,
      );
      final list = OfflinePrayerCalculator.calculateRange(
        settings: settings,
        start: DateTime(2026, 3, 1),
        days: 400,
      );
      expect(list, hasLength(400));
      for (var i = 1; i < list.length; i++) {
        final prev = list[i - 1].date;
        final expected = DateTime(prev.year, prev.month, prev.day + 1);
        expect(list[i].date, expected);
      }
    });

    test('converts UTC prayer instants into the requested timezone', () {
      final times = OfflinePrayerCalculator.calculateTimes(
        date: DateTime(2026, 1, 15),
        latitude: 40.7128,
        longitude: -74.0060,
        method: PrayerCalculationMethod.isna,
        madhab: PrayerMadhab.standard,
        highLatitudeRule: HighLatitudeRule.middleOfNight,
        timezone: 'America/New_York',
      );

      expect(times.timezone, 'America/New_York');
      expect(times.dhuhr.hour, anyOf(11, 12, 13));
      expect(times.maghrib.hour, anyOf(16, 17, 18));
    });
  });
}
