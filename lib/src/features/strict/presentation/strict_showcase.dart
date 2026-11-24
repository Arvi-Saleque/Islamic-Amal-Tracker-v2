import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';

/// The parts every lock page has, each a step of its tour (2.3.1).
enum StrictTourStep { intro, permissions, when, difficulty, apps }

/// The tours of the four lock pages (Salah, Focus, Sleep, Daily limits):
/// what the lock does, its permissions, when it locks, which apps, and
/// how hard it is to open in a pinch. Steps follow each page's order.
abstract final class StrictShowcase {
  static final _keys = <ShowcaseTourId, Map<StrictTourStep, GlobalKey>>{};

  static GlobalKey key(ShowcaseTourId tour, StrictTourStep step) =>
      (_keys[tour] ??= {})[step] ??= GlobalKey();

  static ShowcaseTourConfig config(BuildContext context, ShowcaseTourId tour) {
    final l10n = AppLocalizations.of(context);
    final (introTitle, introDesc, whenTitle, whenDesc, order) = switch (tour) {
      ShowcaseTourId.salahLock => (
        l10n.salahLockTitle,
        l10n.showcaseSalahLockIntroDesc,
        l10n.salahLockPrayersTitle,
        l10n.showcaseSalahLockWhenDesc,
        _appsBeforeDifficulty,
      ),
      ShowcaseTourId.sleepLock => (
        l10n.sleepLockTitle,
        l10n.showcaseSleepLockIntroDesc,
        l10n.focusLockWhenTitle,
        l10n.showcaseSleepLockWhenDesc,
        _difficultyBeforeApps,
      ),
      ShowcaseTourId.dailyLimits => (
        l10n.dailyLimitTitle,
        l10n.showcaseDailyLimitIntroDesc,
        l10n.dailyLimitTotalTitle,
        l10n.showcaseDailyLimitTotalDesc,
        _appsBeforeDifficulty,
      ),
      _ => (
        l10n.focusLockTitle,
        l10n.showcaseFocusLockIntroDesc,
        l10n.focusLockWhenTitle,
        l10n.showcaseFocusLockWhenDesc,
        _difficultyBeforeApps,
      ),
    };
    final daily = tour == ShowcaseTourId.dailyLimits;
    ShowcaseTourStep stepOf(StrictTourStep step) => switch (step) {
      StrictTourStep.intro => ShowcaseTourStep(
        key: key(tour, step),
        title: introTitle,
        description: introDesc,
      ),
      StrictTourStep.permissions => ShowcaseTourStep(
        key: key(tour, step),
        title: l10n.settingsLocksPermissionsTitle,
        description: l10n.showcaseStrictPermissionsDesc,
      ),
      StrictTourStep.when => ShowcaseTourStep(
        key: key(tour, step),
        title: whenTitle,
        description: whenDesc,
      ),
      StrictTourStep.difficulty => ShowcaseTourStep(
        key: key(tour, step),
        title: l10n.focusLockDifficultyTitle,
        description: l10n.showcaseStrictDifficultyDesc,
      ),
      StrictTourStep.apps => ShowcaseTourStep(
        key: key(tour, step),
        title: daily ? l10n.dailyLimitAppsTitle : l10n.salahLockAppsTitle,
        description: daily
            ? l10n.showcaseDailyLimitAppsDesc
            : l10n.showcaseStrictAppsDesc,
      ),
    };
    return ShowcaseTourConfig(
      tourId: tour,
      steps: [for (final step in order) stepOf(step)],
    );
  }

  static const _appsBeforeDifficulty = [
    StrictTourStep.intro,
    StrictTourStep.permissions,
    StrictTourStep.when,
    StrictTourStep.apps,
    StrictTourStep.difficulty,
  ];

  static const _difficultyBeforeApps = [
    StrictTourStep.intro,
    StrictTourStep.permissions,
    StrictTourStep.when,
    StrictTourStep.difficulty,
    StrictTourStep.apps,
  ];

  /// [child] as [step] of [tour]'s tour.
  static Widget target(
    BuildContext context,
    ShowcaseTourId tour,
    StrictTourStep step,
    Widget child,
  ) => showcaseStepTarget(
    config: config(context, tour),
    key: key(tour, step),
    child: child,
  );
}

/// The tour of "মনোযোগ ও লক" (2.3.1): the four locks, then the
/// permissions they need.
abstract final class LocksHubShowcase {
  static final salahKey = GlobalKey();
  static final focusKey = GlobalKey();
  static final sleepKey = GlobalKey();
  static final dailyKey = GlobalKey();
  static final permissionsKey = GlobalKey();

  static ShowcaseTourConfig config(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.locks,
      steps: [
        ShowcaseTourStep(
          key: salahKey,
          title: l10n.salahLockTitle,
          description: l10n.showcaseLocksSalahDesc,
        ),
        ShowcaseTourStep(
          key: focusKey,
          title: l10n.focusLockTitle,
          description: l10n.showcaseLocksFocusDesc,
        ),
        ShowcaseTourStep(
          key: sleepKey,
          title: l10n.sleepLockTitle,
          description: l10n.showcaseLocksSleepDesc,
        ),
        ShowcaseTourStep(
          key: dailyKey,
          title: l10n.dailyLimitTitle,
          description: l10n.showcaseLocksDailyDesc,
        ),
        ShowcaseTourStep(
          key: permissionsKey,
          title: l10n.settingsLocksPermissionsTitle,
          description: l10n.showcaseLocksPermissionsDesc,
        ),
      ],
    );
  }
}
