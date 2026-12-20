import 'quran_translation.dart';

/// What a download adds to the reader.
enum QuranDownloadKind { tafsir, translation }

/// A file the reader can download: a tafsir or another translation, kept
/// in the app's own data repository on GitHub (one file per item, the
/// source's JSON gzip-compressed, read as [format]).
class QuranDownloadItem {
  const QuranDownloadItem({
    required this.id,
    required this.kind,
    required this.path,
    required this.sha256,
    required this.bytes,
    required this.version,
    required this.languageCode,
    required this.nameBn,
    required this.nameEn,
    required this.sourceName,
    required this.sourceUrl,
    this.format = QuranTranslationFormat.quranEncJson,
  });

  /// Stored on the phone; never change one.
  final String id;
  final QuranDownloadKind kind;

  /// The file's path in [quranDataRepoBase].
  final String path;

  /// sha256 of the compressed file; a download that differs is thrown away.
  final String sha256;

  /// The compressed file's size.
  final int bytes;

  /// The source's version (QuranEnc's terms ask for it to be shown).
  final String version;
  final String languageCode;
  final String nameBn;
  final String nameEn;
  final String sourceName;
  final String sourceUrl;
  final QuranTranslationFormat format;

  String get url => '$quranDataRepoBase$path';

  String name(String localeCode) => localeCode == 'bn' ? nameBn : nameEn;

  /// Read like a bundled translation.
  QuranTranslationInfo get info => QuranTranslationInfo(
    id: id,
    asset: path,
    format: format,
    version: version,
    languageCode: languageCode,
    nameBn: nameBn,
    nameEn: nameEn,
    sourceName: sourceName,
    sourceUrl: sourceUrl,
  );

  static QuranDownloadItem? byId(String id) {
    for (final item in quranDownloads) {
      if (item.id == id) return item;
    }
    return null;
  }
}

/// Where the downloads live: the app's public data repository.
const quranDataRepoBase =
    'https://raw.githubusercontent.com/Arvi-Saleque/quran-data/main/';

/// Everything that can be downloaded, in the order the page lists them.
const quranDownloads = <QuranDownloadItem>[
  quranDownloadIbnKathirBn,
  quranDownloadAhsanulBayaanBn,
  quranDownloadZakariaTafsirBn,
  quranDownloadMukhtasarBn,
  quranDownloadTaisirulQuranBn,
  quranDownloadMujiburRahmanBn,
  quranDownloadRawaiAlBayanBn,
  quranDownloadZohurulHoqueBn,
  quranDownloadSaheehEn,
];

/// Downloadable translations, shown with the bundled ones once on the
/// phone.
List<QuranDownloadItem> get quranDownloadTranslations => [
  for (final item in quranDownloads)
    if (item.kind == QuranDownloadKind.translation) item,
];

/// Four more Bangla translations, taken from the deen-room-databases
/// collection (gitlab.com/deen-room-databases), which gathers them from
/// QUL and from fawazahmed0's quran-api. Its `quran_text` rows are copied
/// as they are into QuranEnc's JSON form (`ayahs: [[sura, aya, text,
/// footnotes]]`); none of the four has footnotes.
const _qulTranslationsUrl = 'https://qul.tarteel.ai/resources/translation';

/// Taisirul Quran in Bangla, QUL `bn-taisirul-quran-simple`.
const quranDownloadTaisirulQuranBn = QuranDownloadItem(
  id: 'bn-taisirul-quran-simple',
  kind: QuranDownloadKind.translation,
  path: 'translation/bn-taisirul-quran.json.gz',
  sha256: '3dc147241932eab33c1d906977d95c40eb388850afb96d2ed212ca8d4d1fc8b3',
  bytes: 410373,
  version: '',
  languageCode: 'bn',
  nameBn: 'তাইসীরুল কুরআন',
  nameEn: 'Taisirul Quran',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: _qulTranslationsUrl,
);

/// Sheikh Mujibur Rahman's Bangla translation, QUL
/// `bn-sheikh-mujibur-rahman-simple`.
const quranDownloadMujiburRahmanBn = QuranDownloadItem(
  id: 'bn-sheikh-mujibur-rahman-simple',
  kind: QuranDownloadKind.translation,
  path: 'translation/bn-sheikh-mujibur-rahman.json.gz',
  sha256: '940e8a1b45a94a8b7d0d40fa20066afb03b377d7fd121853e67ecff2742cc3e0',
  bytes: 381125,
  version: '',
  languageCode: 'bn',
  nameBn: 'শাইখ মুজিবুর রহমান',
  nameEn: 'Sheikh Mujibur Rahman',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: _qulTranslationsUrl,
);

/// Rawai al-Bayan in Bangla, QUL `bn-rawai-al-bayan-simple`. Some of its
/// notes are inside the ayah's text, after a `*`, as in the source.
const quranDownloadRawaiAlBayanBn = QuranDownloadItem(
  id: 'bn-rawai-al-bayan-simple',
  kind: QuranDownloadKind.translation,
  path: 'translation/bn-rawai-al-bayan.json.gz',
  sha256: 'b24173fcfeea55ec221f532af6a90698350890890962cf1b71327bd94d520cc7',
  bytes: 380647,
  version: '',
  languageCode: 'bn',
  nameBn: 'রাওয়াইউল বায়ান',
  nameEn: 'Rawai al-Bayan',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: _qulTranslationsUrl,
);

/// Dr. Zohurul Hoque's Bangla translation, fawazahmed0's quran-api
/// `ben-zohurulhoque`, which takes it from Tanzil.
const quranDownloadZohurulHoqueBn = QuranDownloadItem(
  id: 'ben_zohurulhoque',
  kind: QuranDownloadKind.translation,
  path: 'translation/bn-zohurul-hoque.json.gz',
  sha256: 'c02034b5b22c61671e76df1dbecc2a228bc6dedadf05f76d18655c9e136a033a',
  bytes: 394761,
  version: '',
  languageCode: 'bn',
  nameBn: 'ড. জহুরুল হক',
  nameEn: 'Dr. Zohurul Hoque',
  sourceName: 'Tanzil (fawazahmed0)',
  sourceUrl: 'https://github.com/fawazahmed0/quran-api',
);

/// Saheeh International's English translation from Tanzil (`en.sahih`,
/// last updated 24 April 2011), the text file as downloaded with its
/// notice. Tanzil's terms: verbatim, with a link to tanzil.net.
const quranDownloadSaheehEn = QuranDownloadItem(
  id: 'en.sahih',
  kind: QuranDownloadKind.translation,
  path: 'translation/en.sahih.txt.gz',
  sha256: '1e16d4e2dfb5ebb8f64a7266ca01ce8a81fcd58f2d410b2028eec8ca5aeca0c4',
  bytes: 281272,
  version: '2011-04-24',
  languageCode: 'en',
  nameBn: 'সহীহ ইন্টারন্যাশনাল (ইংরেজি)',
  nameEn: 'Saheeh International',
  sourceName: 'Tanzil',
  sourceUrl: 'https://tanzil.net/trans/',
  format: QuranTranslationFormat.tanzilText,
);

/// Dr. Abu Bakr Muhammad Zakaria's Bangla tafsir, from QUL
/// (`bn-tafsir-abu-bakr-zakaria`, last updated 26 May 2025), the file as
/// downloaded: the ayah's translation, then his notes.
const quranDownloadZakariaTafsirBn = QuranDownloadItem(
  id: 'bn_tafsir_abu_bakr_zakaria',
  kind: QuranDownloadKind.tafsir,
  path: 'tafsir/bn-tafsir-abu-bakr-zakaria.json.gz',
  sha256: '9640142299561af844eb68c2d4fa2d894171e9f92ad5476264193f77d12dc0b0',
  bytes: 2454363,
  version: '',
  languageCode: 'bn',
  nameBn: 'তাফসীরে যাকারিয়া',
  nameEn: 'Tafsir Abu Bakr Zakaria',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: 'https://qul.tarteel.ai/resources/tafsir',
  format: QuranTranslationFormat.qulTafsirJson,
);

/// Tafsir Ahsanul Bayaan (Hafiz Salahuddin Yusuf) in Bangla, from QUL
/// (`bn-tafsir-ahsanul-bayaan`, last updated 26 May 2025), the file as
/// downloaded: the ayah's translation, then short notes.
const quranDownloadAhsanulBayaanBn = QuranDownloadItem(
  id: 'bn_tafsir_ahsanul_bayaan',
  kind: QuranDownloadKind.tafsir,
  path: 'tafsir/bn-tafsir-ahsanul-bayaan.json.gz',
  sha256: 'fc8a910ca6bfd4981011b0228c2e1fb8e7f92a7d1eb6bc8c34507570136fdb7a',
  bytes: 1772138,
  version: '',
  languageCode: 'bn',
  nameBn: 'তাফসীর আহসানুল বায়ান',
  nameEn: 'Tafsir Ahsanul Bayaan',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: 'https://qul.tarteel.ai/resources/tafsir',
  format: QuranTranslationFormat.qulTafsirJson,
);

/// Tafsir Ibn Kathir in Bangla (translated by the Tafsir Publication
/// Committee under Dr. Muhammad Mujibur Rahman), from QUL
/// (`bn-tafseer-ibn-e-kaseer`, last updated 26 May 2025), the file as
/// downloaded. Several ayahs are often explained together. QUL's file
/// has "(আরবি)" where the Arabic was; it is shown as it is.
const quranDownloadIbnKathirBn = QuranDownloadItem(
  id: 'bn_tafseer_ibn_kathir',
  kind: QuranDownloadKind.tafsir,
  path: 'tafsir/bn-tafseer-ibn-e-kaseer.json.gz',
  sha256: '1a0cad664f14e1f41ebf3c3d2c8578c27942a1571853105d76f635898c807388',
  bytes: 4201601,
  version: '',
  languageCode: 'bn',
  nameBn: 'তাফসীর ইবনে কাসীর',
  nameEn: 'Tafsir Ibn Kathir',
  sourceName: 'QUL (Tarteel)',
  sourceUrl: 'https://qul.tarteel.ai/resources/tafsir',
  format: QuranTranslationFormat.qulTafsirJson,
);

/// The Abridged Explanation of the Quran (Al-Mukhtasar fi Tafsir
/// al-Quran) in Bangla, from QuranEnc (`bengali_mokhtasar`): a short
/// explanation of every ayah. Rows copied as they are into JSON.
const quranDownloadMukhtasarBn = QuranDownloadItem(
  id: 'bengali_mokhtasar',
  kind: QuranDownloadKind.tafsir,
  path: 'tafsir/bengali_mokhtasar.json.gz',
  sha256: 'c1174f8eedbf107bfe2d67b9071fea478896fa96a3dd800ccd0e2ecfc1aa3a63',
  bytes: 746665,
  version: '',
  languageCode: 'bn',
  nameBn: 'তাফসীর মুখতাসার',
  nameEn: 'Al-Mukhtasar (abridged tafsir)',
  sourceName: 'QuranEnc',
  sourceUrl: 'https://quranenc.com/en/browse/bengali_mokhtasar',
);
