import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/widgets/prayer_time_settings/prayer_time_offsets_section.dart';

Widget _app({required Locale locale, required Widget child}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('shows Bangla minutes and adjusts a single prayer', (
    tester,
  ) async {
    PrayerTimeOffsets? changed;

    await tester.pumpWidget(
      _app(
        locale: const Locale('bn'),
        child: PrayerTimeOffsetsSection(
          offsets: PrayerTimeOffsets.bangladesh,
          onChanged: (value) => changed = value,
        ),
      ),
    );

    expect(find.text('সময় সমন্বয় (ইহতিয়াত)'), findsOneWidget);
    // Maghrib +4 rendered with Bengali digits.
    expect(find.text('+৪ মিনিট'), findsOneWidget);

    // Rows follow PrayerTimeOffsets.prayerKeys; maghrib is index 4.
    final increaseButtons = find.byIcon(Icons.add_circle_outline_rounded);
    expect(increaseButtons, findsNWidgets(6));
    await tester.tap(increaseButtons.at(4));
    await tester.pump();

    expect(changed, PrayerTimeOffsets.bangladesh.withValue('maghrib', 5));
  });

  testWidgets('preset chips switch between Bangladesh and none', (
    tester,
  ) async {
    PrayerTimeOffsets? changed;

    await tester.pumpWidget(
      _app(
        locale: const Locale('en'),
        child: PrayerTimeOffsetsSection(
          offsets: PrayerTimeOffsets.bangladesh,
          onChanged: (value) => changed = value,
        ),
      ),
    );

    await tester.tap(find.text('No adjustment'));
    await tester.pump();
    expect(changed, PrayerTimeOffsets.none);
  });
}
