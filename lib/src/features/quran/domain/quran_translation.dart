/// A translation of the Quran's meanings that the reader can show under
/// each ayah. Every file is kept exactly as its source gives it (the
/// sources' terms): the app shows it, never changes it.
/// How a translation's file is written.
enum QuranTranslationFormat {
  /// Tanzil's text file: `surah|ayah|text` lines, then its notice.
  tanzilText,

  /// QuranEnc's SQLite rows (sura, aya, translation, footnotes), copied
  /// as they are into one JSON file: `{"version", "ayahs": [[sura, aya,
  /// translation, footnotes], ...]}`.
  quranEncJson,
}

class QuranTranslationInfo {
  const QuranTranslationInfo({
    required this.id,
    required this.asset,
    required this.format,
    required this.version,
    required this.languageCode,
    required this.nameBn,
    required this.nameEn,
    required this.sourceName,
    required this.sourceUrl,
  });

  /// Stored in the reader's settings; never change one.
  final String id;

  /// The source's file, as downloaded (see [format]).
  final String asset;
  final QuranTranslationFormat format;

  /// The source's version number, shown with the source (QuranEnc's
  /// terms ask for it).
  final String version;

  final String languageCode;

  /// The translator's name in Bangla and in English.
  final String nameBn;
  final String nameEn;

  /// Where the file came from, for the credits.
  final String sourceName;
  final String sourceUrl;

  String name(String localeCode) => localeCode == 'bn' ? nameBn : nameEn;

  /// The registered translation with [id], or null.
  static QuranTranslationInfo? byId(String? id) {
    for (final t in quranTranslations) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// Muhiuddin Khan's Bangla translation from Tanzil (`bn.bengali`, last
/// updated 30 April 2011). Tanzil's terms: verbatim, with its notice and a
/// link to tanzil.net, not for sale.
const quranTranslationBnKhan = QuranTranslationInfo(
  id: 'bn.bengali',
  asset: 'assets/quran/bn.bengali.txt',
  format: QuranTranslationFormat.tanzilText,
  version: '2011-04-30',
  languageCode: 'bn',
  nameBn: 'মুহিউদ্দীন খান',
  nameEn: 'Muhiuddin Khan',
  sourceName: 'Tanzil',
  sourceUrl: 'https://tanzil.net/trans/',
);

/// Dr. Abu Bakr Muhammad Zakaria's Bangla translation with his footnotes,
/// from QuranEnc (`bengali_zakaria`, version 1.1.1). QuranEnc's terms: no
/// change to the text, name QuranEnc and the version, keep it updated.
const quranTranslationBnZakaria = QuranTranslationInfo(
  id: 'bengali_zakaria',
  asset: 'assets/quran/bengali_zakaria.json',
  format: QuranTranslationFormat.quranEncJson,
  version: '1.1.1',
  languageCode: 'bn',
  nameBn: 'ড. আবু বকর মুহাম্মাদ যাকারিয়া',
  nameEn: 'Dr. Abu Bakr Muhammad Zakaria',
  sourceName: 'QuranEnc',
  sourceUrl: 'https://quranenc.com/en/browse/bengali_zakaria',
);

/// Every translation that comes with the app, in the order the settings
/// list them. The first one shows until the reader picks.
const quranTranslations = <QuranTranslationInfo>[
  quranTranslationBnZakaria,
  quranTranslationBnKhan,
];

/// Shown when the reader has never picked: the first one.
List<String> get quranDefaultTranslationIds => [quranTranslations.first.id];

/// One translation, loaded: a text for every ayah in the Quran's order
/// (index 0 = 1:1), and the source's own notice.
class QuranTranslation {
  const QuranTranslation({
    required this.info,
    required this.texts,
    required this.notice,
    this.footnotes,
  });

  final QuranTranslationInfo info;
  final List<String> texts;
  final String notice;

  /// The translator's notes per ayah ("" = none); null when the source has
  /// none. They may hold `<b>` for bold.
  final List<String>? footnotes;

  String textAt(int index) => texts[index];

  /// The ayah's notes, or null.
  String? footnoteAt(int index) {
    final note = footnotes?[index].trim();
    return note == null || note.isEmpty ? null : note;
  }
}
