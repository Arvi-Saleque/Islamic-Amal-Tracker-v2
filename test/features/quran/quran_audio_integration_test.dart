import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_downloads.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_recovery.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_page_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_story_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_personal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Integration review before merging the stacked audio UI PRs (#307 to
/// #313): range-aware listening from an ayah, the remaining ayahs keeping
/// earlier progress, the paused mini player in every reader mode, and the
/// cause shown when an ayah can't be played.

class _NoSaveStore implements QuranReaderStore {
  @override
  Future<void> savePrefs(QuranReaderPrefs prefs) async {}

  @override
  Future<void> saveLastRead(
    QuranRef ref, {
    required int page,
    DateTime? now,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> idle() => Future<void>.delayed(Duration.zero);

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
          quranAudioDownloadedProvider.overrideWith(
            (ref) async => const QuranAudioDownloaded(),
          ),
          quranReaderStoreProvider.overrideWithValue(_NoSaveStore()),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          quranBookmarksProvider.overrideWith(
            (ref) => Stream.value(const <QuranBookmark>[]),
          ),
          quranNotesProvider.overrideWith(
            (ref) => Stream.value(const <QuranNote>[]),
          ),
          quranHighlightsProvider.overrideWith(
            (ref) => Stream.value(const <QuranHighlight>[]),
          ),
          quranShownTranslationsProvider.overrideWithValue(const []),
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
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  group('1. listening from an ayah (the real ayah menu)', () {
    Future<QuranAudioPlan> listenFrom35(
      WidgetTester tester,
      QuranReaderScreen reader,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(reader));
      await tester.pumpAndSettle();
      // A long press on ayah 35 opens its menu, as on the phone.
      final ayah35 = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.label ?? '').contains('৩৫') &&
            w.child is GestureDetector,
      );
      await tester.longPress(ayah35.first);
      await tester.pumpAndSettle();
      expect(find.text('এখান থেকে শুনুন'), findsOneWidget);
      await tester.tap(find.text('এখান থেকে শুনুন'));
      await tester.pumpAndSettle();
      final p = host.current!.value.plan!;
      expect(host.current!.value.clip!.ref, const QuranRef(2, 35));
      await close(tester);
      return p;
    }

    testWidgets('inside the reader range 30–40: plays 35–40', (tester) async {
      final p = await listenFrom35(
        tester,
        const QuranReaderScreen(
          start: QuranRef(2, 35),
          range: QuranRange(QuranRef(2, 30), QuranRef(2, 40)),
        ),
      );
      expect(p.range, const QuranRange(QuranRef(2, 35), QuranRef(2, 40)));
    });

    testWidgets('reading the whole surah: 35 to the surah end', (tester) async {
      final p = await listenFrom35(
        tester,
        const QuranReaderScreen(start: QuranRef(2, 35)),
      );
      expect(p.range, const QuranRange(QuranRef(2, 35), QuranRef(2, 286)));
    });
  });

  group('2. the remaining ayahs keep earlier progress', () {
    testWidgets('30–32, skip 31, finish, listen to 31: all three heard', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(const QuranAudioRecoveryWatcher(child: Scaffold())),
      );
      await tester.pumpAndSettle();
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(plan(2, 30, 2, 32));
      await tester.pump();
      engine.index.add(1); // 30 heard
      engine.errors.add((index: 1, message: 'first: x'));
      await tester.pump();
      engine.errors.add((index: 1, message: 'HTTP 404'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recover-skip'))); // skip 31
      await tester.pumpAndSettle();
      engine.complete(); // 32 heard, the range ends
      await tester.pumpAndSettle();
      expect(
        find.text('৩টির মধ্যে ২টি আয়াত শুনেছেন · বাকি ১টি'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('done-remaining')));
      await tester.pumpAndSettle();
      expect(c.value.index, 1);
      expect(c.value.heard, {0, 2});
      engine.complete(); // 31 heard
      await tester.pumpAndSettle();
      expect(quranAudioHeardOf(c.value).left, isEmpty);
      expect(find.text('শোনা শেষ হয়েছে'), findsOneWidget);
      expect(find.text('৩টি আয়াত শুনেছেন'), findsOneWidget);
      expect(find.byKey(const Key('done-remaining')), findsNothing);
    });
  });

  group('3. a paused recitation keeps the mini player', () {
    Future<void> pausedIn(WidgetTester tester, Widget page) async {
      phone(tester);
      await tester.pumpWidget(app(page));
      await tester.pumpAndSettle();
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(plan(2, 30, 2, 32), play: false);
      await tester.pumpAndSettle();
      expect(c.value.status, QuranAudioStatus.paused);
      expect(find.byKey(const Key('quran-mini-player')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    }

    testWidgets('list mode', (tester) async {
      await pausedIn(tester, const QuranReaderScreen(start: QuranRef(2, 1)));
    });

    testWidgets('page mode', (tester) async {
      await pausedIn(tester, const QuranPageScreen(page: 5));
    });

    testWidgets('story mode', (tester) async {
      await pausedIn(
        tester,
        const QuranStoryScreen(
          range: QuranRange(QuranRef(2, 1), QuranRef(2, 5)),
        ),
      );
    });
  });

  group('4. the cause from reliable facts first', () {
    QuranAudioState failedAt(String message, {List<int>? sourceOf}) {
      final p = plan(2, 30, 2, 32);
      return QuranAudioState(
        plan: p,
        status: QuranAudioStatus.error,
        errorIndex: 1,
        errorMessage: message,
        sourceOf: sourceOf ?? [0, 1, 0],
      );
    }

    test('no network on the phone: offline, whatever the message', () {
      expect(
        quranAudioFailureOf(
          failedAt('0: Source error'),
          network: QuranNetKind.none,
        ),
        QuranAudioFailure.offline,
      );
    });

    test('online and a plain source error: no guess', () {
      expect(
        quranAudioFailureOf(
          failedAt('0: Source error'),
          network: QuranNetKind.wifi,
        ),
        QuranAudioFailure.other,
      );
    });

    test('a renderer error (type 1) on a stream: unsupported', () {
      expect(
        quranAudioFailureOf(failedAt('1: MediaCodecAudioRenderer error')),
        QuranAudioFailure.unsupported,
      );
    });

    test('a downloaded file that is gone: the local file', () {
      final s = QuranAudioState(
        plan: plan(2, 30, 2, 30).withClips([
          QuranAudioClip(
            ref: const QuranRef(2, 30),
            candidates: [
              QuranAudioCandidate(
                'download',
                Uri.file('${Directory.systemTemp.path}/gone/002030.mp3'),
              ),
            ],
          ),
        ]),
        status: QuranAudioStatus.error,
        errorIndex: 0,
        errorMessage: '0: Source error',
        sourceOf: const [0],
      );
      expect(quranAudioMissingFiles(s), isTrue);
      expect(
        quranAudioFailureOf(s, missingFiles: quranAudioMissingFiles(s)),
        QuranAudioFailure.localFile,
      );
    });

    test('every source tried is listed in order', () {
      final s = failedAt('x', sourceOf: [0, 1, 0]);
      expect(quranAudioTriedSources(s), hasLength(2));
    });
  });

  test('the remaining-ayahs start keeps only valid heard clips', () async {
    final c = QuranAudioController(engine);
    await c.start(plan(2, 30, 2, 32), skip: {0, 2}, heard: {0, 2, 9});
    expect(c.value.heard, {0, 2});
    await idle();
    c.dispose();
  });
}
