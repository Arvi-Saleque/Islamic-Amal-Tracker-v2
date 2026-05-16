import 'package:drift/drift.dart';

import 'app_database.dart';
import 'database_enums.dart';

extension AppDatabaseSeed on AppDatabase {
  Future<void> seedInitialData() async {
    await transaction(() async {
      await _seedPrayerDefinitions();
      await _seedTrackerCategories();
    });
  }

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

  Future<void> _seedTrackerCategories() async {
    final existing = await select(trackerCategories).get();
    if (existing.isNotEmpty) {
      return;
    }

    final now = DateTime.now();

    await batch((batch) {
      batch.insertAll(trackerCategories, [
        ..._categorySet(
          section: TrackerSection.dailyAmal,
          names: const [
            'Miswak',
            'Nafl Prayer',
            'Quran',
            'Dua',
            'Masnun Amal',
            'Charity',
            'Parents',
            'Good Character',
            'Custom',
          ],
          iconKey: 'checklist',
          colorToken: 'amal',
          now: now,
        ),
        ..._categorySet(
          section: TrackerSection.dhikr,
          names: const [
            'Tasbih',
            'Istighfar',
            'Durood',
            'Morning Dhikr',
            'Evening Dhikr',
            'Custom',
          ],
          iconKey: 'repeat',
          colorToken: 'dhikr',
          now: now,
        ),
        ..._categorySet(
          section: TrackerSection.reading,
          names: const [
            'Quran',
            'Hadith',
            'Tafsir',
            'Seerah',
            'Islamic Book',
            'Custom',
          ],
          iconKey: 'menu_book',
          colorToken: 'dua',
          now: now,
        ),
        ..._categorySet(
          section: TrackerSection.gunah,
          names: const [
            'Anger Control',
            'Backbiting Control',
            'Lowering Gaze',
            'Time Wasting',
            'Bad Language',
            'Social Media Control',
            'Custom',
          ],
          iconKey: 'lock',
          colorToken: 'warning',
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

List<TrackerCategoriesCompanion> _categorySet({
  required TrackerSection section,
  required List<String> names,
  required String iconKey,
  required String colorToken,
  required DateTime now,
}) {
  return [
    for (var index = 0; index < names.length; index++)
      TrackerCategoriesCompanion.insert(
        id: 'category_${section.value}_${_slug(names[index])}',
        section: section.value,
        name: names[index],
        iconKey: iconKey,
        colorToken: colorToken,
        sortOrder: index + 1,
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
  ];
}

String _slug(String value) {
  return value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
}
