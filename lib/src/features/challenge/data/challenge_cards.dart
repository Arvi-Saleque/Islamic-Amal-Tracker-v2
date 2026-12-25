import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../../../core/database/routine_time_key.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../../reminders/data/dhikr_interval_settings.dart';
import '../../routine_times/data/routine_amal_set.dart';
import '../../tracker/data/tracker_repository.dart';
import '../domain/amal_challenge.dart';

/// The amal challenge's own cards (the owner, 2026-12-11).
///
/// Before, the challenge counted every dhikr card whose NAME matched one of
/// its dhikr: a user's own extra "তিন কুল" card added up (18 instead of 6),
/// and a card spelled "দুরুদ" did not count. Now join puts a tag in the
/// metadata of exactly one card per challenge dhikr, and only tagged cards
/// count. The tag survives a rename and syncs with the card.

/// Metadata key: the challenge id the card belongs to.
const challengeTagKey = 'challenge';

/// Metadata key: the challenge dhikr key of the card.
const challengeDhikrTagKey = 'challenge_key';

Map<String, Object?> _metadata(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return const {};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, Object?>) return decoded;
  } catch (_) {}
  return const {};
}

/// The challenge dhikr key [item] is the card of in [challenge], or null.
/// Metadata on an item the user had that a challenge put away while it
/// runs (the one-a-day "মিসওয়াক ব্যবহার" amal, challenge 2): the
/// challenge's id, so it can come back.
const challengeSetAsideKey = 'challenge_set_aside';

/// Metadata on an item a challenge 2 made itself (the challenge's id): if
/// the user does not keep that amal after the challenge, it is put away.
/// An item the user had before is never put away.
const challengeMadeKey = 'challenge_made';

/// Metadata on an item the user had before joining a challenge 2: its day
/// target, times and metadata from before ({"id", "target_value",
/// "session_target", "routine_slot", "metadata"}), put back if the user
/// does not keep that amal after the challenge.
const challengeBeforeKey = 'challenge_before';

/// Any key [item] carries for [challenge] (its dhikr's or an extra item's,
/// such as challenge 2's miswak), or null.
String? challengeTagOf(TrackerItem item, AmalChallenge challenge) {
  final metadata = _metadata(item);
  if (metadata[challengeTagKey] != challenge.id) return null;
  final key = metadata[challengeDhikrTagKey];
  return key is String ? key : null;
}

String? challengeCardKey(TrackerItem item, AmalChallenge challenge) {
  final metadata = _metadata(item);
  if (metadata[challengeTagKey] != challenge.id) return null;
  final key = metadata[challengeDhikrTagKey];
  if (key is! String) return null;
  return challenge.dhikr.any((dhikr) => dhikr.key == key) ? key : null;
}

/// Whether [item] is a card of the challenge shown on [today].
bool isCurrentChallengeCard(TrackerItem item, DateTime today) {
  final challenge = currentAmalChallenge(today);
  return challenge != null && challengeCardKey(item, challenge) != null;
}

/// The challenge key [item] is tagged with (one of its dhikr cards, or
/// challenge 2's miswak, Quran and waqt dua items), while the challenge runs
/// or is about to run on [today] (until its last day), or null.
String? _runningChallengeKeyOf(TrackerItem item, DateTime today) {
  final challenge = currentAmalChallenge(today);
  if (challenge == null) return null;
  final day = DateTime(today.year, today.month, today.day);
  if (day.isAfter(challenge.lastDay)) return null;
  return challengeTagOf(item, challenge);
}

/// Whether [item] is one of the challenge's items (its dhikr cards and,
/// since 2026-12-25, challenge 2's miswak, Quran and waqt dua items) while
/// the challenge runs or is about to run on [today]: it can't be removed
/// (archived, deleted, its category removed) until the challenge ends (the
/// owner, 2026-12-11: a removed card stopped counting).
bool isProtectedChallengeCard(TrackerItem item, DateTime today) =>
    _runningChallengeKeyOf(item, today) != null;

/// Whether [item] is an item of the challenge running or about to run on
/// [today], whose count, target and times are fixed until the challenge
/// ends: the morning/evening cards ("3 is 3, 7 is 7"; the owner,
/// 2026-12-11), since 2026-12-25 Istighfar and Durood too (the owner: the
/// challenge's cards are not editable), and challenge 2's miswak, Quran and
/// waqt dua items (the owner, 2026-12-25: not to be moved or removed).
bool isLockedChallengeCard(TrackerItem item, DateTime today) =>
    _runningChallengeKeyOf(item, today) != null;

int _byAge(TrackerItem a, TrackerItem b) {
  final byDate = a.createdAt.compareTo(b.createdAt);
  return byDate != 0 ? byDate : a.id.compareTo(b.id);
}

/// The one card of each challenge dhikr among [items]: the oldest tagged
/// one (two devices could each tag one before they sync).
Map<String, TrackerItem> challengeCards(
  Iterable<TrackerItem> items,
  AmalChallenge challenge,
) {
  final result = <String, TrackerItem>{};
  final sorted = [
    for (final item in items)
      if (item.deletedAt == null) item,
  ]..sort(_byAge);
  for (final item in sorted) {
    final key = challengeCardKey(item, challenge);
    if (key != null) result.putIfAbsent(key, () => item);
  }
  return result;
}

DhikrIntervalKind? _intervalKindOf(String key) => switch (key) {
  'astaghfirullah' => DhikrIntervalKind.istighfar,
  'durood_shareef' => DhikrIntervalKind.durood,
  _ => null,
};

/// Which card gets each challenge dhikr's tag (pure, tested):
/// 1. the card that has it already;
/// 2. Istighfar and Durood: the card their reminders count into
///    ([dhikrIntervalItemsOf]), so reminders and the challenge are one card;
/// 3. else the card join used ([states], same rule as join: no copies).
Map<String, TrackerItem> challengeCardChoice({
  required AmalChallenge challenge,
  required List<TrackerItem> dhikrItems,
  required Map<String, (RoutineAmalState, TrackerItem?)> states,
}) {
  final tagged = challengeCards(dhikrItems, challenge);
  final result = <String, TrackerItem>{};
  for (final dhikr in challenge.dhikr) {
    final kind = _intervalKindOf(dhikr.key);
    final item =
        tagged[dhikr.key] ??
        (kind == null
            ? null
            : dhikrIntervalItemsOf(
                kind,
                dhikrItems,
              ).where((item) => item.deletedAt == null).firstOrNull) ??
        states[dhikr.key]?.$2;
    if (item != null) result[dhikr.key] = item;
  }
  return result;
}

/// What one day's log of a challenge card counts (pure, tested):
/// - Istighfar/Durood (any time): the whole day's count, at most
///   [ChallengeDhikr.dayMax];
/// - a morning/evening dhikr: each of its times counts at most
///   [ChallengeDhikr.perTime] (3 at Fajr + 3 at Maghrib, never 6 at Fajr);
///   counts in other times do not count. A log without per-time counts
///   counts its day's count up to the day target.
int challengeLogCount(ChallengeDhikr dhikr, DhikrLog log) {
  final day = log.completedCount < 0 ? 0 : log.completedCount;
  if (dhikr.anyTime) return day > dhikr.dayMax ? dhikr.dayMax : day;
  final sessions = DhikrLogCounts.of(log).sessionCounts;
  if (sessions.isEmpty) return day > dhikr.dayTarget ? dhikr.dayTarget : day;
  var total = 0;
  for (final slot in dhikr.slots) {
    final count = sessions[RoutineTimeKey.builtin(slot).value] ?? 0;
    total += count < 0 ? 0 : (count > dhikr.perTime ? dhikr.perTime : count);
  }
  return total;
}

/// The challenge's cards the user removed, by key, for the keys that have
/// no live tagged card in [liveItems] (pure, tested): the newest removed
/// tagged card of each, whose counts move into the card that replaces it.
Map<String, TrackerItem> challengeRemovedCards({
  required AmalChallenge challenge,
  required Iterable<TrackerItem> liveItems,
  required Iterable<TrackerItem> removedItems,
}) {
  final live = challengeCards(liveItems, challenge);
  final result = <String, TrackerItem>{};
  final newestFirst = removedItems.toList()..sort((a, b) => _byAge(b, a));
  for (final item in newestFirst) {
    final key = challengeCardKey(item, challenge);
    if (key == null || live.containsKey(key)) continue;
    result.putIfAbsent(key, () => item);
  }
  return result;
}
