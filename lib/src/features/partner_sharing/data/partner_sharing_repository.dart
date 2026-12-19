import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/auth/data/supabase_auth_repository.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../../../core/sync/application/sync_connectivity_checker.dart';
import '../../../../core/sync/infrastructure/connectivity_sync_checker.dart';
import 'partner_access_models.dart';
import 'partner_sharing_models.dart';

final partnerSharingConnectivityProvider = Provider<SyncConnectivityChecker>((
  ref,
) {
  return ConnectivitySyncChecker();
});

final partnerSharingRepositoryProvider = Provider<PartnerSharingRepository>((
  ref,
) {
  return PartnerSharingRepository(
    client: ref.watch(supabaseClientProvider),
    connectivityChecker: ref.watch(partnerSharingConnectivityProvider),
    currentUserIdReader: () => ref.read(authRepositoryProvider).currentUser?.id,
  );
});

enum PartnerSharingFailureReason {
  notSignedIn,
  noInternet,
  noAcceptedPartner,
  snapshotUnavailable,
  requestAlreadyPending,
  alreadyConnected,
  userNotFound,
  backendRejectedPayload,
  invalidResponse,
  rpcError,

  /// The friend does not (or no longer) share their day in detail.
  fullAccessNotGranted,

  /// The friend set this viewer's access to "none".
  accessBlocked,
}

final class PartnerSharingException implements Exception {
  const PartnerSharingException(
    this.message, {
    required this.reason,
    this.cause,
    this.stackTrace,
  });

  final String message;
  final PartnerSharingFailureReason reason;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => 'PartnerSharingException($reason, $message)';
}

final class PartnerSharingRepository {
  const PartnerSharingRepository({
    required SupabaseClient? client,
    required SyncConnectivityChecker connectivityChecker,
    required String? Function() currentUserIdReader,
  }) : _client = client,
       _connectivityChecker = connectivityChecker,
       _currentUserIdReader = currentUserIdReader;

  final SupabaseClient? _client;
  final SyncConnectivityChecker _connectivityChecker;
  final String? Function() _currentUserIdReader;

  Future<PartnerUserSearchResult?> searchUserByEmail(String email) async {
    await _ensureOnline();
    final response = await _rpc(
      'search_user_for_partner',
      params: {'email_input': email.trim()},
    );
    final rows = _asRows(response);
    if (rows.isEmpty) return null;
    return _parse(
      () => PartnerUserSearchResult.fromJson(rows.first),
      'search_user_for_partner',
    );
  }

  Future<PartnerConnection> sendRequest(String receiverEmail) async {
    await _ensureOnline();
    final statusBefore = await getPartnerStatus();
    if (statusBefore.hasAcceptedWithEmail(receiverEmail)) {
      throw const PartnerSharingException(
        'You are already connected with this friend.',
        reason: PartnerSharingFailureReason.alreadyConnected,
      );
    }
    if (statusBefore.hasPendingWithEmail(receiverEmail)) {
      throw const PartnerSharingException(
        'A friend request is already pending.',
        reason: PartnerSharingFailureReason.requestAlreadyPending,
      );
    }

    final response = await _rpc(
      'send_partner_request',
      params: {'receiver_email': receiverEmail.trim()},
    );
    final summary = _connectionSummary(response, 'send_partner_request');
    final status = summary.status;
    final updatedStatus = await getPartnerStatus();
    if (status == 'accepted') {
      final connection = updatedStatus.findById(summary.connectionId);
      if (connection != null) return connection;
      throw const PartnerSharingException(
        'You are already connected with this friend.',
        reason: PartnerSharingFailureReason.alreadyConnected,
      );
    }

    return updatedStatus.findById(summary.connectionId) ??
        _minimalConnectionFromSearch(
          connectionId: summary.connectionId,
          receiverEmail: receiverEmail,
          status: status,
        );
  }

  Future<PartnerConnection?> respondRequest(
    String connectionId, {
    required bool accept,
  }) async {
    await _ensureOnline();
    final response = await _rpc(
      'respond_partner_request',
      params: {'p_connection_id': connectionId, 'p_accept': accept},
    );
    final summary = _connectionSummary(response, 'respond_partner_request');
    final updatedStatus = await getPartnerStatus();
    if (!accept) {
      return null;
    }
    final connection = updatedStatus.findById(summary.connectionId);
    if (connection == null) {
      throw const PartnerSharingException(
        'Partner request response could not be confirmed.',
        reason: PartnerSharingFailureReason.invalidResponse,
      );
    }
    return connection;
  }

  Future<void> removeConnection(String connectionId) async {
    await _ensureOnline();
    await _rpc(
      'remove_partner_connection',
      params: {'p_connection_id': connectionId},
    );
  }

  Future<PartnerConnectionStatus> getPartnerStatus() async {
    await _ensureOnline();
    final response = await _rpc('get_partner_status');
    final json = _asMap(response, 'get_partner_status');
    return _parse(
      () => PartnerConnectionStatus.fromJson(json),
      'get_partner_status',
    );
  }

  Future<void> publishMyStatsSnapshot({
    required StatsPeriod period,
    required DateTime summaryDate,
    required Map<String, dynamic> payload,
  }) async {
    await _ensureOnline();
    await _rpc(
      'upsert_my_partner_stats_snapshot',
      params: {
        'period_input': period.rpcValue,
        'summary_date_input': formatPartnerSummaryDate(summaryDate),
        'payload_input': payload,
      },
    );
  }

  Future<PartnerStatsSnapshot> getPartnerStatsSnapshot({
    required String friendUserId,
    required StatsPeriod period,
    required DateTime summaryDate,
  }) async {
    await _ensureOnline(statsMessage: true);
    final response = await _rpc(
      'get_partner_stats_snapshot_for_user',
      params: {
        'friend_user_id_input': friendUserId,
        'period_input': period.rpcValue,
        'summary_date_input': formatPartnerSummaryDate(summaryDate),
      },
    );
    final rows = _asRows(response);
    if (rows.isEmpty) {
      throw const PartnerSharingException(
        'No friend stats snapshot is available for this period.',
        reason: PartnerSharingFailureReason.snapshotUnavailable,
      );
    }
    return _parse(
      () => PartnerStatsSnapshot.fromJson(rows.first),
      'get_partner_stats_snapshot_for_user',
    );
  }

  /// A request that also says what the receiver will see of the caller
  /// (Trusted Circle full access, migration 0086).
  Future<PartnerConnection> sendRequestWithAccess(
    String receiverEmail,
    PartnerAccessChoice choice, {
    DateTime? now,
  }) async {
    await _ensureOnline();
    final statusBefore = await getPartnerStatus();
    if (statusBefore.hasAcceptedWithEmail(receiverEmail)) {
      throw const PartnerSharingException(
        'You are already connected with this friend.',
        reason: PartnerSharingFailureReason.alreadyConnected,
      );
    }
    if (statusBefore.hasPendingWithEmail(receiverEmail)) {
      throw const PartnerSharingException(
        'A friend request is already pending.',
        reason: PartnerSharingFailureReason.requestAlreadyPending,
      );
    }
    final response = await _rpc(
      'send_partner_request_v2',
      params: {
        'p_receiver_email': receiverEmail.trim(),
        ...choice.toRpcParams(now: now ?? DateTime.now()),
      },
    );
    final summary = _connectionSummary(response, 'send_partner_request_v2');
    final updatedStatus = await getPartnerStatus();
    return updatedStatus.findById(summary.connectionId) ??
        _minimalConnectionFromSearch(
          connectionId: summary.connectionId,
          receiverEmail: receiverEmail,
          status: summary.status,
        );
  }

  /// Accept (with what the requester will see of the caller) or decline.
  Future<void> respondRequestWithAccess(
    String connectionId, {
    required bool accept,
    PartnerAccessChoice choice = const PartnerAccessChoice(),
    DateTime? now,
  }) async {
    await _ensureOnline();
    await _rpc(
      'respond_partner_request_v2',
      params: {
        'p_connection_id': connectionId,
        'p_accept': accept,
        ...choice.toRpcParams(now: now ?? DateTime.now()),
      },
    );
  }

  /// Changes what one friend sees of the caller. Works at once.
  Future<void> setAccess(
    String connectionId,
    PartnerAccessChoice choice, {
    DateTime? now,
  }) async {
    await _ensureOnline();
    await _rpc(
      'set_partner_access',
      params: {
        'p_connection_id': connectionId,
        ...choice.toRpcParams(now: now ?? DateTime.now()),
      },
    );
  }

  Future<PartnerAccessOverview> getMyAccess() async {
    await _ensureOnline();
    final response = await _rpc('get_my_partner_access');
    final json = _asMap(response, 'get_my_partner_access');
    return _parse(
      () => PartnerAccessOverview.fromJson(json),
      'get_my_partner_access',
    );
  }

  Future<List<PartnerAccessLogEntry>> getAccessHistory(
    String connectionId,
  ) async {
    await _ensureOnline();
    final response = await _rpc(
      'get_partner_access_history',
      params: {'p_connection_id': connectionId},
    );
    return _parse(
      () => _asRows(response).map(PartnerAccessLogEntry.fromJson).toList(),
      'get_partner_access_history',
    );
  }

  /// A friend's days [from]..[to] (at most 31). With [previewViewerId] the
  /// caller sees their own days as that friend sees them.
  Future<SharedDays> getSharedDays({
    required String ownerId,
    required DateTime from,
    required DateTime to,
    String? previewViewerId,
  }) async {
    await _ensureOnline(statsMessage: true);
    final response = await _rpc(
      'get_shared_days',
      params: {
        'p_owner_id': ownerId,
        'p_from': formatPartnerDate(from),
        'p_to': formatPartnerDate(to),
        'p_preview_viewer': previewViewerId,
      },
    );
    final json = _asMap(response, 'get_shared_days');
    return _parse(() => SharedDays.fromJson(json), 'get_shared_days');
  }

  Future<void> _ensureOnline({bool statsMessage = false}) async {
    if (_client == null || _currentUserIdReader() == null) {
      throw const PartnerSharingException(
        'Please sign in to use friend sharing.',
        reason: PartnerSharingFailureReason.notSignedIn,
      );
    }
    final online = await _connectivityChecker.isOnline();
    if (!online) {
      throw PartnerSharingException(
        statsMessage
            ? 'Friend stats need internet connection.'
            : 'Friend sharing needs internet connection.',
        reason: PartnerSharingFailureReason.noInternet,
      );
    }
  }

  Future<Object?> _rpc(String name, {Map<String, dynamic>? params}) async {
    try {
      return await _client!
          .rpc<Object?>(name, params: params)
          .timeout(const Duration(seconds: 20));
    } on PartnerSharingException {
      rethrow;
    } on AuthException catch (error, stackTrace) {
      throw PartnerSharingException(
        'Please sign in to use friend sharing.',
        reason: PartnerSharingFailureReason.notSignedIn,
        cause: error,
        stackTrace: stackTrace,
      );
    } on PostgrestException catch (error, stackTrace) {
      throw _mapPostgrestException(error, stackTrace);
    } on TimeoutException catch (error, stackTrace) {
      throw PartnerSharingException(
        'Friend sharing request timed out.',
        reason: PartnerSharingFailureReason.rpcError,
        cause: error,
        stackTrace: stackTrace,
      );
    } on Exception catch (error, stackTrace) {
      throw PartnerSharingException(
        'Friend sharing request failed.',
        reason: PartnerSharingFailureReason.rpcError,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  PartnerSharingException _mapPostgrestException(
    PostgrestException error,
    StackTrace stackTrace,
  ) {
    final message = error.message.toLowerCase();
    final reason = switch (message) {
      final value when value.contains('partner_full_access_not_granted') =>
        PartnerSharingFailureReason.fullAccessNotGranted,
      final value when value.contains('partner_access_blocked') =>
        PartnerSharingFailureReason.accessBlocked,
      final value when value.contains('no user found') =>
        PartnerSharingFailureReason.userNotFound,
      final value when value.contains('no accepted partner') =>
        PartnerSharingFailureReason.noAcceptedPartner,
      final value
          when value.contains('sensitive keys') ||
              value.contains('100kb') ||
              value.contains('payload_input') =>
        PartnerSharingFailureReason.backendRejectedPayload,
      final value
          when value.contains('jwt') || value.contains('authentication') =>
        PartnerSharingFailureReason.notSignedIn,
      _ => PartnerSharingFailureReason.rpcError,
    };

    return PartnerSharingException(
      _messageForReason(reason),
      reason: reason,
      cause: error,
      stackTrace: stackTrace,
    );
  }

  T _parse<T>(T Function() parse, String rpcName) {
    try {
      return parse();
    } on FormatException catch (error, stackTrace) {
      throw PartnerSharingException(
        '$rpcName returned an invalid response.',
        reason: PartnerSharingFailureReason.invalidResponse,
        cause: error,
        stackTrace: stackTrace,
      );
    } on TypeError catch (error, stackTrace) {
      throw PartnerSharingException(
        '$rpcName returned an invalid response.',
        reason: PartnerSharingFailureReason.invalidResponse,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? response, String rpcName) {
    final map = _nullableMap(response);
    if (map != null) return map;
    throw PartnerSharingException(
      '$rpcName returned a non-object response.',
      reason: PartnerSharingFailureReason.invalidResponse,
      cause: response,
    );
  }

  List<Map<String, dynamic>> _asRows(Object? response) {
    if (response == null) return const [];
    if (response is List) {
      return response
          .map(_nullableMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }
    final map = _nullableMap(response);
    if (map != null) return [map];
    throw PartnerSharingException(
      'RPC returned a non-list response.',
      reason: PartnerSharingFailureReason.invalidResponse,
      cause: response,
    );
  }

  _ConnectionSummary _connectionSummary(Object? response, String rpcName) {
    final rows = _asRows(response);
    if (rows.isEmpty) {
      throw PartnerSharingException(
        '$rpcName returned no connection result.',
        reason: PartnerSharingFailureReason.invalidResponse,
      );
    }
    return _parse(() => _ConnectionSummary.fromJson(rows.first), rpcName);
  }

  PartnerConnection _minimalConnectionFromSearch({
    required String connectionId,
    required String receiverEmail,
    required String status,
  }) {
    final currentUserId = _currentUserIdReader() ?? '';
    final now = DateTime.now();
    return PartnerConnection(
      id: connectionId,
      requesterId: currentUserId,
      receiverId: '',
      partnerUserId: '',
      partnerEmail: receiverEmail.trim(),
      status: status,
      createdAt: now,
      updatedAt: now,
      direction: PartnerConnectionDirection.outgoing,
    );
  }
}

final class _ConnectionSummary {
  const _ConnectionSummary({required this.connectionId, required this.status});

  factory _ConnectionSummary.fromJson(Map<String, dynamic> json) {
    final id = json['connection_id'];
    final status = json['status'];
    if (id is! String || id.isEmpty) {
      throw const FormatException('Missing connection_id');
    }
    if (status is! String || status.isEmpty) {
      throw const FormatException('Missing status');
    }
    return _ConnectionSummary(connectionId: id, status: status);
  }

  final String connectionId;
  final String status;
}

Map<String, dynamic>? _nullableMap(Object? value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return null;
}

String _messageForReason(PartnerSharingFailureReason reason) {
  return switch (reason) {
    PartnerSharingFailureReason.notSignedIn =>
      'Please sign in to use friend sharing.',
    PartnerSharingFailureReason.noInternet =>
      'Friend sharing needs internet connection.',
    PartnerSharingFailureReason.noAcceptedPartner =>
      'No accepted friend connection was found.',
    PartnerSharingFailureReason.snapshotUnavailable =>
      'No friend stats available yet. Ask your friend to open/sync their Stats page.',
    PartnerSharingFailureReason.requestAlreadyPending =>
      'A friend request is already pending.',
    PartnerSharingFailureReason.alreadyConnected =>
      'You are already connected with this friend.',
    PartnerSharingFailureReason.userNotFound =>
      'No user was found for that email.',
    PartnerSharingFailureReason.backendRejectedPayload =>
      'The stats snapshot could not be shared.',
    PartnerSharingFailureReason.invalidResponse =>
      'Friend sharing returned an unexpected response.',
    PartnerSharingFailureReason.rpcError => 'Friend sharing request failed.',
    PartnerSharingFailureReason.fullAccessNotGranted =>
      'This friend is not sharing their day in detail.',
    PartnerSharingFailureReason.accessBlocked =>
      'This friend is not sharing anything with you now.',
  };
}
