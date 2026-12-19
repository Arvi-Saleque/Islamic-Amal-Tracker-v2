import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_connectivity_checker.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/providers/partner_access_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/shared_day_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The friend's day page used to spin for minutes: Riverpod 3 retried a
/// failed get_shared_days up to 10 times and kept the page in loading the
/// whole time, so the error and its retry button never showed.
void main() {
  final query = (
    ownerId: '20000000-0000-4000-8000-000000000002',
    from: DateTime(2026, 11, 19),
    to: DateTime(2026, 12, 19),
    previewViewerId: null,
  );

  test('a server error ends as an error at once, with no retry', () async {
    final httpClient = _CountingHttpClient(
      statusCode: 400,
      body: jsonEncode({
        'code': '42703',
        'message': 'column pl.status does not exist',
      }),
    );
    final container = ProviderContainer(
      overrides: [
        partnerSharingRepositoryProvider.overrideWithValue(
          _repository(httpClient: httpClient),
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(sharedDaysProvider(query), (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      container.read(sharedDaysProvider(query).future),
      throwsA(isA<PartnerSharingException>()),
    );
    // Give a retry (200 ms first) time to start, if one were scheduled.
    await Future<void>.delayed(const Duration(milliseconds: 400));

    final state = container.read(sharedDaysProvider(query));
    expect(state.isLoading, isFalse);
    expect(state.hasError, isTrue);
    expect(state.retrying, isFalse);
    expect(httpClient.calls, 1);
    expect(
      sharedDaysErrorDetail(state.error!),
      contains('column pl.status does not exist'),
    );
  });

  // Built outside the widget test's fake clock: the Supabase client starts
  // its own timers.
  late PartnerSharingRepository neverAnswering;
  setUpAll(() {
    neverAnswering = _repository(
      httpClient: _CountingHttpClient(statusCode: 200, body: '{}'),
      connectivity: _NeverAnsweringConnectivity(),
    );
  });

  testWidgets('a request that never answers ends as an error after the '
      'timeout', (tester) async {
    await tester.pumpWidget(_page(neverAnswering));
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(sharedDaysTimeout);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text("Couldn't load. Try again."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('the page shows the error and a retry button, not a spinner', (
    tester,
  ) async {
    // No client: getSharedDays fails at once, like a server error.
    await tester.pumpWidget(
      _page(
        PartnerSharingRepository(
          client: null,
          connectivityChecker: const _Connectivity(),
          currentUserIdReader: () => null,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text("Couldn't load. Try again."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);

    // No retry timer is left running behind the page.
    await tester.pump(const Duration(seconds: 10));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

Widget _page(PartnerSharingRepository repository) {
  return ProviderScope(
    overrides: [partnerSharingRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SharedDayScreen(ownerId: 'owner', ownerName: 'Saif'),
    ),
  );
}

PartnerSharingRepository _repository({
  required http.Client httpClient,
  SyncConnectivityChecker connectivity = const _Connectivity(),
}) {
  return PartnerSharingRepository(
    client: SupabaseClient(
      'https://placeholder.supabase.co',
      'placeholderAnonKey',
      httpClient: httpClient,
    ),
    connectivityChecker: connectivity,
    currentUserIdReader: () => '10000000-0000-4000-8000-000000000001',
  );
}

final class _Connectivity implements SyncConnectivityChecker {
  const _Connectivity();

  @override
  Future<bool> isOnline() async => true;
}

final class _NeverAnsweringConnectivity implements SyncConnectivityChecker {
  final _never = Completer<bool>();

  @override
  Future<bool> isOnline() => _never.future;
}

final class _CountingHttpClient extends http.BaseClient {
  _CountingHttpClient({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
  int calls = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      statusCode,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}
