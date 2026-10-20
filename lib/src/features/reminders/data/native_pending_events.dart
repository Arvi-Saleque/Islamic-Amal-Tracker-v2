import 'dart:convert';

/// Splits the native event string (see `NativeReminderEventStore.kt`) into
/// single events.
///
/// Current builds write one JSON object per line. Older builds joined events
/// with `;`, which can also appear inside an event (a dhikr mission text in
/// the payload), so `;`-joined parts are glued back together until they form
/// valid JSON. Legacy `ruleId:ACTION:millis` entries contain no `;`.
List<String> splitNativePendingEvents(String pending) {
  final entries = <String>[];
  for (final line in pending.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    if (_isJsonObject(trimmed)) {
      entries.add(trimmed);
      continue;
    }
    String? buffer;
    for (final piece in trimmed.split(';')) {
      buffer = buffer == null ? piece : '$buffer;$piece';
      final candidate = buffer.trim();
      if (candidate.isEmpty) {
        buffer = null;
        continue;
      }
      if (!candidate.startsWith('{') || _isJsonObject(candidate)) {
        entries.add(candidate);
        buffer = null;
      }
    }
    final rest = buffer?.trim() ?? '';
    if (rest.isNotEmpty) entries.add(rest);
  }
  return entries;
}

bool _isJsonObject(String text) {
  if (!text.startsWith('{')) return false;
  try {
    return jsonDecode(text) is Map;
  } catch (_) {
    return false;
  }
}
