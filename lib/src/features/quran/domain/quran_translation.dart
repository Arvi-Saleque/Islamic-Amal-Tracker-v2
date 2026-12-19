/// A translation of the Quran's meanings that the reader can show under
/// each ayah. Every file is kept exactly as its source gives it (the
/// sources' terms): the app shows it, never changes it.
class QuranTranslationInfo {
  const QuranTranslationInfo({
    required this.id,
    required this.asset,
    required this.languageCode,
    required this.nameBn,
    required this.nameEn,
    required this.sourceName,
    required this.sourceUrl,
  });

  /// Stored in the reader's settings; never change one.
  final String id;

  /// The source's file, as downloaded.
  final String asset;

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
  languageCode: 'bn',
  nameBn: 'মুহিউদ্দীন খান',
  nameEn: 'Muhiuddin Khan',
  sourceName: 'Tanzil',
  sourceUrl: 'https://tanzil.net/trans/',
);

/// Every translation that comes with the app, in the order the settings
/// list them.
const quranTranslations = <QuranTranslationInfo>[quranTranslationBnKhan];

/// Shown when the reader has never picked: the first one.
List<String> get quranDefaultTranslationIds => [quranTranslations.first.id];

/// One translation, loaded: a text for every ayah in the Quran's order
/// (index 0 = 1:1), and the source's own notice.
class QuranTranslation {
  const QuranTranslation({
    required this.info,
    required this.texts,
    required this.notice,
  });

  final QuranTranslationInfo info;
  final List<String> texts;
  final String notice;

  String textAt(int index) => texts[index];
}
