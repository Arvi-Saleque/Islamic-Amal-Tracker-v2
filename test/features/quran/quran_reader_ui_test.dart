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
    testWidgets('reader bars and a tapped ayah\'s buttons ($preset)', (
      tester,
    ) async {
      await _open(tester, preset);
      final bn = await AppLocalizations.delegate.load(const Locale('bn'));
      final context = tester.element(find.byType(QuranReaderScreen));

      expect(find.text(context.surahName(2)), findsWidgets);
      expect(find.byType(QuranSurahHeader), findsOneWidget);
      expect(find.byType(AyahNumberBadge), findsWidgets);
      expect(find.text(bn.quranKeep), findsNothing);

      await tester.tap(find.byType(QuranAyahText).first);
      await tester.pumpAndSettle();
      expect(find.text(bn.quranKeep), findsOneWidget);
      expect(find.byTooltip(bn.quranPicture), findsOneWidget);

      await tester.tap(find.byType(QuranAyahText).first);
      await tester.pumpAndSettle();
      expect(find.text(bn.quranKeep), findsNothing);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }
}
