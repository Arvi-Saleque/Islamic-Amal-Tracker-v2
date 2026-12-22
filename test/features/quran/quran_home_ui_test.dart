import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_daily_items.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_home_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_index_tiles.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_look.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_page_picker.dart';

import 'quran_fixture.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

Widget _app(AppThemePreset preset, {QuranLastRead? lastRead}) {
  final data = fixtureQuran();
  return ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => data),
      quranLastReadProvider.overrideWith((ref) => Stream.value(lastRead)),
      quranBookmarksProvider.overrideWith(
        (ref) => Stream.value(const <QuranBookmark>[]),
      ),
      quranDailyItemsProvider.overrideWith(
        (ref) => Stream.value(quranDefaultDailyItems),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(preset),
      home: const QuranHomeScreen(),
    ),
  );
}

void main() {
  test('Quran colours read well in every app theme', () {
    for (final preset in AppThemePreset.values) {
      final t = AppTheme.tokensForPreset(preset);
      expect(
        _contrast(t.quranInk, t.quranSoft),
        greaterThanOrEqualTo(4.5),
        reason: '$preset: accent text on the soft card',
      );
      expect(
        _contrast(t.quranOnAccent, t.quranAccent),
        greaterThanOrEqualTo(3),
        reason: '$preset: button text on the accent',
      );
    }
  });

  testWidgets('home offers a start, the daily surahs and the lists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(AppThemePreset.iamLight));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranHomeTitle), findsOneWidget);
    expect(find.text(bn.quranStartHere), findsOneWidget);
    expect(find.text(bn.quranStartNow), findsOneWidget);
    expect(find.text(bn.quranDailyRecitation), findsOneWidget);
    expect(find.text(bn.quranArrange), findsOneWidget);
    expect(find.byType(QuranSurahTile), findsWidgets);

    await tester.tap(find.text(bn.quranPagesTab).last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(QuranPagePicker),
      300,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(bn.quranGo), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows where the user stopped, in a dark theme too', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        AppThemePreset.iamDark,
        lastRead: QuranLastRead(
          ref: const QuranRef(2, 2),
          page: 2,
          at: DateTime(2026, 12, 19),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.quranWhereYouStopped), findsOneWidget);
    expect(find.text(bn.quranContinueReading), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // The listening card (audio UI Scene 01) sits above the lists now.
    await tester.scrollUntilVisible(
      find.text(bn.quranReadingNow),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text(bn.quranReadingNow), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
