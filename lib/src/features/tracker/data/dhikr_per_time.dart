/// "প্রতিবার" (the user's decision, 2026-11-20; plan doc step 3): a dhikr
/// in routine times has one count per time ("প্রতিবার কতবার"), and the
/// day's target is the sum over its times (Subhanallah 33 in five times =
/// 33 each, 165 a day). Before, the day's target was the main number and a
/// time without a target of its own counted towards it, so 33 after Fajr
/// showed every other time as done.
///
/// Stored in the synced `metadata_json`: [dhikrPerTimeKey] holds the count
/// and `slot_targets` holds every time's count (the per-time count, or the
/// user's own number for that time). `target_value` is the sum, so the day
/// count, its cap and every older reader keep working. `session_target` is
/// set too, but it is local only (not synced).
library;

/// The per-time count in a dhikr's metadata.
const dhikrPerTimeKey = 'per_time_target';

/// A dhikr's targets after [dhikrPerTimeTargets].
final class DhikrPerTimeTargets {
  const DhikrPerTimeTargets({
    required this.metadata,
    required this.targetValue,
    required this.sessionTarget,
  });

  final Map<String, dynamic> metadata;

  /// The day's target.
  final double? targetValue;

  /// The per-time count (null without routine times).
  final double? sessionTarget;
}

/// The targets of a dhikr in routine times [keys] (their stored values)
/// with [metadata], [targetValue] and [sessionTarget] as they are now:
/// - with times: the per-time count is [dhikrPerTimeKey], or for an item
///   that has none yet the old [targetValue] (existing dhikr become "per
///   time"); every time gets it in `slot_targets` unless it has its own
///   number; the day's target is their sum;
/// - without times: an item that had a per-time count keeps it as its day
///   target, and the per-time keys go;
/// - no count at all: nothing changes.
/// Running it again on its result changes nothing.
DhikrPerTimeTargets dhikrPerTimeTargets({
  required List<String> keys,
  required Map<String, dynamic> metadata,
  required double? targetValue,
  required double? sessionTarget,
}) {
  final next = Map<String, dynamic>.from(metadata);
  final stored = next[dhikrPerTimeKey];
  final storedCount = stored is num && stored > 0 ? stored.toDouble() : null;
  final unchanged = DhikrPerTimeTargets(
    metadata: next,
    targetValue: targetValue,
    sessionTarget: sessionTarget,
  );

  if (keys.isEmpty) {
    if (!next.containsKey(dhikrPerTimeKey)) return unchanged;
    next.remove(dhikrPerTimeKey);
    next.remove('slot_targets');
    return DhikrPerTimeTargets(
      metadata: next,
      targetValue: storedCount ?? targetValue,
      sessionTarget: null,
    );
  }

  final own = next['slot_targets'];
  final perTime =
      storedCount ??
      _sameOwnCount(keys, own) ??
      (targetValue != null && targetValue > 0 ? targetValue : null);
  if (perTime == null) return unchanged;

  final slots = <String, dynamic>{};
  var total = 0.0;
  for (final key in keys) {
    final value = own is Map ? own[key] : null;
    final count = value is num && value > 0 ? value.toDouble() : perTime;
    slots[key] = count;
    total += count;
  }
  next[dhikrPerTimeKey] = perTime;
  next['slot_targets'] = slots;
  return DhikrPerTimeTargets(
    metadata: next,
    targetValue: total,
    sessionTarget: perTime,
  );
}

/// The count every one of [keys] has of its own in [own] (`slot_targets`),
/// when they all have the same; else null. An older item whose times all
/// had 33 of their own counts 33 per time, not its old day target.
double? _sameOwnCount(List<String> keys, Object? own) {
  if (own is! Map) return null;
  double? count;
  for (final key in keys) {
    final value = own[key];
    if (value is! num || value <= 0) return null;
    if (count != null && count != value.toDouble()) return null;
    count = value.toDouble();
  }
  return count;
}
