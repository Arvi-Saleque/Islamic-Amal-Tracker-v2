import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift/drift.dart';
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
import 'package:islamic_amal_tracker_v2/src/shared/widgets/layout/premium_page_scaffold.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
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
    expect(find.text('Failed / Rejected'), findsOneWidget);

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

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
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

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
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

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('developer sync diagnostics shows new tracking fields', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final metadataDao = SyncMetadataDao(database);

    // Set metadata values for the new tracking fields
    await metadataDao.setValue(SyncMetadataKeys.lastPushBatchCount, '3');
    await metadataDao.setValue(
      SyncMetadataKeys.lastPushedOperationsCount,
      '15',
    );
    await metadataDao.setValue(SyncMetadataKeys.lastPullPageCount, '2');
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoredTable,
      'dhikr_logs',
    );
    await metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoredRowCount,
      '120',
    );
    await metadataDao.setValue(SyncMetadataKeys.lastSyncDurationMs, '750');
    await metadataDao.setValue(
      SyncMetadataKeys.lastStaleSyncingRecoveredCount,
      '5',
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

    // Verify presence of row labels
    expect(find.text('Push batch size'), findsOneWidget);
    expect(find.text('Last pushed batch count'), findsOneWidget);
    expect(find.text('Total pushed operations'), findsOneWidget);
    expect(find.text('Last pull page count'), findsOneWidget);
    expect(find.text('Last bootstrap restored table'), findsOneWidget);
    expect(find.text('Last bootstrap restored row count'), findsOneWidget);
    expect(find.text('Last sync duration'), findsOneWidget);
    expect(find.text('Stale syncing recovered count'), findsOneWidget);

    // Verify correct formatted/raw values are shown
    expect(find.text('3'), findsOneWidget); // last pushed batch count
    expect(find.text('15'), findsOneWidget); // total pushed operations
    expect(find.text('2'), findsOneWidget); // last pull page count
    final restoredTableRow = find.ancestor(
      of: find.text('Last bootstrap restored table'),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: restoredTableRow, matching: find.text('dhikr_logs')),
      findsOneWidget,
    ); // last restored table
    expect(find.text('120'), findsOneWidget); // last restored table row count
    expect(find.text('750 ms'), findsOneWidget); // formatted last sync duration
    expect(find.text('5'), findsOneWidget); // stale syncing recovered count

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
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

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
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

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Sync Diagnostics reactively shows updated pending count after database write',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);

      await tester.pumpWidget(
        _TestApp(
          database: database,
          pushRunner: () async => const SyncPushRunResult.noOp(),
          pullRunner: () async =>
              const SyncPullRunResult.noOp(serverCursor: 'cursor'),
        ),
      );
      await tester.pumpAndSettle();

      // Initially pending is 0
      expect(_findDiagnosticValue('Total pending outbox'), findsOneWidget);
      expect(
        tester.widget<Text>(_findDiagnosticValue('Total pending outbox')).data,
        '0',
      );

      // Insert a pending operation directly into outbox
      await database
          .into(database.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: const Value('op-id-1'),
              operationId: const Value('op-id-1'),
              recordTableName: 'app_settings',
              recordRemoteId: '499e0db9-19ec-45cb-ac6f-f2360f098fc0',
              operationType: 'upsert',
              payloadJson: '{}',
              status: const Value(SyncOutboxStatuses.pending),
              createdAt: Value(DateTime.now().toUtc()),
            ),
          );

      // Let the stream emit and rebuild the widget
      await tester.pump();
      await tester.pumpAndSettle();

      // Now it should show 1 reactively
      expect(_findDiagnosticValue('Total pending outbox'), findsOneWidget);
      expect(
        tester.widget<Text>(_findDiagnosticValue('Total pending outbox')).data,
        '1',
      );

      // Clean up to avoid timer leaks
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Pull-to-refresh triggers diagnostics refresh', (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    var refreshCalled = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          syncRunPushOnceProvider.overrideWithValue(
            () async => const SyncPushRunResult.noOp(),
          ),
          syncRunPullOnceProvider.overrideWithValue(
            () async => const SyncPullRunResult.noOp(serverCursor: 'cursor'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, child) {
                return PremiumPageScaffold(
                  onRefresh: () async {
                    refreshCalled = true;
                  },
                  children: const [DebugDataCard()],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Trigger pull-to-refresh
    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pump(); // start animation
    await tester.pump(const Duration(seconds: 1)); // wait for animation
    await tester.pumpAndSettle();

    expect(refreshCalled, isTrue);

    // Clean up
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Force Push completion refreshes displayed diagnostics count immediately',
    (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);

      // Start with 1 pending outbox operation in DB
      await database
          .into(database.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              id: const Value('op-id-1'),
              operationId: const Value('op-id-1'),
              recordTableName: 'app_settings',
              recordRemoteId: '499e0db9-19ec-45cb-ac6f-f2360f098fc0',
              operationType: 'upsert',
              payloadJson: '{}',
              status: const Value(SyncOutboxStatuses.pending),
              createdAt: Value(DateTime.now().toUtc()),
            ),
          );

      await tester.pumpWidget(
        _TestApp(
          database: database,
          pushRunner: () async {
            // When push runs, it clears the pending outbox
            await database.delete(database.syncOutbox).go();
            return const SyncPushRunResult(
              status: SyncPushRunStatus.pushed,
              selectedCount: 1,
              acceptedCount: 1,
              conflictCount: 0,
              rejectedCount: 0,
            );
          },
          pullRunner: () async =>
              const SyncPullRunResult.noOp(serverCursor: 'cursor'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial count is 1
      expect(_findDiagnosticValue('Total pending outbox'), findsOneWidget);
      expect(
        tester.widget<Text>(_findDiagnosticValue('Total pending outbox')).data,
        '1',
      );

      // Tap Force Push
      await _tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Force Push'),
      );
      await tester.pumpAndSettle();

      // Verify count becomes 0 immediately after push finishes
      expect(_findDiagnosticValue('Total pending outbox'), findsOneWidget);
      expect(
        tester.widget<Text>(_findDiagnosticValue('Total pending outbox')).data,
        '0',
      );

      // Clean up
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('Failed Force Push does not leave status stuck on Running', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          throw Exception('network timeout');
        },
        pullRunner: () async =>
            const SyncPullRunResult.noOp(serverCursor: 'cursor'),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Force Push
    await _tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, 'Force Push'),
    );

    // Pump frames to verify the loading state shows up during execution
    await tester.pump();
    await tester.pump();
    expect(find.text('Running'), findsOneWidget);

    // Advanced clock to execute the async throw and let the try-catch-finally block finish
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    // Verify status is updated to Failure and contains the error message
    expect(find.text('Running'), findsNothing);
    expect(find.text('Failure'), findsOneWidget);
    expect(
      find.text('Last push result: Push failed: Exception: network timeout'),
      findsOneWidget,
    );

    // Clean up
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('Current user ID and device ID display updates reactively', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      _TestApp(
        database: database,
        pushRunner: () async => const SyncPushRunResult.noOp(),
        pullRunner: () async =>
            const SyncPullRunResult.noOp(serverCursor: 'cursor'),
      ),
    );
    await tester.pumpAndSettle();

    // Initially None
    expect(find.text('None'), findsWidgets);

    // Write user ID and device ID to metadata table
    final metadataDao = SyncMetadataDao(database);
    await metadataDao.setValue(SyncMetadataKeys.currentUserId, 'new-user-123');
    await metadataDao.setValue(SyncMetadataKeys.deviceId, 'new-device-456');

    // Pump to let streams emit and update UI reactively
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('new-user-123'), findsOneWidget);
    expect(find.text('new-device-456'), findsOneWidget);

    // Clean up
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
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

Finder _findDiagnosticValue(String label) {
  return find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
    matching: find.byWidgetPredicate(
      (widget) => widget is Text && widget.data != label,
    ),
  );
}
