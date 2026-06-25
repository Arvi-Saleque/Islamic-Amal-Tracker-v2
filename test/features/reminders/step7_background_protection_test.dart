import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/active_strong_alarm_ui_state.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/models/native_strong_alarm_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MethodChannel channel;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    channel = const MethodChannel('iam/native_alarm');
  });

  group('Step 7: Background Protection and UI Lifecycle', () {
    test(
      'strongAlarmMissionUiVisible calls native layer successfully',
      () async {
        final List<MethodCall> log = [];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
              log.add(methodCall);
              if (methodCall.method == 'strongAlarmMissionUiVisible') {
                return true;
              }
              return null;
            });

        final service = ReminderNotificationService();
        await service.strongAlarmMissionUiVisible(
          ruleId: 'rule1',
          occurrenceId: 'occ1',
          sessionToken: 'token1',
          missionPhase: 'CHALLENGE',
        );

        expect(log.length, 1);
        expect(log.first.method, 'strongAlarmMissionUiVisible');
        expect(log.first.arguments['ruleId'], 'rule1');
        expect(log.first.arguments['occurrenceId'], 'occ1');
        expect(log.first.arguments['sessionToken'], 'token1');
        expect(log.first.arguments['missionPhase'], 'CHALLENGE');
      },
    );

    test(
      'strongAlarmMissionUiHidden calls native layer successfully',
      () async {
        final List<MethodCall> log = [];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
              log.add(methodCall);
              if (methodCall.method == 'strongAlarmMissionUiHidden') {
                return true;
              }
              return null;
            });

        final service = ReminderNotificationService();
        await service.strongAlarmMissionUiHidden(
          ruleId: 'rule1',
          occurrenceId: 'occ1',
          sessionToken: 'token1',
          missionPhase: 'WAKE_UP_DUA',
        );

        expect(log.length, 1);
        expect(log.first.method, 'strongAlarmMissionUiHidden');
        expect(log.first.arguments['ruleId'], 'rule1');
        expect(log.first.arguments['occurrenceId'], 'occ1');
        expect(log.first.arguments['sessionToken'], 'token1');
        expect(log.first.arguments['missionPhase'], 'WAKE_UP_DUA');
      },
    );
  });
}
