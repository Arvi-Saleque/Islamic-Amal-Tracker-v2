import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_formatter.dart';
import '../../../../shared/providers/hijri_offset_provider.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
export '../../../../shared/providers/minute_ticker_provider.dart';
import '../models/home_dashboard_data.dart';

final todayDateProvider = Provider<DateTime>((ref) {
  final deviceTime = ref.watch(minuteTickerProvider);
  return DateTime(deviceTime.year, deviceTime.month, deviceTime.day);
});

final homeDateProvider = Provider<HomeDateData>((ref) {
  final deviceTime = ref.watch(minuteTickerProvider);
  final now = DateTime(deviceTime.year, deviceTime.month, deviceTime.day);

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

  // The same in English letters for the English header: "6 Agrahayan".
  final englishBanglaParts = AppDateFormatter.computeBanglaDateEnglish(
    now,
  ).split(' ');
  final banglaCalEnglish = englishBanglaParts.length >= 2
      ? '${englishBanglaParts[0]} ${englishBanglaParts[1]}'
      : englishBanglaParts.join(' ');

  // Hijri (Umm al-Qura, shifted for the location's moon sighting); the
  // Hijri day starts at Maghrib.
  final (hYear, hMonth, hDay) = AppDateFormatter.gregorianToHijri(
    ref.watch(hijriCivilDayProvider),
    offsetDays: ref.watch(hijriOffsetProvider),
  );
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
    banglaCalEnglish: banglaCalEnglish,
    hijriFull: hijriFull,
    hijriEnglishFull: hijriEnglishFull,
    hijriMonthName: hMonthName,
    isJumuah: now.weekday == DateTime.friday,
    gregorianDayName: gWeekday,
    gregorianMonthName: gMonth,
    banglaWeekday: bnDay,
  );
});
