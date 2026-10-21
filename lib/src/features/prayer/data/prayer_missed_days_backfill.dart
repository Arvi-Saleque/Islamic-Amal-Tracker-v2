import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../shared/providers/minute_ticker_provider.dart';
import 'prayer_repository.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_models.dart';
import 'prayer_time_service.dart';

/// At most this many unopened days are filled in at once. It protects
/// against a wrong device clock (e.g. set years ahead) silently creating —
/// and syncing — hundreds of missed prayers.
const int maxPrayerBackfillDays = 90;

/// Days the app was not opened still count: every prayer of such a day is
/// marked missed (qaza), exactly as if the user had opened the app that day
/// and left everything unmarked.
///
/// Fills the gap from the last day that has prayer logs up to yesterday.
/// That last day is included: the app may have been opened in its morning
/// only, so its later prayers were never checked. Running again is safe
/// because the repository updates are idempotent, and the live check
/// (`prayerElapsedPendingSyncProvider`) covers today.
/// New users with no earlier logs get nothing back-filled.
///
/// Returns the number of days that were filled in (the last logged day,
/// which already had logs, is not counted).
Future<int> backfillMissedPrayerDays({
  required PrayerRepository repository,
  required PrayerTimeSettings settings,
  required DateTime now,
  required PrayerTimesCalculator calculateTimes,
  bool jumuahTrackingEnabled = false,
  int maxDays = maxPrayerBackfillDays,
}) async {
  if (!settings.hasLocation) return 0;

  final today = DateTime(now.year, now.month, now.day);
  final lastLogged = await repository.latestPrayerLogDateBefore(today);
  if (lastLogged == null) return 0;

  final lastLoggedDay = DateTime(
    lastLogged.year,
    lastLogged.month,
    lastLogged.day,
  );
  var start = lastLoggedDay;
  final earliestAllowed = DateTime(
    today.year,
    today.month,
    today.day - maxDays,
  );
  if (start.isBefore(earliestAllowed)) start = earliestAllowed;

  var filled = 0;
  for (
    var day = start;
    day.isBefore(today);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    await repository.ensurePrayerLogsForDate(
      day,
      jumuahTrackingEnabled: jumuahTrackingEnabled,
    );
    await repository.markElapsedPendingPrayerPartsMissed(
      date: day,
      times: calculateTimes(settings, day),
      tomorrowTimes: calculateTimes(
        settings,
        DateTime(day.year, day.month, day.day + 1),
      ),
      now: now,
    );
    if (day != lastLoggedDay) filled++;
  }
  return filled;
}

/// Runs [backfillMissedPrayerDays] on app start and again whenever the
/// calendar day changes while the app is running.
final prayerMissedDaysBackfillProvider = FutureProvider<int>((ref) async {
  // Re-run only when the date changes, not every minute.
  ref.watch(
    minuteTickerProvider.select(
      (now) => DateTime(now.year, now.month, now.day),
    ),
  );
  try {
    await ref.watch(databaseSeedProvider.future);
    final settings = await ref.watch(prayerTimeSettingsProvider.future);
    final jumuah = await ref.watch(jumuahTrackingEnabledProvider.future);
    final filled = await backfillMissedPrayerDays(
      repository: ref.read(prayerRepositoryProvider),
      settings: settings,
      now: DateTime.now(),
      calculateTimes: calculatePrayerTimes,
      jumuahTrackingEnabled: jumuah,
    );
    if (filled > 0) {
      debugPrint('Marked prayers missed for $filled unopened day(s).');
    }
    return filled;
  } catch (error, stackTrace) {
    debugPrint('Missed prayer backfill failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    return 0;
  }
});
