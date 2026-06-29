import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/local_showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/app_guide/application/app_guide_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/app_guide/presentation/app_guide_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/app_guide/presentation/app_guide_showcase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestShowcaseTourController extends ShowcaseTourController {
  TestShowcaseTourController(ShowcaseTourStorage storage)
      : super(storage: storage, enableAutoStart: true);

  int startTourIfNeededCount = 0;
  int startTourCount = 0;
  bool? allKeysMountedAtAutoStart;
  ShowcaseTourConfig? lastAutoStartConfig;

  @override
  Future<void> startTourIfNeeded(
    BuildContext context,
    ShowcaseTourConfig config,
  ) async {
    startTourIfNeededCount++;
    lastAutoStartConfig = config;
    allKeysMountedAtAutoStart = config.steps.every(
      (step) => step.key.currentContext != null,
    );
  }

  @override
  Future<void> startTour(
    BuildContext context,
    ShowcaseTourConfig config, {
    bool force = false,
  }) async {
    startTourCount++;
  }
}

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  group('AppGuideShowcase configuration', () {
    testWidgets('English configuration has exact 6 steps', (tester) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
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

      final config = AppGuideShowcase.config(testContext);

      expect(config.tourId, ShowcaseTourId.appGuide);
      expect(config.steps.length, 6);
      expect(config.steps.map((s) => s.key), [
        AppGuideShowcase.tabFeatureGuideKey,
        AppGuideShowcase.searchBarKey,
        AppGuideShowcase.progressSummaryKey,
        AppGuideShowcase.tabTutorialsKey,
        AppGuideShowcase.interactiveReplayKey,
        AppGuideShowcase.videoTutorialKey,
      ]);
      expect(config.steps.map((s) => s.title), [
        'Feature Guides Tab',
        'Search Feature Guides',
        'Viewed Features Progress',
        'Tutorials Tab',
        'Replay Interactive Tour',
        'Video Tutorials Section',
      ]);
    });

    testWidgets('Bengali configuration text is correct', (tester) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('bn'),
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

      final config = AppGuideShowcase.config(testContext);
      expect(config.steps[0].title, 'ফিচার গাইড ট্যাব');
      expect(config.steps[1].title, 'সার্চ');
      expect(config.steps[2].title, 'দেখা হয়েছে এমন ফিচারের অগ্রগতি');
    });
  });

  group('AppGuideShowcase mounting and lifecycle', () {
    testWidgets('All 6 targets mount and tour starts exactly once', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tourController = TestShowcaseTourController(
        LocalShowcaseTourStorage(prefs),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            showcaseTourControllerProvider.overrideWithValue(tourController),
            viewedFeaturesProvider.overrideWith((ref) => Stream.value(<String>{})),
            featureProgressProvider.overrideWithValue(0.0),
          ],
          child: MaterialApp(
            theme: testTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const IamShowcaseScope(child: AppGuideScreen()),
          ),
        ),
      );

      // Pump enough frames for layout and PostFrameCallback
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify all targets are mounted in the tree
      expect(AppGuideShowcase.tabFeatureGuideKey.currentContext, isNotNull);
      expect(AppGuideShowcase.searchBarKey.currentContext, isNotNull);
      expect(AppGuideShowcase.progressSummaryKey.currentContext, isNotNull);
      expect(AppGuideShowcase.tabTutorialsKey.currentContext, isNotNull);
      expect(AppGuideShowcase.interactiveReplayKey.currentContext, isNotNull);
      expect(AppGuideShowcase.videoTutorialKey.currentContext, isNotNull);

      expect(tourController.startTourIfNeededCount, 1);
      expect(tourController.allKeysMountedAtAutoStart, isTrue);
    });
  });
}
