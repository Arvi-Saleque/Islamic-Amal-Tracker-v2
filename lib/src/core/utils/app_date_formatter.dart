import 'dart:math' show min;
import 'package:intl/intl.dart';

import 'app_number_formatter.dart';

class AppDateFormatter {
  // ─── Hijri date computation (arithmetic tabular calendar) ─────────────────────
  static const double _islamicEpoch = 1948438.5;

  static double _gregorianToJulianDate(int year, int month, int day) {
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

  static double _islamicToJd(int year, int month, int day) {
    return (day +
            (29.5 * (month - 1)).ceil() +
            (year - 1) * 354 +
            ((3 + (11 * year)) / 30).floor() +
            _islamicEpoch) -
        1;
  }

  static (int year, int month, int day) _julianDateToHijri(double jd) {
    jd = jd.floorToDouble() + 0.5;
    final year = (((30 * (jd - _islamicEpoch)) + 10646) / 10631).floor();
    final monthStartJd = _islamicToJd(year, 1, 1);
    final month = min(12, ((jd - (29 + monthStartJd)) / 29.5).ceil() + 1);
    final dayStartJd = _islamicToJd(year, month, 1);
    final day = (jd - dayStartJd).toInt() + 1;
    return (year, month, day);
  }

  static (int year, int month, int day) gregorianToHijri(
    DateTime date, {
    int offsetDays = -1,
  }) {
    final target = date.add(Duration(days: offsetDays));
    final jd = _gregorianToJulianDate(target.year, target.month, target.day);
    return _julianDateToHijri(jd);
  }

  // ─── Bangla solar (Bangla Saal) calendar ──────────────────────────────────────
  static const _banglaCalMonths = [
    'বৈশাখ',
    'জ্যৈষ্ঠ',
    'আষাঢ়',
    'শ্রাবণ',
    'ভাদ্র',
    'আশ্বিন',
    'কার্তিক',
    'অগ্রহায়ণ',
    'পৌষ',
    'মাঘ',
    'ফাল্গুন',
    'চৈত্র',
  ];

  static const _banglaStartGM = [4, 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3];
  static const _banglaStartGD = [
    14,
    15,
    15,
    16,
    16,
    16,
    17,
    16,
    16,
    14,
    13,
    14,
  ];

  /// The Bangla months in English letters (the English home header shows
  /// the Bangla date as "6 Agrahayan", 2026-11-21).
  static const banglaCalMonthsEnglish = [
    'Boishakh',
    'Joishtho',
    'Asharh',
    'Shrabon',
    'Bhadro',
    'Ashwin',
    'Kartik',
    'Agrahayan',
    'Poush',
    'Magh',
    'Falgun',
    'Choitro',
  ];

  /// [computeBanglaDate] in English letters and digits: "6 Agrahayan 1433".
  static String computeBanglaDateEnglish(DateTime g) {
    final parts = computeBanglaDate(g).split(' ');
    final month = _banglaCalMonths.indexOf(parts[1]);
    return [
      AppNumberFormatter.normalizeDigits(parts[0]),
      month < 0 ? parts[1] : banglaCalMonthsEnglish[month],
      AppNumberFormatter.normalizeDigits(parts[2]),
    ].join(' ');
  }

  static String computeBanglaDate(DateTime g) {
    final dateOnly = DateTime(g.year, g.month, g.day);
    final isAfterNewYear =
        dateOnly.month > 4 ||
        (dateOnly.month == 4 && dateOnly.day >= _banglaStartGD[0]);
    final banglaYear = isAfterNewYear
        ? dateOnly.year - 593
        : dateOnly.year - 594;

    int banglaMonth = -1;
    int banglaDay = 0;

    if (isAfterNewYear) {
      for (int i = 8; i >= 0; i--) {
        final sm = _banglaStartGM[i];
        final sd = _banglaStartGD[i];
        if (dateOnly.month > sm ||
            (dateOnly.month == sm && dateOnly.day >= sd)) {
          banglaMonth = i;
          final start = DateTime(dateOnly.year, sm, sd);
          banglaDay = dateOnly.difference(start).inDays + 1;
          break;
        }
      }
    } else {
      for (int i = 11; i >= 9; i--) {
        final sm = _banglaStartGM[i];
        final sd = _banglaStartGD[i];
        if (dateOnly.month > sm ||
            (dateOnly.month == sm && dateOnly.day >= sd)) {
          banglaMonth = i;
          final start = DateTime(dateOnly.year, sm, sd);
          banglaDay = dateOnly.difference(start).inDays + 1;
          break;
        }
      }
      if (banglaMonth == -1) {
        banglaMonth = 8; // পৌষ
        final start = DateTime(dateOnly.year - 1, 12, _banglaStartGD[8]);
        banglaDay = dateOnly.difference(start).inDays + 1;
      }
    }

    return '${toBengaliDigits(banglaDay)} ${_banglaCalMonths[banglaMonth]} ${toBengaliDigits(banglaYear)}';
  }

  // ─── Bangla / Bengali script helpers ──────────────────────────────────────────
  static const banglaGregorianMonths = [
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

  static const banglaWeekdays = [
    'রবিবার',
    'সোমবার',
    'মঙ্গলবার',
    'বুধবার',
    'বৃহস্পতিবার',
    'শুক্রবার',
    'শনিবার', // starts Sunday
  ];

  static String toBengaliDigits(int number) {
    const digits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    return number.toString().split('').map((d) {
      final n = int.tryParse(d);
      return n != null ? digits[n] : d;
    }).join();
  }

  // ─── Arabic-Indic numerals for Hijri display ─────────────────────────────────
  static String toArabicNumerals(int number) {
    const arabicNumerals = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number.toString().split('').map((d) {
      final digit = int.tryParse(d);
      return digit != null ? arabicNumerals[digit] : d;
    }).join();
  }

  // ─── Hijri month names (Arabic) ───────────────────────────────────────────────
  static const hijriMonthNames = [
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

  // ─── Hijri month names (Bengali) ──────────────────────────────────────────────
  static const hijriMonthNamesBengali = [
    'মহররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জমাদিউস সানি',
    'রজব',
    'শাবান',
    'রমজান',
    'শওয়াল',
    'জিলকদ',
    'জিলহজ',
  ];

  // ─── Hijri month names (English) ──────────────────────────────────────────────
  static const hijriMonthNamesEnglish = [
    'Muharram',
    'Safar',
    'Rabi\' al-Awwal',
    'Rabi\' al-Thani',
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    'Sha\'ban',
    'Ramadan',
    'Shawwal',
    'Dhu al-Qa\'dah',
    'Dhu al-Hijjah',
  ];

  static String formatGregorianMonth(DateTime date) {
    return DateFormat('MMMM').format(date);
  }

  static String formatGregorianWeekday(DateTime date) {
    return DateFormat('EEEE').format(date);
  }
}
