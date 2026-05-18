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

// ─── Bangla solar (Bangla Saal) calendar ──────────────────────────────────────
// Approximate Gregorian start dates for each Bangla month.
// Index 0 = বৈশাখ (Baishakh, starts ~Apr 14),
// Index 11 = চৈত্র (Chaitra, starts ~Mar 14).
const _banglaCalMonths = [
  'বৈশাখ', // 0 — Apr 14
  'জ্যৈষ্ঠ', // 1 — May 15
  'আষাঢ়', // 2 — Jun 15
  'শ্রাবণ', // 3 — Jul 16
  'ভাদ্র', // 4 — Aug 16
  'আশ্বিন', // 5 — Sep 16
  'কার্তিক', // 6 — Oct 16
  'অগ্রহায়ণ', // 7 — Nov 15
  'পৌষ', // 8 — Dec 15
  'মাঘ', // 9 — Jan 14
  'ফাল্গুন', // 10 — Feb 13
  'চৈত্র', // 11 — Mar 14
];

// Gregorian (month, day) when each Bangla month starts.
// Months 0–8 fall in the same Gregorian year as Bangla new year (Apr–Dec).
// Months 9–11 fall in the following Gregorian year (Jan–Mar).
const _banglaStartGM = [4, 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3];
// Updated start days: কার্তিক=Oct 17, অগ্রহায়ণ=Nov 16, পৌষ=Dec 16
const _banglaStartGD = [14, 15, 15, 16, 16, 16, 17, 16, 16, 14, 13, 14];

String _computeBanglaDate(DateTime g) {
  final isAfterNewYear =
      g.month > 4 || (g.month == 4 && g.day >= _banglaStartGD[0]);

  // Bangla year: the year whose Baishakh falls in Gregorian year:
  //   banglaYear + 593 ≈ Gregorian year of Baishakh
  final banglaYear = isAfterNewYear ? g.year - 593 : g.year - 594;

  int banglaMonth = -1;
  int banglaDay = 0;

  if (isAfterNewYear) {
    // Date is in Apr–Dec: search months 0–8 in reverse.
    for (int i = 8; i >= 0; i--) {
      final sm = _banglaStartGM[i];
      final sd = _banglaStartGD[i];
      if (g.month > sm || (g.month == sm && g.day >= sd)) {
        banglaMonth = i;
        final start = DateTime(g.year, sm, sd);
        banglaDay = g.difference(start).inDays + 1;
        break;
      }
    }
  } else {
    // Date is in Jan–Mar: search months 9–11 in reverse.
    for (int i = 11; i >= 9; i--) {
      final sm = _banglaStartGM[i];
      final sd = _banglaStartGD[i];
      if (g.month > sm || (g.month == sm && g.day >= sd)) {
        banglaMonth = i;
        final start = DateTime(g.year, sm, sd);
        banglaDay = g.difference(start).inDays + 1;
        break;
      }
    }
    if (banglaMonth == -1) {
      // Before মাঘ (Jan 14) — still in পৌষ from December of the previous year.
      banglaMonth = 8; // পৌষ
      final start = DateTime(g.year - 1, 12, _banglaStartGD[8]);
      banglaDay = g.difference(start).inDays + 1;
    }
  }

  return '${_toBengaliDigits(banglaDay)} ${_banglaCalMonths[banglaMonth]} '
      '${_toBengaliDigits(banglaYear)}';
}

// ─── Bangla / Bengali script helpers ──────────────────────────────────────────

const _banglaGregorianMonths = [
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
  'রবিবার', // Sunday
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

  // Gregorian full: "Monday, 18 May 2026"
  final gWeekday = _gregorianWeekdays[now.weekday - 1];
  final gMonth = _gregorianMonths[now.month - 1];
  final gregorianFull = '$gWeekday, ${now.day} $gMonth ${now.year}';

  // Gregorian short: "18 May 2026"
  final gregorianShort = '${now.day} $gMonth ${now.year}';

  // Bengali (Gregorian months in Bangla script): "সোমবার, ১৮ মে ২০২৬"
  final bnDay = _banglaWeekdays[now.weekday % 7];
  final bnDate = _toBengaliDigits(now.day);
  final bnMonth = _banglaGregorianMonths[now.month - 1];
  final bnYear = _toBengaliDigits(now.year);
  final bengaliFull = '$bnDay, $bnDate $bnMonth $bnYear';

  // Bangla solar calendar: "৪ জ্যৈষ্ঠ ১৪৩৩"
  final bengaliBanglaFull = _computeBanglaDate(now);

  // Hijri (arithmetic tabular)
  final (hYear, hMonth, hDay) = _gregorianToHijri(now);
  final hMonthName = (hMonth >= 1 && hMonth <= 12)
      ? _hijriMonthNames[hMonth - 1]
      : '';
  final hijriFull =
      '${_toArabicNumerals(hDay)} $hMonthName ${_toArabicNumerals(hYear)}';

  return HomeDateData(
    gregorianFull: gregorianFull,
    gregorianShort: gregorianShort,
    bengaliFull: bengaliFull,
    bengaliBanglaFull: bengaliBanglaFull,
    hijriFull: hijriFull,
    hijriMonthName: hMonthName,
    isJumuah: now.weekday == DateTime.friday,
    gregorianDayName: gWeekday,
    gregorianMonthName: gMonth,
    banglaWeekday: bnDay,
  );
});
