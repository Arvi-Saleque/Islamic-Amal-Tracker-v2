import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 6 SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0014_phase6_push_rpc.sql',
      ).readAsStringSync();
    });

    test('accepts missing delete targets as idempotent no-ops', () {
      expect(
        migrationSql,
        contains(
          'Phase 6 treats delete of a missing owner row as an idempotent no-op.',
        ),
      );
      expect(migrationSql, contains("if operation_type = 'delete' then"));
      expect(migrationSql, contains("'serverVersion', 0"));
      expect(
        migrationSql,
        contains('Missing delete targets are accepted as idempotent no-ops.'),
      );
      expect(
        migrationSql,
        isNot(
          contains('Delete target was not found for the authenticated user.'),
        ),
      );
    });

    test('whitelist still excludes non-Phase-6 tables', () {
      expect(
        migrationSql,
        contains(
          "table_name not in ('app_settings', 'tracker_categories', 'tracker_items')",
        ),
      );

      final whitelistMatch = RegExp(
        r"table_name not in \(([^)]*)\)",
      ).firstMatch(migrationSql);
      expect(whitelistMatch, isNotNull);

      final whitelist = whitelistMatch!.group(1)!;
      for (final tableName in const [
        'prayer_logs',
        'dhikr_logs',
        'reflection_logs',
        'reminder_rules',
      ]) {
        expect(
          whitelist,
          isNot(contains(tableName)),
          reason: '$tableName must not be accepted by Backend Phase 6.',
        );
      }
    });
  });
}
