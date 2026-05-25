import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/time_picker/digital_time_picker.dart';

void main() {
  const minuteWheelKey = ValueKey('digital_time_picker_minute_wheel');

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
    await _pumpPicker(
      tester,
      initialTime: const TimeOfDay(hour: 23, minute: 45),
      use24HourFormat: true,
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
        _pickerApp(
          initialTime: const TimeOfDay(hour: 13, minute: 30),
          preset: preset,
        ),
      );

      expect(find.text('Select Time'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('syncs initial 12-hour morning time', (tester) async {
    await _pumpPicker(
      tester,
      initialTime: const TimeOfDay(hour: 8, minute: 30),
    );

    expect(find.text('8:30 AM'), findsOneWidget);
    expect(find.text('08'), findsWidgets);
    expect(find.text('30'), findsWidgets);
    expect(find.text('AM'), findsOneWidget);
  });

  testWidgets('syncs initial 12-hour afternoon time', (tester) async {
    await _pumpPicker(
      tester,
      initialTime: const TimeOfDay(hour: 13, minute: 45),
    );

    expect(find.text('1:45 PM'), findsOneWidget);
    expect(find.text('01'), findsWidgets);
    expect(find.text('45'), findsWidgets);
    expect(find.text('PM'), findsOneWidget);
  });

  testWidgets('syncs initial 24-hour time', (tester) async {
    await _pumpPicker(
      tester,
      initialTime: const TimeOfDay(hour: 23, minute: 45),
      use24HourFormat: true,
    );

    expect(find.text('23:45'), findsOneWidget);
    expect(find.text('23'), findsWidgets);
    expect(find.text('45'), findsWidgets);
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
  });

  testWidgets('minute rollover forward increments hour in 12-hour mode', (
    tester,
  ) async {
    await _openPicker(
      tester,
      initialTime: const TimeOfDay(hour: 8, minute: 59),
    );

    await _scrollForwardOneMinute(tester, minuteWheelKey);

    expect(find.text('9:00 AM'), findsOneWidget);
    expect(find.text('09'), findsWidgets);
    expect(find.text('00'), findsWidgets);
  });

  testWidgets('minute rollover backward decrements hour in 12-hour mode', (
    tester,
  ) async {
    await _openPicker(tester, initialTime: const TimeOfDay(hour: 8, minute: 0));

    await _scrollBackwardOneMinute(tester, minuteWheelKey);

    expect(find.text('7:59 AM'), findsOneWidget);
    expect(find.text('07'), findsWidgets);
    expect(find.text('59'), findsWidgets);
  });

  testWidgets('12-hour rollover keeps AM/PM untouched', (tester) async {
    await _openPicker(
      tester,
      initialTime: const TimeOfDay(hour: 11, minute: 59),
    );

    await _scrollForwardOneMinute(tester, minuteWheelKey);

    expect(find.text('12:00 AM'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('PM'), findsOneWidget);
  });

  testWidgets('24-hour minute rollover forward wraps 23 to 00', (tester) async {
    await _openPicker(
      tester,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
      use24HourFormat: true,
    );

    await _scrollForwardOneMinute(tester, minuteWheelKey);

    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('00'), findsWidgets);
  });

  testWidgets('24-hour minute rollover backward wraps 00 to 23', (
    tester,
  ) async {
    await _openPicker(
      tester,
      initialTime: const TimeOfDay(hour: 0, minute: 0),
      use24HourFormat: true,
    );

    await _scrollBackwardOneMinute(tester, minuteWheelKey);

    expect(find.text('23:59'), findsOneWidget);
    expect(find.text('23'), findsWidgets);
    expect(find.text('59'), findsWidgets);
  });

  testWidgets('confirm returns correct TimeOfDay after rollover', (
    tester,
  ) async {
    TimeOfDay? result;
    var completed = false;

    await tester.pumpWidget(
      _pickerLauncherApp(
        initialTime: const TimeOfDay(hour: 8, minute: 59),
        onResult: (value) {
          result = value;
          completed = true;
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await _scrollForwardOneMinute(tester, minuteWheelKey);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(result, const TimeOfDay(hour: 9, minute: 0));
  });

  testWidgets('cancel returns null after wheel changes', (tester) async {
    TimeOfDay? result = const TimeOfDay(hour: 1, minute: 1);
    var completed = false;

    await tester.pumpWidget(
      _pickerLauncherApp(
        initialTime: const TimeOfDay(hour: 8, minute: 59),
        onResult: (value) {
          result = value;
          completed = true;
        },
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await _scrollForwardOneMinute(tester, minuteWheelKey);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
    expect(result, isNull);
  });
}

Future<void> _pumpPicker(
  WidgetTester tester, {
  required TimeOfDay initialTime,
  bool use24HourFormat = false,
}) async {
  tester.view.physicalSize = const Size(800, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _pickerApp(initialTime: initialTime, use24HourFormat: use24HourFormat),
  );
}

Future<void> _openPicker(
  WidgetTester tester, {
  required TimeOfDay initialTime,
  bool use24HourFormat = false,
}) async {
  await tester.pumpWidget(
    _pickerLauncherApp(
      initialTime: initialTime,
      use24HourFormat: use24HourFormat,
      onResult: (_) {},
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Widget _pickerApp({
  required TimeOfDay initialTime,
  AppThemePreset preset = AppThemePreset.iamLight,
  bool use24HourFormat = false,
}) {
  return MaterialApp(
    theme: AppTheme.fromPreset(preset),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      body: Center(
        child: MediaQuery(
          data: MediaQueryData(alwaysUse24HourFormat: use24HourFormat),
          child: DigitalTimePicker(
            initialTime: initialTime,
            use24HourFormat: use24HourFormat,
          ),
        ),
      ),
    ),
  );
}

Widget _pickerLauncherApp({
  required TimeOfDay initialTime,
  required ValueChanged<TimeOfDay?> onResult,
  bool use24HourFormat = false,
}) {
  return MaterialApp(
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Builder(
      builder: (context) {
        return Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final result = await DigitalTimePicker.show(
                  context: context,
                  initialTime: initialTime,
                  use24HourFormat: use24HourFormat,
                );
                onResult(result);
              },
              child: const Text('Open'),
            ),
          ),
        );
      },
    ),
  );
}

Future<void> _scrollForwardOneMinute(WidgetTester tester, Key key) async {
  await tester.drag(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(ListWheelScrollView),
    ),
    const Offset(0, -44),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollBackwardOneMinute(WidgetTester tester, Key key) async {
  await tester.drag(
    find.descendant(
      of: find.byKey(key),
      matching: find.byType(ListWheelScrollView),
    ),
    const Offset(0, 44),
  );
  await tester.pumpAndSettle();
}
