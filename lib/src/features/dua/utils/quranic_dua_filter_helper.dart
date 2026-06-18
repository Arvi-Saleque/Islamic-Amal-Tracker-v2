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

const _broadCategories = [
  _BroadCategory('faith', 'Faith & Tawhid', 'ঈমান ও তাওহীদ', ['faith', 'belief', 'tawhid', 'surrender', 'submission', 'islam', 'allah', 'covenant']),
  _BroadCategory('forgiveness', 'Forgiveness & Repentance', 'ক্ষমা ও তওবা', ['forgive', 'tawbah', 'repent', 'istighfar', 'sin', 'purification', 'pure']),
  _BroadCategory('patience', 'Patience & Hardship', 'ধৈর্য ও বিপদ', ['patience', 'hardship', 'distress', 'grief', 'trial', 'ease', 'steadfastness', 'relief']),
  _BroadCategory('hereafter', 'Hereafter', 'আখিরাত', ['jannah', 'akhirah', 'hell', 'jahannam', 'fire', 'paradise', 'success', 'accountability', 'reward']),
  _BroadCategory('protection', 'Protection', 'আশ্রয় ও নিরাপত্তা', ['protect', 'refuge', 'shaytan', 'oppress', 'safety', 'security', 'wrongdoing']),
  _BroadCategory('guidance', 'Guidance & Knowledge', 'হিদায়াত ও জ্ঞান', ['guidance', 'light', 'quran', 'knowledge', 'learn', 'insight', 'truth', 'discernment', 'revelation']),
  _BroadCategory('family', 'Family & Society', 'পরিবার ও সমাজ', ['family', 'parent', 'marriage', 'brotherhood', 'society', 'leadership']),
  _BroadCategory('mercy', 'Mercy & Grace', 'রহমত ও অনুগ্রহ', ['mercy', 'grace', 'bless', 'love', 'pleasure', 'peace']),
  _BroadCategory('worship', 'Worship & Praise', 'ইবাদত ও প্রশংসা', ['worship', 'praise', 'tasbih', 'gratitude', 'prayer', 'zakah', 'charity', 'night', 'humility', 'sacrifice', 'dhikr', 'khushu', 'sincerity']),
  _BroadCategory('provision', 'Provision & Wealth', 'রিযিক ও সম্পদ', ['rizq', 'provision', 'wealth']),
];

_BroadCategory _mapToBroadCategory(String originalCategoryEn) {
  if (originalCategoryEn.isEmpty) {
    return const _BroadCategory('general', 'General Duas', 'সাধারণ দোয়া', []);
  }
  final lower = originalCategoryEn.toLowerCase();
  
  if (lower.contains('quranic duas') || lower.contains('quranic messages')) {
    return const _BroadCategory('general', 'General Duas', 'সাধারণ দোয়া', []);
  }

  for (final broad in _broadCategories) {
    for (final kw in broad.keywords) {
      if (lower.contains(kw)) {
        return broad;
      }
    }
  }
  return const _BroadCategory('general', 'General Duas', 'সাধারণ দোয়া', []);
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

String _fallbackCategoryBn(String categoryId, String categoryName) {
  final key = _slug(categoryId);
  final nameKey = _slug(categoryName);
  final lookupKey = key.isEmpty ? nameKey : key;

  switch (lookupKey) {
    case 'dua_category_quranic':
    case 'quranic_duas':
      return 'কুরআনিক দোয়া';
    case 'dua_category_forgiveness':
    case 'forgiveness':
      return 'ক্ষমা';
    case 'dua_category_knowledge':
    case 'knowledge':
      return 'জ্ঞান';
    case 'dua_category_akhirah':
    case 'akhirah':
      return 'আখিরাত';
    case 'dua_category_morning_evening':
    case 'morning_evening':
      return 'সকাল-সন্ধ্যা';
    default:
      return '';
  }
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
  1: '??-??????', 2: '??-??????', 3: '??? ?????', 4: '??-????', 5: '??-???????', 6: '??-????', 7: '??-????', 8: '??-?????', 9: '??-??????', 10: '?????',
  11: '???', 12: '?????', 13: '??-???', 14: '????????', 15: '??-????', 16: '??-????', 17: '??? ??????', 18: '??-????', 19: '???????', 20: '????????',
  21: '??-???????', 22: '??-?????', 23: '??-???????', 24: '??-???', 25: '??-??????', 26: '??-?????', 27: '??-????', 28: '??-?????', 29: '??-???????', 30: '??-???',
  31: '??????', 32: '??-??????', 33: '??-?????', 34: '????', 35: '?????', 36: '??????', 37: '??-??????', 38: '?????', 39: '??-?????', 40: '?????',
  41: '??-??? ??????', 42: '??-????', 43: '??-??????', 44: '??-?????', 45: '??-???????', 46: '??-?????', 47: '????????', 48: '??-????', 49: '??-???????', 50: '?????',
  51: '??-???????', 52: '??-???', 53: '??-????', 54: '??-?????', 55: '??-?????', 56: '??-??????????', 57: '??-?????', 58: '??-?????????', 59: '??-????', 60: '??-??????????',
  61: '??-??', 62: '??-??????', 63: '??-?????????', 64: '??-???????', 65: '??-???????', 66: '??-??????', 67: '??-????', 68: '??-?????', 69: '??-???????', 70: '??-??????',
  71: '???', 72: '??-???', 73: '??-??????????', 74: '??-??????????', 75: '??-???????', 76: '??-????', 77: '??-????????', 78: '??-????', 79: '??-???????', 80: '?????',
  81: '??-??????', 82: '??-???????', 83: '??-???????????', 84: '??-???????', 85: '??-?????', 86: '??-???????', 87: '??-???', 88: '??-???????', 89: '??-???', 90: '??-?????',
  91: '??-????', 92: '??-????', 93: '??-????', 94: '??-???????', 95: '??-???', 96: '??-????', 97: '??-???', 98: '??-??????????', 99: '??-??????', 100: '??-??????',
  101: '??-??????', 102: '??-???????', 103: '??-???', 104: '??-???????', 105: '??-???', 106: '??????', 107: '??-????', 108: '??-??????', 109: '??-???????', 110: '??-????',
  111: '??-?????', 112: '??-?????', 113: '??-?????', 114: '??-???',
};
