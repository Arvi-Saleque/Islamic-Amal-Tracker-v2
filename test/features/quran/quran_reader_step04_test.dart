import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_tafsir_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_ayah_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_footnote_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_reader_parts.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_tafsir_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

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

class _FakeDownloads implements QuranDownloadStore {
  _FakeDownloads(this.downloaded);

  final Set<String> downloaded;

  @override
  Future<bool> has(QuranDownloadItem item) async =>
      downloaded.contains(item.id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

QuranTranslation _translation(
  QuranData data,
  QuranTranslationInfo info,
  String prefix, {
  String? fileVersion,
}) => QuranTranslation(
  info: info,
  texts: [for (var i = 0; i < data.ayahCount; i++) '$prefix $i [১]'],
  notice: '',
  fileVersion: fileVersion,
  footnotes: [for (var i = 0; i < data.ayahCount; i++) 'নোট $i'],
);

Widget _app({
  required QuranData data,
  required Widget home,
  List<QuranTranslation> shown = const [],
  QuranTranslation? tafsir,
  AppThemePreset preset = AppThemePreset.iamLight,
}) => ProviderScope(
  overrides: [
    quranDataProvider.overrideWith((ref) async => data),
    quranReaderStoreProvider.overrideWithValue(_NoSaveStore()),
    quranReaderPrefsProvider.overrideWith(
      (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
    ),
    quranBookmarksProvider.overrideWith(
      (ref) => Stream.value(const <QuranBookmark>[]),
    ),
    arabicFontSettingsProvider.overrideWith(
      (ref) => Stream.value(ArabicFontSettings.defaults),
    ),
    quranShownTranslationsProvider.overrideWithValue(shown),
    quranDownloadStoreProvider.overrideWithValue(
      _FakeDownloads({if (tafsir != null) tafsir.info.id}),
    ),
    if (tafsir != null)
      quranDownloadedTextProvider(
        tafsir.info.id,
      ).overrideWith((ref) async => tafsir),
  ],
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(preset),
    home: home,
  ),
);

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
}

void main() {
  testWidgets(
    'several translations: clean names, ⓘ details, notes in a sheet',
    (tester) async {
      _phone(tester);
      final data = fixtureQuran();
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      await tester.pumpWidget(
        _app(
          data: data,
          home: const QuranReaderScreen(start: QuranRef(2, 1)),
          shown: [
            _translation(
              data,
              quranTranslationBnZakaria,
              'যাকারিয়া',
              fileVersion: '1.1.1',
            ),
            _translation(data, quranTranslationBnKhan, 'খান'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      // Screen 01: only the names in the reader; the credit is behind ⓘ.
      expect(find.text(quranTranslationBnZakaria.nameBn), findsWidgets);
      expect(find.text(quranTranslationBnKhan.nameBn), findsWidgets);
      expect(find.textContaining(bn.quranSourceQuranEnc), findsNothing);
      expect(find.byIcon(Icons.info_outline_rounded), findsWidgets);
      // The notes never open inside the reader.
      expect(find.text(bn.quranFootnotesCount('১')), findsWidgets);
      expect(find.textContaining('নোট 3', findRichText: true), findsNothing);
      // Screen 02: the mark "[১]" opens its note in a sheet.
      await tester.tap(find.text('[১]').hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.textContaining('নোট 3', findRichText: true), findsOneWidget);
      expect(find.text(bn.quranFootnotes), findsOneWidget);
      // Screen 03: full screen, and back to the sheet.
      await tester.tap(find.text(bn.quranReadFullScreen));
      await tester.pumpAndSettle();
      expect(find.byType(QuranFootnoteScreen), findsOneWidget);
      expect(find.textContaining('নোট 3', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip(bn.quranBack).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.byType(QuranFootnoteScreen), findsNothing);
      expect(find.text(bn.quranReadFullScreen), findsOneWidget);
      await tester.tap(find.byTooltip(bn.close).hitTestable().first);
      await tester.pumpAndSettle();
      // Screen 07: ⓘ shows the version and source (QuranEnc's credit).
      await tester.tap(
        find.byIcon(Icons.info_outline_rounded).hitTestable().first,
      );
      await tester.pumpAndSettle();
      expect(find.text(bn.quranTranslationInfo), findsOneWidget);
      expect(find.text('১.১.১'), findsOneWidget);
      expect(find.text('QuranEnc.com'), findsOneWidget);
      expect(find.text(bn.quranOpenSource), findsOneWidget);
      // No publisher is known: that row is left out.
      expect(tester.takeException(), isNull);
      await _close(tester);
    },
  );

  testWidgets('tafsir preview sheet, the full page, and back to the sheet', (
    tester,
  ) async {
    _phone(tester);
    final data = fixtureQuran();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final long = List.filled(12, 'দীর্ঘ ব্যাখ্যার একটি অনুচ্ছেদ।').join(' ');
    final tafsir = QuranTranslation(
      info: quranDownloadMukhtasarBn.info,
      texts: [
        for (var i = 0; i < data.ayahCount; i++)
          '<p>প্রথম $i $long</p><p>দ্বিতীয় $i $long</p><p>তৃতীয় $i</p>',
      ],
      notice: '',
      fileVersion: '1.0.0',
    );
    await tester.pumpWidget(
      _app(
        data: data,
        home: const QuranReaderScreen(start: QuranRef(2, 1)),
        tafsir: tafsir,
      ),
    );
    await tester.pumpAndSettle();
    final index = data.indexOf(const QuranRef(2, 1));

    // Screen 04: the preview, from the ayah's tafsir button.
    await tester.tap(find.text(bn.quranTafsir).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirPicker), findsOneWidget);
    expect(find.text(quranDownloadMukhtasarBn.nameBn), findsOneWidget);
    expect(find.textContaining('প্রথম $index'), findsOneWidget);
    // QuranEnc's credit stays with its text.
    expect(
      find.text(
        '${quranDownloadMukhtasarBn.nameBn} · '
        '${bn.quranSourceVersion('১.০.০')} · ${bn.quranSourceQuranEnc}',
      ),
      findsOneWidget,
    );
    // More than the preview's lines: the full read is offered.
    expect(find.text(bn.quranTafsirReadFull), findsOneWidget);

    // Screen 06 in the same sheet: the list, then back.
    await tester.tap(find.byType(QuranTafsirPicker));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranTafsirDownloadedSection), findsOneWidget);
    expect(find.text(bn.quranTafsirDownloadSection), findsOneWidget);
    await tester.tap(find.text(quranDownloadMukhtasarBn.nameBn));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirPicker), findsOneWidget);

    // Screen 05: the full tafsir; the ayah is folded away at first.
    await tester.tap(find.text(bn.quranTafsirReadFull));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirScreen), findsOneWidget);
    expect(find.text(bn.quranAyahAndTranslationShow), findsOneWidget);
    expect(find.byType(QuranAyahText), findsNothing);
    await tester.tap(find.text(bn.quranAyahAndTranslationShow));
    await tester.pumpAndSettle();
    expect(find.byType(QuranAyahText), findsWidgets);
    await tester.tap(find.text(bn.quranAyahAndTranslationShow));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirParagraph), findsWidgets);
    final scrollable = find
        .descendant(
          of: find.byType(QuranTafsirScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.textContaining('তৃতীয় $index'),
      300,
      scrollable: scrollable,
    );
    expect(find.textContaining('তৃতীয় $index'), findsOneWidget);
    // Reading back up brings the controls back.
    await tester.drag(scrollable, const Offset(0, 300));
    await tester.pumpAndSettle();
    // The next ayah's tafsir, on the same page.
    await tester.tap(find.text(bn.quranNextAyah));
    await tester.pumpAndSettle();
    expect(find.textContaining('প্রথম ${index + 1}'), findsWidgets);
    expect(find.text(bn.quranAyahN('২')), findsWidgets);
    // Back: the preview sheet, now on the ayah read last.
    await tester.tap(find.byTooltip(bn.quranBack).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirScreen), findsNothing);
    expect(find.byType(QuranTafsirPicker), findsOneWidget);
    expect(find.textContaining('প্রথম ${index + 1}'), findsOneWidget);
    await tester.tap(find.byTooltip(bn.close).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(QuranSurahIntro), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('a tafsir not on the phone offers its size to download', (
    tester,
  ) async {
    _phone(tester);
    final data = fixtureQuran();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    await tester.pumpWidget(
      _app(data: data, home: const QuranTafsirScreen(index: 3)),
    );
    await tester.pumpAndSettle();
    expect(find.text(quranTafsirItems.first.nameBn), findsWidgets);
    expect(
      find.textContaining(bn.quranTafsirDownloadAndOpen('').split('(').first),
      findsOneWidget,
    );
    // The book's name opens the list: none on the phone, each to download.
    await tester.tap(find.byKey(const ValueKey('quran-tafsir-title')));
    await tester.pumpAndSettle();
    for (final item in quranTafsirItems) {
      expect(find.text(item.nameBn), findsWidgets);
    }
    expect(
      find.descendant(
        of: find.byType(QuranTafsirSelectView),
        matching: find.byIcon(Icons.download_rounded),
      ),
      findsNWidgets(quranTafsirItems.length),
    );
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('several notes: chips pick one, full screen steps through', (
    tester,
  ) async {
    _phone(tester);
    final data = fixtureQuran();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final translation = QuranTranslation(
      info: quranTranslationBnZakaria,
      texts: [
        for (var i = 0; i < data.ayahCount; i++)
          'এটা [১] সে কিতাব [২], হেদায়াত [৩]',
      ],
      notice: '',
      footnotes: [
        for (var i = 0; i < data.ayahCount; i++)
          '[১] প্রথম টীকা $i\n[২] দ্বিতীয় টীকা $i\n[৩] তৃতীয় টীকা $i',
      ],
    );
    await tester.pumpWidget(
      _app(
        data: data,
        home: const QuranReaderScreen(start: QuranRef(2, 1)),
        shown: [translation],
      ),
    );
    await tester.pumpAndSettle();
    final index = data.indexOf(const QuranRef(2, 1));
    expect(find.text(bn.quranFootnotesCount('৩')), findsWidgets);
    // [২] opens straight at note 2.
    await tester.tap(find.text('[২]').hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.textContaining('দ্বিতীয় টীকা $index'), findsOneWidget);
    expect(find.textContaining('প্রথম টীকা $index'), findsNothing);
    expect(find.text(bn.quranFootnoteN('৩')), findsOneWidget);
    // Another chip changes the note in the same sheet.
    await tester.tap(find.text(bn.quranFootnoteN('৩')));
    await tester.pumpAndSettle();
    expect(find.textContaining('তৃতীয় টীকা $index'), findsOneWidget);
    // Full screen: the last note can't go further; previous goes back.
    await tester.tap(find.text(bn.quranReadFullScreen));
    await tester.pumpAndSettle();
    expect(find.text('৩ / ৩'), findsOneWidget);
    await tester.tap(find.text(bn.quranNextNote));
    await tester.pumpAndSettle();
    expect(find.text('৩ / ৩'), findsOneWidget);
    await tester.tap(find.text(bn.quranPrevNote));
    await tester.pumpAndSettle();
    expect(find.text('২ / ৩'), findsOneWidget);
    expect(find.textContaining('দ্বিতীয় টীকা $index'), findsOneWidget);
    // Back: the sheet follows to note 2.
    await tester.tap(find.byTooltip(bn.quranBack).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.textContaining('দ্বিতীয় টীকা $index'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('long notes and big text fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568) * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final data = fixtureQuran();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final long = List.filled(60, 'দীর্ঘ টীকার লেখা।').join(' ');
    final translation = QuranTranslation(
      info: quranTranslationBnZakaria,
      texts: [
        for (var i = 0; i < data.ayahCount; i++)
          'এটা [১] কিতাব [২] [৩] [৪] [৫]',
      ],
      notice: '',
      footnotes: [
        for (var i = 0; i < data.ayahCount; i++)
          [
            for (var n in ['১', '২', '৩', '৪', '৫']) '[$n] $long',
          ].join('\n'),
      ],
    );
    await tester.pumpWidget(
      _app(
        data: data,
        home: const QuranReaderScreen(start: QuranRef(2, 1)),
        shown: [translation],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(bn.quranFootnotesCount('৫')), findsWidgets);
    await tester.dragUntilVisible(
      find.text('[১]').first,
      find.byType(CustomScrollView).first,
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('[১]').hitTestable().first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Five notes: the picker scrolls sideways.
    expect(find.text(bn.quranFootnoteN('৫')), findsOneWidget);
    await tester.tap(find.text(bn.quranReadFullScreen));
    await tester.pumpAndSettle();
    expect(find.text('১ / ৫'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('a small phone with large text lays out without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568) * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final data = fixtureQuran();
    await tester.pumpWidget(
      _app(
        data: data,
        home: const QuranReaderScreen(start: QuranRef(2, 1)),
        shown: [_translation(data, quranTranslationBnKhan, 'খান')],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(QuranAyahNavBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  for (final preset in AppThemePreset.values) {
    testWidgets('the reader draws in the $preset theme', (tester) async {
      _phone(tester);
      final data = fixtureQuran();
      await tester.pumpWidget(
        _app(
          data: data,
          preset: preset,
          home: const QuranReaderScreen(start: QuranRef(2, 1)),
          shown: [_translation(data, quranTranslationBnKhan, 'খান')],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QuranSurahIntro), findsOneWidget);
      expect(find.byType(QuranAyahNavBar), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }
}
