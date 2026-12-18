import '../../../core/utils/app_number_formatter.dart';
import '../../dua/utils/dua_search_helper.dart';
import 'quran_models.dart';
import 'surah_names.dart';

/// What the Quran search found.
class QuranSearchResult {
  const QuranSearchResult({
    this.ref,
    this.page,
    this.juz,
    this.surahs = const [],
    this.ayahIndexes = const [],
    this.ayahTotal = 0,
  });

  /// "2:255", "২:২৫৫" or "2 255": that ayah.
  final QuranRef? ref;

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
  static final _arabicLetter = RegExp('[\u0621-\u064A\u0671-\u06D3]');

  QuranSearchResult search(String query) {
    final raw = AppNumberFormatter.normalizeDigits(query.trim()).toLowerCase();
    if (raw.isEmpty) return const QuranSearchResult();

    if (_arabicLetter.hasMatch(raw)) {
      final surahs = _surahsByArabicName(raw);
      final (indexes, total) = _searchArabic(raw);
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

    final surahs = <SurahInfo>[];
    final number = int.tryParse(raw);
    if (number != null && number >= 1 && number <= QuranData.surahCount) {
      surahs.add(data.surah(number));
    }
    if (ref == null && page == null && juz == null) {
      final key = _nameKey(raw);
      if (key.isNotEmpty) {
        for (final s in data.surahs) {
          if (surahs.contains(s)) continue;
          if (_surahKeys(s).any((k) => k.contains(key))) surahs.add(s);
        }
      }
    }

    return QuranSearchResult(ref: ref, page: page, juz: juz, surahs: surahs);
  }

  /// A name reduced for matching: lower case, no "al-"/"আল-" style
  /// prefix marks, hyphens, apostrophes or spaces.
  static String _nameKey(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[\s\-'’`ʼ.]"), '')
      .replaceAll('\u09DF', '\u09AF\u09BC');

  static Iterable<String> _surahKeys(SurahInfo s) => [
    _nameKey(surahNameBn(s.number)),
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

  (List<int>, int) _searchArabic(String query) {
    final q = _loose(DuaSearchHelper.normalizeArabic(query));
    if (q.length < 2) return (const [], 0);
    final normalized = _normalized ??= [
      for (var i = 0; i < data.ayahCount; i++)
        _loose(DuaSearchHelper.normalizeArabic(data.textAt(i))),
    ];
    final found = <int>[];
    var total = 0;
    for (var i = 0; i < normalized.length; i++) {
      if (normalized[i].contains(q)) {
        total++;
        if (found.length < maxAyahResults) found.add(i);
      }
    }
    return (found, total);
  }
}
