import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_probe.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_test_screen.dart';

import 'quran_audio_fakes.dart';

/// Phase 0 recitation audio: plans (which files, in which order, with which
/// bismillah), the player's rules on a fake engine (no phone, no network),
/// the source check's sums, and the test page. Real playback and listening
/// are phone checks (docs/notes/quran-audio-phase0.md).

void main() {
  group('plan', () {
    test('Al-Baqarah 30-40, Alafasy 64 kbps: 11 files, EveryAyah first', () {
      final p = plan(2, 30, 2, 40);
      expect(p.isValid, isTrue);
      expect(p.clips, hasLength(11));
      expect(p.notes, isEmpty);
      expect(p.clips.first.ref, const QuranRef(2, 30));
      expect(p.clips.last.ref, const QuranRef(2, 40));
      expect(
        urls(p).first,
        'https://everyayah.com/data/Alafasy_64kbps/002030.mp3',
      );
      expect(
        urls(p).last,
        'https://everyayah.com/data/Alafasy_64kbps/002040.mp3',
      );
      // Fallback: the same ayahs by global number (2:30 is the 37th ayah).
      expect(
        urls(p, 1).first,
        'https://cdn.islamic.network/quran/audio/64/ar.alafasy/37.mp3',
      );
      expect(
        urls(p, 1).last,
        'https://cdn.islamic.network/quran/audio/64/ar.alafasy/47.mp3',
      );
    });

    test('Al-Baqarah 150-155 and 255 only', () {
      expect(plan(2, 150, 2, 155).clips.map((c) => c.ref.ayah), [
        150,
        151,
        152,
        153,
        154,
        155,
      ]);
      final one = plan(2, 255, 2, 255);
      expect(one.clips, hasLength(1));
      expect(urls(one), [
        'https://everyayah.com/data/Alafasy_64kbps/002255.mp3',
      ]);
      expect(
        urls(one, 1).single,
        'https://cdn.islamic.network/quran/audio/64/ar.alafasy/262.mp3',
      );
    });

    test('128 kbps uses the 128 folders', () {
      expect(
        urls(plan(2, 30, 2, 30, q: QuranAudioQuality.kbps128)).single,
        'https://everyayah.com/data/Alafasy_128kbps/002030.mp3',
      );
      expect(
        urls(plan(2, 30, 2, 30, q: QuranAudioQuality.kbps128), 1).single,
        'https://cdn.islamic.network/quran/audio/128/ar.alafasy/37.mp3',
      );
    });

    test('Al-Fatihah 1-7: ayah 1 is the bismillah, nothing added', () {
      final p = plan(1, 1, 1, 7);
      expect(p.clips, hasLength(7));
      expect(p.clips.any((c) => c.isBismillah), isFalse);
      expect(urls(p).first, endsWith('/001001.mp3'));
      expect(p.notes, [
        const QuranAudioNote(QuranAudioNoteKind.fatihaBismillahIsAyah1, 1),
      ]);
    });

    test('At-Tawbah from ayah 1: no bismillah', () {
      final p = plan(9, 1, 9, 5);
      expect(p.clips.first.ref, const QuranRef(9, 1));
      expect(p.clips.first.isBismillah, isFalse);
      expect(p.clips, hasLength(5));
      expect(p.notes, [
        const QuranAudioNote(QuranAudioNoteKind.tawbahNoBismillah, 9),
      ]);
    });

    test("Al-Ikhlas 1-4, Alafasy: the bismillah (his 1:1) first", () {
      final p = plan(112, 1, 112, 4);
      expect(p.clips, hasLength(5));
      expect(p.clips.first.isBismillah, isTrue);
      expect(p.clips.first.ref, const QuranRef(112, 1));
      // The SSS000 files failed on the phone; 1:1 is the bismillah, with
      // the fallback's 1:1 too.
      expect(
        urls(p).first,
        'https://everyayah.com/data/Alafasy_64kbps/001001.mp3',
      );
      expect(
        p.clips.first.candidates[1].url.toString(),
        'https://cdn.islamic.network/quran/audio/64/ar.alafasy/1.mp3',
      );
      expect(p.notes, [
        const QuranAudioNote(QuranAudioNoteKind.bismillahFileAdded, 112),
      ]);
      expect(p.clips.skip(1).map((c) => c.ref.ayah), [1, 2, 3, 4]);
      // The bismillah is not counted as an ayah.
      expect(p.ayahCount, 4);
      expect(p.ayahNumberAt(0), isNull);
      expect(p.ayahNumberAt(1), 1);
      expect(p.ayahNumberAt(4), 4);
    });

    test('Husary: his own 1:1 as the bismillah', () {
      final p = plan(112, 1, 112, 4, reciter: 'husary');
      expect(p.clips, hasLength(5));
      expect(urls(p).first, endsWith('/Husary_64kbps/001001.mp3'));
      // Islamic Network has no Husary edition here: one source only.
      expect(p.clips.every((c) => c.candidates.length == 1), isTrue);
      expect(urls(p)[1], endsWith('/Husary_64kbps/112001.mp3'));
    });

    test('the bismillah can be turned off', () {
      final p = planQuranAudio(
        data: quran,
        start: const QuranRef(2, 1),
        end: const QuranRef(2, 3),
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
        withBismillah: false,
      );
      expect(p.clips.map((c) => c.ref.ayah), [1, 2, 3]);
      expect(p.clips.any((c) => c.isBismillah), isFalse);
      expect(p.notes, [
        const QuranAudioNote(QuranAudioNoteKind.bismillahOff, 2),
      ]);
      expect(p.withBismillah, isFalse);
      // Al-Fatihah keeps 1:1 as its own ayah 1 either way.
      expect(plan(1, 1, 1, 2).clips.map((c) => c.ref.ayah), [1, 2]);
    });

    test('a range starting mid-surah gets no bismillah', () {
      expect(plan(2, 2, 2, 5).clips.any((c) => c.isBismillah), isFalse);
    });

    test('last ayah of a surah, and across a surah end', () {
      final last = plan(2, 286, 2, 286);
      expect(last.clips.single.ref, const QuranRef(2, 286));
      expect(urls(last).single, endsWith('/002286.mp3'));
      expect(urls(last, 1).single, endsWith('/293.mp3'));

      final end = plan(114, 6, 114, 6);
      expect(urls(end, 1).single, endsWith('/6236.mp3'));

      final across = plan(113, 5, 114, 2);
      expect(across.clips.map((c) => c.toString()), [
        '113:5',
        'bismillah(114:1)',
        '114:1',
        '114:2',
      ]);
    });

    test('invalid ranges are errors, never swapped or clamped', () {
      expect(plan(2, 40, 2, 30).error, QuranAudioPlanError.startAfterEnd);
      expect(plan(2, 0, 2, 3).error, QuranAudioPlanError.invalidAyah);
      expect(plan(2, 280, 2, 287).error, QuranAudioPlanError.invalidAyah);
      expect(plan(115, 1, 115, 1).error, QuranAudioPlanError.invalidAyah);
      expect(
        plan(2, 30, 2, 40, reciter: 'nobody').error,
        QuranAudioPlanError.noSource,
      );
      expect(plan(2, 40, 2, 30).clips, isEmpty);
    });
  });

  group('controller', () {
    late FakeEngine engine;
    late QuranAudioController c;

    setUp(() {
      engine = FakeEngine();
      c = QuranAudioController(engine);
    });

    tearDown(() => c.dispose());

    test(
      'plays the range from its first ayah and stops after the last',
      () async {
        final p = plan(2, 30, 2, 40);
        await c.start(p);
        expect(engine.loads, hasLength(1));
        expect(engine.loads.single.at, 0);
        expect(engine.lastUrls, urls(p)); // only the range, nothing after
        expect(c.value.status, QuranAudioStatus.playing);
        expect(c.value.clip!.ref, const QuranRef(2, 30));

        for (var i = 1; i < 11; i++) {
          engine.index.add(i);
        }
        expect(c.value.clip!.ref, const QuranRef(2, 40));
        engine.processing.add(QuranEngineProcessing.completed);
        expect(c.value.status, QuranAudioStatus.ended);
        expect(engine.calls.last, 'pause');
        expect(engine.loads, hasLength(1));
      },
    );

    test(
      'a failed file moves to the fallback source of the same ayah',
      () async {
        final p = plan(2, 30, 2, 40);
        await c.start(p);
        engine.index.add(3);
        engine.errors.add((index: 3, message: 'Source error: HTTP 404'));
        await pumpEventQueue();
        expect(engine.loads, hasLength(2));
        expect(engine.loads.last.at, 3);
        expect(engine.lastUrls[3], urls(p, 1)[3]); // only 2:33 switched
        expect(engine.lastUrls[2], urls(p)[2]);
        expect(c.value.sourceOf[3], 1);
        expect(c.value.status, QuranAudioStatus.playing);
        expect(c.value.clip!.ref, const QuranRef(2, 33));
      },
    );

    test(
      'when every source fails it stops on that ayah, never skips',
      () async {
        final p = plan(2, 30, 2, 40);
        await c.start(p);
        engine.index.add(2);
        engine.errors.add((index: 2, message: 'no network'));
        await pumpEventQueue();
        engine.errors.add((index: 2, message: 'no network'));
        await pumpEventQueue();
        expect(c.value.status, QuranAudioStatus.error);
        expect(c.value.errorIndex, 2);
        expect(c.value.clip!.ref, const QuranRef(2, 32));
        expect(engine.calls.last, 'pause');
        final loadsBefore = engine.loads.length;

        // Nothing moves on by itself.
        await pumpEventQueue();
        expect(engine.loads, hasLength(loadsBefore));

        await c.retry();
        expect(engine.loads.last.at, 2);
        expect(engine.lastUrls[2], urls(p)[2]); // back to the main source
        expect(c.value.status, QuranAudioStatus.playing);
      },
    );

    test('skip after an error is the listener\'s choice', () async {
      final p = plan(2, 30, 2, 32); // 3 clips, fallback available
      await c.start(p);
      engine.index.add(1);
      engine.errors.add((index: 1, message: 'x'));
      await pumpEventQueue();
      engine.errors.add((index: 1, message: 'x'));
      await pumpEventQueue();
      expect(c.value.status, QuranAudioStatus.error);

      await c.skipFailed();
      expect(c.value.skipped, {1});
      expect(engine.lastUrls, [urls(p)[0], urls(p)[2]]);
      expect(engine.loads.last.at, 1); // engine item 1 = clip 2
      expect(c.value.clip!.ref, const QuranRef(2, 32));
      expect(
        c.value.log.map((e) => e.message),
        contains('2:31 skipped by the listener'),
      );
    });

    test('a load that throws on the first file falls back too', () async {
      engine.failNextLoad = Exception('Connection failed');
      final p = plan(2, 255, 2, 255);
      await c.start(p);
      expect(engine.loads, hasLength(2));
      expect(engine.lastUrls.single, urls(p, 1).single);
      expect(c.value.status, QuranAudioStatus.playing);
    });

    test(
      'no network at all: error on the first ayah, nothing played',
      () async {
        final p = plan(2, 255, 2, 255);
        engine.failNextLoad = Exception('no network');
        final started = c.start(p);
        await started;
        // The fallback load fails as well.
        expect(engine.loads, hasLength(2));
        engine.failNextLoad = null;
        engine.errors.add((index: 0, message: 'no network'));
        await pumpEventQueue();
        expect(c.value.status, QuranAudioStatus.error);
        expect(c.value.errorIndex, 0);
      },
    );

    test(
      'a file failing while the ayah before it plays resumes there',
      () async {
        final p = plan(2, 30, 2, 40);
        await c.start(p);
        engine.index.add(4);
        engine.pos = const Duration(seconds: 7);
        engine.errors.add((index: 5, message: 'HttpDataSource error'));
        await pumpEventQueue();
        expect(engine.loads.last.at, 4);
        expect(engine.loads.last.pos, const Duration(seconds: 7));
        expect(engine.lastUrls[5], urls(p, 1)[5]);
      },
    );

    test('next, previous and stop', () async {
      await c.start(plan(2, 30, 2, 40));
      await c.next();
      expect(engine.calls.last, 'seek@1');
      expect(c.value.clip!.ref, const QuranRef(2, 31));
      await c.previous();
      expect(engine.calls.last, 'seek@0');
      await c.previous(); // already first: no move
      expect(engine.calls.last, 'seek@0');
      await c.playPause();
      expect(engine.calls.last, 'pause');
      expect(c.value.status, QuranAudioStatus.paused);
      await c.stop();
      expect(c.value.status, QuranAudioStatus.idle);
    });

    test('dispose releases the player', () async {
      final e = FakeEngine();
      QuranAudioController(e).dispose();
      await pumpEventQueue();
      expect(e.calls, contains('dispose'));
    });
  });

  group('source check', () {
    test('sums sizes and lengths per source and compares them', () async {
      final p = plan(2, 30, 2, 31);
      final sizes = {
        'everyayah.com/data/Alafasy_64kbps/002030.mp3': 244736,
        'everyayah.com/data/Alafasy_64kbps/002031.mp3': 218112,
        'cdn.islamic.network/quran/audio/64/ar.alafasy/37.mp3': 244736,
        'cdn.islamic.network/quran/audio/64/ar.alafasy/38.mp3': 1000,
      };
      final r = await probeQuranAudio(
        p,
        head: (u) async {
          final b = sizes['${u.host}${u.path}'];
          return (
            status: b == null ? 404 : 200,
            headers: {
              if (b != null) 'content-length': '$b',
              'content-type': 'audio/mpeg',
            },
          );
        },
        readDuration: (u) async => const Duration(seconds: 30),
      );
      expect(r.totalBytes('everyayah'), 244736 + 218112);
      expect(r.totalDuration('everyayah'), const Duration(minutes: 1));
      expect(r.failures('everyayah'), 0);
      expect(r.sameSize('everyayah', 'islamic-network'), (
        same: 1,
        compared: 2,
      ));
      expect(r.report(), contains('everyayah: 2/2 ok, 452 KB, 1m0.0s'));
    });

    test('a refused request counts as a failure', () async {
      final r = await probeQuranAudio(
        plan(2, 255, 2, 255),
        head: (u) async => throw const SocketException('no network'),
        readDuration: (u) async => null,
      );
      expect(r.failures('everyayah'), 1);
      expect(r.failures('islamic-network'), 1);
      expect(r.report(), contains('ERR'));
    });
  });

  group('test page', () {
    void tall(WidgetTester tester) {
      tester.view.physicalSize = const Size(390, 2400) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    late FakeHost host;
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Widget app(FakeEngine engine) {
      host = FakeHost(engine);
      return ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          noAudioFiles,
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamDark),
          home: const QuranAudioTestScreen(),
        ),
      );
    }

    testWidgets('plays Al-Baqarah 30-40 and shows the playing ayah', (
      tester,
    ) async {
      tall(tester);
      final engine = FakeEngine();
      await tester.pumpWidget(app(engine));
      await tester.pumpAndSettle();
      expect(find.textContaining('১১টা আয়াত'), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pump();
      expect(engine.loads.single.items, hasLength(11));
      engine.index.add(2);
      await tester.pump();
      expect(find.textContaining('৩২'), findsWidgets);
      expect(find.textContaining('আয়াত ৩/১১'), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-stop')));
      await tester.pump();
      expect(find.text('কিছু বাজছে না'), findsOneWidget);
    });

    testWidgets('repeat, pause and speed chips reach the player', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 4000) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final engine = FakeEngine();
      await tester.pumpWidget(app(engine));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-ayah-plays-3')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('audio-gap-QuranGapMode.s2')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('audio-speed-1.25')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pump();
      // One ayah at a time, at 1.25x.
      expect(engine.loads.single.items, hasLength(1));
      expect(engine.speed, 1.25);
      expect(find.textContaining('রিপিট ১/৩'), findsOneWidget);
      engine.complete();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('বিরতি: আর'), findsOneWidget);
      // The sleep timer, then off again (no timer left running).
      await tester.tap(find.byKey(const Key('audio-sleep-15')));
      await tester.pump();
      expect(find.textContaining('স্লিপ টাইমার: আর'), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-sleep-off')));
      await tester.pump();
      expect(find.textContaining('স্লিপ টাইমার: আর'), findsNothing);
      await tester.tap(find.byKey(const Key('audio-stop')));
      await tester.pump();
    });

    testWidgets(
      'the bismillah switch: on plays it first, off starts at ayah 1',
      (tester) async {
        tall(tester);
        final engine = FakeEngine();
        await tester.pumpWidget(app(engine));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('audio-from')), '1');
        await tester.enterText(find.byKey(const Key('audio-to')), '2');
        await tester.pump();
        expect(find.textContaining('২টা আয়াত + বিসমিল্লাহ'), findsOneWidget);
        await tester.tap(find.byKey(const Key('audio-bismillah')));
        await tester.pump();
        expect(find.textContaining('বিসমিল্লাহ বন্ধ'), findsOneWidget);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('audio-play')));
        await tester.tap(find.byKey(const Key('audio-play')));
        await tester.pump();
        expect(engine.lastUrls, [
          for (final a in [1, 2])
            'https://everyayah.com/data/Alafasy_64kbps/00200$a.mp3',
        ]);
        expect(find.textContaining('আয়াত ১/২'), findsOneWidget);
        await tester.tap(find.byKey(const Key('audio-stop')));
        await tester.pump();
      },
    );

    testWidgets('a wrong range shows why and cannot play', (tester) async {
      tall(tester);
      final engine = FakeEngine();
      await tester.pumpWidget(app(engine));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('audio-from')), '40');
      await tester.enterText(find.byKey(const Key('audio-to')), '30');
      await tester.pump();
      expect(find.byKey(const Key('audio-plan-error')), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pump();
      expect(engine.loads, isEmpty);
    });

    testWidgets('an error offers retry and skip', (tester) async {
      tall(tester);
      final engine = FakeEngine();
      await tester.pumpWidget(app(engine));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-play')));
      await tester.pump();
      engine.errors.add((index: 0, message: 'x'));
      await tester.pump();
      engine.errors.add((index: 0, message: 'x'));
      await tester.pump();
      expect(find.byKey(const Key('audio-error')), findsOneWidget);
      expect(find.byKey(const Key('audio-retry')), findsOneWidget);
      expect(find.byKey(const Key('audio-skip')), findsOneWidget);
    });
  });
}
