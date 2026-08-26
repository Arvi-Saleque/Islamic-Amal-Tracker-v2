import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('adds missing prayer defaults to a partially seeded database', () async {
    final now = DateTime.now();

    await database
        .into(database.prayerDefinitions)
        .insert(
          PrayerDefinitionsCompanion.insert(
            id: 'prayer_definition_fajr',
            prayerName: PrayerName.fajr.value,
            displayNameKey: 'existing_fajr_label',
            displayOrder: 1,
            fardRakat: 2,
            sunnahBeforeRakat: 2,
            sunnahAfterRakat: 0,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database.seedInitialData();
    await database.seedInitialData();

    final prayers = await database.select(database.prayerDefinitions).get();
    final fajr = prayers.singleWhere(
      (prayer) => prayer.id == 'prayer_definition_fajr',
    );

    expect(prayers, hasLength(5));
    expect(
      prayers.map((prayer) => prayer.id),
      containsAll(<String>[
        'prayer_definition_fajr',
        'prayer_definition_dhuhr',
        'prayer_definition_asr',
        'prayer_definition_maghrib',
        'prayer_definition_isha',
      ]),
    );
    expect(fajr.displayNameKey, 'existing_fajr_label');
  });

  test(
    'adds missing tracker defaults without resurrecting archived rows',
    () async {
      final now = DateTime.now();
      const archivedId = 'category_dhikr_tasbih';
      const customId = 'category_daily_amal_user_custom';

      await database
          .into(database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: archivedId,
              section: TrackerSection.dhikr.value,
              name: 'Tasbih',
              iconKey: 'repeat',
              colorToken: 'dhikr',
              sortOrder: 1,
              isDefault: const Value(true),
              isArchived: const Value(true),
              syncStatus: const Value(SyncRecordStatuses.localOnly),
              createdAt: Value(now),
              updatedAt: Value(now),
              deletedAt: Value(now),
            ),
          );
      await database
          .into(database.trackerCategories)
          .insert(
            TrackerCategoriesCompanion.insert(
              id: customId,
              section: TrackerSection.dailyAmal.value,
              name: 'My Custom Category',
              iconKey: 'star',
              colorToken: 'amal',
              sortOrder: 99,
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      await database.seedInitialData();
      await database.seedInitialData();

      final categories = await database
          .select(database.trackerCategories)
          .get();
      final archived = categories.singleWhere(
        (category) => category.id == archivedId,
      );
      final custom = categories.singleWhere(
        (category) => category.id == customId,
      );

      expect(categories, hasLength(29));
      expect(categories.where((category) => category.isDefault), hasLength(28));
      expect(
        categories.map((category) => category.id),
        contains('category_reading_hadith'),
      );
      expect(archived.isArchived, isTrue);
      expect(archived.deletedAt, isNotNull);
      expect(custom.name, 'My Custom Category');
      expect(custom.isDefault, isFalse);
    },
  );
}
