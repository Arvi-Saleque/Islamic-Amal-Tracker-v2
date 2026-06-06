import 'dart:convert';

/// Helper to safely store structured gratitude fields inside the existing `note` text field.
/// Ensures compatibility and offline-first synchronization.
class GratitudeNoteHelper {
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
    String? privateNote,
    String? expressed,
    String? reflection,
  }) {
    final map = <String, dynamic>{};
    if (privateNote != null && privateNote.trim().isNotEmpty) {
      map['privateNote'] = privateNote.trim();
    }
    if (expressed != null && expressed.trim().isNotEmpty) {
      map['expressed'] = expressed.trim();
    }
    if (reflection != null && reflection.trim().isNotEmpty) {
      map['reflection'] = reflection.trim();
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

  /// Checks if there are any non-empty guided reflection details (privateNote, expressed, reflection).
  static bool hasAnySavedGratitudeDetail(String? rawNote) {
    final parsed = parseNote(rawNote);
    final keysToCheck = ['privateNote', 'expressed', 'reflection'];
    for (final key in keysToCheck) {
      final value = parsed[key] as String?;
      if (value != null && value.trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }
}
