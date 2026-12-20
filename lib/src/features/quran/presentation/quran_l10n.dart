import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../domain/quran_daily_items.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import '../domain/surah_names.dart';

/// Small helpers for the Quran screens' words and numbers.
extension QuranL10n on BuildContext {
  bool get isBangla => Localizations.localeOf(this).languageCode == 'bn';

  /// [value] with Bangla digits in Bangla.
  String qn(Object value) => AppNumberFormatter.localizeDigits(
    '$value',
    Localizations.localeOf(this).languageCode,
  );

  /// The surah's name in the app's language (Bangla or English letters).
  String surahName(int surah) =>
      isBangla ? surahNameBn(surah) : surahNameEn(surah);

  /// "সূরা আল-কাহফ, আয়াত ৪৫".
  String surahAyahLabel(QuranRef ref) {
    final l10n = AppLocalizations.of(this);
    return l10n.quranSurahAyah(
      l10n.quranSurahName(surahName(ref.surah)),
      qn(ref.ayah),
    );
  }

  /// "২:২৫৫".
  String refLabel(QuranRef ref) => qn('${ref.surah}:${ref.ayah}');

  /// "সূরা আল-বাকারা, আয়াত ২৫৫–২৫৭"; across surahs "২:২৮৫ – ৩:৫"; one ayah
  /// as [surahAyahLabel].
  String rangeLabel(QuranRange range) {
    if (range.isSingleAyah) return surahAyahLabel(range.start);
    if (!range.isOneSurah) {
      return '${refLabel(range.start)} – ${refLabel(range.end)}';
    }
    final l10n = AppLocalizations.of(this);
    return l10n.quranRangeLabel(
      l10n.quranSurahName(surahName(range.start.surah)),
      qn(range.start.ayah),
      qn(range.end.ayah),
    );
  }

  /// "হিযব ৩" at a hizb's start, "হিযব ৩, ½" inside it.
  String hizbQuarterLabel(int quarter) {
    final l10n = AppLocalizations.of(this);
    final (:hizb, :part) = hizbOfQuarter(quarter);
    if (part == 0) return l10n.quranHizbNumber(qn(hizb));
    final fraction = switch (part) {
      1 => l10n.quranFractionQuarter,
      2 => l10n.quranFractionHalf,
      _ => l10n.quranFractionThreeQuarters,
    };
    return l10n.quranHizbQuarter(qn(hizb), fraction);
  }

  /// A daily item's name: the surah's, or "আয়াতুল কুরসি", "বাকারার শেষ দুই
  /// আয়াত", else the range.
  String dailyItemName(QuranDailyItem item) {
    final l10n = AppLocalizations.of(this);
    if (item == quranAyatulKursi) return l10n.quranAyatulKursi;
    if (item == quranBaqarahLastTwo) return l10n.quranBaqarahLastTwo;
    final range = item.range;
    return range == null ? surahName(item.surah) : rangeLabel(range);
  }

  /// The line under a daily item: when it is usually read, else its
  /// surah number.
  String dailyItemNote(QuranDailyItem item) {
    final l10n = AppLocalizations.of(this);
    return switch (quranDailyWhen(item)) {
      QuranDailyWhen.friday => l10n.quranWhenFriday,
      QuranDailyWhen.beforeSleep => l10n.quranWhenBeforeSleep,
      QuranDailyWhen.afterPrayer => l10n.quranWhenAfterPrayer,
      QuranDailyWhen.afterIsha => l10n.quranWhenAfterIsha,
      QuranDailyWhen.night => l10n.quranWhenNight,
      QuranDailyWhen.anyTime => l10n.quranWhenAnyTime,
      null => l10n.quranSurahName(qn(item.surah)),
    };
  }
}
