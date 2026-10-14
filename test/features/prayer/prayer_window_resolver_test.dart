import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  group('PrayerWindowResolver', () {
    late DailyPrayerTimes mockTimes;
    late tz.Location dhaka;
    const resolver = PrayerWindowResolver();
    final testDate = DateTime(2026, 5, 21);

    setUpAll(() {
      tz_data.initializeTimeZones();
      dhaka = tz.getLocation('Asia/Dhaka');
    });

    setUp(() {
      mockTimes = DailyPrayerTimes(
        date: testDate,
        fajr: const TimeOfDay(hour: 4, minute: 0), // 04:00 AM
        sunrise: const TimeOfDay(hour: 5, minute: 15), // 05:15 AM
        dhuhr: const TimeOfDay(hour: 12, minute: 0), // 12:00 PM
        asr: const TimeOfDay(hour: 15, minute: 30), // 03:30 PM
        maghrib: const TimeOfDay(hour: 18, minute: 45), // 06:45 PM
        isha: const TimeOfDay(hour: 20, minute: 0), // 08:00 PM
        timezone: 'Asia/Dhaka',
        methodName: 'Muslim World League',
      );
    });

    test(
      'resolveWindows returns exactly the configured windows in correct order',
      () {
        final windowsWithoutTomorrow = resolver.resolveWindows(mockTimes);
        // The night after Isha is always covered (until an approximated
        // next Fajr when tomorrow's times are not given).
        expect(windowsWithoutTomorrow, hasLength(12));
        expect(
          windowsWithoutTomorrow.last.type,
          PrayerWindowType.tahajjudNight,
        );
        expect(windowsWithoutTomorrow[1].type, PrayerWindowType.fajr);

        final tomorrowTimes = DailyPrayerTimes(
          date: testDate.add(const Duration(days: 1)),
          fajr: const TimeOfDay(hour: 3, minute: 45),
          sunrise: const TimeOfDay(hour: 5, minute: 10),
          dhuhr: const TimeOfDay(hour: 12, minute: 1),
          asr: const TimeOfDay(hour: 15, minute: 31),
          maghrib: const TimeOfDay(hour: 18, minute: 46),
          isha: const TimeOfDay(hour: 20, minute: 5),
          timezone: 'Asia/Dhaka',
          methodName: 'Muslim World League',
        );
        final windowsWithTomorrow = resolver.resolveWindows(
          mockTimes,
          tomorrowTimes,
        );
        expect(windowsWithTomorrow, hasLength(12));
        expect(windowsWithTomorrow[1].type, PrayerWindowType.fajr);
        expect(windowsWithTomorrow[2].type, PrayerWindowType.forbiddenSunrise);
        expect(windowsWithTomorrow[3].type, PrayerWindowType.ishraq);
        expect(windowsWithTomorrow[4].type, PrayerWindowType.chasht);
        expect(windowsWithTomorrow[5].type, PrayerWindowType.forbiddenZawal);
        expect(windowsWithTomorrow[6].type, PrayerWindowType.dhuhr);
        expect(windowsWithTomorrow[7].type, PrayerWindowType.asr);
        expect(windowsWithTomorrow[8].type, PrayerWindowType.forbiddenSunset);
        expect(windowsWithTomorrow[9].type, PrayerWindowType.maghrib);
        expect(windowsWithTomorrow[10].type, PrayerWindowType.isha);
        expect(windowsWithTomorrow[11].type, PrayerWindowType.tahajjudNight);
      },
    );

    test('resolveCurrentWindow correctly resolves Fajr window', () {
      final timeDuringFajr = tz.TZDateTime(dhaka, 2026, 5, 21, 4, 30);
      final current = resolver.resolveCurrentWindow(mockTimes, timeDuringFajr);

      expect(current, isNotNull);
      expect(current!.type, PrayerWindowType.fajr);
      expect(current.isFard, isTrue);
      expect(current.isForbidden, isFalse);
    });

    test(
      'resolveCurrentWindow correctly resolves Forbidden Sunrise window',
      () {
        final timeDuringSunrise = tz.TZDateTime(
          dhaka,
          2026,
          5,
          21,
          5,
          20,
        ); // sunrise is 5:15, window goes to 5:30
        final current = resolver.resolveCurrentWindow(
          mockTimes,
          timeDuringSunrise,
        );

        expect(current, isNotNull);
        expect(current!.type, PrayerWindowType.forbiddenSunrise);
        expect(current.isFard, isFalse);
        expect(current.isForbidden, isTrue);
      },
    );

    test('resolveCurrentWindow correctly resolves Ishraq window', () {
      final timeDuringIshraq = tz.TZDateTime(
        dhaka,
        2026,
        5,
        21,
        5,
        40,
      ); // sunrise 5:15, forbidden end 5:30, ishraq end 6:00
      final current = resolver.resolveCurrentWindow(
        mockTimes,
        timeDuringIshraq,
      );

      expect(current, isNotNull);
      expect(current!.type, PrayerWindowType.ishraq);
      expect(current.isFard, isFalse);
      expect(current.isForbidden, isFalse);
    });

    test('resolveCurrentWindow correctly resolves Dhuhr window', () {
      final timeDuringDhuhr = tz.TZDateTime(dhaka, 2026, 5, 21, 13);
      final current = resolver.resolveCurrentWindow(mockTimes, timeDuringDhuhr);

      expect(current, isNotNull);
      expect(current!.type, PrayerWindowType.dhuhr);
      expect(current.isFard, isTrue);
      expect(current.isForbidden, isFalse);
    });

    test('resolveNextFard resolves correct next fard prayer', () {
      // 1. When time is during Fajr, next fard is Dhuhr
      final timeDuringFajr = tz.TZDateTime(dhaka, 2026, 5, 21, 4, 30);
      final nextFard1 = resolver.resolveNextFard(mockTimes, timeDuringFajr);
      expect(nextFard1!.type, PrayerWindowType.dhuhr);

      // 2. When time is during Sunrise (forbidden), next fard is Dhuhr
      final timeDuringSunrise = tz.TZDateTime(dhaka, 2026, 5, 21, 5, 20);
      final nextFard2 = resolver.resolveNextFard(mockTimes, timeDuringSunrise);
      expect(nextFard2!.type, PrayerWindowType.dhuhr);

      // 3. When time is during Dhuhr, next fard is Asr
      final timeDuringDhuhr = tz.TZDateTime(dhaka, 2026, 5, 21, 13);
      final nextFard3 = resolver.resolveNextFard(mockTimes, timeDuringDhuhr);
      expect(nextFard3!.type, PrayerWindowType.asr);

      // 4. When time is after Isha, next fard is tomorrow's Fajr (returns null if tomorrowTimes is omitted, returns Fajr window if tomorrowTimes is provided)
      final timeAfterIsha = tz.TZDateTime(dhaka, 2026, 5, 21, 21);
      final nextFardNull = resolver.resolveNextFard(mockTimes, timeAfterIsha);
      expect(nextFardNull, isNull);

      final tomorrowTimes = DailyPrayerTimes(
        date: testDate.add(const Duration(days: 1)),
        fajr: const TimeOfDay(hour: 3, minute: 45),
        sunrise: const TimeOfDay(hour: 5, minute: 10),
        dhuhr: const TimeOfDay(hour: 12, minute: 1),
        asr: const TimeOfDay(hour: 15, minute: 31),
        maghrib: const TimeOfDay(hour: 18, minute: 46),
        isha: const TimeOfDay(hour: 20, minute: 5),
        timezone: 'Asia/Dhaka',
        methodName: 'Muslim World League',
      );
      final nextFardTomorrow = resolver.resolveNextFard(
        mockTimes,
        timeAfterIsha,
        tomorrowTimes,
      );
      expect(nextFardTomorrow, isNotNull);
      expect(nextFardTomorrow!.type, PrayerWindowType.fajr);
      expect(nextFardTomorrow.startTime.day, 22); // Next day
      expect(nextFardTomorrow.startTime.hour, 3);
      expect(nextFardTomorrow.startTime.minute, 45);
    });

    test('resolveCurrentWindow returns null if time is out of bounds', () {
      final outOfBoundsTime = tz.TZDateTime(dhaka, 2026, 5, 20, 12);
      final current = resolver.resolveCurrentWindow(mockTimes, outOfBoundsTime);
      expect(current, isNull);
    });

    test(
      'resolveForbiddenWindows returns correct forbidden windows in record',
      () {
        final (:sunrise, :zawal, :sunset) = resolver.resolveForbiddenWindows(
          mockTimes,
        );
        expect(sunrise.type, PrayerWindowType.forbiddenSunrise);
        expect(zawal.type, PrayerWindowType.forbiddenZawal);
        expect(sunset.type, PrayerWindowType.forbiddenSunset);
      },
    );

    test(
      'resolveNextFard and Tahajjud resolves using actual tomorrowTimes if provided',
      () {
        final tomorrowTimes = DailyPrayerTimes(
          date: testDate.add(const Duration(days: 1)),
          fajr: const TimeOfDay(
            hour: 3,
            minute: 45,
          ), // 03:45 AM tomorrow (different from today's 04:00 AM)
          sunrise: const TimeOfDay(hour: 5, minute: 10), // 05:10 AM tomorrow
          dhuhr: const TimeOfDay(hour: 12, minute: 1),
          asr: const TimeOfDay(hour: 15, minute: 31),
          maghrib: const TimeOfDay(hour: 18, minute: 46),
          isha: const TimeOfDay(hour: 20, minute: 5),
          timezone: 'Asia/Dhaka',
          methodName: 'Muslim World League',
        );

        // 1. After Isha, next fard should be tomorrow's Fajr at 03:45 AM
        final timeAfterIsha = tz.TZDateTime(dhaka, 2026, 5, 21, 21);
        final nextFard = resolver.resolveNextFard(
          mockTimes,
          timeAfterIsha,
          tomorrowTimes,
        );
        expect(nextFard, isNotNull);
        expect(nextFard!.type, PrayerWindowType.fajr);
        expect(nextFard.startTime, tz.TZDateTime(dhaka, 2026, 5, 22, 3, 45));
        expect(nextFard.endTime, tz.TZDateTime(dhaka, 2026, 5, 22, 5, 10));

        // 2. Tahajjud window (after Isha today) should calculate its end time based on tomorrow's Fajr
        final windows = resolver.resolveWindows(mockTimes, tomorrowTimes);
        final tahajjudBestToday = windows.lastWhere(
          (w) => w.type == PrayerWindowType.tahajjudNight,
        );
        expect(
          tahajjudBestToday.endTime,
          tz.TZDateTime(dhaka, 2026, 5, 22, 3, 45),
        );
      },
    );
    group('Islamic midnight and fard deadlines', () {
      // maghrib 18:45 today, fajr 03:45 tomorrow -> night 9h -> midpoint 23:15
      final tomorrowTimes = DailyPrayerTimes(
        date: DateTime(2026, 5, 22),
        fajr: const TimeOfDay(hour: 3, minute: 45),
        sunrise: const TimeOfDay(hour: 5, minute: 10),
        dhuhr: const TimeOfDay(hour: 12, minute: 1),
        asr: const TimeOfDay(hour: 15, minute: 31),
        maghrib: const TimeOfDay(hour: 18, minute: 46),
        isha: const TimeOfDay(hour: 20, minute: 5),
        timezone: 'Asia/Dhaka',
        methodName: 'Test',
      );

      test('Isha window ends at the Islamic midnight, not 12:00 AM', () {
        final windows = resolver.resolveWindows(mockTimes, tomorrowTimes);
        final isha = windows.singleWhere(
          (w) => w.type == PrayerWindowType.isha,
        );
        expect(isha.startTime, DateTime(2026, 5, 21, 20, 0));
        expect(isha.endTime, DateTime(2026, 5, 21, 23, 15));
        expect(
          resolver.islamicMidnight(mockTimes, tomorrowTimes),
          DateTime(2026, 5, 21, 23, 15),
        );

        final tahajjud = windows.last;
        expect(tahajjud.type, PrayerWindowType.tahajjudNight);
        expect(tahajjud.startTime, DateTime(2026, 5, 21, 23, 15));
        expect(tahajjud.endTime, DateTime(2026, 5, 22, 3, 45));
      });

      test('without tomorrow, midnight is approximated from today', () {
        // maghrib 18:45, approx next fajr 04:00 -> midpoint 23:22
        final isha = resolver
            .resolveWindows(mockTimes)
            .singleWhere((w) => w.type == PrayerWindowType.isha);
        expect(isha.endTime, DateTime(2026, 5, 21, 23, 22));
      });

      test('deadlines follow the valid time of each fard', () {
        final deadlines = resolver.resolveFardDeadlines(
          mockTimes,
          tomorrowTimes,
        );
        expect(deadlines['fajr'], DateTime(2026, 5, 21, 5, 15));
        expect(deadlines['dhuhr'], DateTime(2026, 5, 21, 15, 30));
        // Asr is valid until sunset even though 15 min before is makruh.
        expect(deadlines['asr'], DateTime(2026, 5, 21, 18, 45));
        expect(deadlines['maghrib'], DateTime(2026, 5, 21, 20, 0));
        // Isha (and Witr) are valid until the next Fajr.
        expect(deadlines['isha'], DateTime(2026, 5, 22, 3, 45));

        expect(
          resolver.resolveFardDeadlines(mockTimes).containsKey('isha'),
          isFalse,
        );
      });
    });
  });
}
