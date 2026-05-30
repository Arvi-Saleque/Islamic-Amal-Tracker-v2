import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_dashboard_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/widgets/home_continue_today_card.dart';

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
}

Widget _testApp({
  required AsyncValue<HomePrayerSummary> prayer,
  required AsyncValue<HomeAmalSummary> amal,
  required AsyncValue<HomeDhikrSummary> dhikr,
}) {
  return ProviderScope(
    overrides: [
      homePrayerSummaryProvider.overrideWithValue(prayer),
      homeAmalSummaryProvider.overrideWithValue(amal),
      homeDhikrSummaryProvider.overrideWithValue(dhikr),
    ],
    child: MaterialApp(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: HomeContinueTodayCard()),
    ),
  );
}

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
