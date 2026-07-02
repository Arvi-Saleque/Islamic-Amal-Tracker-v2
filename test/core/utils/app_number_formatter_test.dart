import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_number_formatter.dart';

void main() {
  group('AppNumberFormatter.localizeDigits', () {
    test('converts every English digit to Bengali for Bengali locale', () {
      expect(
        AppNumberFormatter.localizeDigits('123 -90 2.5 3/7 09:05 80%', 'bn'),
        '১২৩ -৯০ ২.৫ ৩/৭ ০৯:০৫ ৮০%',
      );
    });

    test('supports Bengali regional locale formats', () {
      expect(
        AppNumberFormatter.localizeDigits('0123456789', 'bn_BD'),
        '০১২৩৪৫৬৭৮৯',
      );

      expect(
        AppNumberFormatter.localizeDigits('0123456789', 'bn-BD'),
        '০১২৩৪৫৬৭৮৯',
      );
    });

    test('keeps English digits for English locale', () {
      expect(
        AppNumberFormatter.localizeDigits('123 -90 2.5', 'en'),
        '123 -90 2.5',
      );
    });

    test('converts Bengali digits back to English for English locale', () {
      expect(
        AppNumberFormatter.localizeDigits('১২৩ -৯০ ২.৫ ৩/৭ ০৯:০৫ ৮০%', 'en'),
        '123 -90 2.5 3/7 09:05 80%',
      );
    });

    test('normalizes Arabic numeral variants', () {
      expect(AppNumberFormatter.normalizeDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');

      expect(AppNumberFormatter.normalizeDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('does not modify non-numeric content', () {
      expect(
        AppNumberFormatter.localizeDigits('আজ 3টি কাজ, অগ্রগতি 80%', 'bn'),
        'আজ ৩টি কাজ, অগ্রগতি ৮০%',
      );
    });
  });
}
