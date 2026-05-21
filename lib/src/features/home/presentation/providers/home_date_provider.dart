import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../models/home_dashboard_data.dart';

class MinuteTicker extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      state = DateTime.now();
    });
    ref.onDispose(() => _timer?.cancel());
    return DateTime.now();
  }
}

final minuteTickerProvider = NotifierProvider<MinuteTicker, DateTime>(MinuteTicker.new);

final todayDateProvider = Provider<DateTime>((ref) {
  final now = ref.watch(minuteTickerProvider);
  return AppDateUtils.dateOnly(now);
});

final homeDateProvider = Provider<HomeDateData>((ref) {
  final now = ref.watch(minuteTickerProvider);

  // Gregorian full: "Monday, 18 May 2026"
  final gWeekday = AppDateFormatter.formatGregorianWeekday(now);
  final gMonth = AppDateFormatter.formatGregorianMonth(now);
  final gregorianFull = '$gWeekday, ${now.day} $gMonth ${now.year}';

  // Gregorian short: "18 May 2026"
  final gregorianShort = '${now.day} $gMonth ${now.year}';

  // Bengali (Gregorian months in Bangla script): "সোমবার, ১৮ মে ২০২৬"
  final bnDay = AppDateFormatter.banglaWeekdays[now.weekday % 7];
  final bnDate = AppDateFormatter.toBengaliDigits(now.day);
  final bnMonth = AppDateFormatter.banglaGregorianMonths[now.month - 1];
  final bnYear = AppDateFormatter.toBengaliDigits(now.year);
  final bengaliFull = '$bnDay, $bnDate $bnMonth $bnYear';

  // Bangla solar calendar: "৪ জ্যৈষ্ঠ ১৪৩৩"
  final bengaliBanglaFull = AppDateFormatter.computeBanglaDate(now);

  // Hijri (arithmetic tabular)
  final (hYear, hMonth, hDay) = AppDateFormatter.gregorianToHijri(now);
  final hMonthName = (hMonth >= 1 && hMonth <= 12)
      ? AppDateFormatter.hijriMonthNames[hMonth - 1]
      : '';
  final hijriFull =
      '${AppDateFormatter.toArabicNumerals(hDay)} $hMonthName ${AppDateFormatter.toArabicNumerals(hYear)}';

  final hMonthNameEnglish = (hMonth >= 1 && hMonth <= 12)
      ? AppDateFormatter.hijriMonthNamesEnglish[hMonth - 1]
      : '';
  final hijriEnglishFull = '$hDay $hMonthNameEnglish $hYear';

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
