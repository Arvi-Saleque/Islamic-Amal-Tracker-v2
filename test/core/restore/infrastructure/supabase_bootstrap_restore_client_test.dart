import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_client.dart';
import 'package:islamic_amal_tracker_v2/core/restore/domain/bootstrap_restore_models.dart';
import 'package:islamic_amal_tracker_v2/core/restore/infrastructure/supabase_bootstrap_restore_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('SupabaseBootstrapRestoreClient', () {
    test('calls bootstrap restore RPC and parses response', () async {
      final httpClient = _FakeHttpClient(responseBody: jsonEncode(_response()));
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
      );

      final response = await client.bootstrapRestore(
        deviceId: _deviceId,
        schemaVersion: 1,
      );

      expect(httpClient.requests, hasLength(1));
      final request = httpClient.requests.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/rest/v1/rpc/sync_bootstrap_restore_v2');
      expect(jsonDecode(request.body), {
        'request': {'deviceId': _deviceId, 'schemaVersion': 1},
      });
      expect(response.snapshotCursor, '42');
      expect(response.nextSinceCursor, '42');
      expect(response.hasMore, false);
      expect(response.tables.appSettings, hasLength(1));
      expect(response.tables.trackerCategories, hasLength(1));
      expect(response.tables.trackerItems, hasLength(1));
      expect(response.tables.dailyAmalLogs, isEmpty);
      expect(response.tables.dhikrItems, hasLength(1));
      expect(response.tables.dhikrLogs, isEmpty);
      expect(response.tables.readingItems, hasLength(1));
      expect(response.tables.readingLogs, isEmpty);
      expect(response.tables.duaUserStates, isEmpty);
      expect(response.tables.reminderCategories, hasLength(1));
      expect(response.tables.reminderRules, isEmpty);
      expect(response.tables.prayerLogs, isEmpty);
      expect(response.tables.kazaTrackers, isEmpty);
      expect(response.tables.kazaLogs, isEmpty);
    });

    test('steps down from schemaVersion 3 to 1 on an older server', () async {
      final httpClient = _SequenceHttpClient([
        (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_bootstrap_restore_v2 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
        (
            400,
            jsonEncode({
              'code': '22023',
              'message': 'sync_bootstrap_restore_v2 unsupported schemaVersion',
              'details': null,
              'hint': null,
            }),
          ),
        (200, jsonEncode(_response())),
      ]);
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
      );

      final response = await client.bootstrapRestore(
        deviceId: _deviceId,
        schemaVersion: 3,
      );

      final versions = [
        for (final body in httpClient.bodies)
          ((jsonDecode(body) as Map<String, dynamic>)['request']
              as Map<String, dynamic>)['schemaVersion'],
      ];
      expect(versions, [3, 2, 1]);
      expect(response.snapshotCursor, '42');
    });

    test('throws typed exception for invalid response shape', () async {
      final httpClient = _FakeHttpClient(
        responseBody: jsonEncode({
          'snapshotCursor': '42',
          'nextSinceCursor': '42',
          'hasMore': false,
        }),
      );
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
      );

      await expectLater(
        client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1),
        throwsA(isA<InvalidBootstrapRestoreResponseException>()),
      );
    });

    test('surfaces network client errors as transient failure', () async {
      final httpClient = _FakeHttpClient(
        responseBody: '{}',
        exception: http.ClientException('offline'),
      );
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
      );

      await expectLater(
        client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1),
        throwsA(isA<TransientBootstrapRestoreException>()),
      );
    });

    test('surfaces backend auth errors as bootstrap auth failure', () async {
      final httpClient = _FakeHttpClient(
        statusCode: 401,
        responseBody: jsonEncode({
          'message': 'JWT expired',
          'code': '401',
          'details': null,
          'hint': null,
        }),
      );
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
      );

      await expectLater(
        client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1),
        throwsA(isA<BootstrapRestoreAuthException>()),
      );
    });

    test('custom rpc name can be supplied for tests or migrations', () async {
      final httpClient = _FakeHttpClient(responseBody: jsonEncode(_response()));
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
        rpcName: 'sync_bootstrap_restore_test',
      );

      await client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1);

      expect(
        httpClient.requests.single.url.path,
        '/rest/v1/rpc/sync_bootstrap_restore_test',
      );
    });

    test('diagnostic logging includes safe metadata only', () async {
      final logs = <String>[];
      final oldDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() {
        debugPrint = oldDebugPrint;
      });

      final httpClient = _FakeHttpClient(responseBody: jsonEncode(_response()));
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
        logDiagnostics: true,
      );

      await client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1);

      expect(logs, hasLength(1));
      final log = logs.single;
      expect(log, contains('operation=sync_bootstrap_restore_v2'));
      expect(log, contains('snapshotCursor=42'));
      expect(log, contains('appSettings=1'));
      expect(log, contains('trackerCategories=1'));
      expect(log, contains('trackerItems=1'));
      expect(log, contains('dailyAmalLogs=0'));
      expect(log, contains('dhikrItems=1'));
      expect(log, contains('dhikrLogs=0'));
      expect(log, contains('readingItems=1'));
      expect(log, contains('readingLogs=0'));
      expect(log, contains('duaUserStates=0'));
      expect(log, contains('reminderCategories=1'));
      expect(log, contains('reminderRules=0'));
      expect(log, contains('prayerLogs=0'));
      expect(log, contains('kazaTrackers=0'));
      expect(log, contains('kazaLogs=0'));
      expect(log, isNot(contains('Read Quran')));
      expect(log, isNot(contains(_deviceId)));
    });

    test('failure diagnostic logging redacts token-shaped values', () async {
      final logs = <String>[];
      final oldDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
      addTearDown(() {
        debugPrint = oldDebugPrint;
      });

      final httpClient = _FakeHttpClient(
        statusCode: 500,
        responseBody: jsonEncode({
          'message': 'access_token=secret-token eyJabcdef1234567890',
          'code': '500',
          'details': null,
          'hint': null,
        }),
      );
      final client = SupabaseBootstrapRestoreClient(
        _supabaseClient(httpClient),
        logDiagnostics: true,
      );

      await expectLater(
        client.bootstrapRestore(deviceId: _deviceId, schemaVersion: 1),
        throwsA(isA<TransientBootstrapRestoreException>()),
      );

      expect(logs, hasLength(1));
      final log = logs.single;
      expect(log, contains('operation=sync_bootstrap_restore_v2'));
      expect(log, contains('code=500'));
      expect(log, contains('<redacted>'));
      expect(log, isNot(contains('secret-token')));
      expect(log, isNot(contains('eyJabcdef1234567890')));
    });
  });
}

const _deviceId = '123e4567-e89b-42d3-a456-426614174001';

Map<String, dynamic> _response() {
  return {
    'snapshotCursor': '42',
    'nextSinceCursor': '42',
    'hasMore': false,
    'tables': {
      'app_settings': [
        {'id': 'setting-remote-id', 'key': 'app.theme', 'value': 'iamLight'},
      ],
      'tracker_categories': [
        {'id': 'category-remote-id', 'name': 'Quran'},
      ],
      'tracker_items': [
        {
          'id': 'item-remote-id',
          'title': 'Read Quran',
          'category_remote_id': 'category-remote-id',
        },
      ],
      'daily_amal_logs': <Map<String, dynamic>>[],
      'dhikr_items': [
        {'id': 'dhikr-remote-id', 'title': 'Dhikr'},
      ],
      'dhikr_logs': <Map<String, dynamic>>[],
      'reading_items': [
        {'id': 'reading-remote-id', 'title': 'Reading'},
      ],
      'reading_logs': <Map<String, dynamic>>[],
      'dua_user_states': <Map<String, dynamic>>[],
      'reminder_categories': [
        {'id': 'reminder-category-remote-id', 'name': 'Custom reminders'},
      ],
      'reminder_rules': <Map<String, dynamic>>[],
      'prayer_logs': <Map<String, dynamic>>[],
      'kaza_trackers': <Map<String, dynamic>>[],
      'kaza_logs': <Map<String, dynamic>>[],
    },
  };
}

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
