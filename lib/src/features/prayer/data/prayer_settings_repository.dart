import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

const _jumuahTrackingEnabledKey = 'prayer.jumuah_tracking_enabled';

final prayerSettingsRepositoryProvider = Provider<PrayerSettingsRepository>((
  ref,
) {
  return PrayerSettingsRepository(database: ref.watch(appDatabaseProvider));
});

final jumuahTrackingEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(prayerSettingsRepositoryProvider)
      .watchJumuahTrackingEnabled();
});

class PrayerSettingsRepository {
  PrayerSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Stream<bool> watchJumuahTrackingEnabled() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(_jumuahTrackingEnabledKey));

    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<bool> getJumuahTrackingEnabled() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(_jumuahTrackingEnabledKey));
    final setting = await query.getSingleOrNull();

    return setting?.value == 'true';
  }

  Future<void> setJumuahTrackingEnabled(bool enabled) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: _jumuahTrackingEnabledKey,
            value: enabled ? 'true' : 'false',
            updatedAt: DateTime.now(),
          ),
        );
  }
}
