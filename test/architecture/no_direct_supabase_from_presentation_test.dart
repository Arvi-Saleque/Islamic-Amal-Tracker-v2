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
      final hasSupabaseContext = _hasSupabaseContext(lines);

      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];

        for (final pattern in _forbiddenSupabasePatterns) {
          if (!pattern.matches(line, hasSupabaseContext, normalizedPath)) {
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

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  group('Supabase .from architecture rule edge cases', () {
    test('harmless constructions should pass', () {
      expect(
        _containsSupabaseFromCall(
          'final date = DateTime.fromMillisecondsSinceEpoch(1000);',
          true,
        ),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall(
          'final color = Color.fromARGB(255, 0, 0, 0);',
          true,
        ),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall(
          "final uri = UriData.fromString('abc');",
          true,
        ),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall('final item = MyModel.fromJson(json);', true),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall(
          'final list = List<int>.from([1, 2, 3]);',
          true,
        ),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall('final map = Map.from(otherMap);', true),
        isFalse,
      );
      expect(
        _containsSupabaseFromCall(
          "final data = customFactory.from('string');",
          false,
        ),
        isFalse,
      );
    });

    test('direct Supabase queries must fail when context is present', () {
      expect(
        _containsSupabaseFromCall(
          "final query = supabase.from('users').select();",
          true,
        ),
        isTrue,
      );
      expect(
        _containsSupabaseFromCall(
          "final query = _supabase.from('devices').select();",
          true,
        ),
        isTrue,
      );
      expect(
        _containsSupabaseFromCall(
          "final query = client.from('profiles').select();",
          true,
        ),
        isTrue,
      );
      expect(
        _containsSupabaseFromCall(
          "final query = supabaseClient.from('profiles').select();",
          true,
        ),
        isTrue,
      );
    });

    test(
      'direct Supabase queries with generic type arguments must fail when context is present',
      () {
        expect(
          _containsSupabaseFromCall(
            "final query = supabase.from<Map<String, dynamic>>('profiles').select();",
            true,
          ),
          isTrue,
        );
        expect(
          _containsSupabaseFromCall(
            "final query = _supabase.from<T>('devices').select();",
            true,
          ),
          isTrue,
        );
        expect(
          _containsSupabaseFromCall(
            "final query = client.from<T>('profiles').select();",
            true,
          ),
          isTrue,
        );
        expect(
          _containsSupabaseFromCall(
            "final query = supabaseClient.from<T>('profiles').select();",
            true,
          ),
          isTrue,
        );
      },
    );

    test('explicit Supabase queries must fail even without context', () {
      expect(
        _containsSupabaseFromCall(
          "final query = Supabase.instance.client.from('users');",
          false,
        ),
        isTrue,
      );
      expect(
        _containsSupabaseFromCall(
          "final query = Supabase.instance.client.from<Map<String, dynamic>>('profiles');",
          false,
        ),
        isTrue,
      );
      expect(
        _containsSupabaseFromCall(
          "final query = supabase.from('devices');",
          false,
        ),
        isTrue,
      );
    });
  });
}

final class _ForbiddenPattern {
  _ForbiddenPattern({
    required this.description,
    required this.matches,
    required this.explanation,
  });

  final String description;
  final bool Function(String line, bool fileHasSupabaseContext, String filePath)
  matches;
  final String explanation;
}

final _forbiddenSupabasePatterns = <_ForbiddenPattern>[
  _ForbiddenPattern(
    description: 'supabase_flutter import',
    matches: (line, _, _) =>
        line.contains('import') && line.contains('package:supabase_flutter'),
    explanation:
        'Direct Supabase client/package imports must never be in UI or presentation code.',
  ),
  _ForbiddenPattern(
    description: 'supabase package import',
    matches: (line, _, _) =>
        line.contains('import') && line.contains('package:supabase/'),
    explanation:
        'Direct Supabase client/package imports must never be in UI or presentation code.',
  ),
  _ForbiddenPattern(
    description: 'Supabase.instance reference',
    matches: (line, _, _) => line.contains('Supabase.instance'),
    explanation:
        'UI code must never reference Supabase.instance directly. Route through core/auth or repositories.',
  ),
  _ForbiddenPattern(
    description: 'SupabaseClient reference',
    matches: (line, _, _) => line.contains('SupabaseClient'),
    explanation:
        'UI code must never reference SupabaseClient directly. Route through repositories.',
  ),
  _ForbiddenPattern(
    description: 'PostgrestFilterBuilder reference',
    matches: (line, _, _) => line.contains('PostgrestFilterBuilder'),
    explanation:
        'UI code must never reference Postgrest types directly. Route through repositories.',
  ),
  _ForbiddenPattern(
    description: 'PostgrestQueryBuilder reference',
    matches: (line, _, _) => line.contains('PostgrestQueryBuilder'),
    explanation:
        'UI code must never reference Postgrest types directly. Route through repositories.',
  ),
  _ForbiddenPattern(
    description: "Supabase .from('...') query",
    matches: (line, context, _) => _containsSupabaseFromCall(line, context),
    explanation:
        'UI must never query Supabase directly using .from(). All queries must go through Drift and local repositories.',
  ),
  _ForbiddenPattern(
    description: 'Direct Supabase client wrapper import',
    matches: (line, _, _) =>
        line.contains('import') && line.contains('supabase'),
    explanation:
        'Presentation layer must not import any Supabase wrappers or configurations.',
  ),
  _ForbiddenPattern(
    description: "Supabase .rpc(...) function call",
    matches: (line, _, _) => line.contains('.rpc('),
    explanation:
        'UI must never call Supabase RPC functions directly. All remote procedural calls belong behind the sync or repository layers.',
  ),
  _ForbiddenPattern(
    description: "Supabase .auth reference",
    matches: (line, _, filePath) =>
        (line.contains('.auth.') ||
            (line.contains('.auth') &&
                !filePath.contains('auth_screens.dart') &&
                !filePath.contains('auth_notifier.dart') &&
                !filePath.contains('cloud_sync_auth_card.dart'))) &&
        !line.contains('l10n.auth'),
    explanation:
        'UI must never call Supabase auth functions directly. Route through core/auth and AuthNotifier.',
  ),
];

bool _containsSupabaseFromCall(String line, bool fileHasSupabaseContext) {
  // Look for ".from(" or ".from<"
  if (!line.contains('.from(') && !line.contains('.from<')) {
    return false;
  }

  // 1. Exclude standard harmless Dart/Flutter constructions
  final isHarmlessConstructor =
      line.contains('.fromJson(') ||
      line.contains('.fromMillisecondsSinceEpoch(') ||
      line.contains('.fromARGB(') ||
      line.contains('.fromString(') ||
      line.contains('.fromCharCodes(') ||
      line.contains('.fromEnvironment(') ||
      line.contains('.fromMicrosecondsSinceEpoch(') ||
      line.contains('DateTime.from') ||
      line.contains('Color.from') ||
      line.contains('UriData.from');

  if (isHarmlessConstructor) {
    return false;
  }

  // Find the word immediately preceding ".from(" or ".from<"
  final match = RegExp(r'\b(\w+)\.from(?:<[^;()]*>)?\(').firstMatch(line);
  if (match == null) {
    return false;
  }

  final receiver = match.group(1) ?? '';

  // 2. If the receiver starts with a capital letter, it is a Class constructor/factory (e.g. List.from, Map.from, MyClass.from)
  if (_isCapitalized(receiver)) {
    return false;
  }

  // 3. Check if it is explicitly a Supabase client query:
  final isExplicitSupabaseQuery =
      receiver == 'supabase' ||
      receiver == '_supabase' ||
      receiver == 'client' ||
      receiver == 'supabaseClient' ||
      line.contains('Supabase.instance.client.from');

  if (isExplicitSupabaseQuery) {
    return true;
  }

  // 4. Otherwise, if the file has general Supabase context, we treat any lowercase receiver .from(...) as suspicious
  if (fileHasSupabaseContext) {
    return true;
  }

  return false;
}

bool _isCapitalized(String s) {
  if (s.isEmpty) return false;
  final firstChar = s.substring(0, 1);
  return firstChar == firstChar.toUpperCase() &&
      firstChar != firstChar.toLowerCase();
}

bool _hasSupabaseContext(List<String> lines) {
  for (final line in lines) {
    if (line.contains('import') && line.contains('supabase')) {
      return true;
    }
    if (line.contains('Supabase.instance') ||
        line.contains('SupabaseClient') ||
        line.contains('Postgrest') ||
        line.contains('supabase.from(') ||
        line.contains('client.from(') ||
        line.contains('_supabase.from(') ||
        line.contains('supabaseClient.from(')) {
      return true;
    }
  }
  return false;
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
