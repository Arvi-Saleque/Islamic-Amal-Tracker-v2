import 'dart:math' show min;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/home_dashboard_data.dart';

// ─── Hijri date computation (arithmetic tabular calendar) ─────────────────────
// Based on the Fourmilab algorithm — https://www.fourmilab.ch/documents/calendar/
// Note: Uses the arithmetic tabular Islamic calendar, which may differ from
// observational calendars (Saudi, Pakistani, etc.) by 1–3 days.

const double _islamicEpoch = 1948438.5;

double _gregorianToJulianDate(int year, int month, int day) {
  int y = year;
  int m = month;
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floorToDouble();
  final b = 2 - a + (a / 4).floorToDouble();
  return (365.25 * (y + 4716)).floorToDouble() +
      (30.6001 * (m + 1)).floorToDouble() +
      day +
      b -
      1524.5;
}

double _islamicToJd(int year, int month, int day) {
  return (day +
          (29.5 * (month - 1)).ceil() +
          (year - 1) * 354 +
          ((3 + (11 * year)) / 30).floor() +
          _islamicEpoch) -
      1;
}

(int year, int month, int day) _julianDateToHijri(double jd) {
  jd = jd.floorToDouble() + 0.5;
  final year = (((30 * (jd - _islamicEpoch)) + 10646) / 10631).floor();
  final monthStartJd = _islamicToJd(year, 1, 1);
  final month = min(12, ((jd - (29 + monthStartJd)) / 29.5).ceil() + 1);
  final dayStartJd = _islamicToJd(year, month, 1);
  final day = (jd - dayStartJd).toInt() + 1;
  return (year, month, day);
}

(int year, int month, int day) _gregorianToHijri(DateTime date) {
  final jd = _gregorianToJulianDate(date.year, date.month, date.day);
  return _julianDateToHijri(jd);
}

// ─── Bangla / Bengali date helpers ────────────────────────────────────────────

const _banglaMonths = [
  'জানুয়ারি',
  'ফেব্রুয়ারি',
  'মার্চ',
  'এপ্রিল',
  'মে',
  'জুন',
  'জুলাই',
  'আগস্ট',
  'সেপ্টেম্বর',
  'অক্টোবর',
  'নভেম্বর',
  'ডিসেম্বর',
];

const _banglaWeekdays = [
  'রবিবার', // Sunday = weekday 7 in Dart (DateTime.sunday)
  'সোমবার',
  'মঙ্গলবার',
  'বুধবার',
  'বৃহস্পতিবার',
  'শুক্রবার',
  'শনিবার',
];

String _toBengaliDigits(int number) {
  const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return number.toString().split('').map((d) {
    final n = int.tryParse(d);
    return n != null ? digits[n] : d;
  }).join();
}

// ─── Arabic-Indic numerals for Hijri display ─────────────────────────────────

String _toArabicNumerals(int number) {
  const arabicNumerals = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return number.toString().split('').map((d) {
    final digit = int.tryParse(d);
    return digit != null ? arabicNumerals[digit] : d;
  }).join();
}

// ─── Hijri month names (Arabic) ───────────────────────────────────────────────

const _hijriMonthNames = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

// ─── Gregorian month / weekday names (English) ───────────────────────────────

const _gregorianMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _gregorianWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

// ─── Provider ─────────────────────────────────────────────────────────────────

final homeDateProvider = Provider<HomeDateData>((ref) {
  final now = DateTime.now();

  // Gregorian
  final gWeekday = _gregorianWeekdays[now.weekday - 1]; // Monday=1 → index 0
  final gMonth = _gregorianMonths[now.month - 1];
  final gregorianFull = '$gWeekday, ${now.day} $gMonth ${now.year}';

  // Bengali
  final bnDay = _banglaWeekdays[now.weekday % 7]; // weekday 7 (Sun) → index 0
  final bnDate = _toBengaliDigits(now.day);
  final bnMonth = _banglaMonths[now.month - 1];
  final bnYear = _toBengaliDigits(now.year);
  final bengaliFull = '$bnDay, $bnDate $bnMonth $bnYear';

  // Hijri (arithmetic tabular)
  final (hYear, hMonth, hDay) = _gregorianToHijri(now);
  final hMonthName = (hMonth >= 1 && hMonth <= 12)
      ? _hijriMonthNames[hMonth - 1]
      : '';
  final hijriFull =
      '${_toArabicNumerals(hDay)} $hMonthName ${_toArabicNumerals(hYear)}';

  return HomeDateData(
    gregorianFull: gregorianFull,
    bengaliFull: bengaliFull,
    hijriFull: hijriFull,
    hijriMonthName: hMonthName,
    isJumuah: now.weekday == DateTime.friday,
  );
});
