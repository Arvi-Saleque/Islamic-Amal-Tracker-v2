import '../../../core/utils/app_number_formatter.dart';
import 'quran_models.dart';

/// The word search's filters (অনুসন্ধান ফিল্টার). Null = all surahs, all
/// paras, the reader's own translations; [exact] = whole words only.
class QuranFindFilter {
  const QuranFindFilter({
    this.surah,
    this.juz,
    this.translationId,
    this.exact = false,
  });

  final int? surah;
  final int? juz;
  final String? translationId;
  final bool exact;

  static const none = QuranFindFilter();

  bool get isDefault =>
      surah == null && juz == null && translationId == null && !exact;

  QuranFindFilter copyWith({
    int? Function()? surah,
    int? Function()? juz,
    String? Function()? translationId,
    bool? exact,
  }) => QuranFindFilter(
    surah: surah == null ? this.surah : surah(),
    juz: juz == null ? this.juz : juz(),
    translationId: translationId == null ? this.translationId : translationId(),
    exact: exact ?? this.exact,
  );

  @override
  bool operator ==(Object other) =>
      other is QuranFindFilter &&
      other.surah == surah &&
      other.juz == juz &&
      other.translationId == translationId &&
      other.exact == exact;

  @override
  int get hashCode => Object.hash(surah, juz, translationId, exact);
}

/// The ayah indexes of [juz] (1-based), first and last.
({int first, int last}) quranJuzIndexes(QuranData data, int juz) {
  final first = data.indexOf(data.juzStart(juz));
  final last = juz < data.metadata.juzStarts.length
      ? data.indexOf(data.juzStart(juz + 1)) - 1
      : data.ayahCount - 1;
  return (first: first, last: last);
}

/// The ayah indexes of [surah], first and last.
({int first, int last}) quranSurahIndexes(QuranData data, int surah) {
  final first = data.indexOf(QuranRef(surah, 1));
  return (first: first, last: first + data.surah(surah).ayahCount - 1);
}

/// The ayahs [filter] lets through, as one span of indexes (a surah, a
/// para or both together); null when it lets every ayah through, and an
/// empty span (first > last) when the surah is not in the para.
({int first, int last})? quranFindSpan(QuranData data, QuranFindFilter filter) {
  var first = 0;
  var last = data.ayahCount - 1;
  final surah = filter.surah;
  final juz = filter.juz;
  if (surah == null && juz == null) return null;
  if (surah != null) {
    final s = quranSurahIndexes(data, surah);
    first = s.first;
    last = s.last;
  }
  if (juz != null) {
    final j = quranJuzIndexes(data, juz);
    if (j.first > first) first = j.first;
    if (j.last < last) last = j.last;
  }
  return (first: first, last: last);
}

/// False when the filter's surah and para have no ayah in common.
bool quranFindFilterHasAyahs(QuranData data, QuranFindFilter filter) {
  final span = quranFindSpan(data, filter);
  return span == null || span.first <= span.last;
}

/// Whether [surah] shares an ayah with para [juz].
bool quranSurahInJuz(QuranData data, int surah, int juz) =>
    quranFindFilterHasAyahs(data, QuranFindFilter(surah: surah, juz: juz));

/// What is wrong with the ayah selection.
enum QuranAyahInputError { needSurah, needStart, zero, tooBig, endBeforeStart }

/// The ayah form checked: an error for each box, and the range when all is
/// well. Bangla and English digits are read the same. Nothing is corrected:
/// a wrong number is reported, not changed.
class QuranAyahInput {
  const QuranAyahInput({
    this.surahError,
    this.startError,
    this.endError,
    this.range,
  });

  final QuranAyahInputError? surahError;
  final QuranAyahInputError? startError;
  final QuranAyahInputError? endError;
  final QuranRange? range;

  bool get isValid => range != null;

  static QuranAyahInput check(
    QuranData data, {
    required int? surah,
    required String start,
    required String end,
  }) {
    final startText = AppNumberFormatter.normalizeDigits(start.trim());
    final endText = AppNumberFormatter.normalizeDigits(end.trim());
    if (surah == null) {
      return QuranAyahInput(
        surahError: startText.isEmpty && endText.isEmpty
            ? null
            : QuranAyahInputError.needSurah,
      );
    }
    final count = data.surah(surah).ayahCount;
    QuranAyahInputError? numberError(String text) {
      final n = int.tryParse(text);
      if (n == null || n < 1) return QuranAyahInputError.zero;
      if (n > count) return QuranAyahInputError.tooBig;
      return null;
    }

    if (startText.isEmpty) {
      return QuranAyahInput(
        startError: endText.isEmpty ? null : QuranAyahInputError.needStart,
        endError: endText.isEmpty ? null : numberError(endText),
      );
    }
    final startError = numberError(startText);
    final endError = endText.isEmpty ? null : numberError(endText);
    if (startError != null || endError != null) {
      return QuranAyahInput(startError: startError, endError: endError);
    }
    final a = int.parse(startText);
    final b = endText.isEmpty ? a : int.parse(endText);
    if (b < a) {
      return const QuranAyahInput(endError: QuranAyahInputError.endBeforeStart);
    }
    return QuranAyahInput(
      range: QuranRange(QuranRef(surah, a), QuranRef(surah, b)),
    );
  }
}

/// "2:255-257" (one surah) for the recently viewed ranges.
String quranRangeKey(QuranRange range) =>
    '${range.start.surah}:${range.start.ayah}-${range.end.ayah}';

/// A range from [quranRangeKey], or null when [key] is not one or [data]
/// has no such ayahs.
QuranRange? quranRangeFromKey(String key, [QuranData? data]) {
  final m = RegExp(r'^(\d{1,3}):(\d{1,3})-(\d{1,3})$').firstMatch(key);
  if (m == null) return null;
  final surah = int.parse(m.group(1)!);
  final a = int.parse(m.group(2)!);
  final b = int.parse(m.group(3)!);
  if (surah < 1 || a < 1 || b < a) return null;
  final range = QuranRange(QuranRef(surah, a), QuranRef(surah, b));
  if (data == null) return range;
  return data.validRange(range.start, range.end) == null ? null : range;
}

// ---------------------------------------------------------------------------
// Highlighting

/// Letters and marks of Bangla, Arabic and Latin text (and digits): what a
/// whole word is made of.
bool quranIsWordChar(int unit) =>
    (unit >= 0x30 && unit <= 0x39) ||
    (unit >= 0x41 && unit <= 0x5A) ||
    (unit >= 0x61 && unit <= 0x7A) ||
    (unit >= 0xC0 && unit <= 0x24F) ||
    (unit >= 0x0980 && unit <= 0x09FF) ||
    (unit >= 0x0600 && unit <= 0x06FF) ||
    (unit >= 0x0750 && unit <= 0x077F) ||
    unit == 0x200C ||
    unit == 0x200D;

/// A code unit that belongs to the letter before it: Bangla vowel signs,
/// hasanta, nukta and nasal marks, Arabic harakat, zero-width joiners.
bool _isJoining(int unit) =>
    (unit >= 0x0981 && unit <= 0x0983) ||
    unit == 0x09BC ||
    (unit >= 0x09BE && unit <= 0x09CD) ||
    unit == 0x09D7 ||
    (unit >= 0x0610 && unit <= 0x061A) ||
    (unit >= 0x064B && unit <= 0x065F) ||
    unit == 0x0670 ||
    (unit >= 0x06D6 && unit <= 0x06ED) ||
    unit == 0x200C ||
    unit == 0x200D;

/// [start]..[end] widened so it neither starts nor ends inside a letter
/// with its signs, or inside a Bangla conjunct (a hasanta joins the next
/// consonant), so a highlight never splits what is drawn as one shape.
(int, int) quranWholeClusters(String text, int start, int end) {
  var s = start;
  var e = end;
  while (s > 0 &&
      (_isJoining(text.codeUnitAt(s)) || text.codeUnitAt(s - 1) == 0x09CD)) {
    s--;
  }
  while (e < text.length &&
      (_isJoining(text.codeUnitAt(e)) || text.codeUnitAt(e - 1) == 0x09CD)) {
    e++;
  }
  return (s, e);
}

/// Text as the meaning search reads it, letter for letter (the same
/// length as [text], so offsets line up): lower case, composed Bangla
/// letters written the stored way.
String _foldSameLength(String text) {
  final lower = text.toLowerCase();
  if (lower.length != text.length) return text;
  return lower;
}

/// Where [words] stand in [plain] (a translation without tags), sorted
/// and not overlapping; with [exact] only where a whole word matches.
List<(int, int)> quranHighlightRanges(
  String plain,
  List<String> words, {
  bool exact = false,
}) {
  if (plain.isEmpty || words.isEmpty) return const [];
  final hay = _foldSameLength(plain);
  // The query is normalized with composed letters; the text may store
  // them as two units, so look for both spellings.
  final needles = <String>{
    for (final w in words) ...[
      w,
      w
          .replaceAll('\u09DF', '\u09AF\u09BC')
          .replaceAll('\u09DC', '\u09A1\u09BC')
          .replaceAll('\u09DD', '\u09A2\u09BC'),
    ],
  }..removeWhere((w) => w.isEmpty);
  final found = <(int, int)>[];
  for (final w in needles) {
    var from = 0;
    while (true) {
      final at = hay.indexOf(w, from);
      if (at < 0) break;
      final end = at + w.length;
      final ok =
          !exact ||
          ((at == 0 || !quranIsWordChar(hay.codeUnitAt(at - 1))) &&
              (end == hay.length || !quranIsWordChar(hay.codeUnitAt(end))));
      if (ok) found.add(quranWholeClusters(plain, at, end));
      from = at + 1;
    }
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  final merged = <(int, int)>[];
  for (final r in found) {
    if (merged.isNotEmpty && r.$1 <= merged.last.$2) {
      final last = merged.removeLast();
      merged.add((last.$1, r.$2 > last.$2 ? r.$2 : last.$2));
    } else {
      merged.add(r);
    }
  }
  return merged;
}

/// A part of [plain] around the first highlight, cut at spaces, with the
/// highlights moved to match. [before] and [after] are rough lengths.
({String text, List<(int, int)> marks, bool cutStart, bool cutEnd})
quranSnippet(
  String plain,
  List<(int, int)> marks, {
  int before = 60,
  int after = 140,
}) {
  if (marks.isEmpty || plain.length <= before + after) {
    return (text: plain, marks: marks, cutStart: false, cutEnd: false);
  }
  var from = marks.first.$1 - before;
  var to = marks.first.$2 + after;
  if (from <= 0) {
    from = 0;
  } else {
    final space = plain.indexOf(' ', from);
    from = space < 0 || space >= marks.first.$1 ? from : space + 1;
  }
  if (to >= plain.length) {
    to = plain.length;
  } else {
    final space = plain.lastIndexOf(' ', to);
    to = space <= marks.first.$2 ? to : space;
  }
  (from, to) = quranWholeClusters(plain, from, to);
  return (
    text: plain.substring(from, to),
    marks: [
      for (final m in marks)
        if (m.$1 >= from && m.$2 <= to) (m.$1 - from, m.$2 - from),
    ],
    cutStart: from > 0,
    cutEnd: to < plain.length,
  );
}
