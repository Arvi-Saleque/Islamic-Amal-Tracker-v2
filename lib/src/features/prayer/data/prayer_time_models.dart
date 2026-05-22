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
      orElse: () => PrayerCalculationMethod.muslimWorldLeague,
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
      orElse: () => PrayerMadhab.standard,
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

class PrayerTimeSettings {
  const PrayerTimeSettings({
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.calculationMethod = PrayerCalculationMethod.muslimWorldLeague,
    this.madhab = PrayerMadhab.standard,
    this.highLatitudeRule = HighLatitudeRule.angleBased,
  });

  final double? latitude;
  final double? longitude;
  final String? locationLabel;
  final PrayerCalculationMethod calculationMethod;
  final PrayerMadhab madhab;
  final HighLatitudeRule highLatitudeRule;

  bool get hasLocation => latitude != null && longitude != null;

  PrayerTimeSettings copyWith({
    double? latitude,
    double? longitude,
    String? locationLabel,
    PrayerCalculationMethod? calculationMethod,
    PrayerMadhab? madhab,
    HighLatitudeRule? highLatitudeRule,
  }) {
    return PrayerTimeSettings(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      madhab: madhab ?? this.madhab,
      highLatitudeRule: highLatitudeRule ?? this.highLatitudeRule,
    );
  }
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

enum PrayerTimesSource { cache, api }

class PrayerTimesLoadResult {
  const PrayerTimesLoadResult({
    required this.times,
    required this.source,
    this.isOfflineFallback = false,
  });

  final DailyPrayerTimes times;
  final PrayerTimesSource source;
  final bool isOfflineFallback;
}

