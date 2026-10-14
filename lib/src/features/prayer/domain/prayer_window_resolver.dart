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

    // Night split at the Islamic (shar'i) midnight, i.e. halfway between
    // Maghrib and the next Fajr — not at 12:00 AM on the clock. Delaying Isha
    // past this point is makruh, but Isha itself stays valid until Fajr
    // (see [resolveFardDeadlines]).
    final midnightToday = DateTime(
      fajrToday.year,
      fajrToday.month,
      fajrToday.day,
    );
    final nextFajr = fajrTomorrow ?? _approximateNextFajr(fajrToday);
    final ishaPreferredEnd = _islamicMidnight(
      maghrib: maghribToday,
      isha: ishaToday,
      nextFajr: nextFajr,
    );

    return [
      // Tahajjud / Night split for yesterday's night (Midnight to Fajr today)
      PrayerWindow(
        type: PrayerWindowType.tahajjudNight,
        startTime: midnightToday,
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
      // Today's Isha: its preferred time runs until the Islamic midnight.
      PrayerWindow(
        type: PrayerWindowType.isha,
        startTime: ishaToday,
        endTime: ishaPreferredEnd,
        isForbidden: false,
        isFard: true,
      ),
      // Rest of the night until the next Fajr (approximated from today's Fajr
      // when tomorrow's times are not given), so there is never a gap
      // between the Islamic midnight and 12:00 AM.
      PrayerWindow(
        type: PrayerWindowType.tahajjudNight,
        startTime: ishaPreferredEnd,
        endTime: nextFajr,
        isForbidden: false,
        isFard: false,
      ),
    ];
  }

  /// When each fard prayer of [times]' date becomes qaza (its valid time
  /// ends), following the Hanafi rulings used in Bangladesh:
  ///
  /// * Fajr until sunrise
  /// * Dhuhr until Asr begins
  /// * Asr until sunset (Maghrib) — the last part is makruh but still valid
  /// * Maghrib until Isha begins
  /// * Isha (and Witr) until the next day's Fajr
  ///
  /// Isha is only included when [tomorrowTimes] is known.
  Map<String, DateTime> resolveFardDeadlines(
    DailyPrayerTimes times, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    final d = times.date;
    DateTime at(DateTime base, TimeOfDay tod) =>
        DateTime(base.year, base.month, base.day, tod.hour, tod.minute);

    return {
      PrayerWindowType.fajr.name: at(d, times.sunrise),
      PrayerWindowType.dhuhr.name: at(d, times.asr),
      PrayerWindowType.asr.name: at(d, times.maghrib),
      PrayerWindowType.maghrib.name: at(d, times.isha),
      if (tomorrowTimes != null)
        PrayerWindowType.isha.name: at(tomorrowTimes.date, tomorrowTimes.fajr),
    };
  }

  /// The Islamic midnight for [times]' night: halfway between Maghrib and the
  /// next Fajr. Without [tomorrowTimes] the next Fajr is approximated from
  /// today's (they differ by about a minute).
  DateTime islamicMidnight(
    DailyPrayerTimes times, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    final d = times.date;
    final maghrib = DateTime(
      d.year,
      d.month,
      d.day,
      times.maghrib.hour,
      times.maghrib.minute,
    );
    final isha = DateTime(
      d.year,
      d.month,
      d.day,
      times.isha.hour,
      times.isha.minute,
    );
    final fajrToday = DateTime(
      d.year,
      d.month,
      d.day,
      times.fajr.hour,
      times.fajr.minute,
    );
    final nextFajr = tomorrowTimes == null
        ? _approximateNextFajr(fajrToday)
        : DateTime(
            tomorrowTimes.date.year,
            tomorrowTimes.date.month,
            tomorrowTimes.date.day,
            tomorrowTimes.fajr.hour,
            tomorrowTimes.fajr.minute,
          );
    return _islamicMidnight(maghrib: maghrib, isha: isha, nextFajr: nextFajr);
  }

  static DateTime _approximateNextFajr(DateTime fajrToday) {
    return DateTime(
      fajrToday.year,
      fajrToday.month,
      fajrToday.day + 1,
      fajrToday.hour,
      fajrToday.minute,
    );
  }

  static DateTime _islamicMidnight({
    required DateTime maghrib,
    required DateTime isha,
    required DateTime nextFajr,
  }) {
    final night = nextFajr.difference(maghrib);
    final midpoint = maghrib.add(Duration(seconds: night.inSeconds ~/ 2));
    // Truncate to the minute like every other prayer time.
    final rounded = DateTime(
      midpoint.year,
      midpoint.month,
      midpoint.day,
      midpoint.hour,
      midpoint.minute,
    );
    // Extreme latitudes: never end the Isha window before it starts.
    if (!rounded.isAfter(isha)) {
      return nextFajr.isAfter(isha)
          ? nextFajr
          : isha.add(const Duration(hours: 1));
    }
    return rounded;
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
