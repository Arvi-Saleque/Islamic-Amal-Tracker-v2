import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/data/journey_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_reminder_sync.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/journey_engine_lab_section.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/quran_journey_lab_screen.dart';

import '../quran/quran_fixture.dart';

/// The developer page's journey part drives the real controller.
void main() {
  testWidgets('create, start, next, finish from the developer page', (
    tester,
  ) async {
    final kv = MemoryJourneyKeyValue();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => fixtureQuran()),
          journeyStoreProvider.overrideWith(
            (ref) => JourneyStore(kv, accountId: () async => 'a'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: const Scaffold(
            body: SingleChildScrollView(child: JourneyEngineLabSection()),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(find.text('no journey'), findsOneWidget);

    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }

    await tap('read');
    await tap('Create journey');
    expect(find.textContaining('position 1:1'), findsOneWidget);
    await tap('Start');
    expect(find.textContaining('session running'), findsOneWidget);
    await tap('Next ›');
    await tap('Finish');
    expect(find.textContaining('position 1:2'), findsOneWidget);
    expect(kv.values[quranJourneyKey], isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the whole developer page builds', (tester) async {
    final kv = MemoryJourneyKeyValue();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => fixtureQuran()),
          journeyStoreProvider.overrideWith(
            (ref) => JourneyStore(kv, accountId: () async => 'a'),
          ),
          journeyTranslationLookupProvider.overrideWithValue(null),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs()),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          quranShownTranslationsProvider.overrideWithValue(const []),
          journeyReminderPlanProvider.overrideWith(
            (ref) async => const JourneyReminderSchedule([], {}),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.iamDark),
          home: const QuranJourneyLabScreen(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    expect(find.text('J1 · journey engine'), findsOneWidget);
    expect(find.text('J2 · smart reading'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('J3 · listening & listen-along'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('J3 · listening & listen-along'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('J4 · reminders'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('J4 · reminders'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
