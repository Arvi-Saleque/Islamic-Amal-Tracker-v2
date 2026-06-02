import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 7 SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0015_phase7_pull_sync.sql',
      ).readAsStringSync();
    });

    test('adds monotonic server_version cursor columns', () {
      expect(migrationSql, contains('sync_server_version_seq'));
      for (final tableName in const [
        'app_settings',
        'tracker_categories',
        'tracker_items',
      ]) {
        expect(
          migrationSql,
          contains('alter table public.$tableName'),
          reason: '$tableName must receive server_version.',
        );
        expect(
          migrationSql,
          contains('${tableName}_user_id_server_version_idx'),
          reason:
              '$tableName pull queries must be indexed by owner and cursor.',
        );
      }
    });

    test('pull RPC authenticates and filters rows by auth.uid owner', () {
      expect(
        migrationSql,
        contains('create or replace function public.sync_pull_v1(jsonb)'),
      );
      expect(migrationSql, contains('security invoker'));
      expect(migrationSql, contains('owner_user_id := auth.uid()'));
      expect(
        migrationSql,
        contains('Authentication is required for sync_pull_v1'),
      );
      expect(migrationSql, contains('where row.user_id = owner_user_id'));
      expect(
        migrationSql,
        contains(
          'grant execute on function public.sync_pull_v1(jsonb) to authenticated',
        ),
      );
    });

    test('returns required pull response shape ordered by serverVersion', () {
      for (final key in const [
        "'serverCursor'",
        "'changes'",
        "'table'",
        "'remoteId'",
        "'operation'",
        "'serverVersion'",
        "'version'",
        "'deletedAt'",
        "'payload'",
      ]) {
        expect(migrationSql, contains(key));
      }
      expect(migrationSql, contains('order by server_version asc'));
      expect(migrationSql, contains('limit 500'));
    });

    test('cursor validation rejects invalid non-empty sinceCursor', () {
      expect(migrationSql, contains('since_cursor_text text;'));
      expect(
        migrationSql,
        contains(
          "if since_cursor_text is null or btrim(since_cursor_text) = '' then",
        ),
      );
      expect(migrationSql, contains('since_cursor := 0;'));
      expect(
        migrationSql,
        contains(
          'since_cursor := public.sync_phase7_try_bigint(since_cursor_text);',
        ),
      );
      expect(
        migrationSql,
        contains(
          'sync_pull_v1 sinceCursor must be a non-negative bigint string',
        ),
      );
      expect(
        migrationSql,
        contains('sync_pull_v1 sinceCursor must be non-negative'),
      );
    });

    test('pull support remains limited to Phase 7 tables', () {
      for (final tableName in const [
        'public.app_settings',
        'public.tracker_categories',
        'public.tracker_items',
      ]) {
        expect(migrationSql, contains(tableName));
      }
      for (final excluded in const [
        'public.prayer_logs row',
        'public.dhikr_logs row',
        'public.reading_logs row',
        'public.reflection_logs row',
        'public.reminder_rules row',
      ]) {
        expect(
          migrationSql,
          isNot(contains(excluded)),
          reason: '$excluded must not be included in Backend Phase 7 pull.',
        );
      }
    });
  });
}
