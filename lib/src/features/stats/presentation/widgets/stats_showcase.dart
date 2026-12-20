import 'package:flutter/widgets.dart';
import 'package:showcaseview/showcaseview.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

enum StatsShowcaseTab { today, week, month }

class StatsShowcase {
  static final GlobalKey periodKey = GlobalKey();
  static final GlobalKey ownerSwitcherKey = GlobalKey();
  static final GlobalKey heroKey = GlobalKey();
  static final GlobalKey comparisonKey = GlobalKey();
  static final GlobalKey todayKey = GlobalKey();
  static final GlobalKey weeklyTrendKey = GlobalKey();
  static final GlobalKey weeklyConsistencyKey = GlobalKey();
  static final GlobalKey monthlyCalendarKey = GlobalKey();
  static final GlobalKey monthlyPrayerKey = GlobalKey();
  static final GlobalKey dayDetailSheetKey = GlobalKey();
  static final GlobalKey insightKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    required StatsShowcaseTab tab,
    bool? includeOwnerStep,
  }) {
    final l10n = AppLocalizations.of(context);
    final shouldIncludeOwner =
        includeOwnerStep ?? (ownerSwitcherKey.currentContext != null);

    final steps = switch (tab) {
      StatsShowcaseTab.today => <ShowcaseTourStep>[
        ShowcaseTourStep(
          key: periodKey,
          title: l10n.statsShowcasePeriodTitle,
          description: l10n.statsShowcasePeriodDesc,
        ),
        if (shouldIncludeOwner)
          ShowcaseTourStep(
            key: ownerSwitcherKey,
            title: l10n.statsShowcaseOwnerTitle,
            description: l10n.statsShowcaseOwnerDesc,
          ),
        ShowcaseTourStep(
          key: dayDetailSheetKey,
          title: l10n.statsShowcaseDayDetailSheetTitle,
          description: l10n.statsShowcaseDayDetailSheetDesc,
        ),
        ShowcaseTourStep(
          key: heroKey,
          title: l10n.statsShowcaseHeroTitle,
          description: l10n.statsShowcaseHeroDesc,
        ),
        ShowcaseTourStep(
          key: comparisonKey,
          title: l10n.statsShowcaseComparisonTitle,
          description: l10n.statsShowcaseComparisonDesc,
        ),
        ShowcaseTourStep(
          key: todayKey,
          title: l10n.statsShowcaseTodayTitle,
          description: l10n.statsShowcaseTodayDesc,
        ),
        ShowcaseTourStep(
          key: insightKey,
          title: l10n.statsShowcaseInsightTitle,
          description: l10n.statsShowcaseInsightDesc,
        ),
      ],
      StatsShowcaseTab.week => <ShowcaseTourStep>[
        ShowcaseTourStep(
          key: periodKey,
          title: l10n.statsShowcasePeriodTitle,
          description: l10n.statsShowcasePeriodDesc,
        ),
        if (shouldIncludeOwner)
          ShowcaseTourStep(
            key: ownerSwitcherKey,
            title: l10n.statsShowcaseOwnerTitle,
            description: l10n.statsShowcaseOwnerDesc,
          ),
        ShowcaseTourStep(
          key: dayDetailSheetKey,
          title: l10n.statsShowcaseDayDetailSheetTitle,
          description: l10n.statsShowcaseDayDetailSheetDesc,
        ),
        ShowcaseTourStep(
          key: weeklyTrendKey,
          title: l10n.statsShowcaseWeeklyTrendTitle,
          description: l10n.statsShowcaseWeeklyTrendDesc,
        ),
        ShowcaseTourStep(
          key: weeklyConsistencyKey,
          title: l10n.statsShowcaseWeeklyConsistencyTitle,
          description: l10n.statsShowcaseWeeklyConsistencyDesc,
        ),
        ShowcaseTourStep(
          key: insightKey,
          title: l10n.statsShowcaseInsightTitle,
          description: l10n.statsShowcaseInsightDesc,
        ),
      ],
      StatsShowcaseTab.month => <ShowcaseTourStep>[
        ShowcaseTourStep(
          key: periodKey,
          title: l10n.statsShowcasePeriodTitle,
          description: l10n.statsShowcasePeriodDesc,
        ),
        if (shouldIncludeOwner)
          ShowcaseTourStep(
            key: ownerSwitcherKey,
            title: l10n.statsShowcaseOwnerTitle,
            description: l10n.statsShowcaseOwnerDesc,
          ),
        ShowcaseTourStep(
          key: dayDetailSheetKey,
          title: l10n.statsShowcaseDayDetailSheetTitle,
          description: l10n.statsShowcaseDayDetailSheetDesc,
        ),
        ShowcaseTourStep(
          key: heroKey,
          title: l10n.statsShowcaseHeroTitle,
          description: l10n.statsShowcaseHeroDesc,
        ),
        ShowcaseTourStep(
          key: monthlyCalendarKey,
          title: l10n.statsShowcaseMonthlyCalendarTitle,
          description: l10n.statsShowcaseMonthlyCalendarDesc,
        ),
        ShowcaseTourStep(
          key: monthlyPrayerKey,
          title: l10n.statsShowcaseMonthlyPrayerTitle,
          description: l10n.statsShowcaseMonthlyPrayerDesc,
        ),
        ShowcaseTourStep(
          key: insightKey,
          title: l10n.statsShowcaseInsightTitle,
          description: l10n.statsShowcaseInsightDesc,
        ),
      ],
    };

    return ShowcaseTourConfig(tourId: ShowcaseTourId.stats, steps: steps);
  }

  static Widget _buildTarget(
    BuildContext context, {
    required StatsShowcaseTab tab,
    required GlobalKey key,
    required Widget child,
    BorderRadius? borderRadius,
    TooltipPosition? tooltipPosition,
    double scrollAlignment = 0.5,
    required bool includeOwnerStep,
  }) {
    // A second copy of these cards (a friend's stats) must not reuse the
    // tour's GlobalKeys while the Stats page is still alive.
    if (context.dependOnInheritedWidgetOfExactType<StatsShowcaseOff>() !=
        null) {
      return child;
    }
    final tourConfig = config(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
    );
    final index = tourConfig.steps.indexWhere((step) => step.key == key);
    if (index == -1) return child;

    final step = tourConfig.steps[index];
    final isLastStep = index == tourConfig.steps.length - 1;

    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: tourConfig.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: tourConfig.steps.length,
      targetBorderRadius: borderRadius,
      tooltipPosition: tooltipPosition,
      scrollAlignment: scrollAlignment,
      // Today and Week are independent tab guides. Keep the overall Stats
      // guide incomplete until the Month guide finishes, so opening the next
      // tab can auto-start its own targets. Skip still dismisses all Stats help.
      markCompletedOnFinish: isLastStep && tab == StatsShowcaseTab.month,
      child: child,
    );
  }

  static Widget buildPeriodTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: periodKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildOwnerSwitcherTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: ownerSwitcherKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildHeroTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: heroKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildComparisonTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: comparisonKey,
      child: child,
      borderRadius: BorderRadius.circular(20),
    );
  }

  static Widget buildTodayTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: todayKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildWeeklyTrendTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: weeklyTrendKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      tooltipPosition: TooltipPosition.top,
      scrollAlignment: 0.72,
    );
  }

  static Widget buildWeeklyConsistencyTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: weeklyConsistencyKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildMonthlyCalendarTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: monthlyCalendarKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      tooltipPosition: TooltipPosition.bottom,
      scrollAlignment: 0.08,
    );
  }

  static Widget buildMonthlyPrayerTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: monthlyPrayerKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildDayDetailSheetTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: dayDetailSheetKey,
      child: child,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildInsightTarget({
    required BuildContext context,
    required StatsShowcaseTab tab,
    required bool includeOwnerStep,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      tab: tab,
      includeOwnerStep: includeOwnerStep,
      key: insightKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}

/// Turns the Stats guide's targets off below it: for [FriendStatsScreen],
/// which shows the same cards next to a live Stats page.
class StatsShowcaseOff extends InheritedWidget {
  const StatsShowcaseOff({required super.child, super.key});

  @override
  bool updateShouldNotify(StatsShowcaseOff oldWidget) => false;
}
