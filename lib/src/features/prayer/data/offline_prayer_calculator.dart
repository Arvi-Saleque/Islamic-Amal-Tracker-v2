import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'prayer_time_models.dart';

class OfflinePrayerCalculator {
  static adhan.CalculationMethod _mapMethod(PrayerCalculationMethod method) {
    return switch (method) {
      PrayerCalculationMethod.karachi => adhan.CalculationMethod.karachi,
      PrayerCalculationMethod.isna => adhan.CalculationMethod.north_america,
      PrayerCalculationMethod.muslimWorldLeague =>
        adhan.CalculationMethod.muslim_world_league,
      PrayerCalculationMethod.ummAlQura => adhan.CalculationMethod.umm_al_qura,
      PrayerCalculationMethod.egyptian => adhan.CalculationMethod.egyptian,
      PrayerCalculationMethod.gulf => adhan.CalculationMethod.dubai,
      PrayerCalculationMethod.kuwait => adhan.CalculationMethod.kuwait,
      PrayerCalculationMethod.qatar => adhan.CalculationMethod.qatar,
      PrayerCalculationMethod.singapore => adhan.CalculationMethod.singapore,
      PrayerCalculationMethod.turkey => adhan.CalculationMethod.turkey,
      PrayerCalculationMethod.dubai => adhan.CalculationMethod.dubai,
    };
  }

  static adhan.Madhab _mapMadhab(PrayerMadhab madhab) {
    return switch (madhab) {
      PrayerMadhab.standard => adhan.Madhab.shafi,
      PrayerMadhab.hanafi => adhan.Madhab.hanafi,
    };
  }

  static adhan.HighLatitudeRule _mapHighLatitudeRule(HighLatitudeRule rule) {
    return switch (rule) {
      HighLatitudeRule.middleOfNight =>
        adhan.HighLatitudeRule.middle_of_the_night,
      HighLatitudeRule.oneSeventh =>
        adhan.HighLatitudeRule.seventh_of_the_night,
      HighLatitudeRule.angleBased => adhan.HighLatitudeRule.twilight_angle,
    };
  }

  static DailyPrayerTimes calculateTimes({
    required DateTime date,
    required double latitude,
    required double longitude,
    required PrayerCalculationMethod method,
    required PrayerMadhab madhab,
    required HighLatitudeRule highLatitudeRule,
  }) {
    final coordinates = adhan.Coordinates(latitude, longitude);
    final dateComponents = adhan.DateComponents(
      date.year,
      date.month,
      date.day,
    );

    final params = _mapMethod(method).getParameters();
    params.madhab = _mapMadhab(madhab);
    params.highLatitudeRule = _mapHighLatitudeRule(highLatitudeRule);

    final adhanTimes = adhan.PrayerTimes(coordinates, dateComponents, params);

    TimeOfDay toTimeOfDay(DateTime utcTime) {
      final local = utcTime.toLocal();
      return TimeOfDay(hour: local.hour, minute: local.minute);
    }

    return DailyPrayerTimes(
      date: DateTime(date.year, date.month, date.day),
      fajr: toTimeOfDay(adhanTimes.fajr),
      sunrise: toTimeOfDay(adhanTimes.sunrise),
      dhuhr: toTimeOfDay(adhanTimes.dhuhr),
      asr: toTimeOfDay(adhanTimes.asr),
      maghrib: toTimeOfDay(adhanTimes.maghrib),
      isha: toTimeOfDay(adhanTimes.isha),
      timezone: 'Asia/Dhaka',
      methodName: method.label,
    );
  }

  static List<DailyPrayerTimes> calculateSixMonthsTimes({
    required double latitude,
    required double longitude,
    required PrayerCalculationMethod method,
    required PrayerMadhab madhab,
    required HighLatitudeRule highLatitudeRule,
  }) {
    final list = <DailyPrayerTimes>[];
    final today = DateTime.now();
    final startDate = DateTime(today.year, today.month, today.day);

    for (int i = 0; i < 180; i++) {
      final date = startDate.add(Duration(days: i));
      list.add(
        calculateTimes(
          date: date,
          latitude: latitude,
          longitude: longitude,
          method: method,
          madhab: madhab,
          highLatitudeRule: highLatitudeRule,
        ),
      );
    }
    return list;
  }
}
