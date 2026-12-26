import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/amal_challenge.dart';
import 'amal_challenge_service.dart';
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
      // The tester's "see it as users will" switch only (the owner's
      // account, for a video): a day-1 board of made-up people around the
      // tester's own row; the server has no rows before the start.
      final shownToday = ref.watch(todayDateProvider);
      if (challengeLiveViewApplies(
        challenge,
        shownToday,
        on: ref.watch(challengeLiveViewProvider),
      )) {
        final days =
            ref.watch(challengeShownDaysProvider(id)).value ??
            const <ChallengeDay>[];
        final mine = days
            .where((day) => day.date.isAtSameMomentAs(shownToday))
            .firstOrNull;
        return MemoryChallengeLeaderboardSource(
          challengeLiveViewBoard(
            myHandle: ref.watch(challengeHandleProvider).value,
            myPoints: mine?.points ?? 0,
            myDayDone: mine?.complete ?? false,
            sisters:
                ref.watch(challengeGroupProvider(id)).value ==
                ChallengeGroup.sister,
          ),
          pastDays: 0,
        );
      }
      return ServerChallengeLeaderboardSource(
        ref.watch(challengeServerProvider),
        challenge,
      );
    });

/// Day 1 of challenge 2 for the tester's switch: made-up people and the
/// tester, in board order (days complete, then points; equal ranks for
/// ties, as the server's `rank()`).
List<ChallengeLeaderboardRow> challengeLiveViewBoard({
  required String? myHandle,
  required int myPoints,
  required bool myDayDone,
  bool sisters = false,
}) {
  const brothers = [
    ('abdullah_r', 100),
    ('tahmid', 100),
    ('hasan.m', 100),
    ('nafis', 95),
    ('rafi_islam', 90),
    ('sakib07', 85),
    ('imran', 80),
    ('mahir', 70),
    ('zayan', 65),
    ('arif.h', 55),
    ('tanvir', 45),
    ('rakib', 30),
  ];
  const sisterNames = [
    ('ayesha', 100),
    ('maryam_k', 100),
    ('fatima.z', 100),
    ('sumaiya', 95),
    ('nusrat', 90),
    ('tasnim', 85),
    ('raisa', 80),
    ('humaira', 70),
    ('sadia', 65),
    ('afia', 55),
    ('labiba', 45),
    ('maliha', 30),
  ];
  final people = <(String, int, bool, bool)>[
    for (final (name, points) in sisters ? sisterNames : brothers)
      (name, points, points >= 100, false),
    (myHandle ?? 'me', myPoints, myDayDone, true),
  ];
  people.sort((a, b) {
    final byDays = (b.$3 ? 1 : 0).compareTo(a.$3 ? 1 : 0);
    return byDays != 0 ? byDays : b.$2.compareTo(a.$2);
  });
  final rows = <ChallengeLeaderboardRow>[];
  for (var i = 0; i < people.length; i++) {
    final person = people[i];
    final previous = i == 0 ? null : people[i - 1];
    final rank =
        previous != null && previous.$3 == person.$3 && previous.$2 == person.$2
        ? rows[i - 1].rank
        : i + 1;
    rows.add(
      ChallengeLeaderboardRow(
        rank: rank,
        place: i + 1,
        handle: person.$1,
        daysComplete: person.$3 ? 1 : 0,
        total: person.$2,
        isMe: person.$4,
        dayFlags: [person.$3],
      ),
    );
  }
  return rows;
}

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
