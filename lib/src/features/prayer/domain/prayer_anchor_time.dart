import 'package:flutter/material.dart' show TimeOfDay;

import '../data/prayer_time_models.dart';

/// Resolves the moment a prayer-relative reminder is anchored to.
///
/// [date] is the prayer day the reminder belongs to. With [atPrayerEnd] the
/// anchor is the end of that prayer's valid time; Isha ends at the *next
/// day's* Fajr, so that anchor is placed on `date + 1` (placing it on [date]
/// would put it in the past and the reminder would never fire).
///
/// Returns `null` when the anchor is unknown, or when Isha's end is requested
/// without [tomorrowTimes].
DateTime? resolvePrayerAnchorDateTime({
  required String anchor,
  required DateTime date,
  required DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
  bool atPrayerEnd = false,
}) {
  final day = DateTime(date.year, date.month, date.day);
  final nextDay = DateTime(day.year, day.month, day.day + 1);

  DateTime on(DateTime base, TimeOfDay tod) =>
      DateTime(base.year, base.month, base.day, tod.hour, tod.minute);

  if (atPrayerEnd) {
    return switch (anchor) {
      'fajr' => on(day, times.sunrise),
      'dhuhr' => on(day, times.asr),
      'asr' => on(day, times.maghrib),
      'maghrib' => on(day, times.isha),
      'isha' => tomorrowTimes == null ? null : on(nextDay, tomorrowTimes.fajr),
      _ => null,
    };
  }

  return switch (anchor) {
    'fajr' => on(day, times.fajr),
    'sunrise' => on(day, times.sunrise),
    'dhuhr' => on(day, times.dhuhr),
    'asr' => on(day, times.asr),
    'sunset' || 'maghrib' => on(day, times.maghrib),
    'isha' => on(day, times.isha),
    _ => null,
  };
}
