import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import 'quranic_dua_filter_helper.dart';

/// Localized strings and metadata-backed text selection for the Dua feature.
class DuaL10nHelper {
  DuaL10nHelper._();

  static bool isBangla(BuildContext context) {
    try {
      return Localizations.localeOf(context).languageCode == 'bn';
    } catch (_) {
      return false;
    }
  }

  static Map<String, dynamic> metadataOf(DuaEntry entry) {
    final raw = entry.metadataJson;
    if (raw == null || raw.trim().isEmpty) return const {};

    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  static int? parseMetadataInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String entryTitle(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    final text = isBangla(context)
        ? _firstText(metadata['heading_bn'], entry.title)
        : _firstText(metadata['heading_en'], entry.title);

    return isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;
  }

  static String entryMeaning(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    final text = isBangla(context)
        ? _firstText(metadata['meaning_bn'], entry.banglaMeaning)
        : _firstText(metadata['meaning_en'], entry.englishMeaning);

    return isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;
  }

  static String entryShortMeaning(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    final text = isBangla(context)
        ? _firstText(
            metadata['short_meaning_bn'],
            metadata['meaning_bn'],
            entry.banglaMeaning,
          )
        : _firstText(
            metadata['short_meaning_en'],
            metadata['meaning_en'],
            entry.englishMeaning,
          );

    return isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;
  }

  static String entryTransliteration(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    final bookId = metadata['book_id'] as String?;
    if (bookId == 'quranic_dua' || bookId == 'quranic_msg') {
      return '';
    }
    return isBangla(context)
        ? _firstText(metadata['transliteration_bn'], entry.transliteration)
        : _firstText(metadata['transliteration_en'], entry.transliteration);
  }

  static bool hasIndoPakText(DuaEntry entry) {
    final metadata = metadataOf(entry);
    final indopak = metadata['arabic_indopak'];
    return indopak is String && indopak.trim().isNotEmpty;
  }

  static String entryArabicText(
    DuaEntry entry, {
    required ArabicScriptMode scriptMode,
  }) {
    final metadata = metadataOf(entry);

    if (scriptMode == ArabicScriptMode.indopak) {
      final indopak = metadata['arabic_indopak'];
      if (indopak is String && indopak.trim().isNotEmpty) {
        return indopak.trim();
      }
      // Fallback to Uthmani if IndoPak text is missing
    }

    final uthmani = metadata['arabic_uthmani'];
    if (uthmani is String && uthmani.trim().isNotEmpty) {
      return uthmani.trim();
    }

    return entry.arabicText; // Fallback to current default (assumed Uthmani)
  }

  static String entrySourceReference(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    String text = isBangla(context)
        ? _firstText(metadata['reference_text'], entry.sourceReference)
        : _firstText(metadata['reference_text_en'], entry.sourceReference);

    if (isBangla(context) && text.startsWith('Surah ')) {
      final surahNo = parseMetadataInt(metadata['surah_no']);
      if (surahNo != null) {
        final surahNameBn = QuranicDuaFilterHelper.getSurahNameBn(surahNo);
        text = text.replaceFirst(
          RegExp(r'^Surah .*?(?=\s*\d|$)'),
          'সূরা $surahNameBn',
        );
      } else {
        // Fallback to regex extraction if surah_no is missing
        final match = RegExp(r'^Surah .*? (\d+)').firstMatch(text);
        if (match != null) {
          final parsedNo = int.tryParse(match.group(1)!);
          if (parsedNo != null) {
            final surahNameBn = QuranicDuaFilterHelper.getSurahNameBn(parsedNo);
            text = text.replaceFirst(
              RegExp(r'^Surah .*?(?=\s*\d|$)'),
              'সূরা $surahNameBn',
            );
          }
        }
      }
    }

    return isBangla(context)
        ? AppTimeFormatter.localizeDigits(text, 'bn')
        : text;
  }

  static String entryNote(BuildContext context, DuaEntry entry) {
    final metadata = metadataOf(entry);
    if (!isBangla(context)) {
      return _joinNonEmpty([
        metadata['note_en'],
        metadata['when_to_read_en'],
        metadata['benefit_summary_en'],
        entry.benefitNote,
      ]);
    }

    final text = _joinNonEmpty([
      metadata['note_bn'],
      metadata['when_to_read_bn'],
      metadata['benefit_summary_bn'],
      entry.benefitNote,
    ]);

    return AppTimeFormatter.localizeDigits(text, 'bn');
  }

  static String read(BuildContext context) =>
      isBangla(context) ? 'পড়ুন' : 'Read';
  static String copied(BuildContext context) =>
      isBangla(context) ? 'কপি করা হয়েছে' : 'Copied';
  static String copyArabic(BuildContext context) =>
      isBangla(context) ? 'আরবি কপি করুন' : 'Copy Arabic';
  static String all(BuildContext context) => isBangla(context) ? 'সব' : 'All';
  static String searchWithinBook(BuildContext context) => isBangla(context)
      ? 'এই বইয়ের মধ্যে খুঁজুন...'
      : 'Search within this book...';
  static String contents(BuildContext context) =>
      isBangla(context) ? 'সূচিপত্র' : 'Contents';
  static String noDuasMatchingSearch(BuildContext context) => isBangla(context)
      ? 'সার্চের সাথে মিলে এমন কোনো দোয়া পাওয়া যায়নি'
      : 'No duas found matching search';

  // Search Scope localized labels
  static String searchScopeSmart(BuildContext context) =>
      isBangla(context) ? 'স্মার্ট' : 'Smart';
  static String searchScopeMeaning(BuildContext context) =>
      isBangla(context) ? 'বিষয় ও অর্থ' : 'Subject & Meaning';
  static String searchScopeArabic(BuildContext context) =>
      isBangla(context) ? 'আরবি' : 'Arabic';
  static String searchScopeTransliteration(BuildContext context) =>
      isBangla(context) ? 'উচ্চারণ' : 'Pronunciation';
  static String searchScopeReference(BuildContext context) =>
      isBangla(context) ? 'রেফারেন্স' : 'Reference';

  static String duaCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount টি দোয়া' : '$count Duas';
  }

  static String totalDuaCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? 'মোট $bnCount টি দোয়া' : '$count Duas Total';
  }

  static String savedCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount টি সেভ করা' : '$count Saved';
  }

  static String repeatCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context) ? '$bnCount বার' : '${count}x';
  }

  static String compiledCount(BuildContext context, int count) {
    final bnCount = AppTimeFormatter.localizeDigits(count.toString(), 'bn');
    return isBangla(context)
        ? '$bnCount টি দোয়া সংকলিত'
        : '$count Duas compiled';
  }

  static String collections(BuildContext context) =>
      isBangla(context) ? 'সংগ্রহ' : 'Collections';

  static String collectionMorningEvening(BuildContext context) =>
      isBangla(context) ? 'সকাল ও সন্ধ্যার দোয়া' : 'Morning & Evening Duas';
  static String collectionMorningEveningDesc(BuildContext context) =>
      isBangla(context)
      ? 'দৈনন্দিন নিরাপত্তা ও জিকির'
      : 'Daily protection and remembrance';

  static String collectionQuranic(BuildContext context) =>
      isBangla(context) ? 'কুরআনিক দোয়া' : 'Quranic Duas';
  static String collectionQuranicDesc(BuildContext context) =>
      isBangla(context) ? 'কুরআন থেকে সরাসরি দোয়া' : 'Duas from the Quran';

  static String collectionProphetic(BuildContext context) =>
      isBangla(context) ? 'নবীজির দোয়া' : 'Prophetic Duas';
  static String collectionPropheticDesc(BuildContext context) =>
      isBangla(context)
      ? 'সুন্নাহ থেকে প্রমাণিত দোয়া'
      : 'Authentic duas from Sunnah';

  static String collectionHardTimes(BuildContext context) =>
      isBangla(context) ? 'কঠিন সময়ের জন্য' : 'For Hard Times';
  static String collectionHardTimesDesc(BuildContext context) =>
      isBangla(context) ? 'দুঃখ, ভয়, বিপদ ও ঋণ' : 'Sadness, fear, danger, debt';

  static String collectionLifeMoments(BuildContext context) =>
      isBangla(context) ? 'দৈনন্দিন কাজের দোয়া' : 'Duas for Daily Actions';
  static String collectionLifeMomentsDesc(BuildContext context) =>
      isBangla(context)
      ? 'ঘুম, সফর, পরিবার ও গুরুত্বপূর্ণ কাজের দোয়া'
      : 'Supplications for daily actions, travel, and knowledge';

  static String collectionSaved(BuildContext context) =>
      isBangla(context) ? 'আমার সেভ করা দোয়া' : 'My Saved Duas';
  static String collectionSavedDesc(BuildContext context) =>
      isBangla(context) ? 'আপনার প্রিয় দোয়াগুলো' : 'Your favorite duas';

  static String collectionReminders(BuildContext context) =>
      isBangla(context) ? 'রিমাইন্ডার দেওয়া দোয়া' : 'Duas With Reminders';
  static String collectionRemindersDesc(BuildContext context) =>
      isBangla(context) ? 'নির্ধারিত সময়ের দোয়া' : 'Scheduled duas';

  static String collectionAhmadullah(BuildContext context) =>
      isBangla(context) ? 'শায়খ আহমাদুল্লাহর দোয়া' : "Shaykh Ahmadullah's Duas";
  static String collectionAhmadullahDesc(BuildContext context) =>
      isBangla(context)
      ? 'শায়খ আহমাদুল্লাহর বই ও লেকচার থেকে সংকলিত দোয়া'
      : 'Duas recommended by Shaykh Ahmadullah';

  static String collectionOtherAuthors(BuildContext context) =>
      isBangla(context) ? 'প্রখ্যাত লেখকদের দোয়া' : 'Duas by Renowned Authors';
  static String collectionOtherAuthorsDesc(BuildContext context) =>
      isBangla(context)
      ? 'হিসনুল মুসলিম, ইমাম নববী ও অন্যান্য সংকলন থেকে'
      : 'Duas compiled by Hisnul Muslim, Imam Nawawi & others';

  static String collectionQuranicNew(BuildContext context) =>
      isBangla(context) ? 'কুরআনিক দোয়া' : 'Quranic Duas';
  static String collectionQuranicNewDesc(BuildContext context) =>
      isBangla(context)
      ? 'পবিত্র কুরআন থেকে সরাসরি সংকলিত দোয়া'
      : 'Direct supplications from the Holy Quran';

  static String collectionQuranicMessage(BuildContext context) =>
      isBangla(context) ? 'কুরআনে বর্ণিত মেসেজ' : 'Quranic Messages';
  static String collectionQuranicMessageDesc(BuildContext context) =>
      isBangla(context)
      ? 'পবিত্র কুরআন থেকে বর্ণিত বিভিন্ন মেসেজ'
      : 'Messages and guidance from the Holy Quran';

  static String collectionMasnunDua(BuildContext context) =>
      isBangla(context) ? 'রেগুলার মাসনূন দু‘আ' : 'Regular Masnun Dua';
  static String collectionMasnunDuaDesc(BuildContext context) =>
      isBangla(context)
      ? 'নূরানী পদ্ধতির দৈনন্দিন মাসনূন দু‘আসমূহ'
      : 'Daily essential duas from authentic sources';

  static String collectionHisnulMuslim(BuildContext context) =>
      isBangla(context) ? 'হিসনুল মুসলিম' : 'Hisnul Muslim';
  static String collectionHisnulMuslimDesc(BuildContext context) =>
      isBangla(context)
      ? 'হিসনুল মুসলিম থেকে সংকলিত দোয়া'
      : 'Supplications from the fortress of the Muslim';

  static String collectionProtection(BuildContext context) =>
      isBangla(context) ? 'সুরক্ষার দোয়া' : 'Protection Duas';
  static String collectionProtectionDesc(BuildContext context) =>
      isBangla(context)
      ? 'বিপদ, অনিষ্ট ও ক্ষতি থেকে বাঁচার দোয়া'
      : 'Duas for protection from harm, evil, and danger';

  static String collectionForgiveness(BuildContext context) =>
      isBangla(context) ? 'ক্ষমা ও তওবার দোয়া' : 'Forgiveness Duas';
  static String collectionForgivenessDesc(BuildContext context) =>
      isBangla(context)
      ? 'আল্লাহর কাছে তওবা ও ক্ষমা প্রার্থনার দোয়া'
      : 'Supplications for repentance, mercy, and forgiveness';

  static String needProtection(BuildContext context) =>
      isBangla(context) ? 'নিরাপত্তা' : 'Protection';
  static String needForgiveness(BuildContext context) =>
      isBangla(context) ? 'ক্ষমা' : 'Forgiveness';
  static String needSadness(BuildContext context) =>
      isBangla(context) ? 'দুঃখ' : 'Sadness';
  static String needRizq(BuildContext context) =>
      isBangla(context) ? 'রিজিক' : 'Rizq';
  static String needDebt(BuildContext context) =>
      isBangla(context) ? 'ঋণ' : 'Debt';
  static String needParents(BuildContext context) =>
      isBangla(context) ? 'পিতা-মাতা' : 'Parents';
  static String needStudy(BuildContext context) =>
      isBangla(context) ? 'পড়ালেখা' : 'Study';
  static String needSleep(BuildContext context) =>
      isBangla(context) ? 'ঘুম' : 'Sleep';
  static String needTravel(BuildContext context) =>
      isBangla(context) ? 'ভ্রমণ' : 'Travel';
  static String needMorning(BuildContext context) =>
      isBangla(context) ? 'সকাল' : 'Morning';
  static String needEvening(BuildContext context) =>
      isBangla(context) ? 'সন্ধ্যা' : 'Evening';

  static String emptyStateBody(BuildContext context) => isBangla(context)
      ? 'অন্য শব্দ দিয়ে চেষ্টা করুন, যেমন সকাল, বিপদ, ক্ষমা বা রিজিক।'
      : 'Try another word like morning, protection, forgiveness, rizq.';

  static List<(String, String, IconData)> emotionalChips(BuildContext context) {
    final isBn = isBangla(context);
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

  static List<String> searchHints(BuildContext context) {
    return isBangla(context)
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

  static String decreaseFontSize(BuildContext context) =>
      isBangla(context) ? 'ফন্টের আকার কমান' : 'Decrease font size';
  static String increaseFontSize(BuildContext context) =>
      isBangla(context) ? 'ফন্টের আকার বাড়ান' : 'Increase font size';
  static String complete(BuildContext context) =>
      isBangla(context) ? 'সম্পন্ন!' : 'Complete!';
  static String indoPak(BuildContext context) =>
      isBangla(context) ? 'ইন্দোপাক' : 'IndoPak';
  static String uthmani(BuildContext context) =>
      isBangla(context) ? 'উসমানী' : 'Uthmani';

  static String libraryTitle(BuildContext context) => isBangla(context)
      ? 'ইসলামিক দোয়া লাইব্রেরি'
      : 'Islamic Supplications Library';
  static String librarySubtitle(BuildContext context) => isBangla(context)
      ? 'পড়তে ও আমল করতে নিচের যেকোনো একটি বই বেছে নিন:'
      : 'Select a collection below to start reading and acting:';
  static String headerTitle(BuildContext context) =>
      isBangla(context) ? 'দোয়া লাইব্রেরি' : 'Dua Library';
  static String headerSubtitle(BuildContext context) => isBangla(context)
      ? 'ইসলামিক দোয়ার বই ও অধ্যায়সমূহ ব্রাউজ করুন।'
      : 'Browse Islamic supplication books and chapters.';

  static String localizeCategoryName(
    BuildContext context,
    DuaCategory? category, {
    String fallback = '',
  }) {
    if (category == null) return fallback;
    final isBn = isBangla(context);
    final bnName = category.nameBn?.trim();
    final enName = category.nameEn.trim();

    if (isBn) {
      if (bnName != null && bnName.isNotEmpty) return bnName;
      if (enName.isNotEmpty) return enName;
      return fallback;
    } else {
      if (enName.isNotEmpty) return enName;
      if (bnName != null && bnName.isNotEmpty) return bnName;
      return fallback;
    }
  }

  static String localizeCategoryDescription(
    BuildContext context,
    DuaCategory? category, {
    String fallback = '',
  }) {
    if (category == null) return fallback;
    final isBn = isBangla(context);
    final bnDesc = category.descriptionBn?.trim();
    final enDesc = category.descriptionEn?.trim();

    if (isBn) {
      if (bnDesc != null && bnDesc.isNotEmpty) return bnDesc;
      if (enDesc != null && enDesc.isNotEmpty) return enDesc;
      return fallback;
    } else {
      if (enDesc != null && enDesc.isNotEmpty) return enDesc;
      if (bnDesc != null && bnDesc.isNotEmpty) return bnDesc;
      return fallback;
    }
  }

  static String _firstText(
    Object? first, [
    Object? second,
    Object? third,
    Object? fourth,
  ]) {
    for (final value in [first, second, third, fourth]) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return '';
  }

  static String _joinNonEmpty(List<Object?> values) {
    return values
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join('\n\n');
  }
}
