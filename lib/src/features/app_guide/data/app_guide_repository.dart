import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/feature_guide.dart';

final appGuideRepositoryProvider = Provider<AppGuideRepository>((ref) {
  return AppGuideRepository(ref.watch(settingsRepositoryProvider));
});

class AppGuideRepository {
  AppGuideRepository(this._settingsRepository);

  final SettingsRepository _settingsRepository;

  static const String _viewedFeaturesKey = 'app_guide.viewed_features';

  List<FeatureCategory> getFeatureCategories() {
    return [
      const FeatureCategory(
        id: 'home',
        icon: Icons.calendar_today_rounded,
        title: 'আজ ও দৈনিক অগ্রগতি',
        description:
            'আজকের ড্যাশবোর্ড, দৈনিক অগ্রগতি এবং Next Best Action সম্পর্কে জানুন।',
        colorAccent: Color(0xFFE6A23C),
      ),
      const FeatureCategory(
        id: 'prayer',
        icon: Icons.mosque_rounded,
        title: 'নামাজ',
        description: 'নামাজ ট্র্যাকিং, কাযা, সময় এবং পরিসংখ্যান সম্পর্কে জানুন।',
        colorAccent: Color(0xFF67C23A),
      ),
      const FeatureCategory(
        id: 'amal',
        icon: Icons.assignment_rounded,
        title: 'আমল ও রুটিন',
        description:
            'দৈনিক আমল, স্মার্ট রুটিন, কাস্টম রুটিন এবং অগ্রগতি ট্র্যাক করুন।',
        colorAccent: Color(0xFF9C27B0),
      ),
      const FeatureCategory(
        id: 'dhikr',
        icon: Icons.fiber_manual_record_rounded,
        title: 'যিকির',
        description: 'যিকির কাউন্টার, টার্গেট সেট এবং ইতিহাস দেখুন ও জানুন।',
        colorAccent: Color(0xFF409EFF),
      ),
      const FeatureCategory(
        id: 'reading',
        icon: Icons.menu_book_rounded,
        title: 'পড়া ও দোয়া',
        description:
            'কুরআনের দোয়া, পড়ার ট্র্যাকার, ফেভারিট এবং সার্চ ব্যবহার শিখুন।',
        colorAccent: Color(0xFFF56C6C),
      ),
      const FeatureCategory(
        id: 'reflection',
        icon: Icons.favorite_rounded,
        title: 'রিফ্লেকশন',
        description: 'দৈনিক রিফ্লেকশন, ব্যক্তিগত নোট এবং কৃতজ্ঞতা লিখুন ও দেখুন।',
        colorAccent: Color(0xFFE6A23C),
      ),
      const FeatureCategory(
        id: 'stats',
        icon: Icons.bar_chart_rounded,
        title: 'পরিসংখ্যান',
        description:
            'দৈনিক, সাপ্তাহিক ও মাসিক রিপোর্ট এবং ক্যালেন্ডার হিস্ট্রি দেখুন।',
        colorAccent: Color(0xFF409EFF),
      ),
      const FeatureCategory(
        id: 'sharing',
        icon: Icons.people_rounded,
        title: 'ফ্রেন্ড শেয়ারিং',
        description:
            'বন্ধুর সাথে সংযোগ, শেয়ার সেটিংস এবং অগ্রগতি শেয়ার করুন।',
        colorAccent: Color(0xFF67C23A),
      ),
      const FeatureCategory(
        id: 'reminders',
        icon: Icons.notifications_active_rounded,
        title: 'রিমাইন্ডার ও অ্যালার্ম',
        description:
            'রিমাইন্ডার তৈরি, শক্তিশালী অ্যালার্ম এবং ডিভাইস সেটিংস শিখুন।',
        colorAccent: Color(0xFFF56C6C),
      ),
      const FeatureCategory(
        id: 'settings',
        icon: Icons.cloud_sync_rounded,
        title: 'ব্যাকআপ ও সিঙ্ক',
        description:
            'ক্লাউড সিঙ্ক, ব্যাকআপ, রিস্টোর এবং ডেটা ম্যানেজমেন্ট শিখুন।',
        colorAccent: Color(0xFF909399),
      ),
    ];
  }

  FeatureCategoryDetail? getFeatureDetail(String categoryId) {
    // Return hardcoded details based on ID
    // For brevity, a generic template is used for most, with specific overrides where needed.
    return FeatureCategoryDetail(
      categoryId: categoryId,
      description: 'এই ফিচারের মাধ্যমে আপনি আপনার প্রাত্যহিক আমলগুলো আরও সহজভাবে ট্র্যাক করতে পারবেন।',
      capabilities: [
        'ফিচারটির মূল ড্যাশবোর্ড ব্যবহার',
        'নতুন এন্ট্রি যোগ করা',
        'পূর্বের রেকর্ড দেখা',
        'প্রগ্রেস ট্র্যাকিং এবং রিপোর্ট',
      ],
      navigationFlow: ['নিচের মেনু', categoryId.toUpperCase(), 'ড্যাশবোর্ড'],
      steps: [
        const FeatureStep(title: 'পেজ খুলুন', icon: Icons.phone_android_rounded),
        const FeatureStep(title: 'অপশন নির্বাচন করুন', icon: Icons.list_alt_rounded),
        const FeatureStep(title: 'তথ্য দিন', icon: Icons.edit_rounded),
        const FeatureStep(title: 'Save করে দিন', icon: Icons.check_circle_rounded),
      ],
      faqs: [
        const FeatureFaq(
          question: 'তথ্য সেভ হচ্ছে না কেন?',
          answer: 'দয়া করে ইন্টারনেট সংযোগ চেক করুন অথবা অ্যাপটি রিস্টার্ট দিন।',
        ),
        const FeatureFaq(
          question: 'ভুল তথ্য দিলে কীভাবে পরিবর্তন করব?',
          answer: 'রেকর্ডের ওপর ট্যাপ করে এডিট অপশন থেকে পরিবর্তন করতে পারবেন।',
        ),
      ],
      relatedTourId: _getTourIdForCategory(categoryId),
    );
  }

  ShowcaseTourId? _getTourIdForCategory(String categoryId) {
    switch (categoryId) {
      case 'home':
        return ShowcaseTourId.home;
      case 'prayer':
        return ShowcaseTourId.prayer;
      case 'amal':
        return ShowcaseTourId.amal;
      case 'dhikr':
        return ShowcaseTourId.dhikr;
      case 'reading':
        return ShowcaseTourId.reading;
      case 'reminders':
        return ShowcaseTourId.reminders;
      case 'stats':
        return ShowcaseTourId.stats;
      case 'settings':
        return ShowcaseTourId.settings;
      default:
        return null;
    }
  }

  List<TutorialVideo> getTutorials() {
    return [
      const TutorialVideo(
        id: 't_home',
        categoryId: 'home',
        title: 'অ্যাপ ওভারভিউ ও ব্যবহার শিখুন',
        durationStr: '১:৩০ মিনিট',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.home,
      ),
      const TutorialVideo(
        id: 't_prayer',
        categoryId: 'prayer',
        title: 'নামাজ ট্র্যাকিং ও কাযা রেকর্ড',
        durationStr: '১:০৮ মিনিট',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.prayer,
      ),
      const TutorialVideo(
        id: 't_amal',
        categoryId: 'amal',
        title: 'দৈনিক আমল ও রুটিন সেটআপ',
        durationStr: '২:১২ মিনিট',
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.amal,
      ),
      const TutorialVideo(
        id: 't_dhikr',
        categoryId: 'dhikr',
        title: 'যিকির কাউন্টার ও টার্গেট ব্যবহার',
        durationStr: '১:৪৫ মিনিট',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.dhikr,
      ),
      const TutorialVideo(
        id: 't_reading',
        categoryId: 'reading',
        title: 'কুরআনের দোয়া ও পড়ার ট্র্যাকার',
        durationStr: '২:০৫ মিনিট',
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.reading,
      ),
      const TutorialVideo(
        id: 't_reminders',
        categoryId: 'reminders',
        title: 'রিমাইন্ডার ও অ্যালার্ম সেটআপ',
        durationStr: '২:৩০ মিনিট',
        level: TutorialLevel.advanced,
        showcaseTourId: ShowcaseTourId.reminders,
        isNew: true,
      ),
      const TutorialVideo(
        id: 't_stats',
        categoryId: 'stats',
        title: 'পরিসংখ্যান ও রিপোর্ট দেখা',
        durationStr: '১:২০ মিনিট',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.stats,
      ),
      const TutorialVideo(
        id: 't_settings',
        categoryId: 'settings',
        title: 'ব্যাকআপ ও সিঙ্ক কীভাবে করবেন',
        durationStr: '১:৫৪ মিনিট',
        level: TutorialLevel.advanced,
        showcaseTourId: ShowcaseTourId.settings,
      ),
    ];
  }

  Stream<Set<String>> watchViewedFeatures() {
    return _settingsRepository.watchSettingValue(_viewedFeaturesKey).map((val) {
      if (val == null || val.isEmpty) return <String>{};
      return val.split(',').toSet();
    });
  }

  Future<void> markFeatureViewed(String categoryId) async {
    final currentVal = await _settingsRepository.getSettingValue(_viewedFeaturesKey);
    final set = (currentVal?.split(',') ?? []).where((e) => e.isNotEmpty).toSet();
    if (!set.contains(categoryId)) {
      set.add(categoryId);
      await _settingsRepository.setSettingValue(_viewedFeaturesKey, set.join(','));
    }
  }
}
