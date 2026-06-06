import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Sync diagnostics export contains only allowlisted non-sensitive metadata keys',
    () {
      final file = File(
        'lib/core/sync/application/phase6_manual_push_controller.dart',
      );
      expect(file.existsSync(), isTrue);

      final content = file.readAsStringSync();

      // Extract the map literal assigned to safeExport inside exportRestoreDiagnostics
      final safeExportRegex = RegExp(
        r'final\s+safeExport\s*=\s*<String,\s*Object\?>\s*\{([\s\S]*?)\};',
      );
      final match = safeExportRegex.firstMatch(content);
      expect(
        match,
        isNotNull,
        reason:
            'Could not locate safeExport map literal inside exportRestoreDiagnostics.',
      );

      final mapBody = match!.group(1)!;

      // Extract all keys defined in the map literal (e.g., 'keyName': value)
      final keyRegex = RegExp(r"'\s*(\w+)\s*'\s*:");
      final keys = keyRegex
          .allMatches(mapBody)
          .map((m) => m.group(1)!)
          .toList();

      expect(keys, isNotEmpty);

      // Strict allowlist of keys that are permitted to be exported in diagnostics
      final allowedKeys = {
        'lastFullRestoreAt',
        'lastBootstrapRestoreStatus',
        'lastBootstrapRestoreError',
        'lastBootstrapRestoreEligibilityState',
        'lastBootstrapTableCounts',
        'lastPullCursorExists',
        'currentUserId',
        'deviceId',
        'pendingOutboxCount',
        'conflictCount',
        'pushBatchSize',
        'lastPushedBatchCount',
        'totalPushedOperations',
        'lastPullPageCount',
        'lastBootstrapRestoredTable',
        'lastBootstrapRestoredRowCount',
        'lastSyncDurationMs',
        'staleSyncingRecoveredCount',
      };

      final violations = <String>[];
      for (final key in keys) {
        if (!allowedKeys.contains(key)) {
          violations.add(key);
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'The diagnostics export contains non-allowlisted keys: $violations.\n'
            'To preserve security, diagnostic exports must only contain non-sensitive metadata counts/statuses.',
      );

      // Also assert that no references to payloadJson or raw note content exist in the safeExport literal
      expect(
        mapBody.contains('payloadJson') ||
            mapBody.contains('note') ||
            mapBody.contains('reflection'),
        isFalse,
        reason:
            'The diagnostic export map directly references sensitive fields (payloadJson/note/reflection).',
      );
    },
  );
}
