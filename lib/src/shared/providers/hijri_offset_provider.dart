import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/hijri_calendar.dart';
import '../../features/prayer/data/prayer_settings_repository.dart';
import '../../features/prayer/data/prayer_time_service.dart';
import '../../features/prayer/data/prayer_time_zone.dart';
import '../../features/settings/data/settings_repository.dart';
import 'minute_ticker_provider.dart';

/// The user's Hijri adjustment in days (0 when never set).
final hijriAdjustmentProvider = StreamProvider<int>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(HijriCalendar.adjustmentSettingKey)
      .map(HijriCalendar.parseAdjustment);
});

/// The device's IANA timezone, used when no location zone was saved.
final hijriDeviceTimeZoneProvider = FutureProvider<String?>((ref) {
  return currentDeviceTimeZone();
});

/// Days to shift the Umm al-Qura date for this user: the saved location's
/// moon-sighting offset plus their own adjustment. Also updates
/// [HijriCalendar.currentOffset] for code that has no `Ref`.
final hijriOffsetProvider = Provider<int>((ref) {
  final locationZone = ref.watch(prayerTimeSettingsProvider).value?.timezone;
  final zone = (locationZone?.trim().isNotEmpty ?? false)
      ? locationZone
      : ref.watch(hijriDeviceTimeZoneProvider).value;
  final adjustment = ref.watch(hijriAdjustmentProvider).value ?? 0;
  final offset = HijriCalendar.offsetFor(
    timeZone: zone,
    adjustment: adjustment,
  );
  HijriCalendar.currentOffset = offset;
  return offset;
});

/// The civil day whose Hijri date is today's. The Islamic day starts at
/// Maghrib, so from today's Maghrib on it is tomorrow's; with no prayer
/// times (no location yet) the date changes at midnight.
DateTime hijriCivilDay(DateTime now, DateTime? todaysMaghrib) {
  final today = DateTime(now.year, now.month, now.day);
  if (todaysMaghrib == null || now.isBefore(todaysMaghrib)) return today;
  return DateTime(today.year, today.month, today.day + 1);
}

/// [hijriCivilDay] for now, at the saved location's Maghrib.
final hijriCivilDayProvider = Provider<DateTime>((ref) {
  final now = ref.watch(minuteTickerProvider);
  final today = DateTime(now.year, now.month, now.day);
  final times = ref.watch(prayerTimesProvider(today)).value?.times;
  final maghrib = times == null
      ? null
      : prayerWallClockDateTime(
          date: today,
          time: times.maghrib,
          timezone: times.timezone,
        );
  return hijriCivilDay(now, maghrib);
});

/// The same offset read straight from the settings, for background work
/// (home-widget snapshots) where the providers above may not have run.
Future<int> loadHijriOffset(SettingsRepository settings) async {
  var zone = await settings.getSettingValue(prayerTimeZoneSettingKey);
  if (zone == null || zone.trim().isEmpty) {
    zone = await currentDeviceTimeZone();
  }
  final adjustment = HijriCalendar.parseAdjustment(
    await settings.getSettingValue(HijriCalendar.adjustmentSettingKey),
  );
  final offset = HijriCalendar.offsetFor(
    timeZone: zone,
    adjustment: adjustment,
  );
  HijriCalendar.currentOffset = offset;
  return offset;
}
