import 'package:drift/drift.dart';

import 'app_database.dart';
import 'database_enums.dart';

extension AppDatabaseSeed on AppDatabase {
  Future<void> seedInitialData() async {
    await transaction(() async {
      await _seedPrayerDefinitions();
      await _seedTrackerCategories();
      await _seedDuaContent();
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

  Future<void> _seedDuaContent() async {
    final existing = await select(duaEntries).get();
    if (existing.isNotEmpty) {
      return;
    }

    final now = DateTime.now();

    await batch((batch) {
      batch.insertAll(duaCategories, [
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
          description:
              'Duas for light, guidance, and success in the Hereafter.',
          iconKey: 'brightness_3',
          sortOrder: 4,
          now: now,
        ),
      ]);

      batch.insertAll(duaEntries, [
        _duaEntry(
          id: 'dua_rabbana_atina',
          categoryId: 'dua_category_quranic',
          title: 'Good in this world and the next',
          arabicText:
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
          transliteration:
              "Rabbana atina fid-dunya hasanatan wa fil-akhirati hasanatan wa qina 'adhaban-nar.",
          englishMeaning:
              'Our Lord, give us good in this world and good in the Hereafter, and protect us from the punishment of the Fire.',
          banglaMeaning:
              'হে আমাদের রব, আমাদের দুনিয়ায় কল্যাণ দিন, আখিরাতেও কল্যাণ দিন এবং আগুনের শাস্তি থেকে রক্ষা করুন।',
          sourceReference: 'Quran 2:201',
          benefitNote:
              'A concise dua for balanced success in dunya and akhirah.',
          sortOrder: 1,
          now: now,
        ),
        _duaEntry(
          id: 'dua_rabbana_zalamna',
          categoryId: 'dua_category_forgiveness',
          title: 'Seeking mercy after a mistake',
          arabicText:
              'رَبَّنَا ظَلَمْنَا أَنفُسَنَا وَإِن لَّمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
          transliteration:
              "Rabbana zalamna anfusana wa il lam taghfir lana wa tarhamna lanakunanna minal-khasirin.",
          englishMeaning:
              'Our Lord, we have wronged ourselves, and if You do not forgive us and have mercy upon us, we will surely be among the losers.',
          banglaMeaning:
              'হে আমাদের রব, আমরা নিজেদের উপর জুলুম করেছি। আপনি যদি আমাদের ক্ষমা না করেন এবং দয়া না করেন, তবে আমরা অবশ্যই ক্ষতিগ্রস্তদের অন্তর্ভুক্ত হব।',
          sourceReference: 'Quran 7:23',
          benefitNote: 'A dua of repentance and hope in Allah’s mercy.',
          sortOrder: 2,
          now: now,
        ),
        _duaEntry(
          id: 'dua_rabbi_zidni_ilma',
          categoryId: 'dua_category_knowledge',
          title: 'Increase me in knowledge',
          arabicText: 'رَّبِّ زِدْنِي عِلْمًا',
          transliteration: 'Rabbi zidni ilma.',
          englishMeaning: 'My Lord, increase me in knowledge.',
          banglaMeaning: 'হে আমার রব, আমার জ্ঞান বৃদ্ধি করুন।',
          sourceReference: 'Quran 20:114',
          benefitNote: 'A short dua to keep learning connected to humility.',
          sortOrder: 3,
          now: now,
        ),
        _duaEntry(
          id: 'dua_la_ilaha_illa_anta',
          categoryId: 'dua_category_forgiveness',
          title: 'Dua of Yunus',
          arabicText:
              'لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ',
          transliteration:
              'La ilaha illa anta subhanaka inni kuntu minaz-zalimin.',
          englishMeaning:
              'There is no deity except You; exalted are You. Indeed, I have been of the wrongdoers.',
          banglaMeaning:
              'আপনি ছাড়া কোনো উপাস্য নেই। আপনি পবিত্র। নিশ্চয়ই আমি জালিমদের অন্তর্ভুক্ত ছিলাম।',
          sourceReference: 'Quran 21:87',
          benefitNote: 'A dua for turning back to Allah in distress.',
          sortOrder: 4,
          now: now,
        ),
        _duaEntry(
          id: 'dua_rabbana_la_tuzigh',
          categoryId: 'dua_category_knowledge',
          title: 'Keep our hearts firm',
          arabicText:
              'رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا وَهَبْ لَنَا مِن لَّدُنكَ رَحْمَةً إِنَّكَ أَنتَ الْوَهَّابُ',
          transliteration:
              "Rabbana la tuzigh qulubana ba'da idh hadaytana wa hab lana mil-ladunka rahmah, innaka antal-Wahhab.",
          englishMeaning:
              'Our Lord, do not let our hearts deviate after You have guided us, and grant us mercy from Yourself. Indeed, You are the Bestower.',
          banglaMeaning:
              'হে আমাদের রব, আপনি আমাদের হিদায়াত দেওয়ার পর আমাদের অন্তরকে বিচ্যুত করবেন না এবং আপনার পক্ষ থেকে আমাদের রহমত দান করুন। নিশ্চয়ই আপনি মহাদাতা।',
          sourceReference: 'Quran 3:8',
          benefitNote: 'A dua for steadfastness after receiving guidance.',
          sortOrder: 5,
          now: now,
        ),
        _duaEntry(
          id: 'dua_rabbana_atmim_nurana',
          categoryId: 'dua_category_akhirah',
          title: 'Perfect our light',
          arabicText:
              'رَبَّنَا أَتْمِمْ لَنَا نُورَنَا وَاغْفِرْ لَنَا إِنَّكَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
          transliteration:
              "Rabbana atmim lana nurana waghfir lana, innaka 'ala kulli shay'in qadir.",
          englishMeaning:
              'Our Lord, perfect for us our light and forgive us. Indeed, You are over all things competent.',
          banglaMeaning:
              'হে আমাদের রব, আমাদের আলো পূর্ণ করে দিন এবং আমাদের ক্ষমা করুন। নিশ্চয়ই আপনি সবকিছুর উপর ক্ষমতাবান।',
          sourceReference: 'Quran 66:8',
          benefitNote:
              'A dua for forgiveness and light on the Day of Judgment.',
          sortOrder: 6,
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

DuaEntriesCompanion _duaEntry({
  required String id,
  required String categoryId,
  required String title,
  required String arabicText,
  required String transliteration,
  required String englishMeaning,
  required String banglaMeaning,
  required String sourceReference,
  required String benefitNote,
  required int sortOrder,
  required DateTime now,
}) {
  return DuaEntriesCompanion.insert(
    id: id,
    categoryId: categoryId,
    title: title,
    arabicText: arabicText,
    transliteration: Value(transliteration),
    englishMeaning: englishMeaning,
    banglaMeaning: Value(banglaMeaning),
    sourceReference: sourceReference,
    benefitNote: Value(benefitNote),
    sortOrder: sortOrder,
    createdAt: now,
    updatedAt: now,
  );
}

String _slug(String value) {
  return value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
}
