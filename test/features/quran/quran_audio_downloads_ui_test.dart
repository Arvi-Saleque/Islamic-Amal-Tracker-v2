import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_downloads.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_saved.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_files.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_downloads_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_audio_download_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Audio UI batch 4 (docs/notes/quran-audio-ui.md): download setup,
/// Downloads page, saved recitations, storage and shared-file deletion.
/// Real files in a temp folder; no network.

const _q = QuranAudioQuality.kbps64;

QuranAudioFileKey k(
  int s,
  int a, {
  QuranAudioQuality q = _q,
  String reciter = 'alafasy',
}) => QuranAudioFileKey(
  reciterId: reciter,
  edition: quranReciterAlafasy.edition,
  quality: q,
  surah: s,
  ayah: a,
);

QuranAudioSavedRange rec(
  int s,
  int a1,
  int a2, {
  QuranAudioQuality q = _q,
  QuranAudioDownloadKind kind = QuranAudioDownloadKind.range,
}) => QuranAudioSavedRange(
  reciterId: 'alafasy',
  quality: q,
  start: QuranRef(s, a1),
  end: QuranRef(s, a2),
  kind: kind,
  savedAt: DateTime(2026, 12, 22),
);

class _Net implements QuranAudioNetwork {
  @override
  Future<QuranNetKind> current() async => QuranNetKind.wifi;

  @override
  Stream<QuranNetKind> get changes => const Stream.empty();
}

/// Serves nothing until [gate] opens (so jobs stay in the list).
class FakeGateFetcher implements QuranAudioFetcher {
  Completer<void> gate = Completer();

  @override
  Future<int?> fetch(
    Uri url,
    File part, {
    required bool resume,
    required QuranFetchCancel cancel,
    void Function(int received, int? total)? onProgress,
  }) async {
    await gate.future;
    throw const QuranFetchException('HTTP 404', retry: false);
  }

  @override
  Future<String?> text(Uri url) async => null;
}

/// A storage whose deletes fail (a file held open, a read-only folder).
class _StuckStorage extends QuranAudioStorage {
  _StuckStorage({required super.downloadsRoot, required super.cacheRoot});

  @override
  Future<int> deleteDownloads(Iterable<QuranAudioFileKey> keys) async =>
      throw const FileSystemException('busy');
}

late Directory tmp;
late QuranAudioStorage storage;
late SharedPreferences prefs;
late FakeGateFetcher fetcher;

Future<void> put(Iterable<QuranAudioFileKey> keys, {bool cache = false}) async {
  for (final key in keys) {
    final f = cache ? storage.cache(key) : storage.download(key);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(List.filled(1000, 1));
  }
}

Iterable<QuranAudioFileKey> ayahs(
  int s,
  int a1,
  int a2, {
  QuranAudioQuality q = _q,
}) => [for (var a = a1; a <= a2; a++) k(s, a, q: q)];

Future<QuranAudioDownloadManager> manager([QuranAudioStorage? s]) async {
  final m = QuranAudioDownloadManager(
    storage: s ?? storage,
    data: quran,
    fetcher: fetcher,
    network: _Net(),
    prefs: prefs,
    retryDelay: Duration.zero,
    checksums: QuranAudioChecksums(
      dir: Directory('${tmp.path}/sums'),
      fetchText: fetcher.text,
    ),
  );
  await m.open();
  return m;
}

Widget app(
  Widget home, {
  required List<Override> overrides,
  AppThemePreset preset = AppThemePreset.iamDark,
  Locale locale = const Locale('bn'),
}) => ProviderScope(
  overrides: [
    quranDataProvider.overrideWith((ref) async => quran),
    quranReaderPrefsProvider.overrideWith(
      (ref) => Stream.value(const QuranReaderPrefs()),
    ),
    arabicFontSettingsProvider.overrideWith(
      (ref) => Stream.value(ArabicFontSettings.defaults),
    ),
    ...overrides,
  ],
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(preset),
    home: home,
  ),
);

void main() {
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('quran_audio_b4_');
    storage = QuranAudioStorage(
      downloadsRoot: Directory('${tmp.path}/downloads'),
      cacheRoot: Directory('${tmp.path}/cache'),
    );
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fetcher = FakeGateFetcher();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  group('saved ranges', () {
    test('the same range asked for twice is one record', () async {
      final store = QuranAudioSavedStore();
      await store.add(rec(2, 30, 40));
      await store.add(rec(2, 30, 40));
      await store.add(rec(2, 30, 40, q: QuranAudioQuality.kbps128));
      expect(await store.load(), hasLength(2));
      await store.remove(rec(2, 30, 40));
      expect((await store.load()).single.quality, QuranAudioQuality.kbps128);
    });

    test('a broken saved list is read as empty, not a crash', () async {
      SharedPreferences.setMockInitialValues({
        QuranAudioSavedStore.key: '{not json',
      });
      expect(await QuranAudioSavedStore().load(), isEmpty);
    });

    test('A 30–40 and B 35–50: deleting A keeps 35–40 for B', () async {
      await put(ayahs(2, 30, 50));
      final store = QuranAudioSavedStore();
      await store.add(rec(2, 30, 40));
      await store.add(rec(2, 35, 50));
      final files = await storage.downloadFiles();
      final entries = quranAudioSavedEntries(
        data: quran,
        records: await store.load(),
        files: files,
      );
      expect(entries, hasLength(2));
      final a = entries.firstWhere((e) => e.range.end.ayah == 40);
      final plan = quranAudioDeletePlan(a, entries, files);
      expect(plan.remove, ayahs(2, 30, 34).toSet());
      expect(plan.keep, ayahs(2, 35, 40).toSet());
      expect(plan.bytes, 5000);

      final m = await manager();
      await quranAudioDelete(
        plan,
        storage: storage,
        downloads: m,
        store: store,
      );
      for (var a = 30; a <= 50; a++) {
        expect(await storage.hasDownload(k(2, a)), a >= 35, reason: '2:$a');
      }
      final left = await store.load();
      expect(left.single.start, const QuranRef(2, 35));
      m.dispose();
    });

    test('reciters and qualities never mix', () async {
      await put(ayahs(2, 30, 32));
      await put(ayahs(2, 30, 32, q: QuranAudioQuality.kbps128));
      final files = await storage.downloadFiles();
      final entries = quranAudioSavedEntries(
        data: quran,
        records: const [],
        files: files,
      );
      expect(entries, hasLength(2));
      expect(entries.map((e) => e.quality).toSet(), {
        QuranAudioQuality.kbps64,
        QuranAudioQuality.kbps128,
      });
      final low = entries.firstWhere((e) => e.quality == _q);
      final plan = quranAudioDeletePlan(low, entries, files);
      expect(plan.remove, ayahs(2, 30, 32).toSet());
      expect(plan.keep, isEmpty);
    });

    test(
      'files without a record show as runs; the bismillah is shared',
      () async {
        await put([k(1, 1), ...ayahs(2, 1, 3), ...ayahs(2, 7, 8)]);
        final files = await storage.downloadFiles();
        final entries = quranAudioSavedEntries(
          data: quran,
          records: const [],
          files: files,
        );
        expect(
          [for (final e in entries) '${e.range.start}-${e.range.end}'],
          [
            '${const QuranRef(1, 1)}-${const QuranRef(1, 1)}',
            '${const QuranRef(2, 1)}-${const QuranRef(2, 3)}',
            '${const QuranRef(2, 7)}-${const QuranRef(2, 8)}',
          ],
        );
        // 2:1–3 needs the 1:1 bismillah file: deleting Al-Fatiha's 1:1
        // entry keeps it.
        final fatiha = entries.first;
        final plan = quranAudioDeletePlan(fatiha, entries, files);
        expect(plan.remove, isEmpty);
        expect(plan.keep, {k(1, 1)});
      },
    );

    test('a record with no file left is not listed', () async {
      await put(ayahs(3, 1, 2));
      final entries = quranAudioSavedEntries(
        data: quran,
        records: [rec(2, 30, 40)],
        files: await storage.downloadFiles(),
      );
      expect(entries.single.range.start.surah, 3);
    });

    test('a download under way keeps the files it needs', () async {
      await put(ayahs(2, 30, 40));
      final files = await storage.downloadFiles();
      final entries = quranAudioSavedEntries(
        data: quran,
        records: [rec(2, 30, 40)],
        files: files,
      );
      final plan = quranAudioDeletePlan(
        entries.single,
        entries,
        files,
        alsoNeeded: ayahs(2, 38, 45),
      );
      expect(plan.remove, ayahs(2, 30, 37).toSet());
      expect(plan.keep, ayahs(2, 38, 40).toSet());
    });

    test('a failed delete keeps the record and lets the queue go on', () async {
      final stuck = _StuckStorage(
        downloadsRoot: storage.downloadsRoot,
        cacheRoot: storage.cacheRoot,
      );
      await put(ayahs(2, 30, 32));
      final store = QuranAudioSavedStore();
      await store.add(rec(2, 30, 32));
      final files = await stuck.downloadFiles();
      final entries = quranAudioSavedEntries(
        data: quran,
        records: await store.load(),
        files: files,
      );
      final m = await manager(stuck);
      await expectLater(
        quranAudioDelete(
          quranAudioDeletePlan(entries.single, entries, files),
          storage: stuck,
          downloads: m,
          store: store,
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await store.load(), hasLength(1));
      // The queue still takes new downloads afterwards.
      final added = await m.add(
        kind: QuranAudioDownloadKind.range,
        reciterId: 'alafasy',
        quality: _q,
        start: const QuranRef(3, 2),
        end: const QuranRef(3, 3),
      );
      expect(added.job, isNotNull);
    });

    test('deleteDownloads removes exactly those files and leftovers', () async {
      await put(ayahs(2, 30, 32));
      final part = File('${storage.download(k(2, 31)).path}.part');
      await part.writeAsBytes([1]);
      expect(await storage.deleteDownloads([k(2, 31), k(2, 99)]), 1);
      expect(await storage.hasDownload(k(2, 30)), isTrue);
      expect(await storage.hasDownload(k(2, 31)), isFalse);
      expect(await part.exists(), isFalse);
    });

    test('clearing the cache never deletes downloads', () async {
      await put(ayahs(2, 30, 31));
      await put(ayahs(2, 32, 33), cache: true);
      await storage.clearCache();
      expect(await storage.hasDownload(k(2, 30)), isTrue);
      expect(await storage.cacheBytes(), 0);
    });

    test('the whole Quran without records lists fast', () {
      final files = <QuranAudioFileKey, int>{
        for (var s = 1; s <= QuranData.surahCount; s++)
          for (var a = 1; a <= quran.surah(s).ayahCount; a++) k(s, a): 1000,
      };
      final watch = Stopwatch()..start();
      final entries = quranAudioSavedEntries(
        data: quran,
        records: [rec(1, 1, 7, kind: QuranAudioDownloadKind.surah)],
        files: files,
      );
      watch.stop();
      expect(entries, hasLength(QuranData.surahCount));
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });
  });

  group('download setup (Scene 13)', () {
    Future<QuranAudioLibrary> lib(WidgetTester tester) async {
      late QuranAudioDownloadManager m;
      await tester.runAsync(() async => m = await manager());
      addTearDown(m.dispose);
      return QuranAudioLibrary(storage: storage, downloads: m);
    }

    Future<void> waitFor(WidgetTester tester, Finder f) async {
      for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
    }

    Widget sheet(QuranAudioLibrary l, FakeEngine engine, {QuranRange? range}) =>
        app(
          Scaffold(
            body: SingleChildScrollView(
              child: QuranAudioDownloadSetup(
                reciterId: 'alafasy',
                quality: _q,
                range:
                    range ?? const QuranRange(QuranRef(2, 30), QuranRef(2, 40)),
                current: const QuranRef(2, 33),
                onPlayOffline: (_, _) {},
              ),
            ),
          ),
          overrides: [
            quranAudioLibraryProvider.overrideWith((ref) async => l),
            quranAudioHostProvider.overrideWithValue(FakeHost(engine)),
          ],
        );

    testWidgets('counts what is new and adds the range without playing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => put(ayahs(2, 30, 33)));
      final l = await lib(tester);
      final engine = FakeEngine();
      await tester.pumpWidget(sheet(l, engine));
      await waitFor(tester, find.textContaining('নতুন'));
      expect(find.byKey(const Key('dl-kind-ayah')), findsOneWidget);
      expect(find.byKey(const Key('dl-kind-range')), findsOneWidget);
      expect(find.byKey(const Key('dl-kind-surah')), findsOneWidget);
      expect(find.byKey(const Key('dl-kind-quran')), findsOneWidget);
      expect(find.text('আগেই আছে ৪টি · নতুন ৭টি'), findsOneWidget);
      expect(find.textContaining('আনুমানিক'), findsOneWidget);

      await tester.tap(find.byKey(const Key('dl-start')));
      await waitFor(
        tester,
        find.text('ডাউনলোড শুরু হয়েছে। ডাউনলোড পাতায় দেখুন।'),
      );
      expect(l.downloads.jobs.single.start, const QuranRef(2, 30));
      final saved = await tester.runAsync(() => QuranAudioSavedStore().load());
      expect(saved!.single.end, const QuranRef(2, 40));
      expect(engine.loads, isEmpty);
    });

    testWidgets('the whole Quran asks first, with its size', (tester) async {
      tester.view.physicalSize = const Size(390, 900) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final l = await lib(tester);
      await tester.pumpWidget(sheet(l, FakeEngine()));
      await waitFor(tester, find.textContaining('নতুন'));
      await tester.tap(find.byKey(const Key('dl-kind-quran')));
      await tester.pump();
      await waitFor(tester, find.byKey(const Key('dl-large')));
      expect(find.byKey(const Key('dl-large')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dl-start')));
      await tester.pumpAndSettle();
      expect(find.text('পুরো কুরআন ডাউনলোড করবেন?'), findsOneWidget);
      await tester.tap(find.text('বাতিল'));
      await tester.pumpAndSettle();
      expect(l.downloads.jobs, isEmpty);
    });

    testWidgets('all of it already here offers to listen offline', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 900) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => put(ayahs(2, 30, 40)));
      final l = await lib(tester);
      await tester.pumpWidget(sheet(l, FakeEngine()));
      await waitFor(tester, find.byKey(const Key('dl-play-offline')));
      expect(find.text('সবটাই আগে থেকে ফোনে আছে'), findsOneWidget);
      expect(find.byKey(const Key('dl-start')), findsNothing);
    });
  });

  group('Downloads page (Scenes 14–18)', () {
    Future<void> waitFor(
      WidgetTester tester,
      Finder f, {
      bool gone = false,
    }) async {
      for (var i = 0; i < 400 && (f.evaluate().isEmpty != gone); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
    }

    Future<(QuranAudioLibrary, FakeHost)> setUpPage(WidgetTester tester) async {
      late QuranAudioDownloadManager m;
      await tester.runAsync(() async => m = await manager());
      addTearDown(m.dispose);
      return (
        QuranAudioLibrary(storage: storage, downloads: m),
        FakeHost(FakeEngine()),
      );
    }

    List<Override> over(QuranAudioLibrary l, FakeHost host) => [
      quranAudioLibraryProvider.overrideWith((ref) async => l),
      quranAudioHostProvider.overrideWithValue(host),
    ];

    testWidgets('a download in progress: pause, resume, cancel', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final (l, host) = await setUpPage(tester);
      await tester.runAsync(
        () => l.downloads.add(
          kind: QuranAudioDownloadKind.range,
          reciterId: 'alafasy',
          quality: _q,
          start: const QuranRef(2, 30),
          end: const QuranRef(2, 40),
        ),
      );
      await tester.pumpWidget(
        app(const QuranAudioDownloadsScreen(), overrides: over(l, host)),
      );
      await waitFor(tester, find.byKey(const Key('dl-job-pause')));
      expect(find.text('আল-বাকারা · আয়াত ৩০–৪০'), findsOneWidget);
      expect(find.text('১১টির মধ্যে ০টি প্রস্তুত'), findsOneWidget);
      expect(find.byKey(const Key('dl-app-closed')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dl-job-pause')));
      await waitFor(tester, find.byKey(const Key('dl-job-resume')));
      expect(find.text('থামানো'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dl-job-resume')));
      await waitFor(tester, find.byKey(const Key('dl-job-pause')));

      await tester.tap(find.byKey(const Key('dl-job-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dl-cancel-yes')));
      await waitFor(tester, find.text('এখন কিছু ডাউনলোড হচ্ছে না।'));
      expect(l.downloads.jobs, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing saved: says so and leads back', (tester) async {
      final (l, host) = await setUpPage(tester);
      await tester.pumpWidget(
        app(
          const QuranAudioDownloadsScreen(saved: true),
          overrides: over(l, host),
        ),
      );
      await waitFor(tester, find.byKey(const Key('dl-saved-empty-go')));
      expect(find.byKey(const Key('dl-saved-empty-go')), findsOneWidget);
    });

    for (final preset in [
      AppThemePreset.iamDark,
      AppThemePreset.values.first,
    ]) {
      testWidgets('saved list: search, start at 35 of 30–40 plays 35–40 '
          '(${preset.name})', (tester) async {
        tester.view.physicalSize = const Size(320, 640) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.runAsync(() async {
          await put(ayahs(2, 30, 40));
          await put(ayahs(18, 1, 10));
          await QuranAudioSavedStore().add(rec(2, 30, 40));
        });
        final (l, host) = await setUpPage(tester);
        await tester.pumpWidget(
          app(
            const QuranAudioDownloadsScreen(saved: true),
            overrides: over(l, host),
            preset: preset,
          ),
        );
        const baqarah = Key('dl-saved-alafasy-64-2:30-2:40');
        await waitFor(tester, find.byKey(baqarah));
        expect(
          find.byKey(const Key('dl-saved-alafasy-64-18:1-18:10')),
          findsOneWidget,
        );

        await tester.enterText(find.byKey(const Key('dl-saved-find')), '১৮');
        await tester.pump();
        expect(find.byKey(baqarah), findsNothing);
        await tester.enterText(find.byKey(const Key('dl-saved-find')), '');
        await tester.pump();

        await tester.tap(find.byKey(baqarah));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('dl-start-35')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dl-start-35')));
        await tester.pump();
        expect(find.text('আয়াত ৩৫ থেকে শুরু হবে'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('dl-saved-play')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dl-saved-play')));
        await waitFor(tester, find.byType(QuranAudioPlayerScreen));
        final p = host.current!.value.plan!;
        expect(p.range, const QuranRange(QuranRef(2, 35), QuranRef(2, 40)));
        // Local files first.
        expect(p.clips.first.candidates.first.url.scheme, 'file');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('large text on a small phone: list and sheet fit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 1.35;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(() async {
        await put(ayahs(2, 1, 286));
        await QuranAudioSavedStore().add(
          rec(2, 1, 286, kind: QuranAudioDownloadKind.surah),
        );
      });
      final (l, host) = await setUpPage(tester);
      await tester.pumpWidget(
        app(
          const QuranAudioDownloadsScreen(saved: true),
          overrides: over(l, host),
          locale: const Locale('en'),
        ),
      );
      const row = Key('dl-saved-alafasy-64-2:1-2:286');
      await waitFor(tester, find.byKey(row));
      await tester.tap(find.byKey(row));
      await tester.pumpAndSettle();
      // A long range picks its start with − / + and a number.
      expect(find.byKey(const Key('dl-start-field')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dl-start-field')), '255');
      await tester.pump();
      expect(find.text('Starts from ayah 255'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('dl-start-field')), '999');
      await tester.pump();
      expect(find.text('Starts from ayah 286'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('delete from the sheet: shared files stay', (tester) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await put(ayahs(2, 30, 50));
        await QuranAudioSavedStore().add(rec(2, 30, 40));
        await QuranAudioSavedStore().add(rec(2, 35, 50));
      });
      final (l, host) = await setUpPage(tester);
      await tester.pumpWidget(
        app(
          const QuranAudioDownloadsScreen(saved: true),
          overrides: over(l, host),
        ),
      );
      const a = Key('dl-saved-alafasy-64-2:30-2:40');
      await waitFor(tester, find.byKey(a));
      await tester.tap(find.byKey(a));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('dl-saved-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dl-saved-delete')));
      await tester.pumpAndSettle();
      expect(
        find.text('অন্য রেঞ্জে থাকা ৬টি আয়াত রেখে ৫টি ফাইল মুছবে।'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('dl-delete-yes')));
      await tester.pump();
      await waitFor(tester, find.byKey(a), gone: true);
      expect(
        find.byKey(const Key('dl-saved-alafasy-64-2:35-2:50')),
        findsOneWidget,
      );
      final left = await tester.runAsync(() => storage.downloadFiles());
      expect(left!.keys.toSet(), ayahs(2, 35, 50).toSet());
    });

    testWidgets('deleting the range that is playing stops it first', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await put(ayahs(2, 30, 32));
        await QuranAudioSavedStore().add(rec(2, 30, 32));
      });
      final (l, host) = await setUpPage(tester);
      final c = await host.obtain(const QuranAudioLabels(bangla: true));
      await c.start(plan(2, 30, 2, 32));
      await tester.pumpWidget(
        app(
          const QuranAudioDownloadsScreen(saved: true),
          overrides: over(l, host),
        ),
      );
      const row = Key('dl-saved-alafasy-64-2:30-2:32');
      await waitFor(tester, find.byKey(row));
      await tester.tap(find.byKey(row));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('dl-saved-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dl-saved-delete')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dl-delete-playing')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dl-delete-yes')));
      await tester.pump();
      await waitFor(tester, find.byKey(row), gone: true);
      expect(c.value.status, QuranAudioStatus.idle);
      final left = await tester.runAsync(() => storage.downloadFiles());
      expect(left, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('storage page: clearing the cache keeps downloads', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await put(ayahs(2, 30, 31));
        await put(ayahs(2, 32, 34), cache: true);
      });
      final (l, host) = await setUpPage(tester);
      await tester.pumpWidget(
        app(const QuranAudioStoragePage(), overrides: over(l, host)),
      );
      await waitFor(tester, find.byKey(const Key('storage-chart')));
      expect(find.byKey(const Key('storage-total')), findsOneWidget);
      await tester.tap(find.byKey(const Key('storage-clear-cache')));
      await tester.pump();
      await waitFor(tester, find.text('ক্যাশ পরিষ্কার হয়েছে'));
      expect(await tester.runAsync(() => storage.cacheBytes()), 0);
      expect(
        await tester.runAsync(() => storage.hasDownload(k(2, 30))),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
