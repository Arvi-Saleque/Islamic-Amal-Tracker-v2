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

    test(
      'does not shadow sync_operation_log column names in RPC variables',
      () {
        expect(
          migrationSql,
          contains('operation_uuid := public.sync_phase6_try_uuid'),
        );
        expect(
          migrationSql,
          contains('where log.operation_id = operation_uuid'),
        );
        expect(
          migrationSql,
          isNot(contains('where log.operation_id = operation_id')),
        );
        expect(
          migrationSql,
          isNot(
            contains(
              "'operationId', operation_id::text,\n"
              "            'tableName', table_name,\n"
              "            'recordRemoteId', record_remote_uuid::text",
            ),
          ),
        );
      },
    );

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

  group('SYNC-004 server-authoritative metadata SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0057_phase4_sync004_server_authoritative_conflict_metadata.sql',
      ).readAsStringSync();
    });

    test('serverUpdatedAt comes from PostgreSQL clock, not row updated_at', () {
      expect(migrationSql, contains('clock_timestamp()'));
      expect(migrationSql, contains("''serverUpdatedAt'', \$3"));
      expect(
        migrationSql,
        isNot(contains("''serverUpdatedAt'', r.updated_at")),
      );
    });

    test(
      'conflict server payload carries the same authoritative timestamp',
      () {
        expect(
          migrationSql,
          contains("jsonb_build_object(''serverUpdatedAt'', \$3)"),
        );
        expect(migrationSql, contains("(to_jsonb(r) - ''user_id'') ||"));
      },
    );

    test('keeps existing supported row-state table scope', () {
      for (final tableName in const [
        'app_settings',
        'tracker_categories',
        'tracker_items',
        'daily_amal_logs',
        'dhikr_items',
        'dhikr_logs',
        'reading_items',
        'reading_logs',
        'prayer_logs',
        'kaza_trackers',
        'kaza_logs',
        'reminder_categories',
        'reminder_rules',
        'dua_user_states',
      ]) {
        expect(migrationSql, contains("'$tableName'"));
      }
    });

    test('helper remains unavailable to public role', () {
      expect(
        migrationSql,
        contains(
          'revoke all on function public.sync_phase6_row_state(text, uuid, uuid) from public;',
        ),
      );
    });
  });
}
