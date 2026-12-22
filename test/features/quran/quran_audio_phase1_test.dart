import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_test_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Phase 1 (docs/notes/quran-audio-phase1.md): interruptions never restart
/// playback, the media notification's words and buttons, the saved session
/// and manual resume, and that leaving the test page keeps playing. The
/// real notification, lock screen, calls, headsets and alarms are phone
/// checks.

QuranAudioSession session({
  QuranRef at = const QuranRef(2, 33),
  bool bismillah = false,
  bool finished = false,
  Duration position = const Duration(seconds: 12),
}) => QuranAudioSession(
  start: const QuranRef(2, 30),
  end: const QuranRef(2, 40),
  reciterId: 'alafasy',
  quality: QuranAudioQuality.kbps64,
  ref: at,
  isBismillah: bismillah,
  position: position,
  finished: finished,
  savedAt: DateTime.utc(2026, 12, 21, 18),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('interruptions', () {
    late FakeEngine engine;
    late QuranAudioController c;

    setUp(() async {
      engine = FakeEngine();
      c = QuranAudioController(engine);
      await c.start(plan(2, 30, 2, 40));
      engine.index.add(2);
    });

    tearDown(() => c.dispose());

    test('a call or alarm pauses, and its end does not resume', () async {
      await c.onInterruption(QuranInterruption.pauseBegin);
      expect(c.value.status, QuranAudioStatus.paused);
      expect(c.value.pauseReason, QuranPauseReason.interruption);
      expect(engine.calls.last, 'pause');

      await c.onInterruption(QuranInterruption.pauseEnd);
      expect(engine.calls.last, 'pause'); // no play
      expect(c.value.status, QuranAudioStatus.paused);
      expect(c.value.clip!.ref, const QuranRef(2, 32)); // same ayah

      await c.playPause(); // the listener's choice
      expect(engine.calls.last, 'play');
      expect(c.value.pauseReason, QuranPauseReason.none);
    });

    test('unplugged headphones or Bluetooth pause', () async {
      await c.onInterruption(QuranInterruption.becomingNoisy);
      expect(c.value.status, QuranAudioStatus.paused);
      expect(c.value.pauseReason, QuranPauseReason.noisy);
    });

    test('a short sound lowers the volume, then restores it', () async {
      await c.onInterruption(QuranInterruption.duckBegin);
      expect(engine.volume, 0.3);
      expect(c.value.status, QuranAudioStatus.playing);
      await c.onInterruption(QuranInterruption.duckEnd);
      expect(engine.volume, 1);
    });

    test(
      'an interruption while paused by the listener changes nothing',
      () async {
        await c.playPause();
        final before = engine.calls.length;
        await c.onInterruption(QuranInterruption.pauseBegin);
        expect(engine.calls, hasLength(before));
        expect(c.value.pauseReason, QuranPauseReason.none);
      },
    );

    test('seek moves inside the ayah', () async {
      await c.seek(const Duration(seconds: 9));
      expect(engine.calls.last, 'seek 9s');
    });
  });

  group('resume', () {
    test('starts at the saved clip and position', () async {
      final engine = FakeEngine();
      final c = QuranAudioController(engine);
      final p = plan(2, 30, 2, 40);
      final at = session().resumePoint(p);
      expect(at.clip, 3);
      await c.start(p, fromClip: at.clip, position: at.position);
      expect(engine.loads.single.at, 3);
      expect(engine.loads.single.pos, const Duration(seconds: 12));
      expect(engine.lastUrls, urls(p)); // still the whole range, no more
      expect(c.value.clip!.ref, const QuranRef(2, 33));
      c.dispose();
    });

    test('a saved bismillah resumes on the bismillah, not on ayah 1', () {
      final p = plan(112, 1, 112, 4);
      expect(
        session(
          at: const QuranRef(112, 1),
          bismillah: true,
        ).resumePoint(p).clip,
        0,
      );
      expect(session(at: const QuranRef(112, 1)).resumePoint(p).clip, 1);
    });

    test('a finished range or an ayah outside it starts from the top', () {
      final p = plan(2, 30, 2, 40);
      expect(session(finished: true).resumePoint(p), (
        clip: 0,
        position: Duration.zero,
      ));
      expect(session(at: const QuranRef(2, 50)).resumePoint(p).clip, 0);
    });

    test('the store keeps one session, on its own key', () async {
      SharedPreferences.setMockInitialValues({'other': 'x'});
      final store = QuranAudioSessionStore();
      expect(await store.load(), isNull);
      await store.save(session());
      final back = (await store.load())!;
      expect(back.start, const QuranRef(2, 30));
      expect(back.end, const QuranRef(2, 40));
      expect(back.ref, const QuranRef(2, 33));
      expect(back.position, const Duration(seconds: 12));
      expect(back.reciterId, 'alafasy');
      expect(back.quality, QuranAudioQuality.kbps64);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {'other', QuranAudioSessionStore.key});
      expect(
        jsonDecode(prefs.getString(QuranAudioSessionStore.key)!),
        containsPair('bismillah', false),
      );
    });

    test('a broken saved value is ignored', () async {
      SharedPreferences.setMockInitialValues({
        QuranAudioSessionStore.key: '{"v":1}',
      });
      expect(await QuranAudioSessionStore().load(), isNull);
    });
  });

  group('media notification', () {
    late FakeEngine engine;
    late QuranAudioController c;
    late QuranAudioHandler h;
    late QuranAudioSessionStore store;

    setUp(() {
      engine = FakeEngine();
      c = QuranAudioController(engine);
      store = QuranAudioSessionStore();
      h = QuranAudioHandler(
        c,
        labels: const QuranAudioLabels(bangla: true),
        store: store,
      );
    });

    tearDown(() => c.dispose());

    test('shows ayah, range, reciter and the four buttons', () async {
      await c.start(plan(2, 30, 2, 40));
      engine.index.add(2);
      final item = h.mediaItem.value!;
      expect(item.title, 'সূরা আল-বাকারা, আয়াত ৩২');
      expect(item.album, 'আল-বাকারা ৩০–৪০ · আয়াত ৩/১১');
      expect(item.artist, 'মিশারি রাশিদ আল-আফাসি');
      final st = h.playbackState.value;
      expect(st.playing, isTrue);
      expect(st.controls, [
        MediaControl.skipToPrevious,
        MediaControl.pause,
        MediaControl.skipToNext,
        MediaControl.stop,
      ]);
      expect(st.processingState, AudioProcessingState.ready);
    });

    test('English labels and a bismillah clip', () async {
      h.labels = const QuranAudioLabels(bangla: false);
      await c.start(plan(112, 1, 112, 4));
      expect(h.mediaItem.value!.title, startsWith('Bismillah · Surah'));
      expect(h.mediaItem.value!.artist, 'Mishary Rashid Alafasy');
    });

    test('buttons drive the same player', () async {
      await c.start(plan(2, 30, 2, 40));
      await h.skipToNext();
      expect(engine.calls.last, 'seek@1');
      await h.skipToPrevious();
      expect(engine.calls.last, 'seek@0');
      await h.play(); // already playing: nothing
      expect(engine.calls.last, 'seek@0');
      await h.pause();
      expect(engine.calls.last, 'pause');
      expect(h.playbackState.value.controls[1], quranPlayControl);
      await h.play();
      expect(engine.calls.last, 'play');
      await h.stop();
      expect(c.value.status, QuranAudioStatus.idle);
      expect(h.playbackState.value.processingState, AudioProcessingState.idle);
    });

    test('the end of the range is shown as completed and saved', () async {
      await c.start(plan(2, 255, 2, 255));
      engine.processing.add(QuranEngineProcessing.completed);
      expect(
        h.playbackState.value.processingState,
        AudioProcessingState.completed,
      );
      expect(h.playbackState.value.playing, isFalse);
      await pumpEventQueue();
      expect((await store.load())!.finished, isTrue);
    });

    test('the session is saved when the ayah changes', () async {
      await c.start(plan(2, 30, 2, 40));
      engine.index.add(4);
      await pumpEventQueue();
      final saved = (await store.load())!;
      expect(saved.ref, const QuranRef(2, 34));
      expect(saved.finished, isFalse);
    });

    test('the play button sends play/pause, which plays when paused', () async {
      await c.start(plan(2, 30, 2, 40));
      await h.pause();
      final play = h.playbackState.value.controls[1];
      expect(play.action, MediaAction.playPause);
      expect(play.androidIcon, 'drawable/audio_service_play_arrow');
      await h.click(); // what the lock screen's play sends
      expect(engine.calls.last, 'play');
      await pumpEventQueue();
      expect(c.value.status, QuranAudioStatus.playing);
      await h.click(); // a headset press while playing pauses
      expect(engine.calls.last, 'pause');
      await h.click(MediaButton.next);
      expect(engine.calls.last, 'seek@1');
      expect(
        c.value.log.map((e) => e.message),
        containsAllInOrder([
          'system: click media',
          'system: play',
          'system: click media',
          'system: pause',
          'system: click next',
        ]),
      );
    });

    test('position ticks are not sent; a jump or a new ayah is', () async {
      await c.start(plan(2, 30, 2, 40));
      final sent = <PlaybackState>[];
      final sub = h.playbackState.listen(sent.add);
      await pumpEventQueue();
      sent.clear();
      for (var ms = 200; ms <= 1000; ms += 200) {
        engine.positions.add(Duration(milliseconds: ms));
      }
      await pumpEventQueue();
      expect(sent, isEmpty);
      engine.positions.add(const Duration(seconds: 20)); // a seek
      await pumpEventQueue();
      expect(sent, hasLength(1));
      engine.index.add(1);
      await pumpEventQueue();
      expect(sent.length, greaterThan(1));
      expect(sent.last.queueIndex, 1);
      await sub.cancel();
    });

    test('system buttons are written to the log', () async {
      await c.start(plan(2, 30, 2, 40));
      await h.skipToNext();
      await h.pause();
      await h.play();
      final lines = c.value.log.map((e) => e.message).toList();
      expect(
        lines,
        containsAllInOrder(['system: next', 'system: pause', 'system: play']),
      );
    });

    test('a long pause ends the service', () async {
      final e = FakeEngine();
      final ctl = QuranAudioController(e);
      final handler = QuranAudioHandler(
        ctl,
        labels: const QuranAudioLabels(bangla: true),
        store: store,
        idleTimeout: const Duration(milliseconds: 50),
      );
      await ctl.start(plan(2, 30, 2, 40));
      await handler.pause();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(ctl.value.status, QuranAudioStatus.idle);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      // Playing again in time keeps it.
      await ctl.start(plan(2, 30, 2, 40));
      await handler.pause();
      await handler.play();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(ctl.value.status, QuranAudioStatus.playing);
      ctl.dispose();
    });

    test('swiping the app away keeps playing, but ends a paused one', () async {
      await c.start(plan(2, 30, 2, 40));
      await h.onTaskRemoved();
      expect(c.value.status, QuranAudioStatus.playing);
      await h.pause();
      await h.onTaskRemoved();
      expect(c.value.status, QuranAudioStatus.idle);
    });
  });

  group('test page', () {
    void tall(WidgetTester tester) {
      tester.view.physicalSize = const Size(390, 2400) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Widget app(FakeHost host, {Widget? home}) => ProviderScope(
      overrides: [
        quranDataProvider.overrideWith((ref) async => quran),
        quranAudioHostProvider.overrideWithValue(host),
        noAudioFiles,
      ],
      child: MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: home ?? const QuranAudioTestScreen(),
      ),
    );

    testWidgets('offers the last session and resumes only on a tap', (
      tester,
    ) async {
      tall(tester);
      SharedPreferences.setMockInitialValues({
        QuranAudioSessionStore.key: jsonEncode(session().toJson()),
      });
      final engine = FakeEngine();
      final host = FakeHost(engine);
      await tester.pumpWidget(app(host));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-resume')), findsOneWidget);
      expect(engine.loads, isEmpty); // nothing plays by itself
      expect(host.obtained, 0);

      await tester.tap(find.byKey(const Key('audio-resume')));
      await tester.pumpAndSettle();
      expect(engine.loads.single.at, 3);
      expect(engine.loads.single.pos, const Duration(seconds: 12));
      expect(find.textContaining('৩৩'), findsWidgets);
    });

    testWidgets('closing the page keeps playing; reopening shows it', (
      tester,
    ) async {
      tall(tester);
      final engine = FakeEngine();
      final host = FakeHost(engine);
      await tester.pumpWidget(
        app(
          host,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => openQuranAudioTest(context),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('audio-from')), '150');
      await tester.enterText(find.byKey(const Key('audio-to')), '155');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('audio-play')));
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pumpAndSettle();
      engine.index.add(1);
      await tester.pump();

      Navigator.of(tester.element(find.byType(QuranAudioTestScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioTestScreen), findsNothing);
      expect(engine.calls, isNot(contains('stop')));
      expect(engine.calls, isNot(contains('dispose')));
      expect(host.current!.value.status, QuranAudioStatus.playing);

      // The media notification's tap opens the page on the same playback.
      host.tap!.call();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioTestScreen), findsOneWidget);
      expect(find.textContaining('আয়াত ২/৬'), findsOneWidget);
      expect(engine.loads, hasLength(1)); // not restarted

      // Tapping again while it is open opens no second copy.
      host.tap!.call();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioTestScreen), findsOneWidget);
    });

    testWidgets('shows why it paused after a call', (tester) async {
      tall(tester);
      final engine = FakeEngine();
      final host = FakeHost(engine);
      await tester.pumpWidget(app(host));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pumpAndSettle();
      await host.current!.onInterruption(QuranInterruption.pauseBegin);
      await tester.pump();
      expect(find.byKey(const Key('audio-paused-reason')), findsOneWidget);
    });
  });
}
