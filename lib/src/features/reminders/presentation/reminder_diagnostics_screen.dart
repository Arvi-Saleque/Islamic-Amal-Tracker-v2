import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../data/reminder_diagnostics_service.dart';
import '../data/reminder_notification_service.dart';
import '../data/reminder_reliability_service.dart';

class ReminderDiagnosticsScreen extends ConsumerStatefulWidget {
  const ReminderDiagnosticsScreen({super.key});

  @override
  ConsumerState<ReminderDiagnosticsScreen> createState() =>
      _ReminderDiagnosticsScreenState();
}

class _ReminderDiagnosticsScreenState
    extends ConsumerState<ReminderDiagnosticsScreen> {
  late Future<ReminderDiagnosticsSnapshot> _snapshotFuture;

  @override
  void initState() {
    super.initState();
    _snapshotFuture = _loadSnapshot();
  }

  Future<ReminderDiagnosticsSnapshot> _loadSnapshot() {
    return ref.read(reminderDiagnosticsServiceProvider).buildSnapshot();
  }

  void _refresh() {
    setState(() {
      _snapshotFuture = _loadSnapshot();
    });
  }

  Future<void> _copy(ReminderDiagnosticsSnapshot snapshot) async {
    await Clipboard.setData(ClipboardData(text: snapshot.toPrettyJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reminder diagnostics copied'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _repairDuplicates() async {
    final fixedCount = await ref
        .read(reminderDiagnosticsServiceProvider)
        .repairDuplicateReminderRules();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Disabled $fixedCount duplicate reminder rules'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarm Diagnostics'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<ReminderDiagnosticsSnapshot>(
        future: _snapshotFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _DiagnosticsError(error: snapshot.error, onRetry: _refresh);
          }
          final data = snapshot.requireData;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _Header(
                snapshot: data,
                onCopy: () => _copy(data),
                onRepair: () {
                  _repairDuplicates();
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              const _QAModeSection(),
              const SizedBox(height: AppSpacing.lg),
              _ActiveAlarmSection(snapshot: data),
              const SizedBox(height: AppSpacing.lg),
              _StandardWakeSection(diagnostic: data.standardWake),
              const SizedBox(height: AppSpacing.lg),
              _WarningsSection(warnings: data.warnings),
              const SizedBox(height: AppSpacing.lg),
              _RulesSection(rules: data.rules),
              const SizedBox(height: AppSpacing.lg),
              _NativeAlarmsSection(alarms: data.nativeAlarms),
              const SizedBox(height: AppSpacing.lg),
              _LocalNotificationsSection(
                notifications: data.localNotifications,
              ),
              const SizedBox(height: AppSpacing.lg),
              _PendingActionsSection(actions: data.pendingNativeActions),
            ],
          );
        },
      ),
    );
  }
}

class _QAModeSection extends ConsumerWidget {
  const _QAModeSection();

  Future<void> _runTest(
    BuildContext context,
    WidgetRef ref,
    Future<bool> Function() testFn,
    String successMsg,
    String failMsg,
  ) async {
    final success = await testFn();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? successMsg : failMsg),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Card(
      elevation: 0,
      color: tokens.warningColor.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
        side: BorderSide(color: tokens.warningColor.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.science_rounded, color: tokens.warningColor),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Reminder QA Mode',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _runTest(
                    context,
                    ref,
                    () => ref
                        .read(reminderReliabilityServiceProvider)
                        .showGentleTest(
                          title: 'QA Gentle Test',
                          body: 'Fires in 2 minutes',
                        )
                        .then((r) => r.primaryDeliveryOk),
                    'Gentle test scheduled',
                    'Gentle test failed',
                  ),
                  icon: const Icon(
                    Icons.notifications_active_rounded,
                    size: 16,
                  ),
                  label: const Text('Test Gentle (2m)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.primaryAccent,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _runTest(
                    context,
                    ref,
                    () => ref
                        .read(reminderReliabilityServiceProvider)
                        .showSilentTest(
                          title: 'QA Silent Test',
                          body: 'Fires in 2 minutes without sound',
                        )
                        .then((r) => r.primaryDeliveryOk),
                    'Silent test scheduled',
                    'Silent test failed',
                  ),
                  icon: const Icon(Icons.notifications_off_rounded, size: 16),
                  label: const Text('Test Silent (2m)'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.textSecondary,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _runTest(
                    context,
                    ref,
                    () => ref
                        .read(reminderReliabilityServiceProvider)
                        .scheduleTestAlarm(
                          title: 'QA Strong Test',
                          body: 'Fires in 2 minutes',
                          dismissLabel: 'Dismiss',
                          snoozeLabel: 'Snooze',
                        ),
                    'Strong test scheduled',
                    'Strong test failed',
                  ),
                  icon: const Icon(Icons.alarm_add_rounded, size: 16),
                  label: const Text('Test Strong (2m)'),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.dangerColor,
                    foregroundColor: Colors.white,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _runTest(
                    context,
                    ref,
                    () => ref
                        .read(reminderReliabilityServiceProvider)
                        .cancelTestAlarm(),
                    'Test alarms cancelled',
                    'Failed to cancel',
                  ),
                  icon: const Icon(Icons.alarm_off_rounded, size: 16),
                  label: const Text('Cancel Test Alarm'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.snapshot,
    required this.onCopy,
    required this.onRepair,
  });

  final ReminderDiagnosticsSnapshot snapshot;
  final VoidCallback onCopy;
  final VoidCallback onRepair;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _SectionCard(
      title: 'Snapshot',
      child: Row(
        children: [
          Expanded(
            child: Text(
              snapshot.generatedAt.toIso8601String(),
              style: textTheme.bodyMedium,
            ),
          ),
          IconButton(
            tooltip: 'Repair duplicate rules',
            icon: const Icon(Icons.build_circle_outlined),
            onPressed: onRepair,
          ),
          IconButton(
            tooltip: 'Copy JSON',
            icon: const Icon(Icons.copy_rounded),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

class _ActiveAlarmSection extends StatelessWidget {
  const _ActiveAlarmSection({required this.snapshot});

  final ReminderDiagnosticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Active Alarm & System Status',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KeyValueRow(
            label: 'Exact Alarm Allowed',
            value: snapshot.exactAlarmAllowed ? 'Yes (Exact)' : 'No (Inexact)',
          ),
          _KeyValueRow(
            label: 'Native ID',
            value: snapshot.activeNativeAlarmId ?? 'none',
          ),
          _KeyValueRow(
            label: 'Base Rule ID',
            value: snapshot.activeBaseRuleId ?? 'none',
          ),
        ],
      ),
    );
  }
}

class _StandardWakeSection extends StatelessWidget {
  const _StandardWakeSection({required this.diagnostic});

  final StandardWakeDiagnostic diagnostic;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Silent/Gentle Standard Wake',
      child: diagnostic.hasData
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _KeyValueRow(
                  label: 'Scheduled At',
                  value: diagnostic.scheduledAt?.toIso8601String() ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Scheduled Rule ID',
                  value: diagnostic.lastStandardWakeRuleId ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Scheduled Notification ID',
                  value:
                      '${diagnostic.lastStandardWakeNotificationId ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Trigger At',
                  value: diagnostic.triggerAt?.toIso8601String() ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Schedule Error',
                  value: diagnostic.lastStandardWakeScheduleError ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Request Code',
                  value: '${diagnostic.lastStandardWakeRequestCode ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'PendingIntent Action',
                  value:
                      diagnostic.lastStandardWakePendingIntentAction ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Fired At',
                  value: diagnostic.firedAt?.toIso8601String() ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Fired Rule ID',
                  value: diagnostic.lastStandardWakeFiredRuleId ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Fired Notification ID',
                  value:
                      '${diagnostic.lastStandardWakeFiredNotificationId ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Fired Request Code',
                  value:
                      '${diagnostic.lastStandardWakeFiredRequestCode ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Fired Occurrence ID',
                  value: diagnostic.lastStandardWakeFiredOccurrenceId ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Fired Scheduled Trigger',
                  value:
                      diagnostic.firedScheduledTriggerAt?.toIso8601String() ??
                      'none',
                ),
                _KeyValueRow(
                  label: 'Was Interactive',
                  value:
                      '${diagnostic.lastStandardWakeWasInteractive ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Was Locked',
                  value: '${diagnostic.lastStandardWakeWasLocked ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Fallback Posted At',
                  value:
                      diagnostic.fallbackPostedAt?.toIso8601String() ?? 'none',
                ),
                _KeyValueRow(
                  label: 'Fallback Notification ID',
                  value:
                      '${diagnostic.lastStandardFallbackNotificationId ?? 'none'}',
                ),
                _KeyValueRow(
                  label: 'Fallback Error',
                  value: diagnostic.lastStandardFallbackError ?? 'none',
                ),
              ],
            )
          : const Text('No standard wake diagnostics recorded'),
    );
  }
}

class _WarningsSection extends StatelessWidget {
  const _WarningsSection({required this.warnings});

  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    return _SectionCard(
      title: 'Warnings',
      child: warnings.isEmpty
          ? const Text('No warnings')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: tokens.warningColor,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            warning,
                            style: TextStyle(color: colorScheme.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _RulesSection extends StatelessWidget {
  const _RulesSection({required this.rules});

  final List<ReminderRuleDiagnostic> rules;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Reminder Rules',
      child: rules.isEmpty
          ? const Text('No reminder rules')
          : Column(
              children: [
                for (final rule in rules)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(rule.rule.title),
                    subtitle: Text(
                      '${rule.rule.id} • ${rule.rule.deliveryMode}',
                    ),
                    childrenPadding: const EdgeInsets.only(
                      bottom: AppSpacing.md,
                    ),
                    children: [
                      _RuleDetails(rule: rule),
                      const SizedBox(height: AppSpacing.sm),
                      _OccurrencesList(occurrences: rule.occurrences),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _RuleDetails extends StatelessWidget {
  const _RuleDetails({required this.rule});

  final ReminderRuleDiagnostic rule;

  @override
  Widget build(BuildContext context) {
    final r = rule.rule;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _KeyValueRow(label: 'Active', value: '${rule.isActive}'),
        _KeyValueRow(label: 'Target', value: '${r.targetType}:${r.targetId}'),
        _KeyValueRow(label: 'Schedule', value: r.scheduleType),
        _KeyValueRow(label: 'Delivery', value: r.deliveryMode),
        _KeyValueRow(
          label: 'Channel ID',
          value: ReminderNotificationService.getChannelId(
            deliveryMode: r.deliveryMode,
            targetType: r.targetType,
            targetId: r.targetId,
            scheduleType: r.scheduleType,
            categoryId: r.categoryId,
          ),
        ),
        _KeyValueRow(label: 'Fixed Time', value: '${r.hour}:${r.minute}'),
        _KeyValueRow(
          label: 'Prayer',
          value:
              '${r.prayerName ?? r.anchorPrayer ?? 'none'} ${r.offsetMinutes ?? r.anchorOffset ?? 0}m',
        ),
        _KeyValueRow(label: 'Snooze', value: r.snoozePolicy),
      ],
    );
  }
}

class _OccurrencesList extends StatelessWidget {
  const _OccurrencesList({required this.occurrences});

  final List<ReminderOccurrenceDiagnostic> occurrences;

  @override
  Widget build(BuildContext context) {
    if (occurrences.isEmpty) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Text('No generated occurrences'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final occurrence in occurrences)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              [
                occurrence.scheduledAt.toIso8601String(),
                'date=${occurrence.dateStr}',
                if (occurrence.expectedNativeId != null)
                  'native=${occurrence.expectedNativeId}',
                if (occurrence.expectedLocalId != null)
                  'local=${occurrence.expectedLocalId}',
              ].join(' | '),
            ),
          ),
      ],
    );
  }
}

class _NativeAlarmsSection extends StatelessWidget {
  const _NativeAlarmsSection({required this.alarms});

  final List<NativeAlarmDiagnostic> alarms;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Native Alarms',
      child: alarms.isEmpty
          ? const Text('No native alarm metadata')
          : Column(
              children: [
                for (final alarm in alarms)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(alarm.ruleId),
                    subtitle: Text(
                      alarm.triggerAt?.toIso8601String() ?? 'none',
                    ),
                    childrenPadding: const EdgeInsets.only(
                      bottom: AppSpacing.md,
                    ),
                    children: [
                      _KeyValueRow(label: 'Title', value: alarm.title),
                      _KeyValueRow(label: 'Body', value: alarm.body),
                      _KeyValueRow(label: 'Payload', value: alarm.payload),
                      _KeyValueRow(
                        label: 'Snooze Minutes',
                        value: '${alarm.snoozeMinutes}',
                      ),
                      _KeyValueRow(
                        label: 'Dismiss Label',
                        value: alarm.dismissLabel,
                      ),
                      _KeyValueRow(
                        label: 'Snooze Label',
                        value: alarm.snoozeLabel,
                      ),
                      _KeyValueRow(
                        label: 'Active Set',
                        value: '${alarm.storedInActiveAlarmIds}',
                      ),
                      _KeyValueRow(
                        label: 'PendingIntent',
                        value: '${alarm.pendingIntentExists}',
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _LocalNotificationsSection extends StatelessWidget {
  const _LocalNotificationsSection({required this.notifications});

  final List<PendingNotificationDiagnostic> notifications;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Flutter Local Notifications',
      child: notifications.isEmpty
          ? const Text('No pending local notifications')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final notification in notifications)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      '#${notification.id} | ${notification.title ?? ''} | '
                      '${notification.payload ?? 'no payload'}',
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PendingActionsSection extends StatelessWidget {
  const _PendingActionsSection({required this.actions});

  final List<NativePendingActionDiagnostic> actions;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Pending Native Actions',
      child: actions.isEmpty
          ? const Text('No pending native actions')
          : Column(
              children: [
                for (final action in actions)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text('${action.action} • ${action.nativeRuleId}'),
                    subtitle: Text(
                      action.timestamp?.toIso8601String() ?? 'no timestamp',
                    ),
                    childrenPadding: const EdgeInsets.only(
                      bottom: AppSpacing.md,
                    ),
                    children: [
                      _KeyValueRow(label: 'Base ID', value: action.baseRuleId),
                      _KeyValueRow(
                        label: 'Native Executed',
                        value: '${action.executedByNative}',
                      ),
                      _KeyValueRow(
                        label: 'Snooze Minutes',
                        value: '${action.snoozeMinutes ?? 'none'}',
                      ),
                      _KeyValueRow(label: 'Raw', value: action.raw),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _DiagnosticsError extends StatelessWidget {
  const _DiagnosticsError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Unable to load diagnostics: $error'),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
