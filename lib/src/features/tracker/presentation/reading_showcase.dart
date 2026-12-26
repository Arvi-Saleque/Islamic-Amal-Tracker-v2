import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';
import '../../../core/platform/app_platform.dart';

/// Centralized GlobalKeys and configuration for the Reading page showcase tour.
class ReadingShowcase {
  static final readingProgressKey = GlobalKey();
  static final presetReadingsKey = GlobalKey();
  static final initialReadingProgressKey = GlobalKey();
  static final readingRoutineLinkedKey = GlobalKey();
  static final readingSilentRemindersKey = GlobalKey();
  static final readingFabKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasItems = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reading,
      steps: [
        ShowcaseTourStep(
          key: readingProgressKey,
          title: l10n.readingShowcaseProgressTitle,
          description: l10n.readingShowcaseProgressDesc,
        ),
        if (hasItems) ...[
          ShowcaseTourStep(
            key: presetReadingsKey,
            title: l10n.readingShowcasePresetReadingsTitle,
            description: l10n.readingShowcasePresetReadingsDesc,
          ),
          ShowcaseTourStep(
            key: initialReadingProgressKey,
            title: l10n.readingShowcaseInitialProgressTitle,
            description: l10n.readingShowcaseInitialProgressDesc,
          ),
          ShowcaseTourStep(
            key: readingRoutineLinkedKey,
            title: l10n.readingShowcaseRoutineLinkedTitle,
            description: l10n.readingShowcaseRoutineLinkedDesc,
          ),
          // About reminders, which the browser build lacks.
          if (hasDeviceReminders)
            ShowcaseTourStep(
              key: readingSilentRemindersKey,
              title: l10n.readingShowcaseSilentRemindersTitle,
              description: l10n.readingShowcaseSilentRemindersDesc,
            ),
        ],
        ShowcaseTourStep(
          key: readingFabKey,
          title: l10n.readingShowcaseFabTitle,
          description: l10n.readingShowcaseFabDesc,
        ),
      ],
    );
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    bool hasItems = true,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context, hasItems: hasItems);
    final index = tourConfig.steps.indexWhere((s) => s.key == key);
    if (index == -1) return child; // Failsafe if key is filtered out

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

  static Widget buildProgressTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: readingProgressKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildPresetReadingsTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: presetReadingsKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildInitialProgressTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: initialReadingProgressKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildRoutineLinkedTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: readingRoutineLinkedKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildSilentRemindersTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: readingSilentRemindersKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildFabTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: readingFabKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(100),
    );
  }
}
