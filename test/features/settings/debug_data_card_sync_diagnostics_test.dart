import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_startup_coordinator.dart';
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

  testWidgets('developer sync diagnostics shows last full restore metadata', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final metadataDao = SyncMetadataDao(database);
    await metadataDao.setValue(
      SyncMetadataKeys.lastFullRestoreAt,
      '2026-06-02T10:11:00.000Z',
    );
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoreStatus,
      SyncStartupStatus.bootstrapRestored.name,
    );
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapAppSettingsCount,
      '2',
    );
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapTrackerCategoriesCount,
      '3',
    );
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapTrackerItemsCount,
      '4',
    );

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async => const SyncPushRunResult.noOp(),
        pullRunner: () async =>
            const SyncPullRunResult.noOp(serverCursor: 'cursor'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Last full restore at'), findsOneWidget);
    expect(find.text('Last bootstrap restore status'), findsOneWidget);
    expect(find.text(SyncStartupStatus.bootstrapRestored.name), findsOneWidget);
    expect(find.text('Bootstrap app_settings rows'), findsOneWidget);
    expect(find.text('Bootstrap tracker_categories rows'), findsOneWidget);
    expect(find.text('Bootstrap tracker_items rows'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('force bootstrap restore delegates to startup coordinator', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await SyncMetadataDao(
      database,
    ).setValue(SyncMetadataKeys.currentUserId, _userId);
    final coordinator = _FakeSyncStartupCoordinator();

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async => const SyncPushRunResult.noOp(),
        pullRunner: () async =>
            const SyncPullRunResult.noOp(serverCursor: 'cursor'),
        startupCoordinator: coordinator,
      ),
    );
    await tester.pumpAndSettle();

    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Force Bootstrap Restore'),
    );
    await tester.pumpAndSettle();

    expect(coordinator.calls, [_userId]);
    expect(
      find.textContaining(
        'Bootstrap restore path completed: bootstrapRestored',
      ),
      findsWidgets,
    );
  });

  testWidgets('restore eligibility check displays current gate state', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final metadataDao = SyncMetadataDao(database);
    await metadataDao.setValue(SyncMetadataKeys.currentUserId, _userId);
    await metadataDao.setValue(
      SyncMetadataKeys.lastFullRestoreAt,
      DateTime.utc(2026, 6, 2, 10, 11).toIso8601String(),
    );

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async => const SyncPushRunResult.noOp(),
        pullRunner: () async =>
            const SyncPullRunResult.noOp(serverCursor: 'cursor'),
      ),
    );
    await tester.pumpAndSettle();

    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Run Restore Eligibility Check'),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        BootstrapRestoreEligibilityState.sameUserAlreadyRestored.name,
      ),
      findsWidgets,
    );
  });

  test('debug controls are guarded from production builds', () {
    final source = File(
      'lib/src/features/settings/presentation/widgets/debug_data_card.dart',
    ).readAsStringSync();

    expect(
      source,
      contains('if (!kDebugMode) return const SizedBox.shrink();'),
    );
    expect(source, contains('Force Bootstrap Restore'));
    expect(source, contains('Clear Restore Metadata Only - Dangerous'));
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
    this.startupCoordinator,
  });

  final AppDatabase database;
  final Future<SyncPushRunResult> Function() pushRunner;
  final Future<SyncPullRunResult> Function() pullRunner;
  final SyncStartupCoordinatorContract? startupCoordinator;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        syncRunPushOnceProvider.overrideWithValue(pushRunner),
        syncRunPullOnceProvider.overrideWithValue(pullRunner),
        if (startupCoordinator != null)
          syncStartupCoordinatorProvider.overrideWithValue(startupCoordinator!),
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

const _userId = 'user-a';

final class _FakeSyncStartupCoordinator
    implements SyncStartupCoordinatorContract {
  final calls = <String>[];

  @override
  bool get isBootstrapRestoreRunning => false;

  @override
  Future<SyncStartupResult> handleSuccessfulLogin({
    required String userId,
    int schemaVersion = 1,
  }) async {
    calls.add(userId);
    return const SyncStartupResult(
      status: SyncStartupStatus.bootstrapRestored,
      eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
    );
  }
}
