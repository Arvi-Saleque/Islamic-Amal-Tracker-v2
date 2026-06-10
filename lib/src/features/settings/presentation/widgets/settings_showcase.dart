import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class SettingsShowcase {
  static final GlobalKey profileKey = GlobalKey();
  static final GlobalKey appGuideKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.settings,
      steps: [
        ShowcaseTourStep(
          key: profileKey,
          title: l10n.settingsShowcaseProfileTitle,
          description: l10n.settingsShowcaseProfileDesc,
        ),
        ShowcaseTourStep(
          key: appGuideKey,
          title: l10n.settingsShowcaseAppGuideTitle,
          description: l10n.settingsShowcaseAppGuideDesc,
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

  static Widget buildProfileTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: profileKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildAppGuideTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: appGuideKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
