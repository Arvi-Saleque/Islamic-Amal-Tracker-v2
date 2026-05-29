import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_reliability_service.dart';

void main() {
  group('ReminderReliabilityStatus', () {
    test('ready status has no attention issues', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannelEnabled: true,
        silentChannelEnabled: true,
        doNotDisturbMayBlock: false,
        nativeAlarmBridgeAvailable: true,
      );

      expect(status.isReady, isTrue);
      expect(status.issues, isEmpty);
      expect(status.attentionCount, 0);
    });

    test('critical permission gaps map to actionable issues', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: false,
        exactAlarmAllowed: false,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannelEnabled: true,
        silentChannelEnabled: true,
        doNotDisturbMayBlock: false,
        nativeAlarmBridgeAvailable: true,
      );

      expect(status.isReady, isFalse);
      expect(status.attentionCount, 2);
      expect(
        status.issues.map((issue) => issue.type),
        containsAll([
          ReminderReliabilityIssueType.notifications,
          ReminderReliabilityIssueType.exactAlarm,
        ]),
      );
      expect(
        status.issues.map((issue) => issue.action),
        containsAll([
          ReminderReliabilityAction.requestNotifications,
          ReminderReliabilityAction.openExactAlarmSettings,
        ]),
      );
    });

    test('manufacturer background guidance is informational', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannelEnabled: true,
        silentChannelEnabled: true,
        doNotDisturbMayBlock: false,
        nativeAlarmBridgeAvailable: true,
        manufacturer: 'Xiaomi',
        canOpenManufacturerSettings: true,
      );

      final backgroundIssue = status.issues.singleWhere(
        (issue) => issue.type == ReminderReliabilityIssueType.background,
      );

      expect(backgroundIssue.severity, ReminderReliabilityIssueSeverity.info);
      expect(
        backgroundIssue.action,
        ReminderReliabilityAction.openManufacturerSettings,
      );
      expect(status.attentionCount, 0);
    });

    test('parses nullable values from native status map', () {
      final status = ReminderReliabilityStatus.fromNativeMap({
        'notificationsAllowed': true,
        'exactAlarmAllowed': true,
        'fullScreenIntentLikelyAllowed': null,
        'batteryOptimizationIgnored': null,
        'strongAlarmChannelEnabled': null,
        'gentleChannelEnabled': null,
        'silentChannelEnabled': null,
        'doNotDisturbMayBlock': 'unknown',
        'nativeAlarmBridgeAvailable': true,
        'manufacturer': 'Google',
      });

      expect(status.fullScreenIntentLikelyAllowed, isTrue);
      expect(status.batteryOptimizationIgnored, isTrue);
      expect(status.strongAlarmChannelEnabled, isTrue);
      expect(status.gentleChannelEnabled, isTrue);
      expect(status.silentChannelEnabled, isTrue);
      expect(status.doNotDisturbMayBlock, isNull);
      expect(status.nativeAlarmBridgeAvailable, isTrue);
    });
  });
}
