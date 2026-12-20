import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_l10n.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_ayah_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_reader_parts.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// Saving where the user is needs the database; the reader's look does not.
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

Future<void> _open(WidgetTester tester, AppThemePreset preset) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final data = fixtureQuran();
  await tester.pumpWidget(
    ProviderScope(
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
      ],
      child: MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(preset),
        home: const QuranReaderScreen(start: QuranRef(2, 1)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
}

void main() {
  for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('reader opening, ayah row, menu and bars ($preset)', (
      tester,
    ) async {
      await _open(tester, preset);
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      final context = tester.element(find.byType(QuranReaderScreen));

      // Screen 01: the surah's opening, numbers, the light row per ayah.
      expect(find.text(context.surahName(2)), findsWidgets);
      expect(find.byType(QuranSurahIntro), findsOneWidget);
      expect(find.byType(AyahNumberBadge), findsWidgets);
      expect(find.byType(QuranAyahFooter), findsWidgets);
      expect(find.text(bn.quranTafsir), findsWidgets);
      expect(find.byType(QuranAyahNavBar), findsOneWidget);
      expect(
        find.text(bn.quranAyahOfTotal(context.qn(1), context.qn(4))),
        findsOneWidget,
      );

      // Screen 05: the ayah's menu.
      await tester.tap(
        find.byIcon(Icons.more_horiz_rounded).hitTestable().first,
      );
      await tester.pumpAndSettle();
      expect(find.text(bn.quranMakeImage), findsOneWidget);
      expect(find.text(bn.quranWordByWordMode), findsOneWidget);
      expect(find.text(bn.quranReadTafsir), findsOneWidget);
      expect(find.text(bn.quranOtherTranslations), findsOneWidget);
      await tester.tap(find.byTooltip(bn.close));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranMakeImage), findsNothing);

      // Screen 02: a tap on an empty space hides the bars, another brings
      // them back; the text does not move.
      final before = tester.getTopLeft(find.byType(QuranSurahIntro));
      final next = find.byTooltip(bn.quranNextAyah);
      expect(next.hitTestable(), findsOneWidget);
      await tester.tap(find.byType(QuranSurahIntro));
      await tester.pumpAndSettle();
      expect(next.hitTestable(), findsNothing);
      expect(tester.getTopLeft(find.byType(QuranSurahIntro)), before);
      await tester.tap(find.byType(QuranSurahIntro));
      await tester.pumpAndSettle();
      expect(next.hitTestable(), findsOneWidget);

      // The next-ayah button moves on one ayah.
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(
        find.text(bn.quranAyahOfTotal(context.qn(2), context.qn(4))),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }
}
