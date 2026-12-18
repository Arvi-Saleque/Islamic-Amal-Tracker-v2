import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_page_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_ayah_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// The page widget alone (no last-read saving, which needs the database).
void main() {
  testWidgets('a page shows its ayahs with numbers and its surah heading', (
    tester,
  ) async {
    final data = fixtureQuran();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => data),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs()),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: QuranTextPage(
              data: data,
              page: 2,
              look: QuranTextLook(
                font: const QuranReaderPrefs().effectiveFont,
                fontSize: 24,
                lineHeight: 2,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    // Page 2 of the fixture is all of surah 2 (four ayahs).
    expect(find.byType(QuranSurahHeader), findsOneWidget);
    expect(find.byType(AyahNumberBadge), findsNWidgets(4));
    expect(find.text(bn.quranPageOf('২', '৩')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
