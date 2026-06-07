import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';

void main() {
  group('PendingSyncOperation', () {
    test('toJson strips changedFields', () {
      final payload = {
        'some_key': 'value',
        'changedFields': ['some_key'],
      };
      final operation = PendingSyncOperation(
        operationId: '123e4567-e89b-12d3-a456-426614174000',
        tableName: 'tracker_items',
        recordRemoteId: '123e4567-e89b-12d3-a456-426614174001',
        operationType: SyncOperationType.upsert,
        baseVersion: 1,
        payloadJson: jsonEncode(payload),
        createdAt: DateTime.utc(2024),
      );

      final json = operation.toJson();
      final decodedPayload =
          jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
      expect(decodedPayload.containsKey('changedFields'), isFalse);
      expect(decodedPayload['some_key'], 'value');
    });

    group('schedule_json sanitizer', () {
      PendingSyncOperation createOp(
        String tableName,
        Map<String, dynamic> payload,
      ) {
        return PendingSyncOperation(
          operationId: '123e4567-e89b-12d3-a456-426614174000',
          tableName: tableName,
          recordRemoteId: '123e4567-e89b-12d3-a456-426614174001',
          operationType: SyncOperationType.upsert,
          baseVersion: 1,
          payloadJson: jsonEncode(payload),
          createdAt: DateTime.utc(2024),
        );
      }

      test(
        'converts schedule_json empty string to empty object for tracker_items',
        () {
          final op = createOp('tracker_items', {'schedule_json': ''});
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], {});
        },
      );

      test(
        'converts schedule_json stringified object to decoded object for tracker_items',
        () {
          final op = createOp('tracker_items', {
            'schedule_json': '{"days":["Mon"]}',
          });
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], {
            'days': ['Mon'],
          });
        },
      );

      test(
        'converts schedule_json stringified array to decoded list for tracker_items',
        () {
          final op = createOp('tracker_items', {'schedule_json': '[1, 2, 3]'});
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], [1, 2, 3]);
        },
      );

      test(
        'converts schedule_json malformed string to empty object for tracker_items',
        () {
          final op = createOp('tracker_items', {'schedule_json': 'not json'});
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], {});
        },
      );

      test(
        'adds empty object if schedule_json is missing for tracker_items',
        () {
          final op = createOp('tracker_items', {'other_key': 1});
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], {});
          expect(payload['other_key'], 1);
        },
      );

      test(
        'does not modify properly formed schedule_json object for tracker_items',
        () {
          final op = createOp('tracker_items', {
            'schedule_json': {
              'days': ['Mon'],
            },
          });
          final json = op.toJson();
          final payload =
              jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
          expect(payload['schedule_json'], {
            'days': ['Mon'],
          });
        },
      );

      test('does not modify schedule_json for unrelated tables', () {
        final op = createOp('dhikr_items', {
          'schedule_json': '{"days":["Mon"]}',
        });
        final json = op.toJson();
        final payload =
            jsonDecode(json['payloadJson'] as String) as Map<String, dynamic>;
        expect(payload['schedule_json'], '{"days":["Mon"]}');
      });
    });
  });
}
