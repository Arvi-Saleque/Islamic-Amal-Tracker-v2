part of 'app_database_seed.dart';

extension AppDatabaseDuaEntrySeed on AppDatabase {
  Future<void> _seedDuaEntries() async {
    final existing = await select(duaEntries).get();
    final existingIds = existing.map((e) => e.id).toSet();

    final now = DateTime.now();

    final allEntries = [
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
        benefitNote: 'A concise dua for balanced success in dunya and akhirah.',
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
        benefitNote: 'A dua for forgiveness and light on the Day of Judgment.',
        sortOrder: 6,
        now: now,
      ),

      _duaEntry(
        id: 'dua_ahmadullah_1',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #1 — Ayatul Kursi',
        arabicText:
            'اَللّٰهُ لَاۤ اِلٰهَ اِلَّا هُوَ ۚ اَلْحَيُّ الْقَيُّوْمُ ۚ لَا تَاْخُذُهٗ سِنَةٌ وَّلَا نَوْمٌ ۚ لَهٗ مَا فِي السَّمٰوٰتِ وَمَا فِي الْاَرْضِ ۗ مَنْ ذَا الَّذِيْ يَشْفَعُ عِنْدَهٗٓ اِلَّا بِاِذْنِهٖ ۗ يَعْلَمُ مَا بَيْنَ اَيْدِيْهِمْ وَمَا خَلْفَهُمْ ۚ وَلَا يُحِيْطُوْنَ بِشَيْءٍ مِّنْ عِلْمِهٖٓ اِلَّا بِمَا شَاۤءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمٰوٰتِ وَالْاَرْضَ ۚ وَلَا يَئُوْدُهٗ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيْمُ',
        transliteration:
            'Allahu la ilaha illa huwal hayyul qayyum. La ta\'khudhhu sinatuw-wala nawm. Lahu ma fis-samawati wa ma fil-ard. Man dhal-ladhi yashfa\'u \'indahu illa bi-idhnih. Ya\'lamu ma bayna aydihim wa ma khalfahum. Wa la yuhituna bi-shay\'im-min \'ilmihi illa bima sha\'. Wasi\'a kursiyyuhus-samawati wal-ard. Wa la ya\'uduhu hifdhuhuma, wa huwal \'aliyyul \'adhim.',
        englishMeaning:
            'Allah — there is no true god except Him, the Ever-Living, the Sustainer of all existence. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and whatever is on the earth. Who is it that can intercede with Him except by His permission? He knows what is before them and what will be after them. And they encompass not a thing of His knowledge except for what He wills. His Kursi extends over the heavens and the earth, and their preservation tires Him not. And He is the Most High, the Most Great.',
        banglaMeaning:
            'আল্লাহ, তিনি ছাড়া কোনো (সত্য) ইলাহ নেই। তিনি চিরঞ্জীব, সর্বসত্তার ধারক। তাঁকে তন্দ্রা ও নিদ্রা স্পর্শ করে না। আসমানসমূহে ও যমীনে যা কিছু আছে সব তাঁরই। কে সে, যে তাঁর অনুমতি ব্যতীত তাঁর কাছে সুপারিশ করবে? তাদের সামনে ও পেছনে যা কিছু আছে তা তিনি জানেন। আর তাঁর জ্ঞানের কোনো কিছুকেই তারা পরিবেষ্টন করতে পারে না, তবে তিনি যতটুকু চান। তাঁর কুরসী আসমানসমূহ ও যমীনকে পরিব্যাপ্ত করে আছে এবং এ দু\'টোর রক্ষণাবেক্ষণ তাঁকে ক্লান্ত করে না। আর তিনি সুউচ্চ, মহান।',
        sourceReference: 'Shaykh Ahmadullah, Surah al-Baqarah: 255',
        benefitNote:
            'Whoever recites Ayatul Kursi in the morning and evening will be protected from jinn throughout the day and night. If recited before sleeping, Shaytan will not come near.',
        sortOrder: 21,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_2',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #2 — 3 Quls (Ikhlas, Falaq, Nas)',
        arabicText:
            'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ\nقُلْ هُوَ اللّٰهُ اَحَدٌ ۚ اَللّٰهُ الصَّمَدُ ۚ لَمْ يَلِدْ وَلَمْ يُوْلَدْ ۙ وَلَمْ يَكُنْ لَّهٗ كُفُوًا اَحَدٌ\n\nبِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ\nقُلْ اَعُوْذُ بِرَبِّ الْفَلَقِ ۙ مِنْ شَرِّ مَا خَلَقَ ۙ وَمِنْ شَرِّ غَاسِقٍ اِذَا وَقَبَ ۙ وَمِنْ شَرِّ النَّفّٰثٰتِ فِي الْعُقَدِ ۙ وَمِنْ شَرِّ حَاسِدٍ اِذَا حَسَدَ\n\nبِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ\nقُلْ اَعُوْذُ بِرَبِّ النَّاسِ ۙ مَلِكِ النَّاسِ ۙ اِلٰهِ النَّاسِ ۙ مِنْ شَرِّ الْوَسْوَاسِ  الْخَنَّاسِ ۖ الَّذِيْ يُوَسْوِسُ فِيْ صُدُوْرِ النَّاسِ ۙ مِنَ الْجِنَّةِ وَالنَّاسِ',
        transliteration:
            '(1) Qul huwallaahu ahad. Allahus-samad. Lam yalid wa lam yulad. Wa lam yakul-lahu kufuwan ahad.\n\n(2) Qul a\'udhu bi-rabbil-falaq. Min sharri ma khalaq. Wa min sharri ghasiqin idha waqab. Wa min sharrin-naffaathati fil-\'uqad. Wa min sharri hasidin idha hasad.\n\n(3) Qul a\'udhu bi-rabbin-nas. Malikin-nas. Ilahin-nas. Min sharril-waswasil-khannas. Alladhi yuwaswisu fi sudurin-nas. Minal-jinnati wan-nas.',
        englishMeaning:
            '(1) Say: He is Allah, the One. Allah, the Eternal Refuge. He neither begets nor is born. And there is none comparable to Him.\n\n(2) Say: I seek refuge in the Lord of daybreak. From the evil of that which He created. And from the evil of darkness when it settles. And from the evil of the blowers in knots. And from the evil of an envier when he envies.\n\n(3) Say: I seek refuge in the Lord of mankind. The Sovereign of mankind. The God of mankind. From the evil of the retreating whisperer. Who whispers in the breasts of mankind. From among the jinn and mankind.',
        banglaMeaning:
            '(১) বলুন, তিনি আল্লাহ, এক, অদ্বিতীয়। আল্লাহ অমুখাপেক্ষী। তিনি কাউকে জন্ম দেননি এবং তাঁকেও জন্ম দেয়া হয়নি। আর তাঁর সমতুল্য কেউ নেই।\n\n(২) বলুন, আমি আশ্রয় প্রার্থনা করছি উষার রবের। তিনি যা সৃষ্টি করেছেন তার অনিষ্ট হতে। আর অন্ধকার রাতের অনিষ্ট হতে, যখন তা সমাগত হয়। আর গিরায় ফুঁকদানকারিনীদের অনিষ্ট হতে। আর হিংসুকের অনিষ্ট হতে যখন সে হিংসা করে।\n\n(৩) বলুন, আমি আশ্রয় চাই মানুষের রবের কাছে। মানুষের অধিপতির কাছে। মানুষের ইলাহের কাছে। আত্মগোপনকারী কুমন্ত্রণাদাতার অনিষ্ট হতে। যে মানুষের মনে কুমন্ত্রণা দেয়। জ্বিন ও মানুষ থেকে।',
        sourceReference: 'Shaykh Ahmadullah, Abu Dawud: 4916, Tirmidhi: 3573',
        benefitNote:
            'Sufficient to protect the reciter from all kinds of harm.',
        sortOrder: 22,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_3',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #3 — Hasbiyallahu la ilaha illa huwa',
        arabicText:
            'حَسْبِيَ اللّٰهُ لَاۤ اِلٰهَ اِلَّا هُوَ ؕ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيْمِ',
        transliteration:
            'Hasbiyallahu la ilaha illa huwa, \'alayhi tawakkaltu wa huwa rabbul \'arshil \'adhim.',
        englishMeaning:
            'Allah is sufficient for me. There is no true god except Him. I have placed my trust in Him, and He is the Lord of the Mighty Throne.',
        banglaMeaning:
            'আল্লাহই আমার জন্য যথেষ্ট, তিনি ছাড়া আর কোনো হক ইলাহ নেই। আমি তাঁর ওপরই ভরসা করেছি। আর তিনি মহান আরশের রব।',
        sourceReference: 'Shaykh Ahmadullah, Abu Dawud: 5081',
        benefitNote:
            'Whoever says this dua 7 times in the morning and 7 times in the evening, Allah will suffice him against all worries and anxieties of this world and the Hereafter.',
        sortOrder: 23,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_4',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #4 — Sayyidul Istighfar',
        arabicText:
            'اَللّٰهُمَّ اَنْتَ رَبِّيْ لَاۤ اِلٰهَ اِلَّاۤ اَنْتَ ؕ خَلَقْتَنِيْ وَاَنَا عَبْدُكَ وَاَنَا عَلٰى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ ۚ اَعُوْذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ ۚ اَبُوْءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَاَبُوْءُ بِذَنْبِيْ فَاغْفِرْ لِيْ فَاِنَّهٗ لَا يَغْفِرُ الذُّنُوْبَ اِلَّاۤ اَنْتَ',
        transliteration:
            'Allahumma anta rabbi, la ilaha illa anta, khalaqtani, wa ana \'abduka, wa ana \'ala \'ahdika wa wa\'dika mastata\'tu. A\'udhu bika min sharri ma sana\'tu, abu\'u laka bi-ni\'matika \'alayya, wa abu\'u laka bi-dhanbi. Faghfir li fa-innahu la yaghfirudh-dhunuba illa anta.',
        englishMeaning:
            'O Allah, You are my Lord. There is no true god except You. You created me, and I am Your servant. I am upon Your covenant and Your promise as much as I can. I seek refuge in You from the evil of what I have done. I acknowledge Your favor upon me, and I acknowledge my sins. So forgive me, for none forgives sins except You.',
        banglaMeaning:
            'হে আল্লাহ, আপনি আমার প্রতিপালক, আপনি ছাড়া কোনো হক ইলাহ নেই। আপনি আমাকে সৃষ্টি করেছেন এবং আমি আপনার বান্দা। আর আমি আমার সাধ্যানুযায়ী আপনার (তাওহীদের) অঙ্গীকার ও (জান্নাতের) প্রতিশ্রুতির ওপর রয়েছি। আমার কৃতকর্মের অনিষ্ট থেকে আপনার কাছে আশ্রয় চাই। আমার প্রতি আপনার প্রদত্ত নিয়ামত স্বীকার করছি। আর আপনার কাছে আমার পাপকর্মেরও স্বীকারোক্তি দিচ্ছি। অতএব আপনি আমাকে মাফ করুন। নিশ্চয় আপনি ছাড়া আর কেউ গুনাহসমূহ মাফ করতে পারেনা।',
        sourceReference: 'Shaykh Ahmadullah, Sahih al-Bukhari: 6303',
        benefitNote:
            'Whoever recites this with firm conviction in the morning and evening, and dies on that day or night, will be among the people of Paradise.',
        sortOrder: 24,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_5',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #5 — Bismillahilladhi la yadurru',
        arabicText:
            'بِسْمِ اللّٰهِ الَّذِيْ لَا يَضُرُّ مَعَ اسْمِهٖ شَيْءٌ فِي الْاَرْضِ وَلَا فِي السَّمَاۤءِ وَهُوَ السَّمِيْعُ الْعَلِيْمُ',
        transliteration:
            'Bismillahilladhi la yadurru ma\'asmihi shay\'un fil-ardi wa la fis-sama\'i wa huwas-sami\'ul-\'alim.',
        englishMeaning:
            'In the name of Allah, with whose name nothing on earth or in the heavens can cause harm. And He is the All-Hearing, the All-Knowing.',
        banglaMeaning:
            'শুরু করছি আল্লাহর নামে; যাঁর নামের সাথে আসমান এবং যমীনে কোনো কিছুই ক্ষতি করতে পারে না। আর তিনি সর্বশ্রোতা, মহাজ্ঞানী।',
        sourceReference: 'Shaykh Ahmadullah, Tirmidhi: 3388, Ibn Majah: 3869',
        benefitNote:
            'Whoever says this dua 3 times each morning and evening, nothing will harm him.',
        sortOrder: 25,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_6',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #6 — La ilaha illallahu... (Tahlil)',
        arabicText:
            'لَاۤ اِلٰهَ اِلَّا اللّٰهُ وَحْدَهٗ لَا شَرِيْكَ لَهٗ ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلٰى كُلِّ شَيْءٍ قَدِيْرٌ',
        transliteration:
            'La ilaha illallahu wahdahu la sharika lah, lahul-mulku wa lahul-hamdu wa huwa \'ala kulli shay\'in qadir.',
        englishMeaning:
            'There is no true god except Allah alone, without any partner. His is the dominion and His is the praise, and He is Able to do all things.',
        banglaMeaning:
            'একমাত্র আল্লাহ ছাড়া কোনো হক ইলাহ নেই, তাঁর কোনো শরীক নেই, রাজত্ব তাঁরই, সমস্ত প্রশংসাও তাঁরই, আর তিনি সব কিছুর উপর ক্ষমতাবান।',
        sourceReference: 'Shaykh Ahmadullah, Ibn Hibban: 2023, Abu Dawud: 5077',
        benefitNote:
            'Saying it 10 times morning and evening earns 10 good deeds, erases 10 sins, raises 10 ranks, and is equivalent to freeing 4 slaves, with protection from Shaytan. Saying it 100 times in the morning equals freeing 10 slaves, earns 100 good deeds, erases 100 sins, and gives protection from Shaytan until evening.',
        sortOrder: 26,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_7',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #7 — Allahumma ajirni minan-nar',
        arabicText: 'اَللّٰهُمَّ اَجِرْنِيْ مِنَ النَّارِ',
        transliteration: 'Allahumma ajirni minan-nar.',
        englishMeaning: 'O Allah, protect me from the Hellfire.',
        banglaMeaning: 'হে আল্লাহ, আমাকে জাহান্নামের আগুন থেকে রক্ষা করুন।',
        sourceReference: 'Shaykh Ahmadullah, Ibn Hibban: 2022',
        benefitNote:
            'Whoever says this 7 times after Fajr and Maghrib before speaking to anyone, and dies on that day or night, Allah will protect him from the Hellfire.',
        sortOrder: 27,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_8',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #8 — Allahumma inni as\'alukal \'afwa',
        arabicText:
            'اَللّٰهُمَّ اِنِّيْۤ اَسْاَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْاٰخِرَةِ ، اَللّٰهُمَّ اِنِّيْۤ اَسْاَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِيْ دِيْنِيْ وَدُنْيَايَ وَاَهْلِيْ وَمَالِيْ ، اَللّٰهُمَّ اسْتُرْ عَوْرٰتِيْ وَاٰمِنْ رَوْعٰتِيْ ، اَللّٰهُمَّ احْفَظْنِيْ مِنْ بَيْنِ يَدَيَّ وَمِنْ خَلْفِيْ وَعَنْ يَّمِيْنِيْ وَعَنْ شِمَالِيْ وَمِنْ فَوْقِيْ وَاَعُوْذُ بِعَظَمَتِكَ اَنْ اُغْتَالَ مِنْ تَحْتِيْ',
        transliteration:
            'Allahumma inni as\'alukal-\'afwa wal-\'afiyata fid-dunya wal-akhirah. Allahumma inni as\'alukal-\'afwa wal-\'afiyata fi dini wa dunyaya, wa ahli wa mali. Allahummastur \'awrati, wa amin raw\'ati. Allahummahfadhni min bayni yadayya, wa min khalfi, wa \'an yamini, wa \'an shimali, wa min fawqi. Wa a\'udhu bi-\'adhamatika an ughtala min tahti.',
        englishMeaning:
            'O Allah, I ask You for pardon and well-being in this world and the Hereafter. O Allah, I ask You for pardon and well-being in my religion, my worldly affairs, my family and my wealth. O Allah, conceal my faults and calm my fears. O Allah, protect me from in front of me, from behind me, from my right, from my left, and from above me. And I seek refuge in Your greatness from being swallowed up from beneath me.',
        banglaMeaning:
            'হে আল্লাহ, আমি আপনার নিকট দুনিয়া ও আখিরাতে ক্ষমা ও সুস্থতা-নিরাপত্তা প্রার্থনা করছি। হে আল্লাহ! আমি আপনার নিকট ক্ষমা এবং হেফাজত চাচ্ছি- আমার দীন, দুনিয়া, পরিবার ও অর্থ-সম্পদের। হে আল্লাহ, আপনি আমার গোপন ত্রুটিসমূহ ঢেকে রাখুন এবং আমাকে ভয়ভীতি থেকে নিরাপদে রাখুন। হে আল্লাহ, আপনি আমাকে হেফাজত করুন আমার সম্মুখ থেকে, আমার পেছনের দিক থেকে, আমার ডানদিক থেকে, আমার বামদিক থেকে এবং আমার উপরের দিক থেকে। আর আপনার মহত্ত্বের ওসিলায় আশ্রয় চাই ভূমিধসে আমার আকস্মিক মৃত্যু থেকে।',
        sourceReference: 'Shaykh Ahmadullah, Ibn Majah: 3871',
        benefitNote:
            'The most comprehensive dua for total protection. The Messenger of Allah (ﷺ) never missed this dua in the morning and evening.',
        sortOrder: 28,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_9',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #9 — Allahumma inni asbahtu ushhiduka',
        arabicText:
            'اَللّٰهُمَّ اِنِّيْۤ اَصْبَحْتُ اُشْهِدُكَ وَاُشْهِدُ حَمَلَةَ عَرْشِكَ وَمَلٰٓئِكَتَكَ وَجَمِيْعَ خَلْقِكَ ، بِاَنَّكَ اَنْتَ اللّٰهُ لَاۤ اِلٰهَ اِلَّاۤ اَنْتَ وَحْدَكَ لَا شَرِيْكَ لَكَ وَاَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُوْلُكَ',
        transliteration:
            'Allahumma inni asbahtu ushhiduka wa ushhidu hamalata \'arshika wa mala\'ikataka wa jami\'a khalqika, bi-annaka antallahu la ilaha illa anta wahdaka la sharika laka wa anna Muhammadan \'abduka wa rasuluk.\n\n(Note: In the evening, say \'Allahumma inni amsaytu\' instead of \'Allahumma inni asbahtu\')',
        englishMeaning:
            'O Allah, I have entered the morning, and I call You to witness, and the bearers of Your Throne, and Your angels, and all of Your creation, that You are Allah — there is no true god except You alone, without partner, and that Muhammad is Your servant and messenger.\n\n(In the evening: O Allah, I have entered the evening...)',
        banglaMeaning:
            'হে আল্লাহ, আমি সকালে উপনীত হয়েছি। আপনাকে সাক্ষী রাখছি, আরও সাক্ষী রাখছি আপনার \'আরশ বহনকারীদেরকে এবং আপনার ফেরেশতাগণকে ও আপনার সকল সৃষ্টিকে (এই মর্মে) যে, নিশ্চয় আপনিই আল্লাহ, একমাত্র আপনি ছাড়া আর কোনো হক ইলাহ নেই, আপনার কোনো শরীক নেই; আর মুহাম্মাদ আপনার বান্দা ও রাসূল।\n\n(সন্ধ্যায় অর্থ: হে আল্লাহ, আমি সন্ধ্যায় উপনীত হয়েছি...)',
        sourceReference: 'Shaykh Ahmadullah, Abu Dawud: 5069',
        benefitNote:
            'Whoever says this 4 times in the morning or evening, Allah will free him from the Hellfire.',
        sortOrder: 29,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_10',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #10 — A\'udhu bi kalimatillahit-tammat',
        arabicText:
            'اَعُوْذُ بِكَلِمٰتِ اللّٰهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
        transliteration:
            'A\'udhu bi-kalimatillahit-tammati min sharri ma khalaq.',
        englishMeaning:
            'I seek refuge in the perfect words of Allah from the evil of what He has created.',
        banglaMeaning:
            'আল্লাহর পরিপূর্ণ কালিমাসমূহের মাধ্যমে আমি তাঁর নিকট তাঁর সৃষ্টির ক্ষতি থেকে আশ্রয় চাই।',
        sourceReference: 'Shaykh Ahmadullah, Ahmad: 15709, Ibn Majah: 3518',
        benefitNote:
            'Whoever says this 3 times in the evening, no venomous creature will harm him that night.',
        sortOrder: 30,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_11',
        categoryId: 'dua_category_morning_evening',
        title: 'Allahumma \'afini fi badani',
        arabicText:
            'اَللّٰهُمَّ عَافِنِيْ فِيْ بَدَنِيْ ، اَللّٰهُمَّ عَافِنِيْ فِيْ سَمْعِيْ ، اَللّٰهُمَّ عَافِنِيْ فِيْ بَصَرِيْ ، لَاۤ اِلٰهَ اِلَّاۤ اَنْتَ ، اَللّٰهُمَّ اِنِّيْۤ اَعُوْذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ ، اَللّٰهُمَّ اِنِّيْۤ اَعُوْذُ بِكَ مِنْ عَذَابِ الْقَبْرِ ، لَاۤ اِلٰهَ اِلَّاۤ اَنْتَ',
        transliteration:
            'Allahumma \'afini fi badani, Allahumma \'afini fi sam\'i, Allahumma \'afini fi basari. La ilaha illa Anta. Allahumma inni a\'udhu bika min al-kufri wal-faqr, Allahumma inni a\'udhu bika min \'adhabil-qabr, la ilaha illa Anta.',
        englishMeaning:
            'O Allah, grant me well-being in my body. O Allah, grant me well-being in my hearing. O Allah, grant me well-being in my sight. There is no true god except You. O Allah, I seek refuge in You from disbelief and poverty. O Allah, I seek refuge in You from the punishment of the grave; there is no true god except You.',
        banglaMeaning:
            'হে আল্লাহ, আমাকে শারীরিকভাবে সুস্থ রাখুন। হে আল্লাহ, আমাকে আমার শ্রবণশক্তিতে সুস্থ রাখুন। হে আল্লাহ, আমাকে আমার দৃষ্টিশক্তিতে সুস্থ রাখুন। আপনি ছাড়া কোনো হক ইলাহ নেই। হে আল্লাহ, আমি আপনার কাছে আশ্রয় চাই কুফরি ও দারিদ্র্য থেকে। হে আল্লাহ আমি আপনার আশ্রয় চাই কবরের আযাব থেকে, আপনি ছাড়া আর কোনো হক ইলাহ নেই।',
        sourceReference: 'Shaykh Ahmadullah, Abu Dawud: 5090',
        benefitNote: 'The Prophet (ﷺ) used to regularly recite this dua.',
        sortOrder: 31,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_12',
        categoryId: 'dua_category_morning_evening',
        title: 'Asbahna wa asbahal mulku lillah',
        arabicText:
            'اَصْبَحْنَا وَاَصْبَحَ الْمُلْكُ لِلّٰهِ وَالْحَمْدُ لِلّٰهِ ، لَاۤ اِلٰهَ اِلَّا اللّٰهُ وَحْدَهٗ لَا شَرِيْكَ لَهٗ ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلٰى كُلِّ شَيْءٍ قَدِيْرٌ ، رَبِّ اَسْاَلُكَ خَيْرَ مَا فِيْ هٰذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهٗ ، وَاَعُوْذُ بِكَ مِنْ شَرِّ مَا فِيْ هٰذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهٗ ، رَبِّ اَعُوْذُ بِكَ مِنَ الْكَسَلِ وَسُوْٓءِ الْكِبَرِ ، رَبِّ اَعُوْذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ',
        transliteration:
            'Asbahna wa asbahal mulku lillah, wal-hamdu lillah. La ilaha illallahu wahdahu la sharika lah, lahul mulku wa lahul hamd, wa huwa \'ala kulli shay\'in qadir. Rabbi as\'aluka khayra ma fi hadhal-yawm wa khayra ma ba\'dah, wa a\'udhu bika min sharri ma fi hadhal-yawm wa sharri ma ba\'dah. Rabbi a\'udhu bika minal-kasali wa su\'il-kibar. Rabbi a\'udhu bika min \'adhabin fin-nar wa \'adhabin fil-qabr.\n\n(In the evening say: Amsayna wa amsal mulku lillah ... Rabbi as\'aluka khayra ma fi hadhihil-laylah ... wa a\'udhu bika min sharri ma fi hadhihil-laylah ...)',
        englishMeaning:
            'We have entered the morning and the whole dominion belongs to Allah. All praise is for Allah. There is no true god but Allah alone, without partner. His is the dominion and His is the praise, and He is Able to do all things. O our Lord, I ask You for the good of this day and the good that comes after it, and I seek refuge in You from the evil of this day and the evil that comes after it. O my Lord, I seek refuge in You from laziness and the hardships of old age. O my Lord, I seek refuge in You from punishment in the Fire and punishment in the grave.\n\n(In the evening, say: We have entered the evening ... and the meaning is adjusted for evening.)',
        banglaMeaning:
            'আমরা সকালে উপনীত হয়েছি এবং সৃষ্টিরাজ্যের সবকিছু আল্লাহর অনুগ্রহে দিনের মধ্যে প্রবেশ করেছে। সকল প্রশংসা আল্লাহর। আল্লাহ ছাড়া কোনো হক মাবুদ নেই, তিনি একক, তাঁর কোনো শরীক নেই। রাজত্ব তাঁরই এবং প্রশংসা তাঁরই। আর তিনি সব কিছুর ওপর ক্ষমতাবান। হে আমাদের প্রভু, আমি আপনার কাছে চাচ্ছি এ দিবসের মধ্যে যত কল্যাণ ও মঙ্গল রয়েছে তা এবং এ দিবসের পরে যত কল্যাণ রয়েছে, সেগুলোও। আর আমি আপনার আশ্রয় গ্রহণ করছি সকল অমঙ্গল ও অকল্যাণ থেকে যা এ দিবসের মধ্যে রয়েছে এবং যা তার পরে রয়েছে। হে আমার প্রভু, আমি আপনার আশ্রয় গ্রহণ করছি অলসতা থেকে ও বার্ধক্যের কষ্ট থেকে। হে আমার প্রভু, আমি আপনার আশ্রয় গ্রহণ করছি জাহান্নামের শান্তি থেকে এবং কবরের শান্তি থেকে।\n\n(সন্ধ্যায় অর্থ: আমরা সন্ধ্যায় উপনীত হয়েছি... এ রাতের মধ্যে যত কল্যাণ ও মঙ্গল রয়েছে তা এবং এ রাতের পরে যত কল্যাণ রয়েছে...)',
        sourceReference:
            'Shaykh Ahmadullah, Sahih Muslim: 2723, Jami` at-Tirmidhi: 3390',
        benefitNote:
            'The Prophet (ﷺ) used to recite this regularly in the morning and evening.',
        sortOrder: 32,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_13',
        categoryId: 'dua_category_morning_evening',
        title: 'Subhanallahi wa bihamdih',
        arabicText: 'سُبْحَانَ اللّٰهِ وَبِحَمْدِهٖ',
        transliteration: 'Subhanallahi wa bihamdih.',
        englishMeaning: 'Glory is to Allah and all praise is to Him.',
        banglaMeaning: 'আল্লাহর পবিত্রতা বর্ণনা করছি এবং তাঁর প্রশংসা করছি।',
        sourceReference: 'Shaykh Ahmadullah, Sahih Muslim: 2692',
        benefitNote:
            'Whoever says this 100 times in the morning and evening will come on the Day of Judgment with no one having done better than him in reward, except someone who said the same or more. In another narration, his sins will be forgiven even if they are like the foam of the sea.',
        sortOrder: 33,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_14',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #14 — Allahumma fatiras-samawati',
        arabicText:
            'اَللّٰهُمَّ فَاطِرَ السَّمٰوٰتِ وَالْاَرْضِ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ لَاۤ اِلٰهَ اِلَّاۤ اَنْتَ رَبَّ كُلِّ شَيْءٍ وَّمَلِيْكَهٗ ، اَعُوْذُ بِكَ مِنْ شَرِّ نَفْسِيْ وَمِنْ شَرِّ الشَّيْطٰنِ وَشِرْكِهٖ وَاَنْ اَقْتَرِفَ عَلٰى نَفْسِيْ سُوْٓءًا اَوْ اَجُرَّهٗۤ اِلٰى مُسْلِمٍ',
        transliteration:
            'Allahumma fatiras-samawati wal-ard, \'alimal-ghaybi wash-shahadah, la ilaha illa anta rabba kulli shay\'in wa malikah. A\'udhu bika min sharri nafsi wa min sharrish-shaytani wa shirkihi, wa an aqtarifa \'ala nafsi su\'an aw ajurrahu ila muslim.',
        englishMeaning:
            'O Allah, Creator of the heavens and the earth, Knower of the unseen and the seen, there is no true god except You, Lord and Sovereign of all things. I seek refuge in You from the evil of my own self, from the evil of Shaytan and his traps, and from committing wrong against myself or bringing it upon a Muslim.',
        banglaMeaning:
            'হে আল্লাহ, হে আসমানসমূহ ও যমীনের স্রষ্টা, হে অদৃশ্য ও প্রকাশ্যের জ্ঞানী, হে সব কিছুর রব ও মালিক, আপনি ছাড়া আর কোনো হক ইলাহ নেই। আমি আপনার কাছে আশ্রয় চাই আমার আত্মার অনিষ্ট থেকে, শয়তানের অনিষ্ট থেকে ও তার ফাঁদ থেকে। আরো আশ্রয় চাই, আমার নিজের প্রতি কোনো অন্যায় করা অথবা কোনো মুসলিমের ওপর তা চাপিয়ে দেওয়া থেকে।',
        sourceReference:
            'Shaykh Ahmadullah, al-Adab al-Mufrad: 1204, Musnad Ahmad: 6851',
        benefitNote:
            'The Messenger of Allah (ﷺ) taught this dua to Abu Bakr as-Siddiq (RA) and instructed him to recite it every morning and evening.',
        sortOrder: 34,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_15',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #15 — Ya Hayyu Ya Qayyum',
        arabicText:
            'يَا حَيُّ يَا قَيُّوْمُ بِرَحْمَتِكَ اَسْتَغِيْثُ ، اَصْلِحْ لِيْ شَاْنِيْ كُلَّهٗ وَلَا تَكِلْنِيْۤ اِلٰى نَفْسِيْ طَرْفَةَ عَيْنٍ',
        transliteration:
            'Ya Hayyu Ya Qayyumu bi-rahmatika astaghith, aslih li sha\'ni kullahu wa la takilni ila nafsi tarfata \'ayn.',
        englishMeaning:
            'O Ever-Living, O Sustainer of all! By Your mercy I seek help. Set right all my affairs, and do not leave me to myself even for the blink of an eye.',
        banglaMeaning:
            'হে চিরঞ্জীব, হে চিরস্থায়ী! আমি আপনার অনুগ্রহে সাহায্য-উদ্ধার কামনা করি, আপনি আমার সার্বিক অবস্থা সংশোধন করে দিন, আর আমাকে আমার নিজের কাছে এক পলকের জন্যও সোপর্দ করবেন না।',
        sourceReference: 'Shaykh Ahmadullah, al-Hakim: 2000',
        benefitNote:
            'The Prophet (ﷺ) instructed Fatimah (RA) to recite this every morning and evening.',
        sortOrder: 35,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_16',
        categoryId: 'dua_category_morning_evening',
        title:
            'Morning & evening dhikr #16 — Allahumma ma asbaha bi min ni\'matin',
        arabicText:
            'اَللّٰهُمَّ مَاۤ اَصْبَحَ بِيْ مِنْ نِّعْمَةٍ اَوْ بِاَحَدٍ مِّنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيْكَ لَكَ ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ',
        transliteration:
            'Allahumma ma asbaha bi min ni\'matin aw bi-ahadin min khalqika faminka wahdaka la sharika lak, fa lakal-hamdu wa lakash-shukr.\n\n(Note: In the evening, say \'amsa\' instead of \'asbaha\')',
        englishMeaning:
            'O Allah, whatever blessing I or any of Your creation has risen upon this morning is from You alone, without partner. So for You is all praise and all gratitude.\n\n(In the evening: ... entered upon this evening...)',
        banglaMeaning:
            'হে আল্লাহ, আমি অথবা আপনার যে কোনো সৃষ্টি যে কোনো নিয়ামতসহ সকালে উপনীত হয়েছি, তা শুধুই আপনার তরফ থেকে, আপনার কোনো অংশীদার নেই। সুতরাং আপনার জন্যই প্রশংসা ও কৃতজ্ঞতা।',
        sourceReference: 'Shaykh Ahmadullah, Ibn Hibban: 861',
        benefitNote:
            'Saying this in the morning fulfills the gratitude to Allah for the entire day, and saying it in the evening fulfills the gratitude for the night.',
        sortOrder: 36,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_17',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #17 — Subhanallahi... \'adada khalqihi',
        arabicText:
            'سُبْحَانَ اللّٰهِ وَبِحَمْدِهٖ عَدَدَ خَلْقِهٖ وَرِضَا نَفْسِهٖ وَزِنَةَ عَرْشِهٖ وَمِدَادَ كَلِمٰتِهٖ',
        transliteration:
            'Subhanallahi wa bihamdihi, \'adada khalqihi, wa ridha nafsihi, wa zinata \'arshihi, wa midada kalimatihi.',
        englishMeaning:
            'Glory is to Allah and all praise is to Him, to the number of His creation, to the extent of His pleasure, to the weight of His Throne, and to the extent of His words.',
        banglaMeaning:
            'আমি আল্লাহর প্রশংসাসহ পবিত্রতা ও মহিমা ঘোষণা করছি, তাঁর সৃষ্টির সংখ্যার সমান, তাঁর নিজের সন্তোষের সমান, তাঁর আরশের ওজনের সমান ও তাঁর বাণীসমূহ লেখার কালি সমপরিমাণ।',
        sourceReference: 'Shaykh Ahmadullah, Sahih Muslim: 2726',
        benefitNote:
            'Saying this once after Fajr is more rewarding than sitting in dhikr for a long time. So alongside other adhkar, reciting this will earn double the reward, in sha Allah.',
        sortOrder: 37,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_18',
        categoryId: 'dua_category_morning_evening',
        title:
            'Morning & evening dhikr #18 — Allahumma inni as\'aluka ilman nafi\'an',
        arabicText:
            'اَللّٰهُمَّ اِنِّيْۤ اَسْاَلُكَ عِلْمًا نَّافِعًا وَّرِزْقًا طَيِّبًا وَّعَمَلًا مُّتَقَبَّلًا',
        transliteration:
            'Allahumma inni as\'aluka \'ilman nafi\'an, wa rizqan tayyiban, wa \'amalan mutaqabbalan.',
        englishMeaning:
            'O Allah, I ask You for beneficial knowledge, good provision, and accepted deeds.',
        banglaMeaning:
            'হে আল্লাহ, আমি আপনার কাছে উপকারী জ্ঞান এবং হালাল রিযিক ও কবুলযোগ্য আমল চাই।',
        sourceReference: 'Shaykh Ahmadullah, Ibn Majah: 925',
        benefitNote:
            'The Messenger of Allah (ﷺ) used to say this after the Fajr prayer.',
        sortOrder: 38,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_19',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #19 — Asbahna \'ala fitratil Islam',
        arabicText:
            'اَصْبَحْنَا عَلٰى فِطْرَةِ الْاِسْلَامِ وَعَلٰى كَلِمَةِ الْاِخْلَاصِ وَعَلٰى دِيْنِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللّٰهُ عَلَيْهِ وَسَلَّمَ وَعَلٰى مِلَّةِ اَبِيْنَاۤ اِبْرٰهِيْمَ حَنِيْفًا مُّسْلِمًا وَّمَا كَانَ مِنَ الْمُشْرِكِيْنَ',
        transliteration:
            'Asbahna \'ala fitratil-Islam, wa \'ala kalimatil-ikhlas, wa \'ala dini nabiyyina Muhammadin sallallahu \'alayhi wa sallam, wa \'ala millati abina Ibrahima hanifam-muslima. Wa ma kana minal-mushrikin.\n\n(Note: In the evening, say \'amsayna\' instead of \'asbahna\')',
        englishMeaning:
            'We have entered the morning upon the natural religion of Islam, upon the word of sincerity (tawhid), upon the religion of our Prophet Muhammad (ﷺ), and upon the way of our father Ibrahim — upright and Muslim. And he was not among the polytheists.\n\n(In the evening: We have entered the evening...)',
        banglaMeaning:
            'আমরা সকাল যাপন করেছি ইসলামের প্রকৃতির ওপর, ইখলাসের বাণী (তাওহীদ)-এর ওপর এবং আমাদের নবী মুহাম্মাদ-এর দীনের ওপর ও আমাদের পিতা ইবরাহীমের আদর্শের ওপর- যিনি ছিলেন একনিষ্ঠ মুসলিম, তিনি মুশরিকদের অন্তর্ভুক্ত ছিলেন না।\n\n(সন্ধ্যায় অর্থ: আমরা সন্ধ্যায় উপনীত হলাম বলতে হবে।)',
        sourceReference: 'Shaykh Ahmadullah, Musnad Ahmad: 15363',
        benefitNote: 'The Prophet (ﷺ) used to recite this regularly.',
        sortOrder: 39,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_20',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #20 — Radhitu billahi rabba',
        arabicText:
            'رَضِيْتُ بِاللّٰهِ رَبًّا وَّبِالْاِسْلَامِ دِيْنًا وَّبِمُحَمَّدٍ نَبِيًّا',
        transliteration:
            'Radhitu billahi rabba, wa bil-islami dina, wa bi-Muhammadin nabiyya.',
        englishMeaning:
            'I am pleased with Allah as my Lord, Islam as my religion, and Muhammad as my Prophet.',
        banglaMeaning:
            'আমি সন্তুষ্টচিত্তে আল্লাহকে রব, ইসলামকে দীন ও মুহাম্মাদ-কে নবীরূপে গ্রহণ করেছি।',
        sourceReference:
            'Shaykh Ahmadullah, al-Hakim: 1905, Ibn Majah: 3870, Ahmad',
        benefitNote:
            'Whoever says this 3 times in the morning and evening, it becomes Allah\'s right to make him pleased on the Day of Judgment.',
        sortOrder: 40,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_21',
        categoryId: 'dua_category_morning_evening',
        title: 'Morning & evening dhikr #21 — Allahumma bika asbahna',
        arabicText:
            'اَللّٰهُمَّ بِكَ اَصْبَحْنَا وَبِكَ اَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوْتُ وَاِلَيْكَ النُّشُوْرُ',
        transliteration:
            'Allahumma bika asbahna, wa bika amsayna, wa bika nahya, wa bika namutu, wa ilaykan-nushur.\n\n(In the evening: Allahumma bika amsayna, wa bika asbahna, wa bika nahya, wa bika namutu, wa ilaykal-masir.)',
        englishMeaning:
            'O Allah, by Your grace we have entered the morning and by Your grace we enter the evening. By Your grace we live and by Your will we die, and to You is the resurrection.\n\n(In the evening: O Allah, by Your grace we have entered the evening and by Your grace we enter the morning. By Your grace we live and by Your will we die, and to You is the return.)',
        banglaMeaning:
            'হে আল্লাহ, আমরা আপনার অনুগ্রহে সকালে উপনীত হয়েছি এবং আপনারই অনুগ্রহে আমরা সন্ধ্যায় উপনীত হয়েছি। আর আপনার করুণায় আমরা জীবিত থাকি, আপনার ইচ্ছায়ই আমরা মৃত্যুবরণ করব; আর আপনার কাছেই পুনরুত্থিত হব।\n\n(সন্ধ্যায় অর্থ: হে আল্লাহ, আমরা আপনার অনুগ্রহে সন্ধ্যায় উপনীত হয়েছি এবং আপনারই অনুগ্রহে আমরা সকালে উপনীত হয়েছি। আর আপনার করুণায় আমরা জীবিত থাকি, আপনার ইচ্ছায়ই আমরা মৃত্যুবরণ করব; আর আপনার দিকেই প্রত্যাবর্তিত হব।)',
        sourceReference: 'Shaykh Ahmadullah, Tirmidhi: 3391, Ibn Majah: 3868',
        benefitNote: 'The Prophet (ﷺ) encouraged reciting this dua.',
        sortOrder: 41,
        now: now,
      ),
      _duaEntry(
        id: 'dua_ahmadullah_22',
        categoryId: 'dua_category_morning_evening',
        title:
            'Morning & evening dhikr #22 — Tasbih (Subhanallah, Alhamdulillah, Allahu Akbar)',
        arabicText: 'سُبْحَانَ اللّٰهِ\nاَلْحَمْدُ لِلّٰهِ\nاَللّٰهُ اَكْبَرُ',
        transliteration:
            '(1) Subhanallah. (2) Alhamdulillah. (3) Allahu Akbar.',
        englishMeaning:
            '(1) Glory be to Allah.\n(2) All praise is for Allah.\n(3) Allah is the Greatest.',
        banglaMeaning:
            '(১) আল্লাহর পবিত্রতা বর্ণনা করছি।\n(২) সকল প্রশংসা আল্লাহর।\n(৩) আল্লাহ সবচেয়ে মহান।',
        sourceReference:
            'Shaykh Ahmadullah, at-Targhib wat-Tarhib: 974, Sunan al-Kubra: 10588',
        benefitNote:
            'Subhanallah: Better than giving 100 camels in the way of Allah.\nAlhamdulillah: Better than giving 100 horses with riders for jihad.\nAllahu Akbar: Better than freeing 100 slaves.',
        sortOrder: 42,
        now: now,
      ),

      _duaEntry(
        id: 'dua_daily_waking_up',
        categoryId: 'dua_category_morning_evening',
        title: 'Dua for Waking Up',
        arabicText:
            'اَلْحَمْدُ لِلّٰهِ الَّذِيْ أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُوْرُ',
        transliteration:
            'Alhamdu lillahil-ladhi ahyana ba\'da ma amatana wa-ilayhin-nushur.',
        englishMeaning:
            'All praise is for Allah who gave us life after having taken it from us and unto Him is the resurrection.',
        banglaMeaning:
            'সকল প্রশংসা আল্লাহর জন্য যিনি মৃত্যুর পর আমাদের জীবন দান করেছেন এবং তাঁর কাছেই প্রত্যাবর্তন।',
        sourceReference: 'Hisnul Muslim, Bukhari',
        benefitNote:
            'Recite immediately upon waking up to thank Allah for a new day.',
        sortOrder: 100,
        now: now,
      ),
      _duaEntry(
        id: 'dua_daily_entering_house',
        categoryId: 'dua_category_morning_evening',
        title: 'Entering the House',
        arabicText:
            'بِسْمِ اللَّهِ وَلَجْنَا، وَبِسْمِ اللَّهِ خَرَجْنَا، وَعَلَى رَبِّنَا تَوَكَّلْنَا',
        transliteration:
            'Bismillahi walajna, wa bismillahi kharajna, wa \'ala Rabbina tawakkalna.',
        englishMeaning:
            'In the name of Allah we enter and in the name of Allah we leave, and upon our Lord we place our trust.',
        banglaMeaning:
            'আল্লাহর নামে প্রবেশ করছি, আল্লাহর নামে বের হচ্ছি এবং আমাদের রবের ওপর ভরসা করছি।',
        sourceReference: 'Hisnul Muslim, Abu Dawud',
        benefitNote: 'Brings blessings to the home and keeps Shaytan away.',
        sortOrder: 101,
        now: now,
      ),
      _duaEntry(
        id: 'dua_daily_leaving_house',
        categoryId: 'dua_category_morning_evening',
        title: 'Leaving the House',
        arabicText:
            'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
        transliteration:
            'Bismillahi tawakkaltu \'alallah, wa la hawla wa la quwwata illa billah.',
        englishMeaning:
            'In the name of Allah, I place my trust in Allah, and there is no might nor power except with Allah.',
        banglaMeaning:
            'আল্লাহর নামে, আমি আল্লাহর উপর ভরসা করলাম, এবং আল্লাহর সাহায্য ছাড়া কোনো ক্ষমতা বা শক্তি নেই।',
        sourceReference: 'Hisnul Muslim, Tirmidhi',
        benefitNote: 'Provides protection from harm while outside the home.',
        sortOrder: 102,
        now: now,
      ),
    ];

    final missingEntries = allEntries
        .where((e) => !existingIds.contains(e.id.value))
        .toList();

    if (missingEntries.isNotEmpty) {
      await batch((batch) {
        batch.insertAll(duaEntries, missingEntries);
      });
    }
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
