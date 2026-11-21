import 'package:flutter/material.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

class ReadingL10nHelper {
  /// Localizes a category name if it is a built-in category.
  static String localizeCategoryName(BuildContext context, String name) {
    final l10n = AppLocalizations.of(context);
    final key = name.toLowerCase().trim();
    switch (key) {
      case 'quran':
      case 'কুরআন':
        return l10n.quran;
      case 'hadith':
      case 'হাদিস':
        return l10n.hadith;
      case 'tafsir':
      case 'তাফসির':
      case 'তাফসীর':
        return l10n.tafsir;
      case 'seerah':
      case 'সিরাহ':
        return l10n.seerah;
      case 'islamic book':
      case 'ইসলামিক বই':
        return l10n.islamicBook;
      case 'custom':
      case 'কাস্টম':
        return l10n.custom;
      default:
        return name;
    }
  }

  /// Localizes a preset item title if it is a built-in preset item.
  static String localizeItemTitle(BuildContext context, String title) =>
      localizeItemTitleWithL10n(AppLocalizations.of(context), title);

  /// [localizeItemTitle] without a context (widgets, notifications).
  static String localizeItemTitleWithL10n(AppLocalizations l10n, String title) {
    final key = title.toLowerCase().trim();
    switch (key) {
      case 'quran 10 minutes':
      case '১০ মিনিট কুরআন':
        return l10n.presetDailyQuran10Min;
      case 'hadith 1-2':
      case '১-২টি হাদিস':
        return l10n.presetHadith1_2;
      case 'tafsir 10 minutes':
      case '১০ মিনিট তাফসির':
      // The onboarding item's Bangla name, old and new spelling.
      case 'তাফসীর ১০ মিনিট':
      case 'তাফসির ১০ মিনিট':
        return l10n.presetTafsir10Min;
      default:
        return title;
    }
  }

  /// Returns a stable canonical key for a category name across locales.
  static String canonicalCategoryKey(String name) {
    final key = name.toLowerCase().trim();
    switch (key) {
      case 'quran':
      case 'কুরআন':
        return 'quran';
      case 'hadith':
      case 'হাদিস':
        return 'hadith';
      case 'tafsir':
      case 'তাফসির':
      case 'তাফসীর':
        return 'tafsir';
      case 'seerah':
      case 'সিরাহ':
        return 'seerah';
      case 'islamic book':
      case 'ইসলামিক বই':
        return 'islamic_book';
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
      case 'quran 10 minutes':
      case '১০ মিনিট কুরআন':
      // The onboarding item's Bangla name.
      case 'কুরআন ১০ মিনিট':
        return 'quran_10_minutes';
      case 'hadith 1-2':
      case '১-২টি হাদিস':
        return 'hadith_1_2';
      case 'tafsir 10 minutes':
      case '১০ মিনিট তাফসির':
      // The onboarding item's Bangla name, old and new spelling.
      case 'তাফসীর ১০ মিনিট':
      case 'তাফসির ১০ মিনিট':
        return 'tafsir_10_minutes';
      default:
        return key;
    }
  }
}
