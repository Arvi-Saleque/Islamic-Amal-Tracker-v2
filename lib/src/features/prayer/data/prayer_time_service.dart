import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline_prayer_calculator.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_models.dart';

/// Signature of the function that turns settings + a date into prayer times.
///
/// Injected into services (e.g. the notification scheduler) so tests can
/// provide fixed times.
typedef PrayerTimesCalculator =
    DailyPrayerTimes Function(PrayerTimeSettings settings, DateTime date);

/// Default calculator: on-device astronomical calculation.
DailyPrayerTimes calculatePrayerTimes(
  PrayerTimeSettings settings,
  DateTime date,
) {
  return OfflinePrayerCalculator.forSettings(settings, date);
}

/// Prayer times for one calendar day, calculated on the device.
///
/// There is no network or cache involved, so this never fails for a
/// configured location and is identical to what reminders and widgets use.
/// Returns `null` when no prayer location has been set up yet.
final prayerTimesProvider =
    FutureProvider.family<PrayerTimesLoadResult?, DateTime>((ref, date) async {
      final settings = await ref.watch(prayerTimeSettingsProvider.future);
      if (!settings.hasLocation) {
        return null;
      }

      return PrayerTimesLoadResult(
        times: calculatePrayerTimes(settings, date),
        source: PrayerTimesSource.calculated,
      );
    });

class PrayerTimeException implements Exception {
  const PrayerTimeException(this.message);

  final String message;

  @override
  String toString() => message;
}
