import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/syncable_table_registry.dart';

void main() {
  group('SyncableTableRegistry', () {
    test('all required MVP tables exist', () {
      const expectedWireNames = {
        'prayer_logs',
        'tracker_categories',
        'tracker_items',
        'daily_amal_logs',
        'dhikr_items',
        'dhikr_logs',
        'reading_items',
        'reading_logs',
        'reflection_logs',
        'kaza_trackers',
        'kaza_logs',
        'reminder_categories',
        'reminder_rules',
        'dua_user_states',
        'app_settings',
      };

      final actualWireNames = SyncableTableRegistry.requiredTables
          .map((definition) => definition.wireName)
          .toSet();

      expect(actualWireNames, containsAll(expectedWireNames));
      expect(
        SyncableTableRegistry.requiredTables,
        everyElement(
          isA<SyncableTableDefinition>().having(
            (definition) => definition.requiredForBackendMvp,
            'requiredForBackendMvp',
            isTrue,
          ),
        ),
      );
    });

    test('duplicate wire names are not allowed', () {
      final wireNames = SyncableTableRegistry.allKnownTables
          .map((definition) => definition.wireName)
          .toList();

      expect(wireNames, hasLength(wireNames.toSet().length));
      for (final wireName in wireNames) {
        expect(SyncableTableRegistry.byWireName(wireName).wireName, wireName);
      }
    });

    test('sensitive tables are marked correctly', () {
      expect(
        SyncableTableRegistry.byWireName(
          'reflection_logs',
        ).containsSensitiveUserContent,
        isTrue,
      );

      final sensitiveWireNames = SyncableTableRegistry.allKnownTables
          .where((definition) => definition.containsSensitiveUserContent)
          .map((definition) => definition.wireName);

      expect(sensitiveWireNames, contains('reflection_logs'));
    });

    test('reminder tables require post-restore rebuild', () {
      expect(
        SyncableTableRegistry.byWireName(
          'reminder_categories',
        ).requiresPostRestoreRebuild,
        isTrue,
      );
      expect(
        SyncableTableRegistry.byWireName(
          'reminder_rules',
        ).requiresPostRestoreRebuild,
        isTrue,
      );
    });
  });
}
