import 'dart:convert';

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
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_daily_items.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_home_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_listen_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_hero_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_listen_entry_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Audio UI batch 1 (docs/notes/quran-audio-ui.md): Scenes 01-04.

QuranAudioSession _session() => QuranAudioSession(
  start: const QuranRef(36, 1),
  end: const QuranRef(36, 83),
  reciterId: 'alafasy',
  quality: QuranAudioQuality.kbps64,
  ref: const QuranRef(36, 9),
  isBismillah: false,
  position: const Duration(seconds: 4),
  finished: false,
  savedAt: DateTime.utc(2026, 12, 22, 5),
);

QuranAudioDownloaded _downloaded(Map<int, Iterable<int>> surahs) =>
    QuranAudioDownloaded.of(
      QuranAudioUsage([
        QuranAudioSetUsage(
            reciterId: 'alafasy',
            edition: 'murattal-everyayah',
            quality: QuranAudioQuality.kbps64,
          )
          ..surahs.addAll({
            for (final e in surahs.entries)
              e.key: QuranAudioSurahUsage()..ayahs.addAll(e.value),
          }),
      ]),
    );

/// The reader's look without its database (the full player reads it).
final readerOverrides = [
  quranReaderPrefsProvider.overrideWith(
    (ref) => Stream.value(const QuranReaderPrefs()),
  ),
  arabicFontSettingsProvider.overrideWith(
    (ref) => Stream.value(ArabicFontSettings.defaults),
  ),
];

void main() {
  late AppLocalizations bn;
  setUpAll(() async {
    bn = await AppLocalizations.delegate.load(const Locale('bn'));
  });

  group('choice store', () {
    test('keeps the confirmed reciter and quality', () async {
      SharedPreferences.setMockInitialValues({});
      final store = QuranAudioChoiceStore();
      expect(await store.load(), const QuranAudioChoice());
      await store.save(
        const QuranAudioChoice(
          reciterId: 'husary',
          quality: QuranAudioQuality.kbps128,
        ),
      );
      expect(
        await store.load(),
        const QuranAudioChoice(
          reciterId: 'husary',
          quality: QuranAudioQuality.kbps128,
        ),
      );
    });

    test('a reciter that is gone or broken data gives the default', () async {
      SharedPreferences.setMockInitialValues({
        QuranAudioChoiceStore.key: jsonEncode({
          'reciter': 'nobody',
          'kbps': 64,
        }),
      });
      expect(
        (await QuranAudioChoiceStore().load()).reciterId,
        quranReciterAlafasy.id,
      );
      SharedPreferences.setMockInitialValues({
        QuranAudioChoiceStore.key: '{broken',
      });
      expect(await QuranAudioChoiceStore().load(), const QuranAudioChoice());
    });

    test('only qualities a source really has are offered', () {
      expect(quranAudioQualitiesFor('alafasy'), QuranAudioQuality.values);
      expect(quranAudioQualitiesFor('husary'), QuranAudioQuality.values);
      expect(quranAudioQualitiesFor('nobody'), isEmpty);
      expect(
        quranAudioQualitiesFor(
          'alafasy',
          sources: const [IslamicNetworkSource()],
        ),
        QuranAudioQuality.values,
      );
    });
  });

  test('offline count is per reciter, quality and range', () {
    final d = _downloaded({
      2: [30, 31, 32, 33, 34, 35],
    });
    const alafasy = QuranAudioChoice();
    expect(d.countIn(alafasy, 2, 30, 40), 6);
    expect(d.countIn(alafasy, 2, 36, 40), 0);
    expect(
      d.countIn(
        const QuranAudioChoice(quality: QuranAudioQuality.kbps128),
        2,
        30,
        40,
      ),
      0,
    );
    expect(
      d.countIn(const QuranAudioChoice(reciterId: 'husary'), 2, 30, 40),
      0,
    );
  });

  group('reciter sample', () {
    test(
      'plays one short ayah, one at a time, and leaves the session',
      () async {
        final listenEngine = FakeEngine();
        final listening = QuranAudioController(listenEngine);
        await listening.start(plan(2, 30, 2, 40));
        await listenEngine.play();
        expect(listening.value.status, QuranAudioStatus.playing);

        final engines = <FakeEngine>[];
        final sample = QuranReciterSample(
          engine: () {
            final e = FakeEngine();
            engines.add(e);
            return e;
          },
          data: quran,
          listening: listening,
        );
        await sample.toggle('alafasy', QuranAudioQuality.kbps64);
        expect(sample.playingId, 'alafasy');
        expect(
          engines.single.lastUrls.single,
          endsWith('/Alafasy_64kbps/112001.mp3'),
        );
        // The listening session was paused, not replaced.
        expect(listening.value.status, QuranAudioStatus.paused);
        expect(
          listening.value.plan!.range,
          const QuranRange(QuranRef(2, 30), QuranRef(2, 40)),
        );

        await sample.toggle('husary', QuranAudioQuality.kbps64);
        expect(sample.playingId, 'husary');
        expect(engines, hasLength(1)); // the same short-lived player
        expect(
          engines.single.lastUrls.single,
          endsWith('/Husary_64kbps/112001.mp3'),
        );

        // The sample ends: the session goes on from where it was.
        engines.single.complete();
        await Future<void>.delayed(Duration.zero);
        expect(sample.playingId, isNull);
        expect(listening.value.status, QuranAudioStatus.playing);
        expect(listening.value.index, 0);
        sample.dispose();
      },
    );

    test('tapping the playing sample stops it', () async {
      final e = FakeEngine();
      final sample = QuranReciterSample(engine: () => e, data: quran);
      await sample.toggle('alafasy', QuranAudioQuality.kbps128);
      expect(e.lastUrls.single, endsWith('/Alafasy_128kbps/112001.mp3'));
      await sample.toggle('alafasy', QuranAudioQuality.kbps128);
      expect(sample.playingId, isNull);
      expect(e.calls.last, 'stop');
      sample.dispose();
    });

    test('a failing file tries the next source, then says it failed', () async {
      final e = FakeEngine();
      final sample = QuranReciterSample(engine: () => e, data: quran);
      e.failNextLoad = StateError('404');
      await sample.toggle('alafasy', QuranAudioQuality.kbps64);
      // EveryAyah failed, Islamic Network is next.
      expect(e.lastUrls.single, contains('cdn.islamic.network'));
      expect(sample.playingId, 'alafasy');

      e.errors.add((index: 0, message: 'gone'));
      await Future<void>.delayed(Duration.zero);
      expect(sample.playingId, isNull);
      expect(sample.failedId, 'alafasy');
      sample.dispose();
    });
  });

  testWidgets('Quran page: the listening card sits under the top card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => quran),
          quranLastReadProvider.overrideWith((ref) => Stream.value(null)),
          quranBookmarksProvider.overrideWith(
            (ref) => Stream.value(const <QuranBookmark>[]),
          ),
          quranDailyItemsProvider.overrideWith(
            (ref) => Stream.value(quranDefaultDailyItems),
          ),
          quranAudioHostProvider.overrideWithValue(FakeHost(FakeEngine())),
          noAudioFiles,
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: const QuranHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = find.byType(QuranListenEntryCard);
    expect(card, findsOneWidget);
    expect(find.text(bn.quranListenTitle), findsOneWidget);
    expect(find.text(bn.quranListenEntryHint), findsOneWidget);
    expect(
      tester.getTopLeft(card).dy,
      greaterThan(tester.getBottomLeft(find.byType(QuranHeroCard)).dy),
    );
    expect(find.text(bn.quranDailyRecitation), findsOneWidget);

    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(QuranListenScreen), findsOneWidget);
    // Nothing plays by itself.
    expect(find.byKey(const Key('audio-live-card')), findsNothing);
  });

  group('listening page', () {
    late FakeEngine engine;
    late FakeHost host;
    late FakeEngine sampleEngine;

    Widget app({
      QuranAudioDownloaded downloaded = const QuranAudioDownloaded(),
      Locale locale = const Locale('bn'),
      AppThemePreset theme = AppThemePreset.iamLight,
    }) => ProviderScope(
      overrides: [
        quranDataProvider.overrideWith((ref) async => quran),
        quranAudioHostProvider.overrideWithValue(host),
        noAudioFiles,
        quranAudioDownloadedProvider.overrideWith((ref) async => downloaded),
        quranAudioSampleEngineProvider.overrideWithValue(() => sampleEngine),
        ...readerOverrides,
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(theme),
        home: const QuranListenScreen(),
      ),
    );

    void phone(WidgetTester tester, [Size size = const Size(360, 740)]) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      engine = FakeEngine();
      host = FakeHost(engine);
      sampleEngine = FakeEngine();
    });

    Future<void> chooseSurah(WidgetTester tester, String query) async {
      await tester.tap(find.byKey(const Key('audio-pick-surah')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('audio-surah-search')),
        query,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('first use: no resume card, whole surah, Al-Fatihah', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-resume-card')), findsNothing);
      expect(find.text(bn.quranListenTitle), findsOneWidget);
      expect(find.byKey(const Key('audio-from')), findsNothing);
      expect(find.text(bn.quranListenRangeSummary('৭', '১')), findsOneWidget);
      expect(find.text(bn.quranListenDownloaded), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(engine.loads, isEmpty);
    });

    testWidgets('resume card shows the last session and plays from there', (
      tester,
    ) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({
        QuranAudioSessionStore.key: jsonEncode(_session().toJson()),
      });
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final card = find.byKey(const Key('audio-resume-card'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.textContaining('আয়াত ৯')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('আফাসি')),
        findsOneWidget,
      );
      expect(engine.loads, isEmpty);

      await tester.tap(find.byKey(const Key('audio-session-play')));
      await tester.pumpAndSettle();
      // Ya-Sin 1 has a bismillah first, so ayah 9 is clip 9.
      expect(engine.loads.single.at, 9);
      expect(engine.loads.single.pos, const Duration(seconds: 4));
      // The full player opens over the page (Scene 05); ⌄ comes back.
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-player-minimize')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-live-card')), findsOneWidget);
    });

    testWidgets('ayah range takes Bangla and English digits, checks it live', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await chooseSurah(tester, 'বাকারা');
      await tester.tap(find.byKey(const Key('audio-surah-2')));
      await tester.pumpAndSettle();
      expect(find.text('আল-বাকারা'), findsWidgets);

      await tester.tap(find.byKey(const Key('audio-some')));
      await tester.pumpAndSettle();
      final from = find.descendant(
        of: find.byKey(const Key('audio-from')),
        matching: find.byType(TextField),
      );
      final to = find.descendant(
        of: find.byKey(const Key('audio-to')),
        matching: find.byType(TextField),
      );
      await tester.enterText(from, '৩০');
      await tester.enterText(to, '40');
      await tester.pump();
      expect(find.textContaining('মোট ১১টি আয়াত'), findsOneWidget);

      await tester.enterText(to, '২০');
      await tester.pump();
      expect(find.text(bn.quranListenOrder), findsOneWidget);
      ButtonStyleButton start() => tester.widget<ButtonStyleButton>(
        find.byKey(const Key('audio-start')),
      );
      expect(start().onPressed, isNull);

      await tester.enterText(to, '300');
      await tester.pump();
      expect(find.text(bn.quranListenAyahLimits('২৮৬')), findsOneWidget);

      await tester.enterText(to, '');
      await tester.pump();
      expect(find.text(bn.quranListenNeedBoth), findsOneWidget);

      // One ayah: the same number twice.
      await tester.enterText(to, '30');
      await tester.pump();
      expect(find.textContaining('মোট ১টি আয়াত'), findsOneWidget);

      await tester.enterText(to, '৪০');
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('audio-start')));
      await tester.tap(find.byKey(const Key('audio-start')));
      await tester.pumpAndSettle();
      // The shared player got Al-Baqarah 30-40 (no bismillah inside).
      final urls = engine.lastUrls;
      expect(urls, hasLength(11));
      expect(urls.first, endsWith('/Alafasy_64kbps/002030.mp3'));
      expect(urls.last, endsWith('/Alafasy_64kbps/002040.mp3'));
      expect(host.obtained, 1);
      // The full player opens over the page (Scene 05); ⌄ comes back.
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('audio-player-minimize')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-live-card')), findsOneWidget);
    });

    testWidgets('surah sheet finds a surah in every way and shows downloads', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          downloaded: _downloaded({
            1: [1, 2, 3, 4, 5, 6, 7],
            2: List.generate(11, (i) => 30 + i),
          }),
        ),
      );
      await tester.pumpAndSettle();
      for (final q in ['বাকারা', 'Baqarah', 'البقرة', '২', '2']) {
        await chooseSurah(tester, q);
        expect(
          find.byKey(const Key('audio-surah-2')),
          findsOneWidget,
          reason: q,
        );
        Navigator.of(
          tester.element(find.byKey(const Key('audio-surah-search'))),
        ).pop();
        await tester.pumpAndSettle();
      }

      await chooseSurah(tester, '');
      expect(
        find.descendant(
          of: find.byKey(const Key('audio-surah-1')),
          matching: find.textContaining(
            bn.quranAudioSurahComplete,
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('audio-filter-downloaded')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-surah-3')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('audio-surah-2')),
          matching: find.textContaining(
            bn.quranAudioSurahPartial('১১', '২৮৬'),
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      // A tap picks and closes at once.
      await tester.tap(find.byKey(const Key('audio-surah-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-surah-search')), findsNothing);
      expect(find.textContaining('মোট ২৮৬টি আয়াত'), findsOneWidget);
    });

    testWidgets('reopening the surah sheet scrolls to the chosen surah', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await chooseSurah(tester, '36');
      await tester.tap(find.byKey(const Key('audio-surah-36')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-pick-surah')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-surah-36')), findsOneWidget);
      expect(find.byKey(const Key('audio-surah-1')), findsNothing);
    });

    testWidgets('reciter sheet: sample, quality, offline status, confirm', (
      tester,
    ) async {
      phone(tester, const Size(360, 800));
      await tester.pumpWidget(
        app(
          downloaded: _downloaded({
            1: [1, 2, 3],
          }),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-pick-reciter')));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranAudioReciterTitle), findsOneWidget);
      expect(find.byKey(const Key('audio-quality-64')), findsOneWidget);
      expect(find.byKey(const Key('audio-quality-128')), findsOneWidget);
      // Al-Fatihah 1-7, three of them downloaded for Alafasy 64.
      expect(find.text(bn.quranAudioOfflineSome('৩', '৭')), findsOneWidget);

      await tester.tap(find.byKey(const Key('audio-quality-128')));
      await tester.pump();
      expect(find.text(bn.quranAudioOfflineNone), findsOneWidget);

      await tester.tap(find.byKey(const Key('audio-sample-husary')));
      await tester.pumpAndSettle();
      expect(
        sampleEngine.lastUrls.single,
        endsWith('/Husary_128kbps/112001.mp3'),
      );
      // A sample doesn't pick the reciter or touch the listening player.
      expect(host.obtained, 0);
      final alafasy = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(const Key('audio-reciter-alafasy')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(alafasy.properties.selected, isTrue);

      await tester.tap(find.byKey(const Key('audio-reciter-husary')));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('audio-reciter-confirm')),
      );
      await tester.tap(find.byKey(const Key('audio-reciter-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audio-reciter-confirm')), findsNothing);
      expect(sampleEngine.calls, contains('stop'));
      expect(find.textContaining('হুসারি'), findsOneWidget);
      expect(find.text(bn.quranAudioKbps('১২৮')), findsOneWidget);
      expect(engine.loads, isEmpty); // nothing plays by itself
      expect(
        await QuranAudioChoiceStore().load(),
        const QuranAudioChoice(
          reciterId: 'husary',
          quality: QuranAudioQuality.kbps128,
        ),
      );
    });

    testWidgets('all ayahs offline shows the green line', (tester) async {
      phone(tester, const Size(360, 800));
      await tester.pumpWidget(
        app(
          downloaded: _downloaded({
            1: [1, 2, 3, 4, 5, 6, 7],
          }),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('audio-pick-reciter')));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranAudioOfflineAll('৭')), findsOneWidget);
    });

    testWidgets('fits a small phone in every theme, Bangla and English', (
      tester,
    ) async {
      phone(tester, const Size(320, 640));
      for (final theme in AppThemePreset.values) {
        for (final locale in const [Locale('bn'), Locale('en')]) {
          await tester.pumpWidget(app(theme: theme, locale: locale));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$theme $locale');
          await tester.tap(find.byKey(const Key('audio-some')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$theme $locale');
          await tester.tap(find.byKey(const Key('audio-pick-reciter')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$theme $locale');
          Navigator.of(
            tester.element(find.byKey(const Key('audio-reciter-confirm'))),
          ).pop();
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('audio-pick-surah')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$theme $locale');
          Navigator.of(
            tester.element(find.byKey(const Key('audio-surah-search'))),
          ).pop();
          await tester.pumpAndSettle();
        }
      }
    });
  });
}
