import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_meaning_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';

QuranTranslation _t(QuranTranslationInfo info, List<String> texts) =>
    QuranTranslation(info: info, texts: texts, notice: '');

void main() {
  final bn = _t(quranTranslationBnZakaria, [
    'পরম করুণাময় আল্লাহর নামে',
    'তোমরা <b>ধৈর্য</b> ও সালাতের মাধ্যমে সাহায্য চাও।',
    'নিশ্চয় আল্লাহ ধৈর্যশীলদের সাথে আছেন',
    'দয়ালু', // য় written as two characters
  ]);
  final other = _t(quranTranslationBnKhan, [
    'শুরু করছি',
    'সবর ও নামাযের দ্বারা সাহায্য প্রার্থনা কর',
    'ধৈর্য',
    'কিছু না',
  ]);

  test('every word must be there, in any order, tags ignored', () {
    final search = QuranMeaningSearch();
    expect(search.search('সাহায্য ধৈর্য', [bn]).hits.map((h) => h.index), [1]);
    expect(search.search('ধৈর্য', [bn]).total, 2);
    expect(search.search('নেই এমন', [bn]).total, 0);
  });

  test('one ayah counts once; the first translation that matches is kept', () {
    final result = QuranMeaningSearch().search('ধৈর্য', [bn, other]);
    expect(result.total, 2);
    expect(result.hits.map((h) => h.translation.info.id), [
      quranTranslationBnZakaria.id,
      quranTranslationBnZakaria.id,
    ]);
    final khanOnly = QuranMeaningSearch().search('সবর', [bn, other]);
    expect(khanOnly.hits.single.translation.info.id, quranTranslationBnKhan.id);
  });

  test('Bangla letters written either way match', () {
    expect(
      QuranMeaningSearch().search('দ\u09DFালু', [bn]).hits.single.index,
      3,
    );
    expect(
      QuranMeaningSearch.normalize('দয়া'),
      QuranMeaningSearch.normalize('দ\u09DFা'),
    );
  });

  test('one-letter words are left out', () {
    expect(QuranMeaningSearch.queryWords('ও ধৈর্য'), ['ধৈর্য']);
    expect(QuranMeaningSearch.queryWords('Patience, AND prayer!'), [
      'patience',
      'and',
      'prayer',
    ]);
  });

  test('the first match is found for an excerpt', () {
    final m = QuranMeaningSearch.firstMatch(bn.texts[1], ['সালাতের']);
    expect(m, isNotNull);
    expect(m!.plain.substring(m.start, m.end), 'সালাতের');
  });
}
