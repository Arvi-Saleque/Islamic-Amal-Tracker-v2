import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/data/journey_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_engine.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_stats.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/journey_home_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/journey_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/journey_session_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/journey_setup_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import '../quran/quran_fixture.dart';

/// J5: the journey's real screens (home card, setup, session, its page)
/// and the streak / 30-day helpers behind them.
void main() {
  final data = fixtureQuran();

  JourneyState journey(DateTime created) => newJourney(
    data: data,
    id: 'j1',
    accountId: 'a',
    scope: JourneyScope.wholeQuran,
    minutes: 1,
    mode: JourneyMode.read,
    now: created,
  );

  JourneyDay day(String key, int seconds) =>
      JourneyDay(dayKey: key, goalSeconds: 60, readSeconds: seconds);

  group('stats', () {
    final today = DateTime(2026, 12, 24, 9);
    final base = journey(DateTime(2026, 12, 15)).copyWith(
      days: {
        '2026-12-18': day('2026-12-18', 60),
        '2026-12-19': day('2026-12-19', 90),
        '2026-12-20': day('2026-12-20', 20),
        '2026-12-21': day('2026-12-21', 60),
        '2026-12-22': day('2026-12-22', 60),
      },
      pauses: const [JourneyPause('2026-12-23', '2026-12-24')],
    );

    test('a break day neither breaks nor adds; open today waits', () {
      expect(journeyStreak(base, today), 2);
    });

    test('today counts once its target is met', () {
      final done = base.copyWith(
        days: {...base.days, '2026-12-24': day('2026-12-24', 60)},
      );
      expect(journeyStreak(done, today), 3);
    });

    test('a day with some time but not the target ends the streak', () {
      final s = base.copyWith(pauses: const []);
      expect(journeyStreak(s, today), 0);
    });

    test('the 30-day strip: done, some, break, nothing', () {
      final days = journeyRecentDays(base, today);
      expect(days, hasLength(30));
      expect(days.last.dayKey, '2026-12-24');
      final look = {for (final d in days) d.dayKey: d.look};
      expect(look['2026-12-22'], JourneyDayLook.done);
      expect(look['2026-12-20'], JourneyDayLook.partial);
      expect(look['2026-12-23'], JourneyDayLook.paused);
      expect(look['2026-12-24'], JourneyDayLook.empty);
      expect(journeyTotalSeconds(base), 290);
    });
  });

  Widget app(
    Widget home, {
    MemoryJourneyKeyValue? kv,
    AppThemePreset theme = AppThemePreset.iamLight,
  }) => ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => fixtureQuran()),
      journeyStoreProvider.overrideWith(
        (ref) => JourneyStore(
          kv ?? MemoryJourneyKeyValue(),
          accountId: () async => 'a',
        ),
      ),
      journeyTranslationLookupProvider.overrideWithValue(null),
      quranReaderPrefsProvider.overrideWith(
        (ref) => Stream.value(const QuranReaderPrefs()),
      ),
      arabicFontSettingsProvider.overrideWith(
        (ref) => Stream.value(ArabicFontSettings.defaults),
      ),
      quranShownTranslationsProvider.overrideWithValue(const []),
      quranLastReadProvider.overrideWith((ref) => Stream.value(null)),
    ],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(theme),
      home: home,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('home card offers a journey, setup skips to a good one', (
    tester,
  ) async {
    final kv = MemoryJourneyKeyValue();
    await tester.pumpWidget(
      app(
        const Scaffold(
          body: Padding(padding: EdgeInsets.all(16), child: JourneyHomeCard()),
        ),
        kv: kv,
      ),
    );
    await settle(tester);
    expect(find.text('Daily Quran Journey'), findsOneWidget);
    expect(find.text("Let's start"), findsOneWidget);

    await tester.tap(find.text("Let's start"));
    await settle(tester);
    expect(find.text('What will you read?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('journey-setup-skip')));
    await settle(tester);
    expect(find.text('When should I remind you?'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('journey-setup-summary')),
      200,
      scrollable: find.byType(Scrollable).last,
    );

    await tester.tap(find.byKey(const Key('journey-setup-later')));
    await settle(tester);
    expect(find.text("Let's start"), findsNothing);
    expect(find.byKey(const Key('journey-home-read')), findsOneWidget);
    expect(find.text("Today's 3 min"), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(JourneyHomeCard)),
    );
    final j = container.read(journeyControllerProvider).journey!;
    expect(j.config.mode, JourneyMode.listenAlong);
    expect(j.config.dailySeconds, 180);
    expect(j.config.reminder.enabled, isTrue);
    expect(j.config.reminder.prayer, 'fajr');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('setup steps: surah-free, minutes, mode', (tester) async {
    await tester.pumpWidget(app(const JourneySetupScreen()));
    await settle(tester);
    await tester.tap(find.byKey(const Key('journey-setup-next')));
    await settle(tester);
    expect(find.text('How long each day?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('journey-minutes-5')));
    await settle(tester);
    expect(find.textContaining('5 min ≈ about'), findsOneWidget);
    await tester.tap(find.byKey(const Key('journey-setup-next')));
    await settle(tester);
    expect(find.text('Suggested'), findsOneWidget);
    await tester.tap(find.byKey(const Key('journey-mode-read')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('journey-setup-next')));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.textContaining('5 min, Read'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a reading session: next ayah, stop, the summary', (
    tester,
  ) async {
    final kv = MemoryJourneyKeyValue();
    final store = JourneyStore(kv, accountId: () async => 'a');
    await tester.runAsync(
      () =>
          store.save(journey(DateTime.now().subtract(const Duration(days: 2)))),
    );
    await tester.pumpWidget(app(const JourneySessionScreen(), kv: kv));
    await settle(tester);
    expect(find.byKey(const Key('journey-session-ayah')), findsOneWidget);
    expect(find.text('Al-Fatihah · ayah 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('journey-session-next')));
    await settle(tester);
    expect(find.text('Al-Fatihah · ayah 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('journey-session-stop')));
    await settle(tester);
    expect(find.byKey(const Key('journey-session-end')), findsOneWidget);
    expect(find.text('Alhamdulillah'), findsOneWidget);
    expect(find.text('2 ayahs'), findsOneWidget);
    expect(find.textContaining('Tomorrow from'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final theme in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('journey page fits a small phone (${theme.name})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final kv = MemoryJourneyKeyValue();
      final store = JourneyStore(kv, accountId: () async => 'a');
      await tester.runAsync(
        () => store.save(
          journey(DateTime.now().subtract(const Duration(days: 3))),
        ),
      );
      await tester.pumpWidget(app(const JourneyScreen(), kv: kv, theme: theme));
      await settle(tester);
      expect(find.byKey(const Key('journey-home-card')), findsOneWidget);
      expect(find.byKey(const Key('journey-stat-streak')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('journey-setting-delete')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('journey-setting-reminder')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
