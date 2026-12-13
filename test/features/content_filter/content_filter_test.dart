import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/theme_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/content_filter/data/content_filter_api.dart';
import 'package:islamic_amal_tracker_v2/src/features/content_filter/data/content_filter_selectors.dart';
import 'package:islamic_amal_tracker_v2/src/features/content_filter/domain/content_filter_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/content_filter/presentation/content_filter_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/content_filter/presentation/content_filter_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/mentor/domain/mentor.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApi implements ContentFilterApi {
  ContentFilterStatus current = const ContentFilterStatus();
  bool allowVpn = true;
  final calls = <String>[];

  @override
  Future<ContentFilterStatus> status() async => current;

  @override
  Future<ContentFilterStatus> setConfig(String config) async {
    calls.add('setConfig');
    return current;
  }

  @override
  Future<ContentFilterStatus> retry() async {
    calls.add('retry');
    return current;
  }

  @override
  Future<bool> prepareVpn() async {
    calls.add('prepareVpn');
    if (allowVpn) {
      current = const ContentFilterStatus(vpnPrepared: true);
    }
    return allowVpn;
  }

  @override
  Future<void> clear() async => calls.add('clear');

  @override
  Future<void> openPrivateDnsSettings() async => calls.add('privateDns');

  @override
  Future<void> openVpnSettings() async => calls.add('vpnSettings');

  @override
  Future<void> openAccessibilitySettings() async => calls.add('a11y');
}

SettingsRepository _settings(AppDatabase database) => SettingsRepository(
  database: database,
  outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
  deviceIdService: SyncDeviceIdService(
    SyncMetadataDao(database),
    localStore: MemorySyncDeviceIdLocalStore(),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  AppDatabase database,
  _FakeApi api,
) async {
  // Tall enough that the whole page is built (the list is lazy).
  tester.view.physicalSize = const Size(1080, 8000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        settingsRepositoryProvider.overrideWithValue(_settings(database)),
        contentFilterApiProvider.overrideWithValue(api),
      ],
      child: MaterialApp(
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ContentFilterScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _dispose(WidgetTester tester, AppDatabase database) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 1));
  await database.close();
}

Future<ContentFilterSettings> _saved(AppDatabase database) async =>
    ContentFilterSettings.decode(
      await _settings(database).getSettingValue(contentFilterSettingKey),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('settings', () {
    test('defaults, round trip and bad input', () {
      const d = ContentFilterSettings();
      expect(d.on, isFalse);
      expect(d.safeSearch, isTrue);
      expect(d.youtube, YoutubeRestriction.moderate);
      expect(d.shorts, ShortsMode.off);
      expect(d.anyOn, isFalse);

      final s = d.copyWith(
        on: true,
        youtube: YoutubeRestriction.strict,
        shorts: ShortsMode.limit,
        shortsMinutes: 20,
        keywords: true,
        difficulty: StrictDifficulty.hard,
      );
      final back = ContentFilterSettings.decode(s.encode());
      expect(back.on, isTrue);
      expect(back.youtube, YoutubeRestriction.strict);
      expect(back.shorts, ShortsMode.limit);
      expect(back.shortsMinutes, 20);
      expect(back.keywords, isTrue);
      expect(back.difficulty, StrictDifficulty.hard);
      expect(back.needsAccessibility, isTrue);

      expect(ContentFilterSettings.decode(null).on, isFalse);
      expect(ContentFilterSettings.decode('nope').on, isFalse);
      expect(
        ContentFilterSettings.decode('{"shortsMinutes": 9999}').shortsMinutes,
        shortsMaxMinutes,
      );
    });

    test('weakening is any part turned down', () {
      const s = ContentFilterSettings(
        on: true,
        youtube: YoutubeRestriction.moderate,
        shorts: ShortsMode.limit,
        shortsMinutes: 15,
        difficulty: StrictDifficulty.hard,
      );
      expect(s.isWeakenedBy(s.copyWith(on: false)), isTrue);
      expect(s.isWeakenedBy(s.copyWith(safeSearch: false)), isTrue);
      expect(
        s.isWeakenedBy(s.copyWith(youtube: YoutubeRestriction.off)),
        isTrue,
      );
      expect(s.isWeakenedBy(s.copyWith(shorts: ShortsMode.off)), isTrue);
      expect(s.isWeakenedBy(s.copyWith(shortsMinutes: 30)), isTrue);
      expect(
        s.isWeakenedBy(s.copyWith(difficulty: StrictDifficulty.medium)),
        isTrue,
      );
      // Making it stronger never waits.
      expect(
        s.isWeakenedBy(s.copyWith(youtube: YoutubeRestriction.strict)),
        isFalse,
      );
      expect(s.isWeakenedBy(s.copyWith(shorts: ShortsMode.block)), isFalse);
      expect(s.isWeakenedBy(s.copyWith(shortsMinutes: 10)), isFalse);
      expect(s.isWeakenedBy(s.copyWith(keywords: true)), isFalse);
    });

    test('private DNS kinds', () {
      expect(privateDnsKind('off', null), PrivateDnsKind.off);
      expect(privateDnsKind('opportunistic', null), PrivateDnsKind.automatic);
      expect(
        privateDnsKind('hostname', 'Family.Cloudflare-DNS.com '),
        PrivateDnsKind.family,
      );
      expect(privateDnsKind('hostname', 'dns.google'), PrivateDnsKind.other);
      expect(privateDnsKind(null, null), PrivateDnsKind.unknown);
    });
  });

  test('status reads the native map', () {
    final s = ContentFilterStatus.fromMap(const {
      'dnsOn': true,
      'vpnPrepared': true,
      'vpnRunning': false,
      'revokedAt': 1700000000000,
      'otherVpn': true,
      'accessibility': true,
      'privateDnsMode': 'hostname',
      'privateDnsHost': 'family.cloudflare-dns.com',
      'blockedToday': 4,
      'shortsMinutesToday': 12,
    });
    expect(s.dnsStopped, isTrue);
    expect(s.otherVpn, isTrue);
    expect(s.revokedAt, isNotNull);
    expect(s.privateDns, PrivateDnsKind.family);
    expect(s.blockedToday, 4);
    expect(s.shortsMinutesToday, 12);
    expect(ContentFilterStatus.fromMap(null).vpnRunning, isFalse);
  });

  test('selectors keep only ids of their own package', () {
    final list = parseShortsSelectors([
      {
        'package_name': 'com.facebook.katana',
        'view_id': 'com.facebook.katana:id/reels',
      },
      {'package': 'com.instagram.android', 'viewId': 'com.other:id/x'},
      {'package': '', 'viewId': ''},
      'junk',
    ]);
    expect(list, [
      const ShortsSelector('com.facebook.katana', 'com.facebook.katana:id/reels'),
    ]);
    expect(parseShortsSelectors(null), isEmpty);
  });

  test('the plan for the phone', () {
    final l10n = AppLocalizationsEn();
    const settings = ContentFilterSettings(
      on: true,
      shorts: ShortsMode.block,
      difficulty: StrictDifficulty.hard,
    );
    final json =
        jsonDecode(
              contentFilterConfigJson(
                settings,
                hard: true,
                selectors: const [ShortsSelector('a.b', 'a.b:id/c')],
                l10n: l10n,
              ),
            )
            as Map<String, dynamic>;
    expect(json['on'], isTrue);
    expect(json['safeSearch'], isTrue);
    expect(json['youtube'], 'moderate');
    expect(json['shorts'], 'block');
    expect(json['guard'], isTrue);
    expect(json['selectors'], [
      {'package': 'a.b', 'viewId': 'a.b:id/c'},
    ]);
    final labels = json['labels'] as Map<String, dynamic>;
    expect(labels['notificationTitle'], l10n.contentFilterNotificationTitle);
    expect(labels['keywordBlocked'], l10n.contentFilterKeywordToast);

    // No guard without hard mode, or with nothing on.
    final soft = jsonDecode(
      contentFilterConfigJson(
        settings,
        hard: false,
        selectors: const [],
        l10n: l10n,
      ),
    );
    expect(soft['guard'], isFalse);
    final off = jsonDecode(
      contentFilterConfigJson(
        const ContentFilterSettings(),
        hard: true,
        selectors: const [],
        l10n: l10n,
      ),
    );
    expect(off['guard'], isFalse);
  });

  group('mentor', () {
    MentorDaySummary day(int d, Map<String, Object> locks) =>
        MentorDaySummary.fromPayload(DateTime(2026, 12, d), {'locks': locks});

    test('summary reads the filter part', () {
      final s = day(13, {'filter': true, 'filterRunning': false, 'blocked': 3});
      expect(s.filterOn, isTrue);
      expect(s.filterRunning, isFalse);
      expect(s.filterBlocked, 3);
      expect(day(13, {'on': 1}).filterOn, isNull);
    });

    bool alerted(List<MentorDaySummary> days) =>
        mentorAlerts(days, DateTime(2026, 12, 13))
            .any((a) => a.kind == MentorAlertKind.filterOff);

    test('filter turned off or stopped raises an alert', () {
      expect(
        alerted([
          day(12, {'filter': true}),
          day(13, {'filter': false}),
        ]),
        isTrue,
      );
      expect(
        alerted([
          day(13, {'filter': true, 'filterRunning': false}),
        ]),
        isTrue,
      );
      expect(
        alerted([
          day(12, {'filter': true}),
          day(13, {'filter': true, 'filterRunning': true}),
        ]),
        isFalse,
      );
      // Never on: nothing to say.
      expect(
        alerted([
          day(12, {'filter': false}),
          day(13, {'filter': false}),
        ]),
        isFalse,
      );
    });
  });

  group('screen', () {
    testWidgets('turning the filter on asks first, then saves', (
      tester,
    ) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final api = _FakeApi();
      try {
        await _pump(tester, database, api);
        expect(find.text('Block adult sites'), findsOneWidget);
        expect(find.text('Extra layer: Private DNS'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('content-filter-dns')));
        await tester.pumpAndSettle();
        expect(find.text('About the VPN'), findsOneWidget);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(api.calls, isEmpty);
        expect((await _saved(database)).on, isFalse);

        await tester.tap(find.byKey(const ValueKey('content-filter-dns')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('content-filter-agree')));
        await tester.pumpAndSettle();
        expect(api.calls, ['prepareVpn']);
        expect((await _saved(database)).on, isTrue);
        expect(find.text('Status'), findsOneWidget);
      } finally {
        await _dispose(tester, database);
      }
    });

    testWidgets('a refused VPN leaves the filter off', (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final api = _FakeApi()..allowVpn = false;
      try {
        await _pump(tester, database, api);
        await tester.tap(find.byKey(const ValueKey('content-filter-dns')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('content-filter-agree')));
        await tester.pumpAndSettle();
        expect((await _saved(database)).on, isFalse);
        expect(
          find.text('The VPN was not allowed, so the filter stays off.'),
          findsOneWidget,
        );
      } finally {
        await _dispose(tester, database);
      }
    });

    testWidgets('short videos save and ask for accessibility', (tester) async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final api = _FakeApi();
      try {
        await _pump(tester, database, api);
        final block = find.byKey(const ValueKey('content-filter-shorts-block'));
        await tester.tap(block);
        await tester.pumpAndSettle();
        expect((await _saved(database)).shorts, ShortsMode.block);
        expect(find.text('Accessibility for the content filter'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('content-filter-agree')));
        await tester.pumpAndSettle();
        expect(api.calls, ['a11y']);
      } finally {
        await _dispose(tester, database);
      }
    });
  });
}
