import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_settings_repository.dart';
import 'kaza_screen.dart';
import 'prayer_times_card.dart';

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
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        date,
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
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

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.prayer,
          subtitle: l10n.prayerSubtitle,
          icon: Icons.mosque_rounded,
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.lg),
        _PrayerDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        PrayerTimesCard(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        bootstrap.when(
          data: (_) => logs.when(
            data: (prayerLogs) {
              final orderedLogs = _sortPrayerLogs(prayerLogs);

              return _PrayerDashboard(logs: orderedLogs);
            },
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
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
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return PremiumDateSwitcher(
      label: isToday ? l10n.today : _shortDate(date),
      sublabel: _longDate(context, date),
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: () =>
          ref.read(selectedPrayerDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedPrayerDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedPrayerDateProvider.notifier).today(),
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
    final completeFard = logs.where(_isPrayerCompleted).length;
    final kaza = logs.where(_isPrayerKaza).length;
    final missed = logs.where(_isPrayerMissed).length;
    final jamaat = logs.where(_isPrayerInCongregation).length;
    final progress = logs.isEmpty ? 0.0 : completeFard / logs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPrayerProgressCard(
          context,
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

Widget _buildPrayerProgressCard(
  BuildContext context, {
  required int completed,
  required int total,
  required int kaza,
  required int missed,
  required int jamaat,
  required double progress,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.prayerProgress,
    subtitle: l10n.fardComplete,
    progress: progress,
    icon: Icons.trending_up_rounded,
    accent: tokens.prayer,
    valueLabel: '$percent%',
    heroValue: '$completed',
    heroSuffix: '/$total',
    heroLabel: l10n.completed,
    backgroundIcon: Icons.auto_awesome_rounded,
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.kaza,
        value: '$kaza',
        accent: tokens.prayer,
      ),
      PremiumMetricChip(
        icon: Icons.error_outline_rounded,
        label: l10n.missed,
        value: '$missed',
        accent: Theme.of(context).colorScheme.error,
      ),
      PremiumMetricChip(
        icon: Icons.groups_rounded,
        label: l10n.congregation,
        value: '$jamaat/$completed',
        accent: tokens.warning,
      ),
    ],
    footer: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: TextButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen())),
        icon: Icon(
          Icons.history_edu_rounded,
          size: AppIconSizes.sm,
          color: tokens.prayer,
        ),
        label: Text(
          l10n.kazaManager,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: tokens.prayer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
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
                  size: AppIconSizes.md,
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
    final fardStatus = _displayStatusForLog(log);
    final statusColor = _statusColor(context, fardStatus);

    return PremiumCard(
      selected: isExpanded,
      accent: statusColor,
      onTap: onSelected,
      padding: EdgeInsets.all(isExpanded ? AppSpacing.lg : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PrayerLogSummary(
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
    );
  }
}

class _PrayerLogSummary extends StatelessWidget {
  const _PrayerLogSummary({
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
    final title = log.isJumuah
        ? l10n.jumuah
        : _prayerNameLabel(l10n, log.prayerName);
    final subtitle = log.isJumuah
        ? l10n.jumuahMode
        : l10n.fardRakat(log.fardRakat);

    return Row(
      children: [
        PremiumCircleStatusBadge(
          icon: _statusIcon(status),
          accent: statusColor,
          active: status != FardStatus.notMarked,
          size: isExpanded ? 60 : 44,
          iconSize: isExpanded ? 34 : 24,
          glow: isExpanded,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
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
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (isExpanded)
          PremiumSquareIconButton(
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
          PremiumCircleStatusBadge(
            icon: Icons.expand_more_rounded,
            accent: status == FardStatus.notMarked
                ? tokens.warning
                : statusColor,
            active: false,
            size: 36,
            iconSize: 24,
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
    if (log.isJumuah) {
      return _JumuahControls(log: log);
    }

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
            PremiumSelectablePill(
              icon: Icons.check_rounded,
              label: l10n.onTime,
              selected:
                  isFardPrayed && punctualityStatus == PunctualityStatus.onTime,
              accent: tokens.prayer,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.onTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.congregation
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: fardStatus == FardStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.late,
              selected:
                  isFardPrayed &&
                  punctualityStatus == PunctualityStatus.lateWithinTime,
              accent: tokens.warning,
              onTap: () => _updateFard(
                ref,
                FardStatus.prayed,
                punctuality: PunctualityStatus.lateWithinTime,
                jamaat: jamaatStatus == JamaatStatus.notApplicable
                    ? JamaatStatus.alone
                    : jamaatStatus,
              ),
            ),
            PremiumSelectablePill(
              label: l10n.kaza,
              selected: fardStatus == FardStatus.kaza,
              accent: tokens.warning,
              onTap: () => _updateFard(ref, FardStatus.kaza),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: fardStatus == FardStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateFard(ref, FardStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: fardStatus == FardStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateFard(ref, FardStatus.excused),
            ),
          ],
        ),
        if (isFardPrayed) ...[
          const SizedBox(height: AppSpacing.md),
          PremiumSegmentedControl<JamaatStatus>(
            value: jamaatStatus == JamaatStatus.notApplicable
                ? JamaatStatus.alone
                : jamaatStatus,
            accent: tokens.prayer,
            options: [
              PremiumSegmentedOption(
                value: JamaatStatus.congregation,
                icon: Icons.groups_rounded,
                label: l10n.congregation,
              ),
              PremiumSegmentedOption(
                value: JamaatStatus.alone,
                icon: Icons.person_rounded,
                label: l10n.alone,
              ),
            ],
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

class _JumuahControls extends ConsumerWidget {
  const _JumuahControls({required this.log});

  final PrayerLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final status = _jumuahStatusFromValue(log.jumuahStatus);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.jumuah,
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
            PremiumSelectablePill(
              icon: Icons.groups_rounded,
              label: l10n.jumuahWithCongregation,
              selected: status == JumuahStatus.prayedJumuah,
              accent: tokens.prayer,
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedJumuah),
            ),
            PremiumSelectablePill(
              icon: Icons.radio_button_unchecked_rounded,
              label: l10n.pending,
              selected: status == JumuahStatus.notMarked,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.notMarked),
            ),
            PremiumSelectablePill(
              label: l10n.dhuhrPrayedInstead,
              selected: status == JumuahStatus.prayedDhuhrInstead,
              accent: tokens.warning,
              onTap: () => _updateJumuah(ref, JumuahStatus.prayedDhuhrInstead),
            ),
            PremiumSelectablePill(
              label: l10n.missed,
              selected: status == JumuahStatus.missed,
              accent: colorScheme.error,
              onTap: () => _updateJumuah(ref, JumuahStatus.missed),
            ),
            PremiumSelectablePill(
              label: l10n.excused,
              selected: status == JumuahStatus.excused,
              accent: colorScheme.onSurfaceVariant,
              onTap: () => _updateJumuah(ref, JumuahStatus.excused),
            ),
          ],
        ),
        if (log.note != null && log.note!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _PrayerNoteCard(log: log),
        ],
      ],
    );
  }

  Future<void> _updateJumuah(WidgetRef ref, JumuahStatus status) {
    return ref
        .read(prayerRepositoryProvider)
        .updateJumuahStatus(prayerLogId: log.id, status: status);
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
        PremiumSegmentedControl<T>(
          value: value,
          accent: tokens.prayer,
          options: [
            PremiumSegmentedOption(
              value: prayedValue,
              label: labelFor(prayedValue),
            ),
            PremiumSegmentedOption(
              value: missedValue,
              label: labelFor(missedValue),
              accent: Theme.of(context).colorScheme.error,
            ),
            PremiumSegmentedOption(
              value: notMarkedValue,
              label: labelFor(notMarkedValue),
              accent: tokens.warning,
            ),
          ],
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

    return PremiumInfoStrip(
      icon: Icons.edit_note_rounded,
      accent: tokens.warning,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumSquareIconButton(
            icon: Icons.edit_rounded,
            tooltip: l10n.note,
            color: tokens.warning,
            onPressed: () => _showPrayerNoteSheet(context, ref, log),
          ),
        ],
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
                l10n.prayerNoteTitle(
                  log.isJumuah
                      ? l10n.jumuah
                      : _prayerNameLabel(l10n, log.prayerName),
                ),
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: controller,
                maxLines: 4,
                labelText: l10n.note,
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

String? _effectiveExpandedId(List<PrayerLog> logs, String? selectedLogId) {
  if (logs.isEmpty) {
    return null;
  }
  if (selectedLogId != null && logs.any((log) => log.id == selectedLogId)) {
    return selectedLogId;
  }

  final firstPending = logs.where(
    (log) =>
        _displayStatusForLog(log) == FardStatus.notMarked ||
        (log.isJumuah &&
            _jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.notMarked),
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

JumuahStatus _jumuahStatusFromValue(String value) {
  return JumuahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JumuahStatus.notMarked,
  );
}

FardStatus _displayStatusForLog(PrayerLog log) {
  if (!log.isJumuah) {
    return _fardStatusFromValue(log.fardStatus);
  }

  return switch (_jumuahStatusFromValue(log.jumuahStatus)) {
    JumuahStatus.prayedJumuah ||
    JumuahStatus.prayedDhuhrInstead => FardStatus.prayed,
    JumuahStatus.missed => FardStatus.missed,
    JumuahStatus.excused => FardStatus.excused,
    JumuahStatus.notMarked => FardStatus.notMarked,
  };
}

bool _isPrayerCompleted(PrayerLog log) {
  if (log.isJumuah) {
    final status = _jumuahStatusFromValue(log.jumuahStatus);
    return status == JumuahStatus.prayedJumuah ||
        status == JumuahStatus.prayedDhuhrInstead;
  }

  return log.fardStatus == FardStatus.prayed.value;
}

bool _isPrayerKaza(PrayerLog log) {
  return !log.isJumuah && log.fardStatus == FardStatus.kaza.value;
}

bool _isPrayerMissed(PrayerLog log) {
  if (log.isJumuah) {
    return _jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.missed;
  }

  return log.fardStatus == FardStatus.missed.value;
}

bool _isPrayerInCongregation(PrayerLog log) {
  if (log.isJumuah) {
    return _jumuahStatusFromValue(log.jumuahStatus) ==
        JumuahStatus.prayedJumuah;
  }

  return log.fardStatus == FardStatus.prayed.value &&
      log.jamaatStatus == JamaatStatus.congregation.value;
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
