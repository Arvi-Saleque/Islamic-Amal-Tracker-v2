import 'package:flutter/material.dart';

/// Helper to localize specific strings for the Dua Compass Library
/// without needing to run code generation for every new UI label.
class DuaL10nHelper {
  DuaL10nHelper._();

  static bool _isBn(BuildContext context) {
    try {
      return Localizations.localeOf(context).languageCode == 'bn';
    } catch (_) {
      return false;
    }
  }

  // Common Actions
  static String read(BuildContext context) => _isBn(context) ? 'পড়ুন' : 'Read';
  static String copied(BuildContext context) =>
      _isBn(context) ? 'কপি করা হয়েছে' : 'Copied';
  static String copyArabic(BuildContext context) =>
      _isBn(context) ? 'আরবি কপি করুন' : 'Copy Arabic';

  // Collections Section
  static String collections(BuildContext context) =>
      _isBn(context) ? 'সংগ্রহ' : 'Collections';

  static String collectionMorningEvening(BuildContext context) =>
      _isBn(context) ? 'সকাল ও সন্ধ্যার দোয়া' : 'Morning & Evening Duas';
  static String collectionMorningEveningDesc(BuildContext context) =>
      _isBn(context)
      ? 'দৈনন্দিন নিরাপত্তা এবং জিকির'
      : 'Daily protection and remembrance';

  static String collectionQuranic(BuildContext context) =>
      _isBn(context) ? 'কুরআনিক দোয়া' : 'Quranic Duas';
  static String collectionQuranicDesc(BuildContext context) =>
      _isBn(context) ? 'কুরআন থেকে সরাসরি দোয়া' : 'Duas from the Quran';

  static String collectionProphetic(BuildContext context) =>
      _isBn(context) ? 'নবীজির দোয়া' : 'Prophetic Duas';
  static String collectionPropheticDesc(BuildContext context) => _isBn(context)
      ? 'সুন্নাহ থেকে প্রমাণিত দোয়া'
      : 'Authentic duas from Sunnah';

  static String collectionHardTimes(BuildContext context) =>
      _isBn(context) ? 'কঠিন সময়ের জন্য' : 'For Hard Times';
  static String collectionHardTimesDesc(BuildContext context) =>
      _isBn(context) ? 'দুঃখ, ভয়, বিপদ এবং ঋণ' : 'Sadness, fear, danger, debt';

  static String collectionLifeMoments(BuildContext context) =>
      _isBn(context) ? 'জীবনের বিভিন্ন মুহূর্ত' : 'Life Moments';
  static String collectionLifeMomentsDesc(BuildContext context) =>
      _isBn(context)
      ? 'ঘুম, ভ্রমণ, পড়ালেখা, পরিবার'
      : 'Sleep, travel, study, family';

  static String collectionSaved(BuildContext context) =>
      _isBn(context) ? 'আমার সংরক্ষিত দোয়া' : 'My Saved Duas';
  static String collectionSavedDesc(BuildContext context) =>
      _isBn(context) ? 'আপনার প্রিয় দোয়াগুলো' : 'Your favorite duas';

  static String collectionReminders(BuildContext context) =>
      _isBn(context) ? 'রিমাইন্ডার দেওয়া দোয়া' : 'Duas With Reminders';
  static String collectionRemindersDesc(BuildContext context) =>
      _isBn(context) ? 'নির্ধারিত সময়ের দোয়া' : 'Scheduled duas';

  // Quick Needs
  static String needProtection(BuildContext context) =>
      _isBn(context) ? 'নিরাপত্তা' : 'Protection';
  static String needForgiveness(BuildContext context) =>
      _isBn(context) ? 'ক্ষমা' : 'Forgiveness';
  static String needSadness(BuildContext context) =>
      _isBn(context) ? 'দুঃখ' : 'Sadness';
  static String needRizq(BuildContext context) =>
      _isBn(context) ? 'রিজিক' : 'Rizq';
  static String needDebt(BuildContext context) =>
      _isBn(context) ? 'ঋণ' : 'Debt';
  static String needParents(BuildContext context) =>
      _isBn(context) ? 'পিতা-মাতা' : 'Parents';
  static String needStudy(BuildContext context) =>
      _isBn(context) ? 'পড়ালেখা' : 'Study';
  static String needSleep(BuildContext context) =>
      _isBn(context) ? 'ঘুম' : 'Sleep';
  static String needTravel(BuildContext context) =>
      _isBn(context) ? 'ভ্রমণ' : 'Travel';
  static String needMorning(BuildContext context) =>
      _isBn(context) ? 'সকাল' : 'Morning';
  static String needEvening(BuildContext context) =>
      _isBn(context) ? 'সন্ধ্যা' : 'Evening';

  // Empty State
  static String emptyStateBody(BuildContext context) => _isBn(context)
      ? 'অন্য কোনো শব্দ দিয়ে চেষ্টা করুন (যেমন: সকাল, সন্ধ্যা, বিপদ, ক্ষমা, রিজিক)'
      : 'Try another word like morning, protection, forgiveness, rizq';

  // Emotional Rescue Chips for main search bar
  static List<(String, String, IconData)> emotionalChips(BuildContext context) {
    final isBn = _isBn(context);
    return [
      (
        isBn ? 'দুঃখ' : 'Sadness',
        isBn ? 'dukkho' : 'sadness',
        Icons.cloud_outlined,
      ),
      (
        isBn ? 'বিপদ' : 'Danger',
        isBn ? 'bipod' : 'danger',
        Icons.offline_bolt_rounded,
      ),
      (
        isBn ? 'ঋণ' : 'Debt',
        isBn ? 'reen' : 'debt',
        Icons.account_balance_wallet_outlined,
      ),
      (
        isBn ? 'সকাল' : 'Morning',
        isBn ? 'sokal' : 'morning',
        Icons.wb_sunny_outlined,
      ),
    ];
  }

  // Fading search placeholder carousel suggestions
  static List<String> searchHints(BuildContext context) {
    final isBn = _isBn(context);
    return isBn
        ? [
            'সকাল ও সন্ধ্যার দোয়া খুঁজুন...',
            'বিপদ লিখে সুরক্ষার দোয়া খুঁজুন...',
            'ঋণ লিখে মুক্তির দোয়া খুঁজুন...',
            'ক্ষমা লিখে তওবার দোয়া খুঁজুন...',
            'রিজিক ও জীবিকার দোয়া খুঁজুন...',
          ]
        : [
            'Search morning & evening duas...',
            'Search "bipod" for safety duas...',
            'Search "reen" for debt relief...',
            'Search "khoma" for forgiveness...',
            'Search "rizq" for provision...',
          ];
  }

  // Sanitized UI Strings
  static String decreaseFontSize(BuildContext context) =>
      _isBn(context) ? 'ফন্টের আকার কমান' : 'Decrease font size';

  static String increaseFontSize(BuildContext context) =>
      _isBn(context) ? 'ফন্টের আকার বাড়ান' : 'Increase font size';

  static String complete(BuildContext context) =>
      _isBn(context) ? 'সম্পন্ন!' : 'Complete!';

  static String indoPak(BuildContext context) =>
      _isBn(context) ? 'ইন্দোপাক' : 'IndoPak';

  static String uthmani(BuildContext context) =>
      _isBn(context) ? 'উসমানী' : 'Uthmani';

  static String libraryTitle(BuildContext context) => _isBn(context)
      ? 'ইসলামিক দুআ লাইব্রেরি'
      : 'Islamic Supplications Library';

  static String librarySubtitle(BuildContext context) => _isBn(context)
      ? 'পড়তে ও আমল করতে নিচের যেকোনো একটি বিষয় বেছে নিন:'
      : 'Select a collection below to start reading and acting:';

  static String categoryNameById(
    BuildContext context,
    String categoryId,
    String fallbackName,
  ) {
    final isBn = _isBn(context);
    switch (categoryId) {
      case 'dua_category_quranic':
        return isBn ? 'কুরআনিক দুআ' : 'Quranic Duas';
      case 'dua_category_forgiveness':
        return isBn ? 'ক্ষমা' : 'Forgiveness';
      case 'dua_category_knowledge':
        return isBn ? 'জ্ঞান' : 'Knowledge';
      case 'dua_category_akhirah':
        return isBn ? 'আখিরাত' : 'Akhirah';
      case 'dua_category_morning_evening':
        return isBn ? 'সকাল-সন্ধ্যা' : 'Morning & Evening';
      default:
        return fallbackName;
    }
  }
}
