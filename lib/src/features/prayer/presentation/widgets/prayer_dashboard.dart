part of '../prayer_screen.dart';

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
