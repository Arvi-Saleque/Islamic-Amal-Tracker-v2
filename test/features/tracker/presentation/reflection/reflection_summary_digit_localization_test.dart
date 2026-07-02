import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

void main() {
  group('Reflection summary digit localization', () {
    test('shows Bengali ratio digits for Gratitude summary', () {
      final l10n = AppLocalizationsBn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.gratitudeLoggedCount(3, 10),
          l10n.localeName,
        ),
        'আজকে ৩/১০টি নেয়ামত লিখা হয়েছে',
      );
    });

    test('shows Bengali ratio digits for Reflection summary', () {
      final l10n = AppLocalizationsBn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.supportiveReflectionCount(3, 10),
          l10n.localeName,
        ),
        'আজ ৩/১০টি সহায়ক রিফ্লেকশন',
      );
    });

    test('keeps English ratio digits for English locale', () {
      final l10n = AppLocalizationsEn();

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.gratitudeLoggedCount(3, 10),
          l10n.localeName,
        ),
        '3/10 blessings logged today',
      );

      expect(
        AppTimeFormatter.localizeDigits(
          l10n.supportiveReflectionCount(3, 10),
          l10n.localeName,
        ),
        '3/10 supportive reflections today',
      );
    });
  });
}
