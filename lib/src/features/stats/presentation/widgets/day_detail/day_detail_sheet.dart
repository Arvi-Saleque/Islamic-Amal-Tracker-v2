part of '../../stats_screen.dart';

class DayDetailContent extends StatelessWidget {
  const DayDetailContent({required this.report, super.key});

  final DayDetailReport report;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayDetailHeader(date: report.date),
        const SizedBox(height: AppSpacing.md),
        DayDetailSummaryCard(report: report),
        DayDetailAccordions(report: report),
      ],
    );
  }
}

class DayDetailAccordions extends StatelessWidget {
  const DayDetailAccordions({
    required this.report,
    this.showReflection = true,
    this.showKaza = true,
    super.key,
  });

  final DayDetailReport report;
  final bool showReflection;
  final bool showKaza;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DayDetailSection(
          title: l10n.statsAccordionPrayer,
          icon: StatsSectionType.prayer.icon,
          accent: tokens.prayerAccent,
          initiallyExpanded: true,
          children: [
            if (report.prayers.isNotEmpty)
              Consumer(
                builder: (context, ref, _) {
                  // With the jamaat split on, "congregation" is takbir-e-ula.
                  final split = jamaatSplitApplies(
                    ref.watch(prayerGenderProvider).value,
                    ref.watch(prayerJamaatSplitProvider).value ?? false,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final record in report.prayers)
                        DayPrayerRecordCard(
                          record: record,
                          takbirUlaSplit: split,
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
        DayDetailSection(
          title: l10n.statsAccordionAmal,
          icon: StatsSectionType.dailyAmal.icon,
          accent: tokens.amalAccent,
          children: [
            for (final record in report.amals)
              DayAmalRecordCard(record: record),
          ],
        ),
        DayDetailSection(
          title: l10n.statsAccordionDhikr,
          icon: StatsSectionType.dhikr.icon,
          accent: tokens.dhikrAccent,
          children: [
            for (final record in report.dhikrs)
              DayDhikrRecordCard(record: record),
          ],
        ),
        DayDetailSection(
          title: l10n.statsAccordionReading,
          icon: StatsSectionType.reading.icon,
          accent: tokens.readingAccent,
          children: [
            for (final record in report.readings)
              DayReadingRecordCard(record: record),
          ],
        ),
        if (showReflection)
          DayDetailSection(
            title: l10n.statsAccordionReflection,
            icon: StatsSectionType.reflection.icon,
            accent: tokens.reflectionAccent,
            privacyNote: l10n.statsPrivateReflectionHidden,
            children: [
              for (final record in report.reflections)
                DayReflectionRecordCard(record: record),
            ],
          ),
        if (showKaza)
          DayDetailSection(
            title: StatsSectionType.kaza.label(l10n),
            icon: StatsSectionType.kaza.icon,
            accent: tokens.warningColor,
            children: report.kazaLogs.isEmpty
                ? [DayDetailEmptyRow(message: l10n.statsNoKazaRecordForDay)]
                : [
                    for (final record in report.kazaLogs)
                      DayKazaRecordCard(record: record),
                  ],
          ),
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.accent});

  final String note;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.notes_rounded,
              size: AppIconSizes.xs,
              color: accent.withValues(alpha: 0.7),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                note,
                style: textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontStyle: FontStyle.italic,
                  height: AppLineHeights.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DayGenericRecordCard extends StatelessWidget {
  const DayGenericRecordCard({
    required this.title,
    required this.targetLabel,
    required this.completedLabel,
    required this.progress,
    required this.status,
    required this.accent,
    super.key,
  });

  final String title;
  final String targetLabel;
  final String completedLabel;
  final double progress;
  final DayRecordStatus status;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              DayRecordStatusBadge(status: status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TinyInfoBlock(
                  label: l10n.statsTarget,
                  value: targetLabel,
                  accent: tokens.textMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TinyInfoBlock(
                  label: l10n.statsCompleted,
                  value: completedLabel,
                  accent: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          DayRecordProgressBar(progress: progress, accent: accent),
        ],
      ),
    );
  }
}
