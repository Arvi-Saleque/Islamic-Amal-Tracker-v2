/// The Quran's text and its divisions (Tanzil Uthmani text and Tanzil
/// quran-data metadata, `assets/quran/`). Read-only; nothing here is synced.
///
/// Ayahs are addressed two ways: a [QuranRef] (surah and ayah, as people
/// write "2:255") and a global index from 0 (1:1) to 6235 (114:6), the
/// order of the text file. Divisions (juz, hizb quarter, ruku, page,
/// manzil) are kept as the global index of their first ayah.
library;

/// A surah and ayah, as people write "2:255".
class QuranRef implements Comparable<QuranRef> {
  const QuranRef(this.surah, this.ayah);

  final int surah;
  final int ayah;

  @override
  int compareTo(QuranRef other) =>
      surah != other.surah ? surah - other.surah : ayah - other.ayah;

  @override
  bool operator ==(Object other) =>
      other is QuranRef && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => Object.hash(surah, ayah);

  @override
  String toString() => '$surah:$ayah';
}

/// Ayahs from [start] to [end], both included; may cross surahs
/// ("2:255-257", "18:1-10", "2:285-3:5").
class QuranRange {
  const QuranRange(this.start, this.end);

  final QuranRef start;
  final QuranRef end;

  bool get isSingleAyah => start == end;
  bool get isOneSurah => start.surah == end.surah;

  @override
  bool operator ==(Object other) =>
      other is QuranRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start-$end';
}

/// One surah, from the metadata. Names: [nameAr] Arabic, [nameTranslit]
/// Tanzil's transliteration ("Al-Faatiha"), [nameEnMeaning] its meaning in
/// English ("The Opening"). The Bangla and app English names are in
/// `surah_names.dart`.
class SurahInfo {
  const SurahInfo({
    required this.number,
    required this.ayahCount,
    required this.startIndex,
    required this.nameAr,
    required this.nameTranslit,
    required this.nameEnMeaning,
    required this.isMakki,
    required this.revelationOrder,
    required this.rukuCount,
  });

  final int number;
  final int ayahCount;

  /// Global index of its first ayah.
  final int startIndex;
  final String nameAr;
  final String nameTranslit;
  final String nameEnMeaning;
  final bool isMakki;
  final int revelationOrder;
  final int rukuCount;

  int get endIndex => startIndex + ayahCount - 1;
}

/// A sajda (prostration) place. Tanzil marks each "recommended" or
/// "obligatory"; the app shows only that it is a sajda.
class SajdaPlace {
  const SajdaPlace(this.ref, {required this.obligatory});

  final QuranRef ref;
  final bool obligatory;
}

/// Tanzil's metadata, parsed (`quran_metadata_parser.dart`).
class QuranMetadata {
  const QuranMetadata({
    required this.surahs,
    required this.juzStarts,
    required this.hizbQuarterStarts,
    required this.manzilStarts,
    required this.rukuStarts,
    required this.pageStarts,
    required this.sajdas,
  });

  /// 114, in order.
  final List<SurahInfo> surahs;

  /// First ayah of each division, in order: 30 juz, 240 hizb quarters,
  /// 7 manzils, 556 rukus, 604 pages (Madani mushaf).
  final List<QuranRef> juzStarts;
  final List<QuranRef> hizbQuarterStarts;
  final List<QuranRef> manzilStarts;
  final List<QuranRef> rukuStarts;
  final List<QuranRef> pageStarts;
  final List<SajdaPlace> sajdas;

  int get ayahTotal => surahs.fold(0, (sum, s) => sum + s.ayahCount);
}

/// Which division an ayah opens, for the thin lines in the reader.
class QuranBoundary {
  const QuranBoundary({this.juz, this.hizbQuarter, this.page});

  /// The juz (1-30) that starts at this ayah, if one does.
  final int? juz;

  /// The hizb quarter (1-240) that starts here, if one does.
  final int? hizbQuarter;

  /// The page (1-604) that starts here, if one does.
  final int? page;

  bool get isEmpty => juz == null && hizbQuarter == null && page == null;
}

/// The Quran: the text, ayah by ayah, and its metadata, with lookups.
class QuranData {
  QuranData({
    required this.metadata,
    required List<String> ayahs,
    required this.notice,
  }) : _ayahs = ayahs,
       _juzIndex = _indexes(metadata.juzStarts, metadata.surahs),
       _quarterIndex = _indexes(metadata.hizbQuarterStarts, metadata.surahs),
       _pageIndex = _indexes(metadata.pageStarts, metadata.surahs),
       _rukuIndex = _indexes(metadata.rukuStarts, metadata.surahs),
       _sajdaIndexes = {
         for (final s in metadata.sajdas) _globalIndex(s.ref, metadata.surahs),
       } {
    if (ayahs.length != metadata.ayahTotal) {
      throw FormatException(
        'Quran text has ${ayahs.length} ayahs, metadata ${metadata.ayahTotal}',
      );
    }
  }

  final QuranMetadata metadata;
  final List<String> _ayahs;

  /// Tanzil's copyright notice, as it stands at the end of the text file.
  final String notice;

  final List<int> _juzIndex;
  final List<int> _quarterIndex;
  final List<int> _pageIndex;
  final List<int> _rukuIndex;
  final Set<int> _sajdaIndexes;

  static const juzCount = 30;
  static const pageCount = 604;
  static const surahCount = 114;

  List<SurahInfo> get surahs => metadata.surahs;
  int get ayahCount => _ayahs.length;

  SurahInfo surah(int number) => metadata.surahs[number - 1];

  /// The ayah's text exactly as in the file.
  String textAt(int index) => _ayahs[index];

  String text(QuranRef ref) => _ayahs[indexOf(ref)];

  bool isValid(QuranRef ref) =>
      ref.surah >= 1 &&
      ref.surah <= surahCount &&
      ref.ayah >= 1 &&
      ref.ayah <= surah(ref.surah).ayahCount;

  /// [ref] moved inside the Quran: a surah past the ends becomes 1 or 114,
  /// an ayah past its surah's ends its first or last ayah.
  QuranRef clamp(QuranRef ref) {
    final s = ref.surah.clamp(1, surahCount);
    final a = ref.ayah.clamp(1, surah(s).ayahCount);
    return QuranRef(s, a);
  }

  /// [range] with both ends inside the Quran and in order (ends swapped
  /// when given backwards), or null when an end is not a real ayah.
  QuranRange? validRange(QuranRef start, QuranRef end) {
    if (!isValid(start) || !isValid(end)) return null;
    return start.compareTo(end) <= 0
        ? QuranRange(start, end)
        : QuranRange(end, start);
  }

  int indexOf(QuranRef ref) => _globalIndex(ref, metadata.surahs);

  QuranRef refAt(int index) {
    final s = surahAt(index);
    return QuranRef(s.number, index - s.startIndex + 1);
  }

  SurahInfo surahAt(int index) {
    final surahs = metadata.surahs;
    var lo = 0;
    var hi = surahs.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (surahs[mid].startIndex <= index) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return surahs[lo];
  }

  /// Juz (1-30) of the ayah at [index].
  int juzAt(int index) => _numberAt(_juzIndex, index);

  /// Hizb quarter (1-240) of the ayah at [index]; hizb = (q - 1) ~/ 4 + 1.
  int hizbQuarterAt(int index) => _numberAt(_quarterIndex, index);

  /// Madani mushaf page (1-604) of the ayah at [index].
  int pageAt(int index) => _numberAt(_pageIndex, index);

  /// Ruku (1-556, counted over the whole Quran) of the ayah at [index].
  int rukuAt(int index) => _numberAt(_rukuIndex, index);

  bool isSajdaAt(int index) => _sajdaIndexes.contains(index);

  /// First ayah of juz [juz] (1-30).
  QuranRef juzStart(int juz) => metadata.juzStarts[juz - 1];

  /// First ayah of page [page] (1-604).
  QuranRef pageStart(int page) => metadata.pageStarts[page - 1];

  /// Pages in the loaded metadata (604 for the real Quran).
  int get pages => _pageIndex.length;

  /// The ayah indexes on page [page] (1-[pages]), first and last included.
  ({int first, int last}) pageIndexes(int page) {
    final first = _pageIndex[page - 1];
    final last = page < _pageIndex.length
        ? _pageIndex[page] - 1
        : ayahCount - 1;
    return (first: first, last: last);
  }

  /// The divisions that start at [index].
  QuranBoundary boundaryAt(int index) {
    int? starting(List<int> starts) {
      final n = _numberAt(starts, index);
      return starts[n - 1] == index ? n : null;
    }

    return QuranBoundary(
      juz: starting(_juzIndex),
      hizbQuarter: starting(_quarterIndex),
      page: starting(_pageIndex),
    );
  }

  static int _globalIndex(QuranRef ref, List<SurahInfo> surahs) =>
      surahs[ref.surah - 1].startIndex + ref.ayah - 1;

  static List<int> _indexes(List<QuranRef> refs, List<SurahInfo> surahs) => [
    for (final r in refs) _globalIndex(r, surahs),
  ];

  /// 1-based number of the division containing [index] ([starts] sorted).
  static int _numberAt(List<int> starts, int index) {
    var lo = 0;
    var hi = starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (starts[mid] <= index) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }
}
