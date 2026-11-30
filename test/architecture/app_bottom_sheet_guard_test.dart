import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Bottom sheets open through `showAppBottomSheet`
/// (lib/src/shared/widgets/layout/app_bottom_sheet.dart), which keeps them
/// above the 3-button navigation bar. A direct `showModalBottomSheet` hid
/// the save buttons behind it (2.3.6).
void main() {
  test('no direct showModalBottomSheet outside the helper', () {
    const helper = 'lib/src/shared/widgets/layout/app_bottom_sheet.dart';
    final direct = RegExp(r'\bshowModalBottomSheet\s*[<(]');
    final violations = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (path.endsWith(helper)) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (direct.hasMatch(lines[i])) {
          violations.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Use showAppBottomSheet instead:\n${violations.join('\n')}',
    );
  });
}
