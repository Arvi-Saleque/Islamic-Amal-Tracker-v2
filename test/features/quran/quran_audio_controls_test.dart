import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_ui_common.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Audio UI batch 3 (docs/notes/quran-audio-ui.md): repeat and pause (06),
/// practice (07), speed (08), sleep timer (09, 10).

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('controller', () {
    late FakeEngine e;
    late FakeTimers t;
    late QuranAudioController c;

    setUp(() {
      e = FakeEngine()..gapSupport = false;
      t = FakeTimers();
      c = QuranAudioController(e, now: () => t.now, timer: t.call);
    });
    tearDown(() => c.dispose());

    Future<void> finish() async {
      e.complete();
      await pumpEventQueue();
    }

    test('a pause knows its length and what plays after it', () async {
      await c.setOptions(
        const QuranPlaybackOptions(ayahPlays: 3, gap: QuranGapMode.s5),
      );
      await c.start(plan(2, 30, 2, 31));
      await finish();
      expect(c.value.inGap, isTrue);
      expect(c.value.gapTotal, const Duration(seconds: 5));
      expect(c.value.gapNextClip, 0);
      expect(c.value.gapNextPlay, 2);
    });

    test(
      'skipping the pause plays what was planned, never the next ayah',
      () async {
        await c.setOptions(
          const QuranPlaybackOptions(ayahPlays: 2, gap: QuranGapMode.s10),
        );
        await c.start(plan(2, 30, 2, 31));
        await finish();
        expect(c.value.inGap, isTrue);
        await c.skipGap();
        expect(c.value.inGap, isFalse);
        expect(c.value.index, 0);
        expect(c.value.ayahPlay, 2);
        expect(t.active, 0); // no stale countdown left behind
        // After the second recitation the next ayah comes, with its pause.
        await finish();
        await c.skipGap();
        expect(c.value.index, 1);
        expect(c.value.ayahPlay, 1);
      },
    );

    test('the adaptive pause follows the speed: 12 s at 1.5× is 8 s', () async {
      await c.setOptions(
        const QuranPlaybackOptions(gap: QuranGapMode.adaptive, speed: 1.5),
      );
      await c.start(plan(2, 30, 2, 31));
      e.durations.add(const Duration(seconds: 12));
      await finish();
      expect(c.value.gapTotal, const Duration(seconds: 8));
    });

    test(
      'a call during the practice pause holds it; nothing starts later',
      () async {
        await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s5));
        await c.start(plan(2, 30, 2, 31));
        await finish();
        t.elapse(const Duration(seconds: 2));
        await c.onInterruption(QuranInterruption.pauseBegin);
        expect(c.value.status, QuranAudioStatus.paused);
        await c.onInterruption(QuranInterruption.pauseEnd);
        t.elapse(const Duration(minutes: 1));
        await pumpEventQueue();
        expect(c.value.index, 0); // still in the pause, held
        expect(c.value.status, QuranAudioStatus.paused);
        expect(c.value.gapLeft, const Duration(seconds: 3));
      },
    );

    test(
      'the timer running out in a pause stops without another ayah',
      () async {
        await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s10));
        await c.start(plan(2, 30, 2, 31));
        c.setSleepTimer(
          const QuranSleepTimer.after(Duration(seconds: 30), finishAyah: true),
        );
        await finish();
        expect(c.value.inGap, isTrue);
        t.elapse(const Duration(seconds: 30));
        await pumpEventQueue();
        expect(c.value.status, QuranAudioStatus.paused);
        expect(c.value.pauseReason, QuranPauseReason.sleepTimer);
        expect(c.value.index, 0);
        expect(c.value.sleep, isNull);
      },
    );

    test('extending the timer moves the real deadline', () async {
      await c.start(plan(2, 30, 2, 40));
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
      final ends = c.value.sleepEndsAt!;
      t.elapse(const Duration(minutes: 10));
      c.extendSleepTimer(const Duration(minutes: 5));
      expect(c.value.sleepEndsAt, ends.add(const Duration(minutes: 5)));
      expect(c.value.sleep!.after, const Duration(minutes: 20));
      t.elapse(const Duration(minutes: 9));
      await pumpEventQueue();
      expect(c.value.sleep, isNotNull); // the old deadline did nothing
      t.elapse(const Duration(minutes: 1));
      await pumpEventQueue();
      expect(c.value.sleep, isNull);
    });

    test('cancelling the timer keeps playing', () async {
      await c.start(plan(2, 30, 2, 40));
      await e.play();
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
      c.setSleepTimer(null);
      t.elapse(const Duration(hours: 1));
      await pumpEventQueue();
      expect(c.value.status, QuranAudioStatus.playing);
    });

    test(
      'a new session drops the old timer; a reciter change keeps it',
      () async {
        await c.start(plan(2, 30, 2, 40));
        c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
        await c.start(
          plan(2, 30, 2, 40, reciter: 'husary'),
          keepSleepTimer: true,
        );
        expect(c.value.sleep, isNotNull);
        await c.start(plan(36, 1, 36, 10));
        expect(c.value.sleep, isNull);
        expect(t.active, 0);
      },
    );

    test('end of range with range ×∞ stops after this pass', () async {
      await c.setOptions(const QuranPlaybackOptions(rangePlays: 0));
      await c.start(plan(2, 30, 2, 31));
      c.setSleepTimer(const QuranSleepTimer.endOfRange());
      e.index.add(1);
      await finish();
      expect(c.value.status, QuranAudioStatus.ended);
      expect(c.value.rangeCycle, 1);
    });
  });

  group('sheets', () {
    late FakeEngine engine;
    late FakeHost host;

    void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    Widget app({AppThemePreset theme = AppThemePreset.iamLight}) =>
        ProviderScope(
          overrides: [
            quranDataProvider.overrideWith((ref) async => quran),
            quranAudioHostProvider.overrideWithValue(host),
            noAudioFiles,
            quranAudioDownloadedProvider.overrideWith(
              (ref) async => const QuranAudioDownloaded(),
            ),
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
            home: const QuranAudioPlayerScreen(),
          ),
        );

    Future<QuranAudioController> playing(int from, int to) async {
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(plan(2, from, 2, to));
      await engine.play();
      return c;
    }

    setUp(() {
      engine = FakeEngine()..gapSupport = false;
      host = FakeHost(engine);
      QuranAudioUi.fullPlayerOpen.value = 0;
    });

    testWidgets('repeat: 3 × 2 over 11 ayahs is 66; close drops, apply keeps', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 40);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-repeat')));
      await tester.pumpAndSettle();
      expect(find.text('রিপিট ও বিরতি'), findsOneWidget);
      await tester.tap(find.byKey(const Key('repeat-ayah-3')));
      await tester.tap(find.byKey(const Key('repeat-range-2')));
      await tester.pump();
      expect(find.textContaining('মোট ৬৬ বার'), findsOneWidget);
      // ✕ drops the draft.
      await tester.tap(find.byKey(const Key('sheet-close')));
      await tester.pumpAndSettle();
      expect(c.value.options, const QuranPlaybackOptions());

      await tester.tap(find.byKey(const Key('audio-tool-repeat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('repeat-ayah-3')));
      await tester.tap(find.byKey(const Key('repeat-range-2')));
      await tester.ensureVisible(find.byKey(const Key('repeat-gap-adaptive')));
      await tester.tap(find.byKey(const Key('repeat-gap-adaptive')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('repeat-apply')));
      await tester.tap(find.byKey(const Key('repeat-apply')));
      await tester.pumpAndSettle();
      expect(
        c.value.options,
        const QuranPlaybackOptions(
          ayahPlays: 3,
          rangePlays: 2,
          gap: QuranGapMode.adaptive,
        ),
      );
      // The range was not started again.
      expect(c.value.plan!.range!.start.ayah, 30);
      expect(find.text('শুনেছেন ১/৩ বার'), findsOneWidget);
      expect(find.text('রেঞ্জ ১/২'), findsOneWidget);
    });

    testWidgets('repeat: ∞ per ayah turns range repeat off; reset', (
      tester,
    ) async {
      phone(tester);
      await playing(30, 40);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-repeat')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('repeat-range-5')));
      await tester.tap(find.byKey(const Key('repeat-ayah-0')));
      await tester.pump();
      expect(find.textContaining('পরের আয়াতে যান'), findsOneWidget);
      final range = tester.widget<InkWell>(
        find.descendant(
          of: find.byKey(const Key('repeat-range-2')),
          matching: find.byType(InkWell),
        ),
      );
      expect(range.onTap, isNull);
      expect(find.byKey(const Key('repeat-total')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('repeat-reset')));
      await tester.tap(find.byKey(const Key('repeat-reset')));
      await tester.pump();
      expect(find.text('প্রতি আয়াত ১ বার · পুরো রেঞ্জ ১ বার'), findsOneWidget);
    });

    testWidgets('practice: countdown, what is next, pause and skip', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 31);
      await c.setOptions(
        const QuranPlaybackOptions(ayahPlays: 3, gap: QuranGapMode.s10),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      engine.complete();
      await tester.pumpAndSettle();
      expect(find.text('মুখস্থ অনুশীলন'), findsOneWidget);
      expect(find.byKey(const Key('practice-panel')), findsOneWidget);
      expect(find.text('এবার আপনি পড়ুন'), findsOneWidget);
      expect(find.text('১০'), findsOneWidget);
      expect(find.text('এরপর আয়াত ৩০ · ২য় বার'), findsOneWidget);
      // The seek bar and ▶ give way to the practice controls.
      expect(find.byKey(const Key('audio-player-seek')), findsNothing);

      await tester.tap(find.byKey(const Key('practice-pause')));
      await tester.pump();
      expect(c.value.status, QuranAudioStatus.paused);
      expect(find.text('চালিয়ে যান'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(c.value.inGap, isTrue); // held, nothing started

      await tester.tap(find.byKey(const Key('practice-skip')));
      await tester.pumpAndSettle();
      expect(c.value.inGap, isFalse);
      expect(c.value.index, 0);
      expect(c.value.ayahPlay, 2);
      expect(find.byKey(const Key('audio-player-seek')), findsOneWidget);
    });

    testWidgets('speed: changes at once, sheet stays, paused stays paused', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 40);
      await c.playPause();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-speed')));
      await tester.pumpAndSettle();
      final loads = engine.loads.length;
      await tester.tap(find.byKey(const Key('speed-1.25')));
      await tester.pumpAndSettle();
      expect(engine.speed, 1.25);
      expect(c.value.status, QuranAudioStatus.paused);
      expect(engine.loads.length, loads); // the ayah was not restarted
      expect(find.text('তিলাওয়াতের গতি'), findsOneWidget);
      expect(find.text('দ্রুত পুনরাবৃত্তি'), findsOneWidget);
      await tester.tap(find.byKey(const Key('speed-reset')));
      await tester.pumpAndSettle();
      expect(engine.speed, 1);
      Navigator.of(
        tester.element(find.byKey(const Key('speed-current'))),
      ).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-speed')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('speed-0.75')));
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byKey(const Key('speed-current'))),
      ).pop();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('audio-tool-speed')),
          matching: find.text('০.৭৫×'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sleep timer: set 30 min, then the running timer and +5', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 40);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-timer')));
      await tester.pumpAndSettle();
      expect(find.text('স্লিপ টাইমার'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sleep-30')));
      await tester.pump();
      expect(find.text('৩০ মিনিট পরে থামান'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('sleep-start')));
      await tester.tap(find.byKey(const Key('sleep-start')));
      await tester.pumpAndSettle();
      expect(c.value.sleep!.after, const Duration(minutes: 30));
      expect(c.value.sleep!.finishAyah, isTrue); // on by default
      expect(find.byKey(const Key('audio-tool-timer-left')), findsOneWidget);

      await tester.tap(find.byKey(const Key('audio-tool-timer')));
      await tester.pumpAndSettle();
      expect(find.text('স্লিপ টাইমার চালু'), findsOneWidget);
      final before = c.value.sleepEndsAt!;
      await tester.tap(find.byKey(const Key('sleep-add-5')));
      await tester.pump();
      expect(
        c.value.sleepEndsAt!.difference(before).inSeconds,
        closeTo(300, 1),
      );
      // ✕ closes; the timer stays.
      await tester.tap(find.byKey(const Key('sheet-close')));
      await tester.pumpAndSettle();
      expect(c.value.sleep, isNotNull);

      await tester.tap(find.byKey(const Key('audio-tool-timer')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('sleep-cancel')));
      await tester.tap(find.byKey(const Key('sleep-cancel')));
      await tester.pumpAndSettle();
      expect(c.value.sleep, isNull);
      expect(c.value.status, QuranAudioStatus.playing);
    });

    testWidgets('sleep timer: custom length is checked; end of range', (
      tester,
    ) async {
      phone(tester);
      final c = await playing(30, 40);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-tool-timer')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sleep-custom')));
      await tester.pump();
      // 0 h 20 min to start with; down to 0 is not allowed.
      for (var i = 0; i < 4; i++) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('sleep-minutes')),
            matching: find.byIcon(Icons.remove_rounded),
          ),
        );
        await tester.pump();
      }
      expect(find.text('০ মিনিটের বেশি সময় বেছে নিন'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('sleep-hours')),
          matching: find.byIcon(Icons.add_rounded),
        ),
      );
      await tester.pump();
      expect(find.text('১ ঘণ্টা ০ মিনিট পরে থামান'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('sleep-end')));
      await tester.tap(find.byKey(const Key('sleep-end')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('sleep-start')));
      await tester.tap(find.byKey(const Key('sleep-start')));
      await tester.pumpAndSettle();
      expect(c.value.sleep!.endOfRange, isTrue);
      expect(
        find.descendant(
          of: find.byKey(const Key('audio-tool-timer')),
          matching: find.text('রেঞ্জ শেষে'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('audio-tool-timer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sleep-active-end')), findsOneWidget);
      expect(find.byKey(const Key('sleep-active-left')), findsNothing);
    });

    testWidgets('sheets fit a small phone in every theme', (tester) async {
      phone(tester, const Size(320, 640));
      await playing(30, 40);
      for (final theme in AppThemePreset.values) {
        await tester.pumpWidget(app(theme: theme));
        await tester.pumpAndSettle();
        for (final tool in ['repeat', 'speed', 'timer']) {
          await tester.tap(find.byKey(Key('audio-tool-$tool')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$theme $tool');
          expect(
            find.byKey(const Key('sheet-close')),
            findsOneWidget,
            reason: '$theme $tool',
          );
          await tester.tap(find.byKey(const Key('sheet-close')));
          await tester.pumpAndSettle();
        }
      }
    });
  });
}
