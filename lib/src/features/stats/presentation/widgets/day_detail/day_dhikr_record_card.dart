part of '../../stats_screen.dart';

class DayDhikrRecordCard extends StatelessWidget {
  const DayDhikrRecordCard({required this.record, super.key});

  final DayDhikrRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.dhikrAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayGenericRecordCard(
          // A past day keeps the name saved with its log; a preset's name
          // shows in the app's language now (2026-11-21).
          title: DhikrL10nHelper.localizeItemTitle(context, record.title),
          targetLabel: record.targetCount == null
              ? l10n.statsOpenTarget
              : _numberWithUnit(record.targetCount!, record.unit, l10n),
          completedLabel: _numberWithUnit(
            record.completedCount,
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
        if (record.sessionCount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.repeat_rounded,
                  size: AppIconSizes.xs,
                  color: accent.withValues(alpha: 0.7),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  l10n.statsSessionsCount(record.sessionCount),
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
