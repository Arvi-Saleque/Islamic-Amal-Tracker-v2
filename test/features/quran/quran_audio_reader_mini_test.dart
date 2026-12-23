import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_page_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_story_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// The mini player in the reader's page and story modes (follow-up to
/// audio UI batch 2): the same shared player, only while a recitation is
/// on, and it does not cover the page's own controls.
void main() {
  late FakeEngine engine;
  late FakeHost host;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    engine = FakeEngine();
    host = FakeHost(engine);
  });

  Widget app(Widget home, {AppThemePreset theme = AppThemePreset.iamLight}) =>
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          noAudioFiles,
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
          theme: AppTheme.fromPreset(theme),
          home: home,
        ),
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 640) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> play(WidgetTester tester) async {
    final c = await host.obtain(const QuranAudioLabels(bangla: true));
    await c.start(plan(2, 30, 2, 32));
    await tester.pumpAndSettle();
  }

  const mini = Key('quran-mini-player');

  for (final theme in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('story mode shows it only while playing (${theme.name})', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          const QuranStoryScreen(
            range: QuranRange(QuranRef(2, 1), QuranRef(2, 5)),
          ),
          theme: theme,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(mini), findsNothing);
      await play(tester);
      expect(find.byKey(mini), findsOneWidget);
      // The story's own ⌃ ⌄ stay usable under it.
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsWidgets);
      await tester.tap(find.byKey(const Key('quran-mini-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(mini), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('page mode shows it above the page slider', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const QuranPageScreen(page: 2)));
    await tester.pumpAndSettle();
    expect(find.byKey(mini), findsNothing);
    await play(tester);
    expect(find.byKey(mini), findsOneWidget);
    final miniBottom = tester.getBottomLeft(find.byKey(mini)).dy;
    final sliderTop = tester.getTopLeft(find.byType(Slider)).dy;
    expect(miniBottom, lessThanOrEqualTo(sliderTop));
    expect(tester.takeException(), isNull);
  });
}
