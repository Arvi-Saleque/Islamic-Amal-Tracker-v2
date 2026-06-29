import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_step.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';

class RoutineShowcase {
  static final summaryKey = GlobalKey();
  static final slotSelectorKey = GlobalKey();
  static final slotHeaderKey = GlobalKey();
  static final taskListKey = GlobalKey();
  static final addTaskKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.routine,
      steps: [
        ShowcaseTourStep(
          key: summaryKey,
          title: l10n.showcaseRoutineSummaryTitle,
          description: l10n.showcaseRoutineSummaryDesc,
        ),
        ShowcaseTourStep(
          key: slotSelectorKey,
          title: l10n.showcaseRoutineSlotSelectorTitle,
          description: l10n.showcaseRoutineSlotSelectorDesc,
        ),
        ShowcaseTourStep(
          key: slotHeaderKey,
          title: l10n.showcaseRoutineSlotHeaderTitle,
          description: l10n.showcaseRoutineSlotHeaderDesc,
        ),
        ShowcaseTourStep(
          key: taskListKey,
          title: l10n.showcaseRoutineTaskListTitle,
          description: l10n.showcaseRoutineTaskListDesc,
        ),
        ShowcaseTourStep(
          key: addTaskKey,
          title: l10n.showcaseRoutineAddTaskTitle,
          description: l10n.showcaseRoutineAddTaskDesc,
        ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    ShowcaseTourId tourId = ShowcaseTourId.routine,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context);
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
      child: child,
    );
  }
}
