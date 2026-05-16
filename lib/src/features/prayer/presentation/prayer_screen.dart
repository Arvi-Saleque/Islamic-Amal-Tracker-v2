import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../data/prayer_repository.dart';

final selectedPrayerDateProvider =
    NotifierProvider<_SelectedPrayerDateController, DateTime>(
      _SelectedPrayerDateController.new,
    );

class _SelectedPrayerDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
  }

  void today() {
    state = AppDateUtils.dateOnly(DateTime.now());
  }
}

final prayerScreenBootstrapProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  await ref.watch(databaseSeedProvider.future);
  await ref.watch(prayerRepositoryProvider).ensurePrayerLogsForDate(date);
});

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerScreenBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedPrayerDateProvider);
    final bootstrap = ref.watch(prayerScreenBootstrapProvider(selectedDate));
    final logs = ref.watch(prayerScreenLogsProvider(selectedDate));
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.surfaceMuted,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            const _PrayerHeader(),
            const SizedBox(height: AppSpacing.lg),
            _PrayerDateSwitcher(date: selectedDate),
            const SizedBox(height: AppSpacing.lg),
            bootstrap.when(
              data: (_) => logs.when(
                data: (prayerLogs) {
                  final orderedLogs = _sortPrayerLogs(prayerLogs);

                  return _PrayerDashboard(logs: orderedLogs);
                },
                error: (error, _) =>
                    _PrayerErrorCard(message: error.toString()),
                loading: () => const _PrayerLoadingCard(),
              ),
              error: (error, _) => _PrayerErrorCard(message: error.toString()),
              loading: () => const _PrayerLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerHeader extends StatelessWidget {
  const _PrayerHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.prayer.withValues(alpha: 0.12),
            border: Border.all(color: tokens.outlineSubtle),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.mosque_rounded, color: tokens.prayer),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prayer,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.prayer,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.prayerSubtitle,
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

class _PrayerDateSwitcher extends ConsumerWidget {
  const _PrayerDateSwitcher({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            IconButton(
              onPressed: () =>
                  ref.read(selectedPrayerDateProvider.notifier).previousDay(),
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: l10n.previousDay,
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    isToday ? l10n.today : _formatDate(date),
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (!isToday) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: () =>
                          ref.read(selectedPrayerDateProvider.notifier).today(),
                      child: Text(l10n.goToToday),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: () =>
                  ref.read(selectedPrayerDateProvider.notifier).nextDay(),
              icon: const Icon(Icons.chevron_right_rounded),
              tooltip: l10n.nextDay,
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerDashboard extends StatelessWidget {
  const _PrayerDashboard({required this.logs});

  final List<PrayerLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final completeFard = logs
        .where((log) => log.fardStatus == FardStatus.prayed.value)
        .length;
    final kaza = logs
        .where((log) => log.fardStatus == FardStatus.kaza.value)
        .length;
    final missed = logs
        .where((log) => log.fardStatus == FardStatus.missed.value)
        .length;
    final progress = logs.isEmpty ? 0.0 : completeFard / logs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PrayerProgressCard(
          completed: completeFard,
          total: logs.length,
          kaza: kaza,
          missed: missed,
          progress: progress,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.prayerChecklist,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final log in logs) ...[
          _PrayerLogCard(log: log),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _PrayerProgressCard extends StatelessWidget {
  const _PrayerProgressCard({
    required this.completed,
    required this.total,
    required this.kaza,
    required this.missed,
    required this.progress,
  });

  final int completed;
  final int total;
  final int kaza;
  final int missed;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.prayerProgress,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: textTheme.headlineSmall?.copyWith(
                    color: tokens.prayer,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            RichText(
              text: TextSpan(
                style: textTheme.headlineMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
                children: [
                  TextSpan(text: '$completed'),
                  TextSpan(
                    text: '/$total ',
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: l10n.fardComplete,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress,
                color: tokens.prayer,
                backgroundColor: tokens.outlineSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _PrayerMetricChip(label: l10n.kaza, value: '$kaza'),
                _PrayerMetricChip(label: l10n.missed, value: '$missed'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerMetricChip extends StatelessWidget {
  const _PrayerMetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.prayer.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          '$label: $value',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PrayerLogCard extends ConsumerWidget {
  const _PrayerLogCard({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final fardStatus = _fardStatusFromValue(log.fardStatus);
    final punctualityStatus = _punctualityStatusFromValue(
      log.punctualityStatus,
    );
    final jamaatStatus = _jamaatStatusFromValue(log.jamaatStatus);
    final isFardPrayed = fardStatus == FardStatus.prayed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _statusColor(
                    context,
                    fardStatus,
                  ).withValues(alpha: 0.14),
                  foregroundColor: _statusColor(context, fardStatus),
                  child: Icon(_statusIcon(fardStatus)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _prayerNameLabel(l10n, log.prayerName),
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.fardRakat(log.fardRakat),
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _showPrayerNoteSheet(context, ref, log),
                  icon: Icon(
                    log.note == null || log.note!.trim().isEmpty
                        ? Icons.note_add_outlined
                        : Icons.sticky_note_2_rounded,
                    color: log.note == null || log.note!.trim().isEmpty
                        ? colorScheme.onSurfaceVariant
                        : tokens.prayer,
                  ),
                  tooltip: l10n.note,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.fard,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _FardChoiceChip(
                  label: l10n.onTime,
                  selected:
                      isFardPrayed &&
                      punctualityStatus == PunctualityStatus.onTime,
                  onSelected: () => _updateFard(
                    ref,
                    log,
                    FardStatus.prayed,
                    punctuality: PunctualityStatus.onTime,
                    jamaat: jamaatStatus == JamaatStatus.notApplicable
                        ? JamaatStatus.congregation
                        : jamaatStatus,
                  ),
                ),
                _FardChoiceChip(
                  label: l10n.late,
                  selected:
                      isFardPrayed &&
                      punctualityStatus == PunctualityStatus.lateWithinTime,
                  onSelected: () => _updateFard(
                    ref,
                    log,
                    FardStatus.prayed,
                    punctuality: PunctualityStatus.lateWithinTime,
                    jamaat: jamaatStatus == JamaatStatus.notApplicable
                        ? JamaatStatus.alone
                        : jamaatStatus,
                  ),
                ),
                _FardChoiceChip(
                  label: l10n.kaza,
                  selected: fardStatus == FardStatus.kaza,
                  onSelected: () => _updateFard(ref, log, FardStatus.kaza),
                ),
                _FardChoiceChip(
                  label: l10n.missed,
                  selected: fardStatus == FardStatus.missed,
                  onSelected: () => _updateFard(ref, log, FardStatus.missed),
                ),
                _FardChoiceChip(
                  label: l10n.excused,
                  selected: fardStatus == FardStatus.excused,
                  onSelected: () => _updateFard(ref, log, FardStatus.excused),
                ),
              ],
            ),
            if (isFardPrayed) ...[
              const SizedBox(height: AppSpacing.md),
              SegmentedButton<JamaatStatus>(
                segments: [
                  ButtonSegment(
                    value: JamaatStatus.congregation,
                    icon: const Icon(Icons.groups_rounded),
                    label: Text(l10n.congregation),
                  ),
                  ButtonSegment(
                    value: JamaatStatus.alone,
                    icon: const Icon(Icons.person_rounded),
                    label: Text(l10n.alone),
                  ),
                ],
                selected: {
                  jamaatStatus == JamaatStatus.notApplicable
                      ? JamaatStatus.alone
                      : jamaatStatus,
                },
                onSelectionChanged: (selection) => _updateFard(
                  ref,
                  log,
                  FardStatus.prayed,
                  punctuality:
                      punctualityStatus == PunctualityStatus.notApplicable
                      ? PunctualityStatus.onTime
                      : punctualityStatus,
                  jamaat: selection.single,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _SunnahControls(log: log),
            if (log.note != null && log.note!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                log.note!,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _updateFard(
    WidgetRef ref,
    PrayerLog log,
    FardStatus status, {
    PunctualityStatus? punctuality,
    JamaatStatus? jamaat,
  }) {
    return ref
        .read(prayerRepositoryProvider)
        .updateFardStatus(
          prayerLogId: log.id,
          fardStatus: status,
          punctualityStatus: punctuality,
          jamaatStatus: jamaat,
        );
  }
}

class _FardChoiceChip extends StatelessWidget {
  const _FardChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _SunnahControls extends ConsumerWidget {
  const _SunnahControls({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        if (log.sunnahBeforeRakat > 0)
          _OptionalPrayerSegment<SunnahStatus>(
            title: l10n.sunnahBeforeRakat(log.sunnahBeforeRakat),
            value: _sunnahStatusFromValue(log.sunnahBeforeStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateSunnahBeforeStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _sunnahStatusLabel(l10n, status),
          ),
        if (log.sunnahBeforeRakat > 0 && log.sunnahAfterRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.sunnahAfterRakat > 0)
          _OptionalPrayerSegment<SunnahStatus>(
            title: l10n.sunnahAfterRakat(log.sunnahAfterRakat),
            value: _sunnahStatusFromValue(log.sunnahAfterStatus),
            prayedValue: SunnahStatus.prayed,
            missedValue: SunnahStatus.missed,
            notMarkedValue: SunnahStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateSunnahAfterStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _sunnahStatusLabel(l10n, status),
          ),
        if ((log.sunnahBeforeRakat > 0 || log.sunnahAfterRakat > 0) &&
            log.witrRakat > 0)
          const SizedBox(height: AppSpacing.md),
        if (log.witrRakat > 0)
          _OptionalPrayerSegment<WitrStatus>(
            title: l10n.witrRakat(log.witrRakat),
            value: _witrStatusFromValue(log.witrStatus),
            prayedValue: WitrStatus.prayed,
            missedValue: WitrStatus.missed,
            notMarkedValue: WitrStatus.notMarked,
            onChanged: (status) => ref
                .read(prayerRepositoryProvider)
                .updateWitrStatus(prayerLogId: log.id, status: status),
            labelFor: (status) => _witrStatusLabel(l10n, status),
          ),
      ],
    );
  }
}

class _OptionalPrayerSegment<T> extends StatelessWidget {
  const _OptionalPrayerSegment({
    required this.title,
    required this.value,
    required this.prayedValue,
    required this.missedValue,
    required this.notMarkedValue,
    required this.onChanged,
    required this.labelFor,
  });

  final String title;
  final T value;
  final T prayedValue;
  final T missedValue;
  final T notMarkedValue;
  final ValueChanged<T> onChanged;
  final String Function(T value) labelFor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<T>(
          segments: [
            ButtonSegment(
              value: prayedValue,
              label: Text(labelFor(prayedValue)),
            ),
            ButtonSegment(
              value: missedValue,
              label: Text(labelFor(missedValue)),
            ),
            ButtonSegment(
              value: notMarkedValue,
              label: Text(labelFor(notMarkedValue)),
            ),
          ],
          selected: {value},
          onSelectionChanged: (selection) => onChanged(selection.single),
        ),
      ],
    );
  }
}

class _PrayerLoadingCard extends StatelessWidget {
  const _PrayerLoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _PrayerErrorCard extends StatelessWidget {
  const _PrayerErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showPrayerNoteSheet(
  BuildContext context,
  WidgetRef ref,
  PrayerLog log,
) async {
  final controller = TextEditingController(text: log.note ?? '');
  final l10n = AppLocalizations.of(context);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) {
      final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

      return Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prayerNoteTitle(_prayerNameLabel(l10n, log.prayerName)),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: controller,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.note,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await ref
                            .read(prayerRepositoryProvider)
                            .updateNote(
                              prayerLogId: log.id,
                              note: controller.text,
                            );
                        if (context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  controller.dispose();
}

List<PrayerLog> _sortPrayerLogs(List<PrayerLog> logs) {
  final sorted = [...logs];
  sorted.sort(
    (a, b) => _prayerOrder(a.prayerName).compareTo(_prayerOrder(b.prayerName)),
  );
  return sorted;
}

int _prayerOrder(String prayerName) {
  return switch (prayerName) {
    'fajr' => 1,
    'dhuhr' => 2,
    'asr' => 3,
    'maghrib' => 4,
    'isha' => 5,
    _ => 99,
  };
}

String _formatDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _prayerNameLabel(AppLocalizations l10n, String prayerName) {
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => prayerName,
  };
}

FardStatus _fardStatusFromValue(String value) {
  return FardStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => FardStatus.notMarked,
  );
}

PunctualityStatus _punctualityStatusFromValue(String value) {
  return PunctualityStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => PunctualityStatus.notApplicable,
  );
}

JamaatStatus _jamaatStatusFromValue(String value) {
  return JamaatStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JamaatStatus.notApplicable,
  );
}

SunnahStatus _sunnahStatusFromValue(String value) {
  return SunnahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => SunnahStatus.notMarked,
  );
}

WitrStatus _witrStatusFromValue(String value) {
  return WitrStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => WitrStatus.notMarked,
  );
}

String _sunnahStatusLabel(AppLocalizations l10n, SunnahStatus status) {
  return switch (status) {
    SunnahStatus.prayed => l10n.prayed,
    SunnahStatus.missed => l10n.missed,
    SunnahStatus.notMarked => l10n.pending,
    SunnahStatus.notApplicable => l10n.notApplicable,
  };
}

String _witrStatusLabel(AppLocalizations l10n, WitrStatus status) {
  return switch (status) {
    WitrStatus.prayed => l10n.prayed,
    WitrStatus.missed => l10n.missed,
    WitrStatus.notMarked => l10n.pending,
    WitrStatus.notApplicable => l10n.notApplicable,
  };
}

Color _statusColor(BuildContext context, FardStatus status) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return switch (status) {
    FardStatus.prayed => tokens.prayer,
    FardStatus.kaza => tokens.warning,
    FardStatus.missed => colorScheme.error,
    FardStatus.excused => colorScheme.onSurfaceVariant,
    FardStatus.notMarked => colorScheme.onSurfaceVariant,
  };
}

IconData _statusIcon(FardStatus status) {
  return switch (status) {
    FardStatus.prayed => Icons.check_rounded,
    FardStatus.kaza => Icons.schedule_rounded,
    FardStatus.missed => Icons.close_rounded,
    FardStatus.excused => Icons.remove_rounded,
    FardStatus.notMarked => Icons.circle_outlined,
  };
}
