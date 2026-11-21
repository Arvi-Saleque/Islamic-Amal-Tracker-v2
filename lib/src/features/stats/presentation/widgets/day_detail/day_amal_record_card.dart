part of '../../stats_screen.dart';

class DayAmalRecordCard extends StatelessWidget {
  const DayAmalRecordCard({required this.record, super.key});

  final DayAmalRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final accent = tokens.amalAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayGenericRecordCard(
          // A past day keeps the name saved with its log; a preset's name
          // shows in the app's language now (2026-11-21).
          title: DailyAmalL10nHelper.localizeItemTitle(context, record.title),
          targetLabel: _targetLabel(record.targetValue, record.unit, l10n),
          completedLabel: _completedValueLabel(
            record.completedValue,
            record.unit,
            record.isCompleted,
            fallbackUnit: l10n.done,
            l10n: l10n,
          ),
          progress: record.progress,
          status: _progressStatus(
            isCompleted: record.isCompleted,
            isPartial: record.isPartial,
            loggedAt: record.loggedAt,
          ),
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
