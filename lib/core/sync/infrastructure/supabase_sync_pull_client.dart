import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_pull_client.dart';
import '../domain/sync_pull_models.dart';

final class SupabaseSyncPullClient implements SyncPullClient {
  const SupabaseSyncPullClient(this._client, {this.rpcName = defaultRpcName});

  static const String defaultRpcName = 'sync_pull_v1';

  /// schemaVersion 2 (migration 0060) also returns the day planner tables,
  /// 3 (migration 0062) the goals and tasks, 4 (migration 0063) the weekly
  /// reviews, 5 (migration 0064) the focus sessions too. A server that does
  /// not know the version answers "unsupported schemaVersion"; the request
  /// is then sent again one step lower (5, 4, 3, 2, then without it), so the
  /// rollout order does not matter.
  static const int requestSchemaVersion = 5;

  /// Versions tried in order; `null` sends no schemaVersion (pre-0060).
  static const List<int?> schemaVersionFallbacks = [5, 4, 3, 2, null];

  final SupabaseClient _client;
  final String rpcName;

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) async {
    try {
      final response = await _callRpc(request);
      return _parseResponse(response);
    } on InvalidSyncPullResponseException {
      rethrow;
    } on AuthException catch (error, stackTrace) {
      throw SyncPullAuthException(
        'Supabase authentication is unavailable for pull sync.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on PostgrestException catch (error, stackTrace) {
      if (_isAuthFailure(error)) {
        throw SyncPullAuthException(
          'Supabase authentication is unavailable for pull sync.',
          cause: error,
          stackTrace: stackTrace,
        );
      }
      throw TransientSyncPullException(
        'Supabase pull RPC failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on TimeoutException catch (error, stackTrace) {
      throw TransientSyncPullException(
        'Supabase pull RPC timed out.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on Exception catch (error, stackTrace) {
      throw TransientSyncPullException(
        'Supabase pull RPC transport failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Object?> _callRpc(SyncPullRequest request) async {
    for (var i = 0; i < schemaVersionFallbacks.length; i++) {
      final version = schemaVersionFallbacks[i];
      final isLast = i == schemaVersionFallbacks.length - 1;
      try {
        return await _client.rpc<Object?>(
          rpcName,
          params: {
            'request': {
              ...request.toJson(),
              'schemaVersion': ?version,
            },
          },
        );
      } on PostgrestException catch (error) {
        final unsupported = error.message.toLowerCase().contains(
          'unsupported schemaversion',
        );
        if (!unsupported || isLast) rethrow;
      }
    }
    throw StateError('unreachable');
  }

  SyncPullResponse _parseResponse(Object? response) {
    if (response is! Map<String, dynamic>) {
      throw InvalidSyncPullResponseException(
        '$rpcName returned a non-object response.',
        cause: response,
      );
    }

    try {
      return SyncPullResponse.fromJson(response);
    } on FormatException catch (error, stackTrace) {
      throw InvalidSyncPullResponseException(
        '$rpcName returned an invalid response shape.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw InvalidSyncPullResponseException(
        '$rpcName returned values outside the Phase 7 contract.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  bool _isAuthFailure(PostgrestException error) {
    return error.code == '401' ||
        error.code == '403' ||
        error.message.toLowerCase().contains('jwt');
  }
}
