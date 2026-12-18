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
