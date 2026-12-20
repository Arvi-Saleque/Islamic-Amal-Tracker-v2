import 'quran_translation.dart';

/// One ayah found by the words of a translation.
class QuranMeaningHit {
  const QuranMeaningHit({required this.index, required this.translation});

  /// The ayah's index in the Quran (0 = 1:1).
  final int index;

  /// The translation whose text matched (the first one, when several do).
  final QuranTranslation translation;
}

/// What a search of the translations found: the first
/// [QuranMeaningSearch.maxResults] hits in the Quran's order, and how many
/// ayahs matched in all.
class QuranMeaningResult {
  const QuranMeaningResult({this.hits = const [], this.total = 0});

  final List<QuranMeaningHit> hits;
  final int total;
}

/// Finds ayahs whose translation has every word of the query, in any
/// order (Bangla or English, any case). Each translation's text is
/// prepared once, on its first search, and kept.
class QuranMeaningSearch {
  static const maxResults = 200;

  /// Shorter words are left out of the query (they match nearly
  /// everything).
  static const minWordLength = 2;

  final _prepared = <QuranTranslation, List<String>>{};

  /// [first]..[last] (ayah indexes) narrow the search to a surah or a
  /// para; [exact] matches whole words only ("ধৈর্য" then does not find
  /// "ধৈর্যশীল").
  QuranMeaningResult search(
    String query,
    List<QuranTranslation> sources, {
    int? first,
    int? last,
    bool exact = false,
  }) {
    final words = queryWords(query);
    if (words.isEmpty || sources.isEmpty) return const QuranMeaningResult();
    final count = sources.first.texts.length;
    final hits = <QuranMeaningHit>[];
    var total = 0;
    final texts = [for (final t in sources) _textsOf(t)];
    final spaced = [for (final w in words) ' $w '];
    final from = (first ?? 0).clamp(0, count);
    final to = (last ?? count - 1).clamp(-1, count - 1);
    for (var i = from; i <= to; i++) {
      for (var s = 0; s < sources.length; s++) {
        final text = texts[s][i];
        final matched = exact
            ? spaced.every(' $text '.contains)
            : words.every(text.contains);
        if (matched) {
          total++;
          if (hits.length < maxResults) {
            hits.add(QuranMeaningHit(index: i, translation: sources[s]));
          }
          break;
        }
      }
    }
    return QuranMeaningResult(hits: hits, total: total);
  }

  List<String> _textsOf(QuranTranslation t) =>
      _prepared[t] ??= [for (final text in t.texts) normalize(text)];

  /// The query's words, normalized, without the very short ones.
  static List<String> queryWords(String query) => [
    for (final w in normalize(query).split(' '))
      if (w.runes.length >= minWordLength) w,
  ];

  /// Text reduced for matching: tags out, lower case, Bangla letters
  /// written one way (য় and ড়/ঢ় precomposed or not), punctuation and
  /// zero-width marks out, spaces joined.
  static String normalize(String text) => text
      .replaceAll(RegExp('<[^>]*>'), ' ')
      .toLowerCase()
      .replaceAll('\u09AF\u09BC', '\u09DF')
      .replaceAll('\u09A1\u09BC', '\u09DC')
      .replaceAll('\u09A2\u09BC', '\u09DD')
      .replaceAll(RegExp('[\u200B-\u200D\uFEFF]'), '')
      .replaceAll(RegExp(r'''[.,;:!?'"“”‘’`()\[\]{}«»।॥\-–—/\\|*_~]'''), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Where [text] (a translation as stored) first holds one of [words],
  /// as character offsets into the tag-free text: for a short excerpt
  /// around the match. Null when none is found there.
  static ({String plain, int start, int end})? firstMatch(
    String text,
    List<String> words,
  ) {
    final plain = text
        .replaceAll(RegExp('<[^>]*>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final lower = plain
        .toLowerCase()
        .replaceAll('\u09AF\u09BC', '\u09DF')
        .replaceAll('\u09A1\u09BC', '\u09DC')
        .replaceAll('\u09A2\u09BC', '\u09DD');
    // Same length only when no composed letter changed; otherwise the
    // offsets would not line up, so match on the original then.
    final haystack = lower.length == plain.length ? lower : plain.toLowerCase();
    var best = -1;
    var bestEnd = -1;
    for (final w in words) {
      final at = haystack.indexOf(w);
      if (at >= 0 && (best < 0 || at < best)) {
        best = at;
        bestEnd = at + w.length;
      }
    }
    if (best < 0) return null;
    return (plain: plain, start: best, end: bestEnd);
  }
}
