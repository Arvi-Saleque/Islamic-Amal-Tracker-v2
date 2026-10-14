import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import 'prayer_settings_repository.dart';
import 'prayer_time_zone.dart';

/// Prayer times used to be downloaded from AlAdhan and cached in the
/// `prayer_time_caches` table. They are calculated on the device now, so that
/// table is no longer read or written. This one-shot cleanup frees the space
/// the old rows take; it is a no-op once the table is empty.
///
/// The table definition itself is kept so the database schema (and its
/// migrations) stay unchanged.
Future<int> clearLegacyPrayerTimeCache(AppDatabase database) {
  return database.delete(database.prayerTimeCaches).go();
}

/// The location timezone the old cache recorded for [latitude]/[longitude]
/// (up to v2.0.2 it was stored only there), or `null` when there is none.
Future<String?> legacyPrayerTimeZone(
  AppDatabase database, {
  required double latitude,
  required double longitude,
}) async {
  final table = database.prayerTimeCaches;
  final row =
      await (database.select(table)
            ..where(
              (row) =>
                  row.latitude.equals(latitude) &
                  row.longitude.equals(longitude),
            )
            ..orderBy([(row) => OrderingTerm.desc(row.date)])
            ..limit(1))
          .getSingleOrNull();
  final zone = row?.timezone.trim();
  return isKnownPrayerTimeZone(zone) ? zone : null;
}

/// Runs once per app start: keeps the location timezone of users upgrading
/// from the cache-based versions, then clears the legacy rows.
final legacyPrayerTimeCacheCleanupProvider = FutureProvider<void>((ref) async {
  final database = ref.watch(appDatabaseProvider);
  try {
    final settingsRepository = ref.read(prayerSettingsRepositoryProvider);
    final settings = await settingsRepository.getPrayerTimeSettings();
    if (settings.hasLocation && settings.timezone == null) {
      final zone = await legacyPrayerTimeZone(
        database,
        latitude: settings.latitude!,
        longitude: settings.longitude!,
      );
      if (zone != null) await settingsRepository.savePrayerTimeZone(zone);
    }
  } catch (error) {
    debugPrint('Legacy prayer timezone migration failed: $error');
  }
  try {
    final removed = await clearLegacyPrayerTimeCache(database);
    if (removed > 0) {
      debugPrint('Removed $removed legacy prayer time cache rows.');
    }
  } catch (error) {
    debugPrint('Legacy prayer time cache cleanup failed: $error');
  }
});
