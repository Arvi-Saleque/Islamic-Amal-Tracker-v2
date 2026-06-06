import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_models.dart';

void main() {
  group('BootstrapRestoreRequest', () {
    test('serializes to backend request shape', () {
      final request = BootstrapRestoreRequest(
        deviceId: '123e4567-e89b-42d3-a456-426614174001',
        schemaVersion: 1,
      );

      expect(request.toJson(), {
        'deviceId': '123e4567-e89b-42d3-a456-426614174001',
        'schemaVersion': 1,
      });
    });

    test('rejects blank deviceId', () {
      expect(
        () => BootstrapRestoreRequest(deviceId: ' ', schemaVersion: 1),
        throwsArgumentError,
      );
    });
  });

  group('BootstrapRestoreResponse', () {
    test('parses valid response with exact backend table keys', () {
      final response = BootstrapRestoreResponse.fromJson(_validResponseJson());
      expect(response.snapshotCursor, '42');
      expect(response.nextSinceCursor, '42');
      expect(response.tables.appSettings, [
        {'id': 'setting-remote-id', 'key': 'app.theme', 'value': 'iamLight'},
      ]);
      expect(response.tables.trackerCategories, [
        {'id': 'category-remote-id', 'name': 'Quran', 'deleted_at': null},
      ]);
      expect(response.tables.trackerItems, [
        {
          'id': 'item-remote-id',
          'title': 'Read Quran',
          'category_remote_id': 'category-remote-id',
        },
      ]);
      expect(response.tables.dailyAmalLogs, [
        {
          'id': 'daily-log-remote-id',
          'tracker_item_remote_id': 'item-remote-id',
          'local_date': '2026-06-03',
        },
      ]);
      expect(response.tables.dhikrItems, [
        {'id': 'dhikr-item-remote-id', 'title': 'Astaghfirullah'},
      ]);
      expect(response.tables.dhikrLogs, [
        {
          'id': 'dhikr-log-remote-id',
          'tracker_item_remote_id': 'dhikr-item-remote-id',
          'local_date': '2026-06-03',
        },
      ]);
      expect(response.tables.readingItems, [
        {'id': 'reading-item-remote-id', 'title': 'Surah Yaseen'},
      ]);
      expect(response.tables.readingLogs, isEmpty);
      expect(response.tables.reflectionLogs, isEmpty);
      expect(response.tables.duaUserStates, isEmpty);
      expect(response.tables.reminderCategories, [
        {'id': 'reminder-category-remote-id', 'name': 'Custom reminders'},
      ]);
      expect(response.tables.reminderRules, [
        {
          'id': 'reminder-rule-remote-id',
          'category_remote_id': 'reminder-category-remote-id',
        },
      ]);
      expect(response.tables.prayerLogs, isEmpty);
      expect(response.tables.kazaTrackers, isEmpty);
      expect(response.tables.kazaLogs, isEmpty);
      expect(response.toJson(), _validResponseJson());
    });

    test('keeps parsed table rows immutable', () {
      final response = BootstrapRestoreResponse.fromJson(_validResponseJson());

      expect(
        () => response.tables.appSettings.add({'id': 'new'}),
        throwsUnsupportedError,
      );
      expect(
        () => response.tables.appSettings.first['key'] = 'changed',
        throwsUnsupportedError,
      );
    });

    test('rejects missing snapshotCursor', () {
      final json = _validResponseJson()..remove('snapshotCursor');

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('rejects empty snapshotCursor', () {
      final json = _validResponseJson()..['snapshotCursor'] = '';

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('rejects missing tables object', () {
      final json = _validResponseJson()..remove('tables');

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('missing expected table key defaults to empty list', () {
      final json = _validResponseJson();
      (json['tables'] as Map<String, dynamic>).remove('tracker_items');

      final response = BootstrapRestoreResponse.fromJson(json);
      expect(response.tables.trackerItems, isEmpty);
    });

    test('rejects table value that is not a list', () {
      final json = _validResponseJson();
      (json['tables'] as Map<String, dynamic>)['app_settings'] = {
        'id': 'not-a-list',
      };

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('rejects table rows that are not JSON objects', () {
      final json = _validResponseJson();
      (json['tables'] as Map<String, dynamic>)['tracker_categories'] = [
        'not-a-row-object',
      ];

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('rejects unsupported extra table keys', () {
      final json = _validResponseJson();
      (json['tables'] as Map<String, dynamic>)['unexpected_table'] = [];

      expect(
        () => BootstrapRestoreResponse.fromJson(json),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });
  });
}

Map<String, dynamic> _validResponseJson() {
  return <String, dynamic>{
    'snapshotCursor': '42',
    'nextSinceCursor': '42',
    'hasMore': false,
    'tables': <String, dynamic>{
      'app_settings': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'setting-remote-id',
          'key': 'app.theme',
          'value': 'iamLight',
        },
      ],
      'tracker_categories': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'category-remote-id',
          'name': 'Quran',
          'deleted_at': null,
        },
      ],
      'tracker_items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'item-remote-id',
          'title': 'Read Quran',
          'category_remote_id': 'category-remote-id',
        },
      ],
      'daily_amal_logs': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'daily-log-remote-id',
          'tracker_item_remote_id': 'item-remote-id',
          'local_date': '2026-06-03',
        },
      ],
      'dhikr_items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'dhikr-item-remote-id',
          'title': 'Astaghfirullah',
        },
      ],
      'dhikr_logs': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'dhikr-log-remote-id',
          'tracker_item_remote_id': 'dhikr-item-remote-id',
          'local_date': '2026-06-03',
        },
      ],
      'reading_items': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'reading-item-remote-id',
          'title': 'Surah Yaseen',
        },
      ],
      'reading_logs': <Map<String, dynamic>>[],
      'reflection_logs': <Map<String, dynamic>>[],
      'dua_user_states': <Map<String, dynamic>>[],
      'reminder_categories': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'reminder-category-remote-id',
          'name': 'Custom reminders',
        },
      ],
      'reminder_rules': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'reminder-rule-remote-id',
          'category_remote_id': 'reminder-category-remote-id',
        },
      ],
      'prayer_logs': <Map<String, dynamic>>[],
      'kaza_trackers': <Map<String, dynamic>>[],
      'kaza_logs': <Map<String, dynamic>>[],
    },
  };
}
