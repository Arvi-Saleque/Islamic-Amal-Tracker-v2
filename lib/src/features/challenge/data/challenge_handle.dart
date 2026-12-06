import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/data/settings_repository.dart';
import 'challenge_preview.dart';

/// The name a user shows on the challenge leaderboard instead of their
/// email (the owner, 2026-12-06: people may not want their email shown).
/// One per account, kept for later weeks; unique, case ignored.

/// Synced setting with the user's own name (so the card shows it offline
/// and on every device).
const challengeHandleSettingKey = 'challenge.handle';

const challengeHandleMinLength = 3;
const challengeHandleMaxLength = 20;

/// Why a name cannot be used.
enum ChallengeHandleProblem {
  /// Nothing typed: "নাম লিখুন".
  empty,

  /// Too short / long or a sign that is not allowed.
  invalid,

  /// Someone else has it (checked on the server).
  taken,

  /// The server could not be reached.
  offline,
}

/// The name as it is stored: trimmed, inner spaces folded to one.
String normalizeChallengeHandle(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), ' ');

/// Letters of any script (Bangla too, with its vowel signs), digits,
/// `_`, `.` and single spaces.
final _allowed = RegExp(r'^[\p{L}\p{M}\p{N}_. ]+$', unicode: true);

/// What is wrong with [raw] before asking the server, or null.
ChallengeHandleProblem? checkChallengeHandle(String raw) {
  final handle = normalizeChallengeHandle(raw);
  if (handle.isEmpty) return ChallengeHandleProblem.empty;
  final length = handle.runes.length;
  if (length < challengeHandleMinLength ||
      length > challengeHandleMaxLength ||
      !_allowed.hasMatch(handle)) {
    return ChallengeHandleProblem.invalid;
  }
  return null;
}

/// The user's leaderboard name, or null before they chose one.
final challengeHandleProvider = StreamProvider<String?>((ref) {
  if (kChallengePreview) {
    return Stream.value(ref.watch(challengePreviewJoinProvider));
  }
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(challengeHandleSettingKey)
      .map((value) => value == null || value.trim().isEmpty ? null : value);
});
