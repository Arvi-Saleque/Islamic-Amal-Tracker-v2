import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_collections.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_daily_items.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_personal.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_topics.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_daily_surahs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_page_picker.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_range_picker.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_saved_home.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_topic_section.dart';

import 'quran_fixture.dart';

QuranTopicAyah _topic(
  String id,
  int surah,
  int from,
  int to,
  String key, {
  QuranTopicKind kind = QuranTopicKind.message,
}) => QuranTopicAyah(
  id: id,
  range: QuranRange(QuranRef(surah, from), QuranRef(surah, to)),
  topicKey: key,
  topicBn: key,
  topicEn: key,
  kind: kind,
  headingBn: 'শিরোনাম $id',
  headingEn: 'Heading $id',
  contextBn: '',
  contextEn: '',
);

Widget _app(
  Widget home, {
  List<QuranBookmark> bookmarks = const [],
  AppThemePreset preset = AppThemePreset.iamLight,
}) {
  final data = fixtureQuran();
  return ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => data),
      quranBookmarksProvider.overrideWith((ref) => Stream.value(bookmarks)),
      quranCollectionsProvider.overrideWith(
        (ref) => Stream.value(const <QuranCollection>[]),
      ),
      quranHighlightsProvider.overrideWith(
        (ref) => Stream.value(const <QuranHighlight>[]),
      ),
      quranNotesProvider.overrideWith(
        (ref) => Stream.value(const <QuranNote>[]),
      ),
      quranReaderPrefsProvider.overrideWith(
        (ref) => Stream.value(const QuranReaderPrefs()),
      ),
      quranDailyItemsProvider.overrideWith(
        (ref) => Stream.value(quranDefaultDailyItems),
      ),
      quranShownTranslationsProvider.overrideWithValue([
        QuranTranslation(
          info: quranTranslationBnZakaria,
          texts: [for (var i = 0; i < data.ayahCount; i++) 'অর্থ $i'],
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
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('daily recitation items', () {
    test('nothing saved gives the default list', () {
      expect(quranDailyItemsFromJson(null), quranDefaultDailyItems);
      expect(quranDailyItemsFromJson('not json'), quranDefaultDailyItems);
    });

    test('an empty list stays empty', () {
      expect(quranDailyItemsFromJson('[]'), isEmpty);
    });

    test('keys go out and come back the same', () {
      const items = [
        QuranDailyItem.surah(67),
        quranAyatulKursi,
        quranBaqarahLastTwo,
      ];
      final json = quranDailyItemsToJson(items);
      expect(jsonDecode(json), ['surah:67', 'ayah:2:255', 'range:2:285-286']);
      expect(quranDailyItemsFromJson(json), items);
    });

    test('unknown and repeated keys are dropped', () {
      final items = quranDailyItemsFromJson(
        jsonEncode(['surah:18', 'surah:200', 'nonsense', 'surah:18']),
      );
      expect(items, const [QuranDailyItem.surah(18)]);
    });

    test('Ayatul Kursi is one ayah, the end of Al-Baqarah a range', () {
      expect(quranAyatulKursi.isOneAyah, isTrue);
      expect(quranBaqarahLastTwo.isOneAyah, isFalse);
      expect(const QuranDailyItem.surah(36).isWholeSurah, isTrue);
    });
  });

  test('surahs are found by number and by name', () {
    final search = QuranSearch(fixtureQuran());
    expect(search.surahsMatching('2').first.number, 2);
    expect(search.surahsMatching('বাকারা').map((s) => s.number), contains(2));
    expect(search.surahsMatching('Baqara').map((s) => s.number), contains(2));
    expect(search.surahsMatching(''), hasLength(3));
  });

  group('topic ayahs', () {
    final ayahs = [
      _topic('a', 2, 150, 152, 'patience'),
      _topic('b', 2, 153, 153, 'patience', kind: QuranTopicKind.dua),
      _topic('c', 2, 201, 201, 'dua'),
      _topic('d', 3, 8, 8, 'dua', kind: QuranTopicKind.dua),
    ];

    test('a range keeps only the ayahs it touches', () {
      final hits = filterQuranTopics(ayahs, surah: 2, from: 150, to: 155);
      expect(hits.map((a) => a.id), ['a', 'b']);
      expect(filterQuranTopics(ayahs, surah: 2), hasLength(3));
    });

    test('topic and kind narrow it further', () {
      expect(filterQuranTopics(ayahs, topicKey: 'dua').map((a) => a.id), [
        'c',
        'd',
      ]);
      expect(
        filterQuranTopics(
          ayahs,
          surah: 2,
          kind: QuranTopicKind.dua,
        ).map((a) => a.id),
        ['b'],
      );
    });

    test('topics are offered biggest first', () {
      final options = quranTopicOptions([
        ...ayahs,
        _topic('e', 4, 1, 1, 'dua'),
      ]);
      expect(options.first.key, 'dua');
      expect(options.first.count, 3);
    });
  });

  test('a picked range is kept inside the surah', () {
    final data = fixtureQuran();
    final whole = const QuranRangeSelection(surah: 2).range(data)!;
    expect(whole.start, const QuranRef(2, 1));
    expect(whole.end, const QuranRef(2, 4));
    final part = const QuranRangeSelection(
      surah: 2,
      from: 2,
      to: 99,
    ).range(data)!;
    expect(part.start, const QuranRef(2, 2));
    expect(part.end, const QuranRef(2, 4));
    expect(const QuranRangeSelection().range(data), isNull);
  });

  testWidgets('range card reads the picked ayahs', (tester) async {
    _phone(tester);
    final data = fixtureQuran();
    QuranRange? read;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: QuranRangePickerCard(
              data: data,
              selection: const QuranRangeSelection(surah: 2, from: 2, to: 3),
              onChanged: (_) {},
              onRead: (r) => read = r,
              onStory: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranPickRangeTitle), findsOneWidget);
    expect(find.text(bn.quranWholeSurah), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(read?.start, const QuranRef(2, 2));
    expect(read?.end, const QuranRef(2, 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('topic section shows the ayahs of the range only', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: QuranTopicSection(
              ayahs: [
                _topic('a', 2, 2, 2, 'patience'),
                _topic('b', 3, 1, 1, 'dua'),
              ],
              selection: const QuranRangeSelection(surah: 2),
              onOpen: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranTopicsTitle), findsOneWidget);
    expect(find.text('শিরোনাম a'), findsOneWidget);
    expect(find.text('শিরোনাম b'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page picker opens a typed page and shows the para grid', (
    tester,
  ) async {
    _phone(tester);
    final data = fixtureQuran();
    int? opened;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: SingleChildScrollView(
            child: QuranPagePicker(
              data: data,
              lastPage: 2,
              onOpen: (p) => opened = p,
            ),
          ),
        ),
        preset: AppThemePreset.iamDark,
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    await tester.enterText(find.byType(TextField), '৩');
    await tester.tap(find.text(bn.quranGo));
    await tester.pumpAndSettle();
    expect(opened, 3);
    expect(find.text(bn.quranLastPage('২')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bookmark home shows the ayah, its meaning and a menu', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: QuranSavedHome(onOpen: (_) {})),
            ],
          ),
        ),
        bookmarks: [
          QuranBookmark(
            id: 'b1',
            ref: const QuranRef(2, 2),
            createdAt: DateTime(2026, 12, 20),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranBookmarkedAyahs), findsOneWidget);
    expect(find.text(bn.quranCollectionsCard), findsOneWidget);
    expect(find.text('অর্থ 4'), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('daily recitation: arrange sheet lists the items', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        const Scaffold(body: SingleChildScrollView(child: QuranDailySurahs())),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranDailyRecitation), findsOneWidget);
    await tester.tap(find.text(bn.quranArrange));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranArrangeTitle), findsOneWidget);
    expect(find.text(bn.quranArrangeSave), findsOneWidget);
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });
}
