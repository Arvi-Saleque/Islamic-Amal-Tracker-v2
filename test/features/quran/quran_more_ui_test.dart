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
      quranRecentRangesProvider.overrideWith(
        (ref) => Stream.value(const <String>[]),
      ),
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
  testWidgets('search: start page, then results grouped by where they match', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_app(const QuranSearchScreen()));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranFindTitle), findsOneWidget);
    expect(find.text(bn.quranFindByWord), findsOneWidget);
    expect(find.text(bn.quranFindByAyah), findsOneWidget);
    expect(find.text(bn.quranFindQuick), findsOneWidget);
    // No history yet: the section is not there.
    expect(find.text(bn.quranFindRecent), findsNothing);

    await tester.enterText(find.byType(TextField).first, '২:২');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranFindDirect), findsOneWidget);
    expect(find.text(bn.quranReadIt), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranFindNoResults), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Baqara');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranFindSurahMatches), findsOneWidget);

    // Words of the meaning find the ayah through its translation.
    await tester.enterText(find.byType(TextField).first, 'ধৈর্য সালাত');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranFindTranslationMatches), findsOneWidget);
    expect(
      find.textContaining('সাহায্য চাও', findRichText: true),
      findsOneWidget,
    );
    expect(find.text(bn.quranFindReadWhole), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reading settings sheet shows its quick settings', (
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

    expect(find.text(bn.quranReaderSettings), findsOneWidget);
    expect(find.text(bn.quranReadingMode), findsOneWidget);
    expect(find.text(bn.quranStyleArabic), findsOneWidget);
    expect(find.text(bn.quranStyleTranslation), findsOneWidget);
    expect(find.text(bn.quranStyleWordByWord), findsOneWidget);
    // Arabic and translation sizes (the default reads with a translation).
    expect(find.byType(Slider), findsNWidgets(2));
    expect(find.text(bn.quranArabicFont), findsOneWidget);
    expect(find.text(bn.quranTranslationPick), findsOneWidget);
    expect(find.text(bn.quranWordSettings), findsOneWidget);
    expect(find.text(bn.quranMoreSettings), findsOneWidget);
    expect(find.text(bn.quranResetDefaults), findsOneWidget);
    expect(find.text(bn.quranSettingsDone), findsOneWidget);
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

    expect(find.text(bn.quranFindRecent), findsOneWidget);
    expect(find.text(bn.quranFindClearAll), findsOneWidget);
    expect(find.byIcon(Icons.history_rounded), findsNWidgets(2));

    await tester.tap(find.text('ধৈর্য সালাত'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'ধৈর্য সালাত',
    );
    expect(find.text(bn.quranFindTranslationMatches), findsOneWidget);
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
