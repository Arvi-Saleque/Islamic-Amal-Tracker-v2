import 'package:flutter/material.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

class DhikrL10nHelper {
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
      case 'tasbih':
      case 'তাসবীহ':
      case 'তাসবিহ':
        return l10n.dhikrCategoryTasbih;
      case 'istighfar':
      case 'ইস্তিগফার':
      case 'এস্তেগফার':
        return l10n.dhikrCategoryIstighfar;
      case 'durood':
      case 'দরুদ':
      case 'দরূদ':
        return l10n.dhikrCategoryDurood;
      case 'morning dhikr':
      case 'সকালের যিকির':
        return l10n.dhikrCategoryMorning;
      case 'evening dhikr':
      case 'সন্ধ্যার যিকির':
        return l10n.dhikrCategoryEvening;
      case 'praise':
      case 'প্রশংসা':
        return l10n.presetCategoryPraise;
      case 'seeking forgiveness':
      case 'ক্ষমা প্রার্থনা':
        return l10n.presetCategorySeekingForgiveness;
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
      case 'subhanallah':
      case 'সুবহানাল্লাহ':
        return l10n.presetSubhanAllah;
      case 'alhamdulillah':
      case 'আলহামদুলিল্লাহ':
        return l10n.presetAlhamdulillah;
      case 'allahu akbar':
      case 'আল্লাহু আকবার':
        return l10n.presetAllahuAkbar;
      case 'astaghfirullah':
      case 'আস্তাগফিরুল্লাহ':
        return l10n.presetAstaghfirullah;
      case 'durood shareef':
      case 'দরুদ শরীফ':
      case 'দরূদ শরীফ':
        return l10n.presetDuroodShareef;
      default:
        return title;
    }
  }

  /// Returns a stable canonical key for a category name across locales.
  static String canonicalCategoryKey(String name) {
    final key = name.toLowerCase().trim();
    switch (key) {
      case 'tasbih':
      case 'তাসবীহ':
      case 'তাসবিহ':
        return 'tasbih';
      case 'istighfar':
      case 'ইস্তিগফার':
      case 'এস্তেগফার':
        return 'istighfar';
      case 'durood':
      case 'দরুদ':
      case 'দরূদ':
        return 'durood';
      case 'morning dhikr':
      case 'সকালের যিকির':
        return 'morning_dhikr';
      case 'evening dhikr':
      case 'সন্ধ্যার যিকির':
        return 'evening_dhikr';
      case 'praise':
      case 'প্রশংসা':
        return 'praise';
      case 'seeking forgiveness':
      case 'ক্ষমা প্রার্থনা':
        return 'seeking_forgiveness';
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
      case 'subhanallah':
      case 'সুবহানাল্লাহ':
        return 'subhanallah';
      case 'alhamdulillah':
      case 'আলহামদুলিল্লাহ':
        return 'alhamdulillah';
      case 'allahu akbar':
      case 'আল্লাহু আকবার':
        return 'allahu_akbar';
      case 'astaghfirullah':
      case 'আস্তাগফিরুল্লাহ':
        return 'astaghfirullah';
      case 'durood shareef':
      case 'দরুদ শরীফ':
      case 'দরূদ শরীফ':
        return 'durood_shareef';
      default:
        return key;
    }
  }
}
