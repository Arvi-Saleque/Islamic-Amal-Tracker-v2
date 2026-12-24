import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/amal_challenge.dart';
import 'challenge_handle.dart';
import 'challenge_preview.dart';
import 'challenge_server.dart';

/// Where the leaderboard comes from: the server, or made-up rows in the
/// video build.
abstract class ChallengeLeaderboardSource {
  Future<List<ChallengeLeaderboardRow>> page({
    required int offset,
    required int limit,
    String search = '',
    bool noMiss = false,
  });

  Future<List<ChallengeLeaderboardRow>> aroundMe({int radius = 1});

  Future<ChallengeLeaderboardSummary> summary();
}

class ServerChallengeLeaderboardSource implements ChallengeLeaderboardSource {
  const ServerChallengeLeaderboardSource(this._server, this._challenge);

  final ChallengeServer _server;
  final AmalChallenge _challenge;

  @override
  Future<List<ChallengeLeaderboardRow>> page({
    required int offset,
    required int limit,
    String search = '',
    bool noMiss = false,
  }) => _server.leaderboardPage(
    _challenge,
    offset: offset,
    limit: limit,
    search: search,
    noMiss: noMiss,
  );

  @override
  Future<List<ChallengeLeaderboardRow>> aroundMe({int radius = 1}) =>
      _server.leaderboardAroundMe(_challenge, radius: radius);

  @override
  Future<ChallengeLeaderboardSummary> summary() =>
      _server.leaderboardSummary(_challenge);
}

/// Rows in memory, filtered and paged like the server does it (the video
/// build, and tests).
class MemoryChallengeLeaderboardSource implements ChallengeLeaderboardSource {
  MemoryChallengeLeaderboardSource(this.rows, {required this.pastDays});

  final List<ChallengeLeaderboardRow> rows;

  /// Days before today (a row "missed no day" when these are complete).
  final int pastDays;

  bool _noMiss(ChallengeLeaderboardRow row) => [
    for (var day = 0; day < pastDays; day++)
      day < row.dayFlags.length && row.dayFlags[day],
  ].every((done) => done);

  @override
  Future<List<ChallengeLeaderboardRow>> page({
    required int offset,
    required int limit,
    String search = '',
    bool noMiss = false,
  }) async {
    final needle = search.trim().toLowerCase();
    final matching = rows.where(
      (row) =>
          (!noMiss || _noMiss(row)) &&
          (needle.isEmpty || row.handle.toLowerCase().contains(needle)),
    );
    return matching.skip(offset).take(limit).toList();
  }

  @override
  Future<List<ChallengeLeaderboardRow>> aroundMe({int radius = 1}) async {
    final index = rows.indexWhere((row) => row.isMe);
    if (index < 0) return const [];
    final me = rows[index];
    final oneMore = me.dayFlags.contains(false)
        ? 1 +
              rows
                  .where(
                    (row) =>
                        !row.isMe &&
                        (row.daysComplete > me.daysComplete + 1 ||
                            (row.daysComplete == me.daysComplete + 1 &&
                                row.total > me.total)),
                  )
                  .length
        : null;
    return [
      for (
        var i = (index - radius).clamp(0, rows.length);
        i <= (index + radius).clamp(0, rows.length - 1);
        i++
      )
        i == index
            ? ChallengeLeaderboardRow(
                rank: me.rank,
                place: me.place,
                handle: me.handle,
                daysComplete: me.daysComplete,
                total: me.total,
                isMe: true,
                dayFlags: me.dayFlags,
                rankWithOneMoreDay: oneMore,
              )
            : rows[i],
    ];
  }

  @override
  Future<ChallengeLeaderboardSummary> summary() async =>
      ChallengeLeaderboardSummary(
        people: rows.length,
        noMissPeople: rows.where(_noMiss).length,
        total: rows.fold(0, (sum, row) => sum + row.total),
      );
}

/// The leaderboard's source for a challenge id.
final challengeLeaderboardSourceProvider =
    Provider.family<ChallengeLeaderboardSource, String>((ref, id) {
      // The board of the challenge asked for (challenge 2 has one board per
      // group, the server picks the caller's). Builds up to 4125 always
      // asked for challenge 1's board here.
      final challenge = amalChallengeById(id) ?? niyamahChallenge;
      if (kChallengePreview) {
        final handle = ref.watch(challengeHandleProvider).value;
        final today = ref.watch(challengeTodayProvider);
        return MemoryChallengeLeaderboardSource(
          challengePreviewBoard(myHandle: handle),
          pastDays: (challenge.indexOf(today) ?? 0).clamp(0, challenge.days),
        );
      }
      return ServerChallengeLeaderboardSource(
        ref.watch(challengeServerProvider),
        challenge,
      );
    });

/// What the leaderboard screen shows: one numbered page of the board.
class ChallengeLeaderboardState {
  const ChallengeLeaderboardState({
    this.summary,
    this.rows = const [],
    this.mine,
    this.page = 1,
    this.hasNext = false,
    this.loading = true,
    this.error,
    this.search = '',
    this.noMiss = false,
  });

  /// People on one page (the owner, 2026-12-07: pages, not a long scroll).
  static const pageSize = 20;

  final ChallengeLeaderboardSummary? summary;

  /// The rows of [page] in board order (search and filter applied).
  final List<ChallengeLeaderboardRow> rows;

  /// The user's own row from the server (it has the "one more day" rank).
  final ChallengeLeaderboardRow? mine;

  /// The page shown, from 1.
  final int page;
  final bool hasNext;
  final bool loading;
  final Object? error;
  final String search;
  final bool noMiss;

  bool get filtered => noMiss || search.trim().isNotEmpty;

  bool get hasPrevious => page > 1;

  /// The user's row.
  ChallengeLeaderboardRow? get me {
    if (mine != null) return mine;
    for (final row in rows) {
      if (row.isMe) return row;
    }
    return null;
  }

  /// People in the list now (unknown while searching).
  int? get count {
    if (search.trim().isNotEmpty) return null;
    final summary = this.summary;
    if (summary == null) return null;
    return noMiss ? summary.noMissPeople : summary.people;
  }

  /// Pages in the list now (unknown while searching).
  int? get pageCount {
    final count = this.count;
    if (count == null) return null;
    return count == 0 ? 1 : (count + pageSize - 1) ~/ pageSize;
  }

  /// Position of the first row of this page in the list, from 1.
  int get firstPosition => (page - 1) * pageSize + 1;

  /// The page of the whole board that has the user.
  int? get myPage {
    final me = this.me;
    if (me == null) return null;
    return (me.place - 1) ~/ pageSize + 1;
  }

  ChallengeLeaderboardState copyWith({
    ChallengeLeaderboardSummary? summary,
    List<ChallengeLeaderboardRow>? rows,
    ChallengeLeaderboardRow? mine,
    int? page,
    bool? hasNext,
    bool? loading,
    Object? error,
    bool clearError = false,
    String? search,
    bool? noMiss,
  }) => ChallengeLeaderboardState(
    summary: summary ?? this.summary,
    rows: rows ?? this.rows,
    mine: mine ?? this.mine,
    page: page ?? this.page,
    hasNext: hasNext ?? this.hasNext,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    search: search ?? this.search,
    noMiss: noMiss ?? this.noMiss,
  );
}

/// Loads the board one numbered page at a time (100+ people, the owner
/// 2026-12-07), with the summary and the user's own row; search and the
/// "missed no day" filter start again at page 1.
class ChallengeLeaderboardController
    extends Notifier<ChallengeLeaderboardState> {
  ChallengeLeaderboardController(this.challengeId);

  final String challengeId;

  static const pageSize = ChallengeLeaderboardState.pageSize;

  /// Drops answers of a load that a newer one replaced.
  int _generation = 0;

  ChallengeLeaderboardSource get _source =>
      ref.read(challengeLeaderboardSourceProvider(challengeId));

  @override
  ChallengeLeaderboardState build() {
    ref.watch(challengeLeaderboardSourceProvider(challengeId));
    Future.microtask(reload);
    return const ChallengeLeaderboardState();
  }

  /// The summary, the user's row and the page shown (pull to refresh).
  Future<void> reload() async {
    final generation = ++_generation;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final source = _source;
      final results = await Future.wait([
        source.summary(),
        _fetch(state.page, state.search, state.noMiss),
        source.aroundMe(radius: 0),
      ]);
      if (generation != _generation || !ref.mounted) return;
      final page = results[1] as (List<ChallengeLeaderboardRow>, bool);
      ChallengeLeaderboardRow? mine;
      for (final row in results[2] as List<ChallengeLeaderboardRow>) {
        if (row.isMe) mine = row;
      }
      state = ChallengeLeaderboardState(
        summary: results[0] as ChallengeLeaderboardSummary,
        rows: page.$1,
        mine: mine,
        page: state.page,
        hasNext: page.$2,
        loading: false,
        search: state.search,
        noMiss: state.noMiss,
      );
    } catch (error) {
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(loading: false, error: error);
    }
  }

  /// One page, and whether another comes after it.
  Future<(List<ChallengeLeaderboardRow>, bool)> _fetch(
    int page,
    String search,
    bool noMiss,
  ) async {
    final rows = await _source.page(
      offset: (page - 1) * pageSize,
      limit: pageSize + 1,
      search: search,
      noMiss: noMiss,
    );
    return (rows.take(pageSize).toList(), rows.length > pageSize);
  }

  /// Shows [page] (from 1) of the list as it is filtered now.
  Future<void> goToPage(int page) async {
    final last = state.pageCount;
    if (page < 1 || (last != null && page > last)) return;
    final generation = ++_generation;
    state = state.copyWith(page: page, loading: true, clearError: true);
    try {
      final result = await _fetch(page, state.search, state.noMiss);
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(
        rows: result.$1,
        hasNext: result.$2,
        loading: false,
      );
    } catch (error) {
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(loading: false, error: error);
    }
  }

  void setSearch(String search) {
    if (search.trim() == state.search.trim()) return;
    state = state.copyWith(search: search);
    unawaited(goToPage(1));
  }

  void setNoMiss(bool noMiss) {
    if (noMiss == state.noMiss) return;
    state = state.copyWith(noMiss: noMiss);
    unawaited(goToPage(1));
  }

  /// The whole board at the page that has the user.
  Future<void> showMe() async {
    final page = state.myPage;
    if (page == null) return;
    if (!state.filtered && state.page == page && !state.loading) return;
    state = state.copyWith(search: '', noMiss: false);
    await goToPage(page);
  }
}

final challengeLeaderboardControllerProvider = NotifierProvider.autoDispose
    .family<ChallengeLeaderboardController, ChallengeLeaderboardState, String>(
      ChallengeLeaderboardController.new,
    );
