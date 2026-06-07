import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/offline_prayer_calculator.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

void main() {
  group('OfflinePrayerCalculator Tests', () {
    test('calculates correct timings for Dhaka coordinates', () {
      final date = DateTime(2026, 6, 6);
      final times = OfflinePrayerCalculator.calculateTimes(
        date: date,
        latitude: 23.8103,
        longitude: 90.4125,
        method: PrayerCalculationMethod.karachi,
        madhab: PrayerMadhab.hanafi,
        highLatitudeRule: HighLatitudeRule.angleBased,
      );

      expect(times.date.year, equals(2026));
      expect(times.date.month, equals(6));
      expect(times.date.day, equals(6));
      expect(times.timezone, equals('Asia/Dhaka'));
      
      // Basic sanity checks: Fajr is early, Dhuhr is around noon, Maghrib is evening
      expect(times.fajr.hour, anyOf(equals(3), equals(4)));
      expect(times.dhuhr.hour, anyOf(equals(11), equals(12)));
      expect(times.maghrib.hour, anyOf(equals(18), equals(19)));
      expect(times.isha.hour, anyOf(equals(20), equals(21)));
    });

    test('calculates 6 months of times', () {
      final list = OfflinePrayerCalculator.calculateSixMonthsTimes(
        latitude: 23.8103,
        longitude: 90.4125,
        method: PrayerCalculationMethod.karachi,
        madhab: PrayerMadhab.hanafi,
        highLatitudeRule: HighLatitudeRule.angleBased,
      );

      expect(list.length, equals(180));
      expect(list.first.date.day, equals(DateTime.now().day));
    });
  });
}
