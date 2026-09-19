import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stats showcase has no cross-tab overlay transitions', () {
    final targetSource = File(
      'lib/src/core/onboarding/presentation/iam_showcase_target.dart',
    ).readAsStringSync();
    final statsShowcaseSource = File(
      'lib/src/features/stats/presentation/widgets/stats_showcase.dart',
    ).readAsStringSync();
    final statsScreenSource = File(
      'lib/src/features/stats/presentation/stats_screen.dart',
    ).readAsStringSync();

    // IamShowcaseTarget may expose its target key through a lightweight
    // KeyedSubtree so screens can perform mounted-target readiness checks.
    // Cross-mode safety is enforced by the Stats-specific assertions below.
    expect(targetSource, contains('Showcase.withWidget('));
    expect(statsShowcaseSource, isNot(contains('onNext: onNext')));
    expect(statsShowcaseSource, isNot(contains('onPrevious: onPrevious')));
    expect(statsScreenSource, isNot(contains('IndexedStack(')));
    expect(statsScreenSource, isNot(contains('Offstage(')));
  });
}
