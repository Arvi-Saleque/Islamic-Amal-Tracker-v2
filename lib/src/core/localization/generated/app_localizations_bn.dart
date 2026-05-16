// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'আমল ট্র্যাকার';

  @override
  String get today => 'আজ';

  @override
  String get prayer => 'নামাজ';

  @override
  String get amal => 'আমল';

  @override
  String get dhikr => 'যিকির';

  @override
  String get dua => 'দোয়া';

  @override
  String get settings => 'সেটিংস';

  @override
  String get todaySubtitle => 'আজকের নামাজ, রুটিন এবং অগ্রগতি ট্র্যাক করুন।';

  @override
  String get prayerSubtitle =>
      'ফরজ, সুন্নাহ, জামাত, দেরি, মিসড এবং কাযা অবস্থা সংরক্ষণ করুন।';

  @override
  String get amalSubtitle => 'নিজের মতো করে দৈনিক আমল এবং রুটিন তৈরি করুন।';

  @override
  String get dhikrSubtitle =>
      'যিকির, দরুদ, মিসওয়াক এবং অন্যান্য কাউন্টার লক্ষ্য রাখুন।';

  @override
  String get duaSubtitle => 'নির্বাচিত দোয়া দেখুন এবং রুটিনে যুক্ত করুন।';

  @override
  String get settingsSubtitle =>
      'ভাষা, থিম, প্রাইভেসি, রিমাইন্ডার এবং সিঙ্ক পরিচালনা করুন।';

  @override
  String get foundationStatus => 'ফাউন্ডেশন প্রস্তুত';

  @override
  String get foundationDescription =>
      'অ্যাপ শেল, রুট, থিম টোকেন এবং লোকালাইজেশন তৈরি হয়েছে। এখন এই কাঠামোর উপর ফিচার মডিউল যোগ করা যাবে।';

  @override
  String get offlineFirst => 'অফলাইন-ফার্স্ট';

  @override
  String get offlineFirstDescription =>
      'ইন্টারনেট ছাড়া ট্র্যাকিং করার জন্য লোকাল ডেটা প্রধান উৎস হবে।';

  @override
  String get dynamicEngine => 'ডাইনামিক ট্র্যাকার ইঞ্জিন';

  @override
  String get dynamicEngineDescription =>
      'নামাজ, আমল, যিকির, পড়া, দোয়া এবং রিফ্লেকশন একই নমনীয় ভিত্তি ব্যবহার করবে।';

  @override
  String get privacyFirst => 'প্রাইভেসি-ফার্স্ট';

  @override
  String get privacyFirstDescription =>
      'সংবেদনশীল রিফ্লেকশন ডেটা ব্যবহারকারী অনুমতি না দিলে লোকাল থাকবে।';
}
