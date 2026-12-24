import 'package:flutter/material.dart' show TimeOfDay;
import '../data/prayer_time_models.dart';
import '../data/prayer_time_zone.dart';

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
    this.waqtEnd,
  });

  final PrayerWindowType type;
  final DateTime startTime;

  /// When this window gives way to the next one (Asr to the makruh sunset
  /// time, Isha to the night after the Islamic midnight).
  final DateTime endTime;
  final bool isForbidden;
  final bool isFard;

  /// A fard prayer's whole waqt: when it becomes qaza
  /// ([PrayerWindowResolver.resolveFardDeadlines]). Null for other windows.
  final DateTime? waqtEnd;

  /// The end every screen shows (2026-12-11: one time everywhere): a fard
  /// prayer's waqt end, any other window's own end.
  DateTime get shownEnd => waqtEnd ?? endTime;
}

class PrayerWindowResolver {
  const PrayerWindowResolver();

  static const sunriseForbiddenDuration = Duration(minutes: 15);
  static const ishraqDurationAfterSunrise = Duration(minutes: 45);
  static const zawalBeforeDhuhr = Duration(minutes: 10);
  static const sunsetForbiddenBeforeMaghrib = Duration(minutes: 15);

  /// The day's windows. [yesterdayTimes] makes the early-morning night
  /// window start at last night's Islamic midnight exactly; without them it
  /// is reckoned from today's Maghrib and Isha (a minute off at most).
  List<PrayerWindow> resolveWindows(
    DailyPrayerTimes times, [
    DailyPrayerTimes? tomorrowTimes,
    DailyPrayerTimes? yesterdayTimes,
  ]) {
    final d = times.date;

    DateTime toDateTime(TimeOfDay tod, [DateTime? baseDate]) {
      return prayerWallClockDateTime(
        date: baseDate ?? d,
        time: tod,
        timezone: times.timezone,
      );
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
      fajrTomorrow = prayerWallClockDateTime(
        date: tD,
        time: tomorrowTimes.fajr,
        timezone: tomorrowTimes.timezone,
      );
    } else {
      fajrTomorrow = null;
    }

    // Night split at the Islamic (shar'i) midnight, i.e. halfway between
    // Maghrib and the next Fajr — not at 12:00 AM on the clock. Delaying Isha
    // past this point is makruh, but Isha itself stays valid until Fajr
    // (see [resolveFardDeadlines]).
    final midnightToday = toDateTime(const TimeOfDay(hour: 0, minute: 0));
    final nextFajr = fajrTomorrow ?? _approximateNextFajr(times);
    // Last night's part after its Islamic midnight (the same time the night
    // window showed last evening, 2026-12-11: it said 12:00 AM here and
    // 11:18 PM on the card). Never later than 00:00, so the night after
    // midnight always has a window.
    final previousDay = DateTime(d.year, d.month, d.day - 1);
    final lastNightMidnight = yesterdayTimes != null
        ? _islamicMidnight(
            maghrib: prayerWallClockDateTime(
              date: yesterdayTimes.date,
              time: yesterdayTimes.maghrib,
              timezone: yesterdayTimes.timezone,
            ),
            isha: prayerWallClockDateTime(
              date: yesterdayTimes.date,
              time: yesterdayTimes.isha,
              timezone: yesterdayTimes.timezone,
            ),
            nextFajr: fajrToday,
          )
        : _islamicMidnight(
            maghrib: toDateTime(times.maghrib, previousDay),
            isha: toDateTime(times.isha, previousDay),
            nextFajr: fajrToday,
          );
    final earlyNightStart = lastNightMidnight.isBefore(midnightToday)
        ? lastNightMidnight
        : midnightToday;
    final ishaPreferredEnd = _islamicMidnight(
      maghrib: maghribToday,
      isha: ishaToday,
      nextFajr: nextFajr,
    );

    return [
      // Tahajjud / Night split for yesterday's night (Midnight to Fajr today)
      PrayerWindow(
        type: PrayerWindowType.tahajjudNight,
        startTime: earlyNightStart,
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
        waqtEnd: sunriseToday,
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
        waqtEnd: asrToday,
      ),
      PrayerWindow(
        type: PrayerWindowType.asr,
        startTime: asrToday,
        endTime: sunsetForbiddenStart,
        isForbidden: false,
        isFard: true,
        waqtEnd: maghribToday,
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
        waqtEnd: ishaToday,
      ),
      // Today's Isha: its preferred time runs until the Islamic midnight.
      PrayerWindow(
        type: PrayerWindowType.isha,
        startTime: ishaToday,
        endTime: ishaPreferredEnd,
        isForbidden: false,
        isFard: true,
        waqtEnd: nextFajr,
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
    DateTime at(DailyPrayerTimes day, TimeOfDay tod) => prayerWallClockDateTime(
      date: day.date,
      time: tod,
      timezone: day.timezone,
    );

    return {
      PrayerWindowType.fajr.name: at(times, times.sunrise),
      PrayerWindowType.dhuhr.name: at(times, times.asr),
      PrayerWindowType.asr.name: at(times, times.maghrib),
      PrayerWindowType.maghrib.name: at(times, times.isha),
      if (tomorrowTimes != null)
        PrayerWindowType.isha.name: at(tomorrowTimes, tomorrowTimes.fajr),
    };
  }

  /// The Islamic midnight for [times]' night: halfway between Maghrib and the
  /// next Fajr. Without [tomorrowTimes] the next Fajr is approximated from
  /// today's (they differ by about a minute).
  DateTime islamicMidnight(
    DailyPrayerTimes times, [
    DailyPrayerTimes? tomorrowTimes,
  ]) {
    DateTime at(DailyPrayerTimes day, TimeOfDay tod) => prayerWallClockDateTime(
      date: day.date,
      time: tod,
      timezone: day.timezone,
    );
    return _islamicMidnight(
      maghrib: at(times, times.maghrib),
      isha: at(times, times.isha),
      nextFajr: tomorrowTimes == null
          ? _approximateNextFajr(times)
          : at(tomorrowTimes, tomorrowTimes.fajr),
    );
  }

  /// Today's Fajr clock time on the next date — used when tomorrow's times
  /// are unknown (consecutive Fajr times differ by about a minute).
  static DateTime _approximateNextFajr(DailyPrayerTimes times) {
    final d = times.date;
    return prayerWallClockDateTime(
      date: DateTime(d.year, d.month, d.day + 1),
      time: times.fajr,
      timezone: times.timezone,
    );
  }

  static DateTime _islamicMidnight({
    required DateTime maghrib,
    required DateTime isha,
    required DateTime nextFajr,
  }) {
    final night = nextFajr.difference(maghrib);
    final midpoint = maghrib.add(Duration(seconds: night.inSeconds ~/ 2));
    // Truncate to the minute like every other prayer time (on the instant
    // timeline, so it holds in any timezone).
    final rounded = midpoint.subtract(
      Duration(
        seconds: midpoint.second,
        milliseconds: midpoint.millisecond,
        microseconds: midpoint.microsecond,
      ),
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
    DailyPrayerTimes? yesterdayTimes,
  ]) {
    final windows = resolveWindows(times, tomorrowTimes, yesterdayTimes);
    for (final w in windows) {
      if (!now.isBefore(w.startTime) && now.isBefore(w.endTime)) {
        return w;
      }
    }
    return null;
  }

  /// The one night (Tahajjud) window a list shows for [times]' day: last
  /// night's part while it still runs at [now] (before today's Fajr),
  /// otherwise tonight's (after the Islamic midnight until tomorrow's Fajr),
  /// the same window the prayer card shows then.
  PrayerWindow nightWindowFor(
    DailyPrayerTimes times,
    DateTime now, [
    DailyPrayerTimes? tomorrowTimes,
    DailyPrayerTimes? yesterdayTimes,
  ]) {
    final nights = resolveWindows(
      times,
      tomorrowTimes,
      yesterdayTimes,
    ).where((w) => w.type == PrayerWindowType.tahajjudNight).toList();
    final early = nights.first;
    return now.isBefore(early.endTime) && !now.isBefore(early.startTime)
        ? early
        : nights.last;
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
      final start = prayerWallClockDateTime(
        date: tD,
        time: tomorrowTimes.fajr,
        timezone: tomorrowTimes.timezone,
      );
      final end = prayerWallClockDateTime(
        date: tD,
        time: tomorrowTimes.sunrise,
        timezone: tomorrowTimes.timezone,
      );

      return PrayerWindow(
        type: PrayerWindowType.fajr,
        startTime: start,
        endTime: end,
        isForbidden: false,
        isFard: true,
        waqtEnd: end,
      );
    }

    return null;
  }
}
