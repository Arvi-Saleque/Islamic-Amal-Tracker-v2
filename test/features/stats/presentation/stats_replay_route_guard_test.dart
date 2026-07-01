import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stats replay is not consumed from an inactive retained route', () {
    final source = File(
      'lib/src/features/stats/presentation/stats_screen.dart',
    ).readAsStringSync();

    const handler = 'Future<void> _handleShowcaseStart';
    const routeGuard = 'if (!mounted || !isRouteActive(context)) return;';
    const replayReset = 'if (_resetReplayStateIfNeeded()) return;';

    final handlerIndex = source.indexOf(handler);
    final guardIndex = source.indexOf(routeGuard, handlerIndex);
    final resetIndex = source.indexOf(replayReset, handlerIndex);

    expect(handlerIndex, greaterThanOrEqualTo(0));
    expect(guardIndex, greaterThan(handlerIndex));
    expect(resetIndex, greaterThan(guardIndex));
  });
}
