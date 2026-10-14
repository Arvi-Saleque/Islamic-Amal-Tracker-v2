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

/// Marks pending prayer parts as missed once their valid time is over.
///
/// Runs for the selected day and, when that day is today, also for
/// yesterday — Isha and Witr stay valid until today's Fajr, so yesterday's
/// night can only be settled after the date has already changed. Repository
/// updates are idempotent, so multiple consumers can safely share this
/// provider.
final prayerElapsedPendingSyncProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  final prayerDate = AppDateUtils.dateOnly(date);
  final now = ref.watch(minuteTickerProvider);
  await ref.watch(prayerLogsForDateBootstrapProvider(prayerDate).future);

  final timesResult = await ref.watch(prayerTimesProvider(prayerDate).future);
  if (timesResult == null) return;

  final tomorrow = DateTime(
    prayerDate.year,
    prayerDate.month,
    prayerDate.day + 1,
  );
  // Calculated on the device, so tomorrow's times are always available and
  // Isha can be settled at the next Fajr.
  final tomorrowResult = await ref.watch(prayerTimesProvider(tomorrow).future);

  final repository = ref.watch(prayerRepositoryProvider);
  await repository.markElapsedPendingPrayerPartsMissed(
    date: prayerDate,
    times: timesResult.times,
    tomorrowTimes: tomorrowResult?.times,
    now: now,
  );

  if (prayerDate == AppDateUtils.dateOnly(now)) {
    final yesterday = DateTime(
      prayerDate.year,
      prayerDate.month,
      prayerDate.day - 1,
    );
    final yesterdayResult = await ref.watch(
      prayerTimesProvider(yesterday).future,
    );
    if (yesterdayResult != null) {
      await repository.markElapsedPendingPrayerPartsMissed(
        date: yesterday,
        times: yesterdayResult.times,
        tomorrowTimes: timesResult.times,
        now: now,
      );
    }
  }
});
