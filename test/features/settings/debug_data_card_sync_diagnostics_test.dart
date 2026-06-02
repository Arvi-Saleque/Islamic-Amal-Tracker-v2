import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/debug_data_card.dart';

void main() {
  testWidgets('developer sync diagnostics exposes manual sync buttons', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await SyncMetadataDao(
      database,
    ).setValue(SyncMetadataKeys.lastPullCursor, '42');

    final calls = <String>[];
    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async {
          calls.add('push');
          return const SyncPushRunResult(
            status: SyncPushRunStatus.pushed,
            selectedCount: 1,
            acceptedCount: 1,
            conflictCount: 0,
            rejectedCount: 0,
          );
        },
        pullRunner: () async {
          calls.add('pull');
          return const SyncPullRunResult.noOp(serverCursor: '42');
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sync Diagnostics'), findsOneWidget);
    expect(find.text('Force Push'), findsOneWidget);
    expect(find.text('Force Pull'), findsOneWidget);
    expect(find.text('Force Sync'), findsOneWidget);
    expect(find.text('Last pull cursor'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Total pending outbox'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);

    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Force Pull'),
    );
    await tester.pumpAndSettle();
    expect(calls, ['pull']);
    expect(
      find.text('Last pull result: No Phase 7 changes to pull'),
      findsOneWidget,
    );
    await _dismissSnackBar(tester);

    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Force Push'),
    );
    await tester.pumpAndSettle();
    expect(calls, ['pull', 'push']);
    await _dismissSnackBar(tester);

    await _tapVisible(tester, find.widgetWithText(FilledButton, 'Force Sync'));
    await tester.pumpAndSettle();
    expect(calls, ['pull', 'push', 'push', 'pull']);
  });

  testWidgets('developer sync diagnostics shows pull failure message', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async => const SyncPushRunResult.noOp(),
        pullRunner: () async => const SyncPullRunResult(
          status: SyncPullRunStatus.failed,
          changeCount: 0,
          errorMessage: 'backend unavailable',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Force Pull'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Failure'), findsOneWidget);
    expect(
      find.text('Last pull result: Pull failed: backend unavailable'),
      findsOneWidget,
    );
  });
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

class _TestApp extends StatelessWidget {
  const _TestApp({
    required this.database,
    required this.pushRunner,
    required this.pullRunner,
  });

  final AppDatabase database;
  final Future<SyncPushRunResult> Function() pushRunner;
  final Future<SyncPullRunResult> Function() pullRunner;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        syncRunPushOnceProvider.overrideWithValue(pushRunner),
        syncRunPullOnceProvider.overrideWithValue(pullRunner),
      ],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: DebugDataCard(),
          ),
        ),
      ),
    );
  }
}
