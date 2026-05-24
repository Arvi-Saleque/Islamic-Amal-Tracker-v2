part of '../../stats_screen.dart';

class DayReflectionRecordCard extends StatelessWidget {
  const DayReflectionRecordCard({required this.record, super.key});

  final DayReflectionRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final logged = record.loggedAt != null;
    final title = logged && record.isPrivate
        ? l10n.statsPrivateReflection
        : record.title;
    final accent = tokens.reflectionAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayGenericRecordCard(
          title: title,
          targetLabel: l10n.statsReflectionCheckIn,
          completedLabel: logged
              ? _statusText(record.status, l10n)
              : l10n.statsNotMarked,
          progress: record.isPositive ? 1 : 0,
          status: record.isPositive
              ? DayRecordStatus.completed
              : logged
              ? DayRecordStatus.missed
              : DayRecordStatus.notMarked,
          accent: accent,
        ),
        if (!record.isPrivate) ...[
          if (record.intensity != null || record.resistanceCount != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (record.intensity != null)
                    _ReflectionChip(
                      icon: Icons.bar_chart_rounded,
                      label: l10n.statsIntensityOutOfFive(record.intensity!),
                      accent: accent,
                    ),
                  if (record.resistanceCount != null &&
                      record.resistanceCount! > 0)
                    _ReflectionChip(
                      icon: Icons.shield_rounded,
                      label: l10n.statsResistanceCount(record.resistanceCount!),
                      accent: tokens.warningColor,
                    ),
                ],
              ),
            ),
          Builder(
            builder: (context) {
              final displayNote = ReflectionNoteHelper.extractDisplayNote(
                record.note,
              );
              if (displayNote != null && displayNote.isNotEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _NoteRow(note: displayNote, accent: accent),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
        if (record.isPrivate && logged)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: AppIconSizes.xs,
                  color: tokens.textMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  l10n.statsDetailsArePrivate,
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ReflectionChip extends StatelessWidget {
  const _ReflectionChip({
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
