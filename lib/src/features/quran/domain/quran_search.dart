import '../../../core/utils/app_number_formatter.dart';
import '../../dua/utils/dua_search_helper.dart';
import 'quran_models.dart';
import 'surah_names.dart';

/// What the Quran search found.
class QuranSearchResult {
  const QuranSearchResult({
    this.ref,
    this.range,
    this.page,
    this.juz,
    this.surahs = const [],
    this.ayahIndexes = const [],
    this.ayahTotal = 0,
  });

  /// "2:255", "২:২৫৫" or "2 255": that ayah.
  final QuranRef? ref;

  /// "2:255-257", "বাকারা ২৫৫-২৫৭", "সূরা কাহফ ১ থেকে ১০", "2:285-3:5":
  /// those ayahs. A single ayah by name ("বাকারা ২৫৫") comes as [ref].
  final QuranRange? range;

  /// "পৃষ্ঠা 302" / "page 302" / "p302".
  final int? page;

  /// "পারা 30" / "juz 30".
  final int? juz;

  /// Surahs whose number or name (Bangla, English, Arabic) matches.
  final List<SurahInfo> surahs;

  /// Ayahs whose Arabic text contains the (normalized) query, first
  /// [QuranSearch.maxAyahResults]; [ayahTotal] counts them all.
  final List<int> ayahIndexes;
  final int ayahTotal;

  bool get isEmpty =>
      ref == null &&
      range == null &&
      page == null &&
      juz == null &&
      surahs.isEmpty &&
      ayahIndexes.isEmpty;
}

/// Searches surah names, references, pages, juz and the Arabic text.
/// The normalized text (marks removed, alef forms joined, as the dua
/// search does) is built on the first Arabic search and kept.
class QuranSearch {
  QuranSearch(this.data);

  final QuranData data;
  List<String>? _normalized;

  static const maxAyahResults = 200;

  static final _refPattern = RegExp(r'^(\d{1,3})\s*[:.\-/ ]\s*(\d{1,3})$');
  static final _pagePattern = RegExp(
    r'^(?:page|pg|p|পৃষ্ঠা|পৃ|পেজ)\s*\.?\s*(\d{1,3})$',
  );
  static final _juzPattern = RegExp(
    r'^(?:juz|para|পারা|জুজ|পারা নং)\s*(\d{1,2})$',
  );
  static const _to = r'\s*(?:-|–|—|~|থেকে|হতে|to)\s*';
  static final _rangePattern = RegExp(
    '^(\\d{1,3})\\s*[:.]\\s*(\\d{1,3})$_to(?:(\\d{1,3})\\s*[:.]\\s*)?(\\d{1,3})'
    r'(?:\s*পর্যন্ত)?$',
  );
  static final _namedPattern = RegExp(
    '^(.*?\\D)\\s*(\\d{1,3})(?:$_to(\\d{1,3}))?(?:\\s*পর্যন্ত)?\$',
  );
  static final _surahWord = RegExp(r'^(?:সূরা|সুরা|surah|surat|sura)\s*');
  static final _ayahWord = RegExp(
    '\\s*(?:নং\\s*)?(?:আ(?:\u09DF|\u09AF\u09BC)াত|ayahs?|ayat|aya|verses?)'
    '\\s*(?:নং)?\$',
  );
  static final _arabicLetter = RegExp('[\u0621-\u064A\u0671-\u06D3]');

  /// [first]..[last] (ayah indexes) narrow the Arabic text search to a
  /// surah or a para; [exact] finds whole Arabic words only.
  QuranSearchResult search(
    String query, {
    int? first,
    int? last,
    bool exact = false,
  }) {
    final raw = AppNumberFormatter.normalizeDigits(
      query.trim().replaceAll(RegExp(r'\s+'), ' '),
    ).toLowerCase();
    if (raw.isEmpty) return const QuranSearchResult();

    if (_arabicLetter.hasMatch(raw)) {
      final surahs = _surahsByArabicName(raw);
      final (indexes, total) = _searchArabic(
        raw,
        first: first,
        last: last,
        exact: exact,
      );
      return QuranSearchResult(
        surahs: surahs,
        ayahIndexes: indexes,
        ayahTotal: total,
      );
    }

    QuranRef? ref;
    final refMatch = _refPattern.firstMatch(raw);
    if (refMatch != null) {
      final candidate = QuranRef(
        int.parse(refMatch.group(1)!),
        int.parse(refMatch.group(2)!),
      );
      if (data.isValid(candidate)) ref = candidate;
    }

    QuranRange? range;
    final rangeMatch = _rangePattern.firstMatch(raw);
    if (rangeMatch != null) {
      final s1 = int.parse(rangeMatch.group(1)!);
      final start = QuranRef(s1, int.parse(rangeMatch.group(2)!));
      final s2 = rangeMatch.group(3) == null
          ? s1
          : int.parse(rangeMatch.group(3)!);
      final end = QuranRef(s2, int.parse(rangeMatch.group(4)!));
      range = data.validRange(start, end);
    }

    int? page;
    final pageMatch = _pagePattern.firstMatch(raw);
    if (pageMatch != null) {
      final n = int.parse(pageMatch.group(1)!);
      if (n >= 1 && n <= QuranData.pageCount) page = n;
    }

    int? juz;
    final juzMatch = _juzPattern.firstMatch(raw);
    if (juzMatch != null) {
      final n = int.parse(juzMatch.group(1)!);
      if (n >= 1 && n <= QuranData.juzCount) juz = n;
    }

    if (ref == null && range == null && page == null && juz == null) {
      final named = _byName(raw);
      if (named is QuranRef) ref = named;
      if (named is QuranRange) range = named;
    }

    final surahs = <SurahInfo>[];
    final number = int.tryParse(raw);
    if (number != null && number >= 1 && number <= QuranData.surahCount) {
      surahs.add(data.surah(number));
    }
    if (ref == null && range == null && page == null && juz == null) {
      final key = _nameKey(raw);
      if (key.isNotEmpty) {
        for (final s in data.surahs) {
          if (surahs.contains(s)) continue;
          if (_surahKeys(s).any((k) => k.contains(key))) surahs.add(s);
        }
      }
    }

    return QuranSearchResult(
      ref: ref,
      range: range,
      page: page,
      juz: juz,
      surahs: surahs,
    );
  }

  /// Surahs whose number or name (Bangla and its other spellings, English,
  /// Arabic) matches [query], in the Quran's order; all of them for an
  /// empty query. Used by the surah picker; reads no ayah text.
  List<SurahInfo> surahsMatching(String query) {
    final raw = AppNumberFormatter.normalizeDigits(query.trim()).toLowerCase();
    if (raw.isEmpty) return data.surahs;
    if (_arabicLetter.hasMatch(raw)) return _surahsByArabicName(raw);
    final number = int.tryParse(raw);
    if (number != null) {
      return [
        for (final s in data.surahs)
          if ('${s.number}'.startsWith(raw)) s,
      ];
    }
    final key = _nameKey(raw.replaceFirst(_surahWord, ''));
    if (key.isEmpty) return data.surahs;
    return [
      for (final s in data.surahs)
        if (_surahKeys(
          s,
        ).any((k) => k.contains(key) || _withoutAl(k).contains(key)))
          s,
    ];
  }

  /// "বাকারা ২৫৫" → that ayah, "সূরা কাহফ আয়াত ১-১০" → that range; null
  /// when the words before the numbers name no single surah.
  Object? _byName(String raw) {
    final match = _namedPattern.firstMatch(raw);
    if (match == null) return null;
    final name = match
        .group(1)!
        .replaceFirst(_ayahWord, '')
        .replaceFirst(_surahWord, '')
        .trim();
    final surah = _singleSurahNamed(name);
    if (surah == null) return null;
    final first = QuranRef(surah.number, int.parse(match.group(2)!));
    final lastAyah = match.group(3);
    if (lastAyah == null) return data.isValid(first) ? first : null;
    final last = QuranRef(surah.number, int.parse(lastAyah));
    final range = data.validRange(first, last);
    if (range != null && range.isSingleAyah) return range.start;
    return range;
  }

  /// The one surah [name] means: a name equal to it, else the only one
  /// containing it.
  SurahInfo? _singleSurahNamed(String name) {
    final key = _nameKey(name);
    if (key.length < 2) return null;
    final equal = [
      for (final s in data.surahs)
        if (_surahKeys(s).any((k) => k == key || _withoutAl(k) == key)) s,
    ];
    if (equal.length == 1) return equal.single;
    if (equal.length > 1) return null;
    final containing = [
      for (final s in data.surahs)
        if (_surahKeys(s).any((k) => k.contains(key))) s,
    ];
    return containing.length == 1 ? containing.single : null;
  }

  static String _withoutAl(String key) => key.replaceFirst(
    RegExp(r'^(?:আল|আন|আর|আত|আশ|আস|আয|আদ|al|an|ar|at|ash|as|az|ad)'),
    '',
  );

  /// A name reduced for matching: lower case, no "al-"/"আল-" style
  /// prefix marks, hyphens, apostrophes or spaces.
  /// Long and short vowels are read alike (ইয়াসীন = ইয়াসিন, Yaseen =
  /// Yasin), so a spelling the user remembers still finds the surah.
  static String _nameKey(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[\s\-'’`ʼ.]"), '')
      .replaceAll('\u09DF', '\u09AF\u09BC')
      .replaceAll('\u09C0', '\u09BF')
      .replaceAll('\u09C2', '\u09C1')
      .replaceAll('\u0988', '\u0987')
      .replaceAll('\u098A', '\u0989')
      .replaceAll('ee', 'i')
      .replaceAll('oo', 'u')
      .replaceAllMapped(RegExp(r'([a-z])\1+'), (m) => m.group(1)!);

  static Iterable<String> _surahKeys(SurahInfo s) => [
    _nameKey(surahNameBn(s.number)),
    for (final alt in surahAltNamesBn[s.number] ?? const <String>[])
      _nameKey(alt),
    _nameKey(surahNameEn(s.number)),
    _nameKey(s.nameTranslit),
    _nameKey(s.nameEnMeaning),
  ];

  List<SurahInfo> _surahsByArabicName(String query) {
    final q = DuaSearchHelper.normalizeArabic(query);
    if (q.isEmpty) return const [];
    return [
      for (final s in data.surahs)
        if (DuaSearchHelper.normalizeArabic(s.nameAr).contains(q)) s,
    ];
  }

  /// Alef left out and ta marbuta as ha, so "الكتاب" finds ٱلْكِتَـٰبُ
  /// (written with a superscript alef, removed by the normalizer).
  static String _loose(String normalized) =>
      normalized.replaceAll('ا', '').replaceAll('ة', 'ه');

  (List<int>, int) _searchArabic(
    String query, {
    int? first,
    int? last,
    bool exact = false,
  }) {
    final q = _loose(DuaSearchHelper.normalizeArabic(query));
    if (q.length < 2) return (const [], 0);
    final normalized = _normalized ??= [
      for (var i = 0; i < data.ayahCount; i++)
        _loose(DuaSearchHelper.normalizeArabic(data.textAt(i))),
    ];
    final found = <int>[];
    var total = 0;
    final from = (first ?? 0).clamp(0, normalized.length);
    final to = (last ?? normalized.length - 1).clamp(-1, normalized.length - 1);
    final spaced = ' $q ';
    for (var i = from; i <= to; i++) {
      final text = normalized[i];
      if (exact ? ' $text '.contains(spaced) : text.contains(q)) {
        total++;
        if (found.length < maxAyahResults) found.add(i);
      }
    }
    return (found, total);
  }
}
