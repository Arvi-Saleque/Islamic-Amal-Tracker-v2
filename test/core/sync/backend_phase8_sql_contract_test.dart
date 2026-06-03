import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend Phase 8 SQL contract', () {
    late String migrationSql;

    setUpAll(() {
      migrationSql = File(
        'supabase/migrations/0016_phase8_bootstrap_restore.sql',
      ).readAsStringSync();
    });

    test('creates authenticated bootstrap restore RPC', () {
      expect(
        migrationSql,
        contains(
          'create or replace function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer)',
        ),
      );
      expect(migrationSql, contains('security invoker'));
      expect(migrationSql, contains('owner_user_id := auth.uid()'));
      expect(
        migrationSql,
        contains('Authentication is required for sync_bootstrap_restore_v1'),
      );
      expect(
        migrationSql,
        contains(
          'grant execute on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) to authenticated',
        ),
      );
    });

    test(
      'validates deviceId as required UUID and schemaVersion as version 1',
      () {
        expect(
          migrationSql,
          contains('if nullif("deviceId", \'\') is null then'),
        );
        expect(
          migrationSql,
          contains('device_id := public.sync_phase6_try_uuid("deviceId")'),
        );
        expect(
          migrationSql,
          contains('sync_bootstrap_restore_v1 requires a valid deviceId UUID'),
        );
        expect(
          migrationSql,
          contains('if "schemaVersion" is null then'),
        );
        expect(
          migrationSql,
          contains('supported_schema_version constant integer := 1'),
        );
        expect(migrationSql, contains('unsupported_bootstrap_schema_version'));
        expect(
          migrationSql,
          contains("'reason', 'unsupported_schema_version'"),
        );
        expect(migrationSql, contains("'supportedSchemaVersion'"));
      },
    );

    test(
      'registers or touches user_devices without trusting client user id',
      () {
        expect(migrationSql, contains('insert into public.user_devices'));
        expect(migrationSql, contains('device_id'));
        expect(migrationSql, contains('owner_user_id'));
        expect(migrationSql, contains('on conflict (id) do update'));
        expect(
          migrationSql,
          contains('where public.user_devices.user_id = owner_user_id'),
        );
        expect(
          migrationSql,
          isNot(contains("request->>'userId'")),
          reason: 'Bootstrap restore must never trust client supplied user_id.',
        );
      },
    );

    test('returns required output shape and dependency-safe table order', () {
      expect(migrationSql, contains("'serverCursor', server_cursor::text"));
      expect(migrationSql, contains("'tables', jsonb_build_object"));

      final appSettingsIndex = migrationSql.indexOf("'app_settings'");
      final trackerCategoriesIndex = migrationSql.indexOf(
        "'tracker_categories'",
      );
      final trackerItemsIndex = migrationSql.indexOf("'tracker_items'");

      expect(appSettingsIndex, greaterThanOrEqualTo(0));
      expect(trackerCategoriesIndex, greaterThan(appSettingsIndex));
      expect(trackerItemsIndex, greaterThan(trackerCategoriesIndex));
    });

    test('uses Phase 7 server cursor format at restore snapshot', () {
      expect(migrationSql, contains('restore_cursor as'));
      expect(migrationSql, contains('server_version'));
      expect(migrationSql, contains('server_cursor::text'));
      expect(
        migrationSql,
        contains('row.server_version <= restore_limit.cursor_value'),
      );
      expect(
        migrationSql,
        contains('Phase 7 pull sync can continue from this cursor'),
      );
    });

    test(
      'queries only current user rows and includes soft-delete metadata',
      () {
        final ownerFilters = RegExp(
          r'where row\.user_id = owner_user_id',
        ).allMatches(migrationSql);
        expect(ownerFilters.length, greaterThanOrEqualTo(6));

        expect(migrationSql, contains("'deleted_at', row.deleted_at"));
        expect(migrationSql, isNot(contains('and row.deleted_at is null')));
      },
    );

    test('initial scope excludes sensitive and unsupported tables', () {
      for (final excluded in const [
        'public.reflection_logs row',
        'public.gunah_logs row',
        'public.prayer_logs row',
        'public.dhikr_logs row',
        'public.reading_logs row',
        'public.reminder_rules row',
      ]) {
        expect(
          migrationSql,
          isNot(contains(excluded)),
          reason: '$excluded must not be exposed by Phase 8 bootstrap restore.',
        );
      }
    });

    test('documents bootstrap restore as full restore, not pull sync', () {
      expect(
        migrationSql,
        contains(
          'Bootstrap restore is intentionally not incremental pull sync',
        ),
      );
      expect(migrationSql, contains('full bootstrap restore RPC'));
      expect(migrationSql, contains('not incremental pull sync'));
    });
  });
}
