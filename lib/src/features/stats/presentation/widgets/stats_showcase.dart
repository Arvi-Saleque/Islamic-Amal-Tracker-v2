import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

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
    bool? includeOwnerStep,
  }) {
    final l10n = AppLocalizations.of(context);
    final shouldIncludeOwner =
        includeOwnerStep ?? (ownerSwitcherKey.currentContext != null);

    final steps = <ShowcaseTourStep>[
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
        key: dayDetailSheetKey,
        title: l10n.statsShowcaseDayDetailSheetTitle,
        description: l10n.statsShowcaseDayDetailSheetDesc,
      ),
      ShowcaseTourStep(
        key: insightKey,
        title: l10n.statsShowcaseInsightTitle,
        description: l10n.statsShowcaseInsightDesc,
      ),
    ];

    return ShowcaseTourConfig(tourId: ShowcaseTourId.stats, steps: steps);
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    BorderRadius? borderRadius,
    VoidCallback? onNext,
    VoidCallback? onPrevious,
    bool? includeOwnerStep,
  }) {
    final tourConfig = config(
      context,
      includeOwnerStep: includeOwnerStep ?? true,
    );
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

  static Widget buildPeriodTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: periodKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildOwnerSwitcherTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: ownerSwitcherKey,
      child: child,
      borderRadius: BorderRadius.circular(100),
    );
  }

  static Widget buildHeroTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: heroKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildComparisonTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: comparisonKey,
      child: child,
      borderRadius: BorderRadius.circular(20),
    );
  }

  static Widget buildTodayTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onNext,
  }) {
    return _buildTarget(
      context,
      key: todayKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onNext: onNext,
    );
  }

  static Widget buildWeeklyTrendTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onPrevious,
  }) {
    return _buildTarget(
      context,
      key: weeklyTrendKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onPrevious: onPrevious,
    );
  }

  static Widget buildWeeklyConsistencyTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onNext,
  }) {
    return _buildTarget(
      context,
      key: weeklyConsistencyKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onNext: onNext,
    );
  }

  static Widget buildMonthlyCalendarTarget({
    required BuildContext context,
    required Widget child,
    VoidCallback? onPrevious,
  }) {
    return _buildTarget(
      context,
      key: monthlyCalendarKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
      onPrevious: onPrevious,
    );
  }

  static Widget buildMonthlyPrayerTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: monthlyPrayerKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildDayDetailSheetTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: dayDetailSheetKey,
      child: child,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildInsightTarget({
    required BuildContext context,
    required Widget child,
  }) {
    return _buildTarget(
      context,
      key: insightKey,
      child: child,
      borderRadius: BorderRadius.circular(24),
    );
  }
}
