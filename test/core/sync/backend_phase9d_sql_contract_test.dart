import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 9D SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0018_phase9_prayer_kaza.sql',
      ).readAsStringSync();
    });

    test('daily_amal_logs uses stable tracker item remote relationship', () {
      expect(migrationSql, contains('tracker_item_remote_id uuid'));
      expect(
        migrationSql,
        contains('unique (user_id, tracker_item_remote_id, local_date)'),
      );
      expect(
        migrationSql,
        contains(
          'foreign key (tracker_item_remote_id) references public.tracker_items(id)',
        ),
      );
    });

    test('push, pull, and bootstrap include daily_amal_logs', () {
      expect(
        migrationSql,
        contains(
          "'app_settings', 'tracker_categories', 'tracker_items', 'daily_amal_logs'",
        ),
      );
      expect(migrationSql, contains("elsif table_name = 'daily_amal_logs'"));
      expect(migrationSql, contains("'daily_amal_logs'::text as table_name"));
      expect(migrationSql, contains("'daily_amal_logs', daily_amal_log_rows"));
    });

    test('daily_amal_logs push requires tracker_item_remote_id', () {
      expect(
        migrationSql,
        contains('daily_amal_logs payload requires tracker_item_remote_id.'),
      );
      expect(
        migrationSql,
        contains(
          'daily_amal_logs tracker_item_remote_id must reference an existing tracker_items row for the user.',
        ),
      );
    });
  });
}
