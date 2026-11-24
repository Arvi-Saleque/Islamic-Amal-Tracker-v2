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
      case 'দরুদ শরিফ':
        return l10n.presetDuroodShareef;
      // The item Durood reminders make (onboardingItemDurood).
      case 'durood':
      case 'দরুদ':
        return l10n.onboardingItemDurood;
      case 'allahumma ajirni minan-nar · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ':
      case 'আল্লাহুম্মা আজিরনি মিনান নার · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ':
      case 'allahumma ajirni minan-nar':
      case 'আল্লাহুম্মা আজিরনি মিনান নার':
        return l10n.presetAllahummaAjirni;
      case 'sayyidul istighfar · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'sayyidul istighfar':
      case 'সাইয়্যেদুল ইস্তিগফার':
      case 'সাইয়্যেদুল ইস্তিগফার':
        return l10n.presetSayyidulIstighfar;
      case 'la ilaha illallahu wahdahu · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'la ilaha illallahu wahdahu':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু':
        return l10n.presetLaIlahaIllallahWahdahu;
      case 'subhanallahi wa bihamdihi · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'subhanallahi wa bihamdihi':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি':
        return l10n.presetSubhanAllahiWaBihamdihi;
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
      case 'দরুদ শরিফ':
        return 'durood_shareef';
      case 'allahumma ajirni minan-nar · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ':
      case 'আল্লাহুম্মা আজিরনি মিনান নার · اللَّهُمَّ أَجِرْنِي مِنَ النَّارِ':
      case 'allahumma ajirni minan-nar':
      case 'আল্লাহুম্মা আজিরনি মিনান নার':
        return 'allahumma_ajirni';
      case 'sayyidul istighfar · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'সাইয়্যেদুল ইস্তিগফার · اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ':
      case 'sayyidul istighfar':
      case 'সাইয়্যেদুল ইস্তিগফার':
      case 'সাইয়্যেদুল ইস্তিগফার':
        return 'sayyidul_istighfar';
      case 'la ilaha illallahu wahdahu · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু · لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ':
      case 'la ilaha illallahu wahdahu':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু':
      case 'লা ইলাহা ইল্লাল্লাহু ওয়াহদাহু':
        return 'la_ilaha_wahdahu';
      case 'subhanallahi wa bihamdihi · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি · سُبْحَانَ اللَّهِ وَبِحَمْدِهِ':
      case 'subhanallahi wa bihamdihi':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি':
      case 'সুবহানাল্লাহি ওয়া বিহামদিহি':
        return 'subhanallahi_wa_bihamdihi';
      default:
        return key;
    }
  }
}
