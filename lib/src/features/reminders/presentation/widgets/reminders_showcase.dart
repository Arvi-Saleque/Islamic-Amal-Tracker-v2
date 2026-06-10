import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class RemindersShowcase {
  static final GlobalKey timelineKey = GlobalKey();
  static final GlobalKey addKey = GlobalKey();
  static final GlobalKey tabsKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reminders,
      steps: [
        ShowcaseTourStep(
          key: timelineKey,
          title: l10n.remindersShowcaseTimelineTitle,
          description: l10n.remindersShowcaseTimelineDesc,
        ),
        ShowcaseTourStep(
          key: addKey,
          title: l10n.remindersShowcaseAddTitle,
          description: l10n.remindersShowcaseAddDesc,
        ),
        ShowcaseTourStep(
          key: tabsKey,
          title: l10n.remindersShowcaseTabsTitle,
          description: l10n.remindersShowcaseTabsDesc,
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

  static Widget buildTimelineTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: timelineKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildAddTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: addKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildTabsTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: tabsKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
