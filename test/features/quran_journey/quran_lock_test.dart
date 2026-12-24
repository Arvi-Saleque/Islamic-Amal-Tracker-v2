import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_tokens.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/lock/quran_lock_bridge.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/lock/quran_lock_flutter_app.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/lock/quran_lock_listen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/lock/quran_lock_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/lock/quran_lock_snapshot_builder.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/presentation/quran_journey_lab_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../quran/quran_audio_fakes.dart';
import '../quran/quran_fixture.dart';

/// Daily Quran Journey J0: the lock-screen snapshot, its events, the
/// bridge and "listen" on the one shared player.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final tokens = AppTheme.fromPreset(
    AppThemePreset.iamLight,
  ).extension<AppThemeTokens>()!;

  QuranLockSnapshot build({
    QuranRef start = const QuranRef(1, 2),
    QuranRef? end,
    int count = quranLockSnapshotAyahs,
    bool bangla = true,
  }) => buildQuranLockSnapshot(
    data: fixtureQuran(),
    start: start,
    end: end,
    count: count,
    fontFamily: 'Hafs',
    arabicSize: 30,
    translationSize: 17,
    palette: quranLockPaletteFrom(tokens),
    bangla: bangla,
    ownerId: 'user-1',
    targetSeconds: 180,
    doneSecondsToday: 40,
    dayKey: '2026-12-24',
    now: DateTime(2026, 12, 24, 6),
  );

  group('snapshot', () {
    test('stops at the end of the Quran, never wraps', () {
      final s = build(start: const QuranRef(3, 1));
      expect(s.ayahs.map((a) => a.ref), [
        const QuranRef(3, 1),
        const QuranRef(3, 2),
      ]);
    });

    test('stops at the given end and at the count', () {
      final s = build(end: const QuranRef(2, 2));
      expect(s.ayahs.first.ref, const QuranRef(1, 2));
      expect(s.ayahs.last.ref, const QuranRef(2, 2));
      expect(build(count: 3).ayahs.length, 3);
    });

    test('palette comes only from the theme', () {
      final p = build().palette;
      expect(p.background, tokens.pageBackground.toARGB32());
      expect(p.accent, tokens.primaryAccent.toARGB32());
      expect(p.text, tokens.textPrimary.toARGB32());
    });

    test('round trip through JSON', () {
      final s = build();
      final back = QuranLockSnapshot.decode(s.encode())!;
      expect(back.ownerId, 'user-1');
      expect(back.dayKey, '2026-12-24');
      expect(back.targetSeconds, 180);
      expect(back.doneSecondsToday, 40);
      expect(back.ayahs.map((a) => a.ref), s.ayahs.map((a) => a.ref));
      expect(back.ayahs.first.arabic, s.ayahs.first.arabic);
      expect(back.fontAsset, 'assets/fonts/Arabic/hafs.18.ttf');
      expect(back.bangla, isTrue);
      expect(back.palette.accent, s.palette.accent);
    });

    test('another version or broken JSON is refused', () {
      final json = jsonDecode(build().encode()) as Map<String, Object?>;
      expect(QuranLockSnapshot.decode(jsonEncode({...json, 'v': 99})), isNull);
      expect(QuranLockSnapshot.decode('{'), isNull);
      expect(QuranLockSnapshot.decode(null), isNull);
    });

    test('translation shown plain', () {
      expect(
        quranLockPlainTranslation('সকল প্রশংসা[১] <b>আল্লাহর</b>'),
        'সকল প্রশংসা আল্লাহর',
      );
      expect(quranLockPlainTranslation('  '), isNull);
    });

    test('new labels survive the JSON, clock in the language', () {
      final bn = QuranLockLabels.forLanguage(bangla: true);
      final back = QuranLockLabels.fromJson(bn.toJson());
      expect(back.pauseListening, 'শোনা থামান');
      expect(back.later, '১০ মিনিট পরে');
      expect(back.tapToRead, bn.tapToRead);
      expect(bn.clock(125), '২:০৫');
      expect(QuranLockLabels.forLanguage(bangla: false).clock(9), '0:09');
    });

    test('labels in the app language, digits too', () {
      final bn = QuranLockLabels.forLanguage(bangla: true);
      expect(bn.number(25), '২৫');
      expect(QuranLockLabels.forLanguage(bangla: false).number(25), '25');
    });
  });

  group('events', () {
    test('lines that do not read are dropped', () {
      final raw = [
        jsonEncode({
          'kind': 'readSeconds',
          'at': 1000,
          'seconds': 42,
          's': 2,
          'a': 255,
        }),
        'garbage',
        jsonEncode({
          'kind': 'opened',
          'at': 2000,
          'millis': 180,
          'variant': 'native',
        }),
        jsonEncode({'kind': 'something-new', 'at': 3000}),
      ].join('\n');
      final events = QuranLockEvent.parseLines(raw);
      expect(events.map((e) => e.kind), [
        QuranLockEventKind.readSeconds,
        QuranLockEventKind.opened,
        QuranLockEventKind.unknown,
      ]);
      expect(events.first.seconds, 42);
      expect(events.first.ref, const QuranRef(2, 255));
      expect(events[1].millis, 180);
    });
  });

  group('bridge', () {
    const name = QuranLockBridge.quranLockChannelName;
    const channel = MethodChannel(name);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('does nothing off Android', () async {
      final b = QuranLockBridge(isAndroid: false);
      expect(b.available, isFalse);
      expect(await b.setSnapshot(build()), isFalse);
      expect(await b.status(), isNull);
      expect(await b.drainEvents(), isEmpty);
    });

    test('hands the snapshot over and reads events', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'setSnapshot' => true,
          'drainEvents' => jsonEncode({'kind': 'closed', 'at': 5}),
          'status' => {'sdk': 34, 'canUseFullScreenIntent': false},
          _ => null,
        };
      });
      final b = QuranLockBridge(isAndroid: true);
      expect(await b.setSnapshot(build()), isTrue);
      final sent = (calls.single.arguments as Map)['json'] as String;
      expect(QuranLockSnapshot.decode(sent), isNotNull);
      expect((await b.drainEvents()).single.kind, QuranLockEventKind.closed);
      final status = (await b.status())!;
      expect(status.sdk, 34);
      expect(status.canUseFullScreenIntent, isFalse);
    });

    test('a listen press that started the app comes back on attach', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'attach') {
          return {'s': 2, 'a': 3, 'es': 3, 'ea': 2, 'bn': false};
        }
        return null;
      });
      final pending = await QuranLockBridge(
        isAndroid: true,
      ).attach((_, _, _) async {});
      expect(pending!.ref, const QuranRef(2, 3));
      expect(pending.end, const QuranRef(3, 2));
      expect(pending.bangla, isFalse);
    });

    test('open and pause from the reader reach the app', () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'takePendingOpen') return {'s': 18, 'a': 10};
        return null;
      });
      QuranRef? opened;
      var toggled = 0;
      final b = QuranLockBridge(isAndroid: true);
      await b.attach(
        (_, _, _) async {},
        onOpen: (r) => opened = r,
        onToggle: () async => toggled++,
      );
      expect(await b.takePendingOpen(), const QuranRef(18, 10));
      Future<void> fromAndroid(String method, [Object? args]) =>
          messenger.handlePlatformMessage(
            name,
            const StandardMethodCodec().encodeMethodCall(
              MethodCall(method, args),
            ),
            (_) {},
          );
      await fromAndroid('open', {'s': 2, 'a': 255});
      expect(opened, const QuranRef(2, 255));
      await fromAndroid('audioToggle');
      expect(toggled, 1);

      await b.reportAudio(
        active: true,
        playing: true,
        ref: const QuranRef(67, 2),
      );
      final state = calls.lastWhere((c) => c.method == 'audioState');
      expect(state.arguments, {
        'active': true,
        'playing': true,
        's': 67,
        'a': 2,
      });
      await b.reportAudio(active: false, playing: false);
      expect(calls.last.arguments, {'active': false, 'playing': false});
    });

    test('a missing Android side is not an error', () async {
      final b = QuranLockBridge(isAndroid: true);
      expect(await b.openReader(QuranLockVariant.native), isFalse);
    });
  });

  group('listen', () {
    test('plays from the ayah on the one shared player', () async {
      SharedPreferences.setMockInitialValues({});
      final engine = FakeEngine();
      final host = FakeHost(engine);
      final container = ProviderContainer(
        overrides: [
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          noAudioFiles,
        ],
      );
      addTearDown(container.dispose);
      await startQuranLockListen(
        container,
        const QuranRef(67, 3),
        null,
        bangla: true,
      );
      expect(host.obtained, 1);
      final state = host.current!.value;
      expect(state.plan!.range!.start, const QuranRef(67, 3));
      expect(state.plan!.range!.end, const QuranRef(67, 30));
      // Twice: still one player.
      await startQuranLockListen(
        container,
        const QuranRef(1, 1),
        const QuranRef(1, 7),
        bangla: false,
      );
      expect(host.current!.value.plan!.range!.end, const QuranRef(1, 7));
      expect(engine.loads, hasLength(2));
    });
  });

  test('the reader is told what its recitation does', () async {
    SharedPreferences.setMockInitialValues({});
    const channel = MethodChannel(QuranLockBridge.quranLockChannelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final states = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'audioState') {
        states.add(call.arguments as Map<Object?, Object?>);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final engine = FakeEngine();
    final host = FakeHost(engine);
    final container = ProviderContainer(
      overrides: [
        quranDataProvider.overrideWith((ref) async => quran),
        quranAudioHostProvider.overrideWithValue(host),
        noAudioFiles,
      ],
    );
    addTearDown(container.dispose);
    await startQuranLockListen(
      container,
      const QuranRef(67, 3),
      null,
      bangla: true,
      bridge: QuranLockBridge(isAndroid: true),
    );
    await Future<void>.delayed(Duration.zero);
    expect(states, isNotEmpty);
    expect(states.last['active'], isTrue);

    // Something else on the player: the reader no longer owns it.
    await host.current!.start(plan(1, 1, 1, 7));
    await Future<void>.delayed(Duration.zero);
    expect(states.last['active'], isFalse);
  });

  testWidgets('Flutter reader: shows the snapshot, moves, records, closes', (
    tester,
  ) async {
    const ui = MethodChannel('iam/quran_lock_ui');
    final calls = <MethodCall>[];
    final snap = build();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(ui, (
      call,
    ) async {
      calls.add(call);
      return call.method == 'getSnapshot' ? snap.encode() : null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        ui,
        null,
      ),
    );
    await tester.pumpWidget(const QuranLockFlutterApp(channel: ui));
    await tester.pump();
    await tester.pump();
    expect(find.text(snap.ayahs.first.arabic), findsOneWidget);
    expect(find.text(snap.labels.start), findsOneWidget);
    // 180 s target, 40 done: ৩ minutes left.
    expect(find.textContaining('৩'), findsWidgets);
    expect(calls.map((c) => c.method), contains('firstFrame'));

    await tester.tap(find.byTooltip(snap.labels.next));
    await tester.pump();
    expect(find.text(snap.ayahs[1].arabic), findsOneWidget);
    final position = calls.lastWhere((c) => c.method == 'record');
    expect(
      jsonDecode((position.arguments as Map)['json'] as String),
      containsPair('kind', 'position'),
    );

    await tester.tap(find.byTooltip(snap.labels.close));
    await tester.pump();
    expect(calls.last.method, 'close');
  });

  testWidgets('Flutter reader without a snapshot says to open the app', (
    tester,
  ) async {
    const ui = MethodChannel('iam/quran_lock_ui_none');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      ui,
      (call) async => null,
    );
    await tester.pumpWidget(const QuranLockFlutterApp(channel: ui));
    await tester.pump();
    expect(find.textContaining('Open the app once'), findsOneWidget);
  });

  test('lab start field reads "2:255", "67" and Bangla digits', () {
    expect(quranJourneyParseRef('2:255'), const QuranRef(2, 255));
    expect(quranJourneyParseRef('৬৭'), const QuranRef(67, 1));
    expect(quranJourneyParseRef('115'), isNull);
    expect(quranJourneyParseRef('x'), isNull);
  });
}
