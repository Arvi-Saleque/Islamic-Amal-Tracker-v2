import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_step.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';

import '../../../core/platform/app_platform.dart';

class RoutineShowcase {
  static final summaryKey = GlobalKey();
  static final newTimeKey = GlobalKey();
  static final nudgeKey = GlobalKey();
  static final slotHeaderKey = GlobalKey();
  static final routineAmalKey = GlobalKey();
  static final routineDhikrKey = GlobalKey();
  static final routineReadingKey = GlobalKey();
  static final routineDuaKey = GlobalKey();
  static final addTaskKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasAmal = true,
    bool hasDhikr = true,
    bool hasReading = true,
    bool hasDua = true,
  }) {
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
          key: newTimeKey,
          title: l10n.showcaseRoutineNewTimeTitle,
          description: l10n.showcaseRoutineNewTimeDesc,
        ),
        // The browser build has no reminders, so no reminder switch.
        if (hasDeviceReminders)
          ShowcaseTourStep(
            key: nudgeKey,
            title: l10n.showcaseRoutineNudgeTitle,
            description: l10n.showcaseRoutineNudgeDesc,
          ),
        ShowcaseTourStep(
          key: slotHeaderKey,
          title: l10n.showcaseRoutineSlotHeaderTitle,
          description: l10n.showcaseRoutineSlotHeaderDesc,
        ),
        if (hasAmal)
          ShowcaseTourStep(
            key: routineAmalKey,
            title: l10n.routineShowcaseAmalTitle,
            description: l10n.routineShowcaseAmalDesc,
          ),
        if (hasDhikr)
          ShowcaseTourStep(
            key: routineDhikrKey,
            title: l10n.routineShowcaseDhikrTitle,
            description: l10n.routineShowcaseDhikrDesc,
          ),
        if (hasReading)
          ShowcaseTourStep(
            key: routineReadingKey,
            title: l10n.routineShowcaseReadingTitle,
            description: l10n.routineShowcaseReadingDesc,
          ),
        if (hasDua)
          ShowcaseTourStep(
            key: routineDuaKey,
            title: l10n.routineShowcaseDuaTitle,
            description: l10n.routineShowcaseDuaDesc,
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
    required GlobalKey key,
    required Widget child,
    bool hasAmal = true,
    bool hasDhikr = true,
    bool hasReading = true,
    bool hasDua = true,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(
      context,
      hasAmal: hasAmal,
      hasDhikr: hasDhikr,
      hasReading: hasReading,
      hasDua: hasDua,
    );
    final index = tourConfig.steps.indexWhere((s) => s.key == key);
    if (index == -1) return child;
    final step = tourConfig.steps[index];

    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: tourConfig.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: tourConfig.steps.length,
      targetBorderRadius: borderRadius,
      child: child,
    );
  }
}
