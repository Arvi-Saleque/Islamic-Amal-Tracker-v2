import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_text_parser.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_display.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';

/// Ayahs per surah in the Hafs count (6236), independent of Tanzil's
/// metadata file.
const _ayahsPerSurah = [
  7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, //
  128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34,
  30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18,
  45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30,
  52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22,
  17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5,
  4, 7, 3, 6, 3, 5, 4, 5, 6,
];

/// sha256 of Tanzil's Uthmani "Text (with aya numbers)", version 1.1, as
/// downloaded. The file must never be edited (Tanzil's terms); if Tanzil
/// publishes a new version, replace the file whole and update this hash.
const _tanzilUthmaniSha256 =
    '6933e133dd56db778c801bf738848454e43648105a151e8d84d86a7cae39ec5f';

void main() {
  final file = File(quranTextAsset);

  test('the Tanzil text is the file as downloaded', () {
    expect(
      sha256.convert(file.readAsBytesSync()).toString(),
      _tanzilUthmaniSha256,
    );
  });

  final text = parseTanzilText(file.readAsStringSync());

  test('6236 ayahs, every surah complete and in order', () {
    expect(_ayahsPerSurah.length, 114);
    expect(_ayahsPerSurah.fold<int>(0, (a, b) => a + b), 6236);
    expect(text.refs.length, 6236);
    var i = 0;
    for (var s = 1; s <= 114; s++) {
      for (var a = 1; a <= _ayahsPerSurah[s - 1]; a++, i++) {
        expect(text.refs[i].surah, s);
        expect(text.refs[i].ayah, a);
      }
    }
    expect(text.ayahs.every((t) => t.trim().isNotEmpty), isTrue);
  });

  test('the copyright notice is kept', () {
    expect(text.notice, contains('PLEASE DO NOT REMOVE OR CHANGE'));
    expect(text.notice, contains('tanzil.net'));
    expect(text.notice, contains('Creative Commons Attribution 3.0'));
  });

  test('the bismillah splits off ayah 1 of every surah but 1 and 9', () {
    final quran = buildQuranData((
      text: file.readAsStringSync(),
      metadata: _countsOnlyMetadata(),
    ));
    for (var s = 1; s <= 114; s++) {
      final index = quran.indexOf(QuranRef(s, 1));
      final parts = ayahDisplayParts(quran, index);
      if (s == 1 || s == 9) {
        expect(parts.bismillah, isNull, reason: 'surah $s');
      } else {
        expect(parts.bismillah, isNotNull, reason: 'surah $s');
        expect(parts.body, isNotEmpty, reason: 'surah $s');
        expect('${parts.bismillah} ${parts.body}', quran.textAt(index));
      }
    }
  });
}

/// Metadata with only the surah list (Tanzil's real file is not needed
/// to check the text).
String _countsOnlyMetadata() {
  final suras = StringBuffer();
  final rukus = StringBuffer();
  var start = 0;
  for (var s = 1; s <= 114; s++) {
    final n = _ayahsPerSurah[s - 1];
    suras.writeln(
      '<sura index="$s" ayas="$n" start="$start" name="" tname="" '
      'ename="" type="Meccan" order="$s" rukus="1" />',
    );
    rukus.writeln('<ruku index="$s" sura="$s" aya="1" />');
    start += n;
  }
  return '''<quran type="metadata" version="1.0">
<suras alias="chapters">$suras</suras>
<juzs alias="parts"><juz index="1" sura="1" aya="1" /></juzs>
<hizbs alias="groups"><quarter index="1" sura="1" aya="1" /></hizbs>
<manzils alias="stations"><manzil index="1" sura="1" aya="1" /></manzils>
<rukus alias="sections">$rukus</rukus>
<pages><page index="1" sura="1" aya="1" /></pages>
<sajdas></sajdas>
</quran>''';
}
