import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/help_contact_page.dart';

// UX audit P2/P3 (2026-12-14).
Widget _app(Widget home, {AppThemePreset preset = AppThemePreset.iamLight}) =>
    MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(preset),
      themeAnimationDuration: Duration.zero,
      home: home,
    );

void main() {
  testWidgets('"কীভাবে ব্যবহার করবেন" holds the app guide and the web guide', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const HowToUsePage()));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.settingsAppGuideTitle), findsOneWidget);
    expect(find.text(bn.webGuideTitle), findsOneWidget);
  });

  testWidgets('"Support the app" is no longer inside FAQ & contact', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const HelpContactPage()));
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));

    expect(find.text(bn.settingsFaqTitle), findsOneWidget);
    expect(find.text(bn.settingsSupportAppTitle), findsNothing);
  });

  testWidgets('shadows show only in a light theme', (tester) async {
    List<BoxShadow>? light;
    List<BoxShadow>? dark;
    const shadow = [BoxShadow(blurRadius: 4)];
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            light = context.lightShadows(shadow);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) {
            dark = context.lightShadows(shadow);
            return const SizedBox();
          },
        ),
        preset: AppThemePreset.iamDark,
      ),
    );

    expect(light, shadow);
    expect(dark, isNull);
  });

  test('the reflection section is called মুহাসাবা in Bangla', () async {
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    expect(bn.reflection, 'মুহাসাবা');
  });
}
