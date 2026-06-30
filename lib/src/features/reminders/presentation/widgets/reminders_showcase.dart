import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class RemindersShowcase {
  static final GlobalKey tabsKey = GlobalKey();
  static final GlobalKey timelineKey = GlobalKey();
  static final GlobalKey presetsKey = GlobalKey();
  static final GlobalKey coreRemindersKey = GlobalKey();
  static final GlobalKey strongAlarmKey = GlobalKey();
  static final GlobalKey customReminderKey = GlobalKey();
  static final GlobalKey permissionsKey = GlobalKey();
  static final GlobalKey testDeliveryKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.reminders,
      steps: [
        ShowcaseTourStep(
          key: tabsKey,
          title: l10n.remindersShowcaseTabsTitle,
          description: l10n.remindersShowcaseTabsDesc,
        ),
        ShowcaseTourStep(
          key: timelineKey,
          title: l10n.remindersShowcaseTimelineTitle,
          description: l10n.remindersShowcaseTimelineDesc,
        ),
        ShowcaseTourStep(
          key: presetsKey,
          title: l10n.remindersShowcasePresetsTitle,
          description: l10n.remindersShowcasePresetsDesc,
        ),
        ShowcaseTourStep(
          key: coreRemindersKey,
          title: l10n.remindersShowcaseCoreTitle,
          description: l10n.remindersShowcaseCoreDesc,
        ),
        ShowcaseTourStep(
          key: strongAlarmKey,
          title: l10n.remindersShowcaseStrongAlarmTitle,
          description: l10n.remindersShowcaseStrongAlarmDesc,
        ),
        ShowcaseTourStep(
          key: customReminderKey,
          title: l10n.remindersShowcaseCustomTitle,
          description: l10n.remindersShowcaseCustomDesc,
        ),
        ShowcaseTourStep(
          key: permissionsKey,
          title: l10n.remindersShowcasePermissionsTitle,
          description: l10n.remindersShowcasePermissionsDesc,
        ),
        ShowcaseTourStep(
          key: testDeliveryKey,
          title: l10n.remindersShowcaseTestTitle,
          description: l10n.remindersShowcaseTestDesc,
        ),
      ],
    );
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    BorderRadius? borderRadius,
    VoidCallback? onNext,
    VoidCallback? onPrevious,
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
      onNext: onNext,
      onPrevious: onPrevious,
      child: child,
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

  static Widget buildTimelineTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onNext,
  }) {
    return _buildTarget(
      context,
      key: timelineKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onNext: onNext,
    );
  }

  static Widget buildPresetsTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onPrevious,
  }) {
    return _buildTarget(
      context,
      key: presetsKey,
      child: child,
      borderRadius: BorderRadius.circular(16),
      onPrevious: onPrevious,
    );
  }

  static Widget buildCoreRemindersTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: coreRemindersKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildStrongAlarmTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: strongAlarmKey,
      child: child,
      borderRadius: BorderRadius.circular(20),
    );
  }

  static Widget buildCustomReminderTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onNext,
  }) {
    return _buildTarget(
      context,
      key: customReminderKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
      onNext: onNext,
    );
  }

  static Widget buildPermissionsTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onPrevious,
  }) {
    return _buildTarget(
      context,
      key: permissionsKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onPrevious: onPrevious,
    );
  }

  static Widget buildTestDeliveryTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: testDeliveryKey,
      child: child,
      borderRadius: BorderRadius.circular(16),
    );
  }
}
