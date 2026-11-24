import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/routine_tabs_showcase.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/dhikr_interval_showcase.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/presentation/strict_showcase.dart';

/// The tours added in 2.3.1: Routine's Goals and Time tabs, the
/// Durood/Istighfar reminders and the locks.
void main() {
  Future<BuildContext> contextIn(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox();
          },
        ),
      ),
    );
    return captured;
  }

  test('every tour keeps its own storage key', () {
    final keys = ShowcaseTourId.values.map((id) => id.storageKey).toList();
    expect(keys.toSet(), hasLength(keys.length));
  });

  testWidgets('Routine Goals and Time tours', (tester) async {
    final context = await contextIn(tester);
    expect(RoutineGoalsShowcase.config(context).steps, hasLength(3));
    expect(RoutineTimeShowcase.config(context).steps, hasLength(4));
    // The week and month views have no routine score card.
    final noScore = RoutineTimeShowcase.config(context, hasScore: false);
    expect(noScore.steps, hasLength(3));
    expect(
      noScore.steps.map((step) => step.key),
      isNot(contains(RoutineTimeShowcase.scoreKey)),
    );
  });

  testWidgets('Durood reminder tour follows what is on screen', (tester) async {
    final context = await contextIn(tester);
    final on = DhikrRemindersShowcase.config(
      context,
      enabled: true,
      android: true,
    );
    expect(on.steps, hasLength(7));
    expect(on.steps.first.key, DhikrRemindersShowcase.switchKey);
    // Off: only the switch (and the shared preview on Android).
    final off = DhikrRemindersShowcase.config(
      context,
      enabled: false,
      android: false,
    );
    expect(off.steps.map((step) => step.key), [
      DhikrRemindersShowcase.switchKey,
    ]);
  });

  testWidgets('lock tours follow each page\'s order', (tester) async {
    final context = await contextIn(tester);
    List<GlobalKey> keys(ShowcaseTourId tour) => [
      for (final step in StrictShowcase.config(context, tour).steps) step.key,
    ];
    GlobalKey k(ShowcaseTourId tour, StrictTourStep step) =>
        StrictShowcase.key(tour, step);

    // Salah and Daily limits list the apps before the difficulty.
    for (final tour in [ShowcaseTourId.salahLock, ShowcaseTourId.dailyLimits]) {
      expect(keys(tour), [
        k(tour, StrictTourStep.intro),
        k(tour, StrictTourStep.permissions),
        k(tour, StrictTourStep.when),
        k(tour, StrictTourStep.apps),
        k(tour, StrictTourStep.difficulty),
      ]);
    }
    for (final tour in [ShowcaseTourId.focusLock, ShowcaseTourId.sleepLock]) {
      expect(keys(tour), [
        k(tour, StrictTourStep.intro),
        k(tour, StrictTourStep.permissions),
        k(tour, StrictTourStep.when),
        k(tour, StrictTourStep.difficulty),
        k(tour, StrictTourStep.apps),
      ]);
    }
    // Each page has its own keys (two pages never share a target).
    expect(
      k(ShowcaseTourId.focusLock, StrictTourStep.intro),
      isNot(k(ShowcaseTourId.sleepLock, StrictTourStep.intro)),
    );
    expect(LocksHubShowcase.config(context).steps, hasLength(5));
  });
}
