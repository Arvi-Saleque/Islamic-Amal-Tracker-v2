import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/sheets/add_item/daily_amal_routine_selector.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final times = resolveRoutineTimes(const []);
  final options = routineTimeOptions(l10n, times);

  Future<List<RoutineTimeKey>?> tapOn(
    WidgetTester tester,
    List<RoutineTimeKey> keys,
    String label,
  ) async {
    List<RoutineTimeKey>? changed;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [routineTimesForPickersProvider.overrideWithValue(times)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyAmalRoutineSelector(
                keys: keys,
                onChanged: (next) => changed = next,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text(label));
    return changed;
  }

  testWidgets('amal joins several routine times, like dhikr and reading', (
    tester,
  ) async {
    final a = options[0];
    final b = options[1];
    expect(find.text(l10n.assignToRoutine), findsNothing);

    expect(await tapOn(tester, const [], a.label), [a.key]);
    expect(find.text(l10n.assignToRoutine), findsOneWidget);
    expect(await tapOn(tester, [a.key], b.label), [a.key, b.key]);
    expect(await tapOn(tester, [a.key, b.key], a.label), [b.key]);
  });

  testWidgets('any time clears the shown times but keeps unknown keys', (
    tester,
  ) async {
    final unknown = RoutineTimeKey.tryParse('from_a_newer_version')!;
    expect(
      await tapOn(tester, [options[0].key, unknown], l10n.amalSunAnytime),
      [unknown],
    );
  });

  group('own times sit under "More times"', () {
    final own = RoutineTime(
      key: RoutineTimeKey.custom('block-class'),
      start: times.first.start,
      end: times.first.end,
      repeat: times.first.repeat,
      category: 'study',
      title: 'Class',
      blockId: 'block-class',
      pinned: true,
    );
    final withOwn = [...times, own];

    Future<void> pump(
      WidgetTester tester,
      List<RoutineTimeKey> keys,
    ) => tester.pumpWidget(
      ProviderScope(
        overrides: [routineTimesForPickersProvider.overrideWithValue(withOwn)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyAmalRoutineSelector(keys: keys, onChanged: (_) {}),
            ),
          ),
        ),
      ),
    );

    test('only the user\'s own times are marked own', () {
      final marked = routineTimeOptions(l10n, withOwn);
      expect(
        [
          for (final o in marked)
            if (o.own) o.key,
        ],
        [own.key],
      );
    });

    testWidgets('hidden until opened', (tester) async {
      await pump(tester, const []);
      expect(find.text('Class'), findsNothing);
      await tester.tap(find.text(l10n.routineMoreTimes('1')));
      await tester.pump();
      expect(find.text('Class'), findsOneWidget);
      expect(find.text(l10n.routineFewerTimes), findsOneWidget);
    });

    testWidgets('open from the start when one is picked', (tester) async {
      await pump(tester, [own.key]);
      expect(find.text('Class'), findsOneWidget);
    });
  });
}
