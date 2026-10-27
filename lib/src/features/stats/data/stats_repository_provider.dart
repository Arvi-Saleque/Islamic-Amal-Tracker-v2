import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import 'calendar_stats_repository.dart';
import 'day_detail_repository.dart';
import 'period_stats_repository.dart';
import 'stats_snapshot_backfill_service.dart';

final dayDetailRepositoryProvider = Provider<DayDetailRepository>((ref) {
  return DayDetailRepository(ref.watch(appDatabaseProvider));
});

final calendarStatsRepositoryProvider = Provider<CalendarStatsRepository>((
  ref,
) {
  return CalendarStatsRepository(ref.watch(appDatabaseProvider));
});

final periodStatsRepositoryProvider = Provider<PeriodStatsRepository>((ref) {
  return PeriodStatsRepository(
    calendarStatsRepository: ref.watch(calendarStatsRepositoryProvider),
    dayDetailRepository: ref.watch(dayDetailRepositoryProvider),
  );
});

/// Same streak as the Stats screen (overall progress, 85% a day).
final currentStreakProvider = StreamProvider.autoDispose<int>((ref) {
  return ref
      .watch(periodStatsRepositoryProvider)
      .watchCurrentStreak(DateTime.now());
});

final statsSnapshotBackfillServiceProvider =
    Provider<StatsSnapshotBackfillService>((ref) {
      return StatsSnapshotBackfillService(ref.watch(appDatabaseProvider));
    });

final statsSnapshotBackfillProvider = FutureProvider<void>((ref) async {
  ref.keepAlive();
  await ref.watch(databaseSeedProvider.future);
  await ref
      .watch(statsSnapshotBackfillServiceProvider)
      .backfillMissingSnapshots();
});
