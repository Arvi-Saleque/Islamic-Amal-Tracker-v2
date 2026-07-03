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

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    400,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 20,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Help & Support exposes FAQ questions', (tester) async {
    await tester.pumpWidget(_testApp(const HelpSupportPage()));
    await tester.pumpAndSettle();

    expect(find.text('Frequently Asked Questions'), findsOneWidget);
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
    await tester.pumpWidget(
      _testApp(const HelpSupportPage(), locale: const Locale('bn')),
    );
    await tester.pumpAndSettle();

    expect(find.text('আমার data কোথায় সংরক্ষিত হয়?'), findsOneWidget);
  });

  testWidgets('Contact & Feedback page exposes issue, feedback and email actions', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(const ContactFeedbackPage()));
    await tester.pumpAndSettle();

    expect(find.text('Report an Issue'), findsOneWidget);
    expect(find.text('Send Feedback'), findsOneWidget);
    expect(find.text('Contact Us'), findsOneWidget);
  });
}
