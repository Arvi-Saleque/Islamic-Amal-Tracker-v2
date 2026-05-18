part of '../../stats_screen.dart';

class DayKazaRecordCard extends StatelessWidget {
  const DayKazaRecordCard({required this.record, super.key});

  final DayKazaRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.warningColor;
    final progress = record.targetCount == null || record.targetCount! <= 0
        ? (record.completedCount > 0 ? 1.0 : 0.0)
        : (record.completedCount / record.targetCount!).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: AppIconSizes.xs,
                    color: accent,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    l10n.statsGunahKaza,
                    style: textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        DayGenericRecordCard(
          title: _prayerNameLabel(record.prayerName, l10n),
          targetLabel: record.targetCount == null
              ? l10n.kazaNoDailyTarget
              : l10n.statsPrayersCount(record.targetCount!),
          completedLabel: l10n.statsPrayersCount(record.completedCount),
          progress: progress,
          status: record.completedCount > 0
              ? DayRecordStatus.completed
              : DayRecordStatus.empty,
          accent: accent,
        ),
        if (record.note != null && record.note!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _NoteRow(note: record.note!, accent: accent),
          ),
      ],
    );
  }
}
