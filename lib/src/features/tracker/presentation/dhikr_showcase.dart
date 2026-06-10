import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Dhikr page showcase tour.
class DhikrShowcase {
  static final dhikrProgressKey = GlobalKey();
  static final dhikrTasbihKey = GlobalKey();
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
        if (hasItems)
          ShowcaseTourStep(
            key: dhikrTasbihKey,
            title: l10n.dhikrShowcaseTasbihTitle,
            description: l10n.dhikrShowcaseTasbihDesc,
          ),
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
