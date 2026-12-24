import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_client_provider.dart';

/// Everyone's totals in a challenge (the "সম্মিলিত অর্জন" card; the owner,
/// 2026-12-25): both groups together, nobody's own numbers, and nothing
/// about a sister's prayer-or-dua choice (migration 0094).
class ChallengeCommunityTotals {
  const ChallengeCommunityTotals({
    required this.participants,
    required this.durood,
    required this.istighfar,
    required this.quranReadMinutes,
    required this.quranListenMinutes,
    required this.completeDays,
  });

  /// The function's one row (a list of one map, or the map).
  factory ChallengeCommunityTotals.fromResult(Object? result) {
    final row = result is List && result.isNotEmpty ? result.first : result;
    final map = row is Map ? row : const {};
    int number(String key) => (map[key] as num?)?.toInt() ?? 0;
    return ChallengeCommunityTotals(
      participants: number('participants'),
      durood: number('durood'),
      istighfar: number('istighfar'),
      quranReadMinutes: number('quran_read_minutes'),
      quranListenMinutes: number('quran_listen_minutes'),
      completeDays: number('complete_days'),
    );
  }

  final int participants;
  final int durood;
  final int istighfar;
  final int quranReadMinutes;
  final int quranListenMinutes;
  final int completeDays;
}

/// Asks the server once when the card shows, and keeps the answer for five
/// minutes (the free plan: no polling). Throws when offline; the card then
/// says so.
final challengeCommunityTotalsProvider = FutureProvider.autoDispose
    .family<ChallengeCommunityTotals, String>((ref, challengeId) async {
      final client = ref.watch(supabaseClientProvider);
      if (client == null || client.auth.currentUser == null) {
        throw StateError('no server');
      }
      final result = await client.rpc(
        'challenge_community_totals',
        params: {'p_challenge_id': challengeId},
      );
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 5), link.close);
      ref.onDispose(timer.cancel);
      return ChallengeCommunityTotals.fromResult(result);
    });
