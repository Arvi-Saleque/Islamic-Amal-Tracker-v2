import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import 'dua_l10n_helper.dart';

enum QuranicDuaContentStyle { category, surah }

class QuranicDuaInfo {
  const QuranicDuaInfo({
    required this.surahNo,
    required this.ayahStart,
    required this.ayahEnd,
    required this.surahNameEn,
    required this.surahNameBn,
    required this.surahNameAr,
    required this.categoryKey,
    required this.categoryLabelEn,
    required this.categoryLabelBn,
    required this.displayOrder,
  });

  final int? surahNo;
  final int? ayahStart;
  final int? ayahEnd;
  final String surahNameEn;
  final String surahNameBn;
  final String surahNameAr;
  final String categoryKey;
  final String categoryLabelEn;
  final String categoryLabelBn;
  final int displayOrder;

  String surahLabel(BuildContext context) {
    final name = DuaL10nHelper.isBangla(context)
        ? _firstText(surahNameBn, surahNameEn)
        : _firstText(surahNameEn, surahNameBn);
    return name.isEmpty ? 'Unknown Surah' : name;
  }

  String categoryLabel(BuildContext context) {
    return DuaL10nHelper.isBangla(context)
        ? _firstText(categoryLabelBn, categoryLabelEn)
        : _firstText(categoryLabelEn, categoryLabelBn);
  }

  bool matchesSurahRange({
    required int? selectedSurahNo,
    required int? selectedAyahStart,
    required int? selectedAyahEnd,
  }) {
    if (selectedSurahNo == null) return true;
    if (surahNo != selectedSurahNo) return false;
    if (selectedAyahStart == null && selectedAyahEnd == null) return true;

    final entryStart = ayahStart ?? ayahEnd;
    final entryEnd = ayahEnd ?? ayahStart;
    if (entryStart == null || entryEnd == null) return false;

    final rangeStart = selectedAyahStart ?? 1;
    final rangeEnd = selectedAyahEnd ?? selectedAyahStart ?? entryEnd;
    return entryStart <= rangeEnd && entryEnd >= rangeStart;
  }

  static QuranicDuaInfo fromEntry(
    DuaEntry entry, {
    required String fallbackCategoryId,
    required String fallbackCategoryName,
  }) {
    final metadata = DuaL10nHelper.metadataOf(entry);
    final parsedRef = _parseSourceReference(entry.sourceReference);

    final categoryLabel = _string(metadata['category']);
    final rawCategoryEn = _firstText(categoryLabel, fallbackCategoryName);
    final mappedCategory = _mapToBroadCategory(rawCategoryEn);

    return QuranicDuaInfo(
      surahNo: _int(metadata['surah_no']) ?? parsedRef?.surahNo,
      ayahStart: _int(metadata['ayah_start']) ?? parsedRef?.ayahNo,
      ayahEnd:
          _int(metadata['ayah_end']) ??
          _int(metadata['ayah_start']) ??
          parsedRef?.ayahNo,
      surahNameEn: _firstText(
        _string(metadata['surah_name_en']),
        _surahNameEn(_int(metadata['surah_no']) ?? parsedRef?.surahNo),
      ),
      surahNameBn: _firstText(
        _string(metadata['surah_name_bn']),
        _surahNamesBn[_int(metadata['surah_no']) ?? parsedRef?.surahNo] ?? '',
      ),
      surahNameAr: _string(metadata['surah_name_ar']),
      categoryKey: mappedCategory.key,
      categoryLabelEn: mappedCategory.en,
      categoryLabelBn: mappedCategory.bn,
      displayOrder: _int(metadata['display_order']) ?? entry.sortOrder,
    );
  }
}

class _BroadCategory {
  final String key;
  final String en;
  final String bn;
  final List<String> keywords;

  const _BroadCategory(this.key, this.en, this.bn, this.keywords);
}

// Keywords match the start of a word in the entry's category ("forgiv"
// matches "forgiveness"); a leading "=" asks for the whole word ("=sin", so
// "blessing" and "choosing" are not about sin). Earlier categories win.
const _broadCategories = [
  _BroadCategory('trust', 'Trust in Allah', 'আল্লাহর উপর ভরসা', [
    'trust',
    'tawakkul',
    'reliance',
    'rely',
    'sufficien',
    'victory',
    'help',
    'support',
    'courage',
  ]),
  _BroadCategory('faith', 'Faith & Tawhid', 'ঈমান ও তাওহীদ', [
    'faith',
    'belief',
    'believ',
    'iman',
    'tawhid',
    'tawheed',
    'taqwa',
    'surrender',
    'submission',
    'islam',
    'covenant',
    'obedien',
  ]),
  _BroadCategory('forgiveness', 'Forgiveness & Repentance', 'ক্ষমা ও তওবা', [
    'forgiv',
    'tawbah',
    'repent',
    'istighfar',
    '=sin',
    '=sins',
    'purif',
    'pure',
  ]),
  _BroadCategory('patience', 'Patience & Hardship', 'ধৈর্য ও বিপদ', [
    'patien',
    'sabr',
    'hardship',
    'distress',
    'grief',
    'trial',
    '=ease',
    'steadfast',
    'relief',
    'healing',
    'illness',
    'sickness',
  ]),
  _BroadCategory('hereafter', 'Hereafter', 'আখিরাত', [
    'jannah',
    'akhirah',
    'hereafter',
    'hell',
    'jahannam',
    'fire',
    'paradise',
    'success',
    'accountab',
    'reward',
    'judgment',
    'death',
  ]),
  _BroadCategory('protection', 'Protection', 'আশ্রয় ও নিরাপত্তা', [
    'protect',
    'refuge',
    'shaytan',
    'oppress',
    'safety',
    'security',
    'wrongdoing',
    'travel',
    'evil',
  ]),
  _BroadCategory('guidance', 'Guidance & Knowledge', 'হিদায়াত ও জ্ঞান', [
    'guidance',
    'guide',
    'light',
    'quran',
    'knowledge',
    'learn',
    'insight',
    'truth',
    'discern',
    'revelation',
    'wisdom',
  ]),
  _BroadCategory('family', 'Family & Society', 'পরিবার ও সমাজ', [
    'family',
    'parent',
    'marriage',
    'children',
    'offspring',
    'brotherhood',
    'society',
    'leadership',
    'justice',
    'honest',
    'character',
    'integrity',
    'kindness',
    'modesty',
    'dawah',
    'company',
    'akhlaq',
    'manners',
  ]),
  _BroadCategory('mercy', 'Mercy & Grace', 'রহমত ও অনুগ্রহ', [
    'mercy',
    'grace',
    'bless',
    'love',
    'pleasure',
    'peace',
    'hope',
    'barakah',
  ]),
  _BroadCategory('worship', 'Worship & Praise', 'ইবাদত ও প্রশংসা', [
    'worship',
    'praise',
    'tasbih',
    'gratitude',
    'grateful',
    'prayer',
    'salah',
    'zakah',
    'charity',
    'night',
    'humility',
    'sacrifice',
    'dhikr',
    'remembrance',
    'khushu',
    'sincerity',
    'ikhlas',
    'righteous',
    'deeds',
    'acceptance',
    'invocation',
    'dua',
  ]),
  _BroadCategory('provision', 'Provision & Wealth', 'রিযিক ও সম্পদ', [
    'rizq',
    'provision',
    'wealth',
    'sustenance',
  ]),
];

const _generalCategory = _BroadCategory(
  'general',
  'General Duas',
  'সাধারণ দোয়া',
  [],
);

_BroadCategory _mapToBroadCategory(String originalCategoryEn) {
  final lower = originalCategoryEn.toLowerCase();
  if (lower.isEmpty ||
      lower.contains('quranic duas') ||
      lower.contains('quranic messages')) {
    return _generalCategory;
  }
  final words = RegExp('[a-z]+').allMatches(lower).map((m) => m[0]!).toList();
  bool matches(String keyword) => keyword.startsWith('=')
      ? words.contains(keyword.substring(1))
      : words.any((word) => word.startsWith(keyword));

  for (final broad in _broadCategories) {
    if (broad.keywords.any(matches)) return broad;
  }
  return _generalCategory;
}

class QuranicDuaSurahOption {
  const QuranicDuaSurahOption({
    required this.surahNo,
    required this.nameEn,
    required this.nameBn,
    required this.nameAr,
  });

  final int surahNo;
  final String nameEn;
  final String nameBn;
  final String nameAr;

  String label(BuildContext context) {
    final name = DuaL10nHelper.isBangla(context)
        ? _firstText(nameBn, nameEn)
        : _firstText(nameEn, nameBn);
    return name.isEmpty ? 'Unknown Surah' : name;
  }
}

class QuranicDuaCategoryOption {
  const QuranicDuaCategoryOption({
    required this.key,
    required this.labelEn,
    required this.labelBn,
  });

  final String key;
  final String labelEn;
  final String labelBn;

  String label(BuildContext context) {
    return DuaL10nHelper.isBangla(context)
        ? _firstText(labelBn, labelEn)
        : _firstText(labelEn, labelBn);
  }
}

class QuranicDuaEntryContext {
  const QuranicDuaEntryContext({
    required this.entry,
    required this.categoryId,
    required this.categoryName,
    required this.category,
    required this.info,
  });

  final DuaEntry entry;
  final String categoryId;
  final String categoryName;
  final DuaCategory? category;
  final QuranicDuaInfo info;
}

class QuranicDuaFilterHelper {
  QuranicDuaFilterHelper._();

  static String getSurahNameBn(int surahNo) {
    return _surahNamesBn[surahNo] ?? 'Unknown Surah';
  }

  static List<QuranicDuaEntryContext> contextsFromGroups(
    Iterable<dynamic> groups,
  ) {
    final contexts = <QuranicDuaEntryContext>[];
    for (final group in groups) {
      final String groupId = group.id as String;
      final String groupTitle = group.title as String;
      final DuaCategory? category = group.category as DuaCategory?;
      final List<DuaEntry> entries = List<DuaEntry>.from(group.entries);

      for (final entry in entries) {
        contexts.add(
          QuranicDuaEntryContext(
            entry: entry,
            categoryId: groupId,
            categoryName: groupTitle,
            category: category,
            info: QuranicDuaInfo.fromEntry(
              entry,
              fallbackCategoryId: groupId,
              fallbackCategoryName: groupTitle,
            ),
          ),
        );
      }
    }
    return contexts;
  }

  static List<QuranicDuaSurahOption> surahOptions(
    Iterable<QuranicDuaEntryContext> contexts,
  ) {
    final options = <int, QuranicDuaSurahOption>{};
    for (final context in contexts) {
      final surahNo = context.info.surahNo;
      if (surahNo == null) continue;
      options.putIfAbsent(
        surahNo,
        () => QuranicDuaSurahOption(
          surahNo: surahNo,
          nameEn: context.info.surahNameEn,
          nameBn: context.info.surahNameBn,
          nameAr: context.info.surahNameAr,
        ),
      );
    }
    final result = options.values.toList()
      ..sort((a, b) => a.surahNo.compareTo(b.surahNo));
    return result;
  }

  static List<QuranicDuaCategoryOption> categoryOptions(
    Iterable<QuranicDuaEntryContext> contexts,
  ) {
    final options = <String, QuranicDuaCategoryOption>{};
    for (final context in contexts) {
      options.putIfAbsent(
        context.info.categoryKey,
        () => QuranicDuaCategoryOption(
          key: context.info.categoryKey,
          labelEn: context.info.categoryLabelEn,
          labelBn: context.info.categoryLabelBn,
        ),
      );
    }
    final result = options.values.toList()
      ..sort((a, b) => a.labelEn.compareTo(b.labelEn));
    return result;
  }
}

class _QuranReference {
  const _QuranReference({required this.surahNo, required this.ayahNo});

  final int surahNo;
  final int ayahNo;
}

_QuranReference? _parseSourceReference(String sourceReference) {
  final numberedMatch = RegExp(
    r'(\d{1,3})\s*:\s*(\d{1,3})',
  ).firstMatch(sourceReference);
  if (numberedMatch != null) {
    final surahNo = int.tryParse(numberedMatch.group(1) ?? '');
    final ayahNo = int.tryParse(numberedMatch.group(2) ?? '');
    if (surahNo == null || ayahNo == null) return null;

    return _QuranReference(surahNo: surahNo, ayahNo: ayahNo);
  }

  final namedMatch = RegExp(
    r"surah\s+([a-z\-\s\']+)\s*:\s*(\d{1,3})",
    caseSensitive: false,
  ).firstMatch(sourceReference);
  if (namedMatch == null) return null;

  final surahNo = _surahNoFromName(namedMatch.group(1) ?? '');
  final ayahNo = int.tryParse(namedMatch.group(2) ?? '');
  if (surahNo == null || ayahNo == null) return null;

  return _QuranReference(surahNo: surahNo, ayahNo: ayahNo);
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String _string(Object? value) {
  if (value is String) return value.trim();
  return '';
}

String _firstText(String first, [String second = '', String third = '']) {
  for (final value in [first, second, third]) {
    if (value.trim().isNotEmpty) return value.trim();
  }
  return '';
}

String _slug(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}

String _surahNameEn(int? surahNo) {
  if (surahNo == null) return '';
  return _surahNamesEn[surahNo] ?? '';
}

int? _surahNoFromName(String value) {
  final normalized = _slug(value);
  return _surahNameAliases[normalized];
}

const _surahNameAliases = {
  'al_baqarah': 2,
  'baqarah': 2,
  'al_imran': 3,
  'ali_imran': 3,
  'imran': 3,
  'al_araf': 7,
  'araf': 7,
  'ta_ha': 20,
  'taha': 20,
  'al_anbiya': 21,
  'anbiya': 21,
  'at_tahrim': 66,
  'al_tahrim': 66,
  'tahrim': 66,
};

const _surahNamesEn = {
  1: 'Al-Fatihah',
  2: 'Al-Baqarah',
  3: "Ali 'Imran",
  4: 'An-Nisa',
  5: "Al-Ma'idah",
  6: "Al-An'am",
  7: "Al-A'raf",
  8: 'Al-Anfal',
  9: 'At-Tawbah',
  10: 'Yunus',
  11: 'Hud',
  12: 'Yusuf',
  13: "Ar-Ra'd",
  14: 'Ibrahim',
  15: 'Al-Hijr',
  16: 'An-Nahl',
  17: 'Al-Isra',
  18: 'Al-Kahf',
  19: 'Maryam',
  20: 'Taha',
  21: 'Al-Anbiya',
  22: 'Al-Hajj',
  23: "Al-Mu'minun",
  24: 'An-Nur',
  25: 'Al-Furqan',
  26: "Ash-Shu'ara",
  27: 'An-Naml',
  28: 'Al-Qasas',
  29: "Al-'Ankabut",
  30: 'Ar-Rum',
  31: 'Luqman',
  32: 'As-Sajdah',
  33: 'Al-Ahzab',
  34: 'Saba',
  35: 'Fatir',
  36: 'Ya-Sin',
  37: 'As-Saffat',
  38: 'Sad',
  39: 'Az-Zumar',
  40: 'Ghafir',
  41: 'Fussilat',
  42: 'Ash-Shuraa',
  43: 'Az-Zukhruf',
  44: 'Ad-Dukhan',
  45: 'Al-Jathiyah',
  46: 'Al-Ahqaf',
  47: 'Muhammad',
  48: 'Al-Fath',
  49: 'Al-Hujurat',
  50: 'Qaf',
  51: 'Adh-Dhariyat',
  52: 'At-Tur',
  53: 'An-Najm',
  54: 'Al-Qamar',
  55: 'Ar-Rahman',
  56: "Al-Waqi'ah",
  57: 'Al-Hadid',
  58: 'Al-Mujadila',
  59: 'Al-Hashr',
  60: 'Al-Mumtahanah',
  61: 'As-Saff',
  62: "Al-Jumu'ah",
  63: 'Al-Munafiqun',
  64: 'At-Taghabun',
  65: 'At-Talaq',
  66: 'At-Tahrim',
  67: 'Al-Mulk',
  68: 'Al-Qalam',
  69: 'Al-Haqqah',
  70: "Al-Ma'arij",
  71: 'Nuh',
  72: 'Al-Jinn',
  73: 'Al-Muzzammil',
  74: 'Al-Muddaththir',
  75: 'Al-Qiyamah',
  76: 'Al-Insan',
  77: 'Al-Mursalat',
  78: 'An-Naba',
  79: "An-Nazi'at",
  80: 'Abasa',
  81: 'At-Takwir',
  82: 'Al-Infitar',
  83: 'Al-Mutaffifin',
  84: 'Al-Inshiqaq',
  85: 'Al-Buruj',
  86: 'At-Tariq',
  87: "Al-A'la",
  88: 'Al-Ghashiyah',
  89: 'Al-Fajr',
  90: 'Al-Balad',
  91: 'Ash-Shams',
  92: 'Al-Layl',
  93: 'Ad-Duhaa',
  94: 'Ash-Sharh',
  95: 'At-Tin',
  96: 'Al-Alaq',
  97: 'Al-Qadr',
  98: 'Al-Bayyinah',
  99: 'Az-Zalzalah',
  100: 'Al-Adiyat',
  101: "Al-Qari'ah",
  102: 'At-Takathur',
  103: 'Al-Asr',
  104: 'Al-Humazah',
  105: 'Al-Fil',
  106: 'Quraysh',
  107: "Al-Ma'un",
  108: 'Al-Kawthar',
  109: 'Al-Kafirun',
  110: 'An-Nasr',
  111: 'Al-Masad',
  112: 'Al-Ikhlas',
  113: 'Al-Falaq',
  114: 'An-Nas',
};
const _surahNamesBn = {
  1: 'আল-ফাতিহা',
  2: 'আল-বাকারা',
  3: 'আলে ইমরান',
  4: 'আন-নিসা',
  5: 'আল-মায়িদাহ',
  6: 'আল-আনআম',
  7: 'আল-আরাফ',
  8: 'আল-আনফাল',
  9: 'আত-তাওবাহ',
  10: 'ইউনূস',
  11: 'হূদ',
  12: 'ইউসুফ',
  13: 'আর-রাদ',
  14: 'ইব্রাহীম',
  15: 'আল-হিজর',
  16: 'আন-নাহল',
  17: 'বনী ইসরাঈল',
  18: 'আল-কাহফ',
  19: 'মারইয়াম',
  20: 'ত্বোয়াহা',
  21: 'আল-আম্বিয়া',
  22: 'আল-হাজ্জ',
  23: 'আল-মুমিনূন',
  24: 'আন-নূর',
  25: 'আল-ফুরকান',
  26: 'আশ-শুআরা',
  27: 'আন-নামল',
  28: 'আল-কাসাস',
  29: 'আল-আনকাবূত',
  30: 'আর-রূম',
  31: 'লুকমান',
  32: 'আস-সাজদাহ',
  33: 'আল-আহযাব',
  34: 'সাবা',
  35: 'ফাতির',
  36: 'ইয়াসীন',
  37: 'আস-সাফফাত',
  38: 'ছোয়াদ',
  39: 'আয-যুমার',
  40: 'গাফির',
  41: 'হা-মীম সিজদাহ',
  42: 'আশ-শূরা',
  43: 'আয-যুখরুফ',
  44: 'আদ-দুখান',
  45: 'আল-জাসিয়াহ',
  46: 'আল-আহকাফ',
  47: 'মুহাম্মদ',
  48: 'আল-ফাতহ',
  49: 'আল-হুজুরাত',
  50: 'ক্বাফ',
  51: 'আয-যারিয়াত',
  52: 'আত-তূর',
  53: 'আন-নাজম',
  54: 'আল-কামার',
  55: 'আর-রহমান',
  56: 'আল-ওয়াক্বিয়াহ',
  57: 'আল-হাদীদ',
  58: 'আল-মুজাদালাহ',
  59: 'আল-হাশর',
  60: 'আল-মুমতাহিনাহ',
  61: 'আস-সফ',
  62: 'আল-জুমুআহ',
  63: 'আল-মুনাফিকূন',
  64: 'আত-তাগাবুন',
  65: 'আত-ত্বালাক',
  66: 'আত-তাহরীম',
  67: 'আল-মুলক',
  68: 'আল-ক্বলম',
  69: 'আল-হাক্কাহ',
  70: 'আল-মাআরিজ',
  71: 'নূহ',
  72: 'আল-জিন',
  73: 'আল-মুযযাম্মিল',
  74: 'আল-মুদ্দাসসির',
  75: 'আল-কিয়ামাহ',
  76: 'আদ-দাহর',
  77: 'আল-মুরসালাত',
  78: 'আন-নাবা',
  79: 'আন-নাযিয়াত',
  80: 'আবাসা',
  81: 'আত-তাকভীর',
  82: 'আল-ইনফিতার',
  83: 'আল-মুততাফফিফীন',
  84: 'আল-ইনশিকাক',
  85: 'আল-বুরূজ',
  86: 'আত-ত্বারিক',
  87: 'আল-আলা',
  88: 'আল-গাশিয়াহ',
  89: 'আল-ফজর',
  90: 'আল-বালাদ',
  91: 'আশ-শামস',
  92: 'আল-লাইল',
  93: 'আদ-দুহা',
  94: 'আল-ইনশিরাহ',
  95: 'আত-তীন',
  96: 'আল-আলাক',
  97: 'আল-কদর',
  98: 'আল-বাইয়্যিনাহ',
  99: 'আয-যিলযাল',
  100: 'আল-আদিয়াত',
  101: 'আল-কারিআহ',
  102: 'আত-তাকাসুর',
  103: 'আল-আসর',
  104: 'আল-হুমাযাহ',
  105: 'আল-ফীল',
  106: 'কুরাইশ',
  107: 'আল-মাউন',
  108: 'আল-কাউসার',
  109: 'আল-কাফিরূন',
  110: 'আন-নাসর',
  111: 'আল-লাহাব',
  112: 'আল-ইখলাস',
  113: 'আল-ফালাক',
  114: 'আন-নাস',
};
