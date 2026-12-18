import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../quran/domain/surah_names.dart';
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

const _surahNamesEn = surahNamesEn;
const _surahNamesBn = surahNamesBn;
