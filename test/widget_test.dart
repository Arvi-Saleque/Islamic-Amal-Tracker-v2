import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/section_page.dart';

void main() {
  testWidgets('shows the settings shell and theme picker', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.minimalWhite),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ProviderScope(
          child: SectionPage(section: AppSection.settings),
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Theme'),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Minimal White'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lantern Gold'),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Lantern Gold'), findsOneWidget);
  });
}
