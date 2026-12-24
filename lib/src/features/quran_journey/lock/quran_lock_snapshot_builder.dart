import 'dart:ui' show Color;

import '../../../core/theme/app_theme_tokens.dart';
import '../../dua/presentation/widgets/quran_arabic_text.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/domain/quran_translation.dart';
import '../../quran/domain/surah_names.dart';
import 'quran_lock_snapshot.dart';

/// How many ayahs a snapshot carries: a long session never runs out on the
/// lock screen, and the JSON stays small (40 long ayahs with a translation
/// are about 60 KB).
const quranLockSnapshotAyahs = 40;

/// The theme's colours for the lock screen: the page, a card, the text, the
/// muted text, the accent and the text on it, and a border.
QuranLockPalette quranLockPaletteFrom(AppThemeTokens t) {
  int c(Color color) => color.toARGB32();
  return QuranLockPalette(
    background: c(t.pageBackground),
    surface: c(t.cardBackground),
    text: c(t.textPrimary),
    muted: c(t.textSecondary),
    accent: c(t.primaryAccent),
    onAccent: c(t.textInverse),
    border: c(t.borderColor),
    dark: t.pageBackground.computeLuminance() < 0.35,
  );
}

/// The snapshot for a session that starts at [start]: up to [count] ayahs,
/// never past [end] (the journey's last ayah) or the end of the Quran.
QuranLockSnapshot buildQuranLockSnapshot({
  required QuranData data,
  required QuranRef start,
  QuranRef? end,
  int count = quranLockSnapshotAyahs,
  QuranTranslation? translation,
  required String fontFamily,
  required double arabicSize,
  required double translationSize,
  required QuranLockPalette palette,
  required bool bangla,
  required String ownerId,
  required int targetSeconds,
  int doneSecondsToday = 0,
  required String dayKey,
  DateTime? now,
}) {
  final labels = QuranLockLabels.forLanguage(bangla: bangla);
  final first = data.indexOf(data.clamp(start));
  var last = data.ayahCount - 1;
  if (end != null) last = data.indexOf(data.clamp(end));
  if (last < first) last = first;
  final upTo = (first + count - 1).clamp(first, last);
  final ayahs = <QuranLockAyah>[
    for (var i = first; i <= upTo; i++)
      _ayah(data, i, translation, fontFamily, labels, bangla),
  ];
  return QuranLockSnapshot(
    ownerId: ownerId,
    createdAt: now ?? DateTime.now(),
    ayahs: ayahs,
    startIndex: 0,
    targetSeconds: targetSeconds,
    doneSecondsToday: doneSecondsToday,
    dayKey: dayKey,
    fontFamily: fontFamily,
    fontAsset: quranLockFontAssets[fontFamily],
    arabicSize: arabicSize,
    translationSize: translationSize,
    palette: palette,
    labels: labels,
    bangla: bangla,
  );
}

/// A translation without its note marks ("[১]", "[2]") and tags: the lock
/// screen shows no notes.
String? quranLockPlainTranslation(String? text) {
  if (text == null) return null;
  final plain = text
      .replaceAll(RegExp(r'\s*\[[০-৯0-9]+\]'), '')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .trim();
  return plain.isEmpty ? null : plain;
}

QuranLockAyah _ayah(
  QuranData data,
  int index,
  QuranTranslation? translation,
  String fontFamily,
  QuranLockLabels labels,
  bool bangla,
) {
  final ref = data.refAt(index);
  final name = bangla ? surahNameBn(ref.surah) : surahNameEn(ref.surah);
  return QuranLockAyah(
    ref: ref,
    arabic: QuranArabicText.displayTextFor(data.textAt(index), fontFamily),
    translation: quranLockPlainTranslation(translation?.textAt(index)),
    surahLabel: '$name · ${labels.number(ref.ayah)}',
  );
}
