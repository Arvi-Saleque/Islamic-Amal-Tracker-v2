import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'No code logs payloadJson, auth tokens, or Authorization headers directly',
    () {
      final violations = <String>[];

      final logKeywords = ['print', 'debugPrint', 'log'];
      final sensitiveKeywords = [
        'access_token',
        'accessToken',
        'refresh_token',
        'refreshToken',
        'payloadJson',
        'authorization',
        'bearer',
        'apikey',
      ];

      for (final file in _dartFilesUnderLib()) {
        final normalizedPath = _normalizePath(file.path);
        if (_isGeneratedFile(normalizedPath)) continue;
        if (normalizedPath == 'lib/core/utils/log_sanitizer.dart') continue;

        final lines = file.readAsLinesSync();

        for (var index = 0; index < lines.length; index++) {
          final line = lines[index];
          final trimmed = line.trim();

          // Skip comments
          if (trimmed.startsWith('//') ||
              trimmed.startsWith('/*') ||
              trimmed.startsWith('*')) {
            continue;
          }

          // Look for print, debugPrint, or log calls
          final isLogging = logKeywords.any(
            (keyword) => trimmed.contains('$keyword('),
          );
          if (!isLogging) continue;

          // Check if the logging statement contains any sensitive keywords
          final containsSensitive = sensitiveKeywords.any(
            (keyword) => trimmed.toLowerCase().contains(keyword.toLowerCase()),
          );
          if (!containsSensitive) continue;

          // Exclude statements that are properly sanitized
          final isSanitized =
              trimmed.contains('LogSanitizer.sanitizeString') ||
              trimmed.contains('LogSanitizer.sanitizeMap');
          if (isSanitized) continue;

          // Flag the violation
          violations.add(
            '$normalizedPath:${index + 1}: Found unsanitized logging statement containing sensitive keyword: $trimmed',
          );
        }
      }

      expect(
        violations,
        isEmpty,
        reason: 'Found sensitive logging violations:\n${violations.join('\n')}',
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
