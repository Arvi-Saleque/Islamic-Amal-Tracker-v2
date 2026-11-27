import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_step.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';

class ReflectionShowcase {
  // Tab 0: Daily Reflection
  static final dateSwitcherKey = GlobalKey();
  static final dailyReflectionTabKey = GlobalKey();
  static final moodKey = GlobalKey();
  static final shortNoteKey = GlobalKey();
  static final intentionKey = GlobalKey();
  static final deeperReflectionKey = GlobalKey();

  // Tab 1: Self-Correction
  static final selfCorrectionTabKey = GlobalKey();
  static final mistakesActionKey = GlobalKey();
  static final ongoingCorrectionsKey = GlobalKey();
  static final correctionHistoryKey = GlobalKey();

  static ShowcaseTourConfig configDailyReflection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reflection,
      steps: [
        ShowcaseTourStep(
          key: dateSwitcherKey,
          title: l10n.showcaseReflectionDateSwitcherTitle,
          description: l10n.showcaseReflectionDateSwitcherDesc,
        ),
        ShowcaseTourStep(
          key: dailyReflectionTabKey,
          title: l10n.showcaseReflectionDailyTabTitle,
          description: l10n.showcaseReflectionDailyTabDesc,
        ),
        ShowcaseTourStep(
          key: moodKey,
          title: l10n.showcaseReflectionMoodTitle,
          description: l10n.showcaseReflectionMoodDesc,
        ),
        ShowcaseTourStep(
          key: shortNoteKey,
          title: l10n.showcaseReflectionShortNoteTitle,
          description: l10n.showcaseReflectionShortNoteDesc,
        ),
        ShowcaseTourStep(
          key: intentionKey,
          title: l10n.showcaseReflectionIntentionTitle,
          description: l10n.showcaseReflectionIntentionDesc,
        ),
        ShowcaseTourStep(
          key: deeperReflectionKey,
          title: l10n.showcaseReflectionDeeperTitle,
          description: l10n.showcaseReflectionDeeperDesc,
        ),
      ],
    );
  }

  static ShowcaseTourConfig configSelfCorrection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reflectionSelfCorrection,
      steps: [
        ShowcaseTourStep(
          key: selfCorrectionTabKey,
          title: l10n.showcaseReflectionSelfTabTitle,
          description: l10n.showcaseReflectionSelfTabDesc,
        ),
        ShowcaseTourStep(
          key: mistakesActionKey,
          title: l10n.showcaseReflectionMistakesTitle,
          description: l10n.showcaseReflectionMistakesDesc,
        ),
        ShowcaseTourStep(
          key: ongoingCorrectionsKey,
          title: l10n.showcaseReflectionOngoingTitle,
          description: l10n.showcaseReflectionOngoingDesc,
        ),
        ShowcaseTourStep(
          key: correctionHistoryKey,
          title: l10n.showcaseReflectionHistoryTitle,
          description: l10n.showcaseReflectionHistoryDesc,
        ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    ShowcaseTourId tourId = ShowcaseTourId.reflection,
    BorderRadius? borderRadius,
    VoidCallback? onFinish,
  }) {
    final tourConfig = tourId == ShowcaseTourId.reflectionSelfCorrection
        ? configSelfCorrection(context)
        : configDailyReflection(context);

    if (stepIndex < 1 || stepIndex > tourConfig.steps.length) return child;
    final step = tourConfig.steps[stepIndex - 1];

    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: tourConfig.tourId,
      title: step.title,
      description: step.description,
      stepIndex: stepIndex,
      totalSteps: tourConfig.steps.length,
      targetBorderRadius: borderRadius,
      onFinish: onFinish,
      child: child,
    );
  }
}
