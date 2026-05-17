part of 'app_database_seed.dart';

extension AppDatabasePrayerSeed on AppDatabase {
  Future<void> _seedPrayerDefinitions() async {
    final existing = await select(prayerDefinitions).get();
    if (existing.isNotEmpty) {
      return;
    }

    final now = DateTime.now();

    await batch((batch) {
      batch.insertAll(prayerDefinitions, [
        _prayerDefinition(
          id: 'prayer_definition_fajr',
          prayerName: PrayerName.fajr,
          displayNameKey: 'prayer_fajr',
          displayOrder: 1,
          fardRakat: 2,
          sunnahBeforeRakat: 2,
          sunnahAfterRakat: 0,
          now: now,
        ),
        _prayerDefinition(
          id: 'prayer_definition_dhuhr',
          prayerName: PrayerName.dhuhr,
          displayNameKey: 'prayer_dhuhr',
          displayOrder: 2,
          fardRakat: 4,
          sunnahBeforeRakat: 4,
          sunnahAfterRakat: 2,
          now: now,
        ),
        _prayerDefinition(
          id: 'prayer_definition_asr',
          prayerName: PrayerName.asr,
          displayNameKey: 'prayer_asr',
          displayOrder: 3,
          fardRakat: 4,
          sunnahBeforeRakat: 0,
          sunnahAfterRakat: 0,
          now: now,
        ),
        _prayerDefinition(
          id: 'prayer_definition_maghrib',
          prayerName: PrayerName.maghrib,
          displayNameKey: 'prayer_maghrib',
          displayOrder: 4,
          fardRakat: 3,
          sunnahBeforeRakat: 0,
          sunnahAfterRakat: 2,
          now: now,
        ),
        _prayerDefinition(
          id: 'prayer_definition_isha',
          prayerName: PrayerName.isha,
          displayNameKey: 'prayer_isha',
          displayOrder: 5,
          fardRakat: 4,
          sunnahBeforeRakat: 0,
          sunnahAfterRakat: 2,
          hasWitr: true,
          witrRakat: 3,
          now: now,
        ),
      ]);
    });
  }
}

PrayerDefinitionsCompanion _prayerDefinition({
  required String id,
  required PrayerName prayerName,
  required String displayNameKey,
  required int displayOrder,
  required int fardRakat,
  required int sunnahBeforeRakat,
  required int sunnahAfterRakat,
  required DateTime now,
  bool hasWitr = false,
  int witrRakat = 0,
}) {
  return PrayerDefinitionsCompanion.insert(
    id: id,
    prayerName: prayerName.value,
    displayNameKey: displayNameKey,
    displayOrder: displayOrder,
    fardRakat: fardRakat,
    sunnahBeforeRakat: sunnahBeforeRakat,
    sunnahAfterRakat: sunnahAfterRakat,
    hasWitr: Value(hasWitr),
    witrRakat: Value(witrRakat),
    createdAt: now,
    updatedAt: now,
  );
}
