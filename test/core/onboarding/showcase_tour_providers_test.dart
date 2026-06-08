import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';

void main() {
  group('showcase_tour_providers', () {
    test('pendingShowcaseReplayProvider defaults to null', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(pendingShowcaseReplayProvider);
      expect(state, isNull);
    });
  });
}
