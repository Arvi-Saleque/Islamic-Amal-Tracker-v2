import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Home page showcase tour.
class HomeShowcase {
  static final todayPrayerKey = GlobalKey();
  static final nextBestActionKey = GlobalKey();
  static final todayProgressKey = GlobalKey();
  static final quickActionsKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.home,
      steps: [
        ShowcaseTourStep(
          key: todayPrayerKey,
          title: l10n.homeShowcaseTodayPrayerTitle,
          description: l10n.homeShowcaseTodayPrayerDescription,
        ),
        ShowcaseTourStep(
          key: nextBestActionKey,
          title: l10n.homeShowcaseNextBestActionTitle,
          description: l10n.homeShowcaseNextBestActionDescription,
        ),
        ShowcaseTourStep(
          key: todayProgressKey,
          title: l10n.homeShowcaseTodayProgressTitle,
          description: l10n.homeShowcaseTodayProgressDescription,
        ),
        ShowcaseTourStep(
          key: quickActionsKey,
          title: l10n.homeShowcaseQuickActionsTitle,
          description: l10n.homeShowcaseQuickActionsDescription,
        ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context);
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
