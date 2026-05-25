import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/digital_time_picker.dart';

void main() {
  group('resolveDigitalTimePickerTime', () {
    test('converts 12-hour AM/PM selections to TimeOfDay correctly', () {
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 12,
          selectedMinute: 0,
          use24HourFormat: false,
          isPm: false,
        ),
        const TimeOfDay(hour: 0, minute: 0),
      );
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 12,
          selectedMinute: 0,
          use24HourFormat: false,
          isPm: true,
        ),
        const TimeOfDay(hour: 12, minute: 0),
      );
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 1,
          selectedMinute: 30,
          use24HourFormat: false,
          isPm: true,
        ),
        const TimeOfDay(hour: 13, minute: 30),
      );
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 11,
          selectedMinute: 45,
          use24HourFormat: false,
          isPm: true,
        ),
        const TimeOfDay(hour: 23, minute: 45),
      );
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 1,
          selectedMinute: 15,
          use24HourFormat: false,
          isPm: false,
        ),
        const TimeOfDay(hour: 1, minute: 15),
      );
    });

    test('keeps 24-hour selections unchanged', () {
      expect(
        resolveDigitalTimePickerTime(
          selectedHour: 23,
          selectedMinute: 45,
          use24HourFormat: true,
          isPm: false,
        ),
        const TimeOfDay(hour: 23, minute: 45),
      );
    });
  });

  testWidgets('shows 24-hour preview and hides period selector', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const MediaQuery(
          data: MediaQueryData(alwaysUse24HourFormat: true),
          child: DigitalTimePicker(
            initialTime: TimeOfDay(hour: 23, minute: 45),
          ),
        ),
      ),
    );

    expect(find.text('23:45'), findsOneWidget);
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
  });

  testWidgets('lays out on compact screens in IAM light and dark', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.fromPreset(preset),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const DigitalTimePicker(
            initialTime: TimeOfDay(hour: 13, minute: 30),
          ),
        ),
      );

      expect(find.text('Select Time'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
