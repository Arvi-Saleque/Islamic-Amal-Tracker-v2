part of '../../stats_screen.dart';

class DayReadingRecordCard extends StatelessWidget {
  const DayReadingRecordCard({required this.record, super.key});

  final DayReadingRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = tokens.readingAccent;
    final hasExtra =
        (record.pagesRead != null && record.pagesRead! > 0) ||
        (record.minutesRead != null && record.minutesRead! > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayGenericRecordCard(
          // A past day keeps the name saved with its log; a preset's name
          // shows in the app's language now (2026-11-21).
          title: ReadingL10nHelper.localizeItemTitle(context, record.title),
          targetLabel: _targetLabel(record.targetValue, record.unit, l10n),
          completedLabel: _numberWithUnit(
            record.completedValue,
            record.unit,
            l10n,
          ),
          progress: record.progress,
          status: _progressStatus(
            isCompleted: record.isCompleted,
            isPartial: record.isPartial,
            loggedAt: record.loggedAt,
          ),
          accent: accent,
        ),
        if (hasExtra)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (record.pagesRead != null && record.pagesRead! > 0)
                  _ReadingStatChip(
                    icon: Icons.menu_book_rounded,
                    label: l10n.statsPagesCount(record.pagesRead!),
                    accent: accent,
                  ),
                if (record.minutesRead != null && record.minutesRead! > 0)
                  _ReadingStatChip(
                    icon: Icons.timer_outlined,
                    label: l10n.statsMinutesShort(record.minutesRead!),
                    accent: accent,
                  ),
              ],
            ),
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

class _ReadingStatChip extends StatelessWidget {
  const _ReadingStatChip({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSizes.xs, color: accent),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
