import 'package:flutter/material.dart' show TimeOfDay;
import '../data/prayer_time_models.dart';

enum PrayerWindowType {
  fajr,
  forbiddenSunrise,
  ishraq,
  chasht,
  forbiddenZawal,
  dhuhr,
  asr,
  forbiddenSunset,
  maghrib,
  isha,
  tahajjudNight,
  tahajjudBest,
}

class PrayerWindow {
  const PrayerWindow({
    required this.type,
    required this.startTime,
    required this.endTime,
    required this.isForbidden,
    required this.isFard,
  });

  final PrayerWindowType type;
  final DateTime startTime;
  final DateTime endTime;
  final bool isForbidden;
  final bool isFard;
}

class PrayerWindowResolver {
  const PrayerWindowResolver();

  static const sunriseForbiddenDuration = Duration(minutes: 15);
  static const ishraqDurationAfterSunrise = Duration(minutes: 45);
  static const zawalBeforeDhuhr = Duration(minutes: 10);
  static const sunsetForbiddenBeforeMaghrib = Duration(minutes: 15);

  List<PrayerWindow> resolveWindows(
    DailyPrayerTimes times, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    final d = times.date;

    DateTime toDateTime(TimeOfDay tod, [DateTime? baseDate]) {
      final base = baseDate ?? d;
      return DateTime(base.year, base.month, base.day, tod.hour, tod.minute);
    }

    final fajrToday = toDateTime(times.fajr);
    final sunriseToday = toDateTime(times.sunrise);
    final dhuhrToday = toDateTime(times.dhuhr);
    final asrToday = toDateTime(times.asr);
    final maghribToday = toDateTime(times.maghrib);
    final ishaToday = toDateTime(times.isha);

    // Rule Offsets
    final sunriseForbiddenEnd = sunriseToday.add(sunriseForbiddenDuration);
    final ishraqEnd = sunriseToday.add(ishraqDurationAfterSunrise);
    final zawalStart = dhuhrToday.subtract(zawalBeforeDhuhr);
    final sunsetForbiddenStart = maghribToday.subtract(
      sunsetForbiddenBeforeMaghrib,
    );

    final ishaYesterday = ishaToday.subtract(const Duration(days: 1));
    final DateTime? fajrTomorrow;
    if (tomorrowTimes != null) {
      final tD = tomorrowTimes.date;
      fajrTomorrow = DateTime(
        tD.year,
        tD.month,
        tD.day,
        tomorrowTimes.fajr.hour,
        tomorrowTimes.fajr.minute,
      );
    } else {
      fajrTomorrow = null;
    }

    // Calculate Tahajjud windows (night split in last third)
    final nightYesterdayDuration = fajrToday.difference(ishaYesterday);
    final lastThirdStartYesterday = fajrToday.subtract(
      nightYesterdayDuration ~/ 3,
    );

    final Duration? nightTodayDuration;
    final DateTime? lastThirdStartToday;
    if (fajrTomorrow != null) {
      nightTodayDuration = fajrTomorrow.difference(ishaToday);
      lastThirdStartToday = fajrTomorrow.subtract(nightTodayDuration ~/ 3);
    } else {
      nightTodayDuration = null;
      lastThirdStartToday = null;
    }

    return [
      // Tahajjud / Night split for yesterday's night (before Fajr today)
      PrayerWindow(
        type: PrayerWindowType.tahajjudNight,
        startTime: ishaYesterday,
        endTime: lastThirdStartYesterday,
        isForbidden: false,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.tahajjudBest,
        startTime: lastThirdStartYesterday,
        endTime: fajrToday,
        isForbidden: false,
        isFard: false,
      ),
      // Today's windows
      PrayerWindow(
        type: PrayerWindowType.fajr,
        startTime: fajrToday,
        endTime: sunriseToday,
        isForbidden: false,
        isFard: true,
      ),
      PrayerWindow(
        type: PrayerWindowType.forbiddenSunrise,
        startTime: sunriseToday,
        endTime: sunriseForbiddenEnd,
        isForbidden: true,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.ishraq,
        startTime: sunriseForbiddenEnd,
        endTime: ishraqEnd,
        isForbidden: false,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.chasht,
        startTime: ishraqEnd,
        endTime: zawalStart,
        isForbidden: false,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.forbiddenZawal,
        startTime: zawalStart,
        endTime: dhuhrToday,
        isForbidden: true,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.dhuhr,
        startTime: dhuhrToday,
        endTime: asrToday,
        isForbidden: false,
        isFard: true,
      ),
      PrayerWindow(
        type: PrayerWindowType.asr,
        startTime: asrToday,
        endTime: sunsetForbiddenStart,
        isForbidden: false,
        isFard: true,
      ),
      PrayerWindow(
        type: PrayerWindowType.forbiddenSunset,
        startTime: sunsetForbiddenStart,
        endTime: maghribToday,
        isForbidden: true,
        isFard: false,
      ),
      PrayerWindow(
        type: PrayerWindowType.maghrib,
        startTime: maghribToday,
        endTime: ishaToday,
        isForbidden: false,
        isFard: true,
      ),
      // Today's Isha onwards
      if (fajrTomorrow != null && lastThirdStartToday != null) ...[
        PrayerWindow(
          type: PrayerWindowType.isha,
          startTime: ishaToday,
          endTime: lastThirdStartToday,
          isForbidden: false,
          isFard: true,
        ),
        PrayerWindow(
          type: PrayerWindowType.tahajjudBest,
          startTime: lastThirdStartToday,
          endTime: fajrTomorrow,
          isForbidden: false,
          isFard: false,
        ),
      ],
    ];
  }

  PrayerWindow? resolveCurrentWindow(
    DailyPrayerTimes times,
    DateTime now, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    final windows = resolveWindows(times, tomorrowTimes);
    for (final w in windows) {
      if (!now.isBefore(w.startTime) && now.isBefore(w.endTime)) {
        return w;
      }
    }
    return null;
  }

  ({PrayerWindow sunrise, PrayerWindow zawal, PrayerWindow sunset})
  resolveForbiddenWindows(DailyPrayerTimes times) {
    final windows = resolveWindows(times);
    final sunrise = windows.firstWhere(
      (w) => w.type == PrayerWindowType.forbiddenSunrise,
    );
    final zawal = windows.firstWhere(
      (w) => w.type == PrayerWindowType.forbiddenZawal,
    );
    final sunset = windows.firstWhere(
      (w) => w.type == PrayerWindowType.forbiddenSunset,
    );
    return (sunrise: sunrise, zawal: zawal, sunset: sunset);
  }

  PrayerWindow? resolveNextFard(
    DailyPrayerTimes times,
    DateTime now, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    final windows = resolveWindows(times, tomorrowTimes);
    for (final w in windows) {
      if (w.isFard && w.startTime.isAfter(now)) {
        return w;
      }
    }
    // If no more today, next is tomorrow's Fajr
    if (tomorrowTimes != null) {
      final tD = tomorrowTimes.date;
      final start = DateTime(
        tD.year,
        tD.month,
        tD.day,
        tomorrowTimes.fajr.hour,
        tomorrowTimes.fajr.minute,
      );
      final end = DateTime(
        tD.year,
        tD.month,
        tD.day,
        tomorrowTimes.sunrise.hour,
        tomorrowTimes.sunrise.minute,
      );

      return PrayerWindow(
        type: PrayerWindowType.fajr,
        startTime: start,
        endTime: end,
        isForbidden: false,
        isFard: true,
      );
    }

    return null;
  }
}
