import 'database_enums.dart';

/// The stored name of a routine time inside a `routine_slot` list: a
/// built-in time's value (`after_fajr`) or `time:<plan block remote id>` for
/// a custom time. See docs/notes/time_system_design.md.
///
/// Unlike [RoutineSlot.listFromValue], parsing keeps keys it does not know,
/// so code that rewrites an item's times never drops a custom time (or a
/// time added by a newer build).
class RoutineTimeKey {
  const RoutineTimeKey._(this.value);

  factory RoutineTimeKey.builtin(RoutineSlot slot) =>
      RoutineTimeKey._(slot.value);

  factory RoutineTimeKey.custom(String remoteId) =>
      RoutineTimeKey._('$customPrefix$remoteId');

  static const customPrefix = 'time:';

  /// A key from one stored part; null for an empty part.
  static RoutineTimeKey? tryParse(String raw) {
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : RoutineTimeKey._(trimmed);
  }

  final String value;

  RoutineSlot? get builtin => RoutineSlot.fromValue(value);

  bool get isBuiltin => builtin != null;

  /// The plan block remote id of a custom time, else null.
  String? get customRemoteId {
    if (!value.startsWith(customPrefix)) return null;
    final id = value.substring(customPrefix.length);
    return id.isEmpty ? null : id;
  }

  bool get isCustom => customRemoteId != null;

  /// Every key of a stored `routine_slot` value, in stored order, without
  /// empty parts or duplicates. Unknown keys are kept.
  static List<RoutineTimeKey> listFromValue(String? stored) {
    if (stored == null || stored.trim().isEmpty) return const [];
    final keys = <RoutineTimeKey>[];
    for (final part in stored.split(',')) {
      final key = tryParse(part);
      if (key != null && !keys.contains(key)) keys.add(key);
    }
    return keys;
  }

  /// The first key of a stored value (what a single "when" choice shows),
  /// or null.
  static RoutineTimeKey? firstFromValue(String? stored) {
    final keys = listFromValue(stored);
    return keys.isEmpty ? null : keys.first;
  }

  /// The stored value of [keys] (null when there are none).
  static String? joinValue(Iterable<RoutineTimeKey> keys) {
    final unique = <String>[];
    for (final key in keys) {
      if (!unique.contains(key.value)) unique.add(key.value);
    }
    return unique.isEmpty ? null : unique.join(',');
  }

  /// [current] with [from] replaced by [to] in place (other keys kept);
  /// [to] == null means "no routine time at all" (an empty list), the way
  /// the single "When" choice works.
  static List<RoutineTimeKey> replaceInList(
    List<RoutineTimeKey> current, {
    required RoutineTimeKey? from,
    required RoutineTimeKey? to,
  }) {
    if (to == null) return const [];
    if (from == to) return List.of(current);
    final next = <RoutineTimeKey>[];
    var placed = false;
    for (final key in current) {
      if (key == from) {
        if (!current.contains(to)) {
          next.add(to);
          placed = true;
        }
        continue;
      }
      if (key == to) placed = true;
      next.add(key);
    }
    if (!placed) next.add(to);
    return next;
  }

  @override
  bool operator ==(Object other) =>
      other is RoutineTimeKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
