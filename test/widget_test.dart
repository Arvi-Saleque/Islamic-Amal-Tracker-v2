import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/section_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';

void main() {
  testWidgets('shows the settings hub and opens theme picker', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.minimalWhite),
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SectionPage(section: AppSection.settings),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Cloud Backup & Sync'), findsOneWidget);
    expect(find.text('Theme & Appearance'), findsOneWidget);
    expect(find.text('Time Selection Style'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Prayer Time Settings'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Privacy & Data'), findsOneWidget);
    expect(find.text('Friend Sharing'), findsNothing);
    expect(find.text('IAM Light'), findsNothing);

    await tester.tap(find.text('Theme & Appearance'));
    await tester.pumpAndSettle();

    expect(find.text('IAM Light'), findsOneWidget);
    expect(find.text('IAM Dark'), findsOneWidget);
    expect(find.text('Minimal White'), findsOneWidget);

    // Manually unmount the tree to execute Drift disposals during the test body
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
