import 'package:flutter/widgets.dart';

import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Home page showcase tour.
class HomeShowcase {
  static final todayPrayerKey = GlobalKey();
  static final nextBestActionKey = GlobalKey();
  static final todayProgressKey = GlobalKey();
  static final quickActionsKey = GlobalKey();

  static final ShowcaseTourConfig config = ShowcaseTourConfig(
    tourId: ShowcaseTourId.home,
    steps: [
      ShowcaseTourStep(
        key: todayPrayerKey,
        title: 'Today’s Prayer',
        description:
            'See the current prayer, next prayer time, and your prayer progress for today.',
      ),
      ShowcaseTourStep(
        key: nextBestActionKey,
        title: 'Next Best Action',
        description:
            'This card suggests what to do next based on your prayer time, reminders, and daily progress.',
      ),
      ShowcaseTourStep(
        key: todayProgressKey,
        title: 'Today’s Progress',
        description:
            'Track your daily amal, dhikr, reading, and prayer completion at a glance.',
      ),
      ShowcaseTourStep(
        key: quickActionsKey,
        title: 'Quick Actions',
        description:
            'Jump quickly to the most important tracking sections from here.',
      ),
    ],
  );

  static Widget buildTarget(
    int stepIndex,
    Widget child, {
    BorderRadius? borderRadius,
  }) {
    final step = config.steps[stepIndex - 1];
    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: config.tourId,
      title: step.title,
      description: step.description,
      stepIndex: stepIndex,
      totalSteps: config.steps.length,
      targetBorderRadius: borderRadius,
      child: child,
    );
  }
}
