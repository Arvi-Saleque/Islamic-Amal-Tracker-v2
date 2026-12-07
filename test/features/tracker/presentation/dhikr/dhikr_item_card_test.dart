import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_item_card.dart';

void main() {
  testWidgets('a save that added nothing shows the saved count again', (
    tester,
  ) async {
    // Play review, 2026-12-07: the screen showed more than was saved.
    await tester.pumpWidget(_testApp(onIncrement: (_) async {}));
    expect(find.text('2/10'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('3/10'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2/10'), findsOneWidget);
  });

  testWidgets('awaits one increment and blocks a concurrent card tap', (
    tester,
  ) async {
    final persistence = Completer<void>();
    final amounts = <int>[];

    await tester.pumpWidget(
      _testApp(
        onIncrement: (amount) {
          amounts.add(amount);
          return persistence.future;
        },
      ),
    );

    expect(find.text('2/10'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();

    expect(find.text('3/10'), findsOneWidget);
    expect(amounts, [1]);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();

    expect(find.text('3/10'), findsOneWidget);
    expect(amounts, [1]);

    persistence.complete();
    await tester.pump();
  });

  testWidgets('rolls back and reports a failed increment', (tester) async {
    var attempts = 0;

    await tester.pumpWidget(
      _testApp(
        onIncrement: (amount) async {
          attempts += 1;
          throw StateError('write failed');
        },
      ),
    );

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.pump();

    expect(attempts, 1);
    expect(find.text('2/10'), findsOneWidget);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.pump();

    expect(attempts, 2);
    expect(find.text('2/10'), findsOneWidget);
  });
}

Widget _testApp({required Future<void> Function(int amount) onIncrement}) {
  return MaterialApp(
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: DhikrItemCard(
          date: DateTime(2026, 8, 29),
          item: _item(),
          log: _log(),
          category: null,
          reminder: null,
          selected: false,
          onSelected: () {},
          onIncrement: onIncrement,
        ),
      ),
    ),
  );
}

TrackerItem _item() {
  final now = DateTime.utc(2026, 8, 29);
  return TrackerItem(
    id: 'dhikr-item-1',
    remoteId: 'dhikr-item-remote-1',
    section: 'dhikr',
    categoryId: 'dhikr-category-1',
    title: 'Test Dhikr',
    trackerType: 'counter',
    targetValue: 10,
    iconKey: 'repeat',
    colorToken: 'dhikr',
    sortOrder: 0,
    isDefault: false,
    isFavorite: false,
    isArchived: false,
    reminderEnabled: false,
    syncStatus: 'local_only',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}

DhikrLog _log() {
  final now = DateTime.utc(2026, 8, 29);
  return DhikrLog(
    id: 'dhikr-log-1',
    remoteId: 'dhikr-log-remote-1',
    trackerItemId: 'dhikr-item-1',
    logDate: DateTime(2026, 8, 29),
    targetCount: 10,
    completedCount: 2,
    sessionCount: 1,
    syncStatus: 'local_only',
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}
