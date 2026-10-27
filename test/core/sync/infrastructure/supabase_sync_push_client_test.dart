import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_push_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/core/sync/infrastructure/supabase_sync_push_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(SupabaseSyncPushClient.debugResetSchemaFallback);

  group('SupabaseSyncPushClient', () {
    test(
      'falls back to the old request when the server does not know schemaVersion 2',
      () async {
        final httpClient = _SequenceHttpClient([
          (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_push_v1 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
          (200, jsonEncode({'accepted': [], 'conflicts': [], 'rejected': []})),
          (200, jsonEncode({'accepted': [], 'conflicts': [], 'rejected': []})),
        ]);
        final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

        await client.push(_request);
        await client.push(_request);

        final bodies = [
          for (final body in httpClient.bodies)
            jsonDecode(body) as Map<String, dynamic>,
        ];
        expect(bodies, hasLength(3));
        expect(bodies[0]['schemaVersion'], 2);
        expect(bodies[1].containsKey('schemaVersion'), isFalse);
        expect(
          bodies[2].containsKey('schemaVersion'),
          isFalse,
          reason: 'the fallback is remembered',
        );
      },
    );

    test(
      'calls sync_push_v1 RPC with push request JSON and parses response',
      () async {
        final httpClient = _FakeHttpClient(
          responseBody: jsonEncode({
            'accepted': [
              {
                'operationId': _operationId,
                'tableName': SyncTableNames.appSettings,
                'recordRemoteId': _recordRemoteId,
                'serverVersion': 4,
                'serverUpdatedAt': '2026-06-02T12:00:00.000Z',
              },
            ],
            'conflicts': [
              {
                'operationId': _conflictOperationId,
                'tableName': SyncTableNames.trackerItems,
                'recordRemoteId': _recordRemoteId,
                'serverVersion': 7,
                'serverUpdatedAt': '2026-06-02T12:01:00.000Z',
                'serverPayloadJson': {'title': 'Server title'},
              },
            ],
            'rejected': [
              {
                'operationId': _rejectedOperationId,
                'tableName': SyncTableNames.trackerItems,
                'recordRemoteId': _recordRemoteId,
                'reason': 'validation_failed',
                'message': 'Invalid payload.',
              },
            ],
          }),
        );
        final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

        final response = await client.push(_request);

        expect(httpClient.requests, hasLength(1));
        final request = httpClient.requests.single;
        expect(request.method, 'POST');
        expect(request.url.path, '/rest/v1/rpc/sync_push_v1');
        expect(jsonDecode(request.body), {
          ..._request.toJson(),
          'schemaVersion': SupabaseSyncPushClient.requestSchemaVersion,
        });
        expect(response.accepted.single.operationId, _operationId);
        expect(response.accepted.single.serverVersion, 4);
        expect(response.conflicts.single.serverVersion, 7);
        expect(response.rejected.single.reasonCode, 'validation_failed');
      },
    );

    test('throws typed exception for invalid response shape', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({'accepted': [], 'conflicts': []}),
      );
      final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

      await expectLater(
        client.push(_request),
        throwsA(isA<InvalidSyncPushResponseException>()),
      );
    });

    test('surfaces network client errors as transient failure', () async {
      final httpClient = _FakeHttpClient(
        responseBody: '{}',
        exception: http.ClientException('offline'),
      );
      final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

      await expectLater(
        client.push(_request),
        throwsA(isA<TransientSyncPushException>()),
      );
    });

    test('surfaces backend auth errors for SyncEngine handling', () async {
      final httpClient = _FakeHttpClient(
        statusCode: 401,
        responseBody: jsonEncode({
          'message': 'JWT expired',
          'code': '401',
          'details': null,
          'hint': null,
        }),
      );
      final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

      await expectLater(
        client.push(_request),
        throwsA(isA<SyncPushAuthException>()),
      );
    });

    test('surfaces non-auth RPC errors as transient failure', () async {
      final httpClient = _FakeHttpClient(
        statusCode: 503,
        responseBody: jsonEncode({
          'message': 'Service unavailable',
          'code': '503',
          'details': null,
          'hint': null,
        }),
      );
      final client = SupabaseSyncPushClient(_supabaseClient(httpClient));

      await expectLater(
        client.push(_request),
        throwsA(isA<TransientSyncPushException>()),
      );
    });

    test('custom rpc name can be supplied for tests or migrations', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({
          'accepted': [],
          'conflicts': [],
          'rejected': [],
        }),
      );
      final client = SupabaseSyncPushClient(
        _supabaseClient(httpClient),
        rpcName: 'sync_push_test',
      );

      await client.push(_request);

      expect(
        httpClient.requests.single.url.path,
        '/rest/v1/rpc/sync_push_test',
      );
    });
  });
}

const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _operationId = '20000000-0000-4000-8000-000000000001';
const _conflictOperationId = '20000000-0000-4000-8000-000000000002';
const _rejectedOperationId = '20000000-0000-4000-8000-000000000003';
const _recordRemoteId = '30000000-0000-4000-8000-000000000001';

final _request = SyncPushRequest(
  deviceId: _deviceId,
  operations: [
    PendingSyncOperation(
      operationId: _operationId,
      tableName: SyncTableNames.appSettings,
      recordRemoteId: _recordRemoteId,
      operationType: SyncOperationType.upsert,
      baseVersion: 3,
      payloadJson: '{"theme":"dark"}',
      createdAt: DateTime.utc(2026, 6, 2, 12),
    ),
  ],
);

SupabaseClient _supabaseClient(http.Client httpClient) {
  return SupabaseClient(
    'https://placeholder.supabase.co',
    'placeholderAnonKey',
    httpClient: httpClient,
  );
}

final class _CapturedRequest {
  const _CapturedRequest({
    required this.method,
    required this.url,
    required this.body,
  });

  final String method;
  final Uri url;
  final String body;
}

final class _SequenceHttpClient extends http.BaseClient {
  _SequenceHttpClient(this._responses);

  final List<(int, String)> _responses;
  final bodies = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request is http.Request
        ? request.body
        : await utf8.decodeStream(request.finalize());
    bodies.add(body);
    final (status, responseBody) = _responses[bodies.length - 1];
    return http.StreamedResponse(
      Stream.value(utf8.encode(responseBody)),
      status,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

final class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient({
    required this.responseBody,
    this.statusCode = 200,
    this.exception,
  });

  final String responseBody;
  final int statusCode;
  final Exception? exception;
  final requests = <_CapturedRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (exception != null) {
      throw exception!;
    }

    final body = request is http.Request
        ? request.body
        : await utf8.decodeStream(request.finalize());
    requests.add(
      _CapturedRequest(method: request.method, url: request.url, body: body),
    );

    return http.StreamedResponse(
      Stream.value(utf8.encode(responseBody)),
      statusCode,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}
