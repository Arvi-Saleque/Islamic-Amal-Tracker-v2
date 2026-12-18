import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_access_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/domain/shared_day_report.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/partner_access_flows.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/providers/partner_access_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/providers/partner_sharing_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/shared_day_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/widgets/friend_access_panels.dart';

void main() {
  group('PartnerAccessChoice', () {
    test('summary sends no parts, no dates', () {
      final params = const PartnerAccessChoice().toRpcParams(
        now: DateTime(2026, 12, 18),
      );
      expect(params, {
        'p_level': 'summary',
        'p_scopes': <String>[],
        'p_share_from': null,
        'p_expires_at': null,
      });
    });

    test('removing prayer removes jamaat and sunnah with it', () {
      final choice = const PartnerAccessChoice(
        level: PartnerAccessLevel.full,
      ).selectAll(true).toggle(PartnerAccessScope.prayer);
      expect(choice.scopes, isNot(contains(PartnerAccessScope.jamaat)));
      expect(choice.scopes, isNot(contains(PartnerAccessScope.sunnah)));
      expect(choice.scopes, contains(PartnerAccessScope.dhikr));
    });

    test('select all keeps the private mood choice as it was', () {
      final withMood = const PartnerAccessChoice(
        level: PartnerAccessLevel.full,
        scopes: {PartnerAccessScope.mood},
      );
      expect(withMood.selectAll(true).sharesMood, isTrue);
      expect(withMood.selectAll(false).scopes, {PartnerAccessScope.mood});
      expect(const PartnerAccessChoice().selectAll(true).sharesMood, isFalse);
      // Mood alone is not a full access.
      expect(withMood.isComplete, isFalse);
    });

    test('a change keeps the grant\'s first day and end until changed', () {
      final grant = PartnerAccessGrant.fromJson({
        'connection_id': 'c1',
        'user_id': 'u2',
        'level': 'full',
        'scopes': ['dhikr'],
        'share_from': '2026-12-10',
        'expires_at': DateTime.now()
            .add(const Duration(days: 20))
            .toUtc()
            .toIso8601String(),
        'status': 'active',
        'expired': false,
      });
      final choice = PartnerAccessChoice.fromGrant(grant);
      final now = DateTime(2026, 12, 18);
      final params = choice.toRpcParams(now: now);
      expect(params['p_share_from'], '2026-12-10');
      expect(params['p_expires_at'], isNotNull);
      expect(choice.duration, PartnerAccessDuration.thirtyDays);

      final untilStopped = choice.copyWith(
        duration: PartnerAccessDuration.untilStopped,
      );
      expect(untilStopped.toRpcParams(now: now)['p_expires_at'], isNull);
      // "আগের সবও" sends no first day at all.
      expect(
        choice.copyWith(fromToday: false).toRpcParams(now: now)['p_share_from'],
        isNull,
      );
    });

    test('an expired full grant reads as summary', () {
      final grant = PartnerAccessGrant.fromJson({
        'connection_id': 'c1',
        'user_id': 'u2',
        'level': 'full',
        'scopes': ['dhikr'],
        'status': 'active',
        'expired': true,
      });
      expect(grant.effectiveLevel, PartnerAccessLevel.summary);
      expect(
        PartnerAccessChoice.fromGrant(grant).level,
        PartnerAccessLevel.summary,
      );
    });
  });

  group('sharedDayReport', () {
    test('an excused prayer is left out, jamaat hidden when not shared', () {
      final shared = _sharedDays(scopes: ['prayer', 'dhikr']);
      final day = shared.dayOf(DateTime.now())!;
      final report = sharedDayReport(day, shared);
      final counts = SharedDayCounts.of(report);
      expect(report.prayers, hasLength(5));
      expect(counts.prayersCounted, 4);
      expect(counts.prayersDone, 1);
      expect(report.prayers.map((p) => p.jamaatStatus).toSet(), {
        'not_applicable',
      });
      expect(counts.dhikrDone, 1);
      expect(counts.dhikrTotal, 2);
    });
  });

  group('SharedDayScreen', () {
    testWidgets('shows a day, "not counted" for excused, no mood', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          overrides: [
            sharedDaysProvider.overrideWith(
              (ref, query) async => _sharedDays(scopes: ['prayer', 'jamaat']),
            ),
          ],
          child: SharedDayScreen(
            ownerId: 'owner',
            ownerName: 'Rahim',
            initialDay: DateTime.now(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not counted'), findsOneWidget);
      expect(find.text('In jamaat'), findsOneWidget);
      expect(
        find.textContaining("Muhasabah: Rahim doesn't share"),
        findsOneWidget,
      );
    });

    testWidgets('a day before the first shared day says so', (tester) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(
        _app(
          overrides: [
            sharedDaysProvider.overrideWith(
              (ref, query) async => _sharedDays(scopes: ['prayer']),
            ),
          ],
          child: SharedDayScreen(
            ownerId: 'owner',
            ownerName: 'Rahim',
            initialDay: yesterday,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining("isn't shared. Rahim shares from"),
        findsOneWidget,
      );
    });
  });

  testWidgets('the friend\'s day draws in every app theme', (tester) async {
    for (final preset in AppThemePreset.values) {
      await tester.pumpWidget(
        _app(
          preset: preset,
          overrides: [
            sharedDaysProvider.overrideWith(
              (ref, query) async => _sharedDays(
                scopes: PartnerAccessScope.values
                    .map((s) => s.rpcValue)
                    .toList(),
              ),
            ),
          ],
          child: SharedDayScreen(
            key: ValueKey(preset),
            ownerId: 'owner',
            ownerName: 'Rahim',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: preset.name);
      await tester.tap(find.text('Week & month'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: preset.name);
    }
  });

  testWidgets('a friend who shows me everything: badge and their day', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        locale: const Locale('bn'),
        overrides: [
          partnerAccessOverviewProvider.overrideWith(
            (ref) async => PartnerAccessOverview.fromJson({
              'given': <Object>[],
              'received': [
                {
                  'connection_id': 'conn_1',
                  'user_id': 'friend',
                  'level': 'full',
                  'scopes': PartnerAccessScope.regular
                      .map((s) => s.rpcValue)
                      .toList(),
                  'status': 'active',
                  'expired': false,
                },
              ],
            }),
          ),
          sharedDaysProvider.overrideWith(
            (ref, query) async => _sharedDays(scopes: ['prayer']),
          ),
        ],
        child: Scaffold(
          body: PartnerFriendAccessLine(connection: _connection()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('আপনাকে সব দেখান'), findsOneWidget);
    expect(find.text('আপনি দেখান: সারাংশ'), findsOneWidget);
    await tester.tap(find.text('Karim-এর দিন দেখুন'));
    await tester.pumpAndSettle();
    expect(find.byType(SharedDayScreen), findsOneWidget);
    expect(find.text('হিসাবে নেই'), findsOneWidget);
  });

  group('access sheets', () {
    testWidgets('the parts sheet needs a part, then confirms', (tester) async {
      tester.view.physicalSize = const Size(1080, 3200);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      PartnerAccessChoice? result;
      await tester.pumpWidget(
        _app(
          child: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  result = await showPartnerAccessChoiceSheet(
                    context,
                    friendName: 'Karim',
                    flow: PartnerAccessFlow.send,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final next = find.byKey(const ValueKey('partner-access-next'));
      expect(tester.widget<FilledButton>(next).onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey('partner-access-select-all')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();

      expect(find.text('Send the request to Karim?'), findsOneWidget);
      final confirm = find.byKey(const ValueKey('partner-access-confirm'));
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.level, PartnerAccessLevel.full);
      expect(result!.regularScopes, PartnerAccessScope.regular.toSet());
      expect(result!.sharesMood, isFalse);
    });

    testWidgets('stop access asks, then sets the level to none', (
      tester,
    ) async {
      final controller = _RecordingController();
      await tester.pumpWidget(
        _app(
          overrides: [
            partnerSharingControllerProvider.overrideWith(() => controller),
            partnerAccessOverviewProvider.overrideWith(
              (ref) async => PartnerAccessOverview.fromJson({
                'given': [
                  {
                    'connection_id': 'conn_1',
                    'user_id': 'friend',
                    'level': 'full',
                    'scopes': ['prayer', 'dhikr'],
                    'status': 'active',
                    'expired': false,
                  },
                ],
                'received': <Object>[],
              }),
            ),
          ],
          child: Scaffold(body: FriendAccessSheet(connection: _connection())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sees 2 parts'), findsOneWidget);
      final stop = find.byKey(const ValueKey('partner-access-stop'));
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      expect(find.text("Stop Karim's access?"), findsOneWidget);

      await tester.tap(find.text('Stop access').last);
      await tester.pumpAndSettle();

      expect(controller.saved.single.$1, 'conn_1');
      expect(controller.saved.single.$2.level, PartnerAccessLevel.none);
    });
  });
}

Widget _app({
  required Widget child,
  List overrides = const [],
  AppThemePreset preset = AppThemePreset.iamLight,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    overrides: [...overrides],
    child: MaterialApp(
      theme: AppTheme.fromPreset(preset),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

String _date(DateTime date) => formatPartnerDate(date);

/// Today: Fajr in jamaat, Dhuhr excused, the rest not marked; shared from
/// today, so yesterday is locked.
SharedDays _sharedDays({required List<String> scopes}) {
  final today = DateTime.now();
  final yesterday = today.subtract(const Duration(days: 1));
  Map<String, dynamic> day(DateTime date) => {
    'date': _date(date),
    'locked': false,
    'prayers': [
      {
        'key': 'fajr',
        'fard': 'prayed',
        'punctuality': 'on_time',
        'jamaat': 'congregation',
      },
      {'key': 'dhuhr', 'fard': 'excused'},
    ],
    'dhikr': [
      {'id': 'd1', 'title': 'SubhanAllah', 'value': 33, 'target': 33},
      {'id': 'd2', 'title': 'Istighfar', 'value': 10, 'target': 100},
    ],
  };
  return SharedDays.fromJson({
    'owner_id': 'owner',
    'scopes': scopes,
    'share_from': _date(today),
    'days': [
      day(today),
      {'date': _date(yesterday), 'locked': true},
    ],
  });
}

PartnerConnection _connection() {
  final now = DateTime(2026, 12, 18);
  return PartnerConnection(
    id: 'conn_1',
    requesterId: 'me',
    receiverId: 'friend',
    partnerUserId: 'friend',
    partnerEmail: 'karim@example.com',
    partnerDisplayName: 'Karim',
    status: 'accepted',
    createdAt: now,
    acceptedAt: now,
    updatedAt: now,
    direction: PartnerConnectionDirection.accepted,
  );
}

class _RecordingController extends PartnerSharingController {
  final saved = <(String, PartnerAccessChoice)>[];

  @override
  PartnerSharingState build() => const PartnerSharingState();

  @override
  Future<void> loadStatus() async {}

  @override
  Future<bool> setAccess(
    String connectionId,
    PartnerAccessChoice choice,
  ) async {
    saved.add((connectionId, choice));
    return true;
  }
}
