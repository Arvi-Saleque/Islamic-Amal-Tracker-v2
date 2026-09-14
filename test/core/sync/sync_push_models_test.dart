import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

void main() {
  group('PendingSyncOperation', () {
    test('serializes to the Phase 6 push operation shape', () {
      final createdAt = DateTime.utc(2026, 6, 1, 4, 30);
      final operation = PendingSyncOperation(
        operationId: _operationId,
        tableName: SyncTableNames.appSettings,
        recordRemoteId: _recordRemoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 2,
        payloadJson: '{"key":"app.theme","value":"iam_dark"}',
        createdAt: createdAt,
      );

      final serialized = operation.toJson();
      expect(serialized, {
        'operationId': '123e4567-e89b-42d3-a456-426614174002',
        'tableName': 'app_settings',
        'recordRemoteId': '123e4567-e89b-42d3-a456-426614174005',
        'operationType': 'upsert',
        'baseVersion': 2,
        'payloadJson': '{"key":"app.theme","value":"iam_dark"}',
        'payload': {'key': 'app.theme', 'value': 'iam_dark'},
        'createdAt': '2026-06-01T04:30:00.000Z',
      });
    });

    test('strictly parses valid operation JSON', () {
      final operation = PendingSyncOperation.fromJson(_operationJson());

      expect(operation.operationId, _operationId);
      expect(operation.tableName, SyncTableNames.trackerItems);
      expect(operation.recordRemoteId, _recordRemoteId);
      expect(operation.operationType, SyncOperationType.upsert);
      expect(operation.baseVersion, 4);
      expect(operation.payloadJson, '{"title":"Read notes"}');
      expect(operation.createdAt, DateTime.utc(2026, 6, 1, 4, 30));
    });

    test(
      'strictly parses valid operation JSON with changedFields in payload',
      () {
        final jsonWithChangedFields = Map<String, dynamic>.from(
          _operationJson(),
        );
        jsonWithChangedFields['payloadJson'] =
            '{"title":"Read notes","changedFields":["title"]}';

        final operation = PendingSyncOperation.fromJson(jsonWithChangedFields);

        expect(
          operation.payloadJson,
          '{"title":"Read notes","changedFields":["title"]}',
        );
      },
    );

    test('removes client-only changedFields from payloadJson during toJson', () {
      final createdAt = DateTime.utc(2026, 6, 1, 4, 30);
      final operation = PendingSyncOperation(
        operationId: _operationId,
        tableName: SyncTableNames.trackerItems,
        recordRemoteId: _recordRemoteId,
        operationType: SyncOperationType.upsert,
        baseVersion: 2,
        payloadJson:
            '{"title":"Read notes","changedFields":["title"],"color_token":"amal"}',
        createdAt: createdAt,
      );

      final serialized = operation.toJson();
      expect(
        serialized['payloadJson'],
        '{"title":"Read notes","color_token":"amal","schedule_json":{}}',
      );
    });

    test('rejects missing keys, extra keys, and wrong value types', () {
      final missingKey = Map<String, dynamic>.from(_operationJson())
        ..remove('payloadJson');
      final extraKey = Map<String, dynamic>.from(_operationJson())
        ..['unexpected'] = true;
      final wrongType = Map<String, dynamic>.from(_operationJson())
        ..['baseVersion'] = '4';

      expect(
        () => PendingSyncOperation.fromJson(missingKey),
        throwsFormatException,
      );
      expect(
        () => PendingSyncOperation.fromJson(extraKey),
        throwsFormatException,
      );
      expect(
        () => PendingSyncOperation.fromJson(wrongType),
        throwsFormatException,
      );
    });

    test('rejects non-Phase-6 operation tables', () {
      for (final tableName in const ['fake_unsupported_table']) {
        final json = Map<String, dynamic>.from(_operationJson())
          ..['tableName'] = tableName;

        expect(() => PendingSyncOperation.fromJson(json), throwsArgumentError);
      }
    });
  });

  group('SyncPushRequest', () {
    test('serializes to deviceId and operations only', () {
      final request = SyncPushRequest(
        deviceId: _deviceId,
        operations: [PendingSyncOperation.fromJson(_operationJson())],
      );

      final serialized = request.toJson();
      expect(serialized, {
        'deviceId': '123e4567-e89b-42d3-a456-426614174001',
        'operations': [
          {
            'operationId': '123e4567-e89b-42d3-a456-426614174002',
            'tableName': 'tracker_items',
            'recordRemoteId': '123e4567-e89b-42d3-a456-426614174005',
            'operationType': 'upsert',
            'baseVersion': 4,
            'payloadJson': '{"title":"Read notes","schedule_json":{}}',
            'payload': {'title': 'Read notes', 'schedule_json': {}},
            'createdAt': '2026-06-01T04:30:00.000Z',
          },
        ],
      });
    });

    test('strictly parses request JSON', () {
      final request = SyncPushRequest.fromJson({
        'deviceId': _deviceId,
        'operations': [_operationJson()],
      });

      expect(request.deviceId, _deviceId);
      expect(request.operations, hasLength(1));
      expect(request.operations.single.operationId, _operationId);
    });

    test('rejects extra keys and non-list operations', () {
      expect(
        () => SyncPushRequest.fromJson({
          'deviceId': _deviceId,
          'operations': [_operationJson()],
          'serverCursor': 'not-phase-6',
        }),
        throwsFormatException,
      );

      expect(
        () => SyncPushRequest.fromJson({
          'deviceId': _deviceId,
          'operations': 'not-a-list',
        }),
        throwsFormatException,
      );
    });
  });

  group('SyncPushResponse', () {
    test('strictly parses accepted, conflict, and rejected entries', () {
      final response = SyncPushResponse.fromJson(_responseJson());

      expect(response.accepted.single.operationId, _operationId);
      expect(response.accepted.single.tableName, SyncTableNames.appSettings);
      expect(response.accepted.single.serverVersion, 5);
      expect(
        response.accepted.single.serverUpdatedAt,
        DateTime.utc(2026, 6, 1, 5),
      );
      expect(response.conflicts.single.operationId, _conflictOperationId);
      expect(response.conflicts.single.tableName, SyncTableNames.trackerItems);
      expect(response.conflicts.single.serverVersion, 8);
      expect(
        response.conflicts.single.serverUpdatedAt,
        DateTime.utc(2026, 6, 1, 6),
      );
      expect(response.conflicts.single.serverPayloadJson['title'], 'Server');
      expect(response.rejected.single.operationId, _rejectedOperationId);
      expect(response.rejected.single.tableName, SyncTableNames.trackerItems);
      expect(response.rejected.single.reasonCode, 'invalid_payload');
    });

    test('reads conflict server timestamp from nested server payload', () {
      final responseJson = Map<String, dynamic>.from(_responseJson());
      final conflict = Map<String, dynamic>.from(
        (responseJson['conflicts'] as List).single as Map,
      );
      conflict.remove('serverUpdatedAt');
      conflict['serverPayload'] = {
        'title': 'Server',
        'serverUpdatedAt': '2026-06-01T06:30:00.000Z',
      };
      responseJson['conflicts'] = [conflict];

      final response = SyncPushResponse.fromJson(responseJson);

      expect(
        response.conflicts.single.serverUpdatedAt,
        DateTime.utc(2026, 6, 1, 6, 30),
      );
    });

    test('serializes to accepted, conflicts, and rejected only', () {
      final response = SyncPushResponse.fromJson(_responseJson());
      final expectedJson = Map<String, dynamic>.from(_responseJson());
      expectedJson['conflicts'] = [
        {
          'operationId': _conflictOperationId,
          'tableName': SyncTableNames.trackerItems,
          'recordRemoteId': _recordRemoteId,
          'operationType': 'upsert',
          'baseVersion': null,
          'serverVersion': 8,
          'serverUpdatedAt': '2026-06-01T06:00:00.000Z',
          'localPayload': <String, dynamic>{},
          'serverPayload': {'title': 'Server'},
          'resolutionHint': 'version_mismatch',
        },
      ];
      expectedJson['rejected'] = [
        {
          'operationId': _rejectedOperationId,
          'tableName': SyncTableNames.trackerItems,
          'recordRemoteId': _recordRemoteId,
          'reasonCode': 'invalid_payload',
          'message': 'Payload was rejected.',
        },
      ];

      expect(response.toJson(), expectedJson);
    });

    test('rejects missing keys, extra keys, and wrong list entry types', () {
      final missingKey = Map<String, dynamic>.from(_responseJson())
        ..remove('rejected');
      final extraKey = Map<String, dynamic>.from(_responseJson())
        ..['serverCursor'] = 'not-phase-6';
      final wrongType = Map<String, dynamic>.from(_responseJson())
        ..['accepted'] = [_operationId];

      expect(
        () => SyncPushResponse.fromJson(missingKey),
        throwsFormatException,
      );
      expect(() => SyncPushResponse.fromJson(extraKey), throwsFormatException);
      expect(() => SyncPushResponse.fromJson(wrongType), throwsFormatException);
    });

    test('rejects non-Phase-6 conflict tables', () {
      for (final tableName in const ['fake_unsupported_table']) {
        final conflict = Map<String, dynamic>.from(
          (_responseJson()['conflicts'] as List).single as Map,
        )..['tableName'] = tableName;
        final response = Map<String, dynamic>.from(_responseJson())
          ..['conflicts'] = [conflict];

        expect(() => SyncPushResponse.fromJson(response), throwsArgumentError);
      }
    });
  });
}

const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _operationId = '123e4567-e89b-42d3-a456-426614174002';
const _conflictOperationId = '123e4567-e89b-42d3-a456-426614174003';
const _rejectedOperationId = '123e4567-e89b-42d3-a456-426614174004';
const _recordRemoteId = '123e4567-e89b-42d3-a456-426614174005';

Map<String, dynamic> _operationJson() {
  return {
    'operationId': _operationId,
    'tableName': SyncTableNames.trackerItems,
    'recordRemoteId': _recordRemoteId,
    'operationType': 'upsert',
    'baseVersion': 4,
    'payloadJson': '{"title":"Read notes"}',
    'createdAt': '2026-06-01T04:30:00.000Z',
  };
}

Map<String, dynamic> _responseJson() {
  return {
    'accepted': [
      {
        'operationId': _operationId,
        'tableName': SyncTableNames.appSettings,
        'recordRemoteId': _recordRemoteId,
        'serverVersion': 5,
        'serverUpdatedAt': '2026-06-01T05:00:00.000Z',
      },
    ],
    'conflicts': [
      {
        'operationId': _conflictOperationId,
        'tableName': SyncTableNames.trackerItems,
        'recordRemoteId': _recordRemoteId,
        'serverVersion': 8,
        'serverUpdatedAt': '2026-06-01T06:00:00.000Z',
        'serverPayloadJson': {'title': 'Server'},
      },
    ],
    'rejected': [
      {
        'operationId': _rejectedOperationId,
        'tableName': SyncTableNames.trackerItems,
        'recordRemoteId': _recordRemoteId,
        'reason': 'invalid_payload',
        'message': 'Payload was rejected.',
      },
    ],
  };
}
