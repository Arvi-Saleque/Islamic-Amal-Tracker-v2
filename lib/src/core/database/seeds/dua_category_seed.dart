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
        id: 'dua_category_quranic_message',
        name: 'Quranic Messages',
        description: 'Messages and guidance from the Quran.',
        iconKey: 'auto_awesome',
        sortOrder: 2,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_ahmadullah',
        name: 'Shaikh Ahmadullah er Doa',
        description: 'Duas from Shaikh Ahmadullah.',
        iconKey: 'school',
        sortOrder: 3,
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
