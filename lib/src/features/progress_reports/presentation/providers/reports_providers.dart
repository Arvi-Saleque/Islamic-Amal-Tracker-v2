import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../prayer/data/prayer_repository.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../data/reports_repository.dart';

import '../../../home/presentation/providers/today_dashboard_providers.dart';

final reportsBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        DateTime.now(),
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final reportsSummaryProvider = FutureProvider<ReportsSummary>((ref) async {
  await ref.watch(reportsBootstrapProvider.future);

  // Watch today's tracker item and log streams reactively
  // to trigger automatic reloads whenever changes occur in the database.
  ref.watch(todayPrayerLogsProvider);
  ref.watch(todayAmalItemsProvider);
  ref.watch(todayAmalLogsProvider);
  ref.watch(todayDhikrItemsProvider);
  ref.watch(todayDhikrLogsProvider);
  ref.watch(todayReadingItemsProvider);
  ref.watch(todayReadingLogsProvider);
  ref.watch(todayReflectionItemsProvider);
  ref.watch(todayReflectionLogsProvider);

  return ref.watch(reportsRepositoryProvider).loadSummary(DateTime.now());
});
