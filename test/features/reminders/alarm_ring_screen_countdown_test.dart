import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/alarm_ring_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/active_strong_alarm_ui_state.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/native_strong_alarm_session.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    overrides: [
      reminderNotificationServiceProvider.overrideWithValue(service),
      allRemindersProvider.overrideWith(
        (ref) => Stream.value(const <ReminderRule>[]),
      ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: child,
    ),
  );
}

Future<LinearProgressIndicator> _pumpUntilCountdown(WidgetTester tester) async {
  final finder = find.byKey(const Key('alarm-mute-countdown'));
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(finder, findsOneWidget);
  return tester.widget<LinearProgressIndicator>(finder);
}

Future<void> _disposeAlarmTestTree(WidgetTester tester) async {
  // Unmount the AlarmRingScreen first so its periodic timers and animation
  // controllers are disposed. Do not call pumpAndSettle here: this screen
  // intentionally owns repeating animations, so settle can never become idle.
  await tester.pumpWidget(const SizedBox.shrink());
  ReminderNotificationService.activeStrongAlarmUiStateNotifier.value = null;
  await tester.pump();
}

void main() {
  const MethodChannel channel = MethodChannel('iam/native_alarm');
  const MethodChannel audioChannel = MethodChannel('xyz.luan/audioplayers');
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AlarmRingScreen Countdown UI Tests', () {
    late MockReminderNotificationService mockService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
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
      final indicator = await _pumpUntilCountdown(tester);
      expect(indicator.value, greaterThan(0.0));
      await _disposeAlarmTestTree(tester);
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
      final initialIndicator = await _pumpUntilCountdown(tester);
      expect(initialIndicator.value, greaterThan(0.0));

      ReminderNotificationService.activeStrongAlarmUiStateNotifier.value =
          const ActiveStrongAlarmUiState(
            trigger: NativeStrongAlarmTrigger(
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

      await tester.pump();

      final countdownFinder = find.byKey(const Key('alarm-mute-countdown'));
      final stoppedValue = tester
          .widget<LinearProgressIndicator>(countdownFinder)
          .value;
      await tester.pump(const Duration(milliseconds: 500));
      final laterValue = tester
          .widget<LinearProgressIndicator>(countdownFinder)
          .value;

      expect(laterValue, stoppedValue);
      await _disposeAlarmTestTree(tester);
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
            const ActiveStrongAlarmUiState(
              trigger: NativeStrongAlarmTrigger(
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
        final initialIndicator = await _pumpUntilCountdown(tester);
        expect(initialIndicator.value, 0.0);

        final counterFinder = find.byType(DhikrTasbihCounter);
        expect(counterFinder, findsOneWidget);
        final counterTap = find.descendant(
          of: counterFinder,
          matching: find.byType(GestureDetector),
        );
        expect(counterTap, findsOneWidget);
        await tester.tap(counterTap);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final restartedIndicator = tester.widget<LinearProgressIndicator>(
          find.byKey(const Key('alarm-mute-countdown')),
        );
        expect(restartedIndicator.value, greaterThan(0.0));
        await _disposeAlarmTestTree(tester);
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
            const ActiveStrongAlarmUiState(
              trigger: NativeStrongAlarmTrigger(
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
        final initialIndicator = await _pumpUntilCountdown(tester);
        final countdownFinder = find.byKey(const Key('alarm-mute-countdown'));
        final before = initialIndicator.value;
        expect(before, 0.0);

        final counterFinder = find.byType(DhikrTasbihCounter);
        expect(counterFinder, findsOneWidget);
        final counterTap = find.descendant(
          of: counterFinder,
          matching: find.byType(GestureDetector),
        );
        expect(counterTap, findsOneWidget);
        await tester.tap(counterTap);
        await tester.pump();

        final after = tester
            .widget<LinearProgressIndicator>(countdownFinder)
            .value;
        expect(after, before);
        expect(after, 0.0);
        await _disposeAlarmTestTree(tester);
      },
    );
  });
}
