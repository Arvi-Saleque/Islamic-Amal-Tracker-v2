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
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_recovery.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_audio_fakes.dart';

/// Audio UI batch 5 (docs/notes/quran-audio-ui.md): the recovery sheet
/// when an ayah can't be played (Scene 19) and the completion page
/// (Scene 20).

Future<void> idle() => Future<void>.delayed(Duration.zero);

/// Makes [clip] fail on both of its sources.
/// [wait] lets the controller react (a pump in widget tests).
Future<void> failBoth(
  FakeEngine e,
  int clip,
  String message, [
  Future<void> Function() wait = idle,
]) async {
  e.errors.add((index: clip, message: 'first source: $message'));
  await wait();
  e.errors.add((index: clip, message: message));
  await wait();
}

QuranAudioState failed(String message, {String scheme = 'https'}) {
  final p = plan(2, 30, 2, 32);
  return QuranAudioState(
    plan: p,
    status: QuranAudioStatus.error,
    errorIndex: 1,
    errorMessage: message,
    sourceOf: [0, scheme == 'file' ? 0 : 1, 0],
  );
}

void main() {
  group('player', () {
    test('a range played to its end completes, every ayah heard', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 32));
      e.index.add(1);
      e.index.add(2);
      e.complete();
      await idle();
      expect(c.value.status, QuranAudioStatus.ended);
      expect(c.value.completion, isNotNull);
      expect(quranAudioHeardOf(c.value).left, isEmpty);
      c.dispose();
    });

    test('a stop or a new session never completes', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 31));
      e.index.add(1);
      e.complete();
      await idle();
      expect(c.value.completion, isNotNull);
      await c.stop();
      expect(c.value.completion, isNull);
      await c.start(plan(2, 30, 2, 31));
      expect(c.value.completion, isNull);
      c.dispose();
    });

    test(
      'the sleep timer at the end of the range is not a completion',
      () async {
        final e = FakeEngine();
        final c = QuranAudioController(e);
        await c.start(plan(2, 30, 2, 31));
        c.setSleepTimer(const QuranSleepTimer.endOfRange());
        e.index.add(1);
        e.complete();
        await idle();
        expect(c.value.status, QuranAudioStatus.ended);
        expect(c.value.completion, isNull);
        c.dispose();
      },
    );

    test('an error stops on the ayah; skipping it leaves it unheard', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 32));
      e.index.add(1);
      await failBoth(e, 1, 'HTTP 404');
      expect(c.value.status, QuranAudioStatus.error);
      expect(c.value.errorIndex, 1);
      // Never moved past it by itself.
      expect(c.value.index, 1);
      expect(c.canSkipFailed, isTrue);
      await c.skipFailed();
      expect(c.value.index, 2);
      e.complete();
      await idle();
      expect(c.value.completion, isNotNull);
      final counts = quranAudioHeardOf(c.value);
      expect(counts.heard, [0, 2]);
      expect(counts.left, [1]);
      c.dispose();
    });

    test(
      'no skip past the last ayah; a second retry tap does nothing',
      () async {
        final e = FakeEngine();
        final c = QuranAudioController(e);
        await c.start(plan(2, 30, 2, 31));
        e.index.add(1);
        await failBoth(e, 1, 'boom');
        expect(c.canSkipFailed, isFalse);
        final loads = e.loads.length;
        await c.skipFailed();
        expect(e.loads.length, loads);
        expect(c.value.status, QuranAudioStatus.error);
        await c.retry();
        expect(e.loads.length, loads + 1);
        await c.retry(); // not in error any more
        expect(e.loads.length, loads + 1);
        c.dispose();
      },
    );

    test('start can leave out clips (the remaining ayahs)', () async {
      final e = FakeEngine();
      final c = QuranAudioController(e);
      await c.start(plan(2, 30, 2, 34), fromClip: 1, skip: {0, 2, 4});
      expect(e.loads.last.items, hasLength(2));
      expect(c.value.index, 1);
      expect(c.value.skipped, {0, 2, 4});
      c.dispose();
    });
  });

  group('helpers', () {
    test('causes', () {
      expect(
        quranAudioFailureOf(failed('Failed host lookup: server')),
        QuranAudioFailure.offline,
      );
      expect(
        quranAudioFailureOf(failed('Response code: 404')),
        QuranAudioFailure.missingRecording,
      );
      expect(quranAudioFailureOf(failed('HTTP 503')), QuranAudioFailure.server);
      expect(
        quranAudioFailureOf(failed('UnrecognizedInputFormatException')),
        QuranAudioFailure.unsupported,
      );
      expect(
        quranAudioFailureOf(failed('Connection reset by peer')),
        QuranAudioFailure.network,
      );
      expect(
        quranAudioFailureOf(failed('malformed mp3')),
        QuranAudioFailure.corrupt,
      );
      expect(
        quranAudioFailureOf(failed('Source error')),
        QuranAudioFailure.other,
      );
    });

    test('the next range keeps its length inside the surah', () {
      QuranRange r(int s, int a, int b) =>
          QuranRange(QuranRef(s, a), QuranRef(s, b));
      expect(quranAudioNextRange(quran, r(2, 30, 40)), r(2, 41, 51));
      expect(quranAudioNextRange(quran, r(1, 1, 5)), r(1, 6, 7));
      expect(quranAudioNextRange(quran, r(2, 280, 286)), isNull);
      expect(
        quranAudioNextRange(
          quran,
          const QuranRange(QuranRef(1, 7), QuranRef(2, 3)),
        ),
        isNull,
      );
    });

    test('a bismillah is not counted as an ayah', () {
      final p = plan(2, 1, 2, 3);
      expect(p.clips.first.isBismillah, isTrue);
      final s = QuranAudioState(plan: p, heard: const {0, 1});
      final counts = quranAudioHeardOf(s);
      expect(counts.ayahs, hasLength(3));
      expect(counts.heard, hasLength(1));
      expect(counts.left, hasLength(2));
    });
  });

  group('screens', () {
    late FakeEngine engine;
    late FakeHost host;

    setUp(() {
      engine = FakeEngine();
      host = FakeHost(engine);
    });

    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(320, 640) * 3;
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
            home: const QuranAudioRecoveryWatcher(child: Scaffold()),
          ),
        );

    Future<QuranAudioController> started(
      WidgetTester tester,
      QuranAudioPlan p,
    ) async {
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(p);
      await tester.pump();
      return c;
    }

    for (final theme in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
      testWidgets(
        'an ayah that fails shows the sheet once; retry (${theme.name})',
        (tester) async {
          phone(tester);
          await tester.pumpWidget(app(theme: theme));
          await tester.pumpAndSettle();
          final c = await started(tester, plan(2, 30, 2, 32));
          engine.index.add(1);
          await failBoth(engine, 1, 'Failed host lookup', tester.pump);
          await tester.pumpAndSettle();
          expect(find.text('আয়াত ৩১ শোনা যাচ্ছে না'), findsOneWidget);
          expect(
            find.text('ইন্টারনেট নেই, আর এই আয়াতটি ফোনে নামানো নেই।'),
            findsOneWidget,
          );
          expect(find.text('আয়াত ৩২ থেকে চালান'), findsOneWidget);
          expect(find.byType(QuranAudioRecoveryPanel), findsOneWidget);
          // More events on the same error: still one sheet.
          c.note('x');
          await tester.pumpAndSettle();
          expect(find.byType(QuranAudioRecoveryPanel), findsOneWidget);

          final loads = engine.loads.length;
          await tester.tap(find.byKey(const Key('recover-retry')));
          await tester.pumpAndSettle();
          expect(engine.loads.length, loads + 1);
          expect(find.byType(QuranAudioRecoveryPanel), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('stop here keeps the session on the failed ayah', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 30, 2, 31));
      engine.index.add(1);
      await failBoth(engine, 1, 'HTTP 404', tester.pump);
      await tester.pumpAndSettle();
      // The last ayah: no skip.
      expect(find.byKey(const Key('recover-skip')), findsNothing);
      await tester.tap(find.byKey(const Key('recover-stop')));
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioRecoveryPanel), findsNothing);
      expect(c.value.status, QuranAudioStatus.error);
      expect(c.value.plan, isNotNull);
      expect(c.value.heard, {0});
    });

    testWidgets('completion page: count, next range, once only', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 30, 2, 32));
      engine.index.add(1);
      engine.index.add(2);
      engine.complete();
      await tester.pumpAndSettle();
      expect(find.text('শোনা শেষ হয়েছে'), findsOneWidget);
      expect(find.text('৩টি আয়াত শুনেছেন'), findsOneWidget);
      expect(find.text('পরের ৩টি আয়াত শুনুন (৩৩–৩৫)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('done-next')));
      await tester.pumpAndSettle();
      expect(
        c.value.plan!.range,
        const QuranRange(QuranRef(2, 33), QuranRef(2, 35)),
      );
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      expect(find.byType(QuranAudioCompletionScreen), findsNothing);
    });

    testWidgets('closing it once does not bring it back', (tester) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 284, 2, 286));
      engine.index.add(1);
      engine.index.add(2);
      engine.complete();
      await tester.pumpAndSettle();
      // The surah's end: no next range.
      expect(find.byKey(const Key('done-next')), findsNothing);
      await tester.tap(find.byKey(const Key('done-close')));
      await tester.pumpAndSettle();
      c.note('later');
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioCompletionScreen), findsNothing);
    });

    testWidgets('a stop shows no completion', (tester) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 30, 2, 32));
      await c.stop();
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioCompletionScreen), findsNothing);
    });

    testWidgets('in the background it waits; it shows on return', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 30, 2, 31));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      engine.index.add(1);
      engine.complete();
      await tester.pumpAndSettle();
      expect(c.value.status, QuranAudioStatus.ended);
      expect(find.byType(QuranAudioCompletionScreen), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(QuranAudioCompletionScreen), findsOneWidget);
    });

    testWidgets('partial: listen to the remaining ayahs only', (tester) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final c = await started(tester, plan(2, 30, 2, 32));
      engine.index.add(1);
      await failBoth(engine, 1, 'HTTP 404', tester.pump);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recover-skip')));
      await tester.pumpAndSettle();
      engine.complete();
      await tester.pumpAndSettle();
      expect(find.text('রেঞ্জের কিছু অংশ শোনা হয়েছে'), findsOneWidget);
      expect(
        find.text('৩টির মধ্যে ২টি আয়াত শুনেছেন · বাকি ১টি'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('done-remaining')));
      await tester.pumpAndSettle();
      expect(c.value.index, 1);
      expect(c.value.skipped, {0, 2});
      expect(engine.loads.last.items, hasLength(1));
    });
  });
}
