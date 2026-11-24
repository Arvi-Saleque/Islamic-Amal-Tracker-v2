import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/settings_expansion_pages.dart';

Widget _testApp(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    home: child,
  );
}

/// A tall screen, so every row of a page is built.
void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Help & Support exposes FAQ questions', (tester) async {
    _tallView(tester);
    await tester.pumpWidget(_testApp(const HelpSupportPage()));
    await tester.pumpAndSettle();

    expect(find.text('Frequently Asked Questions'), findsOneWidget);
    // The full guide on the website sits above the questions.
    expect(find.text('How to use (full guide)'), findsOneWidget);
  });

  testWidgets('Support page exposes share, rating and copy-link actions', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(const SupportAppPage()));
    await tester.pumpAndSettle();

    expect(find.text('Share Islamic Amal Tracker'), findsOneWidget);
    expect(find.text('Rate the App'), findsOneWidget);
    expect(find.text('Copy App Link'), findsOneWidget);
  });

  testWidgets('Bangla help page renders Bangla FAQ content', (tester) async {
    _tallView(tester);
    await tester.pumpWidget(
      _testApp(const HelpSupportPage(), locale: const Locale('bn')),
    );
    await tester.pumpAndSettle();

    expect(find.text('আমার ডেটা কোথায় রাখা হয়?'), findsOneWidget);
  });

  testWidgets(
    'Contact & Feedback page lists every channel on its own row',
    (tester) async {
      _tallView(tester);
      await tester.pumpWidget(_testApp(const ContactFeedbackPage()));
      await tester.pumpAndSettle();

      expect(find.text('Report an Issue'), findsOneWidget);
      expect(find.text('Send Feedback'), findsOneWidget);
      for (final row in [
        'WhatsApp',
        'Facebook page',
        'Instagram',
        'Facebook group',
        'Email',
      ]) {
        expect(find.text(row), findsOneWidget, reason: row);
      }
      // The old row: an email icon that opened Facebook.
      expect(find.text('Contact Us'), findsNothing);
    },
  );
}
