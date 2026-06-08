import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/app_guide_settings_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppGuideSettingsCard Tests', () {
    testWidgets('shows actions and can trigger reset', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            home: const Scaffold(
              body: AppGuideSettingsCard(),
            ),
          ),
        ),
      );

      // Verify strings are present
      expect(find.text('App Guide'), findsOneWidget);
      expect(find.text('Replay helpful walkthroughs anytime.'), findsOneWidget);
      expect(find.text('Replay Home guide'), findsOneWidget);
      expect(find.text('Reset all guides'), findsOneWidget);

      // Tap reset all guides
      await tester.tap(find.text('Reset all guides'));
      await tester.pumpAndSettle();

      // Verify snackbar
      expect(find.text('All guides have been reset.'), findsOneWidget);
      
      // Verify provider state for pending is null
      expect(container.read(pendingShowcaseReplayProvider), isNull);
    });

    testWidgets('Replay Home guide sets provider and queues', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const Scaffold(body: AppGuideSettingsCard()),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            routerConfig: router,
          ),
        ),
      );

      await tester.tap(find.text('Replay Home guide'));
      await tester.pumpAndSettle();

      expect(container.read(pendingShowcaseReplayProvider), equals(ShowcaseTourId.home));
      expect(find.text('Home guide will replay when you return to Home.'), findsOneWidget);
    });
  });
}
