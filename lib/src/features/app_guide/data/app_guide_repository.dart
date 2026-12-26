import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/platform/app_platform.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/feature_guide.dart';

final appGuideRepositoryProvider = Provider<AppGuideRepository>((ref) {
  return AppGuideRepository(ref.watch(settingsRepositoryProvider));
});

class AppGuideRepository {
  AppGuideRepository(this._settingsRepository);

  final SettingsRepository _settingsRepository;

  static const String _viewedFeaturesKey = 'app_guide.viewed_features';

  /// Accents come from the theme ([tokens]), so they fit dark mode too.
  List<FeatureCategory> getFeatureCategories(
    AppLocalizations l10n,
    AppThemeTokens tokens,
  ) {
    return _categoriesForThisBuild([
      FeatureCategory(
        id: 'home',
        icon: Icons.home_rounded,
        title: l10n.appGuideFeatureCategoryHomeTitle,
        description: l10n.appGuideFeatureCategoryHomeDesc,
        colorAccent: tokens.homeProgressAccent,
      ),
      FeatureCategory(
        id: 'prayer',
        icon: Icons.mosque_rounded,
        title: l10n.appGuideFeatureCategoryPrayerTitle,
        description: l10n.appGuideFeatureCategoryPrayerDesc,
        colorAccent: tokens.prayerAccent,
      ),
      FeatureCategory(
        id: 'kaza',
        icon: Icons.history_rounded,
        title: l10n.appGuideFeatureCategoryKazaTitle,
        description: l10n.appGuideFeatureCategoryKazaDesc,
        colorAccent: tokens.warningColor,
      ),
      FeatureCategory(
        id: 'amal',
        icon: Icons.assignment_rounded,
        title: l10n.appGuideFeatureCategoryAmalTitle,
        description: l10n.appGuideFeatureCategoryAmalDesc,
        colorAccent: tokens.amalAccent,
      ),
      FeatureCategory(
        id: 'dhikr',
        icon: Icons.touch_app_rounded,
        title: l10n.appGuideFeatureCategoryDhikrTitle,
        description: l10n.appGuideFeatureCategoryDhikrDesc,
        colorAccent: tokens.dhikrAccent,
      ),
      FeatureCategory(
        id: 'reading',
        icon: Icons.menu_book_rounded,
        title: l10n.appGuideFeatureCategoryReadingTitle,
        description: l10n.appGuideFeatureCategoryReadingDesc,
        colorAccent: tokens.readingAccent,
      ),
      FeatureCategory(
        id: 'reminders',
        icon: Icons.notifications_active_rounded,
        title: l10n.appGuideFeatureCategoryRemindersTitle,
        description: l10n.appGuideFeatureCategoryRemindersDesc,
        colorAccent: tokens.primaryAccent,
      ),
      FeatureCategory(
        id: 'routine',
        icon: Icons.view_timeline_rounded,
        title: l10n.appGuideFeatureCategoryRoutineTitle,
        description: l10n.appGuideFeatureCategoryRoutineDesc,
        colorAccent: tokens.secondaryAccent,
      ),
      FeatureCategory(
        id: 'dua',
        icon: Icons.back_hand_rounded,
        title: l10n.appGuideFeatureCategoryDuaTitle,
        description: l10n.appGuideFeatureCategoryDuaDesc,
        colorAccent: tokens.duaAccent,
      ),
      FeatureCategory(
        id: 'stats',
        icon: Icons.bar_chart_rounded,
        title: l10n.appGuideFeatureCategoryStatsTitle,
        description: l10n.appGuideFeatureCategoryStatsDesc,
        colorAccent: tokens.reportsAccent,
      ),
      FeatureCategory(
        id: 'reflection',
        icon: Icons.psychology_alt_rounded,
        title: l10n.appGuideFeatureCategoryReflectionTitle,
        description: l10n.appGuideFeatureCategoryReflectionDesc,
        colorAccent: tokens.reflectionAccent,
      ),
      FeatureCategory(
        id: 'sharing',
        icon: Icons.people_rounded,
        title: l10n.appGuideFeatureCategorySharingTitle,
        description: l10n.appGuideFeatureCategorySharingDesc,
        colorAccent: tokens.infoColor,
      ),
    ]);
  }

  FeatureCategoryDetail? getFeatureDetail(
    String categoryId,
    AppLocalizations l10n,
  ) {
    String desc;
    List<String> caps;
    List<String> navs;
    List<FeatureStep> stps;
    List<FeatureFaq> fqs;

    switch (categoryId) {
      case 'home':
        desc = l10n.appGuideDetail_home_desc;
        caps = [
          l10n.appGuideDetail_home_cap1,
          l10n.appGuideDetail_home_cap2,
          l10n.appGuideDetail_home_cap3,
          l10n.appGuideDetail_home_cap4,
        ];
        navs = [
          l10n.appGuideDetail_home_nav1,
          l10n.appGuideDetail_home_nav2,
          l10n.appGuideDetail_home_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_home_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_home_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_home_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_home_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_home_faqQ1,
            answer: l10n.appGuideDetail_home_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_home_faqQ2,
            answer: l10n.appGuideDetail_home_faqA2,
          ),
        ];
        break;
      case 'prayer':
        desc = l10n.appGuideDetail_prayer_desc;
        caps = [
          l10n.appGuideDetail_prayer_cap1,
          l10n.appGuideDetail_prayer_cap2,
          l10n.appGuideDetail_prayer_cap3,
          l10n.appGuideDetail_prayer_cap4,
        ];
        navs = [
          l10n.appGuideDetail_prayer_nav1,
          l10n.appGuideDetail_prayer_nav2,
          l10n.appGuideDetail_prayer_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_prayer_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_prayer_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_prayer_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_prayer_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_prayer_faqQ1,
            answer: l10n.appGuideDetail_prayer_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_prayer_faqQ2,
            answer: l10n.appGuideDetail_prayer_faqA2,
          ),
        ];
        break;
      case 'kaza':
        desc = l10n.appGuideDetail_kaza_desc;
        caps = [
          l10n.appGuideDetail_kaza_cap1,
          l10n.appGuideDetail_kaza_cap2,
          l10n.appGuideDetail_kaza_cap3,
          l10n.appGuideDetail_kaza_cap4,
        ];
        navs = [
          l10n.appGuideDetail_kaza_nav1,
          l10n.appGuideDetail_kaza_nav2,
          l10n.appGuideDetail_kaza_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_kaza_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_kaza_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_kaza_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_kaza_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_kaza_faqQ1,
            answer: l10n.appGuideDetail_kaza_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_kaza_faqQ2,
            answer: l10n.appGuideDetail_kaza_faqA2,
          ),
        ];
        break;
      case 'amal':
        desc = l10n.appGuideDetail_amal_desc;
        caps = [
          l10n.appGuideDetail_amal_cap1,
          l10n.appGuideDetail_amal_cap2,
          l10n.appGuideDetail_amal_cap3,
          l10n.appGuideDetail_amal_cap4,
        ];
        navs = [
          l10n.appGuideDetail_amal_nav1,
          l10n.appGuideDetail_amal_nav2,
          l10n.appGuideDetail_amal_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_amal_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_amal_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_amal_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_amal_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_amal_faqQ1,
            answer: l10n.appGuideDetail_amal_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_amal_faqQ2,
            answer: l10n.appGuideDetail_amal_faqA2,
          ),
        ];
        break;
      case 'dhikr':
        desc = l10n.appGuideDetail_dhikr_desc;
        caps = [
          l10n.appGuideDetail_dhikr_cap1,
          l10n.appGuideDetail_dhikr_cap2,
          l10n.appGuideDetail_dhikr_cap3,
          l10n.appGuideDetail_dhikr_cap4,
        ];
        navs = [
          l10n.appGuideDetail_dhikr_nav1,
          l10n.appGuideDetail_dhikr_nav2,
          l10n.appGuideDetail_dhikr_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_dhikr_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dhikr_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dhikr_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dhikr_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_dhikr_faqQ1,
            answer: l10n.appGuideDetail_dhikr_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_dhikr_faqQ2,
            answer: l10n.appGuideDetail_dhikr_faqA2,
          ),
        ];
        break;
      case 'reading':
        desc = l10n.appGuideDetail_reading_desc;
        caps = [
          l10n.appGuideDetail_reading_cap1,
          l10n.appGuideDetail_reading_cap2,
          l10n.appGuideDetail_reading_cap3,
          l10n.appGuideDetail_reading_cap4,
        ];
        navs = [
          l10n.appGuideDetail_reading_nav1,
          l10n.appGuideDetail_reading_nav2,
          l10n.appGuideDetail_reading_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_reading_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reading_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reading_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reading_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_reading_faqQ1,
            answer: l10n.appGuideDetail_reading_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_reading_faqQ2,
            answer: l10n.appGuideDetail_reading_faqA2,
          ),
        ];
        break;
      case 'reminders':
        desc = l10n.appGuideDetail_reminders_desc;
        caps = [
          l10n.appGuideDetail_reminders_cap1,
          l10n.appGuideDetail_reminders_cap2,
          l10n.appGuideDetail_reminders_cap3,
          l10n.appGuideDetail_reminders_cap4,
        ];
        navs = [
          l10n.appGuideDetail_reminders_nav1,
          l10n.appGuideDetail_reminders_nav2,
          l10n.appGuideDetail_reminders_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_reminders_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reminders_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reminders_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reminders_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_reminders_faqQ1,
            answer: l10n.appGuideDetail_reminders_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_reminders_faqQ2,
            answer: l10n.appGuideDetail_reminders_faqA2,
          ),
        ];
        break;
      case 'routine':
        desc = l10n.appGuideDetail_routine_desc;
        caps = [
          l10n.appGuideDetail_routine_cap1,
          l10n.appGuideDetail_routine_cap2,
          l10n.appGuideDetail_routine_cap3,
          l10n.appGuideDetail_routine_cap4,
        ];
        navs = [
          l10n.appGuideDetail_routine_nav1,
          l10n.appGuideDetail_routine_nav2,
          l10n.appGuideDetail_routine_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_routine_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_routine_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_routine_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_routine_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_routine_faqQ1,
            answer: l10n.appGuideDetail_routine_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_routine_faqQ2,
            answer: l10n.appGuideDetail_routine_faqA2,
          ),
        ];
        break;
      case 'dua':
        desc = l10n.appGuideDetail_dua_desc;
        caps = [
          l10n.appGuideDetail_dua_cap1,
          l10n.appGuideDetail_dua_cap2,
          l10n.appGuideDetail_dua_cap3,
          l10n.appGuideDetail_dua_cap4,
        ];
        navs = [
          l10n.appGuideDetail_dua_nav1,
          l10n.appGuideDetail_dua_nav2,
          l10n.appGuideDetail_dua_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_dua_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dua_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dua_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_dua_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_dua_faqQ1,
            answer: l10n.appGuideDetail_dua_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_dua_faqQ2,
            answer: l10n.appGuideDetail_dua_faqA2,
          ),
        ];
        break;
      case 'stats':
        desc = l10n.appGuideDetail_stats_desc;
        caps = [
          l10n.appGuideDetail_stats_cap1,
          l10n.appGuideDetail_stats_cap2,
          l10n.appGuideDetail_stats_cap3,
          l10n.appGuideDetail_stats_cap4,
        ];
        navs = [
          l10n.appGuideDetail_stats_nav1,
          l10n.appGuideDetail_stats_nav2,
          l10n.appGuideDetail_stats_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_stats_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_stats_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_stats_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_stats_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_stats_faqQ1,
            answer: l10n.appGuideDetail_stats_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_stats_faqQ2,
            answer: l10n.appGuideDetail_stats_faqA2,
          ),
        ];
        break;
      case 'reflection':
        desc = l10n.appGuideDetail_reflection_desc;
        caps = [
          l10n.appGuideDetail_reflection_cap1,
          l10n.appGuideDetail_reflection_cap2,
          l10n.appGuideDetail_reflection_cap3,
          l10n.appGuideDetail_reflection_cap4,
        ];
        navs = [
          l10n.appGuideDetail_reflection_nav1,
          l10n.appGuideDetail_reflection_nav2,
          l10n.appGuideDetail_reflection_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_reflection_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reflection_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reflection_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_reflection_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_reflection_faqQ1,
            answer: l10n.appGuideDetail_reflection_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_reflection_faqQ2,
            answer: l10n.appGuideDetail_reflection_faqA2,
          ),
        ];
        break;
      case 'sharing':
        desc = l10n.appGuideDetail_sharing_desc;
        caps = [
          l10n.appGuideDetail_sharing_cap1,
          l10n.appGuideDetail_sharing_cap2,
          l10n.appGuideDetail_sharing_cap3,
          l10n.appGuideDetail_sharing_cap4,
        ];
        navs = [
          l10n.appGuideDetail_sharing_nav1,
          l10n.appGuideDetail_sharing_nav2,
          l10n.appGuideDetail_sharing_nav3,
        ];
        stps = [
          FeatureStep(
            title: l10n.appGuideDetail_sharing_step1,
            icon: Icons.looks_one_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_sharing_step2,
            icon: Icons.looks_two_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_sharing_step3,
            icon: Icons.looks_3_rounded,
          ),
          FeatureStep(
            title: l10n.appGuideDetail_sharing_step4,
            icon: Icons.looks_4_rounded,
          ),
        ];
        fqs = [
          FeatureFaq(
            question: l10n.appGuideDetail_sharing_faqQ1,
            answer: l10n.appGuideDetail_sharing_faqA1,
          ),
          FeatureFaq(
            question: l10n.appGuideDetail_sharing_faqQ2,
            answer: l10n.appGuideDetail_sharing_faqA2,
          ),
        ];
        break;
      default:
        return null;
    }

    return FeatureCategoryDetail(
      categoryId: categoryId,
      description: desc,
      capabilities: caps,
      navigationFlow: navs,
      steps: stps,
      faqs: fqs,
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
      case 'dua':
        return ShowcaseTourId.dua;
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

  List<TutorialVideo> getTutorials(AppLocalizations l10n) {
    final isBn = l10n.localeName == 'bn';
    // One full guide video (2026-12-02); each card starts at its chapter.
    return _tutorialsForThisBuild([
      TutorialVideo(
        id: 't_intro',
        categoryId: 'intro',
        title: isBn ? 'ইন্ট্রো ও ভূমিকা' : 'Intro & Overview',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=0s',
        timestampLabel: '00:00',
        showcaseTourId: ShowcaseTourId.home,
      ),
      TutorialVideo(
        id: 't_start',
        categoryId: 'intro',
        title: isBn ? 'অ্যাপ শুরু করা' : 'Getting Started',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=47s',
        timestampLabel: '00:47',
        showcaseTourId: null,
      ),
      TutorialVideo(
        id: 't_home',
        categoryId: 'home',
        title: isBn ? 'আজ · হোম পাতা' : 'Today · Home Page',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=171s',
        timestampLabel: '02:51',
        showcaseTourId: ShowcaseTourId.home,
      ),
      TutorialVideo(
        id: 't_prayer',
        categoryId: 'prayer',
        title: isBn ? 'নামাজ ট্র্যাকিং' : 'Prayer Tracking',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=307s',
        timestampLabel: '05:07',
        showcaseTourId: ShowcaseTourId.prayer,
      ),
      TutorialVideo(
        id: 't_kaza',
        categoryId: 'kaza',
        title: isBn ? 'কাজা ম্যানেজার' : 'Kaza Manager',
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=498s',
        timestampLabel: '08:18',
        showcaseTourId: ShowcaseTourId.kaza,
      ),
      TutorialVideo(
        id: 't_amal',
        categoryId: 'amal',
        title: isBn ? 'দৈনিক আমল' : 'Daily Amal',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=630s',
        timestampLabel: '10:30',
        showcaseTourId: ShowcaseTourId.amal,
      ),
      TutorialVideo(
        id: 't_dhikr',
        categoryId: 'dhikr',
        title: isBn ? 'জিকির ও তাসবিহ' : 'Dhikr & Tasbih',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=792s',
        timestampLabel: '13:12',
        showcaseTourId: ShowcaseTourId.dhikr,
      ),
      TutorialVideo(
        id: 't_reading',
        categoryId: 'reading',
        title: isBn ? 'পড়া ও তিলাওয়াত' : 'Reading & Recitation',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=942s',
        timestampLabel: '15:42',
        showcaseTourId: ShowcaseTourId.reading,
      ),
      TutorialVideo(
        id: 't_dua',
        categoryId: 'dua',
        title: isBn ? 'দোয়ার লাইব্রেরি ও সার্চ' : 'Dua Library & Search',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1026s',
        timestampLabel: '17:06',
        showcaseTourId: ShowcaseTourId.dua,
      ),
      TutorialVideo(
        id: 't_routine',
        categoryId: 'routine',
        title: isBn ? 'রুটিন' : 'Routine',
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1154s',
        timestampLabel: '19:14',
        showcaseTourId: ShowcaseTourId.routine,
      ),
      TutorialVideo(
        id: 't_routine_goals',
        categoryId: 'routine',
        title: l10n.appGuideTourRoutineGoals,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1383s',
        timestampLabel: '23:03',
        showcaseTourId: ShowcaseTourId.routineGoals,
      ),
      TutorialVideo(
        id: 't_routine_time',
        categoryId: 'routine',
        title: l10n.appGuideTourRoutineTime,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1403s',
        timestampLabel: '23:23',
        showcaseTourId: ShowcaseTourId.routineTime,
      ),
      TutorialVideo(
        id: 't_reminders',
        categoryId: 'reminders',
        title: isBn ? 'রিমাইন্ডার' : 'Reminders',
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1417s',
        timestampLabel: '23:37',
        showcaseTourId: ShowcaseTourId.reminders,
      ),
      TutorialVideo(
        id: 't_strong_alarm',
        categoryId: 'reminders',
        title: isBn ? 'ফজরের তীব্র অ্যালার্ম' : 'Strong Fajr Alarm',
        level: TutorialLevel.advanced,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1508s',
        timestampLabel: '25:08',
        showcaseTourId: ShowcaseTourId.reminders,
      ),
      TutorialVideo(
        id: 't_dhikr_reminders',
        categoryId: 'reminders',
        title: l10n.appGuideTourDhikrReminders,
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1555s',
        timestampLabel: '25:55',
        showcaseTourId: ShowcaseTourId.dhikrReminders,
      ),
      TutorialVideo(
        id: 't_locks',
        categoryId: 'locks',
        title: l10n.settingsLocksTitle,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1606s',
        timestampLabel: '26:46',
        showcaseTourId: ShowcaseTourId.locks,
      ),
      TutorialVideo(
        id: 't_salah_lock',
        categoryId: 'locks',
        title: l10n.salahLockTitle,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1630s',
        timestampLabel: '27:10',
        showcaseTourId: ShowcaseTourId.salahLock,
      ),
      TutorialVideo(
        id: 't_focus_lock',
        categoryId: 'locks',
        title: l10n.focusLockTitle,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1702s',
        timestampLabel: '28:22',
        showcaseTourId: ShowcaseTourId.focusLock,
      ),
      TutorialVideo(
        id: 't_sleep_lock',
        categoryId: 'locks',
        title: l10n.sleepLockTitle,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1726s',
        timestampLabel: '28:46',
        showcaseTourId: ShowcaseTourId.sleepLock,
      ),
      TutorialVideo(
        id: 't_daily_limits',
        categoryId: 'locks',
        title: l10n.dailyLimitTitle,
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1734s',
        timestampLabel: '28:54',
        showcaseTourId: ShowcaseTourId.dailyLimits,
      ),
      TutorialVideo(
        id: 't_widgets',
        categoryId: 'home',
        title: isBn ? 'হোম স্ক্রিন উইজেট' : 'Home Screen Widgets',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1764s',
        timestampLabel: '29:24',
        showcaseTourId: null,
      ),
      TutorialVideo(
        id: 't_stats',
        categoryId: 'stats',
        title: isBn ? 'পরিসংখ্যান ও অগ্রগতি' : 'Stats & Progress',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1866s',
        timestampLabel: '31:06',
        showcaseTourId: ShowcaseTourId.stats,
      ),
      TutorialVideo(
        id: 't_reflection',
        categoryId: 'reflection',
        title: isBn ? 'মুহাসাবা ও আত্মসংশোধন' : 'Muhasaba & Self-correction',
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=1980s',
        timestampLabel: '33:00',
        showcaseTourId: ShowcaseTourId.reflection,
      ),
      TutorialVideo(
        id: 't_sharing',
        categoryId: 'sharing',
        title: isBn
            ? 'বিশ্বস্ত বৃত্ত (ফ্রেন্ড শেয়ারিং)'
            : 'Trusted Circle (Friend Sharing)',
        level: TutorialLevel.intermediate,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=2022s',
        timestampLabel: '33:42',
        showcaseTourId: ShowcaseTourId.sharing,
      ),
      TutorialVideo(
        id: 't_settings',
        categoryId: 'settings',
        title: isBn ? 'সেটিংস ও ব্যাকআপ' : 'Settings & Backup',
        level: TutorialLevel.beginner,
        videoUrl: 'https://www.youtube.com/watch?v=17fNcKXDwL4&t=2088s',
        timestampLabel: '34:48',
        showcaseTourId: ShowcaseTourId.settings,
      ),
    ]);
  }

  Stream<Set<String>> watchViewedFeatures() {
    return _settingsRepository.watchSettingValue(_viewedFeaturesKey).map((val) {
      if (val == null || val.isEmpty) return <String>{};
      return val.split(',').toSet();
    });
  }

  Future<void> markFeatureViewed(String categoryId) async {
    final currentVal = await _settingsRepository.getSettingValue(
      _viewedFeaturesKey,
    );
    final set = (currentVal?.split(',') ?? [])
        .where((e) => e.isNotEmpty)
        .toSet();
    if (!set.contains(categoryId)) {
      set.add(categoryId);
      await _settingsRepository.setSettingValue(
        _viewedFeaturesKey,
        set.join(','),
      );
    }
  }
}

/// Guide parts about what only the phone has (reminders, alarms, locks,
/// home screen widgets); the browser build leaves them out.
const _phoneOnlyGuideParts = {'reminders', 'locks'};

List<FeatureCategory> _categoriesForThisBuild(List<FeatureCategory> all) => [
  for (final c in all)
    if (!isWebApp || !_phoneOnlyGuideParts.contains(c.id)) c,
];

List<TutorialVideo> _tutorialsForThisBuild(List<TutorialVideo> all) => [
  for (final t in all)
    if (!isWebApp ||
        !(_phoneOnlyGuideParts.contains(t.categoryId) || t.id == 't_widgets'))
      t,
];
