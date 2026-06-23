import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/providers/minute_ticker_provider.dart';
import 'prayer_repository.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_service.dart';

final prayerLogsForDateBootstrapProvider =
    FutureProvider.family<void, DateTime>((ref, date) async {
      final prayerDate = AppDateUtils.dateOnly(date);
      await ref.watch(databaseSeedProvider.future);
      final jumuahTrackingEnabled = await ref.watch(
        jumuahTrackingEnabledProvider.future,
      );
      await ref
          .watch(prayerRepositoryProvider)
          .ensurePrayerLogsForDate(
            prayerDate,
            jumuahTrackingEnabled: jumuahTrackingEnabled,
          );
    });

/// Marks elapsed pending prayer parts for a selected day exactly once per
/// dependency change. Repository updates are idempotent, so multiple consumers
/// can safely share this provider.
final prayerElapsedPendingSyncProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  final prayerDate = AppDateUtils.dateOnly(date);
  final now = ref.watch(minuteTickerProvider);
  await ref.watch(prayerLogsForDateBootstrapProvider(prayerDate).future);

  final timesResult = await ref.watch(prayerTimesProvider(prayerDate).future);
  if (timesResult == null) return;

  final tomorrow = prayerDate.add(const Duration(days: 1));
  final tomorrowResult = await ref.watch(prayerTimesProvider(tomorrow).future);
  final tomorrowTimes = tomorrowResult?.times;

  await ref
      .watch(prayerRepositoryProvider)
      .markElapsedPendingPrayerPartsMissed(
        date: prayerDate,
        times: timesResult.times,
        tomorrowTimes: tomorrowTimes,
        now: now,
      );
});
