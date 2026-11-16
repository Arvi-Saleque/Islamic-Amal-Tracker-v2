import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/settings_expansion_pages.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_snapshot_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/routine_widget_snapshot_service.dart';

class _FakeHomeWidgetPinGateway extends HomeWidgetPinGateway {
  _FakeHomeWidgetPinGateway({
    required this.supported,
    this.installedClassNames = const [],
  });

  final bool supported;
  final List<String> installedClassNames;
  final List<String> pinRequests = [];

  @override
  Future<List<String>> installedAndroidClassNames() async {
    return installedClassNames;
  }

  @override
  Future<bool> isPinSupported() async {
    return supported;
  }

  @override
  Future<void> requestPin({required String qualifiedAndroidName}) async {
    pinRequests.add(qualifiedAndroidName);
  }
}

Widget _testApp(HomeWidgetPinGateway gateway) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: HomeScreenWidgetsPage(pinGateway: gateway),
    ),
  );
}

Future<void> _disposeTestApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // Drift/Riverpod stream cancellation schedules a zero-duration cleanup timer.
  // Advance fake time so the cancellation fully settles before the binding
  // checks for pending timers.
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  testWidgets('Prayer widget Add button sends the correct pin request', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(supported: true);

    try {
      await tester.pumpWidget(_testApp(gateway));
      await tester.pumpAndSettle();

      final button = find.byKey(const ValueKey('widget-pin-prayer'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(gateway.pinRequests, [
        PrayerWidgetSnapshotService.androidWidgetQualifiedName,
      ]);

      // The user-facing confirmation copy is intentionally not asserted here.
      // This test verifies the platform pin request contract; UI copy is allowed
      // to evolve independently.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    } finally {
      await _disposeTestApp(tester);
    }
  });

  testWidgets('Routine widget is listed and pins its own provider', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(supported: true);
    // The routine row is the last one: a tall screen keeps it in view.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    try {
      await tester.pumpWidget(_testApp(gateway));
      await tester.pumpAndSettle();

      final button = find.byKey(const ValueKey('widget-pin-routine'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(gateway.pinRequests, [
        RoutineWidgetSnapshotService.androidWidgetQualifiedName,
      ]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    } finally {
      await _disposeTestApp(tester);
    }
  });

  testWidgets('Installed Prayer widget shows Added and Add Another', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(
      supported: true,
      installedClassNames: [
        PrayerWidgetSnapshotService.androidWidgetQualifiedName,
      ],
    );

    try {
      await tester.pumpWidget(_testApp(gateway));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('widget-status-prayer')),
        findsOneWidget,
      );
      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Add Another'), findsOneWidget);
    } finally {
      await _disposeTestApp(tester);
    }
  });

  testWidgets('Unsupported launcher disables direct Add buttons', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(supported: false);

    try {
      await tester.pumpWidget(_testApp(gateway));
      await tester.pumpAndSettle();

      final finder = find.byKey(const ValueKey('widget-pin-prayer'));
      final button = tester.widget<OutlinedButton>(finder);

      expect(button.onPressed, isNull);
      expect(find.text('Manual setup required'), findsOneWidget);
      // Prayer, amal, dhikr and today's routine.
      expect(find.text('Use Manual Setup'), findsNWidgets(4));
    } finally {
      await _disposeTestApp(tester);
    }
  });
}
