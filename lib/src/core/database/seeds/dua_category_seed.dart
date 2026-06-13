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
      _duaCategory(
        id: 'dua_category_masnun_sleep',
        name: 'Sleep & Wake',
        description: 'Duas for sleeping and waking up.',
        iconKey: 'bedtime',
        sortOrder: 4,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_morning_evening',
        name: 'Morning & Evening',
        description: 'Duas for morning and evening.',
        iconKey: 'wb_sunny',
        sortOrder: 5,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_salah',
        name: 'Salah & Adhan',
        description: 'Duas related to prayer and call to prayer.',
        iconKey: 'mosque',
        sortOrder: 6,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_toilet',
        name: 'Toilet',
        description: 'Duas for entering and leaving the toilet.',
        iconKey: 'water_drop',
        sortOrder: 7,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_mosque_home',
        name: 'Mosque & Home',
        description: 'Duas for entering/leaving mosque and home.',
        iconKey: 'home',
        sortOrder: 8,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_food',
        name: 'Eating & Drinking',
        description: 'Duas for meals and drinking.',
        iconKey: 'restaurant',
        sortOrder: 9,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_travel',
        name: 'Travel',
        description: 'Duas for journey and travel.',
        iconKey: 'flight',
        sortOrder: 10,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_social',
        name: 'Social & Misc',
        description: 'Duas for social interactions and other events.',
        iconKey: 'people',
        sortOrder: 11,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_nature_protection',
        name: 'Nature & Protection',
        description: 'Duas for weather, nature, and seeking refuge.',
        iconKey: 'shield',
        sortOrder: 12,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_sickness',
        name: 'Sickness & Distress',
        description: 'Duas for illness, pain, and distress.',
        iconKey: 'healing',
        sortOrder: 13,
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
