import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/iam_showcase_target.dart';

/// Centralized GlobalKeys and configuration for the Prayer page showcase tour.
class PrayerShowcase {
  static final prayerTimesKey = GlobalKey();
  static final trackPrayerKey = GlobalKey();
  static final missedPrayersKey = GlobalKey();
  static final scoringInfoKey = GlobalKey();
  static final prayerSettingsKey = GlobalKey();

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool hasLocation = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.prayer,
      steps: [
        ShowcaseTourStep(
          key: prayerTimesKey,
          title: l10n.prayerShowcasePrayerTimesTitle,
          description: l10n.prayerShowcasePrayerTimesDesc,
        ),
        ShowcaseTourStep(
          key: trackPrayerKey,
          title: l10n.prayerShowcaseTrackPrayerTitle,
          description: l10n.prayerShowcaseTrackPrayerDesc,
        ),
        ShowcaseTourStep(
          key: missedPrayersKey,
          title: l10n.prayerShowcaseMissedPrayersTitle,
          description: l10n.prayerShowcaseMissedPrayersDesc,
        ),
        ShowcaseTourStep(
          key: scoringInfoKey,
          title: l10n.prayerShowcaseScoringInfoTitle,
          description: l10n.prayerShowcaseScoringInfoDesc,
        ),
        if (hasLocation)
          ShowcaseTourStep(
            key: prayerSettingsKey,
            title: l10n.prayerShowcasePrayerSettingsTitle,
            description: l10n.prayerShowcasePrayerSettingsDesc,
          ),
      ],
    );
  }

  static Widget buildTarget(
    BuildContext context, {
    required int stepIndex,
    required Widget child,
    bool hasLocation = true,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context, hasLocation: hasLocation);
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
