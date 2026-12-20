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
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_reader_parts.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_tafsir_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

class _NoSaveStore implements QuranReaderStore {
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
  testWidgets('several translations carry their names and QuranEnc credit', (
    tester,
  ) async {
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
    expect(
      find.text(
        '${quranTranslationBnZakaria.nameBn} · '
        '${bn.quranSourceVersion('১.১.১')} · ${bn.quranSourceQuranEnc}',
      ),
      findsWidgets,
    );
    expect(find.text(quranTranslationBnKhan.nameBn), findsWidgets);
    // Notes stay folded: "পাদটীকা দেখুন (১)" under each translation.
    expect(find.text(bn.quranFootnotesShow('১')), findsWidgets);
    expect(find.text('নোট 3'), findsNothing);
    await tester.tap(find.text(bn.quranFootnotesShow('১')).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.textContaining('নোট 3', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('tafsir sheet previews, then the full page reads on', (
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

    // Screen 06: the sheet from the ayah's tafsir button.
    await tester.tap(find.text(bn.quranTafsir).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.text(bn.quranTafsirPick), findsOneWidget);
    expect(find.text(quranDownloadMukhtasarBn.nameBn), findsOneWidget);
    expect(find.textContaining('প্রথম $index'), findsOneWidget);
    expect(find.textContaining('তৃতীয় $index'), findsNothing);
    expect(
      find.text(
        '${quranDownloadMukhtasarBn.nameBn} · '
        '${bn.quranSourceVersion('১.০.০')} · ${bn.quranSourceQuranEnc}',
      ),
      findsOneWidget,
    );

    // Screen 07: the full tafsir.
    await tester.tap(find.text(bn.quranTafsirReadFull));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirScreen), findsOneWidget);
    expect(find.text(bn.quranAyahAndMeaning), findsOneWidget);
    expect(find.byType(QuranTafsirParagraph), findsWidgets);
    // The ayah card folds away, then the whole text reads on.
    await tester.tap(find.text(bn.quranAyahAndMeaning));
    await tester.pumpAndSettle();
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
    await tester.tap(find.byTooltip(bn.quranNextAyah));
    await tester.pumpAndSettle();
    expect(find.textContaining('প্রথম ${index + 1}'), findsOneWidget);
    expect(find.text(bn.quranAyahOfTotal('২', '৪')), findsOneWidget);
    // Back: the reader, where it was.
    await tester.tap(find.byTooltip(bn.quranBack).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(QuranTafsirScreen), findsNothing);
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
    // The list marks what is on the phone and the size of the rest.
    await tester.tap(find.byType(QuranTafsirPicker));
    await tester.pumpAndSettle();
    for (final item in quranTafsirItems) {
      expect(find.text(item.nameBn), findsWidgets);
    }
    expect(find.byIcon(Icons.download_rounded), findsWidgets);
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
