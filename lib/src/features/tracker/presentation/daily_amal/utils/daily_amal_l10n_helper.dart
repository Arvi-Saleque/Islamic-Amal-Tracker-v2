import 'package:flutter/material.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

class DailyAmalL10nHelper {
  /// Localizes a category name if it is a built-in category.
  static String localizeCategoryName(BuildContext context, String name) {
    return localizeCategoryNameWithL10n(AppLocalizations.of(context), name);
  }

  static String localizeCategoryNameWithL10n(
    AppLocalizations l10n,
    String name,
  ) {
    final key = name.toLowerCase().trim();
    switch (key) {
      case 'miswak':
      case 'মিসওয়াক':
      case 'মিসওয়াক':
        return l10n.categoryMiswak;
      case 'nafl prayer':
      case 'নফল নামাজ':
      case 'নফল সালাত':
        return l10n.categoryNaflPrayer;
      case 'quran':
      case 'কুরআন':
        return l10n.categoryQuran;
      case 'dua':
      case 'দোয়া':
      case 'দোয়া ও যিকির':
      case 'দুআ':
        return l10n.categoryDua;
      case 'masnun amal':
      case 'মাসনুন আমল':
        return l10n.categoryMasnunAmal;
      case 'charity':
      case 'দান':
      case 'সাদাকাহ':
      case 'সাদাকাহ / দান':
        return l10n.categoryCharity;
      case 'parents':
      case 'মা-বাবা':
      case 'পিতা-মাতা':
      case 'পিতামাতা':
        return l10n.categoryParents;
      case 'good character':
      case 'উত্তম চরিত্র':
      case 'চরিত্র':
        return l10n.categoryGoodCharacter;
      case 'custom':
      case 'কাস্টম':
        return l10n.categoryCustom;
      default:
        return name;
    }
  }

  /// Localizes a preset item title if it is a built-in preset item.
  static String localizeItemTitle(BuildContext context, String title) {
    return localizeItemTitleWithL10n(AppLocalizations.of(context), title);
  }

  static String localizeItemTitleWithL10n(AppLocalizations l10n, String title) {
    final key = title.toLowerCase().trim();
    switch (key) {
      case 'use miswak':
      case 'মিসওয়াক ব্যবহার':
      case 'মিসওয়াক ব্যবহার':
        return l10n.presetUseMiswak;
      case 'read surah mulk':
      case 'সূরা মুলক পড়া':
      case 'সূরা মুলক পাঠ':
        return l10n.presetReadSurahMulk;
      case 'make dua for parents':
      case 'মা-বাবার জন্য দোয়া':
      case 'মা-বাবার জন্য দুআ':
        return l10n.presetMakeDuaForParents;
      case 'morning azkar':
      case 'সকালের আজকার':
        return l10n.presetMorningAzkar;
      case 'evening azkar':
      case 'সন্ধ্যার আজকার':
        return l10n.presetEveningAzkar;
      case 'two rakah nafl':
      case 'দুই রাকাত নফল':
      case '২ রাকাত নফল':
        return l10n.presetTwoRakahNafl;
      case 'read one page quran':
      case 'কুরআনের এক পৃষ্ঠা পড়া':
      case 'কুরআনের এক পৃষ্ঠা পাঠ':
        return l10n.presetReadOnePageQuran;
      case 'review a short surah':
      case 'ছোট সূরা রিভিউ':
      case 'ছোট সূরা রিভিশন':
        return l10n.presetReviewShortSurah;
      case 'listen to quran recitation':
      case 'কুরআন তিলাওয়াত শোনা':
      case 'কুরআন তিলাওয়াত শ্রবণ':
        return l10n.presetListenQuranRecitation;
      default:
        return title;
    }
  }

  /// Returns a stable canonical key for a category name across locales.
  static String canonicalCategoryKey(String name) {
    final key = name.toLowerCase().trim();
    switch (key) {
      case 'miswak':
      case 'মিসওয়াক':
      case 'মিসওয়াক':
        return 'miswak';
      case 'nafl prayer':
      case 'নফল নামাজ':
      case 'নফল সালাত':
        return 'nafl_prayer';
      case 'quran':
      case 'কুরআন':
        return 'quran';
      case 'dua':
      case 'দোয়া':
      case 'দোয়া ও যিকির':
      case 'দুআ':
        return 'dua';
      case 'masnun amal':
      case 'মাসনুন আমল':
        return 'masnun_amal';
      case 'charity':
      case 'দান':
      case 'সাদাকাহ':
      case 'সাদাকাহ / দান':
        return 'charity';
      case 'parents':
      case 'মা-বাবা':
      case 'পিতা-মাতা':
      case 'পিতামাতা':
        return 'parents';
      case 'good character':
      case 'উত্তম চরিত্র':
      case 'চরিত্র':
        return 'good_character';
      case 'custom':
      case 'কাস্টম':
        return 'custom';
      default:
        return key;
    }
  }

  /// Returns a stable canonical key for a preset/item title across locales.
  static String canonicalItemTitleKey(String title) {
    final key = title.toLowerCase().trim();
    switch (key) {
      case 'use miswak':
      case 'মিসওয়াক ব্যবহার':
      case 'মিসওয়াক ব্যবহার':
        return 'use_miswak';
      case 'read surah mulk':
      case 'সূরা মুলক পড়া':
      case 'সূরা মুলক পাঠ':
        return 'read_surah_mulk';
      case 'make dua for parents':
      case 'মা-বাবার জন্য দোয়া':
      case 'মা-বাবার জন্য দুআ':
        return 'make_dua_for_parents';
      case 'morning azkar':
      case 'সকালের আজকার':
        return 'morning_azkar';
      case 'evening azkar':
      case 'সন্ধ্যার আজকার':
        return 'evening_azkar';
      case 'two rakah nafl':
      case 'দুই রাকাত নফল':
      case '২ রাকাত নফল':
        return 'two_rakah_nafl';
      case 'read one page quran':
      case 'কুরআনের এক পৃষ্ঠা পড়া':
      case 'কুরআনের এক পৃষ্ঠা পাঠ':
        return 'read_one_page_quran';
      case 'review a short surah':
      case 'ছোট সূরা রিভিউ':
      case 'ছোট সূরা রিভিশন':
        return 'review_short_surah';
      case 'listen to quran recitation':
      case 'কুরআন তিলাওয়াত শোনা':
      case 'কুরআন তিলাওয়াত শ্রবণ':
        return 'listen_quran_recitation';
      default:
        return key;
    }
  }
}
