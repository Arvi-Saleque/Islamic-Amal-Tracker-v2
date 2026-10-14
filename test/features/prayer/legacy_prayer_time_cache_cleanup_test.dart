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
}
