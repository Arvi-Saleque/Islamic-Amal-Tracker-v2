import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';
import '../../../core/platform/app_platform.dart';

/// Centralized GlobalKeys and configuration for the Dhikr page showcase tour.
class DhikrShowcase {
  static final dhikrProgressKey = GlobalKey();
  static final dhikrTasbihKey = GlobalKey();
  static final presetDhikrsKey = GlobalKey();
  static final initialDhikrProgressKey = GlobalKey();
  static final dhikrRoutineLinkedKey = GlobalKey();
  static final dhikrSilentRemindersKey = GlobalKey();
  static final dhikrFabKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasItems = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.dhikr,
      steps: [
        ShowcaseTourStep(
          key: dhikrProgressKey,
          title: l10n.dhikrShowcaseProgressTitle,
          description: l10n.dhikrShowcaseProgressDesc,
        ),
        if (hasItems) ...[
          ShowcaseTourStep(
            key: dhikrTasbihKey,
            title: l10n.dhikrShowcaseTasbihTitle,
            description: l10n.dhikrShowcaseTasbihDesc,
          ),
          ShowcaseTourStep(
            key: presetDhikrsKey,
            title: l10n.dhikrShowcasePresetDhikrsTitle,
            description: l10n.dhikrShowcasePresetDhikrsDesc,
          ),
          ShowcaseTourStep(
            key: initialDhikrProgressKey,
            title: l10n.dhikrShowcaseInitialProgressTitle,
            description: l10n.dhikrShowcaseInitialProgressDesc,
          ),
          ShowcaseTourStep(
            key: dhikrRoutineLinkedKey,
            title: l10n.dhikrShowcaseRoutineLinkedTitle,
            description: l10n.dhikrShowcaseRoutineLinkedDesc,
          ),
          // About reminders, which the browser build lacks.
          if (hasDeviceReminders)
            ShowcaseTourStep(
              key: dhikrSilentRemindersKey,
              title: l10n.dhikrShowcaseSilentRemindersTitle,
              description: l10n.dhikrShowcaseSilentRemindersDesc,
            ),
        ],
        ShowcaseTourStep(
          key: dhikrFabKey,
          title: l10n.dhikrShowcaseFabTitle,
          description: l10n.dhikrShowcaseFabDesc,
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
      key: dhikrProgressKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildTasbihTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: dhikrTasbihKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildPresetDhikrsTarget(
    BuildContext context, {
    required Widget child,
    bool hasItems = true,
  }) {
    return _buildTarget(
      context,
      key: presetDhikrsKey,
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
      key: initialDhikrProgressKey,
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
      key: dhikrRoutineLinkedKey,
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
      key: dhikrSilentRemindersKey,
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
      key: dhikrFabKey,
      child: child,
      hasItems: hasItems,
      borderRadius: BorderRadius.circular(100),
    );
  }
}
