import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_client.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_pull_models.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';
import 'package:islamic_amal_tracker_v2/core/sync/infrastructure/supabase_sync_pull_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SupabaseSyncPullClient', () {
    test('calls sync_pull_v1 RPC and parses response', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({
          'serverCursor': '9',
          'changes': [
            {
              'table': SyncTableNames.trackerItems,
              'remoteId': _recordRemoteId,
              'operation': 'upsert',
              'serverVersion': 9,
              'version': 4,
              'deletedAt': null,
              'payload': {'title': 'Remote item'},
            },
          ],
        }),
      );
      final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

      final response = await client.pull(_request);

      expect(httpClient.requests, hasLength(1));
      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/rest/v1/rpc/sync_pull_v1');
      // schemaVersion 5 also asks for the planner (0060), goal (0062),
      // weekly review (0063) and focus session (0064) tables.
      expect(jsonDecode(request.body), {
        'request': {..._request.toJson(), 'schemaVersion': 5},
      });
      expect(response.serverCursor, '9');
      expect(response.changes.single.operation, SyncOperationType.upsert);
      expect(response.changes.single.serverVersion, 9);
    });

    test(
      'steps down 5, 4, 3, 2, then no schemaVersion on an older server',
      () async {
        final httpClient = _SequenceHttpClient([
          (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_pull_v1 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
          (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_pull_v1 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
          (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_pull_v1 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
          (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_pull_v1 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
          (200, jsonEncode({'serverCursor': '0', 'changes': []})),
        ]);
        final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

        final response = await client.pull(_request);

        final bodies = [
          for (final body in httpClient.bodies)
            (jsonDecode(body) as Map<String, dynamic>)['request']
                as Map<String, dynamic>,
        ];
        expect(bodies, hasLength(5));
        expect(bodies[0]['schemaVersion'], 5);
        expect(bodies[1]['schemaVersion'], 4);
        expect(bodies[2]['schemaVersion'], 3);
        expect(bodies[3]['schemaVersion'], 2);
        expect(bodies[4].containsKey('schemaVersion'), isFalse);
        expect(response.serverCursor, '0');
      },
    );

    test('accepts goal table changes from schemaVersion 3', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({
          'serverCursor': '11',
          'changes': [
            for (final table in [
              SyncTableNames.goals,
              SyncTableNames.goalMilestones,
              SyncTableNames.planTasks,
              SyncTableNames.weeklyReviews,
              SyncTableNames.focusSessions,
            ])
              {
                'table': table,
                'remoteId': _recordRemoteId,
                'operation': 'upsert',
                'serverVersion': 11,
                'version': 1,
                'deletedAt': null,
                'payload': {'title': 'Remote'},
              },
          ],
        }),
      );
      final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

      final response = await client.pull(_request);

      expect(response.changes.map((c) => c.tableName), [
        SyncTableNames.goals,
        SyncTableNames.goalMilestones,
        SyncTableNames.planTasks,
        SyncTableNames.weeklyReviews,
        SyncTableNames.focusSessions,
      ]);
    });

    test('throws typed exception for invalid response shape', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({'serverCursor': '1'}),
      );
      final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

      await expectLater(
        client.pull(_request),
        throwsA(isA<InvalidSyncPullResponseException>()),
      );
    });

    test('surfaces network client errors as transient failure', () async {
      final httpClient = _FakeHttpClient(
        responseBody: '{}',
        exception: http.ClientException('offline'),
      );
      final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

      await expectLater(
        client.pull(_request),
        throwsA(isA<TransientSyncPullException>()),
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
      final client = SupabaseSyncPullClient(_supabaseClient(httpClient));

      await expectLater(
        client.pull(_request),
        throwsA(isA<SyncPullAuthException>()),
      );
    });

    test('custom rpc name can be supplied for tests or migrations', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({'serverCursor': '0', 'changes': []}),
      );
      final client = SupabaseSyncPullClient(
        _supabaseClient(httpClient),
        rpcName: 'sync_pull_test',
      );

      await client.pull(_request);

      expect(
        httpClient.requests.single.url.path,
        '/rest/v1/rpc/sync_pull_test',
      );
    });
  });
}

const _deviceId = '123e4567-e89b-42d3-a456-426614174001';
const _recordRemoteId = '30000000-0000-4000-8000-000000000001';
final _request = SyncPullRequest(deviceId: _deviceId, sinceCursor: '5');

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
