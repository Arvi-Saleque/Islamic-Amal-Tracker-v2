import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

void main() {
  group('Jamaah Settings digit localization', () {
    test('localizes minutes-before count in Bengali', () {
      final l10n = AppLocalizationsBn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.minutesBefore(10),
          l10n.localeName,
        ),
        '১০ মি. আগে',
      );
    });

    test('localizes visible time while preserving PM keyword', () {
      expect(AppTimeFormatter.localizeDigits('09:05 PM', 'bn'), '০৯:০৫ PM');
    });

    test('keeps English digits in English locale', () {
      final l10n = AppLocalizationsEn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.minutesBefore(10),
          l10n.localeName,
        ),
        '10 min before',
      );

      expect(
        AppTimeFormatter.localizeDigits('09:05 PM', l10n.localeName),
        '09:05 PM',
      );
    });
  });
}
