import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/bootstrap_restore_client.dart';
import '../domain/bootstrap_restore_models.dart';
import '../../utils/log_sanitizer.dart';

final class SupabaseBootstrapRestoreClient implements BootstrapRestoreClient {
  const SupabaseBootstrapRestoreClient(
    this._client, {
    this.rpcName = defaultRpcName,
    this.logDiagnostics = false,
  });

  static const String defaultRpcName = 'sync_bootstrap_restore_v2';

  final SupabaseClient _client;
  final String rpcName;
  final bool logDiagnostics;

  @override
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
    String? snapshotCursor,
    String? sinceCursor,
  }) async {
    final request = BootstrapRestoreRequest(
      deviceId: deviceId,
      schemaVersion: schemaVersion,
      snapshotCursor: snapshotCursor,
      sinceCursor: sinceCursor,
    );

    try {
      final response = await _callRpc(request);
      final parsed = _parseResponse(response);
      _logSuccess(parsed);
      return parsed;
    } on InvalidBootstrapRestoreResponseException catch (error) {
      _logFailure(code: 'invalid_response', message: error.message);
      rethrow;
    } on AuthException catch (error, stackTrace) {
      _logFailure(code: 'auth', message: error.message);
      throw BootstrapRestoreAuthException(
        'Supabase authentication is unavailable for bootstrap restore.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on PostgrestException catch (error, stackTrace) {
      _logFailure(code: error.code, message: error.message);
      if (_isAuthFailure(error)) {
        throw BootstrapRestoreAuthException(
          'Supabase authentication is unavailable for bootstrap restore.',
          cause: error,
          stackTrace: stackTrace,
        );
      }
      throw TransientBootstrapRestoreException(
        'Supabase bootstrap restore RPC failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on TimeoutException catch (error, stackTrace) {
      _logFailure(code: 'timeout', message: error.message ?? 'timeout');
      throw TransientBootstrapRestoreException(
        'Supabase bootstrap restore RPC timed out.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on Exception catch (error, stackTrace) {
      _logFailure(code: 'transport', message: error.toString());
      throw TransientBootstrapRestoreException(
        'Supabase bootstrap restore RPC transport failed.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// schemaVersion 2 (migration 0060) also returns the day planner tables.
  /// A server without 0060 answers "unsupported schemaVersion"; the request
  /// is then sent again as schemaVersion 1.
  Future<Object?> _callRpc(BootstrapRestoreRequest request) async {
    try {
      return await _client.rpc<Object?>(
        rpcName,
        params: {'request': request.toJson()},
      );
    } on PostgrestException catch (error) {
      final unsupported = error.message.toLowerCase().contains(
        'unsupported schemaversion',
      );
      if (!unsupported || request.schemaVersion < 2) rethrow;
    }
    final legacy = BootstrapRestoreRequest(
      deviceId: request.deviceId,
      schemaVersion: 1,
      snapshotCursor: request.snapshotCursor,
      sinceCursor: request.sinceCursor,
    );
    return _client.rpc<Object?>(rpcName, params: {'request': legacy.toJson()});
  }

  BootstrapRestoreResponse _parseResponse(Object? response) {
    if (response is! Map<String, dynamic>) {
      throw InvalidBootstrapRestoreResponseException(
        '$rpcName returned a non-object response.',
        cause: response,
      );
    }

    try {
      return BootstrapRestoreResponse.fromJson(response);
    } on InvalidBootstrapRestoreResponseException {
      rethrow;
    } on FormatException catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        '$rpcName returned an invalid response shape.',
        cause: error,
        stackTrace: stackTrace,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        '$rpcName returned values outside the Phase 8 contract.',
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

  void _logSuccess(BootstrapRestoreResponse response) {
    if (!logDiagnostics) return;
    debugPrint(
      'BootstrapRestoreClient: operation=$rpcName '
      'snapshotCursor=${response.snapshotCursor} '
      'nextSinceCursor=${response.nextSinceCursor} '
      'hasMore=${response.hasMore} '
      'appSettings=${response.tables.appSettings.length} '
      'trackerCategories=${response.tables.trackerCategories.length} '
      'trackerItems=${response.tables.trackerItems.length} '
      'dailyAmalLogs=${response.tables.dailyAmalLogs.length} '
      'dhikrItems=${response.tables.dhikrItems.length} '
      'dhikrLogs=${response.tables.dhikrLogs.length} '
      'readingItems=${response.tables.readingItems.length} '
      'readingLogs=${response.tables.readingLogs.length} '
      'duaUserStates=${response.tables.duaUserStates.length} '
      'prayerLogs=${response.tables.prayerLogs.length} '
      'kazaTrackers=${response.tables.kazaTrackers.length} '
      'kazaLogs=${response.tables.kazaLogs.length} '
      'reminderCategories=${response.tables.reminderCategories.length} '
      'reminderRules=${response.tables.reminderRules.length}',
    );
  }

  void _logFailure({String? code, required String message}) {
    if (!logDiagnostics) return;
    debugPrint(
      'BootstrapRestoreClient: operation=$rpcName failed '
      'code=${_safeLogValue(code)} message=${_safeLogValue(message)}',
    );
  }

  String _safeLogValue(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return 'none';
    final redacted = LogSanitizer.sanitizeString(trimmed);
    const maxLength = 180;
    if (redacted.length <= maxLength) return redacted;
    return '${redacted.substring(0, maxLength)}...';
  }
}
