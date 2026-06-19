import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_reliability_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';

class _FakeNotificationService implements ReminderNotificationService {
  @override
  Future<void> initialize({
    bool reset = false,
    ReminderNotificationChannelLabels? channelLabels,
  }) async {}
  @override
  Future<bool> requestNotificationPermission() async => true;
  @override
  Future<bool> requestExactAlarmPermission() async => true;
  @override
  Future<bool> requestFullScreenIntentPermission() async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeReminderRepository implements ReminderRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeReconciliationService implements ReminderReconciliationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ReminderReliabilityStatus', () {
    test('ready status has no attention issues', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannel: ReminderChannelHealth.healthy,
        prayerChannel: ReminderChannelHealth.healthy,
        azkarChannel: ReminderChannelHealth.healthy,
        jamaahChannel: ReminderChannelHealth.healthy,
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
        gentleChannel: ReminderChannelHealth.healthy,
        prayerChannel: ReminderChannelHealth.healthy,
        azkarChannel: ReminderChannelHealth.healthy,
        jamaahChannel: ReminderChannelHealth.healthy,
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
        gentleChannel: ReminderChannelHealth.healthy,
        prayerChannel: ReminderChannelHealth.healthy,
        azkarChannel: ReminderChannelHealth.healthy,
        jamaahChannel: ReminderChannelHealth.healthy,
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

    test('muted prayer channel maps to its Android settings action', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannel: ReminderChannelHealth.healthy,
        prayerChannel: ReminderChannelHealth(
          exists: true,
          importanceOk: true,
          hasSound: false,
          vibrationOk: true,
        ),
        azkarChannel: ReminderChannelHealth.healthy,
        jamaahChannel: ReminderChannelHealth.healthy,
        silentChannelEnabled: true,
        doNotDisturbMayBlock: false,
        nativeAlarmBridgeAvailable: true,
      );

      final issue = status.issues.singleWhere(
        (issue) => issue.type == ReminderReliabilityIssueType.prayerChannel,
      );

      expect(status.isReady, isFalse);
      expect(issue.severity, ReminderReliabilityIssueSeverity.warning);
      expect(issue.action, ReminderReliabilityAction.openPrayerChannelSettings);
    });

    test(
      'unused muted jamaah channel is informational and does not block readiness',
      () {
        const status = ReminderReliabilityStatus(
          notificationsAllowed: true,
          exactAlarmAllowed: true,
          fullScreenIntentLikelyAllowed: true,
          batteryOptimizationIgnored: true,
          strongAlarmChannelEnabled: true,
          gentleChannel: ReminderChannelHealth.healthy,
          prayerChannel: ReminderChannelHealth.healthy,
          azkarChannel: ReminderChannelHealth.healthy,
          jamaahChannel: ReminderChannelHealth(
            exists: true,
            importanceOk: true,
            hasSound: false,
            vibrationOk: true,
          ),
          silentChannelEnabled: true,
          doNotDisturbMayBlock: false,
          nativeAlarmBridgeAvailable: true,
        );

        final issue = status.issues.singleWhere(
          (issue) => issue.type == ReminderReliabilityIssueType.jamaahChannel,
        );

        expect(status.isReady, isTrue);
        expect(status.attentionCount, 0);
        expect(issue.severity, ReminderReliabilityIssueSeverity.info);
        expect(
          issue.action,
          ReminderReliabilityAction.openJamaahChannelSettings,
        );
      },
    );

    test(
      'enabled jamaah reminders make a muted jamaah channel block readiness',
      () {
        const status = ReminderReliabilityStatus(
          notificationsAllowed: true,
          exactAlarmAllowed: true,
          fullScreenIntentLikelyAllowed: true,
          batteryOptimizationIgnored: true,
          strongAlarmChannelEnabled: true,
          gentleChannel: ReminderChannelHealth.healthy,
          prayerChannel: ReminderChannelHealth.healthy,
          azkarChannel: ReminderChannelHealth.healthy,
          jamaahChannel: ReminderChannelHealth(
            exists: true,
            importanceOk: true,
            hasSound: false,
            vibrationOk: true,
          ),
          silentChannelEnabled: true,
          doNotDisturbMayBlock: false,
          nativeAlarmBridgeAvailable: true,
          hasEnabledJamaahReminders: true,
        );

        final issue = status.issues.singleWhere(
          (issue) => issue.type == ReminderReliabilityIssueType.jamaahChannel,
        );

        expect(status.isReady, isFalse);
        expect(status.attentionCount, 1);
        expect(issue.severity, ReminderReliabilityIssueSeverity.warning);
      },
    );

    test('muted strong alarm fallback is actionable and blocks readiness', () {
      const status = ReminderReliabilityStatus(
        notificationsAllowed: true,
        exactAlarmAllowed: true,
        fullScreenIntentLikelyAllowed: true,
        batteryOptimizationIgnored: true,
        strongAlarmChannelEnabled: true,
        gentleChannel: ReminderChannelHealth.healthy,
        prayerChannel: ReminderChannelHealth.healthy,
        azkarChannel: ReminderChannelHealth.healthy,
        jamaahChannel: ReminderChannelHealth.healthy,
        strongAlarmFallbackChannel: ReminderChannelHealth(
          exists: true,
          importanceOk: true,
          hasSound: false,
          vibrationOk: true,
        ),
        silentChannelEnabled: true,
        doNotDisturbMayBlock: false,
        nativeAlarmBridgeAvailable: true,
      );

      final issue = status.issues.singleWhere(
        (issue) =>
            issue.type ==
            ReminderReliabilityIssueType.strongAlarmFallbackChannel,
      );

      expect(status.isReady, isFalse);
      expect(
        issue.action,
        ReminderReliabilityAction.openStrongAlarmFallbackChannelSettings,
      );
    });

    test('parses detailed audible channel health from native status map', () {
      final status = ReminderReliabilityStatus.fromNativeMap({
        'notificationsAllowed': true,
        'exactAlarmAllowed': true,
        'nativeAlarmBridgeAvailable': true,
        'gentleChannelExists': true,
        'gentleChannelImportanceOk': true,
        'gentleChannelHasSound': true,
        'gentleChannelVibrationOk': true,
        'prayerChannelExists': true,
        'prayerChannelImportanceOk': false,
        'prayerChannelHasSound': false,
        'prayerChannelVibrationOk': true,
        'azkarChannelExists': true,
        'azkarChannelImportanceOk': true,
        'azkarChannelHasSound': true,
        'azkarChannelVibrationOk': true,
        'jamaahChannelExists': false,
        'jamaahChannelImportanceOk': false,
        'jamaahChannelHasSound': false,
        'jamaahChannelVibrationOk': false,
        'strongAlarmFallbackChannelExists': true,
        'strongAlarmFallbackChannelImportanceOk': true,
        'strongAlarmFallbackChannelHasSound': false,
        'strongAlarmFallbackChannelVibrationOk': true,
      });

      expect(status.gentleChannel.isHealthy, isTrue);
      expect(status.prayerChannel.isHealthy, isFalse);
      expect(status.prayerChannel.importanceOk, isFalse);
      expect(status.prayerChannel.hasSound, isFalse);
      expect(status.jamaahChannel.exists, isFalse);
      expect(status.strongAlarmFallbackChannel.hasSound, isFalse);
    });

    test(
      'silent channel is healthy only when sound is off and vibration is on',
      () {
        final status = ReminderReliabilityStatus.fromNativeMap({
          'notificationsAllowed': true,
          'exactAlarmAllowed': true,
          'nativeAlarmBridgeAvailable': true,
          'gentleChannelEnabled': true,
          'silentChannelExists': true,
          'silentChannelImportanceOk': true,
          'silentChannelHasSound': false,
          'silentChannelVibrationOk': true,
          'silentChannelEnabled': true,
        });

        expect(status.silentChannel.isSilentHealthy, isTrue);
        expect(status.issues, isEmpty);
      },
    );

    test('silent channel with sound enabled is actionable', () {
      final status = ReminderReliabilityStatus.fromNativeMap({
        'notificationsAllowed': true,
        'exactAlarmAllowed': true,
        'nativeAlarmBridgeAvailable': true,
        'gentleChannelEnabled': true,
        'silentChannelExists': true,
        'silentChannelImportanceOk': true,
        'silentChannelHasSound': true,
        'silentChannelVibrationOk': true,
        'silentChannelEnabled': false,
      });

      final issue = status.issues.singleWhere(
        (issue) => issue.type == ReminderReliabilityIssueType.silentChannel,
      );

      expect(status.isReady, isFalse);
      expect(issue.action, ReminderReliabilityAction.openSilentChannelSettings);
    });
  });

  group('ReminderReliabilityService MethodChannel', () {
    const MethodChannel nativeAlarmChannel = MethodChannel('iam/native_alarm');
    final List<MethodCall> log = <MethodCall>[];
    late ReminderReliabilityService service;

    setUp(() async {
      log.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeAlarmChannel, (
            MethodCall methodCall,
          ) async {
            log.add(methodCall);
            return true;
          });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      service = ReminderReliabilityService(
        notificationService: _FakeNotificationService(),
        reminderRepository: _FakeReminderRepository(),
        reconciliationService: _FakeReconciliationService(),
        sharedPreferences: prefs,
      );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(nativeAlarmChannel, null);
    });

    test('scheduleTestAlarm sends ruleId and occurrenceId', () async {
      await service.scheduleTestAlarm(
        title: 'Title',
        body: 'Body',
        dismissLabel: 'Dismiss',
        snoozeLabel: 'Snooze',
      );

      final call = log.firstWhere(
        (c) => c.method == 'scheduleReliabilityTestAlarm',
      );
      expect(
        call.arguments['ruleId'],
        ReminderReliabilityService.testAlarmRuleId,
      );
      expect(
        call.arguments['occurrenceId'],
        ReminderReliabilityService.testAlarmOccurrenceId,
      );
      expect(call.arguments['title'], 'Title');
    });

    test('dismissReliabilityTestAlarm sends ruleId and occurrenceId', () async {
      await service.dismissReliabilityTestAlarm();

      final call = log.firstWhere((c) => c.method == 'dismissStrongAlarm');
      expect(
        call.arguments['ruleId'],
        ReminderReliabilityService.testAlarmRuleId,
      );
      expect(
        call.arguments['occurrenceId'],
        ReminderReliabilityService.testAlarmOccurrenceId,
      );
    });

    test('cancelTestAlarm sends occurrenceId payload', () async {
      await service.cancelTestAlarm();

      final call = log.firstWhere(
        (c) => c.method == 'cancelReliabilityTestAlarm',
      );
      expect(
        call.arguments['occurrenceId'],
        ReminderReliabilityService.testAlarmOccurrenceId,
      );
    });
  });
}
