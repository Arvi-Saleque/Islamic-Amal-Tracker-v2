import '../../../core/database/app_database.dart';

/// Defines the scope of the search query
enum DuaSearchScope {
  smart,
  meaning,
  arabic,
  transliteration,
  reference,
}

/// Helper class for smart, localized, and alias-expanded search matching
/// for Duas in the Islamic Amal Tracker v2 application.
class DuaSearchHelper {
  DuaSearchHelper._();

  /// Normalized mapping of Bangladeshi/English Romanized alias keywords to target search terms
  /// in English and Bengali.
  static const Map<String, List<String>> _aliasMap = {
    'sokal': ['morning', 'সকাল'],
    'shokal': ['morning', 'সকাল'],
    'sondha': ['evening', 'সন্ধ্যা'],
    'sandha': ['evening', 'সন্ধ্যা'],
    'bipod': [
      'danger',
      'protect',
      'save',
      'distress',
      'protection',
      'বিপদ',
      'রক্ষা',
      'উদ্ধার',
    ],
    'dukkho': ['sad', 'grief', 'distress', 'sadness', 'dukkho', 'দুঃখ', 'কষ্ট'],
    'kanna': [
      'cry',
      'crying',
      'sadness',
      'grief',
      'kanna',
      'কান্না',
      'চোখের জল',
    ],
    'reen': ['debt', 'ঋণ', 'ধার'],
    'rin': ['debt', 'ঋণ', 'ধার'],
    'rizq': ['provision', 'sustenance', 'wealth', 'rizq', 'রিজিক', 'জীবিকা'],
    'riziq': ['provision', 'sustenance', 'wealth', 'rizq', 'রিজিক', 'জীবিকা'],
    'ma baba': [
      'parent',
      'parents',
      'father',
      'mother',
      'মা',
      'বাবা',
      'পিতা',
      'মাতা',
    ],
    'baba ma': [
      'parent',
      'parents',
      'father',
      'mother',
      'মা',
      'বাবা',
      'পিতা',
      'মাতা',
    ],
    'parents': [
      'parent',
      'parents',
      'father',
      'mother',
      'parents',
      'মা',
      'বাবা',
      'পিতা',
      'মাতা',
    ],
    'porikkha': ['exam', 'study', 'knowledge', 'পরীক্ষা', 'জ্ঞান', 'পড়ালেখা'],
    'exam': ['study', 'knowledge', 'exam', 'পরীক্ষা', 'জ্ঞান', 'পড়ালেখা'],
    'ghum': ['sleep', 'bed', 'sleep', 'ghum', 'ঘুম', 'নিদ্রা'],
    'nidra': ['sleep', 'bed', 'sleep', 'nidra', 'ঘুম', 'নিদ্রা'],
    'safar': ['travel', 'journey', 'trip', 'safar', 'সফর', 'ভ্রমণ'],
    'vromon': ['travel', 'journey', 'trip', 'vromon', 'সফর', 'ভ্রমণ'],
    'osustho': [
      'ill',
      'sick',
      'shifa',
      'heal',
      'disease',
      'illness',
      'healing',
      'অসুখ',
      'অসুস্থ',
      'শিফা',
      'আরোগ্য',
    ],
    'shifa': ['shifa', 'heal', 'cure', 'healing', 'শিফা', 'আরোগ্য', 'নিরাময়'],
    'maf': ['forgive', 'pardon', 'mercy', 'forgiveness', 'maf', 'মাফ', 'ক্ষমা'],
    'khoma': [
      'forgive',
      'pardon',
      'mercy',
      'forgiveness',
      'khoma',
      'মাফ',
      'ক্ষমা',
    ],
    'tawbah': ['repent', 'repentance', 'tawbah', 'তওবা', 'অনুতাপ'],
    'dua yunus': ['yunus', 'distress', 'sadness', 'grief', 'ইউনুস', 'বিপদ'],
    'rabbana': ['rabbana', 'quranic', 'রব্বানা', 'কুরআন'],
  };

  /// Virtual filter mapping to search terms for the Quick Need Chips and Collection Cards.
  static const Map<String, List<String>> _virtualFilterTerms = {
    '__need_protection__': [
      'protect',
      'save',
      'danger',
      'protection',
      'bipod',
      'বিপদ',
      'রক্ষা',
      'উদ্ধার',
    ],
    '__need_forgiveness__': [
      'forgive',
      'pardon',
      'mercy',
      'forgiveness',
      'maf',
      'khoma',
      'মাফ',
      'ক্ষমা',
      'tawbah',
    ],
    '__need_sadness__': [
      'sad',
      'grief',
      'hardship',
      'debt',
      'fear',
      'dukkho',
      'kanna',
      'reen',
      'rin',
      'sadness',
      'distress',
      'crying',
      'দুঃখ',
      'কষ্ট',
      'কান্না',
    ],
    '__collection_hard_times__': [
      'sad',
      'grief',
      'hardship',
      'debt',
      'fear',
      'dukkho',
      'kanna',
      'reen',
      'rin',
      'sadness',
      'distress',
      'crying',
      'দুঃখ',
      'কষ্ট',
      'কান্না',
    ],
    '__need_rizq__': [
      'rizq',
      'provision',
      'wealth',
      'sustenance',
      'জীবিকা',
      'রিজিক',
    ],
    '__need_debt__': ['debt', 'reen', 'rin', 'ঋণ', 'ধার'],
    '__need_parents__': [
      'parent',
      'parents',
      'father',
      'mother',
      'baba',
      'ma',
      'parents',
      'মা',
      'বাবা',
      'পিতা',
      'মাতা',
    ],
    '__need_study__': [
      'knowledge',
      'study',
      'exam',
      'porikkha',
      'পরীক্ষা',
      'জ্ঞান',
      'পড়ালেখা',
    ],
    '__need_sleep__': ['sleep', 'bed', 'ghum', 'nidra', 'ঘুম', 'নিদ্রা'],
    '__need_travel__': [
      'travel',
      'journey',
      'trip',
      'safar',
      'vromon',
      'সফর',
      'ভ্রমণ',
    ],
    '__need_morning__': ['morning', 'sokal', 'shokal', 'সকাল'],
    '__need_evening__': ['evening', 'sondha', 'sandha', 'সন্ধ্যা'],
    '__collection_morning_evening__': [
      'morning',
      'evening',
      'sokal',
      'shokal',
      'sondha',
      'sandha',
      'সকাল',
      'সন্ধ্যা',
    ],
    '__collection_ahmadullah__': [
      'ahmadullah',
      'ahmad',
      'আহমাদুল্লাহ',
      'শায়খ',
      'shaykh',
    ],
    '__collection_life_moments__': [
      'sleep',
      'travel',
      'study',
      'family',
      'marriage',
      'journey',
      'knowledge',
      'parents',
      'ghum',
      'safar',
      'vromon',
      'porikkha',
      'ঘুম',
      'সফর',
      'ভ্রমণ',
      'পরীক্ষা',
      'মা',
      'বাবা',
    ],
    '__collection_other_authors__': [
      'hisnul muslim',
      'hisn al-muslim',
      'hisnul',
      'hisn',
      'حصন المسلم',
      'imam nawawi',
      'nawawi',
      'al-adhkar',
      'riyadus saliheen',
      'رياض الصالحين',
      'নববী',
      'ইমাম নববী',
      'হিসনুল মুসলিম',
      'হিসনুল',
      'other authors',
    ],
  };

  /// Safe normalization of user search queries and Dua database text fields.
  /// Converts to lowercase, trims whitespace, removes extra consecutive spaces,
  /// and handles null values gracefully.
  static String normalize(String? text) {
    if (text == null) return '';
    return text.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Returns the expanded set of search terms for a given query, including normalized terms and aliases.
  static Set<String> getSearchTermsForQuery(String query) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return const {};

    final searchTerms = <String>{normalizedQuery};

    // Expand search terms based on any alias keys found in the normalized query
    for (final aliasEntry in _aliasMap.entries) {
      if (normalizedQuery.contains(aliasEntry.key)) {
        for (final val in aliasEntry.value) {
          searchTerms.add(normalize(val));
        }
      }
    }
    return searchTerms;
  }

  /// Evaluates whether a [DuaEntry] and its [categoryName] matches the user's [query],
  /// taking into account normalized fields, Romanized Bangladeshi/English aliases,
  /// and the provided [DuaSearchScope].
  static bool matchesDua({
    required DuaEntry entry,
    required String categoryName,
    required String query,
    DuaSearchScope scope = DuaSearchScope.smart,
  }) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return true;

    // Build the set of search terms we are looking for (starting with the normalized query itself)
    final searchTerms = getSearchTermsForQuery(query);

    // Prepare fields to search within based on scope
    final List<String> fieldsToSearch = [];
    
    // Check if query is in Arabic (contains Arabic characters)
    final bool hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(query);
    // Check if query looks like a reference (digits and colons)
    final bool isReferenceFormat = RegExp(r'^\s*\d+[:\-]\d+').hasMatch(query);

    DuaSearchScope effectiveScope = scope;
    if (scope == DuaSearchScope.smart) {
      if (hasArabic) {
        effectiveScope = DuaSearchScope.arabic;
      } else if (isReferenceFormat) {
        effectiveScope = DuaSearchScope.reference;
      } else {
        effectiveScope = DuaSearchScope.meaning;
      }
    }

    switch (effectiveScope) {
      case DuaSearchScope.meaning:
        fieldsToSearch.addAll([
          normalize(entry.title),
          normalize(entry.englishMeaning),
          normalize(entry.banglaMeaning),
          normalize(entry.benefitNote),
          normalize(entry.metadataJson),
          normalize(categoryName),
        ]);
        break;
      case DuaSearchScope.arabic:
        fieldsToSearch.addAll([
          normalize(entry.arabicText),
        ]);
        break;
      case DuaSearchScope.transliteration:
        fieldsToSearch.addAll([
          normalize(entry.transliteration),
        ]);
        break;
      case DuaSearchScope.reference:
        fieldsToSearch.addAll([
          normalize(entry.sourceReference),
        ]);
        break;
      case DuaSearchScope.smart:
        // Fallback, should be handled by logic above, but for completeness
        fieldsToSearch.addAll([
          normalize(entry.title),
          normalize(entry.englishMeaning),
          normalize(entry.banglaMeaning),
          normalize(entry.benefitNote),
          normalize(entry.metadataJson),
          normalize(categoryName),
        ]);
        break;
    }

    // Check if any field contains any of the expanded search terms
    for (final term in searchTerms) {
      if (term.isEmpty) continue;
      for (final field in fieldsToSearch) {
        if (field.contains(term)) {
          return true;
        }
      }
    }

    return false;
  }

  static bool _isQuranicDua(String? metadataJson) {
    if (metadataJson == null || metadataJson.isEmpty) return true; // Default to dua if no metadata
    final typeMatch = RegExp(r'"dua_type"\s*:\s*"([^"]+)"').firstMatch(metadataJson);
    if (typeMatch != null) {
      final type = typeMatch.group(1)!;
      // List of dua types that are considered direct supplications
      return type.contains('direct_dua') || 
             type.contains('prophetic_quranic_dua') ||
             type.contains('direct_quranic_supplication') ||
             type == 'dua' ||
             type.contains('seeking_help') ||
             type.contains('seeking_refuge') ||
             type.contains('invocation');
    }
    return true; // Default to true if type is not found
  }

  static bool matchesVirtualFilter({
    required DuaEntry entry,
    required String categoryName,
    required String virtualFilterId,
  }) {
    if (virtualFilterId == '__collection_ahmadullah__') {
      return entry.categoryId == 'dua_category_ahmadullah';
    }

    if (virtualFilterId == '__collection_masnun__') {
      return entry.categoryId.startsWith('dua_category_masnun_');
    }

    if (virtualFilterId == '__collection_quranic_message__') {
      if (entry.categoryId == 'dua_category_quranic_message') return true;
      // Fallback for seed data where they are still under quranic category
      if (entry.categoryId == 'dua_category_quranic') {
        return !_isQuranicDua(entry.metadataJson);
      }
      return false;
    }

    if (virtualFilterId == '__collection_quranic__') {
      if (entry.categoryId == 'dua_category_quranic') {
        return _isQuranicDua(entry.metadataJson);
      }
      return false;
    }

    if (virtualFilterId == '__collection_hisnul_muslim__') {
      final src = normalize(entry.sourceReference);
      return src.contains('hisnul') ||
          src.contains('hisn') ||
          src.contains('হিসনুল');
    }

    if (virtualFilterId == '__collection_protection__') {
      return matchesVirtualFilter(
        entry: entry,
        categoryName: categoryName,
        virtualFilterId: '__need_protection__',
      );
    }

    if (virtualFilterId == '__collection_forgiveness__') {
      return matchesVirtualFilter(
        entry: entry,
        categoryName: categoryName,
        virtualFilterId: '__need_forgiveness__',
      );
    }

    if (virtualFilterId == '__collection_quranic_prophetic__') {
      return matchesQuranicCollection(entry, categoryName) ||
          matchesPropheticCollection(entry, categoryName);
    }

    final terms = _virtualFilterTerms[virtualFilterId];
    if (terms == null) {
      return true; // unknown filters match everything by default
    }

    // Prepare fields to search within
    final fieldsToSearch = [
      normalize(entry.title),
      normalize(entry.arabicText),
      normalize(entry.transliteration),
      normalize(entry.englishMeaning),
      normalize(entry.banglaMeaning),
      normalize(entry.sourceReference),
      normalize(entry.benefitNote),
      normalize(entry.metadataJson),
      normalize(categoryName),
    ];

    // If any field matches any term defined for this virtual filter, return true
    for (final rawTerm in terms) {
      final term = normalize(rawTerm);
      if (term.isEmpty) continue;
      for (final field in fieldsToSearch) {
        if (field.contains(term)) {
          return true;
        }
      }
    }

    return false;
  }

  /// Checks if a Dua belongs to the Quranic collection
  static bool matchesQuranicCollection(DuaEntry entry, String categoryName) {
    final src = normalize(entry.sourceReference);
    final cat = normalize(categoryName);
    return src.contains('quran') ||
        src.contains('surah') ||
        src.contains('কুরআন') ||
        src.contains('কুরআনিক') ||
        src.contains('সূরা') ||
        cat.contains('quran') ||
        cat.contains('quranic') ||
        cat.contains('surah') ||
        cat.contains('কুরআন') ||
        cat.contains('কুরআনিক') ||
        cat.contains('সূরা');
  }

  /// Checks if a Dua belongs to the Prophetic collection
  static bool matchesPropheticCollection(DuaEntry entry, String categoryName) {
    final src = normalize(entry.sourceReference);
    final cat = normalize(categoryName);

    bool hasAhmadHadithSource(String text) {
      return text.contains('musnad ahmad') ||
          RegExp(r'(?:^|[\s,])ahmad\s*:').hasMatch(text);
    }

    bool hasMatch(String text) {
      return text.contains('bukhari') ||
          text.contains('muslim') ||
          text.contains('tirmidhi') ||
          text.contains('dawud') ||
          text.contains('majah') ||
          text.contains('nasai') ||
          hasAhmadHadithSource(text) ||
          text.contains('hadith') ||
          text.contains('sunnah') ||
          text.contains('prophetic') ||
          text.contains('prophet') ||
          text.contains('হাদিস') ||
          text.contains('সুন্নাহ') ||
          text.contains('নবী') ||
          text.contains('রাসূল');
    }

    return hasMatch(src) || hasMatch(cat);
  }
}
