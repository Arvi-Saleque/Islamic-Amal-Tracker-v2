import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/auth/data/supabase_auth_repository.dart';
import '../../../../core/supabase/supabase_client_provider.dart';
import '../../../../core/sync/application/sync_connectivity_checker.dart';
import '../../../../core/sync/infrastructure/connectivity_sync_checker.dart';
import '../domain/mentor.dart';
import '../domain/mentor_assignment.dart';

enum MentorFailure { notSignedIn, noInternet, codeNotFound, ownCode, failed }

final class MentorException implements Exception {
  const MentorException(this.reason, [this.cause]);

  final MentorFailure reason;
  final Object? cause;

  @override
  String toString() => 'MentorException($reason, $cause)';
}

final mentorConnectivityProvider = Provider<SyncConnectivityChecker>(
  (ref) => ConnectivitySyncChecker(),
);

final mentorRepositoryProvider = Provider<MentorRepository>((ref) {
  return MentorRepository(
    client: ref.watch(supabaseClientProvider),
    connectivity: ref.watch(mentorConnectivityProvider),
    currentUserId: () => ref.read(authRepositoryProvider).currentUser?.id,
  );
});

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The mentor RPCs of migration 0065 (online only; nothing is cached).
final class MentorRepository {
  const MentorRepository({
    required SupabaseClient? client,
    required SyncConnectivityChecker connectivity,
    required String? Function() currentUserId,
  }) : _client = client,
       _connectivity = connectivity,
       _currentUserId = currentUserId;

  final SupabaseClient? _client;
  final SyncConnectivityChecker _connectivity;
  final String? Function() _currentUserId;

  bool get isSignedIn => _client != null && _currentUserId() != null;

  Future<Object?> _rpc(String name, [Map<String, dynamic>? params]) async {
    final client = _client;
    if (client == null || _currentUserId() == null) {
      throw const MentorException(MentorFailure.notSignedIn);
    }
    if (!await _connectivity.isOnline()) {
      throw const MentorException(MentorFailure.noInternet);
    }
    try {
      return await client
          .rpc<Object?>(name, params: params)
          .timeout(const Duration(seconds: 20));
    } on AuthException catch (e) {
      throw MentorException(MentorFailure.notSignedIn, e);
    } on PostgrestException catch (e) {
      final message = e.message.toLowerCase();
      if (message.contains('no mentor found')) {
        throw MentorException(MentorFailure.codeNotFound, e);
      }
      if (message.contains('own mentor')) {
        throw MentorException(MentorFailure.ownCode, e);
      }
      if (message.contains('authentication') || message.contains('jwt')) {
        throw MentorException(MentorFailure.notSignedIn, e);
      }
      throw MentorException(MentorFailure.failed, e);
    } on Exception catch (e) {
      throw MentorException(MentorFailure.failed, e);
    }
  }

  static List<Map<String, dynamic>> _rows(Object? response) => [
    if (response is List)
      for (final row in response)
        if (row is Map) row.map((k, v) => MapEntry(k.toString(), v)),
  ];

  /// The caller's mentor code (made on first use).
  Future<String> myCode() async {
    final response = await _rpc('get_my_mentor_code');
    if (response is String && response.isNotEmpty) return response;
    throw const MentorException(MentorFailure.failed);
  }

  Future<void> requestLink(String code, Set<MentorScope> scopes) =>
      _rpc('request_mentor_link', {
        'p_code': normalizeMentorCode(code),
        'p_scopes': mentorScopesToJson(scopes),
      });

  Future<void> respond(String linkId, {required bool accept}) =>
      _rpc('respond_mentor_link', {'p_link_id': linkId, 'p_accept': accept});

  Future<void> updateScopes(String linkId, Set<MentorScope> scopes) => _rpc(
    'update_mentor_link_scopes',
    {'p_link_id': linkId, 'p_scopes': mentorScopesToJson(scopes)},
  );

  Future<void> remove(String linkId) =>
      _rpc('remove_mentor_link', {'p_link_id': linkId});

  Future<List<MentorLink>> myLinks() async => [
    for (final row in _rows(await _rpc('get_my_mentor_links')))
      ?MentorLink.fromJson(row),
  ];

  /// Saves [day]'s summary; false when no link takes it.
  Future<bool> publishSnapshot(
    DateTime day,
    Map<String, Object> payload,
  ) async =>
      await _rpc('upsert_my_mentor_snapshot', {
        'p_date': _date(day),
        'p_payload': payload,
      }) ==
      true;

  /// An accepted student's summaries from [from] to [to] (at most 31 days).
  Future<List<MentorDaySummary>> studentDays(
    String studentId,
    DateTime from,
    DateTime to,
  ) async {
    final rows = _rows(
      await _rpc('get_mentor_student_snapshots', {
        'p_student_id': studentId,
        'p_from': _date(from),
        'p_to': _date(to),
      }),
    );
    return [
      for (final row in rows)
        if (row['summary_date'] is String && row['payload'] is Map)
          MentorDaySummary.fromPayload(
            DateTime.parse(row['summary_date'] as String),
            (row['payload'] as Map).map((k, v) => MapEntry(k.toString(), v)),
          ),
    ];
  }

  // --- Phase 6b: dashboard and groups (migration 0066) ---

  /// Every accepted student's summaries from [from] to [to] (at most 14
  /// days), by student id.
  Future<Map<String, List<MentorDaySummary>>> dashboard(
    DateTime from,
    DateTime to,
  ) async {
    final rows = _rows(
      await _rpc('get_mentor_dashboard', {
        'p_from': _date(from),
        'p_to': _date(to),
      }),
    );
    final map = <String, List<MentorDaySummary>>{};
    for (final row in rows) {
      final student = row['student_id'];
      if (student is! String ||
          row['summary_date'] is! String ||
          row['payload'] is! Map) {
        continue;
      }
      (map[student] ??= []).add(
        MentorDaySummary.fromPayload(
          DateTime.parse(row['summary_date'] as String),
          (row['payload'] as Map).map((k, v) => MapEntry(k.toString(), v)),
        ),
      );
    }
    return map;
  }

  Future<List<MentorGroup>> groups() async => [
    for (final row in _rows(await _rpc('get_my_mentor_groups')))
      ?MentorGroup.fromJson(row),
  ];

  /// Creates a group ([groupId] null) or renames one.
  Future<void> saveGroup(String? groupId, String name) =>
      _rpc('save_mentor_group', {'p_group_id': groupId, 'p_name': name.trim()});

  Future<void> deleteGroup(String groupId) =>
      _rpc('delete_mentor_group', {'p_group_id': groupId});

  /// Puts a student in a group (null: no group).
  Future<void> setLinkGroup(String linkId, String? groupId) => _rpc(
    'set_mentor_link_group',
    {'p_link_id': linkId, 'p_group_id': groupId},
  );

  // --- Phase 6c-2: unlock code seeds (migration 0068) ---

  /// The seeds of the caller's accepted links (made on first use).
  Future<List<({String linkId, MentorRole role, String seed})>>
  unlockSeeds() async => [
    for (final row in _rows(await _rpc('get_mentor_unlock_seeds')))
      if (row['link_id'] is String && row['seed'] is String)
        (
          linkId: row['link_id'] as String,
          role: row['role'] == 'mentor'
              ? MentorRole.mentor
              : MentorRole.student,
          seed: row['seed'] as String,
        ),
  ];

  // --- Phase 6c-1: assignments and comments (migration 0067) ---

  Future<void> sendAssignment(
    String linkId,
    MentorAssignmentKind kind,
    Map<String, Object> payload,
  ) => _rpc('send_mentor_assignment', {
    'p_link_id': linkId,
    'p_kind': kind.value,
    'p_payload': payload,
  });

  /// Mentor: cancelled; student: accepted, declined, done.
  Future<void> updateAssignment(String id, MentorAssignmentStatus status) =>
      _rpc('update_mentor_assignment', {'p_id': id, 'p_status': status.name});

  Future<List<MentorAssignment>> assignments() async => [
    for (final row in _rows(await _rpc('get_my_mentor_assignments')))
      ?MentorAssignment.fromJson(row),
  ];

  Future<void> addComment(String linkId, String body) =>
      _rpc('add_mentor_comment', {'p_link_id': linkId, 'p_body': body.trim()});

  Future<List<MentorComment>> comments(String linkId) async => [
    for (final row in _rows(
      await _rpc('get_mentor_comments', {'p_link_id': linkId}),
    ))
      ?MentorComment.fromJson(row),
  ];
}
