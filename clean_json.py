import json
import re

def clean_arabic(text):
    if not text:
        return text
    # Replace Bengali characters in Arabic text
    replacements = {
        '\u09b0': '\u0631', # র -> ر
        '\u09a8': '\u0646', # ন -> ن
        '\u09a4': '\u062a', # ত -> ت
        '\u09ab': '\u0641', # ফ -> ফ
        '\u09b6': '\u0634', # শ -> শ
        '\u0995': '\u0643', # ক -> ك
        '\u0993': '\u0648', # ও -> ও
        '\u09be': '\u0627', # া -> ا
        '\u09bf': '\u0650', # ি -> ِ
        '\u09b8': '\u0633', # স -> س
        
        # Bengali digits to Arabic-Indic digits
        '\u09e6': '\u0660', # ০ -> ٠
        '\u09e7': '\u0661', # ১ -> ١
        '\u09e8': '\u0662', # ২ -> ٢
        '\u09e9': '\u0663', # ৩ -> ٣
        '\u09ea': '\u0664', # ৪ -> ٤
        '\u09eb': '\u0665', # ৫ -> ٥
        '\u09ec': '\u0666', # ৬ -> ٦
        '\u09ed': '\u0667', # ৭ -> ٧
        '\u09ee': '\u0668', # ৮ -> ٨
        '\u09ef': '\u0669', # ৯ -> ٩
        
        '০': '٠',
        '১': '١',
        '২': '٢',
        '৩': '٣',
        '৪': '٤',
        '৫': '٥',
        '৬': '٦',
        '৭': '٧',
        '৮': '٨',
        '৯': '٩',
        
        # Urdu/Persian digits to Arabic digits
        '۱': '١',
        '۲': '٢',
        '۳': '٣',
        '۴': '٤',
        '۵': '٥',
        '۶': '٦',
        '۷': '٧',
        '۸': '٨',
        '۹': '٩',
    }
    for k, v in replacements.items():
        text = text.replace(k, v)
    return text

def clean_entry(d):
    for field in ['arabic', 'arabic_uthmani', 'arabic_normalized']:
        if field in d and d[field]:
            d[field] = clean_arabic(d[field])
    return d

def main():
    duas = [
      {
        "id": "quranic_dua_p30_041",
        "para": 30,
        "juz_no": 30,
        "surah_no": 110,
        "surah_name_en": "An-Nasr",
        "surah_name_bn": "আন-নাসর",
        "ayah_start": 1,
        "ayah_end": 3,
        "ayah_ref": "110:1-3",
        "heading_bn": "আল্লাহর সাহায্য, তাসবিহ ও ইস্তিগফার",
        "heading_en": "Allah’s Help, Tasbih, and Seeking Forgiveness",
        "arabic": "إِذَا جَاءَ نَصْرُ اللَّهِ وَالْفَتْحُ، وَرَأَيْتَ النَّاسَ يَدْخُلُونَ فِي دِينِ اللَّهِ أَفْوَاجًا، فَسَبِّحْ بِحَمْدِ رَبِّكَ وَاسْتَغْفِرْهُ إِنَّهُ كَانَ تَوَّابًا",
        "arabic_uthmani": "إِذَا جَآءَ نَصْرُ ٱللَّهِ وَٱلْفَتْحُ  وَرَأَيْتَ ٱلنَّاسَ يَدْخُلُونَ فِى دِينِ ٱللَّهِ أَفْوَاجًۭا  فَسَبِّحْ بِحَمْدِ رَبِّكَ وَٱسْتَغْفِرْهُ ۚ إِنَّهُۥ كَانَ تَوَّابًۢا",
        "arabic_normalized": "اذا جاء نصر الله والفتح ورايت الناس يدخلون في دين الله افواجا فسبح بحمد ربك واستغفره انه كان توابا",
        "transliteration_bn": "ইযা জা-আ নাসরুল্লা-হি ওয়াল ফাতহ। ওয়া রাআইতান না-সা ইয়াদখুলূনা ফী দীনিল্লা-হি আফওয়া-জা। ফাসাব্বিহ বিহামদি রব্বিকা ওয়াস্তাগফিরহু; ইন্নাহূ কা-না তাওওয়া-বা।",
        "transliteration_en": "Idhaa jaa’a nasrullaahi wal-fath. Wa ra’aytan-naasa yadkhuloona fee deenillaahi afwaajaa. Fasabbih bihamdi rabbika wastaghfirh; innahoo kaana tawwaabaa.",
        "meaning_bn": "যখন আল্লাহর সাহায্য ও বিজয় আসবে, আর আপনি মানুষকে দলে দলে আল্লাহর দ্বীনে প্রবেশ করতে দেখবেন, তখন আপনার রবের প্রশংসাসহ তাসবিহ করুন এবং তাঁর কাছে ক্ষমা চান। নিশ্চয় তিনি তাওবা কবুলকারী।",
        "meaning_en": "When Allah’s help and victory come, and you see people entering Allah’s religion in crowds, then glorify the praise of your Lord and seek His forgiveness. Indeed, He is ever Accepting of repentance.",
        "reference_text": "Surah An-Nasr 110:1-3",
        "source_scope": "ayah",
        "is_full_ayah": True,
        "ayah_context_bn": "আল্লাহর সাহায্য ও বিজয়ের সময় অহংকার নয়; তবে তাসবিহ, হামদ ও ইস্তিগফারের শিক্ষা।",
        "ayah_context_en": "A lesson that victory and help from Allah should lead to tasbih, praise, and seeking forgiveness, not arrogance.",
        "category": "Tasbih, Istighfar, Gratitude",
        "category_bn": "তাসবিহ, ইস্তিগফার, কৃতজ্ঞতা",
        "dua_type": "istighfar_tasbih_context",
        "filter_tags": ["tasbih", "istighfar", "victory", "gratitude", "repentance"],
        "search_tags_bn": ["নাসরুল্লাহ", "বিজয়", "তাসবিহ", "ইস্তিগফার", "তাওবা"],
        "search_tags_banglish": ["nasrullah", "bijoy", "tasbih", "istighfar", "tawba"],
        "search_tags_en": ["Allah help", "victory", "tasbih", "seek forgiveness", "repentance"],
        "note_bn": "সাফল্য, কাজ শেষ হওয়া বা বড় অর্জনের পর ইস্তিগফার ও কৃতজ্ঞতার reminder হিসেবে খুব গুরুত্বপূর্ণ।",
        "note_en": "Very important as a reminder of gratitude and istighfar after success, completion, or achievement.",
        "when_to_read_bn": "সাফল্য, বিজয়, কাজ সম্পন্ন, প্রজেক্ট শেষ বা দিনের শেষে ইস্তিগফারের সময়।",
        "when_to_read_en": "After success, victory, completing work, finishing a project, or end-day istighfar.",
        "benefit_summary_bn": "সাফল্যের পর অহংকারের বদলে আল্লাহর প্রশংসা ও ক্ষমা চাওয়ার মানসিকতা তৈরি করে।",
        "benefit_summary_en": "Builds the habit of praising Allah and seeking forgiveness after success instead of becoming arrogant.",
        "length_type": "short",
        "difficulty_level": "medium",
        "memorization_priority": "high",
        "source_url": None,
        "review_status": "pending_review",
        "display_order": 41,
        "is_featured": True,
        "is_active": True,
        "created_at": "2026-06-10T00:00:00Z",
        "updated_at": "2026-06-10T00:00:00Z",
        "version": 1
      },
      {
        "id": "quranic_dua_p30_042",
        "para": 30,
        "juz_no": 30,
        "surah_no": 112,
        "surah_name_en": "Al-Ikhlas",
        "surah_name_bn": "আল-ইখলাস",
        "ayah_start": 1,
        "ayah_end": 4,
        "ayah_ref": "112:1-4",
        "heading_bn": "তাওহীদ ও আল্লাহর একত্ব",
        "heading_en": "Tawhid and the Absolute Oneness of Allah",
        "arabic": "قُلْ هُوَ اللَّهُ أَحَدٌ، اللَّهُ الصَّمَدُ، لَمْ يَلِدْ وَلَمْ يُولَدْ، وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
        "arabic_uthmani": "قُلْ هُوَ ٱللَّهُ أَحَدٌ  ٱللَّهُ ٱلصَّمَدُ  لَمْ يَلِدْ وَلَمْ يُولَدْ  وَلَمْ يَكُن لَّهُۥ كُفُوًا أَحَدٌ",
        "arabic_normalized": "قل هو الله احد الله الصمد لم يلد ولم يولد ولم يكن له كفوا احد",
        "transliteration_bn": "ক্বুল হুয়াল্লা-হু আহাদ। আল্লা-হুস সামাদ। লাম ইয়ালিদ ওয়ালাম ইউলাদ। ওয়ালাম ইয়াকুল্লাহূ কুফুওয়ান আহাদ।",
        "transliteration_en": "Qul huwallahu ahad. Allahus-samad. Lam yalid wa lam yoolad. Wa lam yakul-lahoo kufuwan ahad.",
        "meaning_bn": "বলুন, তিনিই আল্লাহ, এক। আল্লাহ অমুখাপেক্ষী/সবার আশ্রয়স্থল। তিনি কাউকে জন্ম দেননি এবং তাঁকেও জন্ম দেওয়া হয়নি। আর তাঁর সমতুল্য কেউ নেই।",
        "meaning_en": "Say, He is Allah, One. Allah, the Eternal Refuge. He neither begets nor is born. And there is none comparable to Him.",
        "reference_text": "Surah Al-Ikhlas 112:1-4",
        "source_scope": "ayah",
        "is_full_ayah": True,
        "ayah_context_bn": "আল্লাহর একত্ব, অমুখাপেক্ষিতা, জন্মদাতা বা জন্মগ্রহণকারী না হওয়া এবং তাঁর তুলনাহীনতার পূর্ণ ঘোষণা।",
        "ayah_context_en": "A complete declaration of Allah’s oneness, self-sufficiency, not begetting or being born, and having no equal.",
        "category": "Tawhid, Ikhlas, Allah’s Names",
        "category_bn": "তাওহীদ, ইখলাস, আল্লাহর পরিচয়",
        "dua_type": "tawhid_declaration",
        "filter_tags": ["tawhid", "ikhlas", "oneness", "Allah", "aqidah"],
        "search_tags_bn": ["ইখলাস", "আল্লাহ এক", "আল্লাহুস সামাদ", "তাওহীদ", "আল্লাহর একত্ব"],
        "search_tags_banglish": ["ikhlas", "allah ek", "allahus samad", "tawhid", "allahor ektotto"],
        "search_tags_en": ["Al-Ikhlas", "Allah One", "Allahus Samad", "tawhid", "oneness"],
        "note_bn": "তাওহীদ শেখা, ঈমান নবায়ন এবং দৈনিক যিকরের জন্য অন্যতম প্রধান সূরা।",
        "note_en": "One of the most important surahs for learning tawhid, renewing faith, and daily remembrance.",
        "when_to_read_bn": "সকাল-সন্ধ্যা যিকর, ঘুমের আগে, নামাজে, ঈমান নবায়ন বা তাওহীদ reminder হিসেবে।",
        "when_to_read_en": "In morning/evening adhkar, before sleep, in prayer, renewing faith, or as a tawhid reminder.",
        "benefit_summary_bn": "আল্লাহর একত্ব ও পরিপূর্ণতার আকীদা হৃদয়ে দৃঢ় করে।",
        "benefit_summary_en": "Strengthens the creed of Allah’s absolute oneness and perfection.",
        "length_type": "short",
        "difficulty_level": "easy",
        "memorization_priority": "high",
        "source_url": None,
        "review_status": "pending_review",
        "display_order": 42,
        "is_featured": True,
        "is_active": True,
        "created_at": "2026-06-10T00:00:00Z",
        "updated_at": "2026-06-10T00:00:00Z",
        "version": 1
      },
      {
        "id": "quranic_dua_p30_043",
        "para": 30,
        "juz_no": 30,
        "surah_no": 113,
        "surah_name_en": "Al-Falaq",
        "surah_name_bn": "আল-ফালাক্ব",
        "ayah_start": 1,
        "ayah_end": 5,
        "ayah_ref": "113:1-5",
        "heading_bn": "সৃষ্টির অনিষ্ট, রাত, জাদু ও হিংসা থেকে আশ্রয়",
        "heading_en": "Seeking Refuge from Created Harm, Night, Magic, and Envy",
        "arabic": "قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ، مِنْ شَرِّ مَا خَلَقَ، وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ، وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ، وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ",
        "arabic_uthmani": "قُلْ أَعُوذُ بِرَبِّ ٱلْفَلَقِ  مِن شَرِّ مَا خَلَقَ  وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ  وَمِن شَرِّ ٱلنَّفَّـٰثَـٰتِ فِى ٱلْعُقَدِ  وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ",
        "arabic_normalized": "قل اعوذ برب الفلق من شر ما خلق ومن شر غاسق اذا وقب ومن شر النفاثات في العقد ومن شر حاسد اذا حسد",
        "transliteration_bn": "ক্বুল আ‘ঊযু বিরব্বিল ফালাক্ব। মিন শাররি মা খালাক্ব। ওয়া মিন শাররি গা-সিক্বিন ইযা ওয়াক্বাব। ওয়া মিন শাররিন নাফফা-ছা-তি ফিল ‘উক্বাদ। ওয়া মিন শাররি হা-সিদিন ইযা হাসাদ।",
        "transliteration_en": "Qul a‘oodhu birabbil-falaq. Min sharri maa khalaq. Wa min sharri ghaasiqin idhaa waqab. Wa min sharrin-naffaathaati fil-‘uqad. Wa min sharri haasidin idhaa hasad.",
        "meaning_bn": "বলুন, আমি আশ্রয় চাই ফালাকের রবের কাছে—তিনি যা সৃষ্টি করেছেন তার অনিষ্ট থেকে; অন্ধকার রাতের অনিষ্ট থেকে, যখন তা গভীর হয়; গিঁটে ফুঁ দানকারিণীদের অনিষ্ট থেকে; এবং হিংসুকের অনিষ্ট থেকে, যখন সে হিংসা করে।",
        "meaning_en": "Say, I seek refuge in the Lord of daybreak from the evil of what He created, from the evil of darkness when it settles, from the evil of those who blow on knots, and from the evil of an envier when he envies.",
        "reference_text": "Surah Al-Falaq 113:1-5",
        "source_scope": "ayah",
        "is_full_ayah": True,
        "ayah_context_bn": "আল্লাহর কাছে বাহ্যিক অনিষ্ট, রাতের ভয়, জাদু ও হিংসার ক্ষতি থেকে সরাসরি আশ্রয় প্রার্থনা।",
        "ayah_context_en": "A direct supplication seeking Allah’s refuge from external harms, darkness, magic, and envy.",
        "category": "Protection, Refuge, Ruqyah",
        "category_bn": "সুরক্ষা, আশ্রয়, রুকইয়াহ",
        "dua_type": "direct_dua",
        "filter_tags": ["protection", "refuge", "envy", "magic", "evil", "ruqyah"],
        "search_tags_bn": ["আউযু", "ফালাক", "সুরক্ষা", "জাদু", "হিংসা", "অনিষ্ট থেকে আশ্রয়"],
        "search_tags_banglish": ["a'udhu", "falaq", "surokkha", "jadu", "hingsha", "onishto theke ashroy"],
        "search_tags_en": ["Al-Falaq", "seek refuge", "protection", "magic", "envy", "evil"],
        "note_bn": "সকাল-সন্ধ্যা, ঘুমের আগে এবং রুকইয়াহর জন্য প্রধান আশ্রয় প্রার্থনার সূরা।",
        "note_en": "A primary protection surah for morning/evening adhkar, before sleep, and ruqyah.",
        "when_to_read_bn": "সকাল-সন্ধ্যা যিকর, ঘুমের আগে, ভয়, জাদু, হিংসা বা অনিষ্টের আশঙ্কায়।",
        "when_to_read_en": "In morning/evening adhkar, before sleep, or when fearing harm, magic, envy, or evil.",
        "benefit_summary_bn": "আল্লাহর কাছে দৃশ্যমান ও অদৃশ্য অনিষ্ট থেকে আশ্রয় চাওয়ার পূর্ণ দোয়া।",
        "benefit_summary_en": "A comprehensive dua seeking Allah’s protection from visible and hidden harms.",
        "length_type": "short",
        "difficulty_level": "easy",
        "memorization_priority": "high",
        "source_url": None,
        "review_status": "pending_review",
        "display_order": 43,
        "is_featured": True,
        "is_active": True,
        "created_at": "2026-06-10T00:00:00Z",
        "updated_at": "2026-06-10T00:00:00Z",
        "version": 1
      },
      {
        "id": "quranic_dua_p30_044",
        "para": 30,
        "juz_no": 30,
        "surah_no": 114,
        "surah_name_en": "An-Nas",
        "surah_name_bn": "আন-নাস",
        "ayah_start": 1,
        "ayah_end": 6,
        "ayah_ref": "114:1-6",
        "heading_bn": "শয়তানের কুমন্ত্রণা থেকে আল্লাহর আশ্রয়",
        "heading_en": "Seeking Allah’s Refuge from the Whispering of Shaytan",
        "arabic": "قُلْ أَعُوذُ بِرَبِّ النَّاسِ، مَلِكِ النَّاسِ، إِلٰهِ النَّاسِ، مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ، الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ، مِنَ الْجِنَّةِ وَالنَّاسِ",
        "arabic_uthmani": "قُلْ أَعُوذُ بِرَبِّ ٱلنَّاسِ  مَلِكِ ٱلنَّاسِ  إِلَـٰهِ ٱلنَّاسِ  مِن شَرِّ ٱلْوَسْوَاسِ ٱلْخَنَّاسِ  ٱلَّذِى يُوَسْوِسُ فِى صُدُورِ ٱلنَّاسِ  مِنَ ٱلْجِنَّةِ وَٱلنَّاسِ",
        "arabic_normalized": "قل اعوذ برب الناس ملك الناس اله الناس من شر الوسواس الخناس الذي يوسوس في صدور الناس من الجنة والناس",
        "transliteration_bn": "ক্বুল আ‘ঊযু বিরব্বিন না-স। মালিকিন না-স। ইলা-হিন না-স। মিন শাররিল ওয়াসওয়া-সিল খান্না-স। আল্লাযী ইউওয়াসউইসু ফী সুদূরিন না-স। মিনাল জিন্নাতি ওয়ান না-স।",
        "transliteration_en": "Qul a‘oodhu birabbin-naas. Malikin-naas. Ilaahin-naas. Min sharril-waswaasil-khannaas. Alladhee yuwaswisu fee sudoorin-naas. Minal-jinnati wan-naas.",
        "meaning_bn": "বলুন, আমি আশ্রয় চাই মানুষের রবের কাছে, মানুষের মালিকের কাছে, মানুষের ইলাহের কাছে—কুমন্ত্রণাদাতা আত্মগোপনকারীর অনিষ্ট থেকে; যে মানুষের অন্তরে কুমন্ত্রণা দেয়—জিন ও মানুষের মধ্য থেকে।",
        "meaning_en": "Say, I seek refuge in the Lord of mankind, the King of mankind, the God of mankind, from the evil of the retreating whisperer, who whispers into the hearts of mankind, from among jinn and mankind.",
        "reference_text": "Surah An-Nas 114:1-6",
        "source_scope": "ayah",
        "is_full_ayah": True,
        "ayah_context_bn": "শয়তান, জিন ও মানুষের কুমন্ত্রণা থেকে আল্লাহর রবুবিয়্যাহ, মালিকিয়্যাহ ও উলুহিয়্যাহর মাধ্যমে আশ্রয় চাওয়ার সরাসরি দোয়া।",
        "ayah_context_en": "A direct dua seeking refuge from whispers of Shaytan, jinn, and people through Allah’s lordship, kingship, and divinity.",
        "category": "Protection, Refuge, Shaytan",
        "category_bn": "সুরক্ষা, আশ্রয়, শয়তান থেকে বাঁচা",
        "dua_type": "direct_dua",
        "filter_tags": ["protection", "refuge", "shaytan", "whispers", "waswas", "ruqyah"],
        "search_tags_bn": ["আন নাস", "ওয়াসওয়াস", "শয়তানের কুমন্ত্রণা", "আশ্রয়", "রব্বিন নাস"],
        "search_tags_banglish": ["an nas", "waswas", "shaytaner kumontrona", "ashroy", "rabbin nas"],
        "search_tags_en": ["An-Nas", "whispers", "Shaytan", "seek refuge", "waswas"],
        "note_bn": "ওয়াসওয়াস, ভয়, মানসিক অস্থিরতা, শয়তানের প্ররোচনা এবং রুকইয়াহর জন্য প্রধান সূরা।",
        "note_en": "A primary surah for waswas, fear, inner disturbance, Shaytan’s whispers, and ruqyah.",
        "when_to_read_bn": "সকাল-সন্ধ্যা যিকর, ঘুমের আগে, ওয়াসওয়াস, ভয়, গুনাহের প্রলোভন বা রুকইয়াহতে।",
        "when_to_read_en": "In morning/evening adhkar, before sleep, during waswas, fear, sinful temptation, or ruqyah.",
        "benefit_summary_bn": "অন্তরের কুমন্ত্রণা ও শয়তানের প্ররোচনা থেকে আল্লাহর কাছে আশ্রয় চাওয়ার পূর্ণ দোয়া।",
        "benefit_summary_en": "A comprehensive dua seeking Allah’s protection from inner whispers and Shaytan’s influence.",
        "length_type": "short",
        "difficulty_level": "easy",
        "memorization_priority": "high",
        "source_url": None,
        "review_status": "pending_review",
        "display_order": 44,
        "is_featured": True,
        "is_active": True,
        "created_at": "2026-06-10T00:00:00Z",
        "updated_at": "2026-06-10T00:00:00Z",
        "version": 1
      }
    ]
    
    cleaned_duas = [clean_entry(d) for d in duas]
    
    # Save to new_duas_batch.json
    with open('new_duas_batch.json', 'w', encoding='utf-8') as f:
        json.dump(cleaned_duas, f, ensure_ascii=False, indent=2)
    print("Successfully cleaned and wrote new_duas_batch.json")

if __name__ == '__main__':
    main()
