import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_tafsir_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_footnote_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_tafsir_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// A store whose downloads come in pieces until [finish] or forever.
class _SlowStore implements QuranDownloadStore {
  _SlowStore({this.downloaded = const {}});

  final Set<String> downloaded;
  final _gates = <String, Completer<void>>{};
  final progress = <String, void Function(double)>{};

  @override
  Future<bool> has(QuranDownloadItem item) async =>
      downloaded.contains(item.id);

  @override
  Future<void> download(
    QuranDownloadItem item, {
    void Function(double progress)? onProgress,
  }) async {
    progress[item.id] = onProgress!;
    onProgress(0.1);
    await (_gates[item.id] = Completer<void>()).future;
    onProgress(0.6);
    onProgress(1);
  }

  void release(String id) => _gates[id]?.complete();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Prefs implements QuranReaderStore {
  _Prefs(this.controller);

  final StreamController<QuranReaderPrefs> controller;

  @override
  Future<void> savePrefs(QuranReaderPrefs prefs) async => controller.add(prefs);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('splitQuranFootnotes', () {
    test('one note per mark, the heading stays with the first', () {
      final notes = splitQuranFootnotes(
        'এটা [১] কিতাব [২]',
        '<b>শিরোনাম</b>\n[১] প্রথম\nআরও প্রথম\n<b> [২] দ্বিতীয়: </b>\nশেষ',
      );
      expect(notes, [
        const QuranFootnote(
          number: 1,
          text: '<b>শিরোনাম</b>\n[১] প্রথম\nআরও প্রথম',
        ),
        const QuranFootnote(number: 2, text: '<b> [২] দ্বিতীয়: </b>\nশেষ'),
      ]);
    });

    test('one mark keeps the whole note, inner lists and all', () {
      const note = '[১] বড় সূরা।\n[২] বিধানে ভরা।';
      expect(splitQuranFootnotes('আলিফ লাম মিম [১]', note), [
        const QuranFootnote(number: 1, text: note),
      ]);
    });

    test('marks that do not line up keep the whole text as one note', () {
      // A mark twice; a note missing; an extra numbered line.
      for (final (text, note) in [
        ('ক [২] খ [২]', '[১] এক\n[২] দুই'),
        ('ক [১] খ [২]', '[১] এক, দুই একসাথে'),
        ('ক [১] খ [২]', '[১] এক\n[২] দুই\n[৩] তিন'),
      ]) {
        final notes = splitQuranFootnotes(text, note);
        expect(notes, hasLength(1), reason: text);
        expect(notes.single.text, note);
      }
    });

    test('Latin digits work the same', () {
      expect(
        splitQuranFootnotes(
          'a [1] b [2]',
          '[1] one\n[2] two',
        ).map((n) => n.number),
        [1, 2],
      );
      expect(quranMarkNumber('১২'), 12);
    });

    test('the bundled Zakaria notes split without losing a letter', () {
      final file = File('assets/quran/bengali_zakaria.json');
      final rows =
          (jsonDecode(file.readAsStringSync()) as Map)['ayahs'] as List;
      var split = 0;
      for (final r in rows) {
        final text = r[2] as String;
        final note = (r[3] ?? '') as String;
        if (note.trim().isEmpty) continue;
        final notes = splitQuranFootnotes(text, note);
        final joined = notes.map((n) => n.text).join();
        expect(
          joined.replaceAll(RegExp(r'\s'), ''),
          note.trim().replaceAll(RegExp(r'\s'), ''),
          reason: '${r[0]}:${r[1]}',
        );
        if (notes.length > 1) split++;
      }
      // Nearly every ayah with several marks splits into its notes.
      expect(split, greaterThan(1000));
    });
  });

  test('a download can be cancelled and nothing is kept', () async {
    final store = _SlowStore();
    final container = ProviderContainer(
      overrides: [quranDownloadStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await container.read(quranDownloadsProvider.future);
    final downloads = container.read(quranDownloadsProvider.notifier);
    final item = quranDownloadIbnKathirBn;
    final running = downloads.download(item);
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(quranDownloadsProvider).value![item.id],
      isA<QuranDownloading>(),
    );
    downloads.cancel(item);
    final after = container.read(quranDownloadsProvider).value![item.id];
    expect(after, isA<QuranNotDownloaded>());
    expect((after! as QuranNotDownloaded).failure, isNull);
    store.release(item.id);
    await running;
    // The cancelled run does not come back as downloaded or failed.
    final last = container.read(quranDownloadsProvider).value![item.id];
    expect(last, isA<QuranNotDownloaded>());
    expect((last! as QuranNotDownloaded).failure, isNull);
  });

  Widget app(List overrides, Widget home, {AppThemePreset? preset}) =>
      ProviderScope(
        overrides: [
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          quranDataProvider.overrideWith((ref) async => fixtureQuran()),
          ...overrides.cast(),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(preset ?? AppThemePreset.iamLight),
          home: home,
        ),
      );

  testWidgets('picking another downloaded tafsir swaps it in the same sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final prefs = StreamController<QuranReaderPrefs>.broadcast();
    addTearDown(prefs.close);
    QuranTranslation tafsir(QuranDownloadItem item, String word) =>
        QuranTranslation(
          info: item.info,
          texts: [for (var i = 0; i < 10; i++) '$word $i'],
          notice: '',
        );
    await tester.pumpWidget(
      app(
        [
          quranReaderPrefsProvider.overrideWith((ref) async* {
            yield const QuranReaderPrefs();
            yield* prefs.stream;
          }),
          quranReaderStoreProvider.overrideWithValue(_Prefs(prefs)),
          quranDownloadStoreProvider.overrideWithValue(
            _SlowStore(
              downloaded: {
                quranDownloadIbnKathirBn.id,
                quranDownloadMukhtasarBn.id,
              },
            ),
          ),
          quranDownloadedTextProvider(quranDownloadIbnKathirBn.id).overrideWith(
            (ref) async => tafsir(quranDownloadIbnKathirBn, 'কাসীর'),
          ),
          quranDownloadedTextProvider(quranDownloadMukhtasarBn.id).overrideWith(
            (ref) async => tafsir(quranDownloadMukhtasarBn, 'মুখতাসার'),
          ),
        ],
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showQuranTafsir(context: context, index: 7, title: ''),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('কাসীর 7'), findsOneWidget);
    // A short tafsir that fits: no "read the whole" button.
    expect(find.text(bn.quranTafsirReadFull), findsNothing);
    await tester.tap(find.byType(QuranTafsirPicker));
    await tester.pumpAndSettle();
    expect(find.textContaining(bn.quranTafsirSelected), findsOneWidget);
    expect(find.textContaining(bn.quranTafsirOffline), findsOneWidget);
    await tester.tap(find.text(quranDownloadMukhtasarBn.nameBn));
    await tester.pumpAndSettle();
    // Back at the preview, same ayah, the other book; one sheet only.
    expect(find.text('মুখতাসার 7'), findsOneWidget);
    expect(find.byType(QuranTafsirPanel), findsOneWidget);
    // ⋮ › delete asks first.
    await tester.tap(find.byType(QuranTafsirPicker));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(bn.quranTafsirDeleteDownload));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text(bn.cancel));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    // ⋮ › details, in the same sheet.
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(bn.quranTafsirAboutSource));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranOpenSource), findsOneWidget);
    expect(find.text(bn.quranInfoSource), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('translation details hide what is not known ($preset)', (
      tester,
    ) async {
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      final data = fixtureQuran();
      final t = QuranTranslation(
        info: quranDownloadTaisirulQuranBn.info,
        texts: [for (var i = 0; i < data.ayahCount; i++) 'লেখা'],
        notice: '',
      );
      await tester.pumpWidget(
        app(
          [],
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showQuranTranslationInfo(
                  context: context,
                  translation: t,
                  index: 3,
                ),
                child: const Text('open'),
              ),
            ),
          ),
          preset: preset,
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranTranslationInfo), findsOneWidget);
      expect(find.text(quranDownloadTaisirulQuranBn.nameBn), findsOneWidget);
      // No version in the file or the record: no version row.
      expect(find.text(bn.quranInfoVersion), findsNothing);
      expect(find.text('QUL (Tarteel)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tafsir sheet and page fit a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568) * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final long = List.filled(40, 'দীর্ঘ ব্যাখ্যা।').join(' ');
    final prefs = StreamController<QuranReaderPrefs>.broadcast();
    addTearDown(prefs.close);
    await tester.pumpWidget(
      app(
        [
          quranReaderPrefsProvider.overrideWith((ref) async* {
            yield const QuranReaderPrefs();
            yield* prefs.stream;
          }),
          quranReaderStoreProvider.overrideWithValue(_Prefs(prefs)),
          quranDownloadStoreProvider.overrideWithValue(
            _SlowStore(downloaded: {quranDownloadIbnKathirBn.id}),
          ),
          quranDownloadedTextProvider(quranDownloadIbnKathirBn.id).overrideWith(
            (ref) async => QuranTranslation(
              info: quranDownloadIbnKathirBn.info,
              texts: [for (var i = 0; i < 10; i++) '<p>$long</p><p>$long</p>'],
              notice: '',
            ),
          ),
        ],
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showQuranTafsir(context: context, index: 7, title: ''),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(bn.quranTafsirReadFull));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirScreen), findsOneWidget);
    await tester.tap(find.text(bn.quranAyahAndTranslationShow));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('quran-tafsir-title')));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirSelectView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('full tafsir: text starts below the bars and clear of the '
      'phone bars, in regular weight', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
    tester.view.viewPadding = const FakeViewPadding(
      top: 24 * 3,
      bottom: 48 * 3,
    );
    addTearDown(tester.view.reset);
    final prefs = StreamController<QuranReaderPrefs>.broadcast();
    addTearDown(prefs.close);
    await tester.pumpWidget(
      app([
        quranReaderPrefsProvider.overrideWith((ref) async* {
          yield const QuranReaderPrefs();
          yield* prefs.stream;
        }),
        quranReaderStoreProvider.overrideWithValue(_Prefs(prefs)),
        quranDownloadStoreProvider.overrideWithValue(
          _SlowStore(downloaded: {quranDownloadIbnKathirBn.id}),
        ),
        quranDownloadedTextProvider(quranDownloadIbnKathirBn.id).overrideWith(
          (ref) async => QuranTranslation(
            info: quranDownloadIbnKathirBn.info,
            texts: [for (var i = 0; i < 10; i++) '<p>লেখা $i</p>'],
            notice: '',
          ),
        ),
      ], const QuranTafsirScreen(index: 7)),
    );
    await tester.pumpAndSettle();
    final header = tester.getRect(
      find.ancestor(
        of: find.byKey(const ValueKey('quran-tafsir-title')),
        matching: find.byType(QuranSizeReporter),
      ),
    );
    final card = tester.getRect(find.byIcon(Icons.menu_book_outlined).first);
    expect(card.top, greaterThan(header.bottom));
    expect(find.byType(QuranSystemBarStrip), findsNWidgets(2));
    final strips = tester.getSize(find.byType(QuranSystemBarStrip).first);
    expect(strips.height, 24);
    // Long text in regular weight (the app's body text is bold).
    final paragraph = tester.widget<Text>(
      find
          .descendant(
            of: find.byType(QuranTafsirParagraph),
            matching: find.byType(Text),
          )
          .first,
    );
    expect(paragraph.style?.fontWeight, FontWeight.w400);
    expect(paragraph.style?.height, 1.75);
    expect(tester.takeException(), isNull);
  });
}
