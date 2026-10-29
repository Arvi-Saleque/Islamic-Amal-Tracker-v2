import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_pull_client.dart';
import '../domain/sync_pull_models.dart';

final class SupabaseSyncPullClient implements SyncPullClient {
  const SupabaseSyncPullClient(this._client, {this.rpcName = defaultRpcName});

  static const String defaultRpcName = 'sync_pull_v1';

  /// schemaVersion 2 (migration 0060) also returns the day planner tables.
  /// A server without 0060 answers "unsupported schemaVersion"; the request
  /// is then sent again without it, so the rollout order does not matter.
  static const int requestSchemaVersion = 2;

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
    try {
      return await _client.rpc<Object?>(
        rpcName,
        params: {
          'request': {
            ...request.toJson(),
            'schemaVersion': requestSchemaVersion,
          },
        },
      );
    } on PostgrestException catch (error) {
      if (!error.message.toLowerCase().contains('unsupported schemaversion')) {
        rethrow;
      }
    }
    return _client.rpc<Object?>(
      rpcName,
      params: {'request': request.toJson()},
    );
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
