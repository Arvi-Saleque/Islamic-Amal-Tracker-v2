import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';

class KazaShowcase {
  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.kaza,
      steps: [
        ShowcaseTourStep(
          key: GlobalKey(), // Dummy key for now to compile
          title: l10n.showcaseKazaWelcomeTitle,
          description: l10n.showcaseKazaWelcomeDesc,
        ),
        ShowcaseTourStep(
          key: GlobalKey(),
          title: l10n.showcaseKazaTabsTitle,
          description: l10n.showcaseKazaTabsDesc,
        ),
        ShowcaseTourStep(
          key: GlobalKey(),
          title: l10n.showcaseKazaSummaryTitle,
          description: l10n.showcaseKazaSummaryDesc,
        ),
        ShowcaseTourStep(
          key: GlobalKey(),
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
  }) {
    return child;
  }
}
