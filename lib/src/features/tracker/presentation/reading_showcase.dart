import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Reading page showcase tour.
class ReadingShowcase {
  static final readingProgressKey = GlobalKey();
  static final readingFabKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reading,
      steps: [
        ShowcaseTourStep(
          key: readingProgressKey,
          title: l10n.readingShowcaseProgressTitle,
          description: l10n.readingShowcaseProgressDesc,
        ),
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
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context);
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
  }) {
    return _buildTarget(
      context,
      key: readingProgressKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildFabTarget(BuildContext context, {required Widget child}) {
    return _buildTarget(
      context,
      key: readingFabKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }
}
