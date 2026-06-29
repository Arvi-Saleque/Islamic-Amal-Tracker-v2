import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

class KazaShowcase {
  static final welcomeKey = GlobalKey();
  static final recentTabKey = GlobalKey();
  static final lifetimeTabKey = GlobalKey();
  static final summaryKey = GlobalKey();
  static final calendarKey = GlobalKey();
  static final dailyDetailsKey = GlobalKey();
  static final lifetimeEditKey = GlobalKey();

  static final monthlySummaryKey = GlobalKey();

  static final lifetimeStatsKey = GlobalKey();
  static final lifetimeListKey = GlobalKey();

  static final monthlyProgressKey = GlobalKey();
  static final monthlyBreakdownKey = GlobalKey();
  static final monthlyInsightsKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.kaza,
      steps: [
        ShowcaseTourStep(
          key: welcomeKey,
          title: l10n.showcaseKazaWelcomeTitle,
          description: l10n.showcaseKazaWelcomeDesc,
        ),
        ShowcaseTourStep(
          key: recentTabKey,
          title: l10n.showcaseKazaRecentTabTitle,
          description: l10n.showcaseKazaRecentTabDesc,
        ),
        ShowcaseTourStep(
          key: lifetimeTabKey,
          title: l10n.showcaseKazaLifetimeTitle,
          description: l10n.showcaseKazaLifetimeDesc,
        ),
        ShowcaseTourStep(
          key: summaryKey,
          title: l10n.showcaseKazaSummaryTitle,
          description: l10n.showcaseKazaSummaryDesc,
        ),
        ShowcaseTourStep(
          key: calendarKey,
          title: l10n.showcaseKazaCalendarTitle,
          description: l10n.showcaseKazaCalendarDesc,
        ),
        ShowcaseTourStep(
          key: dailyDetailsKey,
          title: l10n.showcaseKazaDayDetailsTitle,
          description: l10n.showcaseKazaDayDetailsDesc,
        ),
      ],
    );
  }

  static ShowcaseTourConfig configLifetime(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.kazaLifetime,
      steps: [
        ShowcaseTourStep(
          key: lifetimeEditKey,
          title: l10n.showcaseKazaLifetimeEditTitle,
          description: l10n.showcaseKazaLifetimeEditDesc,
        ),
        ShowcaseTourStep(
          key: lifetimeStatsKey,
          title: l10n.showcaseKazaLifetimeStatsTitle,
          description: l10n.showcaseKazaLifetimeStatsDesc,
        ),
        ShowcaseTourStep(
          key: lifetimeListKey,
          title: l10n.showcaseKazaLifetimeListTitle,
          description: l10n.showcaseKazaLifetimeListDesc,
        ),
      ],
    );
  }

  static ShowcaseTourConfig configMonthly(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.kazaMonthlySummary,
      steps: [
        ShowcaseTourStep(
          key: monthlySummaryKey,
          title: l10n.showcaseKazaMonthlySummaryTitle,
          description: l10n.showcaseKazaMonthlySummaryDesc,
        ),
        ShowcaseTourStep(
          key: monthlyProgressKey,
          title: l10n.showcaseKazaMonthlyProgressTitle,
          description: l10n.showcaseKazaMonthlyProgressDesc,
        ),
        ShowcaseTourStep(
          key: monthlyBreakdownKey,
          title: l10n.showcaseKazaMonthlyBreakdownTitle,
          description: l10n.showcaseKazaMonthlyBreakdownDesc,
        ),
        ShowcaseTourStep(
          key: monthlyInsightsKey,
          title: l10n.showcaseKazaMonthlyInsightsTitle,
          description: l10n.showcaseKazaMonthlyInsightsDesc,
        ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    ShowcaseTourId tourId = ShowcaseTourId.kaza,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = tourId == ShowcaseTourId.kazaLifetime
        ? configLifetime(context)
        : tourId == ShowcaseTourId.kazaMonthlySummary
            ? configMonthly(context)
            : config(context);
    // Safety check for out-of-bounds
    if (stepIndex < 1 || stepIndex > tourConfig.steps.length) return child;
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
