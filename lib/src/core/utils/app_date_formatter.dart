import 'package:intl/intl.dart';

import 'app_number_formatter.dart';
import 'hijri_calendar.dart';

class AppDateFormatter {
  // ─── Hijri date ───────────────────────────────────────────────────────────────
  /// Today's Hijri date for the user's location (see [HijriCalendar]).
  /// [offsetDays] defaults to the offset resolved for the saved location.
  static (int year, int month, int day) gregorianToHijri(
    DateTime date, {
    int? offsetDays,
  }) {
    return HijriCalendar.fromGregorian(date, offsetDays: offsetDays);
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
