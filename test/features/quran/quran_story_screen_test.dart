import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_story_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

void main() {
  testWidgets('story mode: one ayah a page, swipe up, then the end card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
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
          quranBookmarksProvider.overrideWith(
            (ref) => Stream.value(const <QuranBookmark>[]),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: const QuranStoryScreen(
            range: QuranRange(QuranRef(2, 3), QuranRef(2, 4)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text('১/২'), findsOneWidget);
    expect(find.text(bn.quranStoryHint), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(0, -500), 1500);
    await tester.pumpAndSettle();
    expect(find.text('২/২'), findsOneWidget);
    // 2:4 is the fixture's sajda ayah.
    expect(find.text(bn.quranSajdaHint), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(0, -500), 1500);
    await tester.pumpAndSettle();
    expect(find.text(bn.quranRangeDone), findsOneWidget);
    // The range ends at the surah's last ayah, so the next surah is offered.
    expect(find.textContaining(bn.quranStoryAgain), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('the story font is bigger than the reader font, within limits', () {
    expect(quranStoryFontSize(30), 39);
    expect(quranStoryFontSize(20), 34);
    expect(quranStoryFontSize(60), 72);
  });
}
