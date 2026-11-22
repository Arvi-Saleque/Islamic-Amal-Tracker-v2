import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_number_formatter.dart';

void main() {
  test('generated English plural messages do not expose literal hash', () {
    final l10n = AppLocalizationsEn();

    final messages = <String>[
      l10n.statsActiveDaysThisMonth(7),
      l10n.statsCurrentStreakDays(7, 'Keep going'),
      l10n.statsBestStreakDays(7, 'Keep going'),
      l10n.statsDaysCount(7),
      l10n.statsProgressDays(7, 'this week'),
      l10n.statsResistanceCount(7),
      l10n.statsSessionsCount(7),
      l10n.statsPagesCount(7),
      l10n.statsPrayersCount(7),
      l10n.homeProgressStepsCompleted(7),
      l10n.homeStreakDays(7),
      l10n.pagesCount(7),
    ];

    for (final message in messages) {
      expect(message, isNot(contains('#')));
    }
  });

  test('English plural messages contain their real count', () {
    final l10n = AppLocalizationsEn();

    expect(l10n.homeStreakDays(7), '7 days');
    expect(l10n.statsPagesCount(7), '7 pages');
    expect(l10n.pagesCount(7), '7 pages');
  });

  test('Bengali plural messages support Bengali digit localization', () {
    final l10n = AppLocalizationsBn();

    expect(
      AppNumberFormatter.localizeDigits(
        l10n.homeStreakDays(7),
        l10n.localeName,
      ),
      '৭ দিন',
    );

    expect(
      AppNumberFormatter.localizeDigits(l10n.pagesCount(7), l10n.localeName),
      '৭ পৃষ্ঠা',
    );
  });

  test('Bengali counts come with Bengali digits by themselves', () {
    // Every int placeholder has "format": "decimalPattern", so the Bangla
    // text gets ১১, not 11 (the sign-out dialog said "11টি", 2026-11-22).
    final bn = AppLocalizationsBn();
    expect(bn.signOutUnsyncableBody(11), contains('১১টি'));
    expect(bn.homeStreakDays(7), '৭ দিন');
    expect(AppLocalizationsEn().signOutUnsyncableBody(11), contains('11'));
  });
}
