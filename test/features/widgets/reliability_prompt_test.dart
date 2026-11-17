import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_reliability_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/application/reliability_prompt.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/presentation/reliability_prompt_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

ReliabilityDeviceState _device({
  bool exact = false,
  bool battery = false,
  String? brand = 'Google',
  bool widget = true,
  bool reminders = false,
}) {
  return ReliabilityDeviceState(
    exactAlarmAllowed: exact,
    batteryOptimizationIgnored: battery,
    manufacturer: brand,
    hasPrayerWidget: widget,
    hasPrayerReminders: reminders,
  );
}

final _now = DateTime(2026, 10, 15, 18);

bool _decide({
  ReliabilityPromptTrigger trigger = ReliabilityPromptTrigger.appStart,
  ReliabilityDeviceState? device,
  ReliabilityPromptHistory history = const ReliabilityPromptHistory(),
  String build = '40',
}) {
  return shouldShowReliabilityPrompt(
    trigger: trigger,
    device: device ?? _device(),
    history: history,
    currentBuild: build,
    now: _now,
  );
}

void main() {
  group('who is asked', () {
    test('widget or prayer-reminder users with something missing', () {
      expect(_decide(device: _device(widget: true)), isTrue);
      expect(_decide(device: _device(widget: false, reminders: true)), isTrue);
    });

    test('nobody else', () {
      expect(
        _decide(device: _device(widget: false, reminders: false)),
        isFalse,
      );
    });

    test('not when everything is already set up', () {
      expect(_decide(device: _device(exact: true, battery: true)), isFalse);
    });

    test('a battery-saver brand needs auto-start acknowledged too', () {
      final xiaomi = _device(exact: true, battery: true, brand: 'Xiaomi');
      expect(_decide(device: xiaomi), isTrue);
      expect(
        _decide(
          device: xiaomi,
          history: const ReliabilityPromptHistory(autoStartAcknowledged: true),
        ),
        isFalse,
      );
    });

    test('never after "Don\'t show again", not even for a new widget', () {
      const never = ReliabilityPromptHistory(neverAgain: true);
      expect(_decide(history: never), isFalse);
      expect(
        _decide(trigger: ReliabilityPromptTrigger.widgetAdded, history: never),
        isFalse,
      );
    });
  });

  group('when', () {
    test('once per installed version (first run and after an update)', () {
      expect(_decide(), isTrue, reason: 'never shown');
      expect(
        _decide(
          history: const ReliabilityPromptHistory(lastPromptedBuild: '40'),
        ),
        isFalse,
        reason: 'already shown for this version',
      );
      expect(
        _decide(
          history: const ReliabilityPromptHistory(lastPromptedBuild: '39'),
        ),
        isTrue,
        reason: 'app was updated',
      );
    });

    test('"Later" keeps it away for a week, then asks again', () {
      final snoozed = ReliabilityPromptHistory(
        lastPromptedBuild: '40',
        snoozedUntil: _now.add(const Duration(days: 3)),
        dismissCount: 1,
      );
      expect(_decide(history: snoozed), isFalse);

      final expired = ReliabilityPromptHistory(
        lastPromptedBuild: '40',
        snoozedUntil: _now.subtract(const Duration(minutes: 1)),
        dismissCount: 1,
      );
      expect(_decide(history: expired), isTrue);
    });

    test('stops on app start after the third "Later"', () {
      final tired = ReliabilityPromptHistory(
        lastPromptedBuild: '39',
        snoozedUntil: _now.subtract(const Duration(days: 1)),
        dismissCount: maxReliabilityPromptDismissals,
      );
      expect(_decide(history: tired), isFalse);
    });

    test('adding the widget asks right away, even while snoozed', () {
      final snoozed = ReliabilityPromptHistory(
        lastPromptedBuild: '40',
        snoozedUntil: _now.add(const Duration(days: 6)),
        dismissCount: 3,
      );
      expect(
        _decide(
          trigger: ReliabilityPromptTrigger.widgetAdded,
          history: snoozed,
        ),
        isTrue,
      );
    });
  });

  group('store', () {
    test('round-trips the history', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ReliabilityPromptStore(
        await SharedPreferences.getInstance(),
      );
      expect(store.read().lastPromptedBuild, isNull);

      await store.markShown('40');
      await store.snooze(_now);
      await store.snooze(_now);
      await store.acknowledgeAutoStart();
      var history = store.read();
      expect(history.lastPromptedBuild, '40');
      expect(history.snoozedUntil, _now.add(reliabilityPromptSnooze));
      expect(history.dismissCount, 2);
      expect(history.autoStartAcknowledged, isTrue);
      expect(history.neverAgain, isFalse);

      await store.markShown('41');
      await store.neverAgain();
      history = store.read();
      expect(history.snoozedUntil, isNull, reason: 'showing clears snooze');
      expect(history.neverAgain, isTrue);
    });
  });

  group('sheet', () {
    Future<_FakeStatusController> pumpSheet(
      WidgetTester tester, {
      required ReminderReliabilityStatus status,
      bool fromSettings = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = _FakeStatusController(status);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderReliabilityStatusProvider.overrideWith(() => controller),
          ],
          child: MaterialApp(
            locale: const Locale('bn'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            home: Scaffold(
              body: ReliabilityPromptSheet(fromSettings: fromSettings),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('missing settings get a one-tap action each', (tester) async {
      final controller = await pumpSheet(
        tester,
        status: _status(exact: false, battery: false, brand: 'realme'),
      );

      expect(find.byKey(const ValueKey('reliability.exact')), findsOneWidget);
      expect(find.byKey(const ValueKey('reliability.battery')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('reliability.autostart')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('reliability.later')), findsOneWidget);

      // Each row has its own "দিন" button (the same rows as the page).
      Finder giveIn(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(FilledButton),
      );
      await tester.tap(giveIn('reliability.exact'));
      await tester.tap(giveIn('reliability.battery'));
      await tester.pump();
      // Only what is missing; a link to the full page.
      expect(
        find.byKey(const ValueKey('reliability.notifications')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('reliability.see-all')), findsOneWidget);
      expect(controller.opened, [
        ReminderReliabilityAction.openExactAlarmSettings,
        ReminderReliabilityAction.requestIgnoreBatteryOptimizations,
      ]);
    });

    testWidgets('no auto-start row on brands that do not need it', (
      tester,
    ) async {
      await pumpSheet(tester, status: _status(brand: 'Google'));
      expect(find.byKey(const ValueKey('reliability.autostart')), findsNothing);
    });

    testWidgets('all set shows a single finish button', (tester) async {
      await pumpSheet(
        tester,
        status: _status(exact: true, battery: true, brand: 'Google'),
      );
      expect(find.text('সব ঠিক আছে'), findsOneWidget);
      expect(find.byKey(const ValueKey('reliability.later')), findsNothing);
    });

    testWidgets('from Settings there is only Close', (tester) async {
      await pumpSheet(tester, status: _status(), fromSettings: true);
      expect(find.text('বন্ধ করুন'), findsOneWidget);
      expect(find.byKey(const ValueKey('reliability.never')), findsNothing);
    });
  });
}

ReminderReliabilityStatus _status({
  bool exact = false,
  bool battery = false,
  String? brand = 'Google',
}) {
  return ReminderReliabilityStatus(
    notificationsAllowed: true,
    exactAlarmAllowed: exact,
    fullScreenIntentLikelyAllowed: true,
    batteryOptimizationIgnored: battery,
    strongAlarmChannelEnabled: true,
    gentleChannel: ReminderChannelHealth.healthy,
    prayerChannel: ReminderChannelHealth.healthy,
    azkarChannel: ReminderChannelHealth.healthy,
    jamaahChannel: ReminderChannelHealth.healthy,
    silentChannelEnabled: true,
    doNotDisturbMayBlock: false,
    nativeAlarmBridgeAvailable: true,
    manufacturer: brand,
    canOpenManufacturerSettings: true,
  );
}

class _FakeStatusController extends ReminderReliabilityStatusController {
  _FakeStatusController(this._status);

  final ReminderReliabilityStatus _status;
  final opened = <ReminderReliabilityAction>[];

  @override
  Future<ReminderReliabilityStatus> build() async => _status;

  @override
  Future<void> openAction(ReminderReliabilityAction action) async {
    opened.add(action);
  }
}
