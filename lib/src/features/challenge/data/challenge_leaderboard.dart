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
      // One challenge so far (8-14 Dec 2026).
      final challenge = niyamahChallenge;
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

/// What the leaderboard screen shows.
class ChallengeLeaderboardState {
  const ChallengeLeaderboardState({
    this.summary,
    this.rows = const [],
    this.around = const [],
    this.hasMore = false,
    this.loading = true,
    this.loadingMore = false,
    this.error,
    this.search = '',
    this.noMiss = false,
  });

  final ChallengeLeaderboardSummary? summary;

  /// Loaded rows in board order (search and filter applied).
  final List<ChallengeLeaderboardRow> rows;

  /// The user's row and their neighbours (the whole board only).
  final List<ChallengeLeaderboardRow> around;
  final bool hasMore;
  final bool loading;
  final bool loadingMore;
  final Object? error;
  final String search;
  final bool noMiss;

  bool get filtered => noMiss || search.trim().isNotEmpty;

  /// The user's row, from the neighbours (it has the "one more day" rank)
  /// or the list.
  ChallengeLeaderboardRow? get me {
    for (final row in around) {
      if (row.isMe) return row;
    }
    for (final row in rows) {
      if (row.isMe) return row;
    }
    return null;
  }

  /// Neighbour rows that come after the loaded list (shown after a gap).
  List<ChallengeLeaderboardRow> get aroundAfterList {
    if (filtered || around.isEmpty) return const [];
    final last = rows.isEmpty ? 0 : rows.last.place;
    return [
      for (final row in around)
        if (row.place > last) row,
    ];
  }

  /// People between the loaded list and the neighbours.
  int get gapCount {
    final after = aroundAfterList;
    if (after.isEmpty) return 0;
    final last = rows.isEmpty ? 0 : rows.last.place;
    return after.first.place - last - 1;
  }

  ChallengeLeaderboardState copyWith({
    ChallengeLeaderboardSummary? summary,
    List<ChallengeLeaderboardRow>? rows,
    List<ChallengeLeaderboardRow>? around,
    bool? hasMore,
    bool? loading,
    bool? loadingMore,
    Object? error,
    bool clearError = false,
    String? search,
    bool? noMiss,
  }) => ChallengeLeaderboardState(
    summary: summary ?? this.summary,
    rows: rows ?? this.rows,
    around: around ?? this.around,
    hasMore: hasMore ?? this.hasMore,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
    search: search ?? this.search,
    noMiss: noMiss ?? this.noMiss,
  );
}

/// Loads the board a page at a time (100+ people, the owner 2026-12-07),
/// with the user's neighbours and the summary; search and the "missed no
/// day" filter load again from the top.
class ChallengeLeaderboardController
    extends Notifier<ChallengeLeaderboardState> {
  ChallengeLeaderboardController(this.challengeId);

  final String challengeId;

  static const pageSize = 50;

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

  /// Everything again from the top (pull to refresh, filter, search).
  Future<void> reload() async {
    final generation = ++_generation;
    final search = state.search;
    final noMiss = state.noMiss;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final source = _source;
      final results = await Future.wait([
        source.summary(),
        source.page(offset: 0, limit: pageSize, search: search, noMiss: noMiss),
        source.aroundMe(),
      ]);
      if (generation != _generation || !ref.mounted) return;
      final rows = results[1] as List<ChallengeLeaderboardRow>;
      state = state.copyWith(
        summary: results[0] as ChallengeLeaderboardSummary,
        rows: rows,
        around: results[2] as List<ChallengeLeaderboardRow>,
        hasMore: rows.length == pageSize,
        loading: false,
        loadingMore: false,
      );
    } catch (error) {
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(loading: false, loadingMore: false, error: error);
    }
  }

  /// The next page (when the list nears its end).
  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final generation = _generation;
    state = state.copyWith(loadingMore: true);
    try {
      final next = await _source.page(
        offset: state.rows.length,
        limit: pageSize,
        search: state.search,
        noMiss: state.noMiss,
      );
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(
        rows: [...state.rows, ...next],
        hasMore: next.length == pageSize,
        loadingMore: false,
      );
    } catch (_) {
      if (generation != _generation || !ref.mounted) return;
      state = state.copyWith(loadingMore: false);
    }
  }

  void setSearch(String search) {
    if (search.trim() == state.search.trim()) return;
    state = state.copyWith(search: search);
    unawaited(reload());
  }

  void setNoMiss(bool noMiss) {
    if (noMiss == state.noMiss) return;
    state = state.copyWith(noMiss: noMiss);
    unawaited(reload());
  }
}

final challengeLeaderboardControllerProvider = NotifierProvider.autoDispose
    .family<ChallengeLeaderboardController, ChallengeLeaderboardState, String>(
      ChallengeLeaderboardController.new,
    );
