import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../prayer/data/prayer_repository.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../data/reports_repository.dart';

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
  return ref.watch(reportsRepositoryProvider).loadSummary(DateTime.now());
});
