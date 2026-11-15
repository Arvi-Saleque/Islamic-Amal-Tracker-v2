import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_dua_title.dart';

/// A dua added in English shows its Bangla name in a Bangla app, and the
/// other way round; a title in the app's language or in Arabic stays.
void main() {
  test('only a title in the other app language is replaced', () {
    const english = 'Dua for Safety on the Day of Resurrection';
    const bangla = 'সকাল ও সন্ধ্যার দুআ';
    const arabic = 'رَبَّنَا آتِنَا';

    expect(routineTitleInOtherLanguage(english, bangla: true), isTrue);
    expect(routineTitleInOtherLanguage(bangla, bangla: true), isFalse);
    expect(routineTitleInOtherLanguage(arabic, bangla: true), isFalse);

    expect(routineTitleInOtherLanguage(bangla, bangla: false), isTrue);
    expect(routineTitleInOtherLanguage(english, bangla: false), isFalse);
    expect(routineTitleInOtherLanguage(arabic, bangla: false), isFalse);
  });
}
