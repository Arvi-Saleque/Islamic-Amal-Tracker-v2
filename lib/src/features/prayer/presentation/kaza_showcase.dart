import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';

class KazaShowcase {
  static const String featureKey = 'kaza';

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ShowcaseTourConfig(
      featureKey: featureKey,
      steps: [
        ShowcaseStepConfig(
          index: 0, // Welcome
          title: l10n.showcaseKazaWelcomeTitle,
          description: l10n.showcaseKazaWelcomeDesc,
        ),
        ShowcaseStepConfig(
          index: 1, // Tabs
          title: l10n.showcaseKazaTabsTitle,
          description: l10n.showcaseKazaTabsDesc,
        ),
        ShowcaseStepConfig(
          index: 2, // Summary
          title: l10n.showcaseKazaSummaryTitle,
          description: l10n.showcaseKazaSummaryDesc,
        ),
        ShowcaseStepConfig(
          index: 3, // Calendar
          title: l10n.showcaseKazaCalendarTitle,
          description: l10n.showcaseKazaCalendarDesc,
        ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    TooltipPosition tooltipPosition = TooltipPosition.bottom,
  }) {
    return ShowcaseTourConfig.buildFeatureTarget(
      context: context,
      featureKey: featureKey,
      stepIndex: stepIndex,
      config: config(context),
      tooltipPosition: tooltipPosition,
      child: child,
    );
  }
}
