import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';

/// "রিসেট" can be taken back for a few seconds (2026-11-17).
void main() {
  final l10n = lookupAppLocalizations(const Locale('bn'));

  Future<({List<String> calls})> pump(
    WidgetTester tester, {
    required int completed,
    bool withRestore = true,
  }) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DhikrTasbihCounter(
              title: 'SubhanAllah',
              subtitle: null,
              completed: completed,
              target: 100,
              onAdd: () {},
              onMinus: () {},
              onPlusTen: () {},
              onReset: () => calls.add('reset'),
              onRestore: withRestore
                  ? (count) => calls.add('restore $count')
                  : null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (calls: calls);
  }

  Future<void> tapReset(WidgetTester tester) async {
    final reset = find.text(l10n.reset);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
  }

  testWidgets('reset, then undo puts the count back', (tester) async {
    final result = await pump(tester, completed: 87);
    await tapReset(tester);
    expect(result.calls, ['reset']);
    expect(find.text(l10n.dhikrResetDone), findsOneWidget);

    // Let the snackbar finish sliding in (it ignores taps until then).
    await tester.pump(const Duration(milliseconds: 750));
    await tester.tap(find.text(l10n.dhikrResetUndo));
    await tester.pump();
    expect(result.calls, ['reset', 'restore 87']);
  });

  testWidgets('nothing to reset at 0', (tester) async {
    final result = await pump(tester, completed: 0);
    await tapReset(tester);
    expect(result.calls, isEmpty);
    expect(find.text(l10n.dhikrResetDone), findsNothing);
  });

  testWidgets('no undo offered without onRestore', (tester) async {
    final result = await pump(tester, completed: 5, withRestore: false);
    await tapReset(tester);
    expect(result.calls, ['reset']);
    expect(find.text(l10n.dhikrResetDone), findsNothing);
  });
}
