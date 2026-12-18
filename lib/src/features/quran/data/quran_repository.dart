import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_models.dart';
import 'quran_metadata_parser.dart';
import 'quran_text_parser.dart';

/// Tanzil's Uthmani text, "Text (with aya numbers)", exactly as downloaded
/// from tanzil.net (its notice at the end of the file). Never edit it:
/// quran_text_test checks its hash.
const quranTextAsset = 'assets/quran/quran-uthmani.txt';

/// Tanzil's Quran metadata (`quran-data.xml`), exactly as downloaded.
const quranMetadataAsset = 'assets/quran/quran-data.xml';

/// Parses both files into [QuranData] (run off the UI thread).
QuranData buildQuranData(({String text, String metadata}) files) {
  final metadata = parseTanzilMetadataXml(files.metadata);
  final text = parseTanzilText(files.text);
  checkTanzilTextOrder(text, metadata);
  return QuranData(metadata: metadata, ayahs: text.ayahs, notice: text.notice);
}

Future<QuranData> loadQuranData(AssetBundle bundle) async {
  final files = (
    text: await bundle.loadString(quranTextAsset, cache: false),
    metadata: await bundle.loadString(quranMetadataAsset, cache: false),
  );
  return compute(buildQuranData, files);
}

/// The Quran, loaded once and kept while the app runs (~2 MB in memory).
final quranDataProvider = FutureProvider<QuranData>((ref) {
  ref.keepAlive();
  return loadQuranData(rootBundle);
});
