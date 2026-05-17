part of 'app_database_seed.dart';

extension AppDatabaseDuaEntrySeed on AppDatabase {
  Future<void> _seedDuaEntries() async {
    final existing = await select(duaEntries).get();
    if (existing.isNotEmpty) {
      return;
    }

    final now = DateTime.now();

    await batch((batch) {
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
              'হে আমাদের রব, আমাদের দুনিয়ায় কল্যাণ দিন, আখিরাতেও কল্যাণ দিন এবং আগুনের শাস্তি থেকে রক্ষা করুন।',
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
              'হে আমাদের রব, আমরা নিজেদের উপর জুলুম করেছি। আপনি যদি আমাদের ক্ষমা না করেন এবং দয়া না করেন, তবে আমরা অবশ্যই ক্ষতিগ্রস্তদের অন্তর্ভুক্ত হব।',
          sourceReference: 'Quran 7:23',
          benefitNote: "A dua of repentance and hope in Allah\u2019s mercy.",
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
              'আপনি ছাড়া কোনো উপাস্য নেই। আপনি পবিত্র। নিশ্চয়ই আমি জালিমদের অন্তর্ভুক্ত ছিলাম।',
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
              'হে আমাদের রব, আপনি আমাদের হিদায়াত দেওয়ার পর আমাদের অন্তরকে বিচ্যুত করবেন না এবং আপনার পক্ষ থেকে আমাদের রহমত দান করুন। নিশ্চয়ই আপনি মহাদাতা।',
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
              'হে আমাদের রব, আমাদের আলো পূর্ণ করে দিন এবং আমাদের ক্ষমা করুন। নিশ্চয়ই আপনি সবকিছুর উপর ক্ষমতাবান।',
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
