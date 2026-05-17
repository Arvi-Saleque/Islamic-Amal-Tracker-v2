import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import 'calendar_stats_repository.dart';
import 'day_detail_repository.dart';
import 'stats_repository.dart';

final dayDetailRepositoryProvider = Provider<DayDetailRepository>((ref) {
  return DayDetailRepository(database: ref.watch(appDatabaseProvider));
});

final calendarStatsRepositoryProvider = Provider<CalendarStatsRepository>((
  ref,
) {
  return CalendarStatsRepository(
    dayDetailRepository: ref.watch(dayDetailRepositoryProvider),
  );
});

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  return StatsRepository(
    calendarStatsRepository: ref.watch(calendarStatsRepositoryProvider),
  );
});
