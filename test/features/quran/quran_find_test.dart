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
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_topics_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_find.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_meaning_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_search_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_find_filter.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_surah_picker.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

void main() {
  // The real Quran and the Zakaria translation, as the app loads them.
  final quran = buildQuranData((
    text: File(quranTextAsset).readAsStringSync(),
    metadata: File(quranMetadataAsset).readAsStringSync(),
  ));
  final zakaria = parseQuranTranslation(
    quranTranslationBnZakaria,
    File(quranTranslationBnZakaria.asset).readAsStringSync(),
    [for (var i = 0; i < quran.ayahCount; i++) quran.refAt(i)],
  );
  final search = QuranSearch(quran);

  group('surah names', () {
    int? first(String q) {
      final s = search.search(q).surahs;
      return s.isEmpty ? null : s.first.number;
    }

    test('Ya-Sin by Bangla, English and Arabic names and by number', () {
      expect(first('ইয়াসীন'), 36);
      expect(first('ইয়াসিন'), 36);
      expect(first('Yasin'), 36);
      expect(first('Yaseen'), 36);
      expect(first('يس'), 36);
      expect(first('৩৬'), 36);
      expect(first('36'), 36);
      expect(first('  ইয়াসীন  '), 36);
    });

    test('a name that is also in the Arabic text finds both', () {
      final r = search.search('يوسف');
      expect(r.surahs.map((s) => s.number), contains(12));
      expect(r.ayahTotal, greaterThan(0));
    });
  });

  group('translation search', () {
    final meaning = QuranMeaningSearch();

    test('ধৈর্য finds Al-Baqarah 45 and other ayahs', () {
      final r = meaning.search('ধৈর্য', [zakaria]);
      final refs = r.hits.map((h) => quran.refAt(h.index)).toList();
      expect(refs, contains(const QuranRef(2, 45)));
      expect(r.total, greaterThan(10));
    });

    test('whole words only finds fewer ayahs, never more', () {
      final loose = meaning.search('ধৈর্য', [zakaria]).total;
      final exact = meaning.search('ধৈর্য', [zakaria], exact: true).total;
      expect(exact, lessThanOrEqualTo(loose));
      final r = meaning.search('ধৈর্য', [zakaria], exact: true);
      for (final h in r.hits) {
        final text =
            ' ${QuranMeaningSearch.normalize(zakaria.textAt(h.index))} ';
        expect(text.contains(' ধৈর্য '), isTrue);
      }
    });

    test('a surah filter keeps the ayahs of that surah only', () {
      final span = quranFindSpan(quran, const QuranFindFilter(surah: 2))!;
      final r = meaning.search(
        'ধৈর্য',
        [zakaria],
        first: span.first,
        last: span.last,
      );
      expect(r.total, greaterThan(0));
      expect(r.hits.every((h) => quran.refAt(h.index).surah == 2), isTrue);
    });

    test('a para filter, and a surah with a para together', () {
      final juz2 = quranFindSpan(quran, const QuranFindFilter(juz: 2))!;
      expect(quran.refAt(juz2.first), const QuranRef(2, 142));
      final both = quranFindSpan(
        quran,
        const QuranFindFilter(surah: 2, juz: 2),
      )!;
      expect(quran.refAt(both.first), const QuranRef(2, 142));
      expect(quran.refAt(both.last), const QuranRef(2, 252));
      expect(
        quranFindFilterHasAyahs(quran, const QuranFindFilter(surah: 1, juz: 2)),
        isFalse,
      );
      expect(quranSurahInJuz(quran, 2, 3), isTrue);
      expect(quranSurahInJuz(quran, 3, 1), isFalse);
    });

    test('the Arabic search keeps to the filter too', () {
      final span = quranFindSpan(quran, const QuranFindFilter(surah: 12))!;
      final r = search.search('يوسف', first: span.first, last: span.last);
      expect(r.ayahIndexes.every((i) => quran.refAt(i).surah == 12), isTrue);
    });
  });

  group('highlighting', () {
    test('marks the word inside a longer word, and every place', () {
      const text = 'নিশ্চয় আল্লাহ ধৈর্যশীলদের সাথে আছেন, ধৈর্য ধরো।';
      final marks = quranHighlightRanges(text, ['ধৈর্য']);
      expect(marks, hasLength(2));
      expect(text.substring(marks.first.$1, marks.first.$2), 'ধৈর্য');
    });

    test('whole words only skips the longer word', () {
      const text = 'নিশ্চয় আল্লাহ ধৈর্যশীলদের সাথে আছেন, ধৈর্য ধরো।';
      final marks = quranHighlightRanges(text, ['ধৈর্য'], exact: true);
      expect(marks, hasLength(1));
      expect(marks.single.$1, text.lastIndexOf('ধৈর্য'));
    });

    test('never splits a conjunct or a vowel sign', () {
      // "ধৈর" is the start of ধৈর্য: the mark must take the whole
      // র্য, not end after র.
      const text = 'ধৈর্য';
      final marks = quranHighlightRanges(text, ['ধৈর']);
      expect(text.substring(marks.single.$1, marks.single.$2), 'ধৈর্য');
    });

    test('a long text shows the part around the match', () {
      final text = '${'শুরু ' * 60}ধৈর্য ধরো${' শেষ' * 60}';
      final marks = quranHighlightRanges(text, ['ধৈর্য']);
      final s = quranSnippet(text, marks);
      expect(s.cutStart, isTrue);
      expect(s.cutEnd, isTrue);
      expect(s.text.substring(s.marks.first.$1, s.marks.first.$2), 'ধৈর্য');
    });

    test('the original text is never changed', () {
      const text = 'Patience AND prayer';
      final marks = quranHighlightRanges(text, ['and']);
      expect(text.substring(marks.single.$1, marks.single.$2), 'AND');
    });
  });

  group('ayah selection', () {
    QuranAyahInput check(int? surah, String start, String end) =>
        QuranAyahInput.check(quran, surah: surah, start: start, end: end);

    test('Al-Baqarah 255 alone, and 255 to 257', () {
      final one = check(2, '255', '').range!;
      expect(one.start, const QuranRef(2, 255));
      expect(one.end, const QuranRef(2, 255));
      final same = check(2, '255', '255').range!;
      expect(same.isSingleAyah, isTrue);
      final three = check(2, '২৫৫', '257').range!;
      expect(three.end, const QuranRef(2, 257));
      expect(three.end.ayah - three.start.ayah + 1, 3);
      final whole = check(2, '1', '২৮৬').range!;
      expect(whole.end.ayah, 286);
    });

    test('Al-Fatiha 1 to 7 is fine, 8 is not', () {
      expect(check(1, '1', '7').isValid, isTrue);
      expect(check(1, '8', '').startError, QuranAyahInputError.tooBig);
      expect(check(1, '1', '8').endError, QuranAyahInputError.tooBig);
    });

    test('zero, a missing start, a wrong order and no surah are reported', () {
      expect(check(1, '0', '').startError, QuranAyahInputError.zero);
      expect(check(1, '', '3').startError, QuranAyahInputError.needStart);
      expect(check(2, '10', '5').endError, QuranAyahInputError.endBeforeStart);
      expect(check(null, '3', '').surahError, QuranAyahInputError.needSurah);
      expect(check(null, '', '').surahError, isNull);
      expect(check(2, '', '').isValid, isFalse);
    });

    test('recent ranges are kept as keys and read back', () {
      final r = check(36, '9', '12').range!;
      expect(quranRangeKey(r), '36:9-12');
      final back = quranRangeFromKey('36:9-12', quran)!;
      expect(back.start, r.start);
      expect(back.end, r.end);
      expect(quranRangeFromKey('1:1-9', quran), isNull);
      expect(quranRangeFromKey('nonsense'), isNull);
    });
  });

  test('the filter knows when it is the default', () {
    expect(QuranFindFilter.none.isDefault, isTrue);
    const f = QuranFindFilter(surah: 2, exact: true);
    expect(f.isDefault, isFalse);
    expect(f.copyWith(surah: () => null, exact: false).isDefault, isTrue);
  });

  group('screens', () {
    final data = fixtureQuran();

    Widget app(
      Widget home, {
      List<String> recent = const [],
      List<String> ranges = const [],
      AppThemePreset preset = AppThemePreset.iamLight,
    }) => ProviderScope(
      overrides: [
        quranDataProvider.overrideWith((ref) async => data),
        quranReaderPrefsProvider.overrideWith(
          (ref) => Stream.value(const QuranReaderPrefs()),
        ),
        quranBookmarksProvider.overrideWith(
          (ref) => Stream.value(const <QuranBookmark>[]),
        ),
        quranRecentSearchesProvider.overrideWith((ref) => Stream.value(recent)),
        quranRecentRangesProvider.overrideWith((ref) => Stream.value(ranges)),
        quranTopicAyahsProvider.overrideWithValue(const []),
        quranDownloadsProvider.overrideWith(_NoDownloads.new),
        arabicFontSettingsProvider.overrideWith(
          (ref) => Stream.value(ArabicFontSettings.defaults),
        ),
        quranShownTranslationsProvider.overrideWithValue([
          QuranTranslation(
            info: quranTranslationBnZakaria,
            texts: [
              for (var i = 0; i < data.ayahCount; i++)
                i == 4
                    ? 'আর তোমরা ধৈর্য ও সালাতের মাধ্যমে সাহায্য চাও'
                    : i == 5
                    ? 'নিশ্চয় আল্লাহ ধৈর্যশীলদের সাথে আছেন'
                    : 'লেখা $i',
            ],
            notice: '',
          ),
        ]),
      ],
      child: MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(preset),
        home: home,
      ),
    );

    void phone(WidgetTester tester, {double width = 390}) {
      tester.view.physicalSize = Size(width, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Future<AppLocalizations> bn() =>
        AppLocalizations.delegate.load(const Locale('bn'));

    testWidgets('word search: results, highlight and whole-word filter', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();

      await tester.enterText(find.byType(TextField).first, 'ধৈর্য');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindTranslationMatches), findsOneWidget);
      expect(find.text(l10n.quranFindCount('২')), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border_rounded), findsNWidgets(2));

      // The filter: whole words only, applied.
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindFilter), findsOneWidget);
      await tester.tap(find.text(l10n.quranFindExact));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.quranFindApply));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindExactChip), findsOneWidget);
      expect(find.text(l10n.quranFindCount('১')), findsOneWidget);

      // Taking the chip off brings both back.
      await tester.tap(
        find.byTooltip(l10n.quranFindRemoveFilter(l10n.quranFindExactChip)),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindExactChip), findsNothing);
      expect(find.text(l10n.quranFindCount('২')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('closing the filter without applying changes nothing', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.quranFindExact));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindExactChip), findsNothing);
    });

    testWidgets('no result: a message, and with a filter a way to drop it', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();

      await tester.enterText(find.byType(TextField).first, 'zzzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindNoResults), findsOneWidget);
      expect(find.text(l10n.quranFindNoResultsBody), findsOneWidget);
      expect(find.text(l10n.quranFindRemoveFilters), findsNothing);

      // Clearing brings back the start page.
      await tester.tap(find.byTooltip(l10n.quranFindClear));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindQuick), findsOneWidget);
    });

    testWidgets('a quick search runs at once', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();

      await tester.tap(find.text(l10n.quranFindQuickWords.split('|').first));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindTranslationMatches), findsOneWidget);
    });

    testWidgets('ayah tab: surah, numbers, check and preview', (tester) async {
      phone(tester);
      await tester.pumpWidget(
        app(const QuranSearchScreen(), ranges: const ['2:2-3']),
      );
      await tester.pumpAndSettle();
      final l10n = await bn();

      // The word search keeps its text while the other tab is open.
      await tester.enterText(find.byType(TextField).first, 'ধৈর্য');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.quranFindByAyah));
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindSelectSurah), findsOneWidget);
      expect(find.text(l10n.quranFindNoSurah), findsOneWidget);
      expect(find.text(l10n.quranFindRecentRanges), findsOneWidget);
      final read = find.widgetWithText(FilledButton, l10n.quranFindReadOne);
      expect(tester.widget<FilledButton>(read).onPressed, isNull);

      Finder field(String label) => find.descendant(
        of: find
            .ancestor(of: find.text(label), matching: find.byType(Column))
            .first,
        matching: find.byType(TextField),
      );

      // A number before a surah is picked.
      await tester.enterText(field(l10n.quranFindStartAyah), '2');
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindNeedSurah), findsOneWidget);

      await tester.tap(find.text(l10n.quranFindNoSurah));
      await tester.pumpAndSettle();
      expect(find.byType(QuranSurahPickerSheet), findsOneWidget);
      // No "all surahs" here.
      expect(find.text(l10n.quranFindAllSurahs), findsNothing);
      await tester.tap(find.text('আল-বাকারা').last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindPreviewOne('২')), findsOneWidget);

      await tester.enterText(field(l10n.quranFindEndAyah), '৯');
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindTooBig('৪')), findsOneWidget);

      await tester.enterText(field(l10n.quranFindEndAyah), '1');
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindEndBeforeStart), findsOneWidget);

      await tester.enterText(field(l10n.quranFindEndAyah), '4');
      await tester.pumpAndSettle();
      expect(find.text(l10n.quranFindPreviewRange('২', '৪')), findsOneWidget);
      expect(find.text(l10n.quranFindPreviewTotal('৩')), findsOneWidget);
      final many = find.widgetWithText(FilledButton, l10n.quranFindReadMany);
      expect(tester.widget<FilledButton>(many).onPressed, isNotNull);

      // Back to words: the query is still there.
      await tester.tap(find.text(l10n.quranFindByWord));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'ধৈর্য',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the filter offers all surahs in its surah picker', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.quranFindAllSurahs));
      await tester.pumpAndSettle();
      expect(find.byType(QuranSurahPickerSheet), findsOneWidget);
      expect(find.text(l10n.quranFindAllSurahs), findsWidgets);
      await tester.tap(find.text('আল-ফাতিহা'));
      await tester.pumpAndSettle();
      // The surah is in the sheet, not yet in the search.
      expect(find.text('আল-ফাতিহা'), findsOneWidget);
      await tester.tap(find.text(l10n.quranFindApply));
      await tester.pumpAndSettle();
      expect(find.byType(QuranActiveFilterChips), findsOneWidget);
      expect(find.text('আল-ফাতিহা'), findsOneWidget);
    });

    for (final width in [320.0, 360.0, 412.0]) {
      testWidgets('both tabs fit at $width dp, in a dark theme too', (
        tester,
      ) async {
        phone(tester, width: width);
        await tester.pumpWidget(
          app(
            const QuranSearchScreen(),
            recent: const ['ধৈর্য', 'ইয়াসীন', 'জান্নাত'],
            ranges: const ['2:2-3', '1:1-1'],
            preset: AppThemePreset.iamDark,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = await bn();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(l10n.quranFindByAyah));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('large text: the ayah boxes stack and nothing overflows', (
      tester,
    ) async {
      phone(tester, width: 360);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app(const QuranSearchScreen()));
      await tester.pumpAndSettle();
      final l10n = await bn();
      await tester.tap(find.text(l10n.quranFindByAyah));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

class _NoDownloads extends QuranDownloadsController {
  @override
  Future<Map<String, QuranDownloadStatus>> build() async => const {};
}
