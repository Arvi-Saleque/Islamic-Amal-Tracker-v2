import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_topics_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_topics.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_search_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_bookmark_list.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_sheets.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

Widget _app(
  Widget home, {
  AppThemePreset preset = AppThemePreset.iamLight,
  List<String> recent = const [],
}) {
  final data = fixtureQuran();
  return ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => data),
      quranReaderPrefsProvider.overrideWith(
        (ref) => Stream.value(const QuranReaderPrefs()),
      ),
      quranBookmarksProvider.overrideWith(
        (ref) => Stream.value(const <QuranBookmark>[]),
      ),
      quranRecentSearchesProvider.overrideWith((ref) => Stream.value(recent)),
      quranTopicAyahsProvider.overrideWithValue(const [
        QuranTopicAyah(
          id: 'q1',
          range: QuranRange(QuranRef(1, 1), QuranRef(1, 2)),
          topicKey: 'praise',
          topicBn: 'প্রশংসা',
          topicEn: 'Praise',
          kind: QuranTopicKind.message,
          headingBn: 'আল্লাহর প্রশংসা',
          headingEn: 'Praise of Allah',
          contextBn: 'শুরুর আয়াত',
          contextEn: 'The opening',
        ),
        QuranTopicAyah(
          id: 'q2',
          range: QuranRange(QuranRef(2, 2), QuranRef(2, 2)),
          topicKey: 'patience',
          topicBn: 'ধৈর্য',
          topicEn: 'Patience',
          kind: QuranTopicKind.dua,
          headingBn: 'সাহায্যের দোয়া',
          headingEn: 'A dua for help',
          contextBn: 'ধৈর্যের কথা',
          contextEn: 'On patience',
        ),
      ]),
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
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('search: examples first, then a card for an ayah', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_app(const QuranSearchScreen()));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranPickRangeTitle), findsOneWidget);
    expect(find.text(bn.quranTopicsTitle), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(bn.quranSearchTryThese),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(bn.quranSearchTryThese), findsOneWidget);

    await tester.enterText(find.byType(TextField), '২:২');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranSearchGoTo), findsOneWidget);
    expect(find.text(bn.quranReadIt), findsOneWidget);
    expect(find.text(bn.quranSeeInStory), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranNoResults), findsOneWidget);

    // Words of the meaning find the ayah through its translation.
    await tester.enterText(find.byType(TextField), 'ধৈর্য সালাত');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranSearchMeaning('১')), findsOneWidget);
    expect(
      find.textContaining('সাহায্য চাও', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reading settings sheet shows fonts, size and switches', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showQuranReaderSettings(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        preset: AppThemePreset.iamDark,
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranArabicFont), findsOneWidget);
    expect(find.text(bn.quranTextSize), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text(bn.quranFocusLine), findsOneWidget);
    expect(find.text(bn.quranReadingMode), findsOneWidget);
    expect(find.text(bn.quranReadingModeList), findsOneWidget);
    expect(find.text(bn.quranReadingModePage), findsOneWidget);
    expect(find.text(bn.quranReadingModeStory), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search: recent searches show and a tap searches again', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(const QuranSearchScreen(), recent: const ['ধৈর্য সালাত', '২:২']),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    await tester.scrollUntilVisible(
      find.text(bn.quranRecentSearchesClear),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(bn.quranRecentSearches), findsOneWidget);
    expect(find.text(bn.quranRecentSearchesClear), findsOneWidget);
    expect(find.byIcon(Icons.history_rounded), findsNWidgets(2));

    await tester.ensureVisible(find.text('ধৈর্য সালাত'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ধৈর্য সালাত'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'ধৈর্য সালাত',
    );
    expect(find.text(bn.quranSearchMeaning('১')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no bookmarks: a card that says how to keep an ayah', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(
      _app(Scaffold(body: QuranBookmarkList(onOpen: (QuranRef _) {}))),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    expect(find.text(bn.quranBookmarksEmptyTitle), findsOneWidget);
    expect(find.text(bn.quranBookmarksEmptyBody), findsOneWidget);
  });
}
