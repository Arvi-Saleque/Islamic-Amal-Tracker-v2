import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Supabase is never directly accessed from presentation layers', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);

      // Only check files in UI/presentation layers within features
      if (!_isPresentationOrUiPath(normalizedPath)) {
        continue;
      }

      // Ignore generated files
      if (_isGeneratedFile(normalizedPath)) {
        continue;
      }

      final lines = file.readAsLinesSync();

      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];

        for (final pattern in _forbiddenSupabasePatterns) {
          if (!pattern.matches(line)) {
            continue;
          }

          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: index + 1,
              pattern: pattern.description,
              explanation: pattern.explanation,
              sourceLine: line.trim(),
            ),
          );
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: _failureMessage(violations),
    );
  });
}

final class _ForbiddenPattern {
  _ForbiddenPattern({
    required this.description,
    required this.matches,
    required this.explanation,
  });

  final String description;
  final bool Function(String line) matches;
  final String explanation;
}

final _forbiddenSupabasePatterns = <_ForbiddenPattern>[
  _ForbiddenPattern(
    description: 'supabase_flutter import',
    matches: (line) => line.contains('import') && line.contains('package:supabase_flutter'),
    explanation: 'Direct Supabase client/package imports must never be in UI or presentation code.',
  ),
  _ForbiddenPattern(
    description: 'supabase package import',
    matches: (line) => line.contains('import') && line.contains('package:supabase/'),
    explanation: 'Direct Supabase client/package imports must never be in UI or presentation code.',
  ),
  _ForbiddenPattern(
    description: 'Supabase.instance reference',
    matches: (line) => line.contains('Supabase.instance'),
    explanation: 'UI code must never reference Supabase.instance directly. Route through core/auth or repositories.',
  ),
  _ForbiddenPattern(
    description: 'SupabaseClient reference',
    matches: (line) => line.contains('SupabaseClient'),
    explanation: 'UI code must never reference SupabaseClient directly. Route through repositories.',
  ),
  _ForbiddenPattern(
    description: "Supabase .from('...') query",
    matches: _containsSupabaseFromCall,
    explanation: 'UI must never query Supabase directly using .from(). All queries must go through Drift and local repositories.',
  ),
  _ForbiddenPattern(
    description: 'Direct Supabase client wrapper import',
    matches: (line) => line.contains('import') && line.contains('supabase'),
    explanation: 'Presentation layer must not import any Supabase wrappers or configurations.',
  ),
];

bool _containsSupabaseFromCall(String line) {
  if (!line.contains('.from(')) {
    return false;
  }
  // Exclude standard Dart collection and third-party helper .from constructors
  final isDartCollection = RegExp(r'\b(?:List|Map|Set|TZDateTime)<[^;]*>\.from\(').hasMatch(line) ||
      RegExp(r'\b(?:List|Map|Set|TZDateTime)\.from\(').hasMatch(line);
  return !isDartCollection;
}

Iterable<File> _dartFilesUnderLib() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
}

bool _isPresentationOrUiPath(String path) {
  // Only check files under features
  if (!path.startsWith('lib/src/features/')) {
    return false;
  }
  // Exclude data and repository folders
  if (path.contains('/data/') || path.contains('/repository/')) {
    return false;
  }

  // Include presentation, screens, widgets, pages, application, and controllers/notifiers
  if (path.contains('/presentation/') ||
      path.contains('/screens/') ||
      path.contains('/pages/') ||
      path.contains('/widgets/') ||
      path.contains('/application/')) {
    return true;
  }

  final fileName = path.split('/').last;
  return fileName.contains('controller') || fileName.contains('notifier');
}

bool _isGeneratedFile(String path) {
  return path.endsWith('.g.dart') || path.endsWith('.freezed.dart');
}

String _normalizePath(String path) {
  return path.replaceAll(r'\', '/');
}

final class _ArchitectureViolation {
  const _ArchitectureViolation({
    required this.path,
    required this.lineNumber,
    required this.pattern,
    required this.explanation,
    required this.sourceLine,
  });

  final String path;
  final int lineNumber;
  final String pattern;
  final String explanation;
  final String sourceLine;
}

String _failureMessage(List<_ArchitectureViolation> violations) {
  if (violations.isEmpty) {
    return '';
  }

  final buffer = StringBuffer()
    ..writeln('Supabase UI access violation found.')
    ..writeln(
      'Architecture rule: Presentation, UI, controllers and widgets must never access Supabase directly.',
    )
    ..writeln()
    ..writeln('Violations:');

  for (final violation in violations) {
    buffer.writeln(
      '- ${violation.path}:${violation.lineNumber} matched '
      '"${violation.pattern}": ${violation.sourceLine}\n'
      '  ${violation.explanation}',
    );
  }

  return buffer.toString();
}
