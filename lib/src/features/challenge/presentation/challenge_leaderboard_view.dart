import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/challenge_leaderboard.dart';
import '../data/challenge_preview.dart';
import '../data/challenge_server.dart';
import '../domain/amal_challenge.dart';

/// The leaderboard tab for 100+ people (the owner, 2026-12-07; the second
/// design): a summary card, the top three on a podium, filters and search,
/// compact rows loaded as the list scrolls, the user's neighbours after a
/// gap, and the user's own bar pinned at the bottom. Every colour comes
/// from the theme.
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
  final _search = TextEditingController();
  Timer? _debounce;
  bool _searchOpen = false;
  bool _pendingShowMe = false;

  /// While "show me" scrolls, the end of the list loads nothing more (the
  /// user's row would move away).
  bool _jumping = false;
  double _headerHeight = 0;

  ChallengeLeaderboardController get _controller => ref.read(
    challengeLeaderboardControllerProvider(widget.challenge.id).notifier,
  );

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _jumping) return;
    if (_scroll.position.extentAfter < 600) unawaited(_controller.loadMore());
  }

  void _measureHeader() {
    final size = _headerKey.currentContext?.size;
    if (size != null) _headerHeight = size.height;
  }

  /// A new filter or search starts at the top (the podium comes and goes,
  /// so an old offset would land somewhere else).
  void _toTop() {
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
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

  /// Scrolls to the user's row (back to the whole board first when a
  /// filter hides it).
  void _showMe(ChallengeLeaderboardState state) {
    final me = state.me;
    if (me == null || !_scroll.hasClients) return;
    if (state.filtered && !state.rows.any((row) => row.isMe)) {
      _debounce?.cancel();
      _search.clear();
      setState(() {
        _searchOpen = false;
        _pendingShowMe = true;
      });
      _controller.setSearch('');
      _controller.setNoMiss(false);
      return;
    }
    final list = _listRows(state);
    final index = list.indexWhere((row) => row.isMe);
    final position = _scroll.position;
    double target;
    if (index >= 0) {
      target =
          _headerHeight +
          index * challengeBoardRowExtent -
          position.viewportDimension / 3;
    } else if (state.aroundAfterList.any((row) => row.isMe)) {
      target = position.maxScrollExtent;
    } else {
      target = 0; // on the podium
    }
    _jumping = true;
    unawaited(
      _scroll
          .animateTo(
            target.clamp(0, position.maxScrollExtent),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() => _jumping = false),
    );
  }

  /// The rows of the list card (the podium takes the top three of the
  /// whole board).
  List<ChallengeLeaderboardRow> _listRows(ChallengeLeaderboardState state) =>
      state.filtered ? state.rows : state.rows.skip(3).toList();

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
    final me = state.me;
    final list = _listRows(state);
    final after = state.aroundAfterList;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measureHeader();
      if (_pendingShowMe && !state.loading) {
        _pendingShowMe = false;
        _showMe(state);
      }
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
        if (!state.filtered && state.rows.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Podium(rows: state.rows.take(3).toList(), days: challenge.days),
        ],
        const SizedBox(height: 14),
        SingleChildScrollView(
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
    } else if (list.isEmpty && after.isEmpty) {
      body = SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Text(
            state.filtered
                ? l10n.challengeLbNoMatch
                : (state.rows.isEmpty ? l10n.challengeLeaderboardEmpty : ''),
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
        ),
      );
    } else {
      body = SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: DecoratedSliver(
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tokens.borderColor),
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverFixedExtentList(
                itemExtent: challengeBoardRowExtent,
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _BoardRow(row: list[index], days: challenge.days),
                  childCount: list.length,
                ),
              ),
              if (state.hasMore || state.loadingMore)
                SliverToBoxAdapter(
                  child: _NoteRow(
                    child: state.loadingMore
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.challengeLbMore),
                  ),
                ),
              if (after.isNotEmpty) ...[
                if (state.gapCount > 0)
                  SliverToBoxAdapter(
                    child: _NoteRow(
                      child: Text(l10n.challengeLbGap(state.gapCount)),
                    ),
                  ),
                SliverFixedExtentList(
                  itemExtent: challengeBoardRowExtent,
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _BoardRow(row: after[index], days: challenge.days),
                    childCount: after.length,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                  child: Text(
                    l10n.challengeLbOrderNote,
                    textAlign: TextAlign.center,
                    style: text.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: me == null ? 24 : 112),
              ),
            ],
          ),
        ),
        if (me != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 14,
            child: _MeBar(
              me: me,
              days: challenge.days,
              todayIndex: todayIndex,
              onShowMe: () => _showMe(state),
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
                      l10n.challengeLeaderboardTitle,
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
                l10n.challengeLbTotalDhikr,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.rows, required this.days});

  final List<ChallengeLeaderboardRow> rows;
  final int days;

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
  });

  final ChallengeLeaderboardRow row;
  final int days;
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
          '${number.format(row.total)}',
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

/// A short centred line inside the list card ("more below", a gap).
class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.dividerColor)),
      ),
      child: DefaultTextStyle.merge(
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        child: child,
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
  const _BoardRow({required this.row, required this.days});

  final ChallengeLeaderboardRow row;
  final int days;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final avatar = row.isMe ? tokens.primaryAccent : tokens.progressTrack;
    return Container(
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
                  row.isMe
                      ? '${row.handle} (${l10n.challengeLeaderboardYou})'
                      : row.handle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                _DayBars(flags: row.dayFlags, days: days),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                number.format(row.total),
                style: text.bodyMedium?.copyWith(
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
  }
}

/// The user's place, always at the bottom, with "show me".
class _MeBar extends StatelessWidget {
  const _MeBar({
    required this.me,
    required this.days,
    required this.todayIndex,
    required this.onShowMe,
  });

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
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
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
                  '${l10n.challengeLbMeLine(me.daysComplete, days, me.total)}'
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
