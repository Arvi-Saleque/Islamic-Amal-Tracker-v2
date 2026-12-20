part of 'stats_screen.dart';

/// A friend's summary stats (today or this week), opened from the friends
/// page. The Stats page itself shows only the member's own stats (the
/// owner, 2026-12-20).
class FriendStatsScreen extends ConsumerStatefulWidget {
  const FriendStatsScreen({
    required this.friendUserId,
    required this.friendName,
    super.key,
  });

  final String friendUserId;
  final String friendName;

  @override
  ConsumerState<FriendStatsScreen> createState() => _FriendStatsScreenState();
}

class _FriendStatsScreenState extends ConsumerState<FriendStatsScreen> {
  late final DateTime _today = AppDateUtils.dateOnly(DateTime.now());
  late DateTime _anchor = _today;
  StatsViewMode _mode = StatsViewMode.today;

  StatsPartnerSnapshotRequest get _request => StatsPartnerSnapshotRequest(
    friendUserId: widget.friendUserId,
    mode: _mode,
    anchor: _anchor,
  );

  void _shift(int direction) {
    setState(() {
      _anchor = switch (_mode) {
        StatsViewMode.week => AppDateUtils.dateOnly(
          _anchor.add(Duration(days: 7 * direction)),
        ),
        _ => _anchor.add(Duration(days: direction)),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final request = _request;
    final snapshot = ref.watch(statsPartnerSnapshotProvider(request));

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(l10n.friendStatsTitle(widget.friendName)),
      ),
      body: StatsShowcaseOff(
        child: RefreshIndicator(
          color: tokens.reportsAccent,
          onRefresh: () =>
              ref.refresh(statsPartnerSnapshotProvider(request).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xxl,
            ),
            children: [
              StatsPeriodSwitcher(
                value: _mode,
                isPartnerView: true,
                onChanged: (value) => setState(() => _mode = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildPartnerStatsContent(
                context: context,
                ref: ref,
                showcaseTab: StatsShowcaseTab.today,
                includeOwnerStep: false,
                snapshot: snapshot,
                mode: _mode,
                anchor: _anchor,
                onSelectedDate: (date) =>
                    setState(() => _anchor = AppDateUtils.dateOnly(date)),
                onPrevious: () => _shift(-1),
                onNext: () => _shift(1),
                onRefresh: () =>
                    ref.invalidate(statsPartnerSnapshotProvider(request)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
