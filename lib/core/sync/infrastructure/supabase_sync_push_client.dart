import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';

final class SupabaseSyncPushClient implements SyncPushClient {
  const SupabaseSyncPushClient(this._client, {this.rpcName = defaultRpcName});

  static const String defaultRpcName = 'sync_push_v1';

  /// Version 2 asks the server for natural-key conflicts (migration 0059)
  /// instead of a silent takeover of another phone's row.
  static const int requestSchemaVersion = 2;

  /// Set once a server without migration 0059 refused version 2; later
  /// pushes in this run then use the old request right away.
  static bool _serverNeedsLegacyRequest = false;

  @visibleForTesting
  static void debugResetSchemaFallback() => _serverNeedsLegacyRequest = false;

  final SupabaseClient _client;
  final String rpcName;

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    try {
      final response = await _callRpc(request);
      return _parseResponse(response);
    } on InvalidSyncPushResponseException {
      rethrow;
    } on AuthException catch (error, stackTrace) {
      throw SyncPushAuthException(
        'Supabase authentication is unavailable for push sync.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on PostgrestException catch (error, stackTrace) {
      if (_isAuthFailure(error)) {
        throw SyncPushAuthException(
          'Supabase authentication is unavailable for push sync.',
          cause: error,
          stackTrace: stackTrace,
        );
      }
      throw TransientSyncPushException(
        'Supabase push RPC failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on TimeoutException catch (error, stackTrace) {
      throw TransientSyncPushException(
        'Supabase push RPC timed out.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on Exception catch (error, stackTrace) {
      throw TransientSyncPushException(
        'Supabase push RPC transport failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Object?> _callRpc(SyncPushRequest request) async {
    if (!_serverNeedsLegacyRequest) {
      try {
        return await _client.rpc<Object?>(
          rpcName,
          params: {
            ...request.toJson(),
            'schemaVersion': requestSchemaVersion,
          },
        );
      } on PostgrestException catch (error) {
        if (!_isUnsupportedSchemaVersion(error)) rethrow;
        _serverNeedsLegacyRequest = true;
      }
    }
    return _client.rpc<Object?>(rpcName, params: request.toJson());
  }

  bool _isUnsupportedSchemaVersion(PostgrestException error) {
    final message = error.message.toLowerCase();
    return message.contains('unsupported schemaversion') ||
        message.contains('unknown field: schemaversion');
  }

  SyncPushResponse _parseResponse(Object? response) {
    if (response is! Map<String, dynamic>) {
      throw InvalidSyncPushResponseException(
        '$rpcName returned a non-object response.',
        cause: response,
      );
    }

    try {
      return SyncPushResponse.fromJson(response);
    } on FormatException catch (error, stackTrace) {
      throw InvalidSyncPushResponseException(
        '$rpcName returned an invalid response shape.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw InvalidSyncPushResponseException(
        '$rpcName returned values outside the Phase 6 contract.',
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
