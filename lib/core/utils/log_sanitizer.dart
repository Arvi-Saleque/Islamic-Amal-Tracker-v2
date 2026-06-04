

/// A centralized log sanitizer utility to scrub sensitive data (auth tokens,
/// passwords, OTPs, magic links, private notes, reflection content, and gunah logs)
/// from log files, diagnostic exports, error messages, and sync conflict maps.
class LogSanitizer {
  LogSanitizer._();

  static const _sensitiveKeys = {
    'note',
    'notes',
    'private_notes',
    'gunah_details',
    'content',
    'body',
    'details',
    'description',
    'metadata_json',
    'custom_notes',
    'reason',
    'note_content',
    'reflection',
    'reflection_body',
    'reflectionBody',
    'private_note',
    'privateNote',
    'password',
    'otp',
    'access_token',
    'refresh_token',
    'apikey',
    'authorization',
  };

  static const _allowedMetadataFields = {
    'id',
    'remote_id',
    'remoteId',
    'user_id',
    'userId',
    'tracker_item_id',
    'tracker_item_local_id',
    'tracker_item_remote_id',
    'log_date',
    'logged_at',
    'completed_at',
    'status',
    'resistance_count',
    'is_private',
    'sync_status',
    'syncStatus',
    'created_at',
    'updated_at',
    'deleted_at',
    'version',
    'last_synced_at',
    'source_device_id',
  };

  /// Sanitizes raw string data (e.g. error messages, network payloads, tracebacks)
  /// by redacting JWTs, secrets, query parameters, credential values, magic links, and notes.
  static String sanitizeString(String message) {
    if (message.trim().isEmpty) return message;

    var text = message;

    // 1. Redact JWTs (starts with eyJ, contains base64/JWT character ranges)
    text = text.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9._-]{16,}'),
      '<redacted_jwt>',
    );

    // 2. Redact Supabase API secrets
    text = text.replaceAll(
      RegExp(r'sb_[a-zA-Z0-9._-]+'),
      '<redacted_secret>',
    );

    // 3. Redact credentials/tokens in key-value query/JSON formats
    final sensitivePatterns = <RegExp>[
      RegExp(r'access_token=([^&\s,}]+)', caseSensitive: false),
      RegExp(r'refresh_token=([^&\s,}]+)', caseSensitive: false),
      RegExp(r'apikey[:=]\s*([^,\s}]+)', caseSensitive: false),
      RegExp(r'authorization[:=]\s*bearer\s+([^,\s}]+)', caseSensitive: false),
      RegExp(r'password[:=]\s*([^,\s}]+)', caseSensitive: false),
      RegExp(r'otp[:=]\s*([^,\s}]+)', caseSensitive: false),
      RegExp(r'email_confirmation_token=([^&\s,}]+)', caseSensitive: false),
    ];
    for (final pattern in sensitivePatterns) {
      text = text.replaceAllMapped(pattern, (match) {
        final source = match.group(0) ?? '';
        final separator = source.contains(':') ? ':' : '=';
        final key = source.split(RegExp(r'[:=]')).first;
        return '$key$separator <redacted>';
      });
    }

    // 4. Redact magic links / email confirmation URLs
    text = text.replaceAll(
      RegExp(r'https?://[^\s/]+/verify\?[^\s&,}]+', caseSensitive: false),
      '<redacted_magic_link>',
    );

    // 5. Redact payloadJson printed by Drift or JSON objects containing sensitive keys
    text = text.replaceAll(
      RegExp(r'payloadJson:\s*.*?(?=,\s*[a-zA-Z_]+:|$)'),
      'payloadJson: <redacted_payload>',
    );

    // 6. Redact raw nested JSON-like segments if they contain sensitive attributes
    text = text.replaceAllMapped(
      RegExp(r'\{[^{}]*\}'),
      (match) {
        final jsonStr = match.group(0)!;
        if (_hasSensitiveKeys(jsonStr)) {
          return '<redacted_json_payload>';
        }
        return jsonStr;
      },
    );

    return text;
  }

  /// Sanitizes map payload attributes based on strict metadata allowlist rules
  /// for sensitive tables (reflection_logs / gunah_logs) and generic sensitive key redactors.
  static Map<String, dynamic> sanitizeMap(
    Map<String, dynamic> payload, {
    String? tableName,
  }) {
    if (tableName == 'reflection_logs' || tableName == 'gunah_logs') {
      final safePayload = <String, dynamic>{};
      for (final entry in payload.entries) {
        if (_allowedMetadataFields.contains(entry.key)) {
          safePayload[entry.key] = entry.value;
        } else {
          safePayload[entry.key] = '[REDACTED]';
        }
      }
      return safePayload;
    }

    final copy = <String, dynamic>{};
    for (final entry in payload.entries) {
      final key = entry.key;
      final val = entry.value;

      if (_sensitiveKeys.contains(key)) {
        copy[key] = '[REDACTED]';
      } else if (val is Map<String, dynamic>) {
        copy[key] = sanitizeMap(val, tableName: tableName);
      } else if (val is List) {
        copy[key] =
            val.map((item) {
              if (item is Map<String, dynamic>) {
                return sanitizeMap(item, tableName: tableName);
              }
              if (item is String) {
                return sanitizeString(item);
              }
              return item;
            }).toList();
      } else if (val is String) {
        copy[key] = sanitizeString(val);
      } else {
        copy[key] = val;
      }
    }
    return copy;
  }

  static bool _hasSensitiveKeys(String text) {
    final lower = text.toLowerCase();
    for (final key in _sensitiveKeys) {
      if (lower.contains('"$key"') || lower.contains("'$key'")) {
        return true;
      }
    }
    return false;
  }
}
