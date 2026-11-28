import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Times go to the server in UTC ("...Z"), never as the phone's local time
/// without an offset (2026-11-28: the server read local times as UTC, so in
/// Bangladesh an amal added after 6 pm came back dated tomorrow and was
/// hidden until midnight). Server migration 0075 also takes a future time
/// as now; this keeps the app from sending one in the first place.
void main() {
  test('every sync mapper sends its times as UTC', () {
    final mappers = Directory('lib/src/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (file) =>
              file.path.replaceAll(r'\', '/').contains('/data/sync/') &&
              file.path.endsWith('.dart'),
        )
        .toList();
    expect(mappers, isNotEmpty);

    final offenders = <String>[];
    for (final file in mappers) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!line.contains('.toIso8601String()')) continue;
        // The call may be wrapped onto the line after toUtc().
        final before = '${i > 0 ? lines[i - 1] : ''}$line';
        final calls = '.toIso8601String()'.allMatches(line).length;
        final utc = RegExp(
          r'toUtc\(\)\s*\.toIso8601String\(\)',
        ).allMatches(before.replaceAll(RegExp(r'\s+'), '')).length;
        if (utc < calls) offenders.add('${file.path}:${i + 1}: $line');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('a local time becomes the same instant in UTC', () {
    final local = DateTime(2026, 11, 28, 18, 4, 7);
    final sent = local.toUtc().toIso8601String();
    expect(sent.endsWith('Z'), isTrue);
    expect(DateTime.parse(sent).isAtSameMomentAs(local), isTrue);
  });
}
