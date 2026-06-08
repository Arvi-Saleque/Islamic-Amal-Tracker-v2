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
        id: "quranic_dua_fatihah_001_001_bismillah",
        categoryId: 'dua_category_quranic',
        title: "Beginning in the Name of Allah",
        arabicText: "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ",
        transliteration: "Bismillahir-Rahmanir-Raheem",
        englishMeaning:
            "In the Name of Allah, the Most Compassionate, the Most Merciful.",
        banglaMeaning:
            "আল্লাহর নামে শুরু করছি, যিনি পরম দয়ালু, অতিশয় মেহেরবান।",
        sourceReference: "Surah Al-Fatihah 1:1",
        benefitNote:
            "This is a foundational Quranic invocation for beginning good actions.",
        metadataJson: r'''{
  "id": "quranic_dua_fatihah_001_001_bismillah",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "আল্লাহর নামে শুরু",
  "heading_en": "Beginning in the Name of Allah",
  "short_meaning_bn": "আল্লাহর নামে কাজ শুরু করার কুরআনিক বাক্য",
  "short_meaning_en": "A Quranic invocation for beginning in Allah's name",
  "arabic": "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
  "arabic_uthmani": "بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ",
  "arabic_normalized": "بسم الله الرحمن الرحيم",
  "transliteration_bn": "বিসমিল্লাহির রাহমানির রাহীম",
  "transliteration_en": "Bismillahir-Rahmanir-Raheem",
  "meaning_bn": "আল্লাহর নামে শুরু করছি, যিনি পরম দয়ালু, অতিশয় মেহেরবান।",
  "meaning_en": "In the Name of Allah, the Most Compassionate, the Most Merciful.",
  "reference_text": "সূরা আল-ফাতিহা ১:১",
  "reference_text_en": "Surah Al-Fatihah 1:1",
  "surah_no": 1,
  "surah_name_bn": "আল-ফাতিহা",
  "surah_name_en": "Al-Fatihah",
  "surah_name_ar": "الفاتحة",
  "ayah_start": 1,
  "ayah_end": 1,
  "juz_no": 1,
  "source_scope": "full_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "সূরা আল-ফাতিহার শুরুতে আল্লাহর নামে শুরু করার এই বাক্য এসেছে।",
  "ayah_context_en": "This phrase opens Surah Al-Fatihah and invokes Allah's name and mercy.",
  "category": "Invocation",
  "category_bn": "আল্লাহর নামে শুরু",
  "dua_type": "invocation",
  "filter_tags": [
    "Daily",
    "Short",
    "Beginning",
    "Easy"
  ],
  "search_tags_bn": [
    "বিসমিল্লাহ",
    "আল্লাহর নামে",
    "শুরু",
    "রহমান",
    "রহিম",
    "দয়া"
  ],
  "search_tags_banglish": [
    "bismillah",
    "bismillahir rahmanir rahim",
    "allah er name",
    "shuru",
    "rahman",
    "rahim"
  ],
  "search_tags_en": [
    "bismillah",
    "beginning",
    "in the name of Allah",
    "mercy",
    "compassionate",
    "merciful"
  ],
  "note_bn": "কোনো ভালো কাজ শুরু করার আগে এই বাক্য পড়া মুসলিম জীবনের মৌলিক আদব।",
  "note_en": "This is a foundational Quranic invocation for beginning good actions.",
  "when_to_read_bn": "যেকোনো ভালো কাজ শুরু করার আগে।",
  "when_to_read_en": "Before beginning any good action.",
  "benefit_summary_bn": "কাজের শুরুতে আল্লাহর নাম ও রহমত স্মরণ করা।",
  "benefit_summary_en": "Remembering Allah's name and mercy at the beginning of an action.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-fatihah/1",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 10,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 10,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_fatihah_001_002_praise_allah",
        categoryId: 'dua_category_quranic',
        title: "Praise of Allah",
        arabicText: "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ",
        transliteration: "Alhamdu lillahi Rabbil-‘Alameen",
        englishMeaning: "All praise is for Allah, Lord of all worlds.",
        banglaMeaning: "সব প্রশংসা আল্লাহর জন্য, যিনি সমগ্র জগতের রব।",
        sourceReference: "Surah Al-Fatihah 1:2",
        benefitNote:
            "This is not a direct request, but praising Allah is a core etiquette of dua.",
        metadataJson: r'''{
  "id": "quranic_dua_fatihah_001_002_praise_allah",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "আল্লাহর প্রশংসা",
  "heading_en": "Praise of Allah",
  "short_meaning_bn": "সব প্রশংসা আল্লাহর জন্য",
  "short_meaning_en": "All praise belongs to Allah",
  "arabic": "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
  "arabic_uthmani": "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ",
  "arabic_normalized": "الحمد لله رب العالمين",
  "transliteration_bn": "আলহামদু লিল্লাহি রব্বিল আলামীন",
  "transliteration_en": "Alhamdu lillahi Rabbil-‘Alameen",
  "meaning_bn": "সব প্রশংসা আল্লাহর জন্য, যিনি সমগ্র জগতের রব।",
  "meaning_en": "All praise is for Allah, Lord of all worlds.",
  "reference_text": "সূরা আল-ফাতিহা ১:২",
  "reference_text_en": "Surah Al-Fatihah 1:2",
  "surah_no": 1,
  "surah_name_bn": "আল-ফাতিহা",
  "surah_name_en": "Al-Fatihah",
  "surah_name_ar": "الفاتحة",
  "ayah_start": 2,
  "ayah_end": 2,
  "juz_no": 1,
  "source_scope": "full_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "সূরা আল-ফাতিহায় আল্লাহর প্রশংসা দিয়ে বান্দার বক্তব্য শুরু হয়েছে।",
  "ayah_context_en": "Surah Al-Fatihah begins the servant's address with praise of Allah.",
  "category": "Praise",
  "category_bn": "প্রশংসা",
  "dua_type": "praise",
  "filter_tags": [
    "Daily",
    "Salah",
    "Short",
    "Gratitude"
  ],
  "search_tags_bn": [
    "আলহামদুলিল্লাহ",
    "প্রশংসা",
    "হামদ",
    "রব",
    "আলামীন",
    "কৃতজ্ঞতা"
  ],
  "search_tags_banglish": [
    "alhamdulillah",
    "alhamdu lillah",
    "proshongsha",
    "hamd",
    "rabbil alamin",
    "kritoggota"
  ],
  "search_tags_en": [
    "praise",
    "gratitude",
    "all praise",
    "lord of the worlds",
    "hamd"
  ],
  "note_bn": "এটি সরাসরি চাওয়া নয়, কিন্তু দোয়ার আদবের গুরুত্বপূর্ণ অংশ হলো আল্লাহর প্রশংসা।",
  "note_en": "This is not a direct request, but praising Allah is a core etiquette of dua.",
  "when_to_read_bn": "নামাজে, যিকিরে, কৃতজ্ঞতার মুহূর্তে।",
  "when_to_read_en": "In salah, dhikr, and moments of gratitude.",
  "benefit_summary_bn": "আল্লাহকে রব হিসেবে স্বীকার করে তাঁর প্রশংসা করা।",
  "benefit_summary_en": "Praising Allah and recognizing Him as Lord of all worlds.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-fatihah/2",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 20,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 20,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_fatihah_001_005_worship_help",
        categoryId: 'dua_category_quranic',
        title: "Worshipping Allah Alone and Seeking His Help",
        arabicText: "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
        transliteration: "Iyyaka na‘budu wa iyyaka nasta‘een",
        englishMeaning: "You alone we worship and You alone we ask for help.",
        banglaMeaning:
            "আমরা শুধু আপনারই ইবাদত করি এবং শুধু আপনার কাছেই সাহায্য চাই।",
        sourceReference: "Surah Al-Fatihah 1:5",
        benefitNote:
            "This phrase combines creed, worship, and seeking divine help.",
        metadataJson: r'''{
  "id": "quranic_dua_fatihah_001_005_worship_help",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "শুধু আল্লাহর ইবাদত ও সাহায্য চাওয়া",
  "heading_en": "Worshipping Allah Alone and Seeking His Help",
  "short_meaning_bn": "শুধু আল্লাহর ইবাদত ও তাঁর কাছেই সাহায্য চাওয়া",
  "short_meaning_en": "Worshipping Allah alone and seeking help from Him alone",
  "arabic": "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
  "arabic_uthmani": "إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ",
  "arabic_normalized": "اياك نعبد واياك نستعين",
  "transliteration_bn": "ইয়্যাকা না‘বুদু ওয়া ইয়্যাকা নাস্তাঈন",
  "transliteration_en": "Iyyaka na‘budu wa iyyaka nasta‘een",
  "meaning_bn": "আমরা শুধু আপনারই ইবাদত করি এবং শুধু আপনার কাছেই সাহায্য চাই।",
  "meaning_en": "You alone we worship and You alone we ask for help.",
  "reference_text": "সূরা আল-ফাতিহা ১:৫",
  "reference_text_en": "Surah Al-Fatihah 1:5",
  "surah_no": 1,
  "surah_name_bn": "আল-ফাতিহা",
  "surah_name_en": "Al-Fatihah",
  "surah_name_ar": "الفاتحة",
  "ayah_start": 5,
  "ayah_end": 5,
  "juz_no": 1,
  "source_scope": "full_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "এটি সূরা আল-ফাতিহার কেন্দ্রীয় ঘোষণা: ইবাদত শুধু আল্লাহর জন্য এবং সাহায্য শুধু তাঁর কাছেই চাওয়া।",
  "ayah_context_en": "This is a central declaration in Al-Fatihah: worship is for Allah alone and help is sought from Him alone.",
  "category": "Worship",
  "category_bn": "ইবাদত ও সাহায্য",
  "dua_type": "seeking_help",
  "filter_tags": [
    "Daily",
    "Salah",
    "Tawheed",
    "Short"
  ],
  "search_tags_bn": [
    "ইবাদত",
    "সাহায্য",
    "আল্লাহর সাহায্য",
    "তাওহীদ",
    "নামাজ",
    "ফাতিহা"
  ],
  "search_tags_banglish": [
    "ibadat",
    "sahajjo",
    "allah er sahajjo",
    "tawheed",
    "namaz",
    "fatihah",
    "iyyaka"
  ],
  "search_tags_en": [
    "worship",
    "help",
    "Allah alone",
    "tawheed",
    "salah",
    "fatihah"
  ],
  "note_bn": "এটি দোয়া ও আকীদা—দুটোরই শক্তিশালী বাক্য।",
  "note_en": "This phrase combines creed, worship, and seeking divine help.",
  "when_to_read_bn": "নামাজে সূরা ফাতিহা পড়ার সময় এবং আল্লাহর সাহায্য চাওয়ার মুহূর্তে।",
  "when_to_read_en": "During Al-Fatihah in salah and when seeking Allah's help.",
  "benefit_summary_bn": "বান্দা নিজের ইবাদত ও নির্ভরতা একমাত্র আল্লাহর জন্য ঘোষণা করে।",
  "benefit_summary_en": "The servant declares worship and dependence upon Allah alone.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-fatihah/5",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 30,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 30,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_fatihah_001_006_007_guidance",
        categoryId: 'dua_category_quranic',
        title: "Dua for Guidance",
        arabicText:
            "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ",
        transliteration:
            "Ihdinas-siratal-mustaqeem. Siratal-ladheena an‘amta ‘alayhim, ghayril-maghdubi ‘alayhim wa lad-dalleen",
        englishMeaning:
            "Guide us along the Straight Path, the path of those You have blessed—not those You are displeased with, nor those who are astray.",
        banglaMeaning:
            "আমাদের সরল পথে পরিচালিত করুন—তাদের পথে, যাদের ওপর আপনি অনুগ্রহ করেছেন; তাদের পথে নয় যারা গজবপ্রাপ্ত, আর তাদের পথেও নয় যারা পথভ্রষ্ট।",
        sourceReference: "Surah Al-Fatihah 1:6–7",
        benefitNote:
            "This is one of the most frequently recited Quranic duas for guidance.",
        metadataJson: r'''{
  "id": "quranic_dua_fatihah_001_006_007_guidance",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "হিদায়াতের দোয়া",
  "heading_en": "Dua for Guidance",
  "short_meaning_bn": "সরল পথে চলার দোয়া",
  "short_meaning_en": "A dua for being guided to the straight path",
  "arabic": "اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ",
  "arabic_uthmani": "ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ",
  "arabic_normalized": "اهدنا الصراط المستقيم صراط الذين انعمت عليهم غير المغضوب عليهم ولا الضالين",
  "transliteration_bn": "ইহদিনাস সিরাতাল মুস্তাকীম। সিরাতাল্লাযীনা আন‘আমতা ‘আলাইহিম, গইরিল মাগদূবি ‘আলাইহিম ওয়ালাদ্দল্লীন",
  "transliteration_en": "Ihdinas-siratal-mustaqeem. Siratal-ladheena an‘amta ‘alayhim, ghayril-maghdubi ‘alayhim wa lad-dalleen",
  "meaning_bn": "আমাদের সরল পথে পরিচালিত করুন—তাদের পথে, যাদের ওপর আপনি অনুগ্রহ করেছেন; তাদের পথে নয় যারা গজবপ্রাপ্ত, আর তাদের পথেও নয় যারা পথভ্রষ্ট।",
  "meaning_en": "Guide us along the Straight Path, the path of those You have blessed—not those You are displeased with, nor those who are astray.",
  "reference_text": "সূরা আল-ফাতিহা ১:৬–৭",
  "reference_text_en": "Surah Al-Fatihah 1:6–7",
  "surah_no": 1,
  "surah_name_bn": "আল-ফাতিহা",
  "surah_name_en": "Al-Fatihah",
  "surah_name_ar": "الفاتحة",
  "ayah_start": 6,
  "ayah_end": 7,
  "juz_no": 1,
  "source_scope": "multi_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "সূরা আল-ফাতিহার শেষ অংশে বান্দা আল্লাহর কাছে সরল পথের হিদায়াত চায়।",
  "ayah_context_en": "The closing part of Al-Fatihah asks Allah for guidance to the straight path.",
  "category": "Guidance",
  "category_bn": "হিদায়াত",
  "dua_type": "direct_dua",
  "filter_tags": [
    "Daily",
    "Salah",
    "Guidance",
    "High Priority"
  ],
  "search_tags_bn": [
    "হিদায়াত",
    "সিরাত",
    "সরল পথ",
    "সোজা পথ",
    "গজব",
    "পথভ্রষ্ট",
    "ফাতিহা"
  ],
  "search_tags_banglish": [
    "hidayat",
    "hedayet",
    "siratal mustaqim",
    "soja poth",
    "sorol poth",
    "fatihah",
    "gumrah"
  ],
  "search_tags_en": [
    "guidance",
    "straight path",
    "siratal mustaqim",
    "misguidance",
    "fatihah",
    "salah"
  ],
  "note_bn": "এটি কুরআনের সবচেয়ে নিয়মিত পঠিত হিদায়াতের দোয়া।",
  "note_en": "This is one of the most frequently recited Quranic duas for guidance.",
  "when_to_read_bn": "নামাজে সূরা ফাতিহা পড়ার সময় এবং যেকোনো হিদায়াতের প্রয়োজনের মুহূর্তে।",
  "when_to_read_en": "During Al-Fatihah in salah and whenever seeking guidance.",
  "benefit_summary_bn": "আল্লাহর কাছে সঠিক পথ, নেককারদের পথ এবং পথভ্রষ্টতা থেকে বাঁচার দোয়া।",
  "benefit_summary_en": "Asking Allah for the right path and protection from misguidance.",
  "length_type": "medium",
  "difficulty_level": "easy",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-fatihah/6-7",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 40,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 40,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_032_knowledge_humility",
        categoryId: 'dua_category_quranic',
        title: "Humility Before Allah in Knowledge",
        arabicText:
            "سُبْحَـٰنَكَ لَا عِلْمَ لَنَآ إِلَّا مَا عَلَّمْتَنَآ ۖ إِنَّكَ أَنتَ ٱلْعَلِيمُ ٱلْحَكِيمُ",
        transliteration:
            "Subhanaka la ‘ilma lana illa ma ‘allamtana, innaka Antal-‘Aleemul-Hakeem",
        englishMeaning:
            "Glory be to You. We have no knowledge except what You have taught us. Indeed, You are the All-Knowing, the All-Wise.",
        banglaMeaning:
            "আপনি পবিত্র। আপনি আমাদের যা শিখিয়েছেন, তা ছাড়া আমাদের কোনো জ্ঞান নেই। নিশ্চয়ই আপনি সর্বজ্ঞ, প্রজ্ঞাময়।",
        sourceReference: "Surah Al-Baqarah 2:32",
        benefitNote:
            "This Quranic phrase is meaningful for learning, study, and humility before Allah.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_032_knowledge_humility",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "জ্ঞান সম্পর্কে বিনয়ের দোয়া",
  "heading_en": "Humility Before Allah in Knowledge",
  "short_meaning_bn": "আল্লাহ যা শিখিয়েছেন, তার বাইরে আমাদের জ্ঞান নেই",
  "short_meaning_en": "We have no knowledge except what Allah has taught us",
  "arabic": "سُبْحَانَكَ لَا عِلْمَ لَنَا إِلَّا مَا عَلَّمْتَنَا إِنَّكَ أَنْتَ الْعَلِيمُ الْحَكِيمُ",
  "arabic_uthmani": "سُبْحَـٰنَكَ لَا عِلْمَ لَنَآ إِلَّا مَا عَلَّمْتَنَآ ۖ إِنَّكَ أَنتَ ٱلْعَلِيمُ ٱلْحَكِيمُ",
  "arabic_normalized": "سبحانك لا علم لنا الا ما علمتنا انك انت العليم الحكيم",
  "transliteration_bn": "সুবহানাকা লা ‘ইলমা লানা ইল্লা মা ‘আল্লামতানা, ইন্নাকা আনতাল ‘আলীমুল হাকীম",
  "transliteration_en": "Subhanaka la ‘ilma lana illa ma ‘allamtana, innaka Antal-‘Aleemul-Hakeem",
  "meaning_bn": "আপনি পবিত্র। আপনি আমাদের যা শিখিয়েছেন, তা ছাড়া আমাদের কোনো জ্ঞান নেই। নিশ্চয়ই আপনি সর্বজ্ঞ, প্রজ্ঞাময়।",
  "meaning_en": "Glory be to You. We have no knowledge except what You have taught us. Indeed, You are the All-Knowing, the All-Wise.",
  "reference_text": "সূরা আল-বাকারা ২:৩২",
  "reference_text_en": "Surah Al-Baqarah 2:32",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 32,
  "ayah_end": 32,
  "juz_no": 1,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "ফেরেশতারা আল্লাহর সামনে নিজেদের জ্ঞানের সীমাবদ্ধতা স্বীকার করে এই কথা বলেছিলেন।",
  "ayah_context_en": "The angels said this, acknowledging the limits of their knowledge before Allah.",
  "category": "Knowledge",
  "category_bn": "জ্ঞান",
  "dua_type": "tasbih",
  "filter_tags": [
    "Study",
    "Knowledge",
    "Humility",
    "Medium"
  ],
  "search_tags_bn": [
    "জ্ঞান",
    "ইলম",
    "শিক্ষা",
    "পড়া",
    "পরীক্ষা",
    "বিনয়",
    "ফেরেশতা",
    "সুবহানাকা"
  ],
  "search_tags_banglish": [
    "ilm",
    "gyaan",
    "knowledge",
    "study",
    "exam",
    "porashona",
    "subhanaka",
    "fereshta"
  ],
  "search_tags_en": [
    "knowledge",
    "study",
    "learning",
    "exam",
    "humility",
    "angels",
    "wisdom"
  ],
  "note_bn": "পড়া, শেখা, জ্ঞান অর্জন এবং বিনয়ের প্রসঙ্গে এই কুরআনিক বাক্যটি খুব অর্থবহ।",
  "note_en": "This Quranic phrase is meaningful for learning, study, and humility before Allah.",
  "when_to_read_bn": "পড়া, শেখা বা জ্ঞান অর্জনের আগে/পরে পড়া যায়।",
  "when_to_read_en": "Can be read before or after study and learning.",
  "benefit_summary_bn": "নিজের অক্ষমতা স্বীকার করে আল্লাহর জ্ঞান ও প্রজ্ঞার প্রশংসা করা।",
  "benefit_summary_en": "Acknowledging one's limits and praising Allah's knowledge and wisdom.",
  "length_type": "medium",
  "difficulty_level": "medium",
  "memorization_priority": "medium",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/32",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 50,
  "is_featured": false,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 50,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_058_hittah_forgiveness",
        categoryId: 'dua_category_quranic',
        title: "A Short Phrase for Seeking Forgiveness",
        arabicText: "حِطَّةٞ",
        transliteration: "Hittah",
        englishMeaning: "Absolve us / remove our sins.",
        banglaMeaning: "ক্ষমা চাই / আমাদের পাপ মোচন করুন।",
        sourceReference: "Surah Al-Baqarah 2:58",
        benefitNote:
            "This is not a full ayah; it is a commanded phrase within the ayah. It should be shown with context.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_058_hittah_forgiveness",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "ক্ষমা চাওয়ার সংক্ষিপ্ত বাক্য",
  "heading_en": "A Short Phrase for Seeking Forgiveness",
  "short_meaning_bn": "ক্ষমা চাই / আমাদের পাপ মোচন করুন",
  "short_meaning_en": "A brief phrase asking for absolution",
  "arabic": "حِطَّةٌ",
  "arabic_uthmani": "حِطَّةٞ",
  "arabic_normalized": "حطة",
  "transliteration_bn": "হিত্তাহ",
  "transliteration_en": "Hittah",
  "meaning_bn": "ক্ষমা চাই / আমাদের পাপ মোচন করুন।",
  "meaning_en": "Absolve us / remove our sins.",
  "reference_text": "সূরা আল-বাকারা ২:৫৮",
  "reference_text_en": "Surah Al-Baqarah 2:58",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 58,
  "ayah_end": 58,
  "juz_no": 1,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "বনী ইসরাঈলকে বিনয়ের সাথে দরজা দিয়ে প্রবেশ করতে এবং এই ক্ষমা চাওয়ার বাক্য বলতে নির্দেশ দেওয়া হয়েছিল।",
  "ayah_context_en": "The Children of Israel were commanded to enter humbly and say this phrase of absolution.",
  "category": "Forgiveness",
  "category_bn": "ক্ষমা",
  "dua_type": "commanded_phrase",
  "filter_tags": [
    "Forgiveness",
    "Short",
    "Repentance",
    "Easy"
  ],
  "search_tags_bn": [
    "ক্ষমা",
    "মাগফিরাত",
    "পাপ মোচন",
    "হিত্তাহ",
    "তাওবা",
    "বনী ইসরাঈল"
  ],
  "search_tags_banglish": [
    "khoma",
    "magfirat",
    "pap mochhon",
    "hittah",
    "tawbah",
    "tauba",
    "bani israel"
  ],
  "search_tags_en": [
    "forgiveness",
    "absolution",
    "repentance",
    "hittah",
    "sins",
    "humility"
  ],
  "note_bn": "এটি পূর্ণ আয়াত নয়; আয়াতের মধ্যে নির্দেশিত একটি সংক্ষিপ্ত ক্ষমা চাওয়ার বাক্য। Context ছাড়া user ভুল বুঝতে পারে, তাই note দেখানো জরুরি।",
  "note_en": "This is not a full ayah; it is a commanded phrase within the ayah. It should be shown with context.",
  "when_to_read_bn": "ক্ষমা ও বিনয়ের বিষয় শেখার সময়। সাধারণ দোয়া হিসেবে ব্যবহারের আগে scholar review প্রয়োজন।",
  "when_to_read_en": "Useful for studying forgiveness and humility; scholar review is recommended before presenting as a general daily dua.",
  "benefit_summary_bn": "আল্লাহর কাছে বিনয় ও ক্ষমা প্রার্থনার শিক্ষা।",
  "benefit_summary_en": "A lesson in humility and seeking forgiveness from Allah.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "low",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/58",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 60,
  "is_featured": false,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 60,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_067_refuge_ignorance",
        categoryId: 'dua_category_quranic',
        title: "Seeking Refuge from Ignorance",
        arabicText: "أَعُوذُ بِٱللَّهِ أَنْ أَكُونَ مِنَ ٱلْجَـٰهِلِينَ",
        transliteration: "A‘udhu billahi an akuna minal-jahileen",
        englishMeaning: "I seek refuge in Allah from being among the ignorant.",
        banglaMeaning:
            "আমি আল্লাহর কাছে আশ্রয় চাই, যেন আমি অজ্ঞদের অন্তর্ভুক্ত না হই।",
        sourceReference: "Surah Al-Baqarah 2:67",
        benefitNote:
            "This statement of Moses teaches refuge from ignorance, mockery, and foolish conduct.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_067_refuge_ignorance",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "অজ্ঞতা থেকে আশ্রয়ের দোয়া",
  "heading_en": "Seeking Refuge from Ignorance",
  "short_meaning_bn": "অজ্ঞদের অন্তর্ভুক্ত হওয়া থেকে আল্লাহর কাছে আশ্রয়",
  "short_meaning_en": "Seeking Allah's refuge from being among the ignorant",
  "arabic": "أَعُوذُ بِاللَّهِ أَنْ أَكُونَ مِنَ الْجَاهِلِينَ",
  "arabic_uthmani": "أَعُوذُ بِٱللَّهِ أَنْ أَكُونَ مِنَ ٱلْجَـٰهِلِينَ",
  "arabic_normalized": "اعوذ بالله ان اكون من الجاهلين",
  "transliteration_bn": "আ‘ঊযু বিল্লাহি আন আকূনা মিনাল জাহিলীন",
  "transliteration_en": "A‘udhu billahi an akuna minal-jahileen",
  "meaning_bn": "আমি আল্লাহর কাছে আশ্রয় চাই, যেন আমি অজ্ঞদের অন্তর্ভুক্ত না হই।",
  "meaning_en": "I seek refuge in Allah from being among the ignorant.",
  "reference_text": "সূরা আল-বাকারা ২:৬৭",
  "reference_text_en": "Surah Al-Baqarah 2:67",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 67,
  "ayah_end": 67,
  "juz_no": 1,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "মূসা (আ.) তাঁর কওমের প্রশ্নের উত্তরে অজ্ঞতা ও উপহাস থেকে আল্লাহর কাছে আশ্রয় চেয়েছিলেন।",
  "ayah_context_en": "Moses said this when responding to his people, seeking refuge in Allah from ignorance and foolish conduct.",
  "category": "Protection",
  "category_bn": "আশ্রয় ও সুরক্ষা",
  "dua_type": "seeking_refuge",
  "filter_tags": [
    "Protection",
    "Knowledge",
    "Character",
    "Short"
  ],
  "search_tags_bn": [
    "আশ্রয়",
    "অজ্ঞতা",
    "জাহেল",
    "মূসা",
    "উপহাস",
    "সুরক্ষা",
    "জ্ঞান"
  ],
  "search_tags_banglish": [
    "ashroy",
    "oggyota",
    "jahil",
    "jahileen",
    "musa",
    "musa alaihis salam",
    "protection",
    "knowledge"
  ],
  "search_tags_en": [
    "refuge",
    "ignorance",
    "foolishness",
    "Moses",
    "protection",
    "knowledge",
    "character"
  ],
  "note_bn": "এটি মূসা (আ.)-এর বক্তব্য; অজ্ঞতা, উপহাস ও মূর্খ আচরণ থেকে বাঁচার শিক্ষা দেয়।",
  "note_en": "This statement of Moses teaches refuge from ignorance, mockery, and foolish conduct.",
  "when_to_read_bn": "অজ্ঞতা, অহংকার, উপহাস বা ভুল আচরণ থেকে বাঁচতে আল্লাহর সাহায্য চাইতে।",
  "when_to_read_en": "When seeking Allah's help against ignorance, arrogance, mockery, or foolish behavior.",
  "benefit_summary_bn": "আল্লাহর কাছে জাহেলি আচরণ থেকে সুরক্ষা চাওয়া।",
  "benefit_summary_en": "Seeking Allah's protection from ignorant conduct.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "medium",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com and Quranic Arabic Corpus translations",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/67",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 70,
  "is_featured": false,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 70,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_126_safety_rizq",
        categoryId: 'dua_category_quranic',
        title: "Dua for Safety and Provision",
        arabicText:
            "رَبِّ ٱجْعَلْ هَـٰذَا بَلَدًا ءَامِنًا وَٱرْزُقْ أَهْلَهُۥ مِنَ ٱلثَّمَرَٰتِ مَنْ ءَامَنَ مِنْهُم بِٱللَّهِ وَٱلْيَوْمِ ٱلْـَٔاخِرِ",
        transliteration:
            "Rabbij‘al hadha baladan aminan, warzuq ahlahu minas-thamarati man amana minhum billahi wal-yawmil-akhir",
        englishMeaning:
            "My Lord, make this a secure city and provide its people with fruits—those of them who believe in Allah and the Last Day.",
        banglaMeaning:
            "হে আমার রব, এই শহরকে নিরাপদ শহর বানিয়ে দিন এবং এর অধিবাসীদের মধ্যে যারা আল্লাহ ও আখিরাতে ঈমান আনে, তাদের ফল-ফলাদি থেকে রিযিক দান করুন।",
        sourceReference: "Surah Al-Baqarah 2:126",
        benefitNote:
            "This dua was made by Ibrahim for Makkah, teaching the value of security and lawful provision.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_126_safety_rizq",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "নিরাপত্তা ও রিযিকের দোয়া",
  "heading_en": "Dua for Safety and Provision",
  "short_meaning_bn": "নিরাপদ শহর ও রিযিকের জন্য ইবরাহিম (আ.)-এর দোয়া",
  "short_meaning_en": "Ibrahim's dua for security and provision",
  "arabic": "رَبِّ اجْعَلْ هَٰذَا بَلَدًا آمِنًا وَارْزُقْ أَهْلَهُ مِنَ الثَّمَرَاتِ مَنْ آمَنَ مِنْهُمْ بِاللَّهِ وَالْيَوْمِ الْآخِرِ",
  "arabic_uthmani": "رَبِّ ٱجْعَلْ هَـٰذَا بَلَدًا ءَامِنًا وَٱرْزُقْ أَهْلَهُۥ مِنَ ٱلثَّمَرَٰتِ مَنْ ءَامَنَ مِنْهُم بِٱللَّهِ وَٱلْيَوْمِ ٱلْـَٔاخِرِ",
  "arabic_normalized": "رب اجعل هذا بلدا امنا وارزق اهله من الثمرات من امن منهم بالله واليوم الاخر",
  "transliteration_bn": "রব্বিজ‘আল হাযা বালাদান আমিনান, ওয়ারযুক আহলাহূ মিনাস সামারাতি মান আমানা মিনহুম বিল্লাহি ওয়াল ইয়াওমিল আখির",
  "transliteration_en": "Rabbij‘al hadha baladan aminan, warzuq ahlahu minas-thamarati man amana minhum billahi wal-yawmil-akhir",
  "meaning_bn": "হে আমার রব, এই শহরকে নিরাপদ শহর বানিয়ে দিন এবং এর অধিবাসীদের মধ্যে যারা আল্লাহ ও আখিরাতে ঈমান আনে, তাদের ফল-ফলাদি থেকে রিযিক দান করুন।",
  "meaning_en": "My Lord, make this a secure city and provide its people with fruits—those of them who believe in Allah and the Last Day.",
  "reference_text": "সূরা আল-বাকারা ২:১২৬",
  "reference_text_en": "Surah Al-Baqarah 2:126",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 126,
  "ayah_end": 126,
  "juz_no": 1,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "ইবরাহিম (আ.) মক্কার নিরাপত্তা ও মুমিন অধিবাসীদের রিযিকের জন্য এই দোয়া করেছিলেন।",
  "ayah_context_en": "Ibrahim made this dua for the security of Makkah and provision for its believing people.",
  "category": "Rizq",
  "category_bn": "রিযিক ও নিরাপত্তা",
  "dua_type": "prophetic_quranic_dua",
  "filter_tags": [
    "Rizq",
    "Safety",
    "City",
    "Family",
    "Medium"
  ],
  "search_tags_bn": [
    "রিযিক",
    "নিরাপত্তা",
    "মক্কা",
    "শহর",
    "ফল",
    "ইবরাহিম",
    "আখিরাত",
    "ঈমান"
  ],
  "search_tags_banglish": [
    "rizq",
    "rijik",
    "nirapotta",
    "makkah",
    "shohor",
    "fol",
    "ibrahim",
    "iman",
    "akhirat"
  ],
  "search_tags_en": [
    "provision",
    "rizq",
    "safety",
    "security",
    "city",
    "Makkah",
    "Ibrahim",
    "fruits"
  ],
  "note_bn": "এটি মক্কার জন্য ইবরাহিম (আ.)-এর দোয়া, তবে নিরাপত্তা ও হালাল রিযিকের অর্থ শেখায়।",
  "note_en": "This dua was made by Ibrahim for Makkah, teaching the value of security and lawful provision.",
  "when_to_read_bn": "নিজ এলাকা, পরিবার, সমাজ বা রিযিকের জন্য আল্লাহর কাছে কল্যাণ চাইতে।",
  "when_to_read_en": "When asking Allah for security and provision for one's place, family, or community.",
  "benefit_summary_bn": "নিরাপত্তা, ঈমান ও রিযিকের কল্যাণ চাওয়া।",
  "benefit_summary_en": "Asking for security, faith, and blessed provision.",
  "length_type": "medium",
  "difficulty_level": "medium",
  "memorization_priority": "medium",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/126",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 80,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 80,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_127_acceptance_of_deeds",
        categoryId: 'dua_category_quranic',
        title: "Dua for Acceptance of Deeds",
        arabicText:
            "رَبَّنَا تَقَبَّلْ مِنَّآ ۖ إِنَّكَ أَنتَ ٱلسَّمِيعُ ٱلْعَلِيمُ",
        transliteration: "Rabbana taqabbal minna, innaka Antas-Samee‘ul-‘Aleem",
        englishMeaning:
            "Our Lord, accept this from us. Indeed, You are the All-Hearing, the All-Knowing.",
        banglaMeaning:
            "হে আমাদের রব, আমাদের পক্ষ থেকে কবুল করুন। নিশ্চয়ই আপনি সর্বশ্রোতা, সর্বজ্ঞ।",
        sourceReference: "Surah Al-Baqarah 2:127",
        benefitNote:
            "This dua is meaningful after any act of worship or good deed, asking Allah to accept it.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_127_acceptance_of_deeds",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "আমল কবুলের দোয়া",
  "heading_en": "Dua for Acceptance of Deeds",
  "short_meaning_bn": "আল্লাহর কাছে আমল কবুলের দোয়া",
  "short_meaning_en": "A dua asking Allah to accept our deeds",
  "arabic": "رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ",
  "arabic_uthmani": "رَبَّنَا تَقَبَّلْ مِنَّآ ۖ إِنَّكَ أَنتَ ٱلسَّمِيعُ ٱلْعَلِيمُ",
  "arabic_normalized": "ربنا تقبل منا انك انت السميع العليم",
  "transliteration_bn": "রব্বানা তাকাব্বাল মিন্না, ইন্নাকা আনতাস সামীউল আলীম",
  "transliteration_en": "Rabbana taqabbal minna, innaka Antas-Samee‘ul-‘Aleem",
  "meaning_bn": "হে আমাদের রব, আমাদের পক্ষ থেকে কবুল করুন। নিশ্চয়ই আপনি সর্বশ্রোতা, সর্বজ্ঞ।",
  "meaning_en": "Our Lord, accept this from us. Indeed, You are the All-Hearing, the All-Knowing.",
  "reference_text": "সূরা আল-বাকারা ২:১২৭",
  "reference_text_en": "Surah Al-Baqarah 2:127",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 127,
  "ayah_end": 127,
  "juz_no": 1,
  "source_scope": "partial_ayah",
  "is_full_ayah": false,
  "ayah_context_bn": "ইবরাহিম (আ.) ও ইসমাঈল (আ.) যখন কাবার ভিত্তি নির্মাণ করছিলেন, তখন তাঁরা এই দোয়া করেছিলেন।",
  "ayah_context_en": "Ibrahim and Ismail made this dua while raising the foundations of the House.",
  "category": "Acceptance of Deeds",
  "category_bn": "আমল কবুল",
  "dua_type": "direct_dua",
  "filter_tags": [
    "Daily",
    "Ibadah",
    "Short",
    "After Good Deed"
  ],
  "search_tags_bn": [
    "আমল",
    "ইবাদত",
    "কবুল",
    "কবুলের দোয়া",
    "নেক আমল",
    "ইবরাহিম",
    "ইসমাঈল",
    "কাবা"
  ],
  "search_tags_banglish": [
    "amal",
    "ibadat",
    "kobul",
    "qobul",
    "amal kobul",
    "rabbana taqabbal",
    "taqabbal minna",
    "ibrahim",
    "ismail",
    "kaaba"
  ],
  "search_tags_en": [
    "acceptance",
    "accepted deeds",
    "good deeds",
    "worship",
    "ibadah",
    "Ibrahim",
    "Ismail",
    "Kaaba"
  ],
  "note_bn": "যেকোনো ভালো আমল, ইবাদত, দান, নামাজ, কুরআন তিলাওয়াত বা দ্বীনি কাজের পর এই দোয়া পড়া অর্থবহ।",
  "note_en": "This dua is meaningful after any act of worship or good deed, asking Allah to accept it.",
  "when_to_read_bn": "ভালো আমল বা ইবাদতের পর পড়া যায়।",
  "when_to_read_en": "Can be read after worship or any good deed.",
  "benefit_summary_bn": "আল্লাহর কাছে নিজের আমল কবুল হওয়ার জন্য বিনয়ের সাথে দোয়া করা।",
  "benefit_summary_en": "A humble dua asking Allah to accept one's deeds.",
  "length_type": "short",
  "difficulty_level": "easy",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/127",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 90,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 90,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_128_submission_descendants_tawbah",
        categoryId: 'dua_category_quranic',
        title: "Dua for Submission, Righteous Descendants, and Repentance",
        arabicText:
            "رَبَّنَا وَٱجْعَلْنَا مُسْلِمَيْنِ لَكَ وَمِن ذُرِّيَّتِنَآ أُمَّةً مُّسْلِمَةً لَّكَ وَأَرِنَا مَنَاسِكَنَا وَتُبْ عَلَيْنَآ ۖ إِنَّكَ أَنتَ ٱلتَّوَّابُ ٱلرَّحِيمُ",
        transliteration:
            "Rabbana waj‘alna muslimayni laka, wa min dhurriyyatina ummatan muslimatan laka, wa arina manasikana, wa tub ‘alayna, innaka Antat-Tawwabur-Raheem",
        englishMeaning:
            "Our Lord, make us both fully submit to You and from our descendants a nation that submits to You. Show us our rituals and turn to us in grace. Indeed, You are the Accepter of Repentance, the Most Merciful.",
        banglaMeaning:
            "হে আমাদের রব, আমাদের দুজনকে আপনার অনুগত বানিয়ে দিন, আর আমাদের বংশধরদের মধ্য থেকেও আপনার অনুগত একটি উম্মত তৈরি করুন। আমাদের ইবাদতের নিয়ম-কানুন দেখিয়ে দিন এবং আমাদের তাওবা কবুল করুন। নিশ্চয়ই আপনি তাওবা কবুলকারী, পরম দয়ালু।",
        sourceReference: "Surah Al-Baqarah 2:128",
        benefitNote:
            "This ayah combines dua for submission, descendants, worship guidance, and repentance.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_128_submission_descendants_tawbah",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "আত্মসমর্পণ, নেক বংশধর ও তাওবার দোয়া",
  "heading_en": "Dua for Submission, Righteous Descendants, and Repentance",
  "short_meaning_bn": "আল্লাহর অনুগত হওয়া, নেক বংশধর ও তাওবা কবুলের দোয়া",
  "short_meaning_en": "A dua for submission, righteous descendants, rituals, and repentance",
  "arabic": "رَبَّنَا وَاجْعَلْنَا مُسْلِمَيْنِ لَكَ وَمِنْ ذُرِّيَّتِنَا أُمَّةً مُسْلِمَةً لَكَ وَأَرِنَا مَنَاسِكَنَا وَتُبْ عَلَيْنَا إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ",
  "arabic_uthmani": "رَبَّنَا وَٱجْعَلْنَا مُسْلِمَيْنِ لَكَ وَمِن ذُرِّيَّتِنَآ أُمَّةً مُّسْلِمَةً لَّكَ وَأَرِنَا مَنَاسِكَنَا وَتُبْ عَلَيْنَآ ۖ إِنَّكَ أَنتَ ٱلتَّوَّابُ ٱلرَّحِيمُ",
  "arabic_normalized": "ربنا واجعلنا مسلمين لك ومن ذريتنا امة مسلمة لك وارنا مناسكنا وتب علينا انك انت التواب الرحيم",
  "transliteration_bn": "রব্বানা ওয়াজ‘আলনা মুসলিমাইনি লাকা, ওয়া মিন যুররিয়্যাতিনা উম্মাতাম মুসলিমাতাল লাকা, ওয়া আরিনা মানাসিকানা, ওয়া তুব ‘আলাইনা, ইন্নাকা আনতাত তাওয়াবুর রাহীম",
  "transliteration_en": "Rabbana waj‘alna muslimayni laka, wa min dhurriyyatina ummatan muslimatan laka, wa arina manasikana, wa tub ‘alayna, innaka Antat-Tawwabur-Raheem",
  "meaning_bn": "হে আমাদের রব, আমাদের দুজনকে আপনার অনুগত বানিয়ে দিন, আর আমাদের বংশধরদের মধ্য থেকেও আপনার অনুগত একটি উম্মত তৈরি করুন। আমাদের ইবাদতের নিয়ম-কানুন দেখিয়ে দিন এবং আমাদের তাওবা কবুল করুন। নিশ্চয়ই আপনি তাওবা কবুলকারী, পরম দয়ালু।",
  "meaning_en": "Our Lord, make us both fully submit to You and from our descendants a nation that submits to You. Show us our rituals and turn to us in grace. Indeed, You are the Accepter of Repentance, the Most Merciful.",
  "reference_text": "সূরা আল-বাকারা ২:১২৮",
  "reference_text_en": "Surah Al-Baqarah 2:128",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 128,
  "ayah_end": 128,
  "juz_no": 1,
  "source_scope": "full_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "ইবরাহিম (আ.) ও ইসমাঈল (আ.) আল্লাহর কাছে আত্মসমর্পণ, বংশধরদের হিদায়াত, ইবাদতের নিয়ম এবং তাওবা কবুলের জন্য দোয়া করেছিলেন।",
  "ayah_context_en": "Ibrahim and Ismail asked Allah for submission, righteous descendants, guidance in rituals, and acceptance of repentance.",
  "category": "Tawbah",
  "category_bn": "তাওবা ও আত্মসমর্পণ",
  "dua_type": "direct_dua",
  "filter_tags": [
    "Family",
    "Tawbah",
    "Ibadah",
    "Medium"
  ],
  "search_tags_bn": [
    "তাওবা",
    "আত্মসমর্পণ",
    "মুসলিম",
    "বংশধর",
    "সন্তান",
    "ইবাদত",
    "মানাসিক",
    "ইবরাহিম",
    "ইসমাঈল"
  ],
  "search_tags_banglish": [
    "tawbah",
    "tauba",
    "muslim",
    "submission",
    "family",
    "children",
    "shontan",
    "ibadat",
    "manasik",
    "ibrahim",
    "ismail"
  ],
  "search_tags_en": [
    "repentance",
    "submission",
    "descendants",
    "family",
    "children",
    "rituals",
    "worship",
    "Ibrahim",
    "Ismail"
  ],
  "note_bn": "এই এক আয়াতের মধ্যে আত্মসমর্পণ, সন্তান-সন্ততি, ইবাদতের পদ্ধতি এবং তাওবার দোয়া একসাথে আছে।",
  "note_en": "This ayah combines dua for submission, descendants, worship guidance, and repentance.",
  "when_to_read_bn": "পরিবার, সন্তান-সন্ততি, ইবাদতের সঠিকতা ও তাওবার জন্য দোয়া করতে।",
  "when_to_read_en": "When asking Allah for family guidance, correct worship, and repentance.",
  "benefit_summary_bn": "নিজে ও পরিবারকে আল্লাহর অনুগত বানানোর জন্য দোয়া।",
  "benefit_summary_en": "Asking Allah to make oneself and one's family submit to Him.",
  "length_type": "long",
  "difficulty_level": "medium",
  "memorization_priority": "high",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/128",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 100,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 100,
        now: now,
      ),
      _duaEntry(
        id: "quranic_dua_baqarah_002_129_messenger_knowledge_purification",
        categoryId: 'dua_category_quranic',
        title: "Dua for Revelation, Wisdom, and Purification",
        arabicText:
            "رَبَّنَا وَٱبْعَثْ فِيهِمْ رَسُولًا مِّنْهُمْ يَتْلُوا۟ عَلَيْهِمْ ءَايَـٰتِكَ وَيُعَلِّمُهُمُ ٱلْكِتَـٰبَ وَٱلْحِكْمَةَ وَيُزَكِّيهِمْ ۚ إِنَّكَ أَنتَ ٱلْعَزِيزُ ٱلْحَكِيمُ",
        transliteration:
            "Rabbana wab‘ath feehim rasulam minhum, yatlu ‘alayhim ayatika, wa yu‘allimuhumul-kitaba wal-hikmah, wa yuzakkeehim, innaka Antal-‘Azeezul-Hakeem",
        englishMeaning:
            "Our Lord, raise among them a messenger from themselves who will recite Your revelations to them, teach them the Book and wisdom, and purify them. Indeed, You are the Almighty, the All-Wise.",
        banglaMeaning:
            "হে আমাদের রব, তাদের মধ্য থেকেই একজন রাসূল পাঠান, যিনি তাদের কাছে আপনার আয়াতসমূহ তিলাওয়াত করবেন, তাদের কিতাব ও হিকমাহ শিক্ষা দেবেন এবং তাদের পরিশুদ্ধ করবেন। নিশ্চয়ই আপনি পরাক্রমশালী, প্রজ্ঞাময়।",
        sourceReference: "Surah Al-Baqarah 2:129",
        benefitNote:
            "This is known as Ibrahim's great dua connected to the coming of Prophet Muhammad ﷺ.",
        metadataJson: r'''{
  "id": "quranic_dua_baqarah_002_129_messenger_knowledge_purification",
  "book_id": "quranic_dua",
  "index_id": "para_01_duas",
  "heading_bn": "ইলম, হিকমাহ ও আত্মশুদ্ধির দোয়া",
  "heading_en": "Dua for Revelation, Wisdom, and Purification",
  "short_meaning_bn": "রাসূল, কিতাব, হিকমাহ ও পরিশুদ্ধির জন্য দোয়া",
  "short_meaning_en": "A dua for messenger, scripture, wisdom, and purification",
  "arabic": "رَبَّنَا وَابْعَثْ فِيهِمْ رَسُولًا مِنْهُمْ يَتْلُو عَلَيْهِمْ آيَاتِكَ وَيُعَلِّمُهُمُ الْكِتَابَ وَالْحِكْمَةَ وَيُزَكِّيهِمْ إِنَّكَ أَنْتَ الْعَزِيزُ الْحَكِيمُ",
  "arabic_uthmani": "رَبَّنَا وَٱبْعَثْ فِيهِمْ رَسُولًا مِّنْهُمْ يَتْلُوا۟ عَلَيْهِمْ ءَايَـٰتِكَ وَيُعَلِّمُهُمُ ٱلْكِتَـٰبَ وَٱلْحِكْمَةَ وَيُزَكِّيهِمْ ۚ إِنَّكَ أَنتَ ٱلْعَزِيزُ ٱلْحَكِيمُ",
  "arabic_normalized": "ربنا وابعث فيهم رسولا منهم يتلو عليهم اياتك ويعلمهم الكتاب والحكمة ويزكيهم انك انت العزيز الحكيم",
  "transliteration_bn": "রব্বানা ওয়াব‘আস ফীহিম রাসূলাম মিনহুম, ইয়াতলূ ‘আলাইহিম আয়াতিকা, ওয়া ইউ‘আল্লিমুহুমুল কিতাবা ওয়াল হিকমাহ, ওয়া ইউযাক্কীহিম, ইন্নাকা আনতাল ‘আযীযুল হাকীম",
  "transliteration_en": "Rabbana wab‘ath feehim rasulam minhum, yatlu ‘alayhim ayatika, wa yu‘allimuhumul-kitaba wal-hikmah, wa yuzakkeehim, innaka Antal-‘Azeezul-Hakeem",
  "meaning_bn": "হে আমাদের রব, তাদের মধ্য থেকেই একজন রাসূল পাঠান, যিনি তাদের কাছে আপনার আয়াতসমূহ তিলাওয়াত করবেন, তাদের কিতাব ও হিকমাহ শিক্ষা দেবেন এবং তাদের পরিশুদ্ধ করবেন। নিশ্চয়ই আপনি পরাক্রমশালী, প্রজ্ঞাময়।",
  "meaning_en": "Our Lord, raise among them a messenger from themselves who will recite Your revelations to them, teach them the Book and wisdom, and purify them. Indeed, You are the Almighty, the All-Wise.",
  "reference_text": "সূরা আল-বাকারা ২:১২৯",
  "reference_text_en": "Surah Al-Baqarah 2:129",
  "surah_no": 2,
  "surah_name_bn": "আল-বাকারা",
  "surah_name_en": "Al-Baqarah",
  "surah_name_ar": "البقرة",
  "ayah_start": 129,
  "ayah_end": 129,
  "juz_no": 1,
  "source_scope": "full_ayah",
  "is_full_ayah": true,
  "ayah_context_bn": "ইবরাহিম (আ.) তাঁর বংশধরদের মধ্যে একজন রাসূল পাঠানোর জন্য দোয়া করেছিলেন, যিনি আয়াত তিলাওয়াত, শিক্ষা ও আত্মশুদ্ধির কাজ করবেন।",
  "ayah_context_en": "Ibrahim asked Allah to send a messenger among his descendants to recite revelation, teach, and purify them.",
  "category": "Knowledge",
  "category_bn": "জ্ঞান ও আত্মশুদ্ধি",
  "dua_type": "direct_dua",
  "filter_tags": [
    "Knowledge",
    "Purification",
    "Education",
    "Long"
  ],
  "search_tags_bn": [
    "ইলম",
    "হিকমাহ",
    "কিতাব",
    "রাসূল",
    "তিলাওয়াত",
    "আত্মশুদ্ধি",
    "তাযকিয়া",
    "ইবরাহিম"
  ],
  "search_tags_banglish": [
    "ilm",
    "hikmah",
    "kitab",
    "rasul",
    "tilawat",
    "tazkiyah",
    "atmoshuddhi",
    "ibrahim",
    "knowledge"
  ],
  "search_tags_en": [
    "knowledge",
    "wisdom",
    "book",
    "messenger",
    "revelation",
    "purification",
    "education",
    "Ibrahim"
  ],
  "note_bn": "এটি নবী মুহাম্মদ ﷺ-এর আগমনের সাথে সম্পর্কিত ইবরাহিম (আ.)-এর মহান দোয়া হিসেবে পরিচিত।",
  "note_en": "This is known as Ibrahim's great dua connected to the coming of Prophet Muhammad ﷺ.",
  "when_to_read_bn": "ইলম, দ্বীনি শিক্ষা, হিকমাহ ও আত্মশুদ্ধির জন্য দোয়া করতে।",
  "when_to_read_en": "When asking Allah for knowledge, wisdom, religious education, and purification.",
  "benefit_summary_bn": "কুরআন, হিকমাহ ও আত্মশুদ্ধির গুরুত্ব স্মরণ করায়।",
  "benefit_summary_en": "Reminds the user of the importance of revelation, wisdom, and purification.",
  "length_type": "long",
  "difficulty_level": "medium",
  "memorization_priority": "medium",
  "audio_url": null,
  "reciter_name": null,
  "word_by_word_json": null,
  "arabic_source": "Quran.com / Uthmani Quran text",
  "translation_source": "Meaning adapted from Quran.com English meaning",
  "transliteration_source": "Manual Bangla transliteration",
  "source_url": "https://quran.com/en/al-baqarah/129",
  "review_status": "needs_scholar_review",
  "reviewed_by": null,
  "reviewed_at": null,
  "display_order": 110,
  "is_featured": true,
  "is_active": true,
  "created_at": "2026-06-08T00:00:00Z",
  "updated_at": "2026-06-08T00:00:00Z",
  "version": 1
}''',
        sortOrder: 110,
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
    final existingQuranicEntries = allEntries
        .where(
          (e) =>
              existingIds.contains(e.id.value) &&
              e.id.value.startsWith('quranic_dua_'),
        )
        .toList();

    if (missingEntries.isNotEmpty) {
      await batch((batch) {
        batch.insertAll(duaEntries, missingEntries);
      });
    }

    for (final entry in existingQuranicEntries) {
      await (update(
        duaEntries,
      )..where((table) => table.id.equals(entry.id.value))).write(entry);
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
  Map<String, Object?>? metadata,
  String? metadataJson,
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
    metadataJson: metadataJson != null
        ? Value(metadataJson)
        : metadata == null
        ? const Value.absent()
        : Value(jsonEncode(metadata)),
    sortOrder: sortOrder,
    createdAt: now,
    updatedAt: now,
  );
}
