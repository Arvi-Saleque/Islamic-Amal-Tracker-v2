import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/jamaah_times_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';

Widget _app(Widget home) {
  return ProviderScope(
    overrides: [
      jamaahSettingsProvider.overrideWith(
        (ref) => Stream.value(
          const JamaahSettings(
            regularTimes: {'fajr': TimeOfDay(hour: 5, minute: 15)},
            overrideDate: null,
            overrideTimes: {},
          ),
        ),
      ),
      allRemindersProvider.overrideWith((ref) => Stream.value(const [])),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: home,
    ),
  );
}

void main() {
  final l10n = AppLocalizationsBn();

  testWidgets('the jamaat times page lists the five prayers and Jumuah', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const JamaahTimesScreen()));
    await tester.pumpAndSettle();

    expect(find.text(l10n.jamaahTimesIntro), findsOneWidget);
    // One row per prayer (the panel's own header is hidden on this page).
    expect(find.byIcon(Icons.group_rounded), findsNWidgets(6));
    // A set regular time shows on its row.
    expect(find.textContaining(l10n.jamaahLabel), findsOneWidget);
  });

  testWidgets('the set-jamaat button opens the page', (tester) async {
    await tester.pumpWidget(
      _app(const Scaffold(body: Center(child: JamaahTimesLink()))),
    );
    await tester.tap(find.text(l10n.jamaahTimesSetButton));
    await tester.pumpAndSettle();

    expect(find.byType(JamaahTimesScreen), findsOneWidget);
  });
}
