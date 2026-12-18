import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/surah_names.dart';

import 'quran_fixture.dart';

void main() {
  final search = QuranSearch(fixtureQuran());

  test('a reference in English or Bangla digits', () {
    expect(search.search('2:3').ref, const QuranRef(2, 3));
    expect(search.search('২:৩').ref, const QuranRef(2, 3));
    expect(search.search('2 3').ref, const QuranRef(2, 3));
    expect(search.search('2:99').ref, isNull);
  });

  test('page and juz', () {
    expect(search.search('পৃষ্ঠা ২').page, 2);
    expect(search.search('page 3').page, 3);
    expect(search.search('পারা ২').juz, 2);
  });

  test('surah by number and by name in Bangla or English', () {
    expect(search.search('3').surahs.single.number, 3);
    expect(search.search('বাকারা').surahs.single.number, 2);
    expect(search.search('baqarah').surahs.single.number, 2);
    expect(search.search('al baqara').surahs.single.number, 2);
    expect(search.search('the cow').surahs.single.number, 2);
  });

  test('Arabic words without marks find the ayah', () {
    final r = search.search('الكتاب');
    expect(r.ayahIndexes, [4]);
    expect(r.ayahTotal, 1);
    expect(search.search('البقرة').surahs.single.number, 2);
  });

  group('ayah range', () {
    const r23 = QuranRange(QuranRef(2, 2), QuranRef(2, 4));

    test('by reference, Bangla digits and words between', () {
      expect(search.search('2:2-4').range, r23);
      expect(search.search('২:২-৪').range, r23);
      expect(search.search('2:2 থেকে 4').range, r23);
      expect(search.search('2:2 to 4 ').range, r23);
      expect(search.search('2:4-2').range, r23, reason: 'backwards');
      expect(search.search('2:2-9').range, isNull, reason: 'no ayah 9');
    });

    test('across surahs', () {
      expect(
        search.search('2:3-3:1').range,
        const QuranRange(QuranRef(2, 3), QuranRef(3, 1)),
      );
    });

    test('by surah name', () {
      expect(search.search('বাকারা ২-৪').range, r23);
      expect(search.search('সূরা বাকারা আয়াত ২ থেকে ৪ পর্যন্ত').range, r23);
      expect(search.search('baqarah 2-4').range, r23);
      expect(search.search('al-baqara ayah 2 - 4').range, r23);
    });

    test('one ayah by name is a reference', () {
      final result = search.search('বাকারা ৩');
      expect(result.ref, const QuranRef(2, 3));
      expect(result.range, isNull);
      expect(search.search('বাকারা ৩-৩').ref, const QuranRef(2, 3));
    });

    test('page and juz words are not surah names', () {
      expect(search.search('পারা ২').range, isNull);
      expect(search.search('পারা ২').ref, isNull);
      expect(search.search('page 3').ref, isNull);
    });
  });

  test('old and English-style Bangla names also find a surah', () {
    // The fixture has surahs 1-3 only; the name lists cover all 114.
    expect(surahNameBn(50), 'কাফ');
    expect(surahNameBn(56), 'আল-ওয়াকিয়াহ');
    expect(surahNameBn(68), 'আল-কলম');
    expect(surahAltNamesBn[17], contains('আল-ইসরা'));
    expect(surahAltNamesBn[50], contains('ক্বাফ'));
  });

  test('nothing', () {
    expect(search.search('xyz qq').isEmpty, isTrue);
    expect(search.search('   ').isEmpty, isTrue);
  });

  test('every surah has a Bangla and an English name', () {
    for (var s = 1; s <= 114; s++) {
      expect(surahNameBn(s), isNotEmpty, reason: 'bn $s');
      expect(surahNameEn(s), isNotEmpty, reason: 'en $s');
    }
  });
}
