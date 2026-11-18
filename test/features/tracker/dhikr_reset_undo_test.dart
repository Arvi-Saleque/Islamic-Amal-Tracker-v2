import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_tasbih_counter.dart';

/// "রিসেট" can be taken back for a few seconds (2026-11-17). What puts the
/// counts back is taken at the reset (routine review #4, 2026-11-18).
void main() {
  final l10n = lookupAppLocalizations(const Locale('bn'));

  Future<({List<String> calls, ValueNotifier<bool> shown})> pump(
    WidgetTester tester, {
    required int completed,
    bool withRestore = true,
  }) async {
    final calls = <String>[];
    final shown = ValueNotifier(true);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (context, show, _) => show
                ? SingleChildScrollView(
                    child: DhikrTasbihCounter(
                      title: 'SubhanAllah',
                      subtitle: null,
                      completed: completed,
                      target: 100,
                      onAdd: () {},
                      onMinus: () {},
                      onPlusTen: () {},
                      onReset: () => calls.add('reset'),
                      captureRestore: withRestore
                          ? () {
                              calls.add('capture');
                              return () => calls.add('restore');
                            }
                          : null,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (calls: calls, shown: shown);
  }

  Future<void> tapReset(WidgetTester tester) async {
    final reset = find.text(l10n.reset);
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pump();
  }

  Future<void> tapUndo(WidgetTester tester) async {
    // Let the snackbar finish sliding in (it ignores taps until then).
    await tester.pump(const Duration(milliseconds: 750));
    await tester.tap(find.text(l10n.dhikrResetUndo));
    await tester.pump();
  }

  testWidgets('reset, then undo puts the counts back', (tester) async {
    final result = await pump(tester, completed: 87);
    await tapReset(tester);
    // Taken before the reset is saved.
    expect(result.calls, ['capture', 'reset']);
    expect(find.text(l10n.dhikrResetDone), findsOneWidget);

    await tapUndo(tester);
    expect(result.calls, ['capture', 'reset', 'restore']);
  });

  testWidgets('undo still works after the counter is gone', (tester) async {
    final result = await pump(tester, completed: 30);
    await tapReset(tester);
    result.shown.value = false;
    await tester.pump();

    await tapUndo(tester);
    expect(result.calls, ['capture', 'reset', 'restore']);
  });

  testWidgets('nothing to reset at 0', (tester) async {
    final result = await pump(tester, completed: 0);
    await tapReset(tester);
    expect(result.calls, isEmpty);
    expect(find.text(l10n.dhikrResetDone), findsNothing);
  });

  testWidgets('no undo offered without captureRestore', (tester) async {
    final result = await pump(tester, completed: 5, withRestore: false);
    await tapReset(tester);
    expect(result.calls, ['reset']);
    expect(find.text(l10n.dhikrResetDone), findsNothing);
  });
}
