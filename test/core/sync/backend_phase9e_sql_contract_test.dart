import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 9E SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0018_phase9_prayer_kaza.sql',
      ).readAsStringSync();
    });

    test('dhikr_logs uses stable dhikr item remote relationship', () {
      expect(migrationSql, contains('dhikr_item_remote_id uuid'));
      expect(
        migrationSql,
        contains('unique (user_id, dhikr_item_remote_id, local_date)'),
      );
      expect(
        migrationSql,
        contains(
          'foreign key (dhikr_item_remote_id) references public.dhikr_items(id)',
        ),
      );
    });

    test('push, pull, and bootstrap include dhikr_logs', () {
      expect(
        migrationSql,
        contains(
          "'app_settings', 'tracker_categories', 'tracker_items', 'daily_amal_logs', 'dhikr_items', 'dhikr_logs'",
        ),
      );
      expect(migrationSql, contains("elsif table_name = 'dhikr_logs'"));
      expect(migrationSql, contains("'dhikr_logs'::text as table_name"));
      expect(migrationSql, contains("'dhikr_logs', dhikr_log_rows"));
    });

    test('dhikr_logs push is final-state upsert and rejects missing parent', () {
      expect(
        migrationSql,
        contains('dhikr_logs payload requires dhikr_item_remote_id.'),
      );
      expect(
        migrationSql,
        contains(
          'dhikr_logs dhikr_item_remote_id must reference an existing dhikr_items row for the user.',
        ),
      );
      expect(
        migrationSql,
        contains(
          'on conflict on constraint dhikr_logs_user_dhikr_item_remote_local_date_key do update',
        ),
      );
      expect(
        migrationSql,
        contains('completed_count = excluded.completed_count'),
      );
      expect(
        migrationSql,
        isNot(contains('completed_count = dhikr_logs.completed_count +')),
      );
    });

    test('operation id retry returns row state instead of applying again', () {
      expect(migrationSql, contains('from public.sync_operation_log log'));
      expect(migrationSql, contains('public.sync_phase6_row_state('));
      expect(migrationSql, contains("where log.operation_id = operation_uuid"));
    });
  });
}
