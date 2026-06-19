part of 'app_database_seed.dart';

extension AppDatabaseDuaCategorySeed on AppDatabase {
  Future<void> _seedDuaCategories() async {
    final now = DateTime.now();

    final allCategories = [
      _duaCategory(
        id: 'dua_category_quranic',
        nameEn: 'Quranic Duas',
        nameBn: 'কুরআনিক দোয়া',
        descriptionEn: 'Duas directly from the Quran.',
        descriptionBn: 'কুরআন থেকে সরাসরি সংগৃহীত দোয়াসমূহ।',
        iconKey: 'menu_book',
        sortOrder: 1,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_quranic_message',
        nameEn: 'Quranic Messages',
        nameBn: 'কুরআনিক মেসেজ',
        descriptionEn: 'Messages and guidance from the Quran.',
        descriptionBn: 'কুরআন থেকে বিভিন্ন মেসেজ ও নির্দেশনা।',
        iconKey: 'auto_awesome',
        sortOrder: 2,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_ahmadullah',
        nameEn: 'Shaikh Ahmadullah er Doa',
        nameBn: 'শায়খ আহমাদুল্লাহর দোয়া',
        descriptionEn: 'Duas from Shaikh Ahmadullah.',
        descriptionBn: 'শায়খ আহমাদুল্লাহর সংকলিত দোয়াসমূহ।',
        iconKey: 'school',
        sortOrder: 3,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_sleep',
        nameEn: 'Sleep & Wake',
        nameBn: 'ঘুম ও জাগরণ',
        descriptionEn: 'Duas for sleeping and waking up.',
        descriptionBn: 'ঘুমানোর এবং ঘুম থেকে ওঠার দোয়াসমূহ।',
        iconKey: 'bedtime',
        sortOrder: 4,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_morning_evening',
        nameEn: 'Morning & Evening',
        nameBn: 'সকাল ও সন্ধ্যা',
        descriptionEn: 'Duas for morning and evening.',
        descriptionBn: 'সকাল ও সন্ধ্যার দোয়াসমূহ।',
        iconKey: 'wb_sunny',
        sortOrder: 5,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_salah',
        nameEn: 'Salah & Adhan',
        nameBn: 'সালাত ও আযান',
        descriptionEn: 'Duas related to prayer and call to prayer.',
        descriptionBn: 'নামাজ ও আযানের সাথে সম্পর্কিত দোয়াসমূহ।',
        iconKey: 'mosque',
        sortOrder: 6,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_toilet',
        nameEn: 'Toilet',
        nameBn: 'শৌচাগার',
        descriptionEn: 'Duas for entering and leaving the toilet.',
        descriptionBn: 'শৌচাগারে প্রবেশ ও বের হওয়ার দোয়াসমূহ।',
        iconKey: 'water_drop',
        sortOrder: 7,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_mosque_home',
        nameEn: 'Mosque & Home',
        nameBn: 'মসজিদ ও বাসা',
        descriptionEn: 'Duas for entering/leaving mosque and home.',
        descriptionBn: 'মসজিদ এবং বাসায় প্রবেশ ও বের হওয়ার দোয়াসমূহ।',
        iconKey: 'home',
        sortOrder: 8,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_food',
        nameEn: 'Eating & Drinking',
        nameBn: 'খাদ্য ও পানীয়',
        descriptionEn: 'Duas for meals and drinking.',
        descriptionBn: 'খাবার খাওয়া ও পানি পানের দোয়াসমূহ।',
        iconKey: 'restaurant',
        sortOrder: 9,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_travel',
        nameEn: 'Travel',
        nameBn: 'সফর ও ভ্রমণ',
        descriptionEn: 'Duas for journey and travel.',
        descriptionBn: 'সফর ও ভ্রমণের দোয়াসমূহ।',
        iconKey: 'flight',
        sortOrder: 10,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_social',
        nameEn: 'Social & Misc',
        nameBn: 'সামাজিক ও অন্যান্য',
        descriptionEn: 'Duas for social interactions and other events.',
        descriptionBn: 'সামাজিক মেলামেশা ও অন্যান্য দোয়াসমূহ।',
        iconKey: 'people',
        sortOrder: 11,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_nature_protection',
        nameEn: 'Nature & Protection',
        nameBn: 'প্রকৃতি ও নিরাপত্তা',
        descriptionEn: 'Duas for weather, nature, and seeking refuge.',
        descriptionBn: 'আবহাওয়া, প্রকৃতি ও আশ্রয় প্রার্থনার দোয়াসমূহ।',
        iconKey: 'shield',
        sortOrder: 12,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_sickness',
        nameEn: 'Sickness & Distress',
        nameBn: 'অসুস্থতা ও বিপদ',
        descriptionEn: 'Duas for illness, pain, and distress.',
        descriptionBn: 'অসুস্থতা, ব্যথা ও বিপদের দোয়াসমূহ।',
        iconKey: 'healing',
        sortOrder: 13,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_nature',
        nameEn: 'Nature',
        nameBn: 'প্রকৃতি',
        descriptionEn: 'Duas related to weather and natural phenomena.',
        descriptionBn:
            'আবহাওয়া এবং প্রকৃতির বিভিন্ন নিদর্শন সম্পর্কিত দোয়াসমূহ।',
        iconKey: 'cloud',
        sortOrder: 14,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_protection',
        nameEn: 'Protection',
        nameBn: 'সুরক্ষা',
        descriptionEn: 'Duas for seeking protection and refuge.',
        descriptionBn: 'আল্লাহর কাছে সুরক্ষা এবং আশ্রয় প্রার্থনার দোয়াসমূহ।',
        iconKey: 'shield',
        sortOrder: 15,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_special_occasions',
        nameEn: 'Special Occasions',
        nameBn: 'বিশেষ উপলক্ষ',
        descriptionEn: 'Duas for various special occasions and events.',
        descriptionBn: 'বিভিন্ন বিশেষ উপলক্ষ এবং ইভেন্টের দোয়াসমূহ।',
        iconKey: 'celebration',
        sortOrder: 16,
        now: now,
      ),
      _duaCategory(
        id: 'dua_category_masnun_daily',
        nameEn: 'Daily Duas',
        nameBn: 'দৈনন্দিন দোয়া',
        descriptionEn: 'General daily supplications.',
        descriptionBn: 'প্রাত্যহিক জীবনের বিভিন্ন সাধারণ দোয়াসমূহ।',
        iconKey: 'today',
        sortOrder: 17,
        now: now,
      ),
    ];

    if (allCategories.isNotEmpty) {
      await batch((batch) {
        batch.insertAll(
          duaCategories,
          allCategories,
          mode: InsertMode.insertOrIgnore, // safe fallback
        );
      });

      // Target update missing translations
      for (final cat in allCategories) {
        await (update(
          duaCategories,
        )..where((c) => c.id.equals(cat.id.value))).write(
          DuaCategoriesCompanion(
            nameBn: cat.nameBn,
            descriptionBn: cat.descriptionBn,
            // also ensure English fields are at least present if missing
            nameEn: cat.nameEn,
            descriptionEn: cat.descriptionEn,
          ),
        );
      }
    }
  }
}

DuaCategoriesCompanion _duaCategory({
  required String id,
  required String nameEn,
  String? nameBn,
  String? descriptionEn,
  String? descriptionBn,
  required String iconKey,
  required int sortOrder,
  required DateTime now,
}) {
  return DuaCategoriesCompanion.insert(
    id: id,
    nameEn: nameEn,
    nameBn: Value(nameBn),
    descriptionEn: Value(descriptionEn),
    descriptionBn: Value(descriptionBn),
    iconKey: iconKey,
    colorToken: 'dua',
    sortOrder: sortOrder,
    createdAt: now,
    updatedAt: now,
  );
}
