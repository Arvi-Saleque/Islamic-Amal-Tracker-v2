import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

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

/// Runs [clearLegacyPrayerTimeCache] once per app start.
final legacyPrayerTimeCacheCleanupProvider = FutureProvider<void>((ref) async {
  try {
    final removed = await clearLegacyPrayerTimeCache(
      ref.watch(appDatabaseProvider),
    );
    if (removed > 0) {
      debugPrint('Removed $removed legacy prayer time cache rows.');
    }
  } catch (error) {
    debugPrint('Legacy prayer time cache cleanup failed: $error');
  }
});
