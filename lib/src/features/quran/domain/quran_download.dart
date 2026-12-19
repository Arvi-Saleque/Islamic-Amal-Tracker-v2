import 'quran_translation.dart';

/// What a download adds to the reader.
enum QuranDownloadKind { tafsir, translation }

/// A file the reader can download: a tafsir or another translation, kept
/// in the app's own data repository on GitHub (one file per item,
/// gzip-compressed JSON in QuranEnc's row format, see
/// [QuranTranslationFormat.quranEncJson]).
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

  String get url => '$quranDataRepoBase$path';

  String name(String localeCode) => localeCode == 'bn' ? nameBn : nameEn;

  /// Read like a bundled QuranEnc translation.
  QuranTranslationInfo get info => QuranTranslationInfo(
    id: id,
    asset: path,
    format: QuranTranslationFormat.quranEncJson,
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
const quranDownloads = <QuranDownloadItem>[quranDownloadMukhtasarBn];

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
