import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/excused_period_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_gender_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/settings_detail_pages.dart';

// Settings audit (2026-12-14): ভাই / বোন and a sister's excused days moved
// from the profile page to their own page under Settings → নামাজ.
Widget _app(PrayerGender? gender) => ProviderScope(
  overrides: [
    prayerGenderProvider.overrideWith((ref) => Stream.value(gender)),
    prayerJamaatSplitProvider.overrideWith((ref) => Stream.value(false)),
    prayerExcusedPeriodStartProvider.overrideWith((ref) => Stream.value(null)),
  ],
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    home: const PrayerTrackingPage(),
  ),
);

void main() {
  testWidgets('a sister sees her excused-days switch on the page', (
    tester,
  ) async {
    await tester.pumpWidget(_app(PrayerGender.female));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile.prayer-gender')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile.excused-period')),
      findsOneWidget,
    );
  });

  testWidgets('a brother gets no excused-days switch', (tester) async {
    await tester.pumpWidget(_app(PrayerGender.male));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile.prayer-gender')), findsOneWidget);
    expect(find.byKey(const ValueKey('profile.excused-period')), findsNothing);
  });

  test('the Settings row title never says "ছাড়"', () async {
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    expect(bn.profilePrayerGenderTitle, isNot(contains('ছাড়')));
    expect(bn.prayerGenderMale, isNot(contains('ছাড়')));
    expect(bn.prayerGenderFemale, isNot(contains('ছাড়')));
    expect(bn.prayerGenderNotSet, isNot(contains('ছাড়')));
  });
}
