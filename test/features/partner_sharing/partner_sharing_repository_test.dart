import 'dart:collection';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_access_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('PartnerSharingRepository', () {
    test('searchUserByEmail calls safe search RPC and parses result', () async {
      final httpClient = _QueuedHttpClient([
        _FakeResponse(
          body: jsonEncode([
            {
              'user_id': _partnerId,
              'email': 'friend@example.com',
              'display_name': 'Friend',
            },
          ]),
        ),
      ]);
      final repository = _repository(httpClient);

      final result = await repository.searchUserByEmail(' friend@example.com ');

      expect(result, isNotNull);
      expect(result!.userId, _partnerId);
      expect(result.email, 'friend@example.com');
      expect(result.displayName, 'Friend');
      expect(
        httpClient.requests.single.url.path,
        _rpcPath('search_user_for_partner'),
      );
      expect(jsonDecode(httpClient.requests.single.body), {
        'email_input': 'friend@example.com',
      });
    });

    test(
      'getPartnerStatsSnapshot blocks offline with friendly message',
      () async {
        final httpClient = _QueuedHttpClient([]);
        final repository = _repository(httpClient, online: false);

        await expectLater(
          repository.getPartnerStatsSnapshot(
            friendUserId: _partnerId,
            period: StatsPeriod.today,
            summaryDate: DateTime(2026, 6, 6),
          ),
          throwsA(
            isA<PartnerSharingException>()
                .having(
                  (error) => error.reason,
                  'reason',
                  PartnerSharingFailureReason.noInternet,
                )
                .having(
                  (error) => error.message,
                  'message',
                  'Friend stats need internet connection.',
                ),
          ),
        );
        expect(httpClient.requests, isEmpty);
      },
    );

    test('getPartnerStatus parses accepted and pending requests', () async {
      final httpClient = _QueuedHttpClient([
        _FakeResponse(body: jsonEncode(_statusPayload())),
      ]);
      final repository = _repository(httpClient);

      final status = await repository.getPartnerStatus();

      expect(status.acceptedConnection, isNotNull);
      expect(status.acceptedConnection!.partnerEmail, 'friend@example.com');
      expect(
        status.incomingRequests.single.direction,
        PartnerConnectionDirection.incoming,
      );
      expect(
        status.outgoingRequests.single.direction,
        PartnerConnectionDirection.outgoing,
      );
    });

    test(
      'sendRequest refuses an already pending request before RPC send',
      () async {
        final httpClient = _QueuedHttpClient([
          _FakeResponse(
            body: jsonEncode(
              _statusPayload(
                accepted: null,
                outgoingEmail: 'friend@example.com',
              ),
            ),
          ),
        ]);
        final repository = _repository(httpClient);

        await expectLater(
          repository.sendRequest('friend@example.com'),
          throwsA(
            isA<PartnerSharingException>().having(
              (error) => error.reason,
              'reason',
              PartnerSharingFailureReason.requestAlreadyPending,
            ),
          ),
        );

        expect(httpClient.requests, hasLength(1));
        expect(
          httpClient.requests.single.url.path,
          _rpcPath('get_partner_status'),
        );
      },
    );

    test('getPartnerStatsSnapshot parses snapshot payload only', () async {
      final httpClient = _QueuedHttpClient([
        _FakeResponse(
          body: jsonEncode([
            {
              'partner_user_id': _partnerId,
              'partner_email': 'friend@example.com',
              'partner_display_name': 'Friend',
              'period': 'today',
              'summary_date': '2026-06-06',
              'payload_json': {
                'overall_progress': 0.8,
                'section_progress': {'prayer': 1.0},
              },
              'updated_at': '2026-06-06T12:00:00.000Z',
            },
          ]),
        ),
      ]);
      final repository = _repository(httpClient);

      final snapshot = await repository.getPartnerStatsSnapshot(
        friendUserId: _partnerId,
        period: StatsPeriod.today,
        summaryDate: DateTime(2026, 6, 6),
      );

      expect(snapshot.partnerUserId, _partnerId);
      expect(snapshot.period, StatsPeriod.today);
      expect(snapshot.payloadJson.keys, contains('overall_progress'));
      expect(
        httpClient.requests.single.url.path,
        _rpcPath('get_partner_stats_snapshot_for_user'),
      );
      expect(jsonDecode(httpClient.requests.single.body), {
        'friend_user_id_input': _partnerId,
        'period_input': 'today',
        'summary_date_input': '2026-06-06',
      });
    });

    test('maps backend user-not-found errors', () async {
      final httpClient = _QueuedHttpClient([
        _FakeResponse(
          statusCode: 404,
          body: jsonEncode({
            'message': 'No user found for receiver_email.',
            'code': 'P0002',
            'details': null,
            'hint': null,
          }),
        ),
      ]);
      final repository = _repository(httpClient);

      await expectLater(
        repository.searchUserByEmail('missing@example.com'),
        throwsA(
          isA<PartnerSharingException>().having(
            (error) => error.reason,
            'reason',
            PartnerSharingFailureReason.userNotFound,
          ),
        ),
      );
    });
  });

  group('PartnerSharingRepository full access', () {
    test('setAccess sends the choice to set_partner_access', () async {
      final httpClient = _QueuedHttpClient([const _FakeResponse(body: 'null')]);
      final repository = _repository(httpClient);

      await repository.setAccess(
        _acceptedId,
        const PartnerAccessChoice(
          level: PartnerAccessLevel.full,
          scopes: {PartnerAccessScope.jamaat, PartnerAccessScope.dhikr},
          duration: PartnerAccessDuration.sevenDays,
        ),
        now: DateTime(2026, 12, 18, 21),
      );

      final request = httpClient.requests.single;
      expect(request.url.path, _rpcPath('set_partner_access'));
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['p_connection_id'], _acceptedId);
      expect(body['p_level'], 'full');
      // Jamaat hangs on prayer, so prayer comes along.
      expect(body['p_scopes'], ['prayer', 'jamaat', 'dhikr']);
      expect(body['p_share_from'], '2026-12-18');
      expect(
        DateTime.parse(body['p_expires_at'] as String).toLocal(),
        DateTime(2026, 12, 25, 21),
      );
    });

    test(
      'getSharedDays maps a missing grant to fullAccessNotGranted',
      () async {
        final httpClient = _QueuedHttpClient([
          _FakeResponse(
            statusCode: 403,
            body: jsonEncode({
              'message': 'partner_full_access_not_granted',
              'code': '42501',
              'details': null,
              'hint': null,
            }),
          ),
        ]);
        final repository = _repository(httpClient);

        await expectLater(
          repository.getSharedDays(
            ownerId: _partnerId,
            from: DateTime(2026, 12, 12),
            to: DateTime(2026, 12, 18),
          ),
          throwsA(
            isA<PartnerSharingException>().having(
              (error) => error.reason,
              'reason',
              PartnerSharingFailureReason.fullAccessNotGranted,
            ),
          ),
        );
        final body = jsonDecode(httpClient.requests.single.body);
        expect(body['p_owner_id'], _partnerId);
        expect(body['p_from'], '2026-12-12');
        expect(body['p_to'], '2026-12-18');
      },
    );

    test('getMyAccess parses given and received grants', () async {
      final httpClient = _QueuedHttpClient([
        _FakeResponse(
          body: jsonEncode({
            'given': [
              {
                'connection_id': _acceptedId,
                'user_id': _partnerId,
                'level': 'full',
                'scopes': ['prayer', 'mood'],
                'share_from': '2026-12-18',
                'expires_at': null,
                'status': 'active',
                'expired': false,
                'last_viewed_at': '2026-12-18T15:12:00Z',
              },
            ],
            'received': [
              {
                'connection_id': _incomingId,
                'user_id': _partnerId,
                'level': 'none',
                'scopes': <String>[],
                'status': 'active',
                'expired': false,
              },
            ],
          }),
        ),
      ]);
      final repository = _repository(httpClient);

      final overview = await repository.getMyAccess();

      final given = overview.given[_acceptedId]!;
      expect(given.isLiveFull, isTrue);
      expect(given.regularScopes, {PartnerAccessScope.prayer});
      expect(given.shareFrom, DateTime(2026, 12, 18));
      expect(given.lastViewedAt, isNotNull);
      expect(overview.receivedLevel(_incomingId), PartnerAccessLevel.none);
      expect(overview.givenLevel('unknown'), PartnerAccessLevel.summary);
    });
  });

  group('PartnerConnectionStatus', () {
    test(
      'fromJson parses accepted_friends list with 2 items and exposes legacy getter',
      () {
        final json = {
          'accepted_friends': [
            {
              'connection_id': 'conn-1',
              'status': 'accepted',
              'requester_id': 'req-1',
              'receiver_id': 'rec-1',
              'created_at': '2026-06-06T10:00:00.000Z',
              'updated_at': '2026-06-06T10:00:00.000Z',
              'partner': {
                'user_id': 'friend-1',
                'email': 'friend1@example.com',
                'display_name': 'Friend 1',
              },
            },
            {
              'connection_id': 'conn-2',
              'status': 'accepted',
              'requester_id': 'req-2',
              'receiver_id': 'rec-2',
              'created_at': '2026-06-06T11:00:00.000Z',
              'updated_at': '2026-06-06T11:00:00.000Z',
              'partner': {
                'user_id': 'friend-2',
                'email': 'friend2@example.com',
                'display_name': 'Friend 2',
              },
            },
          ],
          'incoming_pending': [],
          'outgoing_pending': [],
        };

        final status = PartnerConnectionStatus.fromJson(json);

        expect(status.acceptedFriends, hasLength(2));
        expect(status.acceptedFriends[0].partnerEmail, 'friend1@example.com');
        expect(status.acceptedFriends[1].partnerEmail, 'friend2@example.com');

        // legacy getter
        expect(status.acceptedConnection, isNotNull);
        expect(status.acceptedConnection!.partnerEmail, 'friend1@example.com');
      },
    );
  });
}

const _currentUserId = '00000000-0000-4000-8000-000000000001';
const _partnerId = '00000000-0000-4000-8000-000000000002';
const _incomingId = '10000000-0000-4000-8000-000000000001';
const _outgoingId = '10000000-0000-4000-8000-000000000002';
const _acceptedId = '10000000-0000-4000-8000-000000000003';

PartnerSharingRepository _repository(
  _QueuedHttpClient httpClient, {
  bool online = true,
}) {
  return PartnerSharingRepository(
    client: SupabaseClient(
      'https://placeholder.supabase.co',
      'placeholderAnonKey',
      httpClient: httpClient,
    ),
    connectivityChecker: _FakeConnectivityChecker(online),
    currentUserIdReader: () => _currentUserId,
  );
}

Map<String, dynamic> _statusPayload({
  Object? accepted = _acceptedSentinel,
  String outgoingEmail = 'outgoing@example.com',
}) {
  final acceptedValue = identical(accepted, _acceptedSentinel)
      ? {
          'connection_id': _acceptedId,
          'status': 'accepted',
          'requester_id': _currentUserId,
          'receiver_id': _partnerId,
          'created_at': '2026-06-06T10:00:00.000Z',
          'accepted_at': '2026-06-06T10:05:00.000Z',
          'updated_at': '2026-06-06T10:05:00.000Z',
          'partner': {
            'user_id': _partnerId,
            'email': 'friend@example.com',
            'display_name': 'Friend',
          },
        }
      : accepted;

  return {
    'accepted': acceptedValue,
    'incoming_pending': [
      {
        'connection_id': _incomingId,
        'status': 'pending',
        'requester_id': _partnerId,
        'receiver_id': _currentUserId,
        'created_at': '2026-06-06T11:00:00.000Z',
        'updated_at': '2026-06-06T11:00:00.000Z',
        'requester': {
          'user_id': _partnerId,
          'email': 'incoming@example.com',
          'display_name': 'Incoming',
        },
      },
    ],
    'outgoing_pending': [
      {
        'connection_id': _outgoingId,
        'status': 'pending',
        'requester_id': _currentUserId,
        'receiver_id': _partnerId,
        'created_at': '2026-06-06T11:30:00.000Z',
        'updated_at': '2026-06-06T11:30:00.000Z',
        'receiver': {
          'user_id': _partnerId,
          'email': outgoingEmail,
          'display_name': 'Outgoing',
        },
      },
    ],
  };
}

String _rpcPath(String rpcName) => '/rest/v1/rpc/$rpcName';

const Object _acceptedSentinel = Object();

final class _FakeConnectivityChecker implements SyncConnectivityChecker {
  const _FakeConnectivityChecker(this.online);

  final bool online;

  @override
  Future<bool> isOnline() async => online;
}

final class _FakeResponse {
  const _FakeResponse({required this.body, this.statusCode = 200});

  final String body;
  final int statusCode;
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

final class _QueuedHttpClient extends http.BaseClient {
  _QueuedHttpClient(List<_FakeResponse> responses)
    : _responses = Queue.of(responses);

  final Queue<_FakeResponse> _responses;
  final requests = <_CapturedRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = request is http.Request
        ? request.body
        : await utf8.decodeStream(request.finalize());
    requests.add(
      _CapturedRequest(method: request.method, url: request.url, body: body),
    );

    if (_responses.isEmpty) {
      fail('Unexpected request to ${request.url}');
    }

    final response = _responses.removeFirst();
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}
