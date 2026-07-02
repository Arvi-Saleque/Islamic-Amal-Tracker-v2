import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

void main() {
  group('Kaza estimate and date digit localization', () {
    test('localizes estimated days in Bengali', () {
      final l10n = AppLocalizationsBn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.kazaEstimateDays(12),
          l10n.localeName,
        ),
        'লক্ষ্য অনুযায়ী ~১২ দিন',
      );
    });

    test('keeps estimated days in English digits', () {
      final l10n = AppLocalizationsEn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.kazaEstimateDays(12),
          l10n.localeName,
        ),
        '~12 days at current target',
      );
    });

    test('localizes short-date day and year digits in Bengali', () {
      expect(AppTimeFormatter.localizeDigits('2 Jul 2026', 'bn'), '২ Jul ২০২৬');
    });

    test('keeps short-date digits unchanged in English', () {
      expect(AppTimeFormatter.localizeDigits('2 Jul 2026', 'en'), '2 Jul 2026');
    });
  });
}
