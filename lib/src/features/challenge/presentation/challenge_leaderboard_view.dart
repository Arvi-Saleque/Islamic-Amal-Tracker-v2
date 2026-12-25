import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../data/challenge_leaderboard.dart';
import '../data/challenge_preview.dart';
import '../data/challenge_server.dart';
import '../domain/amal_challenge.dart';
import 'challenge_community_card.dart';

/// The leaderboard tab for 100+ people (the owner, 2026-12-07; the second
/// design): a summary card, the top three on a podium, filters and search,
/// compact rows in numbered pages of 20 (no long scroll), and the user's
/// own bar pinned above the app's bottom bar, whose "show me" opens the
/// user's page. Every colour comes from the theme.
class ChallengeLeaderboardView extends ConsumerStatefulWidget {
  const ChallengeLeaderboardView({super.key, required this.challenge});

  final AmalChallenge challenge;

  @override
  ConsumerState<ChallengeLeaderboardView> createState() =>
      _ChallengeLeaderboardViewState();
}

/// Height of one board row.
const double challengeBoardRowExtent = 60;

class _ChallengeLeaderboardViewState
    extends ConsumerState<ChallengeLeaderboardView> {
  final _scroll = ScrollController();
  final _headerKey = GlobalKey();
  final _filtersKey = GlobalKey();
  final _meBarKey = GlobalKey();
  final _search = TextEditingController();
  Timer? _debounce;
  bool _searchOpen = false;
  double _headerHeight = 0;
  double _meBarHeight = 76;

  ChallengeLeaderboardController get _controller => ref.read(
    challengeLeaderboardControllerProvider(widget.challenge.id).notifier,
  );

  ChallengeLeaderboardState get _state =>
      ref.read(challengeLeaderboardControllerProvider(widget.challenge.id));

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _measure() {
    final header = _headerKey.currentContext?.size;
    if (header != null) _headerHeight = header.height;
    final bar = _meBarKey.currentContext?.size;
    if (bar != null && bar.height != _meBarHeight) {
      setState(() => _meBarHeight = bar.height);
    }
  }

  /// A new filter or search starts at the top (the podium comes and goes).
  void _toTop() {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  /// After a page change: the filters at the top of the screen, the new
  /// page right under them.
  void _toFilters() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _filtersKey.currentContext;
      if (!mounted || context == null) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _goToPage(int page) {
    _toFilters();
    unawaited(_controller.goToPage(page));
  }

  void _setNoMiss(bool value) {
    _toTop();
    _controller.setNoMiss(value);
  }

  void _setSearch(String value) {
    _toTop();
    _controller.setSearch(value);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _setSearch(value),
    );
  }

  void _toggleSearch() {
    setState(() => _searchOpen = !_searchOpen);
    if (!_searchOpen) {
      _debounce?.cancel();
      _search.clear();
      _setSearch('');
    }
  }

  /// The whole board at the user's page, then their row in view.
  Future<void> _showMe() async {
    if (_state.filtered) {
      _debounce?.cancel();
      _search.clear();
      setState(() => _searchOpen = false);
    }
    await _controller.showMe();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToMe());
  }

  void _scrollToMe() {
    if (!mounted || !_scroll.hasClients) return;
    _measure();
    final list = _listRows(_state);
    final index = list.indexWhere((row) => row.isMe);
    final position = _scroll.position;
    final target = index < 0
        ? 0.0 // on the podium
        : _headerHeight +
              12 +
              index * challengeBoardRowExtent -
              position.viewportDimension / 3;
    unawaited(
      _scroll.animateTo(
        target.clamp(0, position.maxScrollExtent),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// The podium shows the top three of the whole board on page 1.
  bool _podium(ChallengeLeaderboardState state) =>
      !state.filtered && state.page == 1 && state.rows.isNotEmpty;

  /// The rows of the list card (without the podium's three).
  List<ChallengeLeaderboardRow> _listRows(ChallengeLeaderboardState state) =>
      _podium(state) ? state.rows.skip(3).toList() : state.rows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final challenge = widget.challenge;
    final state = ref.watch(
      challengeLeaderboardControllerProvider(challenge.id),
    );
    final today = ref.watch(challengeTodayProvider);
    final todayIndex = challenge.indexOf(today);
    // Challenge 2 shows each person's share, not a raw total (the plan).
    final percentDays = challenge.grouped
        ? challengeDaysSoFar(challenge, today)
        : null;
    final me = state.me;
    final list = _listRows(state);

    // The own bar sits above the app's floating bottom bar (that bar pads
    // the page from below). While the keyboard is open (searching) it
    // hides, so it never covers the search field.
    final keyboardOpen = View.of(context).viewInsets.bottom > 0;
    final barBottom = keyboardOpen
        ? 10.0
        : MediaQuery.paddingOf(context).bottom + 10;
    final showBar = me != null && !keyboardOpen;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measure();
    });

    final header = Column(
      key: _headerKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryCard(
          challenge: challenge,
          todayIndex: todayIndex,
          today: today,
          summary: state.summary,
        ),
        // Everyone's totals right at the top, where people look (the
        // owner, 2026-12-25; it was at the bottom of the day sheet).
        if (challenge.grouped) ...[
          const SizedBox(height: 14),
          Row(
            key: const ValueKey('challenge-board-community'),
            children: [
              Icon(Icons.groups_rounded, size: 20, color: tokens.primaryAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.challenge2CommunityTitle,
                  style: text.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ChallengeCommunityCard(challenge: challenge),
        ],
        if (_podium(state)) ...[
          const SizedBox(height: 14),
          _Podium(
            rows: state.rows.take(3).toList(),
            days: challenge.days,
            percentDays: percentDays,
          ),
        ],
        const SizedBox(height: 14),
        SingleChildScrollView(
          key: _filtersKey,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: l10n.challengeLbFilterAll(state.summary?.people ?? 0),
                selected: !state.noMiss,
                onTap: () => _setNoMiss(false),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: l10n.challengeLbFilterNoMiss,
                selected: state.noMiss,
                onTap: () => _setNoMiss(true),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: l10n.challengeLbSearch,
                icon: _searchOpen ? Icons.close : Icons.search,
                selected: _searchOpen,
                onTap: _toggleSearch,
              ),
            ],
          ),
        ),
        if (_searchOpen) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _search,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _onSearchChanged,
            onSubmitted: (value) {
              _debounce?.cancel();
              _setSearch(value);
            },
            style: text.bodyMedium?.copyWith(color: tokens.textPrimary),
            decoration: InputDecoration(
              hintText: l10n.challengeLbSearch,
              prefixIcon: Icon(Icons.search, color: tokens.textMuted),
              filled: true,
              fillColor: tokens.cardBackground,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
      ],
    );

    Widget message(String value) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Text(
          value,
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
      ),
    );

    final Widget body;
    if (state.rows.isEmpty && state.loading) {
      body = const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    } else if (state.rows.isEmpty && state.error != null) {
      body = SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            children: [
              Text(
                l10n.challengeLeaderboardError,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _controller.reload,
                child: Text(l10n.challengeLeaderboardRetry),
              ),
            ],
          ),
        ),
      );
    } else if (state.rows.isEmpty) {
      body = message(
        state.filtered
            ? l10n.challengeLbNoMatch
            : l10n.challengeLeaderboardEmpty,
      );
    } else if (list.isEmpty) {
      body = const SliverToBoxAdapter(child: SizedBox.shrink());
    } else {
      body = SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverOpacity(
          // The old page stays, faded, while the next one loads.
          opacity: state.loading ? 0.45 : 1,
          sliver: DecoratedSliver(
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderColor),
            ),
            sliver: SliverFixedExtentList(
              itemExtent: challengeBoardRowExtent,
              delegate: SliverChildBuilderDelegate(
                (context, index) => _BoardRow(
                  row: list[index],
                  days: challenge.days,
                  percentDays: percentDays,
                ),
                childCount: list.length,
              ),
            ),
          ),
        ),
      );
    }

    final showPager =
        state.rows.isNotEmpty && (state.hasPrevious || state.hasNext);
    final shown = state.rows.length;
    final count = state.count;
    final range = count != null
        ? l10n.challengeLbRange(
            state.firstPosition,
            state.firstPosition + shown - 1,
            count,
          )
        : l10n.challengeLbRangeOpen(
            state.firstPosition,
            state.firstPosition + shown - 1,
          );

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _controller.reload,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(child: header),
              ),
              body,
              if (state.rows.isNotEmpty && state.error != null)
                SliverToBoxAdapter(
                  child: Center(
                    child: TextButton(
                      onPressed: () => _goToPage(state.page),
                      child: Text(l10n.challengeLeaderboardRetry),
                    ),
                  ),
                ),
              if (showPager)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _Pager(
                      page: state.page,
                      pageCount: state.pageCount,
                      hasPrevious: state.hasPrevious,
                      hasNext: state.hasNext,
                      range: range,
                      onPage: _goToPage,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Text(
                    widget.challenge.grouped
                        ? l10n.challenge2LbOrderNote
                        : l10n.challengeLbOrderNote,
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: showBar
                      ? barBottom + _meBarHeight + 16
                      : barBottom + 14,
                ),
              ),
            ],
          ),
        ),
        if (showBar)
          Positioned(
            left: 12,
            right: 12,
            bottom: barBottom,
            child: _MeBar(
              points: widget.challenge.grouped,
              percentDays: percentDays,
              key: _meBarKey,
              me: me,
              days: challenge.days,
              todayIndex: todayIndex,
              onShowMe: _showMe,
            ),
          ),
      ],
    );
  }
}

/// Numbered pages: back, up to seven page numbers (with "…" between),
/// forward, and which people the page shows.
class _Pager extends StatelessWidget {
  const _Pager({
    required this.page,
    required this.pageCount,
    required this.hasPrevious,
    required this.hasNext,
    required this.range,
    required this.onPage,
  });

  final int page;

  /// Unknown while searching (then only back and forward).
  final int? pageCount;
  final bool hasPrevious;
  final bool hasNext;
  final String range;
  final ValueChanged<int> onPage;

  /// Page numbers to show; null is a "…".
  static List<int?> numbers(int page, int count) {
    if (count <= 7) return [for (var i = 1; i <= count; i++) i];
    if (page <= 4) return [1, 2, 3, 4, 5, null, count];
    if (page >= count - 3) {
      return [1, null, for (var i = count - 4; i <= count; i++) i];
    }
    return [1, null, page - 1, page, page + 1, null, count];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final count = pageCount;
    final items = count == null ? <int?>[page] : numbers(page, count);

    Widget box({
      required Widget child,
      required bool selected,
      required String semantics,
      VoidCallback? onTap,
      double width = 38,
    }) {
      final background = selected
          ? tokens.primaryAccent
          : tokens.cardBackground;
      return Semantics(
        button: onTap != null,
        selected: selected,
        label: semantics,
        excludeSemantics: true,
        child: Opacity(
          opacity: onTap == null && !selected ? 0.4 : 1,
          child: Material(
            color: background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: selected ? tokens.primaryAccent : tokens.borderColor,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: width,
                height: 38,
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(
                      color: _onColor(tokens, background),
                      size: 22,
                    ),
                    child: DefaultTextStyle.merge(
                      style: text.titleSmall?.copyWith(
                        color: selected
                            ? _onColor(tokens, background)
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Text(
          range,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              box(
                child: const Icon(Icons.chevron_left),
                selected: false,
                semantics: l10n.challengeLbPrevious,
                onTap: hasPrevious ? () => onPage(page - 1) : null,
              ),
              for (final item in items) ...[
                const SizedBox(width: 6),
                if (item == null)
                  SizedBox(
                    width: 22,
                    child: Text(
                      '…',
                      textAlign: TextAlign.center,
                      style: text.titleSmall?.copyWith(color: tokens.textMuted),
                    ),
                  )
                else
                  box(
                    child: Text(number.format(item)),
                    selected: item == page,
                    semantics: l10n.challengeLbPage(item),
                    onTap: item == page ? null : () => onPage(item),
                    width: item >= 100 ? 48 : 38,
                  ),
              ],
              const SizedBox(width: 6),
              box(
                child: const Icon(Icons.chevron_right),
                selected: false,
                semantics: l10n.challengeLbNext,
                onTap: hasNext ? () => onPage(page + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Contrast ratio of two colours (WCAG).
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

/// The theme's text colour that reads best on [background].
Color _onColor(AppThemeTokens tokens, Color background) =>
    _contrast(tokens.textPrimary, background) >=
        _contrast(tokens.textInverse, background)
    ? tokens.textPrimary
    : tokens.textInverse;

/// The first letter of a name (a whole Bangla letter with its signs).
String _initial(String handle) =>
    handle.characters.isEmpty ? '?' : handle.characters.first.toUpperCase();

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.challenge,
    required this.todayIndex,
    required this.today,
    required this.summary,
  });

  final AmalChallenge challenge;
  final int? todayIndex;
  final DateTime today;
  final ChallengeLeaderboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    // The theme turned around: its text colour as the card, its page
    // colour as the writing (dark in a light theme, light in a dark one).
    final background = tokens.textPrimary;
    final foreground = tokens.pageBackground;
    final muted = foreground.withValues(alpha: 0.78);
    final value = _contrast(tokens.secondaryAccent, background) >= 4.5
        ? tokens.secondaryAccent
        : foreground;
    final index = todayIndex;
    final String status;
    if (index == null) {
      status = today.isBefore(challenge.start)
          ? l10n.challengeLbStartsOn(
              DateFormat.MMMMd(l10n.localeName).format(challenge.start),
            )
          : l10n.challengeLbEnded;
    } else {
      final left = challenge.days - index - 1;
      status = left == 0
          ? l10n.challengeLbLastDay
          : l10n.challengeLbDayStatus(index + 1, left);
    }
    final number = NumberFormat.decimalPattern(l10n.localeName);

    Widget stat(String count, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: foreground.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                count,
                style: text.titleMedium?.copyWith(
                  color: value,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 2,
              style: text.labelSmall?.copyWith(color: muted),
            ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.primaryAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.emoji_events_outlined,
                  color: _onColor(tokens, tokens.primaryAccent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.grouped
                          ? l10n.challenge2Title
                          : l10n.challengeLeaderboardTitle,
                      style: text.titleMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(status, style: text.bodySmall?.copyWith(color: value)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              stat(
                summary == null ? '–' : number.format(summary!.people),
                l10n.challengeLbPeople,
              ),
              const SizedBox(width: 8),
              stat(
                summary == null ? '–' : number.format(summary!.noMissPeople),
                l10n.challengeLbNoMissPeople,
              ),
              const SizedBox(width: 8),
              stat(
                summary == null ? '–' : number.format(summary!.total),
                challenge.grouped
                    ? l10n.challenge2LbTotalPoints
                    : l10n.challengeLbTotalDhikr,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.rows, required this.days, this.percentDays});

  final List<ChallengeLeaderboardRow> rows;
  final int days;
  final int? percentDays;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    ChallengeLeaderboardRow? at(int place) =>
        rows.length >= place ? rows[place - 1] : null;
    // 1st: the theme's accent; 2nd: its muted grey; 3rd: its second
    // accent (no hardcoded silver or bronze, the owner 2026-12-07).
    Widget spot(int place, double height, Color color) {
      final row = at(place);
      return Expanded(
        flex: place == 1 ? 115 : 100,
        child: row == null
            ? const SizedBox.shrink()
            : _PodiumSpot(
                row: row,
                days: days,
                percentDays: percentDays,
                height: height,
                color: color,
                crown: place == 1,
              ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          spot(2, 70, tokens.textMuted),
          const SizedBox(width: 8),
          spot(1, 100, tokens.primaryAccent),
          const SizedBox(width: 8),
          spot(3, 52, tokens.secondaryAccent),
        ],
      ),
    );
  }
}

class _PodiumSpot extends StatelessWidget {
  const _PodiumSpot({
    required this.row,
    required this.days,
    required this.height,
    required this.color,
    required this.crown,
    this.percentDays,
  });

  final ChallengeLeaderboardRow row;
  final int days;

  /// Challenge 2: the share of these days' points instead of the total.
  final int? percentDays;
  final double height;
  final Color color;
  final bool crown;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final size = crown ? 64.0 : 52.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 22,
          child: crown
              ? CustomPaint(
                  size: const Size(30, 20),
                  painter: _CrownPainter(tokens.primaryAccent),
                )
              : null,
        ),
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: row.isMe ? tokens.mutedAccent : tokens.cardBackgroundSoft,
            border: Border.all(color: color, width: 3),
          ),
          child: Text(
            _initial(row.handle),
            style: text.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          row.isMe
              ? '${row.handle} (${l10n.challengeLeaderboardYou})'
              : row.handle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.labelLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '${l10n.challengeLbDays(row.daysComplete, days)} · '
          '${percentDays == null ? number.format(row.total) : l10n.challenge2LbPercent(number.format(challengeBoardPercent(row.total, percentDays!)))}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.labelSmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: 5),
        Container(
          height: height,
          width: double.infinity,
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Text(
            number.format(row.rank),
            style: text.headlineSmall?.copyWith(
              color: _onColor(tokens, color),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 34;
    final sy = size.height / 24;
    final path = Path()
      ..moveTo(3 * sx, 20 * sy)
      ..lineTo(6 * sx, 6 * sy)
      ..lineTo(12 * sx, 13 * sy)
      ..lineTo(17 * sx, 3 * sy)
      ..lineTo(22 * sx, 13 * sy)
      ..lineTo(28 * sx, 6 * sy)
      ..lineTo(31 * sx, 20 * sy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final text = Theme.of(context).textTheme;
    final foreground = selected
        ? _onColor(tokens, tokens.primaryAccent)
        : tokens.textSecondary;
    return Material(
      color: selected ? tokens.primaryAccent : tokens.pageBackground,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? tokens.primaryAccent : tokens.borderColor,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: text.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seven short bars, one per day: the theme's progress colours.
class _DayBars extends StatelessWidget {
  const _DayBars({required this.flags, required this.days});

  final List<bool> flags;
  final int days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SizedBox(
      width: 84,
      height: 4,
      child: Row(
        // Each bar takes the row's full 4 px (an empty box alone is 0 tall).
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var day = 0; day < days; day++) ...[
            if (day > 0) const SizedBox(width: 2),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: day < flags.length && flags[day]
                      ? tokens.progressFill
                      : tokens.progressTrack,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BoardRow extends StatelessWidget {
  const _BoardRow({required this.row, required this.days, this.percentDays});

  final ChallengeLeaderboardRow row;
  final int days;

  /// Challenge 2 (the plan's simpler row): rank, name, full days and the
  /// share; the seven day bars open on a tap, so the text stays large on a
  /// small phone.
  final int? percentDays;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final avatar = row.isMe ? tokens.primaryAccent : tokens.progressTrack;
    final percent = percentDays == null
        ? null
        : challengeBoardPercent(row.total, percentDays!);
    final name = row.isMe
        ? '${row.handle} (${l10n.challengeLeaderboardYou})'
        : row.handle;
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: row.isMe ? tokens.mutedAccent : null,
        border: Border(bottom: BorderSide(color: tokens.dividerColor)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                number.format(row.rank),
                style: text.titleSmall?.copyWith(
                  color: row.isMe ? tokens.textPrimary : tokens.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: avatar),
            child: Text(
              _initial(row.handle),
              style: text.titleSmall?.copyWith(
                color: _onColor(tokens, avatar),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (percent == null ? text.bodyMedium : text.bodyLarge)
                      ?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (percent == null) ...[
                  const SizedBox(height: 5),
                  _DayBars(flags: row.dayFlags, days: days),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                percent == null
                    ? number.format(row.total)
                    : l10n.challenge2LbPercent(number.format(percent)),
                key: percent == null
                    ? null
                    : ValueKey('challenge-board-percent-${row.rank}'),
                style: (percent == null ? text.bodyMedium : text.titleMedium)
                    ?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                l10n.challengeLbDays(row.daysComplete, days),
                style: text.labelSmall?.copyWith(color: tokens.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
    if (percent == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('challenge-board-row-${row.rank}'),
        onTap: () => _showRowDays(context, row, days, percent),
        child: content,
      ),
    );
  }
}

/// A challenge 2 row's days, on a tap: the seven day bars and the points.
Future<void> _showRowDays(
  BuildContext context,
  ChallengeLeaderboardRow row,
  int days,
  int percent,
) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final l10n = AppLocalizations.of(sheetContext);
      final tokens = sheetContext.tokens;
      final text = Theme.of(sheetContext).textTheme;
      final number = NumberFormat.decimalPattern(l10n.localeName);
      return Padding(
        key: const ValueKey('challenge-board-row-days'),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row.handle,
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.challengeLbRank(row.rank)} · '
              '${l10n.challenge2LbPercent(number.format(percent))} · '
              '${l10n.challenge2LbMeLine(row.daysComplete, days, row.total)}',
              style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 16),
            Transform.scale(
              scale: 2.5,
              alignment: AlignmentDirectional.centerStart,
              child: _DayBars(flags: row.dayFlags, days: days),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

/// The user's place, always at the bottom, with "show me".
class _MeBar extends StatelessWidget {
  const _MeBar({
    super.key,
    required this.me,
    required this.days,
    required this.todayIndex,
    required this.onShowMe,
    this.points = false,
    this.percentDays,
  });

  /// Challenge 2: the total is points, not dhikr.
  final bool points;

  /// Challenge 2: the share of these days' points is shown too.
  final int? percentDays;
  final ChallengeLeaderboardRow me;
  final int days;
  final int? todayIndex;
  final VoidCallback onShowMe;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final index = todayIndex;
    final better = me.rankWithOneMoreDay;
    final todayOpen =
        index != null && (index >= me.dayFlags.length || !me.dayFlags[index]);
    final hint = todayOpen && better != null && better < me.rank
        ? ' · ${l10n.challengeLbMeHint(better)}'
        : '';
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: tokens.elevatedCardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.primaryAccent, width: 2),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ]),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tokens.primaryAccent,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                l10n.challengeLbRank(me.rank),
                style: text.titleSmall?.copyWith(
                  color: _onColor(tokens, tokens.primaryAccent),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.challengeLbMeTitle(me.handle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${percentDays != null
                      ? l10n.challenge2LbMeLinePercent(_n(l10n, me.daysComplete), _n(l10n, days), _n(l10n, challengeBoardPercent(me.total, percentDays!)))
                      : points
                      ? l10n.challenge2LbMeLine(me.daysComplete, days, me.total)
                      : l10n.challengeLbMeLine(me.daysComplete, days, me.total)}'
                  '$hint',
                  maxLines: 2,
                  style: text.labelSmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onShowMe,
            style: TextButton.styleFrom(
              backgroundColor: tokens.mutedAccent,
              foregroundColor: _onColor(tokens, tokens.mutedAccent),
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            child: Text(l10n.challengeLbShowMe),
          ),
        ],
      ),
    );
  }
}

String _n(AppLocalizations l10n, int value) =>
    NumberFormat.decimalPattern(l10n.localeName).format(value);

/// The tester's look at challenge 2's board before it starts: a few made-up
/// rows on day 3 (no server, no real people), as the real rows show them.
class ChallengeBoardPreview extends StatelessWidget {
  const ChallengeBoardPreview({required this.days, super.key});

  final int days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    const sample = [(3, 300), (3, 285), (2, 255), (2, 240), (1, 180)];
    return Container(
      key: const ValueKey('challenge-board-preview'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        children: [
          for (var i = 0; i < sample.length; i++)
            SizedBox(
              height: challengeBoardRowExtent,
              child: _BoardRow(
                row: ChallengeLeaderboardRow(
                  rank: i + 1,
                  handle: l10n.challenge2PreviewSampleName(_n(l10n, i + 1)),
                  daysComplete: sample[i].$1,
                  total: sample[i].$2,
                  isMe: i == 3,
                  dayFlags: [for (var d = 0; d < 3; d++) d < sample[i].$1],
                ),
                days: days,
                percentDays: 3,
              ),
            ),
        ],
      ),
    );
  }
}
