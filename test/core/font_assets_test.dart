import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Every font asset in pubspec.yaml must exist with the exact letter case
// (Android is case-sensitive, Windows is not: see the 2026-10-19 Arabic/
// arabic fix), and Hafs must have its real bold.
void main() {
  final pubspec = File('pubspec.yaml').readAsLinesSync();
  final assets = [
    for (final line in pubspec)
      if (line.trim().startsWith('- asset: assets/fonts/'))
        line.trim().substring('- asset: '.length).trim(),
  ];

  test('pubspec lists font assets', () {
    expect(assets, isNotEmpty);
  });

  test('every font asset exists with the exact name', () {
    final missing = <String>[];
    for (final path in assets) {
      final file = File(path);
      final names = file.parent.existsSync()
          ? file.parent
                .listSync()
                .map((e) => e.uri.pathSegments.last)
                .toSet()
          : <String>{};
      if (!names.contains(file.uri.pathSegments.last)) missing.add(path);
    }
    expect(missing, isEmpty);
  });

  test('Hafs has the KFGQPC bold as weight 700', () {
    final text = pubspec.join('\n');
    final hafs = RegExp(
      r'- family: Hafs\s+fonts:\s+- asset: assets/fonts/Arabic/hafs\.18\.ttf\s+'
      r'- asset: assets/fonts/Arabic/UthmanicHafs1B-Ver13\.ttf\s+weight: 700',
    );
    expect(hafs.hasMatch(text), isTrue);
  });
}
