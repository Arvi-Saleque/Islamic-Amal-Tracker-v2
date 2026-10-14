import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_cache.dart';

void main() {
  test('clears rows left by the old AlAdhan cache', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await database
        .into(database.prayerTimeCaches)
        .insert(
          PrayerTimeCachesCompanion.insert(
            date: DateTime(2026, 10, 14),
            latitude: 23.8103,
            longitude: 90.4125,
            calculationMethod: 'karachi',
            madhab: 'hanafi',
            highLatitudeRule: 'angleBased',
            timezone: 'Asia/Dhaka',
            methodName: 'Karachi',
            fajr: '04:40',
            sunrise: '05:55',
            dhuhr: '11:44',
            asr: '15:56',
            maghrib: '17:33',
            isha: '18:49',
          ),
        );

    expect(await clearLegacyPrayerTimeCache(database), 1);
    expect(await database.select(database.prayerTimeCaches).get(), isEmpty);
    // Running again on an empty table is a harmless no-op.
    expect(await clearLegacyPrayerTimeCache(database), 0);
  });

  test('reads the cached zone of the saved location only', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    Future<void> insert(double lat, double lng, String zone, int day) {
      return database
          .into(database.prayerTimeCaches)
          .insert(
            PrayerTimeCachesCompanion.insert(
              date: DateTime(2026, 10, day),
              latitude: lat,
              longitude: lng,
              calculationMethod: 'karachi',
              madhab: 'hanafi',
              highLatitudeRule: 'angleBased',
              timezone: zone,
              methodName: 'Karachi',
              fajr: '04:40',
              sunrise: '05:55',
              dhuhr: '11:44',
              asr: '15:56',
              maghrib: '17:33',
              isha: '18:49',
            ),
          );
    }

    await insert(23.8103, 90.4125, 'Asia/Dhaka', 14);
    await insert(40.7128, -74.006, 'America/New_York', 15);
    await insert(51.5, -0.12, 'Not/AZone', 16);

    expect(
      await legacyPrayerTimeZone(
        database,
        latitude: 23.8103,
        longitude: 90.4125,
      ),
      'Asia/Dhaka',
    );
    expect(
      await legacyPrayerTimeZone(database, latitude: 51.5, longitude: -0.12),
      isNull,
      reason: 'unknown zone names are ignored',
    );
    expect(
      await legacyPrayerTimeZone(database, latitude: 1, longitude: 2),
      isNull,
      reason: 'rows of another location are ignored',
    );
  });
}
