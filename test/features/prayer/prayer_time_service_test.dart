import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';

void main() {
  test('defaults to Hanafi madhab while keeping API school mapping', () {
    const settings = PrayerTimeSettings();

    expect(settings.madhab, PrayerMadhab.hanafi);
    expect(PrayerMadhab.fromName(null), PrayerMadhab.hanafi);
    expect(PrayerMadhab.standard.apiValue, 0);
    expect(PrayerMadhab.hanafi.apiValue, 1);
  });

  test('parses AlAdhan timing response', () {
    const response = '''
{
  "code": 200,
  "status": "OK",
  "data": {
    "timings": {
      "Fajr": "04:11 (+06)",
      "Sunrise": "05:24 (+06)",
      "Dhuhr": "11:58 (+06)",
      "Asr": "15:18 (+06)",
      "Maghrib": "18:32 (+06)",
      "Isha": "19:45 (+06)"
    },
    "date": {
      "readable": "17 May 2026"
    },
    "meta": {
      "timezone": "Asia/Dhaka",
      "method": {
        "name": "Muslim World League"
      }
    }
  }
}
''';

    final times = parseAladhanTimings(response, DateTime(2026, 5, 17));

    expect(times.date, DateTime(2026, 5, 17));
    expect(times.fajr, const TimeOfDay(hour: 4, minute: 11));
    expect(times.dhuhr, const TimeOfDay(hour: 11, minute: 58));
    expect(times.isha, const TimeOfDay(hour: 19, minute: 45));
    expect(times.timezone, 'Asia/Dhaka');
    expect(times.methodName, 'Muslim World League');
  });
}
