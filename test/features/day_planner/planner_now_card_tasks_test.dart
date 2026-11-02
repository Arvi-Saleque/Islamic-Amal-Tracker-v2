import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/planner_visuals.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/widgets/planner_now_card.dart';

void main() {
  const rule = PlanBlockRule(
    id: 'after-asr',
    title: 'After Asr',
    category: 'worship',
    start: PlanTimePoint(anchor: PlanAnchor.asr, minutes: 0),
    end: PlanTimePoint(anchor: PlanAnchor.maghrib, minutes: 0),
    repeat: PlanRepeat(),
  );
  final block = PlannedBlock(
    rule: rule,
    span: const PlanBlockSpan(15 * 60, 17 * 60),
    statusDay: DateTime(2026, 11, 2),
    overlappingPrayers: const [],
  );
  const look = PlannerCategoryLook(
    key: 'worship',
    name: 'Worship',
    icon: Icons.mosque_outlined,
    color: Colors.amber,
  );

  Future<void> pump(
    WidgetTester tester, {
    required int nowMinute,
    int done = 0,
    int total = 0,
  }) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: Scaffold(
        body: PlannerNowCard(
          block: block,
          look: look,
          nowMinute: nowMinute,
          tasksDone: done,
          tasksTotal: total,
        ),
      ),
    ),
  );

  testWidgets('a running routine says it is a routine and what is left', (
    tester,
  ) async {
    await pump(tester, nowMinute: 16 * 60, done: 1, total: 4);
    expect(find.text('এখনকার রুটিন'), findsOneWidget);
    expect(find.text('৩টি কাজ বাকি'), findsOneWidget);

    await pump(tester, nowMinute: 16 * 60, done: 4, total: 4);
    expect(find.text('এই রুটিনের সব কাজ শেষ'), findsOneWidget);

    await pump(tester, nowMinute: 16 * 60);
    expect(find.textContaining('কাজ'), findsNothing);
  });

  testWidgets('a later routine is "next routine" without a task line', (
    tester,
  ) async {
    await pump(tester, nowMinute: 14 * 60, done: 0, total: 3);
    expect(find.text('পরের রুটিন'), findsOneWidget);
    expect(find.textContaining('কাজ বাকি'), findsNothing);
  });
}
