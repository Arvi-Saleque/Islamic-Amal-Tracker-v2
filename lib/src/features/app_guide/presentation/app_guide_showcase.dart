import 'package:flutter/material.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

enum AppGuideShowcaseTargetId {
  tabFeatureGuide,
  tabTutorials,
  searchBar,
  progressSummary,
  interactiveReplay,
  videoTutorial,
}

class AppGuideShowcase {
  static final tabFeatureGuideKey = GlobalKey(
    debugLabel: 'app_guide_tab_feature',
  );
  static final tabTutorialsKey = GlobalKey(
    debugLabel: 'app_guide_tab_tutorials',
  );
  static final searchBarKey = GlobalKey(debugLabel: 'app_guide_search');
  static final progressSummaryKey = GlobalKey(debugLabel: 'app_guide_progress');
  static final interactiveReplayKey = GlobalKey(debugLabel: 'app_guide_replay');
  static final videoTutorialKey = GlobalKey(debugLabel: 'app_guide_video');

  static GlobalKey keyFor(AppGuideShowcaseTargetId targetId) {
    return switch (targetId) {
      AppGuideShowcaseTargetId.tabFeatureGuide => tabFeatureGuideKey,
      AppGuideShowcaseTargetId.tabTutorials => tabTutorialsKey,
      AppGuideShowcaseTargetId.searchBar => searchBarKey,
      AppGuideShowcaseTargetId.progressSummary => progressSummaryKey,
      AppGuideShowcaseTargetId.interactiveReplay => interactiveReplayKey,
      AppGuideShowcaseTargetId.videoTutorial => videoTutorialKey,
    };
  }

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.appGuide,
      steps: [
        ShowcaseTourStep(
          key: tabFeatureGuideKey,
          title: l10n.showcaseAppGuideFeatureTabTitle,
          description: l10n.showcaseAppGuideFeatureTabDesc,
        ),
        ShowcaseTourStep(
          key: searchBarKey,
          title: l10n.showcaseAppGuideSearchTitle,
          description: l10n.showcaseAppGuideSearchDesc,
        ),
        ShowcaseTourStep(
          key: progressSummaryKey,
          title: l10n.showcaseAppGuideProgressTitle,
          description: l10n.showcaseAppGuideProgressDesc,
        ),
        ShowcaseTourStep(
          key: tabTutorialsKey,
          title: l10n.showcaseAppGuideTutorialsTabTitle,
          description: l10n.showcaseAppGuideTutorialsTabDesc,
        ),
        ShowcaseTourStep(
          key: interactiveReplayKey,
          title: l10n.showcaseAppGuideReplayTitle,
          description: l10n.showcaseAppGuideReplayDesc,
        ),
        ShowcaseTourStep(
          key: videoTutorialKey,
          title: l10n.showcaseAppGuideVideoTitle,
          description: l10n.showcaseAppGuideVideoDesc,
        ),
      ],
    );
  }

  static Widget buildTarget({
    required ShowcaseTourConfig config,
    required AppGuideShowcaseTargetId targetId,
    required Widget child,
    BorderRadius? borderRadius,
    VoidCallback? onNext,
    VoidCallback? onPrevious,
    bool deferNavigationUntilNextFrame = false,
  }) {
    final targetKey = keyFor(targetId);
    final index = config.steps.indexWhere((step) => step.key == targetKey);
    if (index == -1) return child;

    final step = config.steps[index];
    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: config.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: config.steps.length,
      targetBorderRadius: borderRadius,
      onNext: onNext,
      onPrevious: onPrevious,
      deferNavigationUntilNextFrame: deferNavigationUntilNextFrame,
      child: child,
    );
  }
}
