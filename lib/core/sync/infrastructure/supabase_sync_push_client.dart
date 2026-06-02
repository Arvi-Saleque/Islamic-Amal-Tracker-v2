import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';

final class SupabaseSyncPushClient implements SyncPushClient {
  const SupabaseSyncPushClient(this._client, {this.rpcName = defaultRpcName});

  static const String defaultRpcName = 'sync_push_v1';

  final SupabaseClient _client;
  final String rpcName;

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    try {
      final response = await _client.rpc<Object?>(
        rpcName,
        params: request.toJson(),
      );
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
