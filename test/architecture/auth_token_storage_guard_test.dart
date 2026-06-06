import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Sensitive auth tokens and session JSON are never written to SharedPreferences or sync_metadata',
    () {
      final violations = <String>[];

      final sensitiveTokenKeywords = [
        'access_token',
        'accessToken',
        'refresh_token',
        'refreshToken',
        'session_json',
        'sessionJson',
        'supabase_session',
        'supabaseSession',
      ];

      for (final file in _dartFilesUnderLib()) {
        final normalizedPath = _normalizePath(file.path);
        if (_isGeneratedFile(normalizedPath)) continue;

        // Skip secure_storage.dart since it is the designated secure storage for Supabase session.
        if (normalizedPath == 'lib/core/supabase/secure_storage.dart') {
          continue;
        }

        final content = file.readAsStringSync();
        final lines = file.readAsLinesSync();

        // Check 1: No direct usage of shared_preferences/SharedPreferences for storing tokens
        if (content.contains('SharedPreferences')) {
          for (var index = 0; index < lines.length; index++) {
            final line = lines[index];
            if (line.contains('SharedPreferences') &&
                sensitiveTokenKeywords.any(
                  (keyword) =>
                      line.toLowerCase().contains(keyword.toLowerCase()),
                )) {
              violations.add(
                '$normalizedPath:${index + 1}: Found potential SharedPreferences token write: ${line.trim()}',
              );
            }
          }
        }

        // Check 2: No writing of tokens/sessions to sync_metadata table/DAO
        // Look for calls to setValue or insert/update on syncMetadata containing sensitive token keywords
        for (var index = 0; index < lines.length; index++) {
          final line = lines[index];
          if ((line.contains('setValue') ||
                  line.contains('syncMetadata') ||
                  line.contains('SyncMetadataCompanion')) &&
              sensitiveTokenKeywords.any(
                (keyword) => line.toLowerCase().contains(keyword.toLowerCase()),
              )) {
            violations.add(
              '$normalizedPath:${index + 1}: Found potential sync_metadata token write: ${line.trim()}',
            );
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Found secure token storage violations:\n${violations.join('\n')}',
      );
    },
  );
}

Iterable<File> _dartFilesUnderLib() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
}

bool _isGeneratedFile(String path) {
  return path.endsWith('.g.dart') || path.endsWith('.freezed.dart');
}

String _normalizePath(String path) {
  return path.replaceAll(r'\', '/');
}
