import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_number_formatter.dart';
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
}
