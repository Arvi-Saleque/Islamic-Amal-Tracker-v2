import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/home_showcase.dart';

void main() {
  group('HomeShowcase Tests', () {
    test('config has expected number of steps and correct ID', () {
      final config = HomeShowcase.config;
      expect(config.tourId, equals(ShowcaseTourId.home));
      expect(config.steps.length, equals(4));

      expect(config.steps[0].title, equals('Today’s Prayer'));
      expect(config.steps[1].title, equals('Next Best Action'));
      expect(config.steps[2].title, equals('Today’s Progress'));
      expect(config.steps[3].title, equals('Quick Actions'));
    });
  });
}
