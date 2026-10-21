import 'dart:convert';

/// Counter changes an outbox operation made, kept next to its payload on this
/// device only (stripped before a push). A conflict on a counter row (kaza
/// trackers and logs) then adds them to the server's values instead of
/// throwing one phone's change away.
abstract final class SyncLocalDelta {
  static const payloadKey = '_localDelta';

  /// [payload] with [delta] attached; an empty delta attaches nothing.
  static Map<String, dynamic> attach(
    Map<String, dynamic> payload,
    Map<String, Object?> delta,
  ) {
    if (delta.isEmpty) return payload;
    return {...payload, payloadKey: delta};
  }

  /// The delta of a stored outbox payload, or null if it has none.
  static Map<String, Object?>? read(String payloadJson) {
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is! Map) return null;
      final delta = decoded[payloadKey];
      return delta is Map ? Map<String, Object?>.from(delta) : null;
    } catch (_) {
      return null;
    }
  }

  /// Adds the counter deltas of [next] to [into]; a non-counter value
  /// (e.g. a daily target the edit set) is replaced by [next]'s.
  static Map<String, Object?> combine(
    Map<String, Object?> into,
    Map<String, Object?> next,
    Set<String> counterFields,
  ) {
    final combined = Map<String, Object?>.from(into);
    for (final entry in next.entries) {
      if (counterFields.contains(entry.key)) {
        final a = combined[entry.key];
        final b = entry.value;
        combined[entry.key] =
            (a is num ? a.toInt() : 0) + (b is num ? b.toInt() : 0);
      } else {
        combined[entry.key] = entry.value;
      }
    }
    return combined;
  }
}
