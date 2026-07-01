import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'explicit Stats replay clears the local tab guard before state checks',
    () {
      final source = File(
        'lib/src/features/stats/presentation/stats_screen.dart',
      ).readAsStringSync();

      const replayGuard =
          'if (ref.read(pendingShowcaseReplayProvider) != '
          'ShowcaseTourId.stats)';

      final guardIndex = source.indexOf(replayGuard);
      final clearIndex = source.indexOf(
        '_startedShowcaseTabs.clear();',
        guardIndex,
      );
      final stateCheckIndex = source.indexOf(
        'final today = AppDateUtils.dateOnly',
        guardIndex,
      );

      expect(guardIndex, greaterThanOrEqualTo(0));
      expect(clearIndex, greaterThan(guardIndex));
      expect(stateCheckIndex, greaterThan(clearIndex));
    },
  );
}
