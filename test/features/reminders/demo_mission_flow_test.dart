import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/husna_mission_widget.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/typing_mission_widget.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/alarm_ring_screen.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';

Widget _buildTestApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: child,
    ),
  );
}

void main() {
  const MethodChannel channel = MethodChannel('iam/native_alarm');
  const MethodChannel audioChannel = MethodChannel('xyz.luan/audioplayers');
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Demo Mission Flow Tests', () {
    late List<MethodCall> log;

    setUp(() {
      log = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
            log.add(methodCall);
            return null;
          });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(audioChannel, (
            MethodCall methodCall,
          ) async {
            return 1; // Audioplayers usually expects an int (1 for success)
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(audioChannel, null);
    });

    ReminderRule createDemoRule(String missionType) {
      return ReminderRule(
        id: 'demo',
        remoteId: 'demo',
        targetType: 'custom',
        targetId: 'demo',
        title: 'Demo',
        isCore: false,
        canDisable: true,
        deliveryMode: 'strong_alarm',
        snoozePolicy: 'enabled',
        vibrationEnabled: true,
        missionType: missionType,
        missionTarget: 2,
        scheduleType: 'time',
        tone: 'default',
        isEnabled: true,
        syncStatus: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        version: 1,
      );
    }

    testWidgets(
      'Demo Dhikr tap increments progress and target opens Wake-Up Dua',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final rule = createDemoRule('dhikr');

        await tester.pumpWidget(
          _buildTestApp(
            AlarmRingScreen(
              ruleId: 'demo',
              occurrenceId: 'demo',
              accentColor: Colors.blue,
              demoRule: rule,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Tap 'Dismiss' to start mission using icon since text is localized
        await tester.tap(find.byIcon(Icons.alarm_off_rounded));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(DhikrTasbihCounter), findsOneWidget);
        expect(find.text('0'), findsOneWidget); // Initial progress

        // Tap 1
        await tester.tap(find.byType(GestureDetector).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('1'), findsOneWidget);

        // Tap 2 (target reached)
        await tester.tap(find.byType(GestureDetector).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Wait for navigation delay
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Should show Wake Up Dua
        expect(find.text('Dua Upon Waking Up'), findsWidgets);

        // Verify no native method channel calls for recording activity
        final recordCalls = log.where(
          (call) => call.method == 'recordStrongAlarmMissionActivity',
        );
        expect(recordCalls, isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      },
    );
  });
}
