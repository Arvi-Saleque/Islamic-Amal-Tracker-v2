import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/settings_expansion_pages.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/prayer_widget_snapshot_service.dart';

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

void main() {
  testWidgets('Prayer widget Add button sends the correct pin request', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(supported: true);

    await tester.pumpWidget(_testApp(gateway));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('widget-pin-prayer'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(gateway.pinRequests, [
      PrayerWidgetSnapshotService.androidWidgetQualifiedName,
    ]);
    expect(
      find.text(
        'Tap Add in the system dialog. The status will update automatically after it is added.',
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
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

    await tester.pumpWidget(_testApp(gateway));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('widget-status-prayer')), findsOneWidget);
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Add Another'), findsOneWidget);
  });

  testWidgets('Unsupported launcher disables direct Add buttons', (
    tester,
  ) async {
    final gateway = _FakeHomeWidgetPinGateway(supported: false);

    await tester.pumpWidget(_testApp(gateway));
    await tester.pumpAndSettle();

    final finder = find.byKey(const ValueKey('widget-pin-prayer'));
    final button = tester.widget<OutlinedButton>(finder);

    expect(button.onPressed, isNull);
    expect(find.text('Manual setup required'), findsOneWidget);
    expect(find.text('Use Manual Setup'), findsNWidgets(3));
  });
}
