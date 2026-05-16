import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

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

final expandedPrayerLogIdProvider =
    NotifierProvider<_ExpandedPrayerLogController, String?>(
      _ExpandedPrayerLogController.new,
    );

class _ExpandedPrayerLogController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String prayerLogId) {
    state = prayerLogId;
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: DecoratedBox(
        decoration: _screenBackground(context),
        child: SafeArea(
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
                error: (error, _) =>
                    _PrayerErrorCard(message: error.toString()),
                loading: () => const _PrayerLoadingCard(),
              ),
            ],
          ),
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

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 116),
      child: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            end: 0,
            child: Icon(
              Icons.architecture_rounded,
              size: 118,
              color: tokens.prayer.withValues(alpha: 0.08),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.prayer.withValues(alpha: 0.22),
                      tokens.prayer.withValues(alpha: 0.06),
                    ],
                  ),
                  border: Border.all(
                    color: tokens.warning.withValues(alpha: 0.7),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.prayer.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Icon(
                    Icons.mosque_rounded,
                    color: tokens.warning,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.prayer,
                      style: textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.prayerSubtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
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
      decoration: _panelDecoration(context, glow: false),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            _SquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.previousDay,
              onPressed: () =>
                  ref.read(selectedPrayerDateProvider.notifier).previousDay(),
            ),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        color: tokens.warning,
                        size: 22,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          isToday ? l10n.today : _shortDate(date),
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _longDate(context, date),
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!isToday)
                    TextButton(
                      onPressed: () =>
                          ref.read(selectedPrayerDateProvider.notifier).today(),
                      child: Text(l10n.goToToday),
                    ),
                ],
              ),
            ),
            _SquareIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.nextDay,
              onPressed: () =>
                  ref.read(selectedPrayerDateProvider.notifier).nextDay(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerDashboard extends ConsumerWidget {
  const _PrayerDashboard({required this.logs});

  final List<PrayerLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedLogId = ref.watch(expandedPrayerLogIdProvider);
    final effectiveExpandedId = _effectiveExpandedId(logs, selectedLogId);
    final completeFard = logs
        .where((log) => log.fardStatus == FardStatus.prayed.value)
        .length;
    final kaza = logs
        .where((log) => log.fardStatus == FardStatus.kaza.value)
        .length;
    final missed = logs
        .where((log) => log.fardStatus == FardStatus.missed.value)
        .length;
    final jamaat = logs
        .where(
          (log) =>
              log.fardStatus == FardStatus.prayed.value &&
              log.jamaatStatus == JamaatStatus.congregation.value,
        )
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
          jamaat: jamaat,
          progress: progress,
        ),
        const SizedBox(height: AppSpacing.xl),
        _PrayerChecklistTitle(title: l10n.prayerChecklist),
        const SizedBox(height: AppSpacing.md),
        for (final log in logs) ...[
          _PrayerLogCard(
            log: log,
            isExpanded: log.id == effectiveExpandedId,
            onSelected: () =>
                ref.read(expandedPrayerLogIdProvider.notifier).select(log.id),
          ),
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
    required this.jamaat,
    required this.progress,
  });

  final int completed;
  final int total;
  final int kaza;
  final int missed;
  final int jamaat;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context, glow: true),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -18,
              end: -12,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: tokens.prayer.withValues(alpha: 0.06),
                size: 128,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _RoundBadge(
                      icon: Icons.trending_up_rounded,
                      color: tokens.prayer,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.prayerProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: textTheme.displaySmall?.copyWith(
                            color: tokens.prayer,
                            fontWeight: FontWeight.w900,
                          ),
                          children: [
                            TextSpan(text: '$completed'),
                            TextSpan(
                              text: '/$total\n',
                              style: textTheme.headlineMedium?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(
                              text: l10n.fardComplete,
                              style: textTheme.titleMedium?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$percent%',
                          style: textTheme.displaySmall?.copyWith(
                            color: tokens.prayer,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          l10n.completed,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: progress,
                    color: tokens.prayer,
                    backgroundColor: tokens.outlineSubtle,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _PrayerMetricChip(
                      icon: Icons.check_circle_outline_rounded,
                      label: l10n.kaza,
                      value: '$kaza',
                      color: tokens.prayer,
                    ),
                    _PrayerMetricChip(
                      icon: Icons.error_outline_rounded,
                      label: l10n.missed,
                      value: '$missed',
                      color: colorScheme.error,
                    ),
                    _PrayerMetricChip(
                      icon: Icons.groups_rounded,
                      label: l10n.congregation,
                      value: '$jamaat/$completed',
                      color: tokens.warning,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerMetricChip extends StatelessWidget {
  const _PrayerMetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerChecklistTitle extends StatelessWidget {
  const _PrayerChecklistTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Divider(color: tokens.warning.withValues(alpha: 0.5)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: tokens.warning,
                  size: 20,
                ),
              ),
              Expanded(
                child: Divider(color: tokens.warning.withValues(alpha: 0.5)),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Icon(Icons.menu_book_rounded, color: tokens.warning),
      ],
    );
  }
}

class _PrayerLogCard extends ConsumerWidget {
  const _PrayerLogCard({
    required this.log,
    required this.isExpanded,
    required this.onSelected,
  });

  final PrayerLog log;
  final bool isExpanded;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fardStatus = _fardStatusFromValue(log.fardStatus);
    final statusColor = _statusColor(context, fardStatus);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: _prayerCardDecoration(
        context,
        isExpanded: isExpanded,
        statusColor: statusColor,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onSelected,
          child: Padding(
            padding: EdgeInsets.all(isExpanded ? AppSpacing.lg : AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PrayerCardHeader(
                  log: log,
                  isExpanded: isExpanded,
                  status: fardStatus,
                  onNotePressed: () => _showPrayerNoteSheet(context, ref, log),
                ),
                if (isExpanded) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _ExpandedPrayerControls(log: log),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrayerCardHeader extends StatelessWidget {
  const _PrayerCardHeader({
    required this.log,
    required this.isExpanded,
    required this.status,
    required this.onNotePressed,
  });

  final PrayerLog log;
  final bool isExpanded;
  final FardStatus status;
  final VoidCallback onNotePressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final statusColor = _statusColor(context, status);

    return Row(
      children: [
        _StatusOrb(status: status, expanded: isExpanded),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _prayerNameLabel(l10n, log.prayerName),
                style:
                    (isExpanded
                            ? textTheme.headlineSmall
                            : textTheme.titleLarge)
                        ?.copyWith(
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
        if (isExpanded)
          _SquareIconButton(
            icon: log.note == null || log.note!.trim().isEmpty
                ? Icons.note_add_outlined
                : Icons.sticky_note_2_rounded,
            tooltip: l10n.note,
            color: log.note == null || log.note!.trim().isEmpty
                ? tokens.warning
                : tokens.prayer,
            onPressed: onNotePressed,
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tokens.warning.withValues(alpha: 0.55)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Icon(
                Icons.expand_more_rounded,
                color: status == FardStatus.notMarked
                    ? tokens.warning
                    : statusColor,
              ),
            ),
          ),
      ],
    );
  }
}

class _ExpandedPrayerControls extends ConsumerWidget {
  const _ExpandedPrayerControls({required this.log});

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.fard,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _PrayerOptionButton(
              icon: Icons.check_rounded,
              label: l10n.onTime,
              selected:
                  isFardPrayed && punctualityStatus == PunctualityStatus.onTime,
              color: tokens.prayer,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.onTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.congregation
                    : jamaatStatus,
              ),
            ),
            _PrayerOptionButton(
              label: l10n.late,
              selected:
                  isFardPrayed &&
                  punctualityStatus == PunctualityStatus.lateWithinTime,
              color: tokens.warning,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.lateWithinTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.alone
                    : jamaatStatus,
              ),
            ),
            _PrayerOptionButton(
              label: l10n.kaza,
              selected: fardStatus == FardStatus.kaza,
              color: tokens.warning,
              onTap: () => _updateFard(ref, FardStatus.kaza),
            ),
            _PrayerOptionButton(
              label: l10n.missed,
              selected: fardStatus == FardStatus.missed,
              color: colorScheme.error,
              onTap: () => _updateFard(ref, FardStatus.missed),
            ),
            _PrayerOptionButton(
              label: l10n.excused,
              selected: fardStatus == FardStatus.excused,
              color: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.excused),
            ),
          ],
        ),
        if (isFardPrayed) ...[
          const SizedBox(height: AppSpacing.md),
          _PrayerTwoWaySegment<JamaatStatus>(
            value: jamaatStatus == JamaatStatus.notApplicable
                ? JamaatStatus.alone
                : jamaatStatus,
            firstValue: JamaatStatus.congregation,
            secondValue: JamaatStatus.alone,
            firstIcon: Icons.groups_rounded,
            secondIcon: Icons.person_rounded,
            firstLabel: l10n.congregation,
            secondLabel: l10n.alone,
            color: tokens.prayer,
            onChanged: (value) => _updateFard(
              ref,
              FardStatus.prayed,
              punctuality: punctualityStatus == PunctualityStatus.notApplicable
                  ? PunctualityStatus.onTime
                  : punctualityStatus,
              jamaat: value,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _SunnahControls(log: log),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _PrayerNoteCard(log: log),
        ],
      ],
    );
  }

  Future<void> _updateFard(
    WidgetRef ref,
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
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _PrayerThreeWaySegment<T>(
          value: value,
          firstValue: prayedValue,
          secondValue: missedValue,
          thirdValue: notMarkedValue,
          firstLabel: labelFor(prayedValue),
          secondLabel: labelFor(missedValue),
          thirdLabel: labelFor(notMarkedValue),
          color: tokens.prayer,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _PrayerNoteCard extends ConsumerWidget {
  const _PrayerNoteCard({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.warning.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.warning.withValues(alpha: 0.38)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RoundBadge(icon: Icons.edit_note_rounded, color: tokens.prayer),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.note,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.warning,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    log.note!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _SquareIconButton(
              icon: Icons.edit_rounded,
              tooltip: l10n.note,
              color: tokens.warning,
              onPressed: () => _showPrayerNoteSheet(context, ref, log),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerOptionButton extends StatelessWidget {
  const _PrayerOptionButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.78) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.88)
                : colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 18,
                color: selected ? colorScheme.onPrimary : color,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: selected ? colorScheme.onPrimary : colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerTwoWaySegment<T> extends StatelessWidget {
  const _PrayerTwoWaySegment({
    required this.value,
    required this.firstValue,
    required this.secondValue,
    required this.firstLabel,
    required this.secondLabel,
    required this.color,
    required this.onChanged,
    this.firstIcon,
    this.secondIcon,
  });

  final T value;
  final T firstValue;
  final T secondValue;
  final String firstLabel;
  final String secondLabel;
  final Color color;
  final ValueChanged<T> onChanged;
  final IconData? firstIcon;
  final IconData? secondIcon;

  @override
  Widget build(BuildContext context) {
    return _SegmentShell(
      children: [
        _SegmentItem(
          selected: value == firstValue,
          icon: firstIcon,
          label: firstLabel,
          color: color,
          onTap: () => onChanged(firstValue),
        ),
        _SegmentItem(
          selected: value == secondValue,
          icon: secondIcon,
          label: secondLabel,
          color: color,
          onTap: () => onChanged(secondValue),
        ),
      ],
    );
  }
}

class _PrayerThreeWaySegment<T> extends StatelessWidget {
  const _PrayerThreeWaySegment({
    required this.value,
    required this.firstValue,
    required this.secondValue,
    required this.thirdValue,
    required this.firstLabel,
    required this.secondLabel,
    required this.thirdLabel,
    required this.color,
    required this.onChanged,
  });

  final T value;
  final T firstValue;
  final T secondValue;
  final T thirdValue;
  final String firstLabel;
  final String secondLabel;
  final String thirdLabel;
  final Color color;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SegmentShell(
      children: [
        _SegmentItem(
          selected: value == firstValue,
          label: firstLabel,
          color: color,
          onTap: () => onChanged(firstValue),
        ),
        _SegmentItem(
          selected: value == secondValue,
          label: secondLabel,
          color: Theme.of(context).colorScheme.error,
          onTap: () => onChanged(secondValue),
        ),
        _SegmentItem(
          selected: value == thirdValue,
          label: thirdLabel,
          color: context.tokens.warning,
          onTap: () => onChanged(thirdValue),
        ),
      ],
    );
  }
}

class _SegmentShell extends StatelessWidget {
  const _SegmentShell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Row(children: children),
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    required this.selected,
    required this.label,
    required this.color,
    required this.onTap,
    this.icon,
  });

  final bool selected;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.74)
                : Colors.transparent,
            border: BorderDirectional(
              end: BorderSide(
                color: colorScheme.outline.withValues(alpha: 0.14),
              ),
            ),
          ),
          child: FittedBox(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? colorScheme.onPrimary : color,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: selected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusOrb extends StatelessWidget {
  const _StatusOrb({required this.status, required this.expanded});

  final FardStatus status;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(context, status);
    final tokens = context.tokens;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: expanded ? 60 : 44,
      height: expanded ? 60 : 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(
          alpha: status == FardStatus.notMarked ? 0 : 0.18,
        ),
        border: Border.all(
          color: status == FardStatus.notMarked
              ? tokens.warning.withValues(alpha: 0.65)
              : color.withValues(alpha: 0.72),
          width: expanded ? 2 : 1.4,
        ),
        boxShadow: expanded
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Icon(_statusIcon(status), color: color, size: expanded ? 34 : 24),
    );
  }
}

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, color: color, size: 22),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveColor = color ?? tokens.warning;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPressed,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.outlineSubtle),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: effectiveColor),
          ),
        ),
      ),
    );
  }
}

class _PrayerLoadingCard extends StatelessWidget {
  const _PrayerLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.prayer),
        ),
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

BoxDecoration _screenBackground(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        colorScheme.surface,
        tokens.surfaceMuted,
        tokens.prayer.withValues(alpha: 0.08),
      ],
    ),
  );
}

BoxDecoration _panelDecoration(BuildContext context, {required bool glow}) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    color: colorScheme.surface.withValues(alpha: 0.86),
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(color: tokens.warning.withValues(alpha: 0.52)),
    boxShadow: glow
        ? [
            BoxShadow(
              color: tokens.prayer.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ]
        : null,
  );
}

BoxDecoration _prayerCardDecoration(
  BuildContext context, {
  required bool isExpanded,
  required Color statusColor,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    gradient: isExpanded
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tokens.prayer.withValues(alpha: 0.12),
              colorScheme.surface.withValues(alpha: 0.94),
              tokens.prayer.withValues(alpha: 0.06),
            ],
          )
        : null,
    color: isExpanded ? null : colorScheme.surface.withValues(alpha: 0.86),
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(
      color: isExpanded
          ? statusColor.withValues(alpha: 0.66)
          : tokens.warning.withValues(alpha: 0.38),
      width: isExpanded ? 1.4 : 1,
    ),
    boxShadow: isExpanded
        ? [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ]
        : null,
  );
}

List<PrayerLog> _sortPrayerLogs(List<PrayerLog> logs) {
  final sorted = [...logs];
  sorted.sort(
    (a, b) => _prayerOrder(a.prayerName).compareTo(_prayerOrder(b.prayerName)),
  );
  return sorted;
}

String? _effectiveExpandedId(List<PrayerLog> logs, String? selectedLogId) {
  if (logs.isEmpty) {
    return null;
  }
  if (selectedLogId != null && logs.any((log) => log.id == selectedLogId)) {
    return selectedLogId;
  }

  final firstPending = logs.where(
    (log) => log.fardStatus == FardStatus.notMarked.value,
  );
  return firstPending.isNotEmpty ? firstPending.first.id : logs.first.id;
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

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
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
