part of 'app_database_seed.dart';

extension AppDatabaseDuaCategorySeed on AppDatabase {
  Future<void> _seedDuaCategories() async {
    final existing = await select(duaCategories).get();
    final existingIds = existing.map((e) => e.id).toSet();

    final now = DateTime.now();

    final allCategories = [
      _duaCategory(
        id: 'dua_category_quranic',
        name: 'Quranic Duas',
        description: 'Duas directly from the Quran.',
        iconKey: 'menu_book',
        sortOrder: 1,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_forgiveness',
        name: 'Forgiveness',
        description: 'Duas for tawbah, mercy, and protection from harm.',
        iconKey: 'auto_awesome',
        sortOrder: 2,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_knowledge',
        name: 'Knowledge',
        description: 'Duas for beneficial knowledge and steadfast hearts.',
        iconKey: 'school',
        sortOrder: 3,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_akhirah',
        name: 'Akhirah',
        description: 'Duas for light, guidance, and success in the Hereafter.',
        iconKey: 'brightness_3',
        sortOrder: 4,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_morning_evening',
        name: 'Morning & Evening',
        description: 'Morning and evening duas and dhikr.',
        iconKey: 'wb_sunny',
        sortOrder: 5,
        now: now,
      ),
    ];

    final missingCategories = allCategories
        .where((e) => !existingIds.contains(e.id.value))
        .toList();

    if (missingCategories.isNotEmpty) {
      await batch((batch) {
        batch.insertAll(duaCategories, missingCategories);
      });
    }
  }
}

DuaCategoriesCompanion _duaCategory({
  required String id,
  required String name,
  required String description,
  required String iconKey,
  required int sortOrder,
  required DateTime now,
}) {
  return DuaCategoriesCompanion.insert(
    id: id,
    name: name,
    description: Value(description),
    iconKey: iconKey,
    colorToken: 'dua',
    sortOrder: sortOrder,
    createdAt: now,
    updatedAt: now,
  );
}
