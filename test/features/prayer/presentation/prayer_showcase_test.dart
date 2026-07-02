import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/prayer_showcase.dart';

void main() {
  group('PrayerShowcase Tests', () {
    testWidgets('config has expected number of steps and correct ID', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = PrayerShowcase.config(testContext);
      expect(config.tourId, equals(ShowcaseTourId.prayer));
      expect(config.steps.length, equals(5));

      expect(config.steps[0].title, equals('Prayer Times'));
      expect(config.steps[1].title, equals('Track Prayer'));
      expect(config.steps[2].title, equals('Missed Prayers'));
      expect(config.steps[3].title, equals('Scoring System'));
      expect(config.steps[4].title, equals('Prayer Settings'));
    });
  });
}
