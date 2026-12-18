import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_metadata_parser.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_text_parser.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_display.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';

import 'quran_fixture.dart';

void main() {
  group('Tanzil metadata parser', () {
    final meta = parseTanzilMetadataXml(fixtureMetadataXml);

    test('reads surahs and skips the comment block', () {
      expect(meta.surahs.length, 3);
      expect(meta.ayahTotal, 9);
      final baqara = meta.surahs[1];
      expect(baqara.number, 2);
      expect(baqara.nameAr, 'البقرة');
      expect(baqara.nameTranslit, 'Al-Baqara');
      expect(baqara.isMakki, isFalse);
      expect(meta.surahs.first.isMakki, isTrue);
      expect(baqara.startIndex, 3);
    });

    test('reads divisions and sajdas in order', () {
      expect(meta.juzStarts, const [QuranRef(1, 1), QuranRef(2, 3)]);
      expect(meta.pageStarts.length, 3);
      expect(meta.sajdas.single.ref, const QuranRef(2, 4));
      expect(meta.sajdas.single.obligatory, isFalse);
    });

    test('a missing division number is an error', () {
      expect(
        () => parseTanzilMetadataXml(
          fixtureMetadataXml.replaceFirst(
            '<juz index="1" sura="1" aya="1" />',
            '',
          ),
        ),
        throwsFormatException,
      );
    });
  });

  group('Tanzil text parser', () {
    test('reads ayahs and the notice, ignoring CRLF', () {
      final text = parseTanzilText(fixtureText.replaceAll('\n', '\r\n'));
      expect(text.ayahs.length, 9);
      expect(text.refs[3], const QuranRef(2, 1));
      expect(text.ayahs[0], fixtureBismillah);
      expect(text.notice, contains('DO NOT REMOVE'));
      expect(text.ayahs.any((a) => a.endsWith('\r')), isFalse);
    });

    test('ayahs out of order are refused', () {
      final swapped = fixtureText.replaceFirst('1|2|', '1|9|');
      expect(
        () => buildQuranData((text: swapped, metadata: fixtureMetadataXml)),
        throwsFormatException,
      );
    });
  });

  group('QuranData lookups', () {
    final data = fixtureQuran();

    test('ref <-> index', () {
      expect(data.indexOf(const QuranRef(2, 1)), 3);
      expect(data.refAt(8), const QuranRef(3, 2));
      expect(data.surahAt(6).number, 2);
      expect(data.clamp(const QuranRef(2, 99)), const QuranRef(2, 4));
      expect(data.isValid(const QuranRef(3, 3)), isFalse);
    });

    test('divisions', () {
      expect(data.juzAt(4), 1);
      expect(data.juzAt(5), 2);
      expect(data.pageAt(7), 3);
      expect(data.hizbQuarterAt(4), 2);
      expect(data.isSajdaAt(6), isTrue);
      final b = data.boundaryAt(3);
      expect(b.page, 2);
      expect(b.juz, isNull);
      expect(data.boundaryAt(5).juz, 2);
      expect(data.boundaryAt(6).isEmpty, isTrue);
    });

    test('pages and the ayahs on each', () {
      expect(data.pages, 3);
      expect(data.pageIndexes(1), (first: 0, last: 2));
      expect(data.pageIndexes(2), (first: 3, last: 6));
      expect(data.pageIndexes(3), (first: 7, last: 8));
    });
  });

  group('display', () {
    final data = fixtureQuran();

    test('the bismillah is split off ayah 1 without changing the text', () {
      final parts = ayahDisplayParts(data, 3);
      expect(parts.bismillah, fixtureBismillah);
      expect(parts.body, 'الٓمٓ');
      expect('${parts.bismillah} ${parts.body}', data.textAt(3));
    });

    test('a shadda on the ba (95:1, 97:1) still splits, kept as written', () {
      final withShadda =
          'بِّسْمِ${fixtureBismillah.substring('بِسْمِ'.length)}';
      final quran = buildQuranData((
        text: fixtureText.replaceFirst(
          '3|1|$fixtureBismillah',
          '3|1|$withShadda',
        ),
        metadata: fixtureMetadataXml,
      ));
      final parts = ayahDisplayParts(quran, 7);
      expect(parts.bismillah, withShadda);
      expect(parts.body, 'الٓمٓ');
      expect('${parts.bismillah} ${parts.body}', quran.textAt(7));
    });

    test('Al-Fatihah keeps its bismillah as ayah 1', () {
      final parts = ayahDisplayParts(data, 0);
      expect(parts.bismillah, isNull);
      expect(parts.body, fixtureBismillah);
    });

    test('Arabic-Indic numbers and hizb quarters', () {
      expect(arabicIndicNumber(255), '٢٥٥');
      expect(hizbOfQuarter(1), (hizb: 1, part: 0));
      expect(hizbOfQuarter(7), (hizb: 2, part: 2));
      expect(surahHasBismillahLine(9), isFalse);
    });
  });
}
