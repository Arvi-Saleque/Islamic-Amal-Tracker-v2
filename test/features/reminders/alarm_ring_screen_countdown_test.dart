import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/alarm_ring_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/active_strong_alarm_ui_state.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/native_strong_alarm_session.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';

class MockReminderNotificationService extends ReminderNotificationService {
  MockReminderNotificationService() : super(database: null);

  @override
  Future<bool> isNativeAlarmActive() async => true;

  Map<String, dynamic> recordResponse = {};

  @override
  Future<Map<String, dynamic>> recordStrongAlarmMissionActivity({
    required String ruleId,
    required String occurrenceId,
    required String sessionToken,
    required String missionPhase,
    required int missionProgress,
    String? missionSnapshot,
  }) async {
    return recordResponse;
  }
}

Widget _buildTestApp(Widget child, MockReminderNotificationService service) {
  return ProviderScope(
    overrides: [reminderNotificationServiceProvider.overrideWithValue(service)],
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

  group('AlarmRingScreen Countdown UI Tests', () {
    late MockReminderNotificationService mockService;

    setUp(() {
      mockService = MockReminderNotificationService();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
            return null;
          });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(audioChannel, (
            MethodCall methodCall,
          ) async {
            return 1;
          });

      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(audioChannel, null);
    });

    testWidgets('1. Initial muted session starts the countdown', (
      tester,
    ) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
          ActiveStrongAlarmUiState(
            trigger: const NativeStrongAlarmTrigger(
              ruleId: 'r1',
              occurrenceId: 'o1',
              triggerAtMillis: 0,
              payload: null,
            ),
            missionSession: NativeStrongAlarmSession(
              ruleId: 'r1',
              occurrenceId: 'o1',
              sessionToken: 't1',
              state: 'MISSION_MUTED',
              missionPhase: 'CHALLENGE',
              missionProgress: 0,
              missionRequired: true,
              snoozeAllowed: false,
              snoozeCount: 0,
              maxSnoozeCount: 0,
              missionType: 'dhikr',
              missionTarget: 10,
              muteDeadlineAtMillis: now + 10000,
            ),
          );

      await tester.pumpWidget(
        _buildTestApp(
          const AlarmRingScreen(
            ruleId: 'r1',
            occurrenceId: 'o1',
            accentColor: Colors.blue,
          ),
          mockService,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final indicator = tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .firstOrNull;
      expect(indicator, isNotNull);
      expect(indicator!.value, greaterThan(0.0));
    });

    testWidgets('2. Watchdog ringing state stops the countdown', (
      tester,
    ) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
          ActiveStrongAlarmUiState(
            trigger: const NativeStrongAlarmTrigger(
              ruleId: 'r1',
              occurrenceId: 'o1',
              triggerAtMillis: 0,
              payload: null,
            ),
            missionSession: NativeStrongAlarmSession(
              ruleId: 'r1',
              occurrenceId: 'o1',
              sessionToken: 't1',
              state: 'MISSION_MUTED',
              missionPhase: 'CHALLENGE',
              missionProgress: 0,
              missionRequired: true,
              snoozeAllowed: false,
              snoozeCount: 0,
              maxSnoozeCount: 0,
              missionType: 'dhikr',
              missionTarget: 10,
              muteDeadlineAtMillis: now + 10000,
            ),
          );

      await tester.pumpWidget(
        _buildTestApp(
          const AlarmRingScreen(
            ruleId: 'r1',
            occurrenceId: 'o1',
            accentColor: Colors.blue,
          ),
          mockService,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
          ActiveStrongAlarmUiState(
            trigger: const NativeStrongAlarmTrigger(
              ruleId: 'r1',
              occurrenceId: 'o1',
              triggerAtMillis: 0,
              payload: null,
            ),
            missionSession: NativeStrongAlarmSession(
              ruleId: 'r1',
              occurrenceId: 'o1',
              sessionToken: 't1',
              state: 'MISSION_RINGING',
              missionPhase: 'CHALLENGE',
              missionProgress: 0,
              missionRequired: true,
              snoozeAllowed: false,
              snoozeCount: 0,
              maxSnoozeCount: 0,
              missionType: 'dhikr',
              missionTarget: 10,
              muteDeadlineAtMillis: null,
            ),
          );

      await tester.pump(const Duration(milliseconds: 500));

      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets(
      '3. Successful valid activity with a newer deadline restarts it',
      (tester) async {
        final now = DateTime.now().millisecondsSinceEpoch;

        mockService.recordResponse = {
          'success': true,
          'result': 'SUCCESS',
          'ruleId': 'r1',
          'occurrenceId': 'o1',
          'sessionToken': 't1',
          'missionPhase': 'CHALLENGE',
          'state': 'MISSION_MUTED',
          'missionProgress': 1,
          'muteDeadlineAtMillis': now + 10000,
        };

        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
            ActiveStrongAlarmUiState(
              trigger: const NativeStrongAlarmTrigger(
                ruleId: 'r1',
                occurrenceId: 'o1',
                triggerAtMillis: 0,
                payload: null,
              ),
              missionSession: NativeStrongAlarmSession(
                ruleId: 'r1',
                occurrenceId: 'o1',
                sessionToken: 't1',
                state: 'MISSION_RINGING',
                missionPhase: 'CHALLENGE',
                missionProgress: 0,
                missionRequired: true,
                snoozeAllowed: false,
                snoozeCount: 0,
                maxSnoozeCount: 0,
                missionType: 'dhikr',
                missionTarget: 10,
                muteDeadlineAtMillis: null,
              ),
            );

        await tester.pumpWidget(
          _buildTestApp(
            const AlarmRingScreen(
              ruleId: 'r1',
              occurrenceId: 'o1',
              accentColor: Colors.blue,
            ),
            mockService,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byType(InkWell).first);
        await tester.pump();

        expect(tester.hasRunningAnimations, isTrue);
      },
    );

    testWidgets(
      '7. Stale activity response cannot restart the countdown for another occurrence',
      (tester) async {
        final now = DateTime.now().millisecondsSinceEpoch;

        mockService.recordResponse = {
          'success': true,
          'result': 'SUCCESS',
          'ruleId': 'r1',
          'occurrenceId': 'o2',
          'sessionToken': 't1',
          'missionPhase': 'CHALLENGE',
          'state': 'MISSION_MUTED',
          'missionProgress': 1,
          'muteDeadlineAtMillis': now + 10000,
        };

        ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
            ActiveStrongAlarmUiState(
              trigger: const NativeStrongAlarmTrigger(
                ruleId: 'r1',
                occurrenceId: 'o1',
                triggerAtMillis: 0,
                payload: null,
              ),
              missionSession: NativeStrongAlarmSession(
                ruleId: 'r1',
                occurrenceId: 'o1',
                sessionToken: 't1',
                state: 'MISSION_RINGING',
                missionPhase: 'CHALLENGE',
                missionProgress: 0,
                missionRequired: true,
                snoozeAllowed: false,
                snoozeCount: 0,
                maxSnoozeCount: 0,
                missionType: 'dhikr',
                missionTarget: 10,
                muteDeadlineAtMillis: null,
              ),
            );

        await tester.pumpWidget(
          _buildTestApp(
            const AlarmRingScreen(
              ruleId: 'r1',
              occurrenceId: 'o1',
              accentColor: Colors.blue,
            ),
            mockService,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byType(InkWell).first);
        await tester.pump();

        expect(tester.hasRunningAnimations, isFalse);
      },
    );
  });
}
