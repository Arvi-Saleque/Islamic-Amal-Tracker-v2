import 'dart:convert';

/// Helper to safely store structured reflection fields inside the existing `note` text field.
/// Ensures that old logs are not broken, and that new logs serialize gracefully.
class ReflectionNoteHelper {
  static Map<String, dynamic> parseNote(String? note) {
    if (note == null || note.isEmpty) return {};

    // Check if it looks like JSON
    if (note.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(note);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        // Fallback to treating it as plain text if parsing fails
      }
    }

    return {'privateNote': note};
  }

  static String? encodeNote({
    String? trigger,
    String? response,
    String? repentance,
    String? nextPlan,
    String? privateNote,
  }) {
    final map = <String, dynamic>{};
    if (trigger != null && trigger.trim().isNotEmpty) {
      map['trigger'] = trigger.trim();
    }
    if (response != null && response.trim().isNotEmpty) {
      map['response'] = response.trim();
    }
    if (repentance != null && repentance.trim().isNotEmpty) {
      map['repentance'] = repentance.trim();
    }
    if (nextPlan != null && nextPlan.trim().isNotEmpty) {
      map['nextPlan'] = nextPlan.trim();
    }
    if (privateNote != null && privateNote.trim().isNotEmpty) {
      map['privateNote'] = privateNote.trim();
    }

    if (map.isEmpty) return null;

    // If it only has a private note, just return the string directly to maintain
    // compatibility and save space (and it's cleaner).
    if (map.length == 1 && map.containsKey('privateNote')) {
      return map['privateNote'] as String;
    }

    return jsonEncode(map);
  }

  /// Extracts just the private note for display in UI cards to avoid showing raw JSON.
  static String? extractDisplayNote(String? rawNote) {
    final parsed = parseNote(rawNote);
    final note = parsed['privateNote'] as String?;
    if (note != null && note.trim().isNotEmpty) {
      return note;
    }
    return null;
  }

  /// Checks if there are any non-empty guided reflection details (trigger, response, repentance, nextPlan, privateNote).
  static bool hasAnySavedReflectionDetail(String? rawNote) {
    final parsed = parseNote(rawNote);
    final keysToCheck = [
      'trigger',
      'response',
      'repentance',
      'nextPlan',
      'privateNote',
    ];
    for (final key in keysToCheck) {
      final value = parsed[key] as String?;
      if (value != null && value.trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }
}
