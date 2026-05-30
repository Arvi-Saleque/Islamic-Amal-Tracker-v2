import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/widgets/home_continue_today_card.dart';
import 'package:islamic_amal_tracker_v2/src/shared/providers/minute_ticker_provider.dart';

void main() {
  testWidgets('shows compact loading state before all summaries are ready', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        prayer: const AsyncValue.loading(),
        amal: const AsyncValue.data(_emptyAmal),
        dhikr: const AsyncValue.data(_emptyDhikr),
      ),
    );

    expect(find.text('Preparing your next step'), findsOneWidget);
    expect(
      find.text('Checking today’s prayer, amal, and dhikr progress.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Your tracked priorities are complete'), findsNothing);
  });

  testWidgets('shows safe fallback when a summary fails to load', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        prayer: AsyncValue.error(Exception('test failure'), StackTrace.empty),
        amal: const AsyncValue.data(_emptyAmal),
        dhikr: const AsyncValue.data(_emptyDhikr),
      ),
    );

    expect(find.text('Couldn’t prepare your next step'), findsOneWidget);
    expect(
      find.text('Open the tracker sections to review today’s progress.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Your tracked priorities are complete'), findsNothing);
  });

  testWidgets('localizes built-in dhikr title in Bangla', (tester) async {
    final l10n = AppLocalizationsBn();
    await tester.pumpWidget(
      _testApp(
        prayer: const AsyncValue.data(_emptyPrayer),
        amal: const AsyncValue.data(_emptyAmal),
        dhikr: const AsyncValue.data(_activeBuiltInDhikr),
        locale: const Locale('bn'),
      ),
    );

    expect(
      find.text(l10n.homeSmartContinueDhikrTitle(l10n.presetSubhanAllah)),
      findsOneWidget,
    );
  });

  testWidgets('localizes built-in amal title in Bangla', (tester) async {
    final l10n = AppLocalizationsBn();
    await tester.pumpWidget(
      _testApp(
        prayer: const AsyncValue.data(_emptyPrayer),
        amal: const AsyncValue.data(_builtInAmal),
        dhikr: const AsyncValue.data(_emptyDhikr),
        locale: const Locale('bn'),
      ),
    );

    expect(
      find.text(l10n.homeSmartStartAmalTitle(l10n.presetUseMiswak)),
      findsOneWidget,
    );
  });

  testWidgets('keeps custom item title unchanged', (tester) async {
    final l10n = AppLocalizationsBn();
    await tester.pumpWidget(
      _testApp(
        prayer: const AsyncValue.data(_emptyPrayer),
        amal: const AsyncValue.data(_customAmal),
        dhikr: const AsyncValue.data(_emptyDhikr),
        locale: const Locale('bn'),
      ),
    );

    expect(
      find.text(l10n.homeSmartStartAmalTitle('Personal evening reflection')),
      findsOneWidget,
    );
  });

  testWidgets('opens Stats when View progress is tapped', (tester) async {
    await tester.pumpWidget(_routedTestApp());

    await tester.tap(find.text('View progress'));
    await tester.pumpAndSettle();

    expect(find.text('Stats destination'), findsOneWidget);
  });

  testWidgets('stays compact in Bangla for IAM light and dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
      await tester.pumpWidget(
        _testApp(
          prayer: const AsyncValue.data(_emptyPrayer),
          amal: const AsyncValue.data(_customAmal),
          dhikr: const AsyncValue.data(_emptyDhikr),
          locale: const Locale('bn'),
          themePreset: preset,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(InkWell)).height, lessThan(240));
    }
  });
}

Widget _testApp({
  required AsyncValue<HomePrayerSummary> prayer,
  required AsyncValue<HomeAmalSummary> amal,
  required AsyncValue<HomeDhikrSummary> dhikr,
  Locale? locale,
  AppThemePreset themePreset = AppThemePreset.iamLight,
  HomePrayerHeroState hero = _readyHero,
  DateTime? now,
}) {
  return ProviderScope(
    overrides: [
      homePrayerSummaryProvider.overrideWithValue(prayer),
      homeAmalSummaryProvider.overrideWithValue(amal),
      homeDhikrSummaryProvider.overrideWithValue(dhikr),
      homePrayerHeroProvider.overrideWith(
        () => _FixedHomePrayerHeroNotifier(hero),
      ),
      minuteTickerProvider.overrideWith(() => _FixedMinuteTicker(now ?? _now)),
    ],
    child: MaterialApp(
      theme: AppTheme.fromPreset(themePreset),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      home: const Scaffold(
        body: SingleChildScrollView(child: HomeContinueTodayCard()),
      ),
    ),
  );
}

Widget _routedTestApp() {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: SingleChildScrollView(child: HomeContinueTodayCard()),
        ),
      ),
      GoRoute(
        path: '/stats',
        builder: (_, _) => const Scaffold(body: Text('Stats destination')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      homePrayerSummaryProvider.overrideWithValue(
        const AsyncValue.data(_emptyPrayer),
      ),
      homeAmalSummaryProvider.overrideWithValue(
        const AsyncValue.data(_emptyAmal),
      ),
      homeDhikrSummaryProvider.overrideWithValue(
        const AsyncValue.data(_emptyDhikr),
      ),
      homePrayerHeroProvider.overrideWith(
        () => _FixedHomePrayerHeroNotifier(_readyHero),
      ),
      minuteTickerProvider.overrideWith(() => _FixedMinuteTicker(_now)),
    ],
    child: MaterialApp.router(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

const _emptyPrayer = HomePrayerSummary(completed: 0, total: 0, prayers: []);

final _now = DateTime(2026, 5, 16, 14);

const _readyHero = HomePrayerHeroState(
  status: HomePrayerHeroStatus.ready,
  summary: _emptyPrayer,
);

const _emptyAmal = HomeAmalSummary(
  completed: 0,
  partial: 0,
  total: 0,
  topItems: [],
  extraPendingCount: 0,
);

const _emptyDhikr = HomeDhikrSummary(
  completedCount: 0,
  totalCount: 0,
  completedItems: 0,
  totalItems: 0,
  topActiveItems: [],
);

const _activeBuiltInDhikr = HomeDhikrSummary(
  completedCount: 1,
  totalCount: 33,
  completedItems: 0,
  totalItems: 1,
  topActiveItems: [
    HomeDhikrItem(
      name: 'SubhanAllah',
      completedCount: 1,
      targetCount: 33,
      isCompleted: false,
    ),
  ],
);

const _builtInAmal = HomeAmalSummary(
  completed: 0,
  partial: 0,
  total: 1,
  topItems: [HomeAmalItem(name: 'Use miswak', isDone: false)],
  extraPendingCount: 0,
);

const _customAmal = HomeAmalSummary(
  completed: 0,
  partial: 0,
  total: 1,
  topItems: [HomeAmalItem(name: 'Personal evening reflection', isDone: false)],
  extraPendingCount: 0,
);

class _FixedHomePrayerHeroNotifier extends HomePrayerHeroNotifier {
  _FixedHomePrayerHeroNotifier(this.hero);

  final HomePrayerHeroState hero;

  @override
  HomePrayerHeroState build() => hero;
}

class _FixedMinuteTicker extends MinuteTicker {
  _FixedMinuteTicker(this.now);

  final DateTime now;

  @override
  DateTime build() => now;
}
