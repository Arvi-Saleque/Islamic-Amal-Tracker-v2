import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
export '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../models/home_dashboard_data.dart';

final todayDateProvider = Provider<DateTime>((ref) {
  final deviceTime = ref.watch(minuteTickerProvider);
  final settings = ref.watch(prayerTimeSettingsProvider).value ?? const PrayerTimeSettings();

  final int offsetHours;
  if (settings.hasLocation) {
    offsetHours = (settings.longitude! / 15.0).round();
  } else {
    offsetHours = 6; // Default to Bangladesh (UTC+6)
  }

  final adjusted = deviceTime.toUtc().add(Duration(hours: offsetHours));
  return DateTime(adjusted.year, adjusted.month, adjusted.day);
});

final homeDateProvider = Provider<HomeDateData>((ref) {
  final deviceTime = ref.watch(minuteTickerProvider);
  final settings = ref.watch(prayerTimeSettingsProvider).value ?? const PrayerTimeSettings();

  final int offsetHours;
  if (settings.hasLocation) {
    offsetHours = (settings.longitude! / 15.0).round();
  } else {
    offsetHours = 6; // Default to Bangladesh (UTC+6)
  }

  final now = deviceTime.toUtc().add(Duration(hours: offsetHours));

  // Gregorian full: "Monday, 18 May"
  final gWeekday = AppDateFormatter.formatGregorianWeekday(now);
  final gMonth = AppDateFormatter.formatGregorianMonth(now);
  final gregorianFull = '$gWeekday, ${now.day} $gMonth';

  // Gregorian short: "18 May"
  final gregorianShort = '${now.day} $gMonth';

  // Bengali (Gregorian months in Bangla script): "সোমবার, ১৮ মে"
  final bnDay = AppDateFormatter.banglaWeekdays[now.weekday % 7];
  final bnDate = AppDateFormatter.toBengaliDigits(now.day);
  final bnMonth = AppDateFormatter.banglaGregorianMonths[now.month - 1];
  final bengaliFull = '$bnDay, $bnDate $bnMonth';

  // Bangla solar calendar: "৪ জ্যৈষ্ঠ" (removing the year, e.g., "১৪৩৩")
  final rawBanglaDate = AppDateFormatter.computeBanglaDate(now);
  final bnParts = rawBanglaDate.split(' ');
  final bengaliBanglaFull = bnParts.length >= 2
      ? '${bnParts[0]} ${bnParts[1]}'
      : rawBanglaDate;

  // Hijri (arithmetic tabular)
  final (hYear, hMonth, hDay) = AppDateFormatter.gregorianToHijri(now);
  final hMonthName = (hMonth >= 1 && hMonth <= 12)
      ? AppDateFormatter.hijriMonthNamesBengali[hMonth - 1]
      : '';
  final hijriFull = '${AppDateFormatter.toBengaliDigits(hDay)} $hMonthName';

  final hMonthNameEnglish = (hMonth >= 1 && hMonth <= 12)
      ? AppDateFormatter.hijriMonthNamesEnglish[hMonth - 1]
      : '';
  final hijriEnglishFull = '$hDay $hMonthNameEnglish';

  return HomeDateData(
    gregorianFull: gregorianFull,
    gregorianShort: gregorianShort,
    bengaliFull: bengaliFull,
    bengaliBanglaFull: bengaliBanglaFull,
    hijriFull: hijriFull,
    hijriEnglishFull: hijriEnglishFull,
    hijriMonthName: hMonthName,
    isJumuah: now.weekday == DateTime.friday,
    gregorianDayName: gWeekday,
    gregorianMonthName: gMonth,
    banglaWeekday: bnDay,
  );
});
