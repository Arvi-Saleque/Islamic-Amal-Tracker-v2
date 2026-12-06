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

  /// Joins the user on the server (needs a claimed name). Joining again is
  /// fine. Throws when the server cannot be reached.
  Future<void> join(AmalChallenge challenge) async {
    final client = _client;
    if (client == null) throw StateError('no server');
    await client.rpc(
      'join_challenge',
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
      if (!error.message.contains('not joined')) rethrow;
      await join(challenge);
      await send();
    }
  }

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
  'p_counts': {
    for (final dhikr in challenge.dhikr) dhikr.key: day.countOf(dhikr.key),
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
  });

  factory ChallengeLeaderboardRow.fromJson(Map<String, dynamic> json) =>
      ChallengeLeaderboardRow(
        rank: (json['rank'] as num).toInt(),
        handle: json['handle'] as String,
        daysComplete: (json['days_complete'] as num).toInt(),
        total: (json['total'] as num).toInt(),
        isMe: json['is_me'] == true,
      );

  final int rank;
  final String handle;
  final int daysComplete;
  final int total;
  final bool isMe;
}

final challengeServerProvider = Provider<ChallengeServer>((ref) {
  return ChallengeServer(
    ref.watch(supabaseClientProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

/// The leaderboard of a challenge (pull to refresh invalidates it).
final challengeLeaderboardProvider = FutureProvider.autoDispose
    .family<List<ChallengeLeaderboardRow>, String>((ref, id) async {
      if (kChallengePreview) {
        // The user's own name on the made-up board (for the video).
        final handle = await ref.watch(challengeHandleProvider.future);
        return [
          for (final row in challengePreviewLeaderboard)
            row.isMe && handle != null
                ? ChallengeLeaderboardRow(
                    rank: row.rank,
                    handle: handle,
                    daysComplete: row.daysComplete,
                    total: row.total,
                    isMe: true,
                  )
                : row,
        ];
      }
      final challenge = currentAmalChallenge(ref.watch(todayDateProvider));
      if (challenge == null || challenge.id != id) return const [];
      return ref.watch(challengeServerProvider).leaderboard(challenge);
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
    pending = days;
    timer?.cancel();
    timer = Timer(const Duration(seconds: 5), flush);
  }, fireImmediately: true);
});

String _isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
