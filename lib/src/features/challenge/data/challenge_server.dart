import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_client_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../home/presentation/providers/home_date_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/amal_challenge.dart';
import 'amal_challenge_service.dart';
import 'challenge_handle.dart';
import 'challenge_preview.dart';

/// The challenge's server side (supabase/migrations/0076_amal_challenge.sql):
/// the leaderboard name, the join, each day's counts and the leaderboard.
class ChallengeServer {
  const ChallengeServer(this._client, this._settings);

  final SupabaseClient? _client;
  final SettingsRepository _settings;

  /// Reserves [handle] for the user and keeps it in the synced setting;
  /// null when it is theirs now, else why not.
  Future<ChallengeHandleProblem?> claim(String handle) async {
    final local = checkChallengeHandle(handle);
    if (local != null) return local;
    final client = _client;
    if (client == null) return ChallengeHandleProblem.offline;
    final name = normalizeChallengeHandle(handle);
    final Object? result;
    try {
      result = await client.rpc(
        'claim_challenge_handle',
        params: {'p_handle': name},
      );
    } catch (_) {
      return ChallengeHandleProblem.offline;
    }
    switch (result) {
      case 'ok':
        await _settings.setSettingValue(challengeHandleSettingKey, name);
        return null;
      case 'taken':
        return ChallengeHandleProblem.taken;
      case 'invalid':
        return ChallengeHandleProblem.invalid;
      default:
        return ChallengeHandleProblem.offline;
    }
  }

  /// The account's name on the server (`challenge_handles`, readable by its
  /// owner), or null when it has none yet. Keeps the synced setting in step,
  /// so the name shows offline and on every device. Throws when the server
  /// cannot be reached, so a missing name is never guessed.
  Future<String?> myHandle() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) throw StateError('no server');
    final row = await client
        .from('challenge_handles')
        .select('handle')
        .eq('user_id', user.id)
        .maybeSingle();
    final handle = (row?['handle'] as String?)?.trim();
    if (handle == null || handle.isEmpty) return null;
    final stored = await _settings.getSettingValue(challengeHandleSettingKey);
    if (stored != handle) {
      await _settings.setSettingValue(challengeHandleSettingKey, handle);
    }
    return handle;
  }

  /// Joins the user on the server (needs a claimed name). Joining again is
  /// fine. Throws when the server cannot be reached.
  Future<void> join(AmalChallenge challenge, {ChallengeGroup? group}) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    await client.rpc(
      'join_challenge',
      params: {
        'p_challenge_id': challenge.id,
        // A challenge with groups (0092) needs the group.
        if (challenge.grouped && group != null) 'p_group': group.value,
      },
    );
  }

  /// The tester account's fresh start (0093 `reset_my_challenge`): the
  /// server forgets the user's join, days and report log of [challenge].
  /// The server refuses anyone but the tester. Throws when it cannot be
  /// reached or says no.
  Future<void> resetMine(AmalChallenge challenge) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    await client.rpc(
      'reset_my_challenge',
      params: {'p_challenge_id': challenge.id},
    );
  }

  /// Sends one day's counts (the server sums them and keeps the latest).
  Future<void> reportDay(AmalChallenge challenge, ChallengeDay day) async {
    final client = _client;
    if (client == null) return;
    Future<void> send() => client.rpc(
      'report_challenge_day',
      params: challengeDayParams(challenge, day),
    );
    try {
      await send();
    } on PostgrestException catch (error) {
      // Joined on the phone but the server join was lost: join and retry.
      if (!error.message.contains('not joined') &&
          !error.message.contains('no group')) {
        rethrow;
      }
      await join(challenge, group: day.group);
      await send();
    }
  }

  /// One page of the board (supabase/migrations/0078): rows in board order
  /// from [offset], at most [limit] (100); [search] matches part of a name,
  /// [noMiss] keeps people who missed no day.
  Future<List<ChallengeLeaderboardRow>> leaderboardPage(
    AmalChallenge challenge, {
    int offset = 0,
    int limit = 50,
    String search = '',
    bool noMiss = false,
  }) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    final rows = await client.rpc(
      'challenge_leaderboard_page',
      params: {
        'p_challenge_id': challenge.id,
        'p_offset': offset,
        'p_limit': limit,
        'p_search': search.trim().isEmpty ? null : search.trim(),
        'p_no_miss': noMiss,
      },
    );
    return _rows(rows, challenge);
  }

  /// The user's row and [radius] rows above and below (empty when not on
  /// the board).
  Future<List<ChallengeLeaderboardRow>> leaderboardAroundMe(
    AmalChallenge challenge, {
    int radius = 1,
  }) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    final rows = await client.rpc(
      'challenge_leaderboard_around_me',
      params: {'p_challenge_id': challenge.id, 'p_radius': radius},
    );
    return _rows(rows, challenge);
  }

  /// People, people who missed no day, everyone's total.
  Future<ChallengeLeaderboardSummary> leaderboardSummary(
    AmalChallenge challenge,
  ) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    final rows = await client.rpc(
      'challenge_leaderboard_summary',
      params: {'p_challenge_id': challenge.id},
    );
    final list = rows as List;
    if (list.isEmpty) {
      return const ChallengeLeaderboardSummary(
        people: 0,
        noMissPeople: 0,
        total: 0,
      );
    }
    return ChallengeLeaderboardSummary.fromJson(
      Map<String, dynamic>.from(list.first as Map),
    );
  }

  static List<ChallengeLeaderboardRow> _rows(
    Object? rows,
    AmalChallenge challenge,
  ) => [
    for (final row in rows as List)
      ChallengeLeaderboardRow.fromJson(
        Map<String, dynamic>.from(row as Map),
        skipDays: challenge.boardDaysBefore,
      ),
  ];

  /// The top [limit] and the user's own row.
  Future<List<ChallengeLeaderboardRow>> leaderboard(
    AmalChallenge challenge, {
    int limit = 50,
  }) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    final rows = await client.rpc(
      'challenge_leaderboard',
      params: {'p_challenge_id': challenge.id, 'p_limit': limit},
    );
    return [
      for (final row in rows as List)
        ChallengeLeaderboardRow.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }
}

/// What `report_challenge_day` gets for [day] (pure, tested).
Map<String, Object?> challengeDayParams(
  AmalChallenge challenge,
  ChallengeDay day,
) => {
  'p_challenge_id': challenge.id,
  'p_day': _isoDay(day.date),
  'p_counts': challenge.grouped
      ? {
          // Counts only: a sister's prayer time is one "waqt" count,
          // never whether she prayed or made dua; her Quran is one count
          // too ([challengeCombinedCount]), never whether she read or
          // listened (the owner, 2026-12-25).
          for (final part in challenge.partsOf(day.group!))
            part.key: challengeCombinedCount(part, day.dhikrCounts),
        }
      : {
          for (final dhikr in challenge.dhikr)
            dhikr.key: day.countOf(dhikr.key),
        },
  'p_complete': day.complete,
};

/// One leaderboard line.
class ChallengeLeaderboardRow {
  const ChallengeLeaderboardRow({
    required this.rank,
    required this.handle,
    required this.daysComplete,
    required this.total,
    required this.isMe,
    int? place,
    this.dayFlags = const [],
    this.rankWithOneMoreDay,
  }) : place = place ?? rank;

  /// [skipDays]: the server's day flags start that many days before the
  /// app's first day ([AmalChallenge.boardDaysBefore]).
  factory ChallengeLeaderboardRow.fromJson(
    Map<String, dynamic> json, {
    int skipDays = 0,
  }) {
    final rank = (json['rank'] as num).toInt();
    final flags = json['day_flags'];
    final oneMore = json['rank_with_one_more_day'];
    return ChallengeLeaderboardRow(
      rank: rank,
      place: (json['place'] as num?)?.toInt() ?? rank,
      handle: json['handle'] as String,
      daysComplete: (json['days_complete'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      isMe: json['is_me'] == true,
      dayFlags: flags is String
          ? [for (final char in flags.split('').skip(skipDays)) char == '1']
          : const [],
      rankWithOneMoreDay: oneMore is num ? oneMore.toInt() : null,
    );
  }

  /// Rank among everyone (ties share it).
  final int rank;

  /// Position in the board order (1, 2, 3 ... even in a tie).
  final int place;
  final String handle;
  final int daysComplete;
  final int total;
  final bool isMe;

  /// Whether each challenge day is complete, day 1 first.
  final List<bool> dayFlags;

  /// The caller's rank if one more day were complete (their own row only).
  final int? rankWithOneMoreDay;

  ChallengeLeaderboardRow copyWith({String? handle}) => ChallengeLeaderboardRow(
    rank: rank,
    place: place,
    handle: handle ?? this.handle,
    daysComplete: daysComplete,
    total: total,
    isMe: isMe,
    dayFlags: dayFlags,
    rankWithOneMoreDay: rankWithOneMoreDay,
  );
}

/// The leaderboard's summary card numbers.
class ChallengeLeaderboardSummary {
  const ChallengeLeaderboardSummary({
    required this.people,
    required this.noMissPeople,
    required this.total,
  });

  factory ChallengeLeaderboardSummary.fromJson(Map<String, dynamic> json) =>
      ChallengeLeaderboardSummary(
        people: (json['people'] as num?)?.toInt() ?? 0,
        noMissPeople: (json['no_miss_people'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
      );

  final int people;

  /// People with every day before today complete.
  final int noMissPeople;
  final int total;
}

final challengeServerProvider = Provider<ChallengeServer>((ref) {
  return ChallengeServer(
    ref.watch(supabaseClientProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

/// Sends the joined user's challenge days to the server a few seconds after
/// a count changes (only days whose numbers changed since the last send);
/// quiet when offline, tried again with the next change or the next start.
/// Kept alive by the app.
final challengeDayReporterProvider = Provider<void>((ref) {
  if (kChallengePreview) return;
  final challenge = currentAmalChallenge(ref.watch(todayDateProvider));
  if (challenge == null) return;
  if (ref.watch(authNotifierProvider) is! AuthAuthenticated) return;
  final joined = ref.watch(challengeJoinedProvider(challenge.id)).value;
  if (joined == null) return;
  // After the end screen's answer nothing more is sent: an amal the user
  // did not keep may be put away, and it would count zero on past days.
  if (ref.watch(challengeHabitsStateProvider(challenge.id)).value ==
      challengeHabitsSaved) {
    return;
  }
  // Builds up to 4110 joined without tagging the challenge's cards.
  ref.watch(challengeCardTaggerProvider(challenge.id));
  final server = ref.watch(challengeServerProvider);

  final sent = <String, String>{};
  var pending = const <ChallengeDay>[];
  var sending = false;
  Timer? timer;
  ref.onDispose(() => timer?.cancel());

  Future<void> flush() async {
    if (sending) return;
    sending = true;
    try {
      for (final day in pending) {
        final params = challengeDayParams(challenge, day);
        final key = params['p_day']! as String;
        final body = jsonEncode(params);
        if (sent[key] == body) continue;
        try {
          await server.reportDay(challenge, day);
          sent[key] = body;
        } catch (_) {
          // Offline or the server said no: the next change tries again.
        }
      }
    } finally {
      sending = false;
    }
  }

  ref.listen(challengeDaysProvider(challenge.id), (_, next) {
    final days = next.value;
    if (days == null || days.isEmpty) return;
    // A challenge with groups reports only once the group is known.
    if (challenge.grouped && days.first.group == null) return;
    pending = days;
    timer?.cancel();
    timer = Timer(const Duration(seconds: 5), flush);
  }, fireImmediately: true);
});

String _isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
