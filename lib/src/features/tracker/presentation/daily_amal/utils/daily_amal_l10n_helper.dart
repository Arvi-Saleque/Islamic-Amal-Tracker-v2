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
      case 'surah mulk':
      case 'সূরা মুলক':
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
      case 'miswak (fajr)':
      case 'মেসওয়াক (ফজর)':
      case 'মিসওয়াক (ফজর)':
        return l10n.presetMiswakFajr;
      case 'miswak (dhuhr)':
      case 'মেসওয়াক (জোহর)':
      case 'মিসওয়াক (জোহর)':
        return l10n.presetMiswakDhuhr;
      case 'miswak (asr)':
      case 'মেসওয়াক (আসর)':
      case 'মিসওয়াক (আসর)':
        return l10n.presetMiswakAsr;
      case 'miswak (maghrib)':
      case 'মেসওয়াক (মাগরিব)':
      case 'মিসওয়াক (মাগরিব)':
        return l10n.presetMiswakMaghrib;
      case 'miswak (isha)':
      case 'মেসওয়াক (এশা)':
      case 'মিসওয়াক (এশা)':
        return l10n.presetMiswakIsha;
      case 'ayatul kursi (fajr)':
      case 'ayatal kursi (fajr)':
      case 'আয়াতুল কুরসি (ফজর)':
      case 'আয়াতুল কুরসি (ফজর)':
        return l10n.presetAyatulKursiFajr;
      case 'ayatul kursi (dhuhr)':
      case 'ayatal kursi (dhuhr)':
      case 'আয়াতুল কুরসি (জোহর)':
      case 'আয়াতুল কুরসি (জোহর)':
        return l10n.presetAyatulKursiDhuhr;
      case 'ayatul kursi (asr)':
      case 'ayatal kursi (asr)':
      case 'আয়াতুল কুরসি (আসর)':
      case 'আয়াতুল কুরসি (আসর)':
        return l10n.presetAyatulKursiAsr;
      case 'ayatul kursi (maghrib)':
      case 'ayatal kursi (maghrib)':
      case 'আয়াতুল কুরসি (মাগরিব)':
      case 'আয়াতুল কুরসি (মাগরিব)':
        return l10n.presetAyatulKursiMaghrib;
      case 'ayatul kursi (isha)':
      case 'ayatal kursi (isha)':
      case 'আয়াতুল কুরসি (এশা)':
      case 'আয়াতুল কুরসি (এশা)':
        return l10n.presetAyatulKursiIsha;
      case 'ayatul kursi':
      case 'আয়াতুল কুরসি':
      case 'আয়াতুল কুরসি':
      case 'আয়াতুল কুরসী':
      case 'আয়াতুল কুরসী':
        return l10n.presetAyatulKursi;
      case 'surah yasin':
      case 'সূরা ইয়াসিন':
      case 'সূরা ইয়াসিন':
      case 'surah yasin reminder':
      case 'সূরা ইয়াসিন রিমাইন্ডার':
        return l10n.presetSurahYasin;
      case 'surah waqiah':
      case 'সূরা ওয়াকিয়াহ':
      case 'সূরা ওয়াকিয়াহ':
      case 'surah waqiah reminder':
      case 'সূরা ওয়াকিয়াহ রিমাইন্ডার':
        return l10n.presetSurahWaqiah;
      case 'give charity':
      case 'দান-সদকা করা':
        return l10n.presetGiveCharity;
      case 'help someone':
      case 'কাউকে সাহায্য করা':
        return l10n.presetHelpSomeone;
      case 'duha prayer':
      case 'দুহার নামাজ':
        return l10n.presetDuhaPrayer;
      case 'last 2 ayat of al-baqarah':
      case 'সূরা বাকারার শেষ ২ আয়াত':
      case 'সূরা বাকারার শেষ ২ আয়াত':
        return l10n.presetBaqarahLastTwo;
      case 'surah as-sajdah':
      case 'সূরা সাজদা':
        return l10n.presetSurahSajdah;
      case 'tahajjud 2 rakah':
      case 'তাহাজ্জুদ ২ রাকাত':
        return l10n.presetTahajjudTwoRakah;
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
      case 'surah mulk':
      case 'সূরা মুলক':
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
      case 'miswak (fajr)':
      case 'মেসওয়াক (ফজর)':
      case 'মিসওয়াক (ফজর)':
        return 'miswak_fajr';
      case 'miswak (dhuhr)':
      case 'মেসওয়াক (জোহর)':
      case 'মিসওয়াক (জোহর)':
        return 'miswak_dhuhr';
      case 'miswak (asr)':
      case 'মেসওয়াক (আসর)':
      case 'মিসওয়াক (আসর)':
        return 'miswak_asr';
      case 'miswak (maghrib)':
      case 'মেসওয়াক (মাগরিব)':
      case 'মিসওয়াক (মাগরিব)':
        return 'miswak_maghrib';
      case 'miswak (isha)':
      case 'মেসওয়াক (এশা)':
      case 'মিসওয়াক (এশা)':
        return 'miswak_isha';
      case 'ayatul kursi (fajr)':
      case 'আয়াতুল কুরসি (ফজর)':
      case 'আয়াতুল কুরসি (ফজর)':
        return 'ayatul_kursi_fajr';
      case 'ayatul kursi (dhuhr)':
      case 'আয়াতুল কুরসি (জোহর)':
      case 'আয়াতুল কুরসি (জোহর)':
        return 'ayatul_kursi_dhuhr';
      case 'ayatul kursi (asr)':
      case 'আয়াতুল কুরসি (আসর)':
      case 'আয়াতুল কুরসি (আসর)':
        return 'ayatul_kursi_asr';
      case 'ayatul kursi (maghrib)':
      case 'আয়াতুল কুরসি (মাগরিব)':
      case 'আয়াতুল কুরসি (মাগরিব)':
        return 'ayatul_kursi_maghrib';
      case 'ayatul kursi (isha)':
      case 'আয়াতুল কুরসি (এশা)':
      case 'আয়াতুল কুরসি (এশা)':
        return 'ayatul_kursi_isha';
      case 'ayatul kursi':
      case 'আয়াতুল কুরসি':
      case 'আয়াতুল কুরসী':
      case 'আয়াতুল কুরসি':
      case 'আয়াতুল কুরসী':
        return 'ayatul_kursi';
      case 'surah yasin':
      case 'সূরা ইয়াসিন':
      case 'সূরা ইয়াসিন':
      case 'surah yasin reminder':
      case 'সূরা ইয়াসিন রিমাইন্ডার':
        return 'surah_yasin_reminder';
      case 'surah waqiah':
      case 'সূরা ওয়াকিয়াহ':
      case 'সূরা ওয়াকিয়াহ':
      case 'surah waqiah reminder':
      case 'সূরা ওয়াকিয়াহ রিমাইন্ডার':
        return 'surah_waqiah_reminder';
      case 'give charity':
      case 'দান-সদকা করা':
        return 'give_charity';
      case 'help someone':
      case 'কাউকে সাহায্য করা':
        return 'help_someone';
      case 'duha prayer':
      case 'দুহার নামাজ':
        return 'duha_prayer';
      case 'last 2 ayat of al-baqarah':
      case 'সূরা বাকারার শেষ ২ আয়াত':
      case 'সূরা বাকারার শেষ ২ আয়াত':
        return 'baqarah_last_two';
      case 'surah as-sajdah':
      case 'সূরা সাজদা':
        return 'surah_sajdah';
      case 'tahajjud 2 rakah':
      case 'তাহাজ্জুদ ২ রাকাত':
        return 'tahajjud_two_rakah';
      default:
        return key;
    }
  }
}
