import 'package:flutter/material.dart';

import 'prayer_time_models.dart';

/// A prayer clock time together with the calendar date it belongs to.
class PrayerTimeAnchor {
  const PrayerTimeAnchor({required this.date, required this.time});

  final DateTime date;
  final TimeOfDay time;

  DateTime toLocalDateTime() {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }
}

/// Resolves the end of a prayer without discarding its calendar date.
PrayerTimeAnchor? resolvePrayerEndAnchor({
  required String prayerName,
  required DateTime prayerDate,
  required DailyPrayerTimes prayerTimes,
  required DailyPrayerTimes? nextDayPrayerTimes,
}) {
  final date = DateTime(prayerDate.year, prayerDate.month, prayerDate.day);
  return switch (prayerName) {
    'fajr' => PrayerTimeAnchor(date: date, time: prayerTimes.sunrise),
    'dhuhr' => PrayerTimeAnchor(date: date, time: prayerTimes.asr),
    'asr' => PrayerTimeAnchor(date: date, time: prayerTimes.maghrib),
    'maghrib' => PrayerTimeAnchor(date: date, time: prayerTimes.isha),
    'isha' when nextDayPrayerTimes != null => PrayerTimeAnchor(
      date: DateTime(date.year, date.month, date.day + 1),
      time: nextDayPrayerTimes.fajr,
    ),
    _ => null,
  };
}
