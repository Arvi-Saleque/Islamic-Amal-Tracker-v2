part of 'app_database_seed.dart';

extension AppDatabaseTrackerCategorySeed on AppDatabase {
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
          colorToken: 'reading',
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
          colorToken: 'reflection',
          now: now,
        ),
      ]);
    });
  }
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
        syncStatus: const Value(SyncRecordStatuses.localOnly),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
  ];
}

String _slug(String value) {
  return value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
}
