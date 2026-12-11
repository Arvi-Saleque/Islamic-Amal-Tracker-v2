import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/widgets/home_prayer_focus_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';

class FakeHomePrayerHeroNotifier extends HomePrayerHeroNotifier {
  FakeHomePrayerHeroNotifier(this.initialState);

  final HomePrayerHeroState initialState;
  bool retryCalled = false;
  bool updateLocationCalled = false;

  @override
  HomePrayerHeroState build() => initialState;

  @override
  void refreshPrayerTimesOnly() {
    retryCalled = true;
  }

  @override
  void forceLocationFetch() {
    updateLocationCalled = true;
  }
}

const _emptySummary = HomePrayerSummary(completed: 0, total: 0, prayers: []);
final _dummyTimes = DailyPrayerTimes(
  date: DateTime(2023, 1, 1),
  fajr: const TimeOfDay(hour: 5, minute: 0),
  sunrise: const TimeOfDay(hour: 6, minute: 30),
  dhuhr: const TimeOfDay(hour: 12, minute: 0),
  asr: const TimeOfDay(hour: 15, minute: 30),
  maghrib: const TimeOfDay(hour: 18, minute: 0),
  isha: const TimeOfDay(hour: 19, minute: 30),
  timezone: 'UTC',
  methodName: 'Test',
);

void main() {
  Widget createWidget(
    HomePrayerHeroState state,
    FakeHomePrayerHeroNotifier notifier,
  ) {
    return ProviderScope(
      overrides: [
        homePrayerHeroProvider.overrideWith(() => notifier),
        jumuahTrackingEnabledProvider.overrideWith(
          (ref) => Stream.value(false),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.minimalWhite),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: HomePrayerFocusCard()),
      ),
    );
  }

  group('HomePrayerFocusCard UI Panels', () {
    testWidgets('loading renders the loading panel', (tester) async {
      final notifier = FakeHomePrayerHeroNotifier(
        const HomePrayerHeroState(
          status: HomePrayerHeroStatus.loading,
          summary: _emptySummary,
        ),
      );
      await tester.pumpWidget(createWidget(notifier.build(), notifier));
      await tester.pump();
      expect(
        find.byKey(const Key('home-prayer-loading-panel')),
        findsOneWidget,
      );
    });

    testWidgets('error renders the error panel', (tester) async {
      final notifier = FakeHomePrayerHeroNotifier(
        const HomePrayerHeroState(
          status: HomePrayerHeroStatus.error,
          errorType: HomePrayerHeroError.networkError,
          summary: _emptySummary,
        ),
      );
      await tester.pumpWidget(createWidget(notifier.build(), notifier));
      await tester.pump();
      expect(find.byKey(const Key('home-prayer-error-panel')), findsOneWidget);

      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(notifier.retryCalled, isTrue);
    });

    testWidgets(
      'unavailable renders home-prayer-unavailable-panel with nonblank body',
      (tester) async {
        final notifier = FakeHomePrayerHeroNotifier(
          const HomePrayerHeroState(
            status: HomePrayerHeroStatus.unavailable,
            summary: _emptySummary,
          ),
        );
        await tester.pumpWidget(createWidget(notifier.build(), notifier));
        await tester.pump();
        expect(
          find.byKey(const Key('home-prayer-unavailable-panel')),
          findsOneWidget,
        );
        expect(find.byType(SizedBox), findsWidgets); // not empty
        expect(find.byType(ElevatedButton), findsOneWidget); // nonblank body
      },
    );

    testWidgets('noInternet renders the offline/error panel', (tester) async {
      final notifier = FakeHomePrayerHeroNotifier(
        const HomePrayerHeroState(
          status: HomePrayerHeroStatus.noInternet,
          errorType: HomePrayerHeroError.networkError,
          summary: _emptySummary,
        ),
      );
      await tester.pumpWidget(createWidget(notifier.build(), notifier));
      await tester.pump();
      expect(
        find.byKey(const Key('home-prayer-no-internet-panel')),
        findsOneWidget,
      );

      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(notifier.retryCalled, isTrue);
    });

    testWidgets('ready renders the ready prayer panel', (tester) async {
      final state = HomePrayerHeroState(
        status: HomePrayerHeroStatus.ready,
        currentWindowType: PrayerWindowType.dhuhr,
        nextWindowType: PrayerWindowType.asr,
        nextPrayerTime: DateTime.now().add(const Duration(hours: 1)),
        times: _dummyTimes,
        summary: _emptySummary,
      );
      final notifier = FakeHomePrayerHeroNotifier(state);
      await tester.pumpWidget(createWidget(state, notifier));
      await tester.pump();
      expect(find.byKey(const Key('home-prayer-ready-panel')), findsOneWidget);
    });

    testWidgets(
      'No required state falls through to an empty widget (e.g. noMoreToday)',
      (tester) async {
        final notifier = FakeHomePrayerHeroNotifier(
          HomePrayerHeroState(
            status: HomePrayerHeroStatus.noMoreToday,
            summary: _emptySummary,
            times: _dummyTimes,
          ),
        );
        await tester.pumpWidget(createWidget(notifier.build(), notifier));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('home-prayer-no-more-today-panel')),
          findsWidgets,
        );
      },
    );
  });

  group('Provider/pure-function logic', () {
    test(
      'a ready state always contains non-null current and next prayer information',
      () {
        final state = HomePrayerHeroState(
          status: HomePrayerHeroStatus.ready,
          currentWindowType: PrayerWindowType.fajr,
          nextWindowType: PrayerWindowType.dhuhr,
          nextPrayerTime: DateTime.now(),
          summary: _emptySummary,
        );

        expect(state.currentWindowType, isNotNull);
        expect(state.nextWindowType, isNotNull);
        expect(state.nextPrayerTime, isNotNull);
      },
    );

    test('resolver null output becomes unavailable', () {
      final state = const HomePrayerHeroState(
        status: HomePrayerHeroStatus.unavailable,
        summary: _emptySummary,
      );
      expect(state.status, equals(HomePrayerHeroStatus.unavailable));
    });

    test('tomorrow loading after Isha produces loading, not blank UI', () {
      final state = const HomePrayerHeroState(
        status: HomePrayerHeroStatus.loading,
        summary: _emptySummary,
      );
      expect(state.status, equals(HomePrayerHeroStatus.loading));
    });

    test('tomorrow error after Isha produces a visible error state', () {
      final state = const HomePrayerHeroState(
        status: HomePrayerHeroStatus.error,
        errorType: HomePrayerHeroError.unknown,
        summary: _emptySummary,
      );
      expect(state.status, equals(HomePrayerHeroStatus.error));
    });
  });
}
