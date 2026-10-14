import 'package:flutter/material.dart';

enum PrayerCalculationMethod {
  karachi(1, 'University of Islamic Sciences, Karachi'),
  isna(2, 'Islamic Society of North America'),
  muslimWorldLeague(3, 'Muslim World League'),
  ummAlQura(4, 'Umm al-Qura, Makkah'),
  egyptian(5, 'Egyptian General Authority'),
  gulf(8, 'Gulf Region'),
  kuwait(9, 'Kuwait'),
  qatar(10, 'Qatar'),
  singapore(11, 'Singapore'),
  turkey(13, 'Diyanet, Turkey'),
  dubai(16, 'Dubai');

  const PrayerCalculationMethod(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static PrayerCalculationMethod fromName(String? name) {
    return PrayerCalculationMethod.values.firstWhere(
      (method) => method.name == name,
      orElse: () => PrayerCalculationMethod.karachi,
    );
  }
}

enum PrayerMadhab {
  standard(0, 'Standard / Shafi, Maliki, Hanbali'),
  hanafi(1, 'Hanafi');

  const PrayerMadhab(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static PrayerMadhab fromName(String? name) {
    return PrayerMadhab.values.firstWhere(
      (madhab) => madhab.name == name,
      orElse: () => PrayerMadhab.hanafi,
    );
  }
}

enum HighLatitudeRule {
  middleOfNight(1, 'Middle of the night'),
  oneSeventh(2, 'One seventh of the night'),
  angleBased(3, 'Angle based');

  const HighLatitudeRule(this.apiValue, this.label);

  final int apiValue;
  final String label;

  static HighLatitudeRule fromName(String? name) {
    return HighLatitudeRule.values.firstWhere(
      (rule) => rule.name == name,
      orElse: () => HighLatitudeRule.angleBased,
    );
  }
}

/// Per-prayer minute adjustments (ihtiyat / precaution) applied on top of the
/// astronomical calculation.
///
/// Positive values move a time later, negative values earlier. Sunrise is the
/// end of Fajr, so moving it earlier is the safe direction for that value.
class PrayerTimeOffsets {
  const PrayerTimeOffsets({
    this.fajr = 0,
    this.sunrise = 0,
    this.dhuhr = 0,
    this.asr = 0,
    this.maghrib = 0,
    this.isha = 0,
  });

  /// Pure astronomical times, no precaution minutes.
  static const none = PrayerTimeOffsets();

  /// Calibrated against the Islamic Foundation Bangladesh permanent timetable
  /// (Dhaka) on top of the Karachi + Hanafi calculation: every start time
  /// lands on, or at most one minute after, the published time, and sunrise
  /// on, or at most one minute before, it.
  static const bangladesh = PrayerTimeOffsets(
    fajr: 2,
    sunrise: -1,
    dhuhr: 3,
    asr: 0,
    maghrib: 4,
    isha: 2,
  );

  /// Default for new installs and for users who never changed the values.
  static const defaults = bangladesh;

  static const int minMinutes = -30;
  static const int maxMinutes = 30;

  static const prayerKeys = <String>[
    'fajr',
    'sunrise',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  final int fajr;
  final int sunrise;
  final int dhuhr;
  final int asr;
  final int maghrib;
  final int isha;

  int valueFor(String prayer) {
    return switch (prayer) {
      'fajr' => fajr,
      'sunrise' => sunrise,
      'dhuhr' => dhuhr,
      'asr' => asr,
      'maghrib' => maghrib,
      'isha' => isha,
      _ => 0,
    };
  }

  PrayerTimeOffsets withValue(String prayer, int minutes) {
    final value = minutes.clamp(minMinutes, maxMinutes);
    return PrayerTimeOffsets(
      fajr: prayer == 'fajr' ? value : fajr,
      sunrise: prayer == 'sunrise' ? value : sunrise,
      dhuhr: prayer == 'dhuhr' ? value : dhuhr,
      asr: prayer == 'asr' ? value : asr,
      maghrib: prayer == 'maghrib' ? value : maghrib,
      isha: prayer == 'isha' ? value : isha,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PrayerTimeOffsets &&
        other.fajr == fajr &&
        other.sunrise == sunrise &&
        other.dhuhr == dhuhr &&
        other.asr == asr &&
        other.maghrib == maghrib &&
        other.isha == isha;
  }

  @override
  int get hashCode => Object.hash(fajr, sunrise, dhuhr, asr, maghrib, isha);

  @override
  String toString() =>
      'PrayerTimeOffsets(fajr: $fajr, sunrise: $sunrise, dhuhr: $dhuhr, '
      'asr: $asr, maghrib: $maghrib, isha: $isha)';
}

class PrayerTimeSettings {
  const PrayerTimeSettings({
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.calculationMethod = PrayerCalculationMethod.karachi,
    this.madhab = PrayerMadhab.hanafi,
    this.highLatitudeRule = HighLatitudeRule.angleBased,
    this.offsets = PrayerTimeOffsets.defaults,
    this.timezone,
  });

  final double? latitude;
  final double? longitude;
  final String? locationLabel;
  final PrayerCalculationMethod calculationMethod;
  final PrayerMadhab madhab;
  final HighLatitudeRule highLatitudeRule;
  final PrayerTimeOffsets offsets;

  /// IANA zone the prayer times are expressed in (the selected location's
  /// zone), or `null` to follow the device clock.
  final String? timezone;

  bool get hasLocation => latitude != null && longitude != null;

  PrayerTimeSettings copyWith({
    double? latitude,
    double? longitude,
    String? locationLabel,
    PrayerCalculationMethod? calculationMethod,
    PrayerMadhab? madhab,
    HighLatitudeRule? highLatitudeRule,
    PrayerTimeOffsets? offsets,
    String? timezone,
  }) {
    return PrayerTimeSettings(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
      offsets: offsets ?? this.offsets,
      timezone: timezone ?? this.timezone,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PrayerTimeSettings &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.locationLabel == locationLabel &&
        other.calculationMethod == calculationMethod &&
        other.madhab == madhab &&
        other.highLatitudeRule == highLatitudeRule &&
        other.offsets == offsets &&
        other.timezone == timezone;
  }

  @override
  int get hashCode => Object.hash(
    latitude,
    longitude,
    locationLabel,
    calculationMethod,
    madhab,
    highLatitudeRule,
    offsets,
    timezone,
  );
}

class DailyPrayerTimes {
  const DailyPrayerTimes({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.timezone,
    required this.methodName,
  });

  final DateTime date;
  final TimeOfDay fajr;
  final TimeOfDay sunrise;
  final TimeOfDay dhuhr;
  final TimeOfDay asr;
  final TimeOfDay maghrib;
  final TimeOfDay isha;
  final String timezone;
  final String methodName;

  List<PrayerTimeEntry> entries() {
    return [
      PrayerTimeEntry(name: 'fajr', time: fajr),
      PrayerTimeEntry(name: 'dhuhr', time: dhuhr),
      PrayerTimeEntry(name: 'asr', time: asr),
      PrayerTimeEntry(name: 'maghrib', time: maghrib),
      PrayerTimeEntry(name: 'isha', time: isha),
    ];
  }
}

class PrayerTimeEntry {
  const PrayerTimeEntry({required this.name, required this.time});

  final String name;
  final TimeOfDay time;
}

enum PrayerTimesSource {
  /// Calculated on the device from the saved settings.
  calculated,
}

class PrayerTimesLoadResult {
  const PrayerTimesLoadResult({required this.times, required this.source});

  final DailyPrayerTimes times;
  final PrayerTimesSource source;
}
