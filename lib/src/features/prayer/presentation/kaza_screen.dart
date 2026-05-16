import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../data/kaza_repository.dart';

final _selectedKazaDateProvider =
    NotifierProvider<_SelectedKazaDateController, DateTime>(
      _SelectedKazaDateController.new,
    );

class _SelectedKazaDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() =>
      state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));

  void nextDay() =>
      state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));

  void today() => state = AppDateUtils.dateOnly(DateTime.now());
}

class KazaScreen extends ConsumerWidget {
  const KazaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackers = ref.watch(kazaTrackersProvider);
    final selectedDate = ref.watch(_selectedKazaDateProvider);
    final kazaLogs = ref.watch(kazaLogsForDateProvider(selectedDate));

    return Scaffold(
      backgroundColor: context.tokens.surfaceMuted,
      body: SafeArea(
        child: trackers.when(
          data: (trackerList) => kazaLogs.when(
            data: (logs) => _KazaBody(
              trackers: trackerList,
              logs: logs,
              selectedDate: selectedDate,
            ),
            loading: () => const _KazaLoadingView(),
            error: (e, _) => _KazaErrorView(message: e.toString()),
          ),
          loading: () => const _KazaLoadingView(),
          error: (e, _) => _KazaErrorView(message: e.toString()),
        ),
      ),
    );
  }
}

class _KazaBody extends ConsumerWidget {
  const _KazaBody({
    required this.trackers,
    required this.logs,
    required this.selectedDate,
  });

  final List<KazaTracker> trackers;
  final List<KazaLog> logs;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final totalPending =
        trackers.fold<int>(0, (sum, t) => sum + t.pendingCount);
    final isToday = AppDateUtils.isSameDate(selectedDate, DateTime.now());

    Map<String, int> logCountByPrayer = {
      for (final log in logs) log.prayerName: log.count,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        _KazaHeader(),
        const SizedBox(height: AppSpacing.lg),
        _KazaSummaryCard(totalPending: totalPending),
        const SizedBox(height: AppSpacing.lg),
        _KazaDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        _KazaChecklistTitle(
          title: isToday ? l10n.kazaTodayMakeup : l10n.kazaTodayMakeup,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final tracker in _sortedTrackers(trackers))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _KazaPrayerRow(
              tracker: tracker,
              todayCount: logCountByPrayer[tracker.prayerName] ?? 0,
              selectedDate: selectedDate,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        _KazaEstimateCard(trackers: trackers),
        const SizedBox(height: AppSpacing.lg),
        _KazaEncouragementCard(),
      ],
    );
  }

  List<KazaTracker> _sortedTrackers(List<KazaTracker> trackers) {
    const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final sorted = List<KazaTracker>.from(trackers);
    sorted.sort((a, b) {
      final ai = order.indexOf(a.prayerName);
      final bi = order.indexOf(b.prayerName);
      return ai.compareTo(bi);
    });
    return sorted;
  }
}

// ─── Header ─────────────────────────────────────────────────────────────────

class _KazaHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          color: colorScheme.onSurface,
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.prayer.withValues(alpha: 0.12),
            border: Border.all(
              color: tokens.prayer.withValues(alpha: 0.35),
            ),
          ),
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              Icons.history_edu_rounded,
              color: tokens.prayer,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.kazaManager,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
              Text(
                l10n.kazaManagerSubtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Summary card ────────────────────────────────────────────────────────────

class _KazaSummaryCard extends StatelessWidget {
  const _KazaSummaryCard({required this.totalPending});

  final int totalPending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final allClear = totalPending == 0;

    return _panelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: allClear
                    ? tokens.success.withValues(alpha: 0.12)
                    : tokens.warning.withValues(alpha: 0.12),
                border: Border.all(
                  color: allClear
                      ? tokens.success.withValues(alpha: 0.3)
                      : tokens.warning.withValues(alpha: 0.3),
                ),
              ),
              child: SizedBox(
                width: 52,
                height: 52,
                child: Icon(
                  allClear
                      ? Icons.check_circle_outline_rounded
                      : Icons.hourglass_bottom_rounded,
                  color: allClear ? tokens.success : tokens.warning,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    allClear ? l10n.kazaAllClear : l10n.kazaTotalPending,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    allClear
                        ? l10n.kazaAllClearSubtitle
                        : l10n.kazaPendingPrayers(totalPending),
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: allClear ? tokens.success : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Date switcher ───────────────────────────────────────────────────────────

class _KazaDateSwitcher extends ConsumerWidget {
  const _KazaDateSwitcher({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return _panelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            _SquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.previousDay,
              onPressed: () => ref
                  .read(_selectedKazaDateProvider.notifier)
                  .previousDay(),
            ),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        color: tokens.prayer,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        isToday ? l10n.today : _shortDate(date),
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  if (!isToday) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: () =>
                          ref.read(_selectedKazaDateProvider.notifier).today(),
                      child: Text(l10n.goToToday),
                    ),
                  ],
                ],
              ),
            ),
            _SquareIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.nextDay,
              onPressed: isToday
                  ? null
                  : () => ref
                      .read(_selectedKazaDateProvider.notifier)
                      .nextDay(),
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

// ─── Checklist title ─────────────────────────────────────────────────────────

class _KazaChecklistTitle extends StatelessWidget {
  const _KazaChecklistTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: tokens.prayer,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

// ─── Prayer row ──────────────────────────────────────────────────────────────

class _KazaPrayerRow extends ConsumerWidget {
  const _KazaPrayerRow({
    required this.tracker,
    required this.todayCount,
    required this.selectedDate,
  });

  final KazaTracker tracker;
  final int todayCount;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final repo = ref.read(kazaRepositoryProvider);

    final prayerLabel = _prayerLabel(l10n, tracker.prayerName);
    final hasPending = tracker.pendingCount > 0;

    return _panelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prayer name + edit pending button
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tokens.prayer.withValues(alpha: 0.10),
                    border: Border.all(
                      color: tokens.prayer.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(
                    Icons.mosque_outlined,
                    size: 18,
                    color: tokens.prayer,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    prayerLabel,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showEditPendingDialog(context, ref),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 14,
                    color: tokens.prayer,
                  ),
                  label: Text(
                    l10n.kazaEditPending,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.prayer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Metrics row
            Row(
              children: [
                _MetricChip(
                  label: l10n.kazaPendingLabel,
                  value: '${tracker.pendingCount}',
                  color: hasPending ? tokens.warning : tokens.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                _MetricChip(
                  label: l10n.kazaCompletedLabel,
                  value: '${tracker.completedCount}',
                  color: tokens.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                _MetricChip(
                  label: l10n.kazaDailyTarget,
                  value: tracker.dailyTarget != null
                      ? '${tracker.dailyTarget}'
                      : '—',
                  color: tokens.prayer,
                  onTap: () => _showEditTargetDialog(context, ref),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Today's counter
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.kazaTodayLabel}: $todayCount',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                _CounterButton(
                  icon: Icons.remove_rounded,
                  enabled: todayCount > 0,
                  onPressed: () => repo.decrementKaza(
                    prayerName: tracker.prayerName,
                    date: selectedDate,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _CounterButton(
                  icon: Icons.add_rounded,
                  enabled: true,
                  onPressed: () => repo.incrementKaza(
                    prayerName: tracker.prayerName,
                    date: selectedDate,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _prayerLabel(AppLocalizations l10n, String name) {
    return switch (name) {
      'fajr' => l10n.fajr,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      _ => name,
    };
  }

  Future<void> _showEditPendingDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: tracker.pendingCount > 0 ? '${tracker.pendingCount}' : '',
    );

    final result = await showDialog<int>(
      context: context,
      builder: (context) => _KazaEditDialog(
        title: l10n.kazaEditPending,
        label: l10n.kazaPendingCount,
        hint: '0',
        errorText: l10n.kazaCountInvalid,
        allowEmpty: true,
        controller: controller,
      ),
    );

    if (result != null) {
      await ref
          .read(kazaRepositoryProvider)
          .setPendingCount(prayerName: tracker.prayerName, count: result);
    }
  }

  Future<void> _showEditTargetDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: tracker.dailyTarget != null ? '${tracker.dailyTarget}' : '',
    );

    final result = await showDialog<int?>(
      context: context,
      builder: (context) => _KazaEditDialog(
        title: l10n.kazaEditTarget,
        label: l10n.kazaDailyTarget,
        hint: l10n.kazaDailyTargetHint,
        errorText: l10n.kazaTargetInvalid,
        allowEmpty: true,
        controller: controller,
        nullable: true,
      ),
    );

    if (result != null || controller.text.isEmpty) {
      await ref.read(kazaRepositoryProvider).setDailyTarget(
        prayerName: tracker.prayerName,
        dailyTarget: result,
      );
    }
  }
}

// ─── Estimate card ───────────────────────────────────────────────────────────

class _KazaEstimateCard extends StatelessWidget {
  const _KazaEstimateCard({required this.trackers});

  final List<KazaTracker> trackers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final anyPending = trackers.any((t) => t.pendingCount > 0);
    if (!anyPending) return const SizedBox.shrink();

    const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final sorted = List<KazaTracker>.from(trackers)
      ..sort((a, b) => order.indexOf(a.prayerName).compareTo(
            order.indexOf(b.prayerName),
          ));

    return _panelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.timeline_rounded, color: tokens.prayer, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.kazaEstimate,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final tracker in sorted)
              if (tracker.pendingCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _EstimateRow(tracker: tracker),
                ),
          ],
        ),
      ),
    );
  }
}

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({required this.tracker});

  final KazaTracker tracker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final prayerLabel = switch (tracker.prayerName) {
      'fajr' => l10n.fajr,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      _ => tracker.prayerName,
    };

    String estimateText;
    if (tracker.dailyTarget == null || tracker.dailyTarget! <= 0) {
      estimateText = l10n.kazaEstimateNoTarget;
    } else {
      final days = (tracker.pendingCount / tracker.dailyTarget!).ceil();
      estimateText = l10n.kazaEstimateDays(days);
    }

    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            prayerLabel,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        Expanded(
          child: Text(
            estimateText,
            style: textTheme.bodySmall?.copyWith(
              color: tracker.dailyTarget != null
                  ? tokens.prayer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Encouragement card ──────────────────────────────────────────────────────

class _KazaEncouragementCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.prayer.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: tokens.prayer.withValues(alpha: 0.18),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.volunteer_activism_rounded,
              color: tokens.prayer,
              size: 22,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l10n.kazaEncouragement,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Edit dialog ─────────────────────────────────────────────────────────────

class _KazaEditDialog extends StatefulWidget {
  const _KazaEditDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.errorText,
    required this.allowEmpty,
    required this.controller,
    this.nullable = false,
  });

  final String title;
  final String label;
  final String hint;
  final String errorText;
  final bool allowEmpty;
  final TextEditingController controller;
  final bool nullable;

  @override
  State<_KazaEditDialog> createState() => _KazaEditDialogState();
}

class _KazaEditDialogState extends State<_KazaEditDialog> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colorScheme.surface,
      title: Text(widget.title),
      content: TextField(
        controller: widget.controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
          errorText: _error,
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }

  void _submit() {
    final text = widget.controller.text.trim();
    if (text.isEmpty && widget.nullable) {
      Navigator.of(context).pop<int?>(null);
      return;
    }
    final value = int.tryParse(text);
    if (value == null || (!widget.allowEmpty && value < 0)) {
      setState(() => _error = widget.errorText);
      return;
    }
    Navigator.of(context).pop<int>(value);
  }
}

// ─── Shared widgets ──────────────────────────────────────────────────────────

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final chip = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: chip);
    }
    return chip;
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: enabled ? onPressed : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled
              ? tokens.prayer.withValues(alpha: 0.12)
              : colorScheme.surfaceContainerHighest,
          border: Border.all(
            color: enabled
                ? tokens.prayer.withValues(alpha: 0.3)
                : colorScheme.outlineVariant,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? tokens.prayer : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IconButton(
      icon: Icon(icon),
      tooltip: tooltip,
      onPressed: onPressed,
      color: onPressed != null
          ? colorScheme.onSurface
          : colorScheme.onSurfaceVariant,
    );
  }
}

// ─── Loading / error states ──────────────────────────────────────────────────

class _KazaLoadingView extends StatelessWidget {
  const _KazaLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _KazaErrorView extends StatelessWidget {
  const _KazaErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Text(message, style: textTheme.bodyMedium),
    );
  }
}

// ─── Shared helpers ──────────────────────────────────────────────────────────

Widget _panelCard(BuildContext context, {required Widget child}) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return DecoratedBox(
    decoration: BoxDecoration(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: tokens.outlineSubtle),
      boxShadow: [
        BoxShadow(
          color: colorScheme.shadow.withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}
