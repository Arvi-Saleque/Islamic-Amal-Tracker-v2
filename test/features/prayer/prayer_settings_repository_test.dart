import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';

void main() {
  late AppDatabase database;
  late PrayerSettingsRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = PrayerSettingsRepository(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  test('saves and reads prayer time settings', () async {
    await repository.savePrayerTimeSettings(
      const PrayerTimeSettings(
        latitude: 23.8103,
        longitude: 90.4125,
        locationLabel: 'Dhaka',
        calculationMethod: PrayerCalculationMethod.karachi,
        madhab: PrayerMadhab.hanafi,
        highLatitudeRule: HighLatitudeRule.oneSeventh,
      ),
    );

    final settings = await repository.getPrayerTimeSettings();

    expect(settings.latitude, 23.8103);
    expect(settings.longitude, 90.4125);
    expect(settings.locationLabel, 'Dhaka');
    expect(settings.calculationMethod, PrayerCalculationMethod.karachi);
    expect(settings.madhab, PrayerMadhab.hanafi);
    expect(settings.highLatitudeRule, HighLatitudeRule.oneSeventh);
  });
}
