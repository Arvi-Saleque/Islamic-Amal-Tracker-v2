import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class DuaShowcase {
  static final GlobalKey searchKey = GlobalKey();
  static final GlobalKey libraryKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.dua,
      steps: [
        ShowcaseTourStep(
          key: searchKey,
          title: l10n.duaShowcaseSearchTitle,
          description: l10n.duaShowcaseSearchDesc,
        ),
        ShowcaseTourStep(
          key: libraryKey,
          title: l10n.duaShowcaseLibraryTitle,
          description: l10n.duaShowcaseLibraryDesc,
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

  static Widget buildSearchTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: searchKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildLibraryTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: libraryKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
