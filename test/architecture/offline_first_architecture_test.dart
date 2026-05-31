import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app screens never read directly from backend', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (!_isUiOrPresentationPath(normalizedPath)) {
        continue;
      }
      if (_isGeneratedFile(normalizedPath) ||
          _isAuthPresentationPath(normalizedPath)) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];
        for (final pattern in _forbiddenBackendPatterns) {
          if (!pattern.matches(line)) {
            continue;
          }

          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: index + 1,
              pattern: pattern.description,
              sourceLine: line.trim(),
            ),
          );
        }
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });
}

final _forbiddenBackendPatterns = <_ForbiddenBackendPattern>[
  _ForbiddenBackendPattern.literal('supabase_flutter'),
  _ForbiddenBackendPattern.literal('Supabase.instance'),
  _ForbiddenBackendPattern.literal('SupabaseClient'),
  _ForbiddenBackendPattern.fromCall(),
  _ForbiddenBackendPattern.literal('functions.invoke'),
  _ForbiddenBackendPattern.literal('auth.signIn'),
  _ForbiddenBackendPattern.literal('auth.signUp'),
  _ForbiddenBackendPattern.literal('auth.signOut'),
];

Iterable<File> _dartFilesUnderLib() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
}

bool _isUiOrPresentationPath(String path) {
  return path.contains('/presentation/') ||
      path.contains('/screens/') ||
      path.contains('/pages/') ||
      path.contains('/widgets/');
}

bool _isGeneratedFile(String path) {
  return path.endsWith('.g.dart') || path.endsWith('.freezed.dart');
}

bool _isAuthPresentationPath(String path) {
  return path.contains('/auth/');
}

String _normalizePath(String path) {
  return path.replaceAll(r'\', '/');
}

String _failureMessage(List<_ArchitectureViolation> violations) {
  if (violations.isEmpty) {
    return '';
  }

  final buffer = StringBuffer()
    ..writeln('Direct backend usage is not allowed in UI/presentation files.')
    ..writeln(
      'Architecture rule: App screens never read directly from backend.',
    )
    ..writeln()
    ..writeln('Violations:');

  for (final violation in violations) {
    buffer.writeln(
      '- ${violation.path}:${violation.lineNumber} matched '
      '"${violation.pattern}": ${violation.sourceLine}',
    );
  }

  return buffer.toString();
}

final class _ForbiddenBackendPattern {
  _ForbiddenBackendPattern._({
    required this.description,
    required bool Function(String line) matches,
  }) : _matches = matches;

  _ForbiddenBackendPattern.literal(String pattern)
    : this._(description: pattern, matches: _containsLiteral(pattern));

  _ForbiddenBackendPattern.fromCall()
    : this._(description: '.from(', matches: _containsBackendFromCall);

  final String description;
  final bool Function(String line) _matches;

  bool matches(String line) => _matches(line);
}

final class _ArchitectureViolation {
  const _ArchitectureViolation({
    required this.path,
    required this.lineNumber,
    required this.pattern,
    required this.sourceLine,
  });

  final String path;
  final int lineNumber;
  final String pattern;
  final String sourceLine;
}

bool Function(String line) _containsLiteral(String pattern) {
  return (line) => line.contains(pattern);
}

bool _containsBackendFromCall(String line) {
  if (!line.contains('.from(')) {
    return false;
  }

  return !_isDartCollectionFromConstructor(line);
}

bool _isDartCollectionFromConstructor(String line) {
  return RegExp(r'\b(?:List|Map|Set)<[^;]*>\.from\(').hasMatch(line);
}
