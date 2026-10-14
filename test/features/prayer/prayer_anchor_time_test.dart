import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_anchor_time.dart';

DailyPrayerTimes _times(DateTime date, {int fajrMinute = 40}) {
  return DailyPrayerTimes(
    date: date,
    fajr: TimeOfDay(hour: 4, minute: fajrMinute),
    sunrise: const TimeOfDay(hour: 5, minute: 55),
    dhuhr: const TimeOfDay(hour: 11, minute: 48),
    asr: const TimeOfDay(hour: 15, minute: 55),
    maghrib: const TimeOfDay(hour: 17, minute: 37),
    isha: const TimeOfDay(hour: 18, minute: 51),
    timezone: 'UTC+06:00',
    methodName: 'Test',
  );
}

void main() {
  final today = DateTime(2026, 10, 14);
  final tomorrow = DateTime(2026, 10, 15);

  test('Isha end is the next day Fajr, on the next date', () {
    final at = resolvePrayerAnchorDateTime(
      anchor: 'isha',
      date: today,
      times: _times(today),
      tomorrowTimes: _times(tomorrow, fajrMinute: 41),
      atPrayerEnd: true,
    );
    // Previously this resolved to 14 Oct 04:41 (already in the past), so
    // "before Isha ends" reminders never fired.
    expect(at, DateTime(2026, 10, 15, 4, 41));
  });

  test('Isha end is unknown without tomorrow times', () {
    expect(
      resolvePrayerAnchorDateTime(
        anchor: 'isha',
        date: today,
        times: _times(today),
        atPrayerEnd: true,
      ),
      isNull,
    );
  });

  test('other prayer ends stay on the same date', () {
    DateTime? end(String anchor) => resolvePrayerAnchorDateTime(
      anchor: anchor,
      date: today,
      times: _times(today),
      tomorrowTimes: _times(tomorrow),
      atPrayerEnd: true,
    );
    expect(end('fajr'), DateTime(2026, 10, 14, 5, 55));
    expect(end('dhuhr'), DateTime(2026, 10, 14, 15, 55));
    expect(end('asr'), DateTime(2026, 10, 14, 17, 37));
    expect(end('maghrib'), DateTime(2026, 10, 14, 18, 51));
  });

  test('prayer starts resolve on the given date', () {
    DateTime? start(String anchor) => resolvePrayerAnchorDateTime(
      anchor: anchor,
      date: today,
      times: _times(today),
    );
    expect(start('fajr'), DateTime(2026, 10, 14, 4, 40));
    expect(start('sunset'), DateTime(2026, 10, 14, 17, 37));
    expect(start('isha'), DateTime(2026, 10, 14, 18, 51));
    expect(start('unknown'), isNull);
  });
}
