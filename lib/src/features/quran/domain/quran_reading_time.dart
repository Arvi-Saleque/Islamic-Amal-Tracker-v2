import 'quran_models.dart';

/// Rough reading pace: the whole Quran (about 77,000 words) in about 20
/// hours of moderate recitation. Only for "about N minutes left".
const quranWordsPerMinute = 65;

final _wordTotals = Expando<List<int>>('quranWordTotals');

/// Words in all ayahs before index i, for i = 0..ayahCount (worked out once
/// per loaded Quran).
List<int> _totals(QuranData data) => _wordTotals[data] ??= () {
  final totals = List<int>.filled(data.ayahCount + 1, 0);
  for (var i = 0; i < data.ayahCount; i++) {
    totals[i + 1] = totals[i] + quranWordCount(data.textAt(i));
  }
  return totals;
}();

/// Words in [text], counted by spaces. Stop marks (ۖ ۗ ۚ …) that stand
/// alone between spaces are not words.
int quranWordCount(String text) {
  var count = 0;
  for (final part in text.split(' ')) {
    if (part.runes.any(_isArabicLetter)) count++;
  }
  return count;
}

bool _isArabicLetter(int rune) =>
    (rune >= 0x0621 && rune <= 0x064A) || (rune >= 0x0671 && rune <= 0x06D3);

/// Words from ayah index [from] to [to], both included.
int quranWordsBetween(QuranData data, int from, int to) {
  if (to < from) return 0;
  final totals = _totals(data);
  return totals[to + 1] - totals[from];
}

/// About how many minutes the ayahs [from]..[to] take, at least 1.
int quranMinutesBetween(QuranData data, int from, int to) {
  final words = quranWordsBetween(data, from, to);
  final minutes = (words / quranWordsPerMinute).ceil();
  return minutes < 1 ? 1 : minutes;
}

/// Last ayah index of the surah and of the juz that hold [index].
({int surahEnd, int juzEnd}) quranSectionEnds(QuranData data, int index) {
  final surah = data.surahAt(index);
  final juz = data.juzAt(index);
  final juzEnd = juz < data.metadata.juzStarts.length
      ? data.indexOf(data.juzStart(juz + 1)) - 1
      : data.ayahCount - 1;
  return (surahEnd: surah.endIndex, juzEnd: juzEnd);
}
