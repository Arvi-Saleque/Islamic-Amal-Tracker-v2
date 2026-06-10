import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class StatsShowcase {
  static final GlobalKey periodKey = GlobalKey();
  static final GlobalKey heroKey = GlobalKey();
  static final GlobalKey insightKey = GlobalKey();
  static final GlobalKey todayKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.stats,
      steps: [
        ShowcaseTourStep(
          key: periodKey,
          title: l10n.statsShowcasePeriodTitle,
          description: l10n.statsShowcasePeriodDesc,
        ),
        ShowcaseTourStep(
          key: todayKey,
          title: l10n.statsShowcaseTodayTitle,
          description: l10n.statsShowcaseTodayDesc,
        ),
        ShowcaseTourStep(
          key: heroKey,
          title: l10n.statsShowcaseHeroTitle,
          description: l10n.statsShowcaseHeroDesc,
        ),
        ShowcaseTourStep(
          key: insightKey,
          title: l10n.statsShowcaseInsightTitle,
          description: l10n.statsShowcaseInsightDesc,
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

  static Widget buildPeriodTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: periodKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildHeroTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: heroKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildInsightTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: insightKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildTodayTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: todayKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
