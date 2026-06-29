import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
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

  List<FeatureCategory> getFeatureCategories(AppLocalizations l10n) {
    return [
      FeatureCategory(
        id: 'home',
        icon: Icons.home_rounded,
        title: l10n.appGuideFeatureCategoryHomeTitle,
        description: l10n.appGuideFeatureCategoryHomeDesc,
        colorAccent: const Color(0xFFE6A23C),
      ),
      FeatureCategory(
        id: 'prayer',
        icon: Icons.mosque_rounded,
        title: l10n.appGuideFeatureCategoryPrayerTitle,
        description: l10n.appGuideFeatureCategoryPrayerDesc,
        colorAccent: const Color(0xFF67C23A),
      ),
      FeatureCategory(
        id: 'kaza',
        icon: Icons.history_rounded,
        title: l10n.appGuideFeatureCategoryKazaTitle,
        description: l10n.appGuideFeatureCategoryKazaDesc,
        colorAccent: const Color(0xFFE6A23C),
      ),
      FeatureCategory(
        id: 'amal',
        icon: Icons.assignment_rounded,
        title: l10n.appGuideFeatureCategoryAmalTitle,
        description: l10n.appGuideFeatureCategoryAmalDesc,
        colorAccent: const Color(0xFF9C27B0),
      ),
      FeatureCategory(
        id: 'dhikr',
        icon: Icons.touch_app_rounded,
        title: l10n.appGuideFeatureCategoryDhikrTitle,
        description: l10n.appGuideFeatureCategoryDhikrDesc,
        colorAccent: const Color(0xFF3F51B5),
      ),
      FeatureCategory(
        id: 'reading',
        icon: Icons.menu_book_rounded,
        title: l10n.appGuideFeatureCategoryReadingTitle,
        description: l10n.appGuideFeatureCategoryReadingDesc,
        colorAccent: const Color(0xFF795548),
      ),
      FeatureCategory(
        id: 'reminders',
        icon: Icons.notifications_active_rounded,
        title: l10n.appGuideFeatureCategoryRemindersTitle,
        description: l10n.appGuideFeatureCategoryRemindersDesc,
        colorAccent: const Color(0xFFF56C6C),
      ),
      FeatureCategory(
        id: 'routine',
        icon: Icons.view_timeline_rounded,
        title: l10n.appGuideFeatureCategoryRoutineTitle,
        description: l10n.appGuideFeatureCategoryRoutineDesc,
        colorAccent: const Color(0xFF009688),
      ),
      FeatureCategory(
        id: 'dua',
        icon: Icons.back_hand_rounded,
        title: l10n.appGuideFeatureCategoryDuaTitle,
        description: l10n.appGuideFeatureCategoryDuaDesc,
        colorAccent: const Color(0xFFFF5722),
      ),
      FeatureCategory(
        id: 'stats',
        icon: Icons.bar_chart_rounded,
        title: l10n.appGuideFeatureCategoryStatsTitle,
        description: l10n.appGuideFeatureCategoryStatsDesc,
        colorAccent: const Color(0xFF409EFF),
      ),
      FeatureCategory(
        id: 'reflection',
        icon: Icons.book_rounded,
        title: l10n.appGuideFeatureCategoryReflectionTitle,
        description: l10n.appGuideFeatureCategoryReflectionDesc,
        colorAccent: const Color(0xFF607D8B),
      ),
      FeatureCategory(
        id: 'sharing',
        icon: Icons.people_rounded,
        title: l10n.appGuideFeatureCategorySharingTitle,
        description: l10n.appGuideFeatureCategorySharingDesc,
        colorAccent: const Color(0xFFE91E63),
      ),
    ];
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
    return [
      TutorialVideo(
        id: 't_home',
        categoryId: 'home',
        title: l10n.appGuideFeatureCategoryHomeTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.home,
      ),
      TutorialVideo(
        id: 't_prayer',
        categoryId: 'prayer',
        title: l10n.appGuideFeatureCategoryPrayerTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.prayer,
      ),
      TutorialVideo(
        id: 't_kaza',
        categoryId: 'kaza',
        title: l10n.appGuideFeatureCategoryKazaTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.kaza,
      ),
      TutorialVideo(
        id: 't_kaza_lifetime',
        categoryId: 'kaza',
        title: l10n.showcaseKazaLifetimeTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.kazaLifetime,
      ),
      TutorialVideo(
        id: 't_kaza_monthly',
        categoryId: 'kaza',
        title: l10n.showcaseKazaMonthlySummaryTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.kazaMonthlySummary,
      ),
      TutorialVideo(
        id: 't_amal',
        categoryId: 'amal',
        title: l10n.appGuideFeatureCategoryAmalTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.amal,
      ),
      TutorialVideo(
        id: 't_dhikr',
        categoryId: 'dhikr',
        title: l10n.appGuideFeatureCategoryDhikrTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.dhikr,
      ),
      TutorialVideo(
        id: 't_reading',
        categoryId: 'reading',
        title: l10n.appGuideFeatureCategoryReadingTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.reading,
      ),
      TutorialVideo(
        id: 't_reminders',
        categoryId: 'reminders',
        title: l10n.appGuideFeatureCategoryRemindersTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.reminders,
      ),
      TutorialVideo(
        id: 't_routine',
        categoryId: 'routine',
        title: l10n.appGuideFeatureCategoryRoutineTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.routine,
      ),
      TutorialVideo(
        id: 't_dua',
        categoryId: 'dua',
        title: l10n.appGuideFeatureCategoryDuaTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.dua,
      ),
      TutorialVideo(
        id: 't_stats',
        categoryId: 'stats',
        title: l10n.appGuideFeatureCategoryStatsTitle,
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.stats,
      ),
      TutorialVideo(
        id: 't_reflection',
        categoryId: 'reflection',
        title: l10n.muhasabahDailyReflectionTab,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.reflection,
      ),
      TutorialVideo(
        id: 't_reflection_self_correction',
        categoryId: 'reflection',
        title: l10n.muhasabahSelfCorrectionTab,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.reflectionSelfCorrection,
      ),
      TutorialVideo(
        id: 't_sharing',
        categoryId: 'sharing',
        title: l10n.appGuideFeatureCategorySharingTitle,
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.sharing,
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
