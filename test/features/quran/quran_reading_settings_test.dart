import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_fonts.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_word_meanings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_word_meanings.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_sheets.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// The saved settings: a stream, and every save kept.
class _Store implements QuranReaderStore {
  _Store(QuranReaderPrefs start) : _current = start;

  QuranReaderPrefs _current;
  final saves = <QuranReaderPrefs>[];
  final _controller = StreamController<QuranReaderPrefs>.broadcast();

  @override
  Stream<QuranReaderPrefs> watchPrefs() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<void> savePrefs(QuranReaderPrefs prefs) async {
    saves.add(prefs);
    _current = prefs;
    _controller.add(prefs);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Nothing downloaded; a download waits until the test ends.
class _Downloads implements QuranDownloadStore {
  _Downloads({this.downloaded = const {}});

  final Set<String> downloaded;

  @override
  Future<bool> has(QuranDownloadItem item) async =>
      downloaded.contains(item.id);

  @override
  Future<void> download(
    QuranDownloadItem item, {
    void Function(double progress)? onProgress,
  }) async {
    onProgress!(0.4);
    await Completer<void>().future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late ProviderContainer _container;

Widget _app(_Store store, {Set<String> downloaded = const {}}) {
  final data = fixtureQuran();
  return ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => data),
      quranReaderStoreProvider.overrideWithValue(store),
      quranDownloadStoreProvider.overrideWithValue(
        _Downloads(downloaded: downloaded),
      ),
      quranOnlineProvider.overrideWith((ref) => Stream.value(true)),
      quranShownTranslationsProvider.overrideWith((ref) {
        final prefs =
            ref.watch(quranReaderPrefsProvider).value ??
            const QuranReaderPrefs();
        return [
          for (final id in prefs.shownTranslationIds)
            if (QuranTranslationInfo.byId(id) case final info?)
              QuranTranslation(
                info: info,
                texts: [
                  for (var i = 0; i < data.ayahCount; i++) '${info.id} $i',
                ],
                notice: '',
              ),
        ];
      }),
      quranWordMeaningsProvider.overrideWith(
        (ref) async => QuranWordMeanings([
          for (var i = 0; i < data.ayahCount; i++) List.filled(20, 'অর্থ'),
        ]),
      ),
      arabicFontSettingsProvider.overrideWith(
        (ref) => Stream.value(ArabicFontSettings.defaults),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: Consumer(
        builder: (context, ref, _) {
          _container = ProviderScope.containerOf(context);
          // Keep the reader's settings alive, as the reader does.
          ref.watch(quranReaderPrefsProvider);
          return Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showQuranReaderSettings(context),
                child: const Text('open'),
              ),
            ),
          );
        },
      ),
    ),
  );
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<AppLocalizations> _open(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return AppLocalizations.delegate.load(const Locale('bn'));
}

/// Scrolls [text] into view, then taps it.
Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
}

QuranReaderPrefs _shown() =>
    _container.read(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();

void main() {
  group('settings', () {
    test('reading style maps to the stored switches and back', () {
      const start = QuranReaderPrefs();
      expect(start.readingStyle, QuranReadingStyle.translation);

      final arabic = start.withReadingStyle(QuranReadingStyle.arabic);
      expect(arabic.readingStyle, QuranReadingStyle.arabic);
      expect(arabic.shownTranslationIds, isEmpty);
      // The picks are kept for later.
      expect(arabic.pickedTranslationIds, quranDefaultTranslationIds);

      final words = arabic.withReadingStyle(QuranReadingStyle.wordByWord);
      expect(words.readingStyle, QuranReadingStyle.wordByWord);
      expect(words.shownTranslationIds, quranDefaultTranslationIds);
      expect(
        words.copyWith(wordByWordTranslation: false).shownTranslationIds,
        isEmpty,
      );

      // "অর্থসহ" with nothing picked (an older "Arabic only") brings the
      // default translation back.
      const none = QuranReaderPrefs(translationIds: []);
      expect(none.readingStyle, QuranReadingStyle.arabic);
      expect(
        none
            .withReadingStyle(QuranReadingStyle.translation)
            .shownTranslationIds,
        quranDefaultTranslationIds,
      );
    });

    test('the new settings are stored and read back', () {
      final prefs = const QuranReaderPrefs().copyWith(
        lineSpacing: QuranSpacing.relaxed,
        wordMeaningsOnTap: true,
        wordMeaningSize: 17,
        wordSpacing: QuranSpacing.compact,
        wordByWordTranslation: false,
        showAyahNumbers: false,
        showJuzPage: false,
        ayahDividers: true,
        hideBarsOnScroll: false,
      );
      final back = QuranReaderPrefs.fromJson(jsonEncode(prefs.toJson()));
      expect(back.lineSpacing, QuranSpacing.relaxed);
      expect(back.wordMeaningsOnTap, isTrue);
      expect(back.wordMeaningSize, 17);
      expect(back.wordSpacing, QuranSpacing.compact);
      expect(back.wordByWordTranslation, isFalse);
      expect(back.showAyahNumbers, isFalse);
      expect(back.showJuzPage, isFalse);
      expect(back.ayahDividers, isTrue);
      expect(back.hideBarsOnScroll, isFalse);

      // Defaults: numbers and juz/page on, no dividers, bars hide.
      const fresh = QuranReaderPrefs();
      expect(fresh.toJson(), isEmpty);
      expect(fresh.showAyahNumbers, isTrue);
      expect(fresh.showJuzPage, isTrue);
      expect(fresh.ayahDividers, isFalse);
      expect(fresh.hideBarsOnScroll, isTrue);
    });

    test('older word by word with translations off stays without them', () {
      final old = QuranReaderPrefs.fromJson(
        jsonEncode({'word_by_word': true, 'translations_off': true}),
      );
      expect(old.wordByWordTranslation, isFalse);
      expect(old.shownTranslationIds, isEmpty);
      final again = QuranReaderPrefs.fromJson(jsonEncode(old.toJson()));
      expect(again.wordByWordTranslation, isFalse);
    });

    test('line spacing keeps the Arabic marks room and orders the steps', () {
      const app = ArabicFontSettings.defaults;
      double h(QuranSpacing s) =>
          const QuranReaderPrefs().copyWith(lineSpacing: s).lineHeightOr(app);
      expect(h(QuranSpacing.compact), greaterThanOrEqualTo(1.8));
      expect(h(QuranSpacing.compact), lessThan(h(QuranSpacing.medium)));
      expect(h(QuranSpacing.medium), lessThan(h(QuranSpacing.relaxed)));
      expect(
        h(QuranSpacing.medium),
        const QuranReaderPrefs().lineHeightOr(app),
      );
      expect(const QuranReaderPrefs().lineSpacingOr(app), QuranSpacing.medium);
      // An older version's own line height shows as the nearest step.
      expect(
        const QuranReaderPrefs(lineHeight: 2.9).lineSpacingOr(app),
        QuranSpacing.relaxed,
      );
    });

    test('reset keeps the picked translations and the tafsir', () {
      final prefs = const QuranReaderPrefs(
        translationIds: ['bengali_zakaria', 'bn.bengali'],
        translationsOrdered: true,
        tafsirId: 'bengali_mokhtasar',
      ).copyWith(fontSize: 40, ayahDividers: true, wordByWord: true);
      final reset = prefs.resetReading();
      expect(reset.fontSize, isNull);
      expect(reset.ayahDividers, isFalse);
      expect(reset.wordByWord, isFalse);
      expect(reset.translationIds, ['bengali_zakaria', 'bn.bengali']);
      expect(reset.tafsirId, 'bengali_mokhtasar');
    });
  });

  group('sheet', () {
    testWidgets('changes show at once; ✕ drops them, nothing is saved', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      await tester.tap(find.text(l10n.quranStyleArabic));
      await tester.pumpAndSettle();
      // The reader draws with the draft while the sheet is open.
      expect(_shown().readingStyle, QuranReadingStyle.arabic);
      // Arabic only: no translation size.
      expect(find.byType(Slider), findsOneWidget);

      await tester.tap(find.byTooltip(l10n.close));
      await tester.pumpAndSettle();
      expect(store.saves, isEmpty);
      expect(_container.read(quranReaderPrefsDraftProvider), isNull);
      expect(_shown().readingStyle, QuranReadingStyle.translation);
      expect(tester.takeException(), isNull);
    });

    testWidgets('সম্পন্ন saves the changes', (tester) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      await tester.tap(find.text(l10n.quranStyleWordByWord));
      await tester.pumpAndSettle();
      // Word by word adds the meanings' size.
      expect(find.byType(Slider), findsNWidgets(3));
      await tester.tap(find.text(l10n.quranSettingsDone));
      await tester.pumpAndSettle();

      expect(store.saves, hasLength(1));
      expect(store.saves.single.wordByWord, isTrue);
      expect(_shown().wordByWord, isTrue);
      expect(find.text(l10n.quranReaderSettings), findsNothing);
    });

    testWidgets('a second view: ← drops its changes, নির্বাচন করুন keeps', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);
      final kitab = quranFontLabel(l10n, QuranFont.kitab);

      await _tapText(tester, l10n.quranArabicFont);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(kitab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kitab));
      await tester.pumpAndSettle();
      expect(_shown().effectiveFont, QuranFont.kitab);

      await tester.tap(find.byTooltip(l10n.quranBack));
      await tester.pumpAndSettle();
      expect(_shown().effectiveFont, QuranFont.defaultFont);
      expect(find.text(l10n.quranStyleArabic), findsOneWidget);

      await _tapText(tester, l10n.quranArabicFont);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(kitab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(kitab));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.quranSettingsApply));
      await tester.pumpAndSettle();
      // Back on the first view, the font kept but not yet saved.
      expect(find.text(kitab), findsOneWidget);
      expect(store.saves, isEmpty);

      await tester.tap(find.text(l10n.quranSettingsDone));
      await tester.pumpAndSettle();
      expect(store.saves.single.effectiveFont, QuranFont.kitab);
    });

    testWidgets('translations: the last one stays, another can be added', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      await _tapText(tester, l10n.quranTranslationPick);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranSelectedTranslations('১')), findsOneWidget);

      // The only one picked can't be unticked.
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranKeepOneTranslation), findsOneWidget);
      expect(_shown().pickedTranslationIds, quranDefaultTranslationIds);

      // Muhiuddin Khan is in the app: one tap picks it, second in order.
      await tester.tap(find.text(quranTranslationBnKhan.nameBn));
      await tester.pumpAndSettle();
      expect(_shown().pickedTranslationIds, [
        ...quranDefaultTranslationIds,
        quranTranslationBnKhan.id,
      ]);
      expect(find.text(l10n.quranSelectedTranslations('২')), findsOneWidget);
      expect(find.text(l10n.quranDragToReorder), findsOneWidget);
      // QuranEnc's credit stays on Zakaria's row.
      expect(find.textContaining(l10n.quranSourceQuranEnc), findsOneWidget);

      // A translation to download shows its download button.
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip(l10n.quranDownload), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reset asks first, then goes back to the start', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(
        const QuranReaderPrefs().copyWith(fontSize: 44, ayahDividers: true),
      );
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      await _tapText(tester, l10n.quranResetDefaults);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranResetTitle), findsOneWidget);
      await tester.tap(find.text(l10n.quranResetDefaults).last);
      await tester.pumpAndSettle();
      expect(_shown().fontSize, isNull);
      expect(_shown().ayahDividers, isFalse);
      expect(store.saves, isEmpty);
    });

    testWidgets('more settings and word settings open and change', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      await _tapText(tester, l10n.quranMoreSettings);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranLineSpacing), findsOneWidget);
      await _tapText(tester, l10n.quranSpacingRelaxed);
      await _tapText(tester, l10n.quranAyahDividers);
      await tester.pumpAndSettle();
      expect(_shown().lineSpacing, QuranSpacing.relaxed);
      expect(_shown().ayahDividers, isTrue);
      await tester.tap(find.text(l10n.quranSettingsApply));
      await tester.pumpAndSettle();

      // Word settings while reading with a translation: word by word is
      // turned on by itself, so the preview shows the meanings; ← puts
      // the style back.
      await _tapText(tester, l10n.quranWordSettings);
      await tester.pumpAndSettle();
      expect(_shown().wordByWord, isTrue);
      await tester.tap(find.byTooltip(l10n.quranBack));
      await tester.pumpAndSettle();
      expect(_shown().wordByWord, isFalse);
      await _tapText(tester, l10n.quranWordSettings);
      await tester.pumpAndSettle();
      await _tapText(tester, l10n.quranWordOnTap);
      await tester.pumpAndSettle();
      expect(_shown().wordByWord, isTrue);
      expect(_shown().wordMeaningsOnTap, isTrue);
      await tester.tap(find.text(l10n.quranSettingsApply));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.quranSettingsDone));
      await tester.pumpAndSettle();

      final saved = store.saves.single;
      expect(saved.lineSpacing, QuranSpacing.relaxed);
      expect(saved.ayahDividers, isTrue);
      expect(saved.wordMeaningsOnTap, isTrue);
      expect(tester.takeException(), isNull);
    });
    testWidgets('the preview draws the draft and opens full screen', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(const QuranReaderPrefs());
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);

      // The preview: the reader's own ayah widget, with the translation.
      expect(find.text(l10n.quranPreview), findsOneWidget);
      expect(find.byType(QuranReaderAyahItem), findsWidgets);
      expect(find.textContaining('bengali_zakaria'), findsWidgets);

      // Arabic only: the translation goes from the preview at once.
      await tester.tap(find.text(l10n.quranStyleArabic));
      await tester.pumpAndSettle();
      expect(find.textContaining('bengali_zakaria'), findsNothing);

      // Into a second view, then full screen and back: the same view,
      // the change still there.
      await _tapText(tester, l10n.quranMoreSettings);
      await tester.pumpAndSettle();
      await _tapText(tester, l10n.quranAyahDividers);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l10n.quranPreviewExpand));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranBackToSettings), findsOneWidget);
      expect(find.text(l10n.quranAyahDividers), findsNothing);
      // Several ayahs, with the line between them.
      expect(find.byType(QuranReaderAyahItem), findsAtLeastNWidgets(3));
      expect(find.byType(Divider), findsWidgets);

      await tester.tap(find.text(l10n.quranBackToSettings));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranAyahDividers), findsOneWidget);
      expect(_shown().ayahDividers, isTrue);
      expect(_shown().readingStyle, QuranReadingStyle.arabic);

      // The phone's back closes the full preview first.
      await tester.tap(find.byTooltip(l10n.quranPreviewExpand));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranAyahDividers), findsOneWidget);
      // Nothing saved, no place read written (the store would throw).
      expect(store.saves, isEmpty);
      expect(tester.takeException(), isNull);
    });
    testWidgets('translations turn on by themselves while Arabic only', (
      tester,
    ) async {
      _phone(tester);
      final store = _Store(
        const QuranReaderPrefs().withReadingStyle(QuranReadingStyle.arabic),
      );
      await tester.pumpWidget(_app(store));
      final l10n = await _open(tester);
      expect(find.textContaining('bengali_zakaria'), findsNothing);

      await _tapText(tester, l10n.quranTranslationPick);
      await tester.pumpAndSettle();
      expect(_shown().readingStyle, QuranReadingStyle.translation);
      expect(find.textContaining('bengali_zakaria'), findsWidgets);

      // ← drops it with the view's other changes.
      await tester.tap(find.byTooltip(l10n.quranBack));
      await tester.pumpAndSettle();
      expect(_shown().readingStyle, QuranReadingStyle.arabic);
      expect(store.saves, isEmpty);
    });
  });
}
