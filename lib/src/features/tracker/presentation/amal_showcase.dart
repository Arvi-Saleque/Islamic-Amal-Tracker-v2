import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Amal page showcase tour.
class AmalShowcase {
  static final amalProgressKey = GlobalKey();
  static final amalCategoryKey = GlobalKey();
  static final amalFabKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasCategories = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.amal,
      steps: [
        ShowcaseTourStep(
          key: amalProgressKey,
          title: l10n.amalShowcaseProgressTitle,
          description: l10n.amalShowcaseProgressDesc,
        ),
        if (hasCategories)
          ShowcaseTourStep(
            key: amalCategoryKey,
            title: l10n.amalShowcaseCategoryTitle,
            description: l10n.amalShowcaseCategoryDesc,
          ),
        ShowcaseTourStep(
          key: amalFabKey,
          title: l10n.amalShowcaseFabTitle,
          description: l10n.amalShowcaseFabDesc,
        ),
      ],
    );
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    bool hasCategories = true,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context, hasCategories: hasCategories);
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
    bool hasCategories = true,
  }) {
    return _buildTarget(
      context,
      key: amalProgressKey,
      child: child,
      hasCategories: hasCategories,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildCategoryTarget(
    BuildContext context, {
    required Widget child,
    bool hasCategories = true,
  }) {
    return _buildTarget(
      context,
      key: amalCategoryKey,
      child: child,
      hasCategories: hasCategories,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildFabTarget(
    BuildContext context, {
    required Widget child,
    bool hasCategories = true,
  }) {
    return _buildTarget(
      context,
      key: amalFabKey,
      child: child,
      hasCategories: hasCategories,
      borderRadius: BorderRadius.circular(100),
    );
  }
}
