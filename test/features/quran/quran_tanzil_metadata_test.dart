import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';

/// sha256 of Tanzil's `quran-data.xml` as downloaded (version 1.0; its
/// line endings are mixed and kept as they are). Never edit the file; if
/// Tanzil publishes a new version, replace it whole and update this hash.
const _tanzilMetadataSha256 =
    '8867c1d88191472adec9db694b3cd9f135b1a2ef580574d32cf888dcb22c5c7a';

void main() {
  final metadataFile = File(quranMetadataAsset);

  test('the Tanzil metadata is the file as downloaded', () {
    expect(
      sha256.convert(metadataFile.readAsBytesSync()).toString(),
      _tanzilMetadataSha256,
    );
  });

  // Both real files together, as the app loads them (the text is checked
  // against the metadata, surah by surah).
  final quran = buildQuranData((
    text: File(quranTextAsset).readAsStringSync(),
    metadata: metadataFile.readAsStringSync(),
  ));
  final meta = quran.metadata;

  test('every division of the Madani mushaf is there', () {
    expect(meta.surahs.length, 114);
    expect(meta.ayahTotal, 6236);
    expect(quran.ayahCount, 6236);
    expect(meta.juzStarts.length, 30);
    expect(meta.hizbQuarterStarts.length, 240);
    expect(meta.manzilStarts.length, 7);
    expect(meta.rukuStarts.length, 556);
    expect(meta.pageStarts.length, 604);
    expect(quran.pages, 604);
    expect(meta.sajdas.length, 15);
    expect(meta.sajdas.where((s) => s.obligatory).length, 4);
  });

  test('known places land where the printed mushaf has them', () {
    expect(quran.juzStart(2), const QuranRef(2, 142));
    expect(quran.juzStart(30), const QuranRef(78, 1));
    expect(quran.pageStart(2), const QuranRef(2, 1));
    expect(quran.pageAt(quran.indexOf(const QuranRef(2, 255))), 42);
    expect(quran.pageStart(604), const QuranRef(112, 1));
    expect(quran.pageIndexes(604).last, 6235);
    expect(quran.isSajdaAt(quran.indexOf(const QuranRef(7, 206))), isTrue);
    expect(quran.isSajdaAt(quran.indexOf(const QuranRef(96, 19))), isTrue);
  });

  test('pages cover every ayah once, in order', () {
    var expected = 0;
    for (var p = 1; p <= quran.pages; p++) {
      final range = quran.pageIndexes(p);
      expect(range.first, expected, reason: 'page $p');
      expect(range.last, greaterThanOrEqualTo(range.first));
      expected = range.last + 1;
    }
    expect(expected, 6236);
  });
}
