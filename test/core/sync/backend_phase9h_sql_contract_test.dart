import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 9H SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0021_phase9h_reminders.sql',
      ).readAsStringSync();
    });

    test('reminder_rules uses stable category remote relationship', () {
      expect(migrationSql, contains('category_remote_id uuid'));
      expect(migrationSql, contains('foreign key (category_remote_id)'));
      expect(
        migrationSql,
        contains('references public.reminder_categories(id)'),
      );
      expect(
        migrationSql,
        contains('cloud relationships must not depend on it'),
      );
    });

    test('reminder tables have server-version cursor support', () {
      expect(
        migrationSql,
        contains('reminder_categories_user_id_server_version_idx'),
      );
      expect(
        migrationSql,
        contains('reminder_rules_user_id_server_version_idx'),
      );
      expect(migrationSql, contains('sync_server_version_reminder_categories'));
      expect(migrationSql, contains('sync_server_version_reminder_rules'));
    });

    test('RLS ownership policies are normalized for authenticated users', () {
      expect(
        migrationSql,
        contains(
          'alter table public.reminder_categories enable row level security',
        ),
      );
      expect(
        migrationSql,
        contains('alter table public.reminder_rules enable row level security'),
      );
      expect(migrationSql, contains('to authenticated'));
      expect(migrationSql, contains('using ((select auth.uid()) = user_id)'));
      expect(
        migrationSql,
        contains('with check ((select auth.uid()) = user_id)'),
      );
    });

    test('row state and RPC comments include reminder tables', () {
      expect(migrationSql, contains("'reminder_categories'"));
      expect(migrationSql, contains("'reminder_rules'"));
      expect(
        migrationSql,
        contains(
          'Backend Phase 9H push sync RPC contract includes reminder_categories and reminder_rules',
        ),
      );
      expect(
        migrationSql,
        contains(
          'includes reminder_categories and reminder_rules ordered after reminder_categories',
        ),
      );
      expect(
        migrationSql,
        contains('includes reminder_categories before reminder_rules'),
      );
    });
  });
}
