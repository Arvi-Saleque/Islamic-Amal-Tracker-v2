part of '../../stats_screen.dart';

class DayPrayerRecordCard extends StatelessWidget {
  const DayPrayerRecordCard({
    required this.record,
    this.takbirUlaSplit = false,
    super.key,
  });

  final DayPrayerRecord record;

  /// The jamaat split is on (a man): a takbir-e-ula prayer says so.
  final bool takbirUlaSplit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isJumuah = record.isJumuah;
    final status = isJumuah ? record.jumuahStatus : record.fardStatus;
    final completed = isPrayerCompletedForStats(record);
    final missed = _isPrayerMissed(record);
    final accent = tokens.prayerAccent;
    final takbirUla =
        takbirUlaSplit &&
        isTakbirUlaMark(
          isJumuah: isJumuah,
          jumuahStatus: record.jumuahStatus,
          fardStatus: record.fardStatus,
          jamaatStatus: record.jamaatStatus,
          punctualityStatus: record.punctualityStatus,
        );

    final recordStatus = completed
        ? DayRecordStatus.completed
        : isPrayerExcused(record)
        ? DayRecordStatus.excused
        : missed
        ? DayRecordStatus.missed
        : record.loggedAt == null
        ? DayRecordStatus.notMarked
        : DayRecordStatus.partial;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _prayerNameLabel(record.prayerName, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (takbirUla) ...[
                _TakbirUlaChip(accent: accent),
                const SizedBox(width: AppSpacing.xs),
              ],
              DayRecordStatusBadge(status: recordStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: TinyInfoBlock(
                  label: isJumuah ? l10n.jumuah : l10n.statsFard,
                  value: _statusText(status, l10n),
                  accent: completed ? accent : tokens.textMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TinyInfoBlock(
                  label: l10n.statsPunctuality,
                  value: _statusText(record.punctualityStatus, l10n),
                  accent: tokens.textMuted,
                ),
              ),
            ],
          ),
          if (!isJumuah) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: TinyInfoBlock(
                    label: l10n.statsJamaat,
                    value: takbirUla
                        ? l10n.fardTakbirUla
                        : _statusText(record.jamaatStatus, l10n),
                    accent: tokens.textMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ],
          if (_hasSunnahInfo(record)) ...[
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: accent.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.volunteer_activism_rounded,
                          size: AppIconSizes.xs,
                          color: accent.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          l10n.statsSunnah,
                          style: textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (record.sunnahBeforeStatus != null)
                          _SunnahChip(
                            label: l10n.statsBefore,
                            status: record.sunnahBeforeStatus!,
                            accent: accent,
                          ),
                        if (record.sunnahAfterStatus != null)
                          _SunnahChip(
                            label: l10n.statsAfter,
                            status: record.sunnahAfterStatus!,
                            accent: accent,
                          ),
                        if (record.witrStatus != null &&
                            record.prayerName == 'isha')
                          _SunnahChip(
                            label: l10n.statsWitr,
                            status: record.witrStatus!,
                            accent: accent,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          DayRecordProgressBar(progress: completed ? 1.0 : 0.0, accent: accent),
          if (record.note != null && record.note!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _NoteRow(note: record.note!, accent: accent),
          ],
        ],
      ),
    );
  }

  bool _hasSunnahInfo(DayPrayerRecord r) =>
      r.sunnahBeforeStatus != null ||
      r.sunnahAfterStatus != null ||
      (r.witrStatus != null && r.prayerName == 'isha');
}

class _SunnahChip extends StatelessWidget {
  const _SunnahChip({
    required this.label,
    required this.status,
    required this.accent,
  });

  final String label;
  final String status;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isDone = status == 'prayed' || status == 'completed';
    final chipColor = isDone ? accent : tokens.textMuted;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: chipColor.withValues(alpha: 0.22)),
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
              isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: AppIconSizes.xs,
              color: chipColor,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.statsStatusWithLabel(label, _statusText(status, l10n)),
              style: textTheme.labelSmall?.copyWith(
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

/// "তাকবীরে উলা" beside a prayer's status in the day detail.
class _TakbirUlaChip extends StatelessWidget {
  const _TakbirUlaChip({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      key: const ValueKey('day-prayer-takbir-ula'),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          l10n.fardTakbirUla,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: accent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
