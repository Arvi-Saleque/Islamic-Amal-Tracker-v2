part of '../../stats_screen.dart';

void _showDayDetailModal(BuildContext context, DateTime date) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (_) => _DayDetailModal(date: date),
  );
}

class _DayDetailModal extends ConsumerWidget {
  const _DayDetailModal({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dayDetail = ref.watch(statsDayDetailProvider(date));

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return PremiumBottomSheet(
          controller: scrollController,
          title: _dateLabel(date, l10n),
          subtitle: l10n.statsGentleDayLook,
          children: [
            dayDetail.when(
              loading: () =>
                  PremiumLoadingCard(accentColor: tokens.reportsAccent),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              data: (report) => DayDetailContent(report: report),
            ),
          ],
        );
      },
    );
  }
}
