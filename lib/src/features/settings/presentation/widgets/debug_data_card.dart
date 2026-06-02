import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/sync/application/phase6_manual_push_controller.dart';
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
          manualPush.when(
            data: (state) => _Phase6PushSyncPanel(
              state: state,
              isRunning: false,
              onForcePush: _runForcePush,
            ),
            loading: () => _Phase6PushSyncPanel(
              state: manualPush.asData?.value,
              isRunning: true,
              onForcePush: () {},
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
}

class _Phase6PushSyncPanel extends StatelessWidget {
  const _Phase6PushSyncPanel({
    required this.state,
    required this.isRunning,
    required this.onForcePush,
  });

  final Phase6ManualPushState? state;
  final bool isRunning;
  final VoidCallback onForcePush;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final counts = state?.counts;
    final result = state?.lastResult;
    final diagnostics = state?.diagnostics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DiagnosticRow(
          label: 'Total pending outbox',
          value: '${diagnostics?.totalPendingOutboxCount ?? 0}',
        ),
        _DiagnosticRow(
          label: 'Phase 6 pending',
          value:
              '${diagnostics?.phase6PendingOutboxCount ?? counts?.pending ?? 0}',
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
        if (result != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Last result: ${result.summary}',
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
        const SizedBox(height: AppSpacing.sm),
        SettingsActionTile(
          icon: Icons.cloud_upload_outlined,
          title: 'Force Push Sync',
          subtitle:
              'Push Phase 6 tables only: app settings, categories, and items.',
          accent: tokens.primaryAccent,
          trailing: isRunning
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
          onTap: isRunning ? () {} : onForcePush,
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

String _formatDateTime(DateTime? value) {
  if (value == null) return 'Never';
  final local = value.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
