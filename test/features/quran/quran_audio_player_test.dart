import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_sample.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_ui_common.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_audio_mini_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Audio UI batch 2 (docs/notes/quran-audio-ui.md): full player (05),
/// ayah list (11), mini player (12), on the one shared player.

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('controller', () {
    test('only ayahs that played to their end are heard', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 34));
      await e.play();
      e.index.add(1); // 30 ended by itself
      expect(c.value.heard, {0});
      await c.next(); // 31 jumped over by the listener
      e.index.add(2);
      expect(c.value.heard, {0});
      e.index.add(3); // 32 ended by itself
      expect(c.value.heard, {0, 2});
      await c.next();
      e.index.add(4);
      e.complete(); // the last ayah ended: the range is done
      await Future<void>.delayed(Duration.zero);
      expect(c.value.status, QuranAudioStatus.ended);
      expect(c.value.heard, {0, 2, 4});
      c.dispose();
    });

    test('first and last ayah: ⏮ and ⏭ have nowhere to go', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 32));
      expect(c.hasPrevious, isFalse);
      expect(c.hasNext, isTrue);
      await c.jumpTo(2);
      expect(c.value.index, 2);
      expect(c.hasNext, isFalse);
      expect(c.hasPrevious, isTrue);
      // With a second pass left, ⏭ on the last ayah goes on.
      await c.setOptions(const QuranPlaybackOptions(rangePlays: 2));
      expect(c.hasNext, isTrue);
      c.dispose();
    });

    test(
      'jumping keeps the range, options and pass, plays from the start',
      () async {
        final e = FakeEngine();
        final c = QuranAudioController(e);
        await c.setOptions(const QuranPlaybackOptions(speed: 1.25));
        await c.start(plan(2, 30, 2, 40));
        await c.jumpTo(5);
        expect(c.value.index, 5);
        expect(c.value.options.speed, 1.25);
        expect(c.value.plan!.range!.end.ayah, 40);
        expect(e.loads.last.pos, Duration.zero);
        c.dispose();
      },
    );

    test('start without play loads the place paused', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 40), fromClip: 3, play: false);
      expect(c.value.status, QuranAudioStatus.paused);
      expect(e.calls, isNot(contains('play')));
      c.dispose();
    });
  });

  group('screens', () {
    late FakeEngine engine;
    late FakeHost host;

    void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      // The playing equalizer moves forever; tests settle with it still.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    Widget app(Widget home, {AppThemePreset theme = AppThemePreset.iamLight}) =>
        ProviderScope(
          overrides: [
            quranDataProvider.overrideWith((ref) async => quran),
            quranAudioHostProvider.overrideWithValue(host),
            noAudioFiles,
            quranAudioDownloadedProvider.overrideWith(
              (ref) async => const QuranAudioDownloaded(),
            ),
            quranAudioSampleEngineProvider.overrideWithValue(FakeEngine.new),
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
            theme: AppTheme.fromPreset(theme),
            home: home,
          ),
        );

    /// A page like the app's tabs: the mini player over a bottom bar.
    Widget shell() => QuranMiniPlayerScaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            key: const Key('open-player'),
            onPressed: () => openQuranAudioPlayer(context),
            child: const Text('page'),
          ),
        ),
      ),
      bottomBar: const SizedBox(key: Key('nav'), height: 80),
    );

    Future<QuranAudioController> playing(int from, int to, {int s = 2}) async {
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(plan(s, from, s, to));
      await engine.play();
      return c;
    }

    setUp(() {
      engine = FakeEngine();
      host = FakeHost(engine);
      QuranAudioUi.fullPlayerOpen.value = 0;
    });

    testWidgets('full player: ayah, place in the range, segments, text', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 40);
      await c.jumpTo(2);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      expect(find.text('তিলাওয়াত চলছে'), findsOneWidget);
      expect(find.text('আল-বাকারা'), findsOneWidget);
      expect(find.text('আয়াত ৩০–৪০'), findsOneWidget);
      expect(find.text('আয়াত ৩২'), findsOneWidget);
      expect(find.text('১১টির মধ্যে ৩য়'), findsOneWidget);
      expect(find.byKey(const Key('audio-range-segments')), findsOneWidget);
      // The verified text of 2:32 from the app's own Quran data.
      final arabic = tester.widget<Text>(
        find.byKey(const Key('audio-player-arabic')),
      );
      expect(arabic.data, contains('سُبْحَٰنَكَ'));
      expect(arabic.textDirection, TextDirection.rtl);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long range shows one bar, not hundreds of segments', (
      tester,
    ) async {
      phone(tester);
      await playing(1, 286);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-range-bar')), findsOneWidget);
      expect(find.byKey(const Key('audio-range-segments')), findsNothing);
    });

    testWidgets('the longest ayah scrolls inside its card on a small phone', (
      tester,
    ) async {
      phone(tester, const Size(320, 640));
      await playing(282, 283);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final scroll = find.byKey(const Key('audio-player-ayah-scroll'));
      expect(scroll, findsOneWidget);
      // The controls stay on screen.
      expect(
        find.byKey(const Key('audio-player-play')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('audio-tool-ayahs')).hitTestable(),
        findsOneWidget,
      );
      await tester.drag(scroll, const Offset(0, -400));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('⏮ is off on the first ayah and ⏭ on the last', (tester) async {
      phone(tester);
      final c = await playing(30, 31);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      IconButton button(String key) =>
          tester.widget<IconButton>(find.byKey(Key(key)));
      expect(button('audio-player-previous').onPressed, isNull);
      expect(button('audio-player-next').onPressed, isNotNull);
      await c.jumpTo(1);
      await tester.pumpAndSettle();
      expect(button('audio-player-next').onPressed, isNull);
      expect(button('audio-player-previous').onPressed, isNotNull);
    });

    testWidgets('mini player: shared state, opens the player, hides there', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(shell()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quran-mini-player')), findsNothing);

      final c = await playing(30, 40);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quran-mini-player')), findsOneWidget);
      expect(find.text('আল-বাকারা · আয়াত ৩০'), findsOneWidget);
      // The page ends above it, so it covers nothing.
      final page = tester.getBottomLeft(find.byKey(const Key('open-player')));
      expect(
        page.dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('quran-mini-player'))).dy,
        ),
      );

      // Pause from the mini player; the full player shows the same.
      await tester.tap(find.byKey(const Key('quran-mini-play')));
      await tester.pumpAndSettle();
      expect(c.value.status, QuranAudioStatus.paused);
      final loads = engine.loads.length;
      await tester.tap(find.byKey(const Key('quran-mini-open')));
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      expect(find.text('থেমে আছে'), findsOneWidget);
      expect(find.byKey(const Key('quran-mini-player')), findsNothing);
      // Opening it never restarts or reloads the session.
      expect(engine.loads.length, loads);

      // A second open while one is up does nothing.
      await openQuranAudioPlayer(
        tester.element(find.byType(QuranAudioPlayerScreen)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('audio-player-minimize')));
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioPlayerScreen), findsNothing);
      expect(find.byKey(const Key('quran-mini-player')), findsOneWidget);
      expect(c.value.status, QuranAudioStatus.paused);
      expect(engine.loads.length, loads);
    });

    testWidgets('mini ⏭ and ✕: next ayah, then stop and go away', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(shell()));
      final c = await playing(30, 32);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quran-mini-next')));
      await tester.pumpAndSettle();
      engine.index.add(1);
      await tester.pumpAndSettle();
      expect(find.text('আল-বাকারা · আয়াত ৩১'), findsOneWidget);

      await tester.tap(find.byKey(const Key('quran-mini-close')));
      await tester.pumpAndSettle();
      expect(c.value.status, QuranAudioStatus.idle);
      expect(find.byKey(const Key('quran-mini-player')), findsNothing);
      // Nothing brings it back by itself.
      await tester.pump(const Duration(seconds: 5));
      expect(find.byKey(const Key('quran-mini-player')), findsNothing);
    });

    testWidgets('the notification opens the full player once', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(shell()));
      await playing(30, 40);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quran-mini-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-player-minimize')));
      await tester.pumpAndSettle();
      expect(host.tap, isNotNull);
      host.tap!();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      host.tap!();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
    });

    testWidgets('ayah list: live state, heard, skipped, jump', (tester) async {
      phone(tester);
      final c = await playing(30, 40);
      engine.index.add(1); // 30 heard
      await c.next(); // 31 jumped over
      engine.index.add(2);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-ayahs')));
      await tester.pumpAndSettle();
      expect(find.text('আয়াতের তালিকা'), findsOneWidget);
      String status(int clip) => tester
          .widget<Semantics>(
            find
                .descendant(
                  of: find.byKey(Key('audio-queue-$clip')),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .label!;
      expect(status(0), contains('শোনা হয়েছে'));
      expect(status(1), contains('বাকি')); // jumped over, not heard
      expect(status(2), contains('চলছে'));
      expect(status(3), contains('বাকি'));

      await tester.tap(find.byKey(const Key('audio-queue-6')));
      await tester.pumpAndSettle();
      expect(c.value.index, 6);
      expect(status(6), contains('চলছে'));
      // The sheet stays open and follows the player.
      expect(find.text('আয়াতের তালিকা'), findsOneWidget);
      expect(c.value.plan!.range!.start.ayah, 30);
    });

    testWidgets('a long range lists lazily and finds an ayah number', (
      tester,
    ) async {
      phone(tester);
      await playing(1, 286);
      await tester.pumpWidget(app(const QuranAudioPlayerScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-ayahs')));
      await tester.pumpAndSettle();
      // Only what is on screen is built.
      expect(find.byKey(const Key('audio-queue-280')), findsNothing);
      await tester.enterText(find.byKey(const Key('audio-queue-find')), '২৫৫');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      // Al-Baqarah 1 has a bismillah first: ayah 255 is clip 255.
      expect(find.byKey(const Key('audio-queue-255')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('audio-queue-find')), '300');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('আয়াত ৩০০ এই রেঞ্জে নেই'), findsOneWidget);
    });

    testWidgets('player and mini player fit a small phone in every theme', (
      tester,
    ) async {
      phone(tester, const Size(320, 640));
      await playing(30, 40);
      for (final theme in AppThemePreset.values) {
        await tester.pumpWidget(app(shell(), theme: theme));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$theme mini');
        await tester.tap(find.byKey(const Key('quran-mini-open')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$theme player');
        await tester.tap(find.byKey(const Key('audio-player-minimize')));
        await tester.pumpAndSettle();
      }
    });
  });
}
