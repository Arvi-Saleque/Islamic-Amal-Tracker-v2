part of '../../stats_screen.dart';

class DayDhikrRecordCard extends StatelessWidget {
  const DayDhikrRecordCard({required this.record, super.key});

  final DayDhikrRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.dhikrAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayGenericRecordCard(
          title: record.title,
          targetLabel: record.targetCount == null
              ? 'Open target'
              : '${record.targetCount} ${record.unit}',
          completedLabel: '${record.completedCount} ${record.unit}',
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
                  '${record.sessionCount} ${record.sessionCount == 1 ? 'session' : 'sessions'}',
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
