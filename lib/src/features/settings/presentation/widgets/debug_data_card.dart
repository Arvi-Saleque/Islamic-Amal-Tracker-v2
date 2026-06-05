import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../../../core/sync/application/sync_engine.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../reminders/presentation/reminder_diagnostics_screen.dart';
import '../../../stats/data/april_2026_demo_seed.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/settings_repository.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';

class DebugDataCard extends ConsumerStatefulWidget {
  const DebugDataCard({super.key});

  @override
  ConsumerState<DebugDataCard> createState() => _DebugDataCardState();
}

class _DebugDataCardState extends ConsumerState<DebugDataCard> {
  bool _isLoading = false;
  bool _done = false;
  bool _isPhase6SmokeLoading = false;
  bool _phase6SmokeDone = false;
  bool _isBatchSeeding = false;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    final tokens = context.tokens;
    final manualPush = ref.watch(phase6ManualPushControllerProvider);

    return SettingsSectionCard(
      title: 'Developer Tools',
      child: Column(
        children: [
          SettingsActionTile(
            icon: _done
                ? Icons.check_circle_outline_rounded
                : Icons.data_array_rounded,
            title: 'Seed April 2026 Demo Data',
            subtitle: _done
                ? 'Data seeded successfully - check Stats & Progress.'
                : 'Insert 30 days of realistic test data for April 2026.',
            accent: _done ? tokens.successColor : tokens.primaryAccent,
            trailing: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                    ),
                  )
                : null,
            onTap: _isLoading ? () {} : _runSeed,
          ),
          const Divider(height: AppSpacing.lg),
          SettingsActionTile(
            icon: Icons.bug_report_rounded,
            title: 'Reminder Alarm Diagnostics',
            subtitle:
                'Inspect rules, native alarms, local notifications, and pending actions.',
            accent: tokens.warningColor,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReminderDiagnosticsScreen(),
                ),
              );
            },
          ),
          const Divider(height: AppSpacing.lg),
          SettingsActionTile(
            icon: _phase6SmokeDone
                ? Icons.check_circle_outline_rounded
                : Icons.science_outlined,
            title: 'Create Phase 6 Smoke Rows',
            subtitle: _phase6SmokeDone
                ? 'Created app_settings, tracker_categories, and tracker_items outbox rows.'
                : 'Creates one category, one item, and one app setting through repositories.',
            accent: _phase6SmokeDone ? tokens.successColor : tokens.infoColor,
            trailing: _isPhase6SmokeLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                    ),
                  )
                : null,
            onTap: _isPhase6SmokeLoading ? () {} : _runPhase6SmokeSeed,
          ),
          const Divider(height: AppSpacing.lg),
          SettingsActionTile(
            icon: Icons.library_add_rounded,
            title: 'Seed 120 Pending Outbox Ops',
            subtitle: 'Inserts 120 atomic app settings outbox operations (Test A pagination).',
            accent: tokens.primaryAccent,
            trailing: _isBatchSeeding
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                    ),
                  )
                : null,
            onTap: _isBatchSeeding ? () {} : () => _runPhase6BatchSeed(120),
          ),
          const Divider(height: AppSpacing.lg),
          SettingsActionTile(
            icon: Icons.playlist_add_rounded,
            title: 'Seed 60 Pending Outbox Ops',
            subtitle: 'Inserts 60 atomic app settings outbox operations (Test B failure).',
            accent: tokens.warningColor,
            trailing: _isBatchSeeding
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                    ),
                  )
                : null,
            onTap: _isBatchSeeding ? () {} : () => _runPhase6BatchSeed(60),
          ),
          const Divider(height: AppSpacing.lg),
          manualPush.when(
            data: (state) => _Phase6PushSyncPanel(
              state: state,
              isRunning: false,
              onForcePush: _runForcePush,
              onForcePull: _runForcePull,
              onForceSync: _runForceSync,
              onForceBootstrapRestore: _runForceBootstrapRestore,
              onRunRestoreEligibilityCheck: _runRestoreEligibilityCheck,
              onClearRestoreMetadataOnly: _clearRestoreMetadataOnly,
              onClearFailedOutboxRows: _clearFailedOutboxRows,
              onExportRestoreDiagnostics: _exportRestoreDiagnostics,
            ),
            loading: () => _Phase6PushSyncPanel(
              state: manualPush.asData?.value,
              isRunning: true,
              onForcePush: () {},
              onForcePull: () {},
              onForceSync: () {},
              onForceBootstrapRestore: () {},
              onRunRestoreEligibilityCheck: () {},
              onClearRestoreMetadataOnly: () {},
              onClearFailedOutboxRows: () {},
              onExportRestoreDiagnostics: () {},
            ),
            error: (_, _) => const _Phase6PushErrorPanel(),
          ),
        ],
      ),
    );
  }

  Future<void> _runSeed() async {
    if (_isLoading || _done) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(april2026DemoSeedProvider).seedApril2026DemoData();
      if (mounted) {
        setState(() {
          _done = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Seed error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _runForcePush() async {
    await ref.read(phase6ManualPushControllerProvider.notifier).forcePush();
    final result = ref.read(phase6ManualPushControllerProvider).asData?.value;
    final summary = result?.lastResult?.summary;
    if (!mounted || summary == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _runForcePull() async {
    await ref.read(phase6ManualPushControllerProvider.notifier).forcePull();
    final result = ref.read(phase6ManualPushControllerProvider).asData?.value;
    final summary = result?.lastPullResult?.summary;
    if (!mounted || summary == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _runForceSync() async {
    await ref.read(phase6ManualPushControllerProvider.notifier).forceSync();
    final result = ref.read(phase6ManualPushControllerProvider).asData?.value;
    final pushSummary = result?.lastResult?.summary;
    final pullSummary = result?.lastPullResult?.summary;
    final summary = [
      if (pushSummary != null) 'Push: $pushSummary',
      if (pullSummary != null) 'Pull: $pullSummary',
    ].join(' | ');
    if (!mounted || summary.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(summary), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _runForceBootstrapRestore() async {
    await ref
        .read(phase6ManualPushControllerProvider.notifier)
        .forceBootstrapRestore();
    final message = ref
        .read(phase6ManualPushControllerProvider)
        .asData
        ?.value
        .lastRestoreActionMessage;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _runRestoreEligibilityCheck() async {
    await ref
        .read(phase6ManualPushControllerProvider.notifier)
        .runRestoreEligibilityCheck();
    final message = ref
        .read(phase6ManualPushControllerProvider)
        .asData
        ?.value
        .lastRestoreActionMessage;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _clearRestoreMetadataOnly() async {
    await ref
        .read(phase6ManualPushControllerProvider.notifier)
        .clearRestoreMetadataOnly();
    final message = ref
        .read(phase6ManualPushControllerProvider)
        .asData
        ?.value
        .lastRestoreActionMessage;
    if (!mounted || message == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _clearFailedOutboxRows() async {
    final dao = ref.read(syncOutboxDaoProvider);
    final count = await dao.deletePermanentlyFailedOperations();
    ref.invalidate(phase6ManualPushControllerProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted $count permanently failed outbox rows.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _exportRestoreDiagnostics() async {
    final diagnostics = await ref
        .read(phase6ManualPushControllerProvider.notifier)
        .exportRestoreDiagnostics();
    await Clipboard.setData(ClipboardData(text: diagnostics));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Restore diagnostics copied without sync payloads.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _runPhase6SmokeSeed() async {
    if (_isPhase6SmokeLoading) return;
    setState(() => _isPhase6SmokeLoading = true);

    try {
      final suffix = DateTime.now().toUtc().millisecondsSinceEpoch;
      final trackerRepository = ref.read(trackerRepositoryProvider);
      final settingsRepository = ref.read(settingsRepositoryProvider);

      final categoryId = await trackerRepository.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Phase 6 smoke category $suffix',
        iconKey: 'science',
        colorToken: 'amal',
      );
      await trackerRepository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: 'Phase 6 smoke item $suffix',
        trackerType: TrackerType.boolean,
        iconKey: 'science',
        colorToken: 'amal',
      );
      await settingsRepository.setSettingValue(
        'debug.phase6_smoke.$suffix',
        'created',
      );
      ref.invalidate(phase6ManualPushControllerProvider);

      if (!mounted) return;
      setState(() {
        _phase6SmokeDone = true;
        _isPhase6SmokeLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phase 6 smoke rows queued for push.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPhase6SmokeLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Phase 6 smoke error: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _runPhase6BatchSeed(int count) async {
    if (_isBatchSeeding) return;
    setState(() => _isBatchSeeding = true);

    try {
      final settingsRepository = ref.read(settingsRepositoryProvider);
      final suffix = DateTime.now().toUtc().millisecondsSinceEpoch;

      final values = <String, String>{};
      for (int i = 0; i < count; i++) {
        values['debug.batch_seed_${count}_$i.$suffix'] = 'value_$i';
      }

      await settingsRepository.setSettingValuesAtomic(values);
      ref.invalidate(phase6ManualPushControllerProvider);

      if (!mounted) return;
      setState(() => _isBatchSeeding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Seeded $count atomic outbox operations.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isBatchSeeding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Seeding failed: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _Phase6PushSyncPanel extends StatelessWidget {
  const _Phase6PushSyncPanel({
    required this.state,
    required this.isRunning,
    required this.onForcePush,
    required this.onForcePull,
    required this.onForceSync,
    required this.onForceBootstrapRestore,
    required this.onRunRestoreEligibilityCheck,
    required this.onClearRestoreMetadataOnly,
    required this.onClearFailedOutboxRows,
    required this.onExportRestoreDiagnostics,
  });

  final Phase6ManualPushState? state;
  final bool isRunning;
  final VoidCallback onForcePush;
  final VoidCallback onForcePull;
  final VoidCallback onForceSync;
  final VoidCallback onForceBootstrapRestore;
  final VoidCallback onRunRestoreEligibilityCheck;
  final VoidCallback onClearRestoreMetadataOnly;
  final VoidCallback onClearFailedOutboxRows;
  final VoidCallback onExportRestoreDiagnostics;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final counts = state?.counts;
    final result = state?.lastResult;
    final pullResult = state?.lastPullResult;
    final diagnostics = state?.diagnostics;
    final bootstrapCounts = state?.bootstrapTableCounts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sync Diagnostics',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _DiagnosticRow(
          label: 'Status',
          value: isRunning ? 'Running' : _formatSyncStatus(result, pullResult),
        ),
        _DiagnosticRow(
          label: 'Total pending outbox',
          value: '${diagnostics?.totalPendingOutboxCount ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Stale syncing recovered count',
          value: '${state?.staleSyncingRecoveredCount ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Phase 6 pending',
          value:
              '${diagnostics?.phase6PendingOutboxCount ?? counts?.pending ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Unsupported pending',
          value: '${(diagnostics?.totalPendingOutboxCount ?? 0) - (diagnostics?.phase6PendingOutboxCount ?? counts?.pending ?? 0)}',
        ),
        _DiagnosticRow(label: 'Failed', value: '${counts?.failed ?? 0}'),
        _DiagnosticRow(label: 'Conflicts', value: '${counts?.conflict ?? 0}'),
        _DiagnosticRow(
          label: 'Pending tables',
          value: _formatCounts(diagnostics?.pendingTableCounts),
        ),
        _DiagnosticRow(
          label: 'Operation types',
          value: _formatCounts(diagnostics?.pendingOperationTypeCounts),
        ),
        _DiagnosticRow(
          label: 'Last push attempt',
          value: _formatDateTime(state?.lastPushAttemptAt),
        ),
        _DiagnosticRow(
          label: 'Last push success',
          value: _formatDateTime(state?.lastPushSuccessAt),
        ),
        _DiagnosticRow(
          label: 'Push batch size',
          value: '${state?.pushBatchSize ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Last pushed batch count',
          value: state?.lastPushedBatchCount?.toString() ?? 'None',
        ),
        _DiagnosticRow(
          label: 'Total pushed operations',
          value: state?.totalPushedOperations?.toString() ?? 'None',
        ),
        _DiagnosticRow(
          label: 'Last pull cursor',
          value: _formatMetadataValue(state?.lastPullCursor),
        ),
        _DiagnosticRow(
          label: 'Current last_pull_cursor exists',
          value: state?.lastPullCursorExists == true ? 'yes' : 'no',
        ),
        _DiagnosticRow(
          label: 'Last pull attempt',
          value: _formatDateTime(state?.lastPullAttemptAt),
        ),
        _DiagnosticRow(
          label: 'Last pull success',
          value: _formatDateTime(state?.lastPullSuccessAt),
        ),
        _DiagnosticRow(
          label: 'Last pull page count',
          value: state?.lastPullPageCount?.toString() ?? 'None',
        ),
        _DiagnosticRow(
          label: 'Last sync success',
          value: _formatDateTime(state?.lastSyncSuccessAt),
        ),
        _DiagnosticRow(
          label: 'Last sync duration',
          value: _formatSyncDuration(state?.lastSyncDurationMs),
        ),
        _DiagnosticRow(
          label: 'Last full restore at',
          value: _formatDateTime(state?.lastFullRestoreAt),
        ),
        _DiagnosticRow(
          label: 'Last bootstrap restore status',
          value: _formatMetadataValue(state?.lastBootstrapRestoreStatus),
        ),
        _DiagnosticRow(
          label: 'Last bootstrap restore error',
          value: _formatMetadataValue(state?.lastBootstrapRestoreError),
        ),
        _DiagnosticRow(
          label: 'Last bootstrap restored table',
          value: _formatMetadataValue(state?.lastBootstrapRestoredTable),
        ),
        _DiagnosticRow(
          label: 'Last bootstrap restored row count',
          value: state?.lastBootstrapRestoredRowCount?.toString() ?? 'None',
        ),
        _DiagnosticRow(
          label: 'Bootstrap app_settings rows',
          value: '${bootstrapCounts?.appSettings ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Bootstrap tracker_categories rows',
          value: '${bootstrapCounts?.trackerCategories ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Bootstrap tracker_items rows',
          value: '${bootstrapCounts?.trackerItems ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Current user ID',
          value: _formatMetadataValue(state?.currentUserId),
        ),
        _DiagnosticRow(
          label: 'Device ID',
          value: _formatMetadataValue(state?.deviceId),
        ),

        _DiagnosticRow(
          label: 'Conflict count',
          value: '${counts?.conflict ?? 0}',
        ),
        if (state?.lastBootstrapRestoreEligibilityState != null)
          _DiagnosticRow(
            label: 'Last restore eligibility',
            value: state!.lastBootstrapRestoreEligibilityState!,
          ),
        if (result != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Last push result: ${result.summary}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
        ],
        if (pullResult != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Last pull result: ${pullResult.summary}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
        ],
        if (diagnostics?.lastSafeErrorMessage != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Last safe error: ${diagnostics!.lastSafeErrorMessage}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
              height: AppLineHeights.normal,
            ),
          ),
        ],
        if (state?.lastRestoreActionMessage != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            state!.lastRestoreActionMessage!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (isRunning)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(tokens.primaryAccent),
              ),
            ),
          ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: isRunning ? null : onForcePush,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Force Push'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onForcePull,
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text('Force Pull'),
            ),
            FilledButton.icon(
              onPressed: isRunning ? null : onForceSync,
              icon: const Icon(Icons.sync_rounded),
              label: const Text('Force Sync'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onForceBootstrapRestore,
              icon: const Icon(Icons.restore_rounded),
              label: const Text('Force Bootstrap Restore'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onRunRestoreEligibilityCheck,
              icon: const Icon(Icons.rule_rounded),
              label: const Text('Run Restore Eligibility Check'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onClearRestoreMetadataOnly,
              icon: const Icon(Icons.warning_amber_rounded),
              label: const Text('Clear Restore Metadata Only - Dangerous'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onClearFailedOutboxRows,
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text('Clear Failed Outbox Rows'),
            ),
            OutlinedButton.icon(
              onPressed: isRunning ? null : onExportRestoreDiagnostics,
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Export Restore Diagnostics'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Phase6PushErrorPanel extends StatelessWidget {
  const _Phase6PushErrorPanel();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Unable to load Phase 6 sync diagnostics.',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.error,
        height: AppLineHeights.normal,
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  const _DiagnosticRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              softWrap: true,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatCounts(List<Phase6OutboxValueCount>? values) {
  if (values == null || values.isEmpty) return 'None';
  return values.map((value) => value.label).join(', ');
}

String _formatSyncStatus(
  Phase6ManualPushResult? pushResult,
  Phase7ManualPullResult? pullResult,
) {
  final pushFailed = pushResult?.status == SyncPushRunStatus.failed;
  final pullFailed = pullResult?.status == SyncPullRunStatus.failed;
  if (pushFailed || pullFailed) return 'Failure';

  final pushSkipped =
      pushResult?.status == SyncPushRunStatus.skippedOffline ||
      pushResult?.status == SyncPushRunStatus.skippedNoAuth ||
      pushResult?.status == SyncPushRunStatus.skippedNoDeviceId;
  final pullSkipped =
      pullResult?.status == SyncPullRunStatus.skippedOffline ||
      pullResult?.status == SyncPullRunStatus.skippedNoAuth ||
      pullResult?.status == SyncPullRunStatus.skippedNoDeviceId;
  if (pushSkipped || pullSkipped) return 'Failure';

  final pushSuccessful =
      pushResult?.status == SyncPushRunStatus.pushed ||
      pushResult?.status == SyncPushRunStatus.noOp;
  final pullSuccessful =
      pullResult?.status == SyncPullRunStatus.pulled ||
      pullResult?.status == SyncPullRunStatus.noOp;
  if (pushSuccessful || pullSuccessful) return 'Success';

  return 'Never run';
}

String _formatMetadataValue(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return 'None';
  return trimmed;
}

String _formatDateTime(DateTime? value) {
  if (value == null) return 'Never';
  final local = value.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String _formatSyncDuration(String? durationMsStr) {
  if (durationMsStr == null || durationMsStr.trim().isEmpty) return 'None';
  final ms = int.tryParse(durationMsStr);
  if (ms == null) return durationMsStr;
  if (ms < 1000) {
    return '$ms ms';
  }
  return '${(ms / 1000).toStringAsFixed(2)} s';
}
