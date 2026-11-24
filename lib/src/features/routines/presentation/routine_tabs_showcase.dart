import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';

/// The tour of the Routine page's Goals tab (2.3.1).
abstract final class RoutineGoalsShowcase {
  static final tabsKey = GlobalKey();
  static final focusKey = GlobalKey();
  static final actionsKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.routineGoals,
      steps: [
        ShowcaseTourStep(
          key: tabsKey,
          title: l10n.showcaseGoalsTabsTitle,
          description: l10n.showcaseGoalsTabsDesc,
        ),
        ShowcaseTourStep(
          key: focusKey,
          title: l10n.showcaseGoalsFocusTitle,
          description: l10n.showcaseGoalsFocusDesc,
        ),
        ShowcaseTourStep(
          key: actionsKey,
          title: l10n.showcaseGoalsActionsTitle,
          description: l10n.showcaseGoalsActionsDesc,
        ),
      ],
    );
  }
}

/// The tour of the Routine page's Time tab (2.3.1). [hasScore]: the
/// routine score card shows (the Day view).
abstract final class RoutineTimeShowcase {
  static final periodKey = GlobalKey();
  static final tilesKey = GlobalKey();
  static final scoreKey = GlobalKey();
  static final categoriesKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasScore = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.routineTime,
      steps: [
        ShowcaseTourStep(
          key: periodKey,
          title: l10n.showcaseTimePeriodTitle,
          description: l10n.showcaseTimePeriodDesc,
        ),
        ShowcaseTourStep(
          key: tilesKey,
          title: l10n.showcaseTimeTilesTitle,
          description: l10n.showcaseTimeTilesDesc,
        ),
        if (hasScore)
          ShowcaseTourStep(
            key: scoreKey,
            title: l10n.showcaseTimeScoreTitle,
            description: l10n.showcaseTimeScoreDesc,
          ),
        ShowcaseTourStep(
          key: categoriesKey,
          title: l10n.showcaseTimeCategoriesTitle,
          description: l10n.showcaseTimeCategoriesDesc,
        ),
      ],
    );
  }
}
