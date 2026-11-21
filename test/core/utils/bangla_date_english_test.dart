import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_date_formatter.dart';

/// The English home header showed the Bangla date in Bangla ("৬ অগ্রহায়ণ")
/// (phone check 2026-11-21); in English it is "6 Agrahayan".
void main() {
  test('the Bangla date in English letters', () {
    final day = DateTime(2026, 11, 21);
    final bangla = AppDateFormatter.computeBanglaDate(day).split(' ');
    expect(bangla.first, '৬');
    expect(bangla.last, '১৪৩৩');
    expect(AppDateFormatter.computeBanglaDateEnglish(day), '6 Agrahayan 1433');
    expect(
      AppDateFormatter.computeBanglaDateEnglish(DateTime(2026, 4, 14)),
      '1 Boishakh 1433',
    );
  });
}
