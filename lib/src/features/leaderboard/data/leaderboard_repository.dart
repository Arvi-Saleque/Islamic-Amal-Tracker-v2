import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_client_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../prayer/domain/prayer_gender.dart';
import '../domain/leaderboard_period.dart';

/// The member's place on the boards (`points_status`).
class LeaderboardStatus {
  const LeaderboardStatus({
    required this.joined,
    this.gender,
    this.mode = LeaderboardMode.self,
    this.code,
    this.handle,
    this.genderLocked = false,
    this.genderChangesLeft = 0,
    this.bestStreak = 0,
    this.currentStreak = 0,
    this.badge = 0,
    this.excluded = false,
  });

  factory LeaderboardStatus.fromJson(Map<String, Object?> json) =>
      LeaderboardStatus(
        joined: json['joined'] == true,
        gender: prayerGenderFromValue(json['gender'] as String?),
        mode: LeaderboardMode.fromValue(json['mode'] as String?),
        code: json['code'] as String?,
        handle: json['handle'] as String?,
        genderLocked: json['gender_locked'] == true,
        genderChangesLeft: (json['gender_changes_left'] as num?)?.toInt() ?? 0,
        bestStreak: (json['best_streak'] as num?)?.toInt() ?? 0,
        currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
        badge: (json['badge'] as num?)?.toInt() ?? 0,
        excluded: json['excluded'] == true,
      );

  static const notJoined = LeaderboardStatus(joined: false);

  final bool joined;

  /// The board's ভাই / বোন on the server (may lag the app's when the
  /// change limit is used up, see [genderLocked]).
  final PrayerGender? gender;
  final LeaderboardMode mode;
  final String? code;

  /// The challenge name, if the member has one.
  final String? handle;

  /// The app says the other gender, but the changes are used up.
  final bool genderLocked;
  final int genderChangesLeft;
  final int bestStreak;
  final int currentStreak;
  final int badge;
  final bool excluded;
}

/// One row of a board.
class LeaderboardRow {
  const LeaderboardRow({
    required this.place,
    required this.score,
    required this.points,
    required this.provisional,
    required this.badge,
    required this.handle,
    required this.code,
    required this.isMe,
  });

  factory LeaderboardRow.fromJson(Map<String, Object?> json) => LeaderboardRow(
    place: (json['place'] as num?)?.toInt() ?? 0,
    score: (json['score'] as num?)?.toDouble() ?? 0,
    points: (json['points'] as num?)?.toInt() ?? 0,
    provisional: json['provisional'] == true,
    badge: (json['badge'] as num?)?.toInt() ?? 0,
    handle: json['handle'] as String?,
    code: (json['code'] as String?) ?? '',
    isMe: json['is_me'] == true,
  );

  /// Equal scores share a place (two at #2, the next is #4).
  final int place;

  /// Points (brothers), per cent (sisters) or days (Rijalul Fajr).
  final double score;
  final int points;

  /// A sister with fewer than three counted days: not final yet.
  final bool provisional;
  final int badge;

  /// The challenge name when the member shows it, else null (then [code]).
  final String? handle;
  final String code;
  final bool isMe;
}

/// A board's head count, the member's row and the top three.
class LeaderboardSummary {
  const LeaderboardSummary({
    required this.people,
    required this.me,
    required this.top,
  });

  factory LeaderboardSummary.fromJson(Map<String, Object?> json) =>
      LeaderboardSummary(
        people: (json['people'] as num?)?.toInt() ?? 0,
        me: json['me'] is Map
            ? LeaderboardRow.fromJson((json['me'] as Map).cast())
            : null,
        top: [
          for (final row in (json['top'] as List? ?? const []))
            LeaderboardRow.fromJson((row as Map).cast()),
        ],
      );

  final int people;
  final LeaderboardRow? me;
  final List<LeaderboardRow> top;
}

/// One of the member's own days (My Progress).
class LeaderboardDay {
  const LeaderboardDay({
    required this.day,
    required this.points,
    required this.maxPoints,
    required this.eligible,
    required this.allFard,
    required this.allSunnah,
    required this.perfect,
    required this.fajrTakbir,
    required this.parts,
    required this.isFinal,
    this.counts = const {},
  });

  factory LeaderboardDay.fromJson(Map<String, Object?> json) {
    final raw = json['parts'];
    final parts = raw is Map ? (raw['parts'] as Map?) ?? const {} : const {};
    final counts = raw is Map ? (raw['counts'] as Map?) ?? const {} : const {};
    return LeaderboardDay(
      day: DateTime.parse(json['day'] as String),
      points: (json['points'] as num?)?.toInt() ?? 0,
      maxPoints: (json['max_points'] as num?)?.toInt() ?? 0,
      eligible: json['eligible'] != false,
      allFard: json['all_fard'] == true,
      allSunnah: json['all_sunnah'] == true,
      perfect: json['perfect'] == true,
      fajrTakbir: json['fajr_takbir'] == true,
      parts: {
        for (final entry in parts.entries)
          '${entry.key}': (entry.value as num?)?.toInt() ?? 0,
      },
      isFinal: json['final'] == true,
      counts: {
        for (final entry in counts.entries)
          '${entry.key}': (entry.value as num?)?.toInt() ?? 0,
      },
    );
  }

  final DateTime day;
  final int points;
  final int maxPoints;
  final bool eligible;
  final bool allFard;
  final bool allSunnah;
  final bool perfect;
  final bool fajrTakbir;

  /// fard, sunnah, amal, dhikr, quran, target.
  final Map<String, int> parts;
  final bool isFinal;

  /// prayers (counted), prayed, top, sunnah, sunnah_total (`points_days`
  /// keeps them beside the parts).
  final Map<String, int> counts;
}

/// Why a board call failed.
enum LeaderboardProblem { offline, genderMissing, handleMissing, notJoined }

class LeaderboardException implements Exception {
  const LeaderboardException(this.problem);

  final LeaderboardProblem problem;

  @override
  String toString() => 'LeaderboardException($problem)';
}

String _date(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The boards' server side (supabase/migrations/0087_points_leaderboard.sql).
/// The phone sends no points: the server counts them from the rows it
/// already syncs.
class LeaderboardRepository {
  const LeaderboardRepository(this._client);

  final SupabaseClient? _client;

  SupabaseClient get _c {
    final client = _client;
    if (client == null || client.auth.currentSession == null) {
      throw const LeaderboardException(LeaderboardProblem.offline);
    }
    return client;
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on LeaderboardException {
      rethrow;
    } on PostgrestException catch (error) {
      final message = error.message;
      if (message.contains('gender_missing')) {
        throw const LeaderboardException(LeaderboardProblem.genderMissing);
      }
      if (message.contains('handle_missing')) {
        throw const LeaderboardException(LeaderboardProblem.handleMissing);
      }
      if (message.contains('not joined')) {
        throw const LeaderboardException(LeaderboardProblem.notJoined);
      }
      throw const LeaderboardException(LeaderboardProblem.offline);
    } catch (_) {
      throw const LeaderboardException(LeaderboardProblem.offline);
    }
  }

  /// The member's status; [gender] is the app's ভাই / বোন now (a change
  /// moves the member to the other board, a few times at most).
  Future<LeaderboardStatus> status(PrayerGender? gender) => _call(() async {
    final result = await _c.rpc(
      'points_status',
      params: {'p_gender': gender?.value},
    );
    return LeaderboardStatus.fromJson((result as Map).cast());
  });

  Future<LeaderboardStatus> join(PrayerGender gender, LeaderboardMode mode) =>
      _call(() async {
        final result = await _c.rpc(
          'points_join',
          params: {'p_gender': gender.value, 'p_mode': mode.value},
        );
        return LeaderboardStatus.fromJson((result as Map).cast());
      });

  Future<LeaderboardStatus> setMode(LeaderboardMode mode) => _call(() async {
    final result = await _c.rpc(
      'points_set_mode',
      params: {'p_mode': mode.value},
    );
    return LeaderboardStatus.fromJson((result as Map).cast());
  });

  Future<void> leave() => _call(() => _c.rpc('points_leave'));

  /// Counts the member's last two weeks again (the server does it at most
  /// once a minute).
  Future<void> refreshMe() => _call(() => _c.rpc('points_refresh_me'));

  Future<LeaderboardSummary> summary(
    LeaderboardBoard board,
    DateTime from,
    DateTime to,
  ) => _call(() async {
    final result = await _c.rpc(
      'points_board_summary',
      params: {
        'p_board': board.value,
        'p_from': _date(from),
        'p_to': _date(to),
      },
    );
    return LeaderboardSummary.fromJson((result as Map).cast());
  });

  Future<List<LeaderboardRow>> page(
    LeaderboardBoard board,
    DateTime from,
    DateTime to, {
    int offset = 0,
    int limit = 20,
  }) => _call(() async {
    final rows = await _c.rpc(
      'points_board_page',
      params: {
        'p_board': board.value,
        'p_from': _date(from),
        'p_to': _date(to),
        'p_offset': offset,
        'p_limit': limit,
      },
    );
    return [
      for (final row in rows as List)
        LeaderboardRow.fromJson((row as Map).cast()),
    ];
  });

  Future<List<LeaderboardDay>> myDays(DateTime from, DateTime to) =>
      _call(() async {
        final rows = await _c.rpc(
          'points_my_days',
          params: {'p_from': _date(from), 'p_to': _date(to)},
        );
        return [
          for (final row in rows as List)
            LeaderboardDay.fromJson((row as Map).cast()),
        ];
      });
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRepository(ref.watch(supabaseClientProvider)),
);
