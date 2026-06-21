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
        icon: Icons.calendar_today_rounded,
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
        id: 'amal',
        icon: Icons.assignment_rounded,
        title: l10n.appGuideFeatureCategoryAmalTitle,
        description: l10n.appGuideFeatureCategoryAmalDesc,
        colorAccent: const Color(0xFF9C27B0),
      ),
      FeatureCategory(
        id: 'dua',
        icon: Icons.menu_book_rounded,
        title: l10n.appGuideFeatureCategoryDuaTitle,
        description: l10n.appGuideFeatureCategoryDuaDesc,
        colorAccent: const Color(0xFFF56C6C),
      ),
      FeatureCategory(
        id: 'stats',
        icon: Icons.bar_chart_rounded,
        title: l10n.appGuideFeatureCategoryStatsTitle,
        description: l10n.appGuideFeatureCategoryStatsDesc,
        colorAccent: const Color(0xFF409EFF),
      ),
      FeatureCategory(
        id: 'reminders',
        icon: Icons.notifications_active_rounded,
        title: l10n.appGuideFeatureCategoryRemindersTitle,
        description: l10n.appGuideFeatureCategoryRemindersDesc,
        colorAccent: const Color(0xFFF56C6C),
      ),
      FeatureCategory(
        id: 'settings',
        icon: Icons.cloud_sync_rounded,
        title: l10n.appGuideFeatureCategorySettingsTitle,
        description: l10n.appGuideFeatureCategorySettingsDesc,
        colorAccent: const Color(0xFF909399),
      ),
    ];
  }

  FeatureCategoryDetail? getFeatureDetail(String categoryId, AppLocalizations l10n) {
    return FeatureCategoryDetail(
      categoryId: categoryId,
      description: l10n.appGuideFeatureDetailDesc,
      capabilities: [
        l10n.appGuideFeatureDetailCap1,
        l10n.appGuideFeatureDetailCap2,
        l10n.appGuideFeatureDetailCap3,
        l10n.appGuideFeatureDetailCap4,
      ],
      navigationFlow: [l10n.appGuideFeatureDetailNav1, categoryId.toUpperCase(), l10n.appGuideFeatureDetailNav3],
      steps: [
        FeatureStep(title: l10n.appGuideFeatureDetailStep1, icon: Icons.phone_android_rounded),
        FeatureStep(title: l10n.appGuideFeatureDetailStep2, icon: Icons.list_alt_rounded),
        FeatureStep(title: l10n.appGuideFeatureDetailStep3, icon: Icons.edit_rounded),
        FeatureStep(title: l10n.appGuideFeatureDetailStep4, icon: Icons.check_circle_rounded),
      ],
      faqs: [
        FeatureFaq(
          question: l10n.appGuideFeatureDetailFaqQ1,
          answer: l10n.appGuideFeatureDetailFaqA1,
        ),
        FeatureFaq(
          question: l10n.appGuideFeatureDetailFaqQ2,
          answer: l10n.appGuideFeatureDetailFaqA2,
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
        title: l10n.appGuideTutorialHomeTitle,
        durationStr: '১:৩০', // Duration might be hardcoded, but we use a localized formatter if needed. Let's keep numeric value.
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.home,
      ),
      TutorialVideo(
        id: 't_prayer',
        categoryId: 'prayer',
        title: l10n.appGuideTutorialPrayerTitle,
        durationStr: '১:০৮',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.prayer,
      ),
      TutorialVideo(
        id: 't_amal',
        categoryId: 'amal',
        title: l10n.appGuideTutorialAmalTitle,
        durationStr: '২:১২',
        level: TutorialLevel.intermediate,
        showcaseTourId: ShowcaseTourId.amal,
      ),
      TutorialVideo(
        id: 't_dua',
        categoryId: 'dua',
        title: l10n.appGuideTutorialDuaTitle,
        durationStr: '১:৪৫',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.dua,
      ),
      TutorialVideo(
        id: 't_stats',
        categoryId: 'stats',
        title: l10n.appGuideTutorialStatsTitle,
        durationStr: '১:২০',
        level: TutorialLevel.beginner,
        showcaseTourId: ShowcaseTourId.stats,
      ),
      TutorialVideo(
        id: 't_reminders',
        categoryId: 'reminders',
        title: l10n.appGuideTutorialRemindersTitle,
        durationStr: '২:৩০',
        level: TutorialLevel.advanced,
        showcaseTourId: ShowcaseTourId.reminders,
        isNew: true,
      ),
      TutorialVideo(
        id: 't_settings',
        categoryId: 'settings',
        title: l10n.appGuideTutorialSettingsTitle,
        durationStr: '১:৫৪',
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
