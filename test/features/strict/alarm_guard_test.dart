import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/data/alarm_guard_api.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/presentation/alarm_guard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/presentation/alarm_guard_screen.dart';

class _FakeApi implements AlarmGuardApi {
  AlarmGuardStatus current = const AlarmGuardStatus();
  final calls = <String>[];

  @override
  Future<AlarmGuardStatus> status() async => current;

  @override
  Future<AlarmGuardStatus> setEnabled(bool enabled) async {
    calls.add('setEnabled:$enabled');
    current = AlarmGuardStatus(
      enabled: enabled,
      accessibility: current.accessibility,
      deviceAdmin: enabled && current.deviceAdmin,
    );
    return current;
  }

  @override
  Future<void> openAccessibilitySettings() async => calls.add('a11y');

  @override
  Future<void> requestDeviceAdmin() async => calls.add('admin');

  @override
  Future<AlarmGuardStatus> removeDeviceAdmin() async {
    calls.add('removeAdmin');
    current = AlarmGuardStatus(
      enabled: current.enabled,
      accessibility: current.accessibility,
    );
    return current;
  }
}

Future<void> _pump(WidgetTester tester, _FakeApi api) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [alarmGuardApiProvider.overrideWithValue(api)],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AlarmGuardScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('status reads the native map and counts missing permissions', () {
    final s = AlarmGuardStatus.fromMap(const {
      'enabled': true,
      'accessibility': true,
      'deviceAdmin': false,
      'active': false,
    });
    expect(s.enabled, isTrue);
    expect(s.missing, 1);
    expect(AlarmGuardStatus.fromMap(null).enabled, isFalse);
    expect(const AlarmGuardStatus().missing, 0);
  });

  testWidgets('switch turns protection on and shows the permissions', (
    tester,
  ) async {
    final api = _FakeApi();
    await _pump(tester, api);

    expect(find.text('Strict alarm protection'), findsOneWidget);
    expect(find.text('Power menu and settings guard'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(api.calls, ['setEnabled:true']);
    expect(find.text('Power menu and settings guard'), findsOneWidget);
    expect(find.text('Block uninstall'), findsOneWidget);
  });

  testWidgets('accessibility opens only after the disclosure is accepted', (
    tester,
  ) async {
    final api = _FakeApi()..current = const AlarmGuardStatus(enabled: true);
    await _pump(tester, api);

    final give = find.widgetWithText(FilledButton, 'Give');
    expect(give, findsNWidgets(2));

    await tester.tap(give.first);
    await tester.pumpAndSettle();
    expect(find.text('Accessibility for strict alarm'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(api.calls, isEmpty);

    await tester.tap(give.first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('alarm-guard-agree')));
    await tester.pumpAndSettle();
    expect(api.calls, ['a11y']);
  });

  testWidgets('device admin can be asked for and removed', (tester) async {
    final api = _FakeApi()
      ..current = const AlarmGuardStatus(enabled: true, accessibility: true);
    await _pump(tester, api);

    final give = find.widgetWithText(FilledButton, 'Give');
    await tester.ensureVisible(give);
    await tester.pumpAndSettle();
    await tester.tap(give);
    await tester.pumpAndSettle();
    expect(api.calls, ['admin']);

    api.current = const AlarmGuardStatus(
      enabled: true,
      accessibility: true,
      deviceAdmin: true,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AlarmGuardScreen)),
    );
    container.invalidate(alarmGuardStatusProvider);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Turn off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off'));
    await tester.pumpAndSettle();
    expect(api.calls, ['admin', 'removeAdmin']);
  });
}
