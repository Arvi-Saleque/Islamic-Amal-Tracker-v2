import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_time_models.dart';
import 'prayer_time_zone.dart';

/// Calculates prayer times on the device with the `adhan` package.
///
/// This is the single source of truth for prayer times in the app: screens,
/// reminders, widgets and the auto-missed logic all read from here, so they
/// always agree with each other and work without internet.
class OfflinePrayerCalculator {
  const OfflinePrayerCalculator._();

  static adhan.CalculationParameters _parametersFor(
    PrayerCalculationMethod method,
  ) {
    return switch (method) {
      PrayerCalculationMethod.karachi =>
        adhan.CalculationMethod.karachi.getParameters(),
      PrayerCalculationMethod.isna =>
        adhan.CalculationMethod.north_america.getParameters(),
      PrayerCalculationMethod.muslimWorldLeague =>
        adhan.CalculationMethod.muslim_world_league.getParameters(),
      PrayerCalculationMethod.ummAlQura =>
        adhan.CalculationMethod.umm_al_qura.getParameters(),
      PrayerCalculationMethod.egyptian =>
        adhan.CalculationMethod.egyptian.getParameters(),
      // The adhan package has no "Gulf Region" preset. AlAdhan defines it as
      // Fajr 19.5° and Isha 90 minutes after Maghrib, so build it explicitly
      // instead of silently falling back to the (different) Dubai preset.
      PrayerCalculationMethod.gulf => adhan.CalculationParameters(
        fajrAngle: 19.5,
        ishaAngle: 0,
        ishaInterval: 90,
      ),
      PrayerCalculationMethod.kuwait =>
        adhan.CalculationMethod.kuwait.getParameters(),
      PrayerCalculationMethod.qatar =>
        adhan.CalculationMethod.qatar.getParameters(),
      PrayerCalculationMethod.singapore =>
        adhan.CalculationMethod.singapore.getParameters(),
      PrayerCalculationMethod.turkey =>
        adhan.CalculationMethod.turkey.getParameters(),
      PrayerCalculationMethod.dubai =>
        adhan.CalculationMethod.dubai.getParameters(),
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

  static adhan.CalculationParameters _buildParameters({
    required PrayerCalculationMethod method,
    required PrayerMadhab madhab,
    required HighLatitudeRule highLatitudeRule,
    required PrayerTimeOffsets offsets,
  }) {
    return _parametersFor(method)
      // Interval-based presets (Umm al-Qura, Qatar) define no Isha angle, and
      // the Dart port then throws under the angle-based high-latitude rule.
      // adhan-java treats the missing angle as 0 — Isha still comes from the
      // interval — so do the same.
      ..ishaAngle ??= 0
      ..madhab = _mapMadhab(madhab)
      ..highLatitudeRule = _mapHighLatitudeRule(highLatitudeRule)
      ..adjustments = adhan.PrayerAdjustments(
        fajr: offsets.fajr,
        sunrise: offsets.sunrise,
        dhuhr: offsets.dhuhr,
        asr: offsets.asr,
        maghrib: offsets.maghrib,
        isha: offsets.isha,
      );
  }

  /// The fully resolved calculation input for [settings], in a portable form
  /// for the native home-screen widget (which runs the Java build of the
  /// same `adhan` library).
  ///
  /// Method presets are resolved here, so the widget never needs its own
  /// method table: angles and the method's built-in minute adjustments are
  /// exported as plain numbers, with the user's precaution minutes already
  /// added in. Feeding these values to adhan-java yields exactly the times
  /// this calculator produces.
  ///
  /// Throws a [StateError] when the settings have no location.
  static Map<String, Object> engineParameters(PrayerTimeSettings settings) {
    final latitude = settings.latitude;
    final longitude = settings.longitude;
    if (latitude == null || longitude == null) {
      throw StateError('Prayer location is not configured.');
    }

    final params = _buildParameters(
      method: settings.calculationMethod,
      madhab: settings.madhab,
      highLatitudeRule: settings.highLatitudeRule,
      offsets: settings.offsets,
    );
    final user = params.adjustments;
    final preset = params.methodAdjustments;

    return {
      'latitude': latitude,
      'longitude': longitude,
      'fajrAngle': params.fajrAngle,
      'ishaAngle': params.ishaAngle!,
      'ishaInterval': params.ishaInterval,
      'madhab': switch (settings.madhab) {
        PrayerMadhab.standard => 'shafi',
        PrayerMadhab.hanafi => 'hanafi',
      },
      'highLatitudeRule': switch (settings.highLatitudeRule) {
        HighLatitudeRule.middleOfNight => 'middle_of_the_night',
        HighLatitudeRule.oneSeventh => 'seventh_of_the_night',
        HighLatitudeRule.angleBased => 'twilight_angle',
      },
      'adjustments': {
        'fajr': user.fajr + preset.fajr,
        'sunrise': user.sunrise + preset.sunrise,
        'dhuhr': user.dhuhr + preset.dhuhr,
        'asr': user.asr + preset.asr,
        'maghrib': user.maghrib + preset.maghrib,
        'isha': user.isha + preset.isha,
      },
    };
  }

  /// Times for [date] using the saved [settings].
  ///
  /// Throws a [StateError] when the settings have no location.
  static DailyPrayerTimes forSettings(
    PrayerTimeSettings settings,
    DateTime date, {
    Duration? utcOffset,
  }) {
    final latitude = settings.latitude;
    final longitude = settings.longitude;
    if (latitude == null || longitude == null) {
      throw StateError('Prayer location is not configured.');
    }
    return calculateTimes(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: settings.calculationMethod,
      madhab: settings.madhab,
      highLatitudeRule: settings.highLatitudeRule,
      offsets: settings.offsets,
      timezone: settings.timezone,
      utcOffset: utcOffset,
    );
  }

  /// Calculates one day of prayer times.
  ///
  /// The wall-clock times are expressed in [timezone] (an IANA name, e.g. the
  /// selected location's zone) and the result carries that name, so every
  /// consumer converts them to the right instant (`prayerWallClockDateTime`).
  /// Without a known [timezone] they follow the device clock and the result's
  /// timezone is empty. An explicit [utcOffset] overrides both (tests).
  /// DST is honoured either way, because the offset is taken per date.
  static DailyPrayerTimes calculateTimes({
    required DateTime date,
    required double latitude,
    required double longitude,
    required PrayerCalculationMethod method,
    required PrayerMadhab madhab,
    required HighLatitudeRule highLatitudeRule,
    PrayerTimeOffsets offsets = PrayerTimeOffsets.none,
    String? timezone,
    Duration? utcOffset,
  }) {
    if (latitude.isNaN ||
        longitude.isNaN ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      throw ArgumentError('Invalid prayer coordinates: $latitude, $longitude');
    }

    final day = DateTime(date.year, date.month, date.day);
    final location = utcOffset == null ? _knownLocation(timezone) : null;
    final offset =
        utcOffset ??
        (location != null
            ? tz.TZDateTime(
                location,
                day.year,
                day.month,
                day.day,
                12,
              ).timeZoneOffset
            : DateTime(day.year, day.month, day.day, 12).timeZoneOffset);

    final params = _buildParameters(
      method: method,
      madhab: madhab,
      highLatitudeRule: highLatitudeRule,
      offsets: offsets,
    );

    final times = adhan.PrayerTimes(
      adhan.Coordinates(latitude, longitude),
      adhan.DateComponents(day.year, day.month, day.day),
      params,
      utcOffset: offset,
    );

    // With utcOffset the package returns UTC DateTimes already shifted to the
    // target wall clock, so hour/minute can be read directly.
    TimeOfDay wallClock(DateTime shifted) {
      return TimeOfDay(hour: shifted.hour, minute: shifted.minute);
    }

    return DailyPrayerTimes(
      date: day,
      fajr: wallClock(times.fajr),
      sunrise: wallClock(times.sunrise),
      dhuhr: wallClock(times.dhuhr),
      asr: wallClock(times.asr),
      maghrib: wallClock(times.maghrib),
      isha: wallClock(times.isha),
      timezone: location?.name ?? '',
      methodName: method.label,
    );
  }

  /// [days] consecutive days starting at [start]. Uses calendar arithmetic,
  /// so no date is skipped or repeated across DST changes.
  static List<DailyPrayerTimes> calculateRange({
    required PrayerTimeSettings settings,
    required DateTime start,
    required int days,
  }) {
    return [
      for (var i = 0; i < days; i++)
        forSettings(settings, DateTime(start.year, start.month, start.day + i)),
    ];
  }

  /// The IANA zone for [timezone], or `null` when it is empty or unknown.
  static tz.Location? _knownLocation(String? timezone) {
    final identifier = timezone?.trim() ?? '';
    if (identifier.isEmpty) return null;
    ensurePrayerTimeZonesInitialized();
    try {
      return tz.getLocation(identifier);
    } catch (_) {
      return null;
    }
  }
}
