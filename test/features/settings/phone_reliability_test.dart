import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_reliability_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/application/phone_reliability.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/phone_reliability_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "ফোন যেন রিমাইন্ডার না আটকায়" (2026-11-16): one list of phone settings
/// for the page, the Settings chip and the reliability prompt.
void main() {
  PhoneCheckFacts facts({
    bool notifications = true,
    bool exact = true,
    bool fullScreen = true,
    bool channel = true,
    bool battery = true,
    String? brand = 'Google',
    bool autoStartAck = false,
    bool locksOn = false,
    bool usage = false,
    bool overlay = false,
    bool? location = true,
  }) => PhoneCheckFacts(
    notificationsAllowed: notifications,
    exactAlarmAllowed: exact,
    fullScreenAllowed: fullScreen,
    alarmChannelUrgent: channel,
    batteryUnrestricted: battery,
    manufacturer: brand,
    autoStartAcknowledged: autoStartAck,
    locksOn: locksOn,
    usageAccess: usage,
    overlay: overlay,
    locationReady: location,
  );

  List<PhoneCheck> checks(List<PhoneCheckRow> rows) => [
    for (final row in rows) row.check,
  ];

  group('the list', () {
    test('always the alert and battery rows, then location', () {
      expect(checks(phoneCheckRows(facts())), [
        PhoneCheck.notifications,
        PhoneCheck.exactAlarm,
        PhoneCheck.fullScreen,
        PhoneCheck.alarmChannel,
        PhoneCheck.battery,
        PhoneCheck.location,
      ]);
      expect(phoneChecksMissing(phoneCheckRows(facts())), 0);
    });

    test('auto-start only on brands whose battery saver stops apps', () {
      final realme = phoneCheckRows(facts(brand: 'realme'));
      expect(checks(realme), contains(PhoneCheck.autoStart));
      expect(phoneChecksMissing(realme), 1);
      expect(
        phoneChecksMissing(
          phoneCheckRows(facts(brand: 'realme', autoStartAck: true)),
        ),
        0,
      );
    });

    test('usage access and overlay only while a lock is on', () {
      final locks = phoneCheckRows(facts(locksOn: true));
      expect(
        checks(locks),
        containsAll([PhoneCheck.usageAccess, PhoneCheck.overlay]),
      );
      expect(phoneChecksMissing(locks), 2);
      expect(
        checks(phoneCheckRows(facts())),
        isNot(contains(PhoneCheck.usageAccess)),
      );
    });

    test('location shows but is not counted', () {
      final rows = phoneCheckRows(facts(location: false));
      expect(
        rows.singleWhere((row) => row.check == PhoneCheck.location).ready,
        isFalse,
      );
      expect(phoneChecksMissing(rows), 0);
      // Still being read: not shown as missing.
      expect(
        phoneCheckRows(
          facts(location: null),
        ).singleWhere((row) => row.check == PhoneCheck.location).ready,
        isTrue,
      );
    });

    test('the prompt asks only for the missing on-time ones', () {
      final rows = phoneCheckRows(
        facts(
          exact: false,
          channel: false,
          battery: false,
          brand: 'xiaomi',
          locksOn: true,
          location: false,
        ),
      );
      expect(checks(phoneCheckPromptRows(rows)), [
        PhoneCheck.exactAlarm,
        PhoneCheck.battery,
        PhoneCheck.autoStart,
      ]);
    });
  });

  group('the page', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    // Closes the scope (and its database streams) before the test ends.
    Future<void> closePage(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<_FakeStatusController> pumpPage(
      WidgetTester tester,
      ReminderReliabilityStatus status,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = _FakeStatusController(status);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            appDatabaseProvider.overrideWithValue(database),
            sharedPreferencesProvider.overrideWithValue(prefs),
            reminderReliabilityStatusProvider.overrideWith(() => controller),
            phoneLocationReadyProvider.overrideWith((ref) async => true),
          ],
          child: MaterialApp(
            locale: const Locale('bn'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            home: const PhoneReliabilityPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return controller;
    }

    testWidgets('counts what is missing and opens the right setting', (
      tester,
    ) async {
      final controller = await pumpPage(
        tester,
        _status(exact: false, battery: false, brand: 'realme'),
      );

      expect(find.text('ফোন যেন রিমাইন্ডার না আটকায়'), findsOneWidget);
      expect(find.text('৩টি সেটিং বাকি'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('phone-check.autoStart')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('phone-check.brand-guide')),
        findsOneWidget,
      );
      // No lock is on: no lock rows.
      expect(find.byKey(const ValueKey('phone-check.overlay')), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('phone-check.exactAlarm')),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pump();
      expect(controller.opened, [
        ReminderReliabilityAction.openExactAlarmSettings,
      ]);

      // Auto-start: open the brand's page, then it counts as done.
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('phone-check.autoStart')),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        controller.opened.last,
        ReminderReliabilityAction.openManufacturerSettings,
      );
      expect(find.text('২টি সেটিং বাকি'), findsOneWidget);
      await closePage(tester);
    });

    testWidgets('all set', (tester) async {
      await pumpPage(tester, _status(exact: true, battery: true));
      expect(find.text('সব ঠিক আছে'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('phone-check.battery')),
          matching: find.byIcon(Icons.check_circle_rounded),
        ),
        findsOneWidget,
      );
      await closePage(tester);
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
