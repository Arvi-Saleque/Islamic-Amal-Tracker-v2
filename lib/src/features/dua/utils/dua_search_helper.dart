import '../../../core/database/app_database.dart';
import '../models/dua_search_models.dart';
import 'dua_l10n_helper.dart';

enum DuaSearchScope { smart, meaning, arabic, transliteration, reference }

enum DuaTermMatchType { primary, alias }

class DuaFieldMatch {
  final String text;
  final DuaTermMatchType type;

  const DuaFieldMatch({required this.text, required this.type});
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

  /// Normalizes Arabic text by removing Harakat (diacritics), Tanwin,
  /// Quranic annotation marks, and Tatweel, to allow for robust matching.
  static String normalizeArabic(String? text) {
    if (text == null) return '';
    return text
        .replaceAll(
          RegExp(
            r'[\u0610-\u061A'
            r'\u064B-\u065F'
            r'\u0670'
            r'\u06D6-\u06ED'
            r'\u08D3-\u08FF]',
          ),
          '',
        )
        .replaceAll('\u0640', '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ی', 'ي')
        .replaceAll('ک', 'ك')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Normalizes references by converting Bengali digits to English digits
  /// and standardizing whitespace.
  static String normalizeReference(String? text) {
    if (text == null) return '';
    const map = {
      '০': '0',
      '১': '1',
      '২': '2',
      '৩': '3',
      '৪': '4',
      '৫': '5',
      '৬': '6',
      '৭': '7',
      '৮': '8',
      '৯': '9',
    };
    String mapped = text;
    map.forEach((bn, en) {
      mapped = mapped.replaceAll(bn, en);
    });
    return normalize(mapped);
  }

  /// Returns the expanded set of search terms for a given query, including normalized terms and aliases.
  static Set<String> getSearchTermsForQuery(String query) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return const {};

    final searchTerms = <String>{normalizedQuery};

    // Expand search terms based on any alias keys found in the normalized query
    for (final aliasEntry in _aliasMap.entries) {
      final aliasKey = aliasEntry.key;
      // Word boundary match to prevent false positives (e.g., 'rin' matching inside 'string')
      if (normalizedQuery == aliasKey ||
          RegExp(
            '(^|[\\s,.;:!?()\\[\\]{}])'
            '${RegExp.escape(aliasKey)}'
            '(?=\$|[\\s,.;:!?()\\[\\]{}])',
          ).hasMatch(normalizedQuery)) {
        for (final val in aliasEntry.value) {
          searchTerms.add(normalize(val));
        }
      }
    }
    return searchTerms;
  }

  /// Evaluates whether a [DuaSearchDocument] matches the user's [query],
  /// returning a [DuaSearchMatch] with detailed match fields and ranking score.
  static DuaSearchMatch searchDua({
    required DuaSearchDocument document,
    required String query,
    DuaSearchScope scope = DuaSearchScope.smart,
  }) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) return DuaSearchMatch.noMatch();

    final searchTerms = getSearchTermsForQuery(query);
    final primaryTerms = {normalizedQuery};
    final aliasTerms = searchTerms.difference(primaryTerms);

    final isReferenceFormat = RegExp(
      r'^\s*\d+[:\-]\d+',
    ).hasMatch(normalizeReference(query));
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(query);

    DuaSearchScope effectiveScope = scope;
    if (scope == DuaSearchScope.smart) {
      if (hasArabic) {
        effectiveScope = DuaSearchScope.arabic;
      } else if (isReferenceFormat) {
        effectiveScope = DuaSearchScope.reference;
      }
    }

    final matchedFields = <DuaMatchField>{};
    final matchedTexts = <DuaMatchField, String>{};
    double maxScore = 0.0;
    DuaMatchField? primaryField;

    void addMatch(DuaMatchField field, double score, {String? matchedString}) {
      matchedFields.add(field);
      if (matchedString != null) {
        matchedTexts[field] = matchedString;
      }
      if (score > maxScore) {
        maxScore = score;
        primaryField = field;
      }
    }

    DuaFieldMatch? bestMatch(
      String? textBn,
      String? textEn, {
      bool isArabic = false,
    }) {
      final bnPrimary = checkMatches(textBn, primaryTerms, isArabic: isArabic);
      if (bnPrimary != null) {
        return DuaFieldMatch(text: bnPrimary, type: DuaTermMatchType.primary);
      }

      final enPrimary = checkMatches(textEn, primaryTerms, isArabic: isArabic);
      if (enPrimary != null) {
        return DuaFieldMatch(text: enPrimary, type: DuaTermMatchType.primary);
      }

      if (aliasTerms.isNotEmpty) {
        final bnAlias = checkMatches(textBn, aliasTerms, isArabic: isArabic);
        if (bnAlias != null) {
          return DuaFieldMatch(text: bnAlias, type: DuaTermMatchType.alias);
        }

        final enAlias = checkMatches(textEn, aliasTerms, isArabic: isArabic);
        if (enAlias != null) {
          return DuaFieldMatch(text: enAlias, type: DuaTermMatchType.alias);
        }
      }
      return null;
    }

    bool hasPrimaryMatch = false;

    void addFieldMatch(
      DuaMatchField field,
      double baseScore,
      DuaFieldMatch? match,
    ) {
      if (match == null) return;

      if (match.type == DuaTermMatchType.primary) {
        hasPrimaryMatch = true;
      }

      final finalScore =
          baseScore + (match.type == DuaTermMatchType.primary ? 0.05 : 0.0);

      addMatch(field, finalScore, matchedString: match.text);
    }

    // Meaning check
    if (effectiveScope == DuaSearchScope.meaning ||
        effectiveScope == DuaSearchScope.smart) {
      addFieldMatch(
        DuaMatchField.title,
        1.0,
        bestMatch(document.titleBn, document.titleEn),
      );
      addFieldMatch(
        DuaMatchField.meaning,
        0.9,
        bestMatch(document.meaningBn, document.meaningEn),
      );
      addFieldMatch(
        DuaMatchField.note,
        0.7,
        bestMatch(document.noteBn, document.noteEn),
      );
      addFieldMatch(
        DuaMatchField.category,
        0.6,
        bestMatch(document.categoryNameBn, document.categoryNameEn),
      );
    }

    final bookId = document.bookId;
    final bool isQuranic = bookId == 'quranic_dua' || bookId == 'quranic_msg';

    // Transliteration check
    if (!isQuranic &&
        (effectiveScope == DuaSearchScope.transliteration ||
            effectiveScope == DuaSearchScope.smart)) {
      addFieldMatch(
        DuaMatchField.transliteration,
        0.8,
        bestMatch(document.transliterationBn, document.transliterationEn),
      );
    }

    // Arabic check
    if (effectiveScope == DuaSearchScope.arabic ||
        effectiveScope == DuaSearchScope.smart) {
      addFieldMatch(
        DuaMatchField.arabic,
        0.85,
        bestMatch(
          document.arabicIndopak,
          document.arabicUthmani,
          isArabic: true,
        ),
      );
    }

    // Reference check
    if (effectiveScope == DuaSearchScope.reference ||
        effectiveScope == DuaSearchScope.smart) {
      final primaryRefTerms = primaryTerms
          .map((t) => normalizeReference(t))
          .toSet();
      final aliasRefTerms = aliasTerms
          .map((t) => normalizeReference(t))
          .toSet();

      DuaFieldMatch? bestRefMatch(String? textBn, String? textEn) {
        final normBn = normalizeReference(textBn);
        if (checkMatches(normBn, primaryRefTerms) != null) {
          return DuaFieldMatch(text: textBn!, type: DuaTermMatchType.primary);
        }

        final normEn = normalizeReference(textEn);
        if (checkMatches(normEn, primaryRefTerms) != null) {
          return DuaFieldMatch(text: textEn!, type: DuaTermMatchType.primary);
        }

        if (aliasRefTerms.isNotEmpty) {
          if (checkMatches(normBn, aliasRefTerms) != null) {
            return DuaFieldMatch(text: textBn!, type: DuaTermMatchType.alias);
          }
          if (checkMatches(normEn, aliasRefTerms) != null) {
            return DuaFieldMatch(text: textEn!, type: DuaTermMatchType.alias);
          }
        }
        return null;
      }

      addFieldMatch(
        DuaMatchField.reference,
        0.65,
        bestRefMatch(document.referenceBn, document.referenceEn),
      );
    }

    if (matchedFields.isNotEmpty) {
      return DuaSearchMatch(
        isMatch: true,
        matchedFields: matchedFields,
        matchedTexts: matchedTexts,
        score: maxScore,
        primaryField: primaryField,
        hasPrimaryMatch: hasPrimaryMatch,
      );
    }

    return DuaSearchMatch.noMatch();
  }

  /// Whether a Quranic entry belongs in the "Quranic Duas" book (else the
  /// "Quranic Messages" book). The seed states it as `kind`; the dua_type
  /// rule is only a fallback for data without it.
  static bool _isQuranicDua(DuaEntry entry) {
    final metadata = DuaL10nHelper.metadataOf(entry);
    if (metadata.isEmpty) return true; // Default to dua if no metadata
    final kind = metadata['kind'];
    if (kind is String) return kind == 'dua';
    final type = metadata['dua_type'];
    if (type is String) {
      return type.contains('direct_dua') ||
          type.contains('prophetic_dua') ||
          type.contains('quranic_dua') ||
          type.contains('supplication') ||
          type == 'dua' ||
          type.contains('seeking_help') ||
          type.contains('seeking_refuge') ||
          type.contains('invocation');
    }
    return true;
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
        return !_isQuranicDua(entry);
      }
      return false;
    }

    if (virtualFilterId == '__collection_quranic__') {
      if (entry.categoryId == 'dua_category_quranic') {
        return _isQuranicDua(entry);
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

  /// Checks if the given set of terms matches the text (useful for UI fallback logic).
  static String? checkMatches(
    String? text,
    Set<String> terms, {
    bool isArabic = false,
  }) {
    if (text == null || text.isEmpty) return null;
    final norm = isArabic ? normalizeArabic(text) : normalize(text);
    if (norm.isEmpty) return null;
    for (final term in terms) {
      if (term.isEmpty) continue;
      final normTerm = isArabic ? normalizeArabic(term) : term;

      final isAscii = RegExp(r'^[\x00-\x7F]+$').hasMatch(normTerm);
      if (!isArabic && isAscii) {
        // Enforce word boundaries for ASCII terms to prevent false positives
        // like "reen" matching "kafireen" or "ma" matching "mashaAllah".
        // For short terms (<= 5 chars), require full word boundary.
        // For longer terms, require at least a boundary at the start.
        final regexStr = normTerm.length <= 5
            ? '(^|\\b|\\s)${RegExp.escape(normTerm)}(\\b|\\s|\$)'
            : '(^|\\b|\\s)${RegExp.escape(normTerm)}';
        if (RegExp(regexStr).hasMatch(norm)) return text;
      } else {
        if (norm.contains(normTerm)) return text;
        if (isArabic) {
          // Quranic text is in mushaf (Uthmani) spelling, which often leaves
          // out an alif that everyday spelling writes (العلمين / العالمين).
          final looseTerm = _arabicLoose(normTerm);
          if (looseTerm.length >= 2 && _arabicLoose(norm).contains(looseTerm)) {
            return text;
          }
        }
      }
    }
    return null;
  }

  static String _arabicLoose(String normalized) =>
      normalized.replaceAll('ا', '').replaceAll('ة', 'ه');

  /// Returns a comparison result based strictly on match quality:
  /// 1. hasPrimaryMatch == true
  /// 2. score descending
  /// Returns 0 if there's a tie in match quality or if both matches are null.
  static int compareMatchQuality(
    DuaSearchMatch? matchA,
    DuaSearchMatch? matchB,
  ) {
    final primaryCompare = (matchB?.hasPrimaryMatch == true ? 1 : 0).compareTo(
      matchA?.hasPrimaryMatch == true ? 1 : 0,
    );
    if (primaryCompare != 0) return primaryCompare;

    final scoreA = matchA?.score ?? 0;
    final scoreB = matchB?.score ?? 0;
    return scoreB.compareTo(scoreA);
  }

  /// Shared comparator for sorting search results.
  ///
  /// Sorting priority:
  /// 1. hasPrimaryMatch == true (exact matches above alias matches)
  /// 2. score descending (higher score first)
  /// 3. entry.sortOrder ascending
  /// 4. entry.id ascending
  static int compareSearchMatches({
    required DuaEntry a,
    required DuaSearchMatch? matchA,
    required DuaEntry b,
    required DuaSearchMatch? matchB,
  }) {
    final matchCompare = compareMatchQuality(matchA, matchB);
    if (matchCompare != 0) return matchCompare;

    final sortCompare = a.sortOrder.compareTo(b.sortOrder);
    if (sortCompare != 0) return sortCompare;

    return a.id.compareTo(b.id);
  }
}
