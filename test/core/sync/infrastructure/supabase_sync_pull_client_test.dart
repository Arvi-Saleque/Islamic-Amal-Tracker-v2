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
      // schemaVersion 2 also asks for the day planner tables (0060).
      expect(jsonDecode(request.body), {
        'request': {..._request.toJson(), 'schemaVersion': 2},
      });
      expect(response.serverCursor, '9');
      expect(response.changes.single.operation, SyncOperationType.upsert);
      expect(response.changes.single.serverVersion, 9);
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
