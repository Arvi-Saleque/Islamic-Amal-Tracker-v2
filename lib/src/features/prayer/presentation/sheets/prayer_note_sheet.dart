part of '../prayer_screen.dart';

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
