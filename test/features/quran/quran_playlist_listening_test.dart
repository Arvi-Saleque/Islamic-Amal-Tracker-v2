import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_resume.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist_sources.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 05 (docs/notes/quran-playlist.md): each playlist's own
/// listening settings, used by themselves when it plays, and starting
/// where it stopped.
void main() {
  final at = DateTime.utc(2026, 12, 23);
  var ids = 0;

  QuranPlaylistEntry surah(int s) =>
      QuranPlaylistEntry.surah(id: 'e${++ids}', surah: s, addedAt: at);
  QuranPlaylistEntry ayah(int s, int a) => QuranPlaylistEntry.ayah(
    id: 'e${++ids}',
    ayah: QuranRef(s, a),
    addedAt: at,
  );
  QuranPlaylistEntry range(int s1, int a1, int s2, int a2) =>
      QuranPlaylistEntry.range(
        id: 'e${++ids}',
        range: QuranRange(QuranRef(s1, a1), QuranRef(s2, a2)),
        addedAt: at,
      );
  QuranPlaylist playlist(
    List<QuranPlaylistEntry> entries, {
    String id = 'p1',
    QuranPlaylistListening? listening,
  }) => QuranPlaylist(
    id: id,
    name: 'মুখস্থ অনুশীলন',
    entries: entries,
    listening: listening,
    createdAt: at,
    updatedAt: at,
  );

  setUp(() => ids = 0);

  group('the settings', () {
    test('saved and read back; broken or unknown values are dropped', () {
      const l = QuranPlaylistListening(
        ayahPlays: 5,
        gap: QuranGapMode.adaptive,
        playlistPlays: 0,
        speed: 0.85,
        start: QuranPlaylistStart.lastPlace,
      );
      final p = playlist([surah(112)], listening: l);
      final back = QuranPlaylist.fromMap(jsonDecode(jsonEncode(p.toJson())));
      expect(back!.listening, l);
      // Without settings nothing is written.
      expect(playlist([surah(112)]).toJson().containsKey('listen'), isFalse);
      for (final bad in [
        {'ap': 4, 'g': 'off', 'pp': 1, 'st': 'start'}, // 4 not offered
        {'ap': 1, 'g': 'nope', 'pp': 1, 'st': 'start'},
        {'ap': 1, 'g': 'off', 'pp': 1, 'sp': 3.0, 'st': 'start'},
        'x',
      ]) {
        final json = {...p.toJson(), 'listen': bad};
        final read = QuranPlaylist.fromMap(json);
        expect(read!.listening, isNull, reason: '$bad');
        expect(read.entries, hasLength(1));
      }
      // Where it starts is no longer a setting (2026-12-24): an old or
      // missing value still reads.
      for (final st in ['tomorrow', null]) {
        final json = {
          ...p.toJson(),
          'listen': {'ap': 2, 'g': 'off', 'pp': 1, 'st': ?st},
        };
        expect(QuranPlaylist.fromMap(json)!.listening!.ayahPlays, 2);
      }
    });

    test('the store sets, keeps, copies and removes them', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final settings = SettingsRepository(
        database: database,
        outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
        deviceIdService: SyncDeviceIdService(
          SyncMetadataDao(database),
          localStore: MemorySyncDeviceIdLocalStore(),
        ),
      );
      final store = QuranPlaylistStore(settings, data: () async => quran);
      final p = await store.createPlaylist('সকালের আমল');
      const l = QuranPlaylistListening(ayahPlays: 2, playlistPlays: 3);
      await store.setListening(p.id, l);
      // Other changes keep them.
      await store.renamePlaylist(p.id, 'সকাল');
      await store.addSurah(p.id, 112);
      await store.setPlaylistAudio(
        p.id,
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
      );
      expect((await store.getPlaylist(p.id))!.listening, l);
      // A copy gets them too, apart from the original.
      final copy = await store.duplicatePlaylist(p.id);
      expect(copy.listening, l);
      await store.setListening(copy.id, null);
      expect((await store.getPlaylist(copy.id))!.listening, isNull);
      expect((await store.getPlaylist(p.id))!.listening, l);
      // Values not offered are refused.
      await expectLater(
        store.setListening(p.id, const QuranPlaylistListening(ayahPlays: 7)),
        throwsA(
          isA<QuranPlaylistException>().having(
            (e) => e.error,
            'error',
            QuranPlaylistError.invalidSettings,
          ),
        ),
      );
      // After a restart they are still there.
      final again = QuranPlaylistStore(settings, data: () async => quran);
      expect((await again.getPlaylist(p.id))!.listening, l);
    });

    test('the plan carries them; a collection played directly does not', () {
      const l = QuranPlaylistListening(ayahPlays: 5, gap: QuranGapMode.s3);
      final p = playlist([surah(112)], listening: l);
      final plan = planQuranPlaylist(
        data: quran,
        playlist: p,
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
      );
      expect(plan.queue!.options!.ayahPlays, 5);
      expect(plan.queue!.options!.gap, QuranGapMode.s3);
      expect(plan.queue!.ownSpeed, isFalse);
      final none = planQuranPlaylist(
        data: quran,
        playlist: playlist([surah(112)]),
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
      );
      expect(none.queue!.options, isNull);
      final passing = planQuranPlaylist(
        data: quran,
        playlist: quranTransientPlaylist(
          'c1',
          quranPlaylistPick(
            const [QuranRef(2, 255)],
            inSource: {const QuranRef(2, 255)},
            data: quran,
          ),
        ).copyWith(listening: l),
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
        source: QuranAudioQueueSource.collection,
      );
      expect(passing.queue!.options, isNull);
    });
  });

  group('playing with them', () {
    late FakeEngine engine;
    late FakeHost host;
    late SharedPreferences prefs;
    late QuranPlaylistResumeStore points;
    late QuranPlaylistResumeSaver saver;
    late QuranPlaylistPlayer player;
    String? account = 'user:a';
    const labels = QuranAudioLabels(bangla: true);

    setUp(() async {
      account = 'user:a';
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      engine = FakeEngine();
      host = FakeHost(engine);
      points = QuranPlaylistResumeStore(() async => prefs);
      saver = QuranPlaylistResumeSaver(points, every: Duration.zero);
      player = QuranPlaylistPlayer(
        host: host,
        data: () async => quran,
        usualChoice: () async => const QuranAudioChoice(),
        resume: saver,
        accountKey: () => account,
      );
    });

    tearDown(() => saver.dispose());

    QuranAudioController c() => host.current!;
    QuranAudioState st() => c().value;
    String now() {
      final clip = st().clip!;
      return clip.isBismillah ? 'b${clip.ref.surah}' : '${clip.ref}';
    }

    Future<String> finish() async {
      engine.complete();
      await pumpEventQueue();
      return st().status == QuranAudioStatus.ended ? 'end' : now();
    }

    Future<List<String>> playAll({int max = 80}) async {
      final heard = <String>[now()];
      for (var i = 0; i < max; i++) {
        final next = await finish();
        if (st().inGap) continue;
        if (next == 'end') break;
        heard.add(next);
      }
      return heard;
    }

    test('each ayah 3 times with a pause, by itself on Play', () async {
      final p = playlist(
        [ayah(2, 255), range(2, 285, 2, 286)],
        listening: const QuranPlaylistListening(
          ayahPlays: 3,
          gap: QuranGapMode.adaptive,
        ),
      );
      expect(await player.play(p, labels), isNull);
      expect(st().options.ayahPlays, 3);
      expect(st().options.gap, QuranGapMode.adaptive);
      expect(await playAll(), [
        '2:255', '2:255', '2:255', //
        '2:285', '2:285', '2:285', //
        '2:286', '2:286', '2:286',
      ]);
      expect(st().status, QuranAudioStatus.ended);
    });

    test('the whole playlist twice, then it stops', () async {
      final p = playlist(
        [ayah(2, 255), ayah(112, 1)],
        listening: const QuranPlaylistListening(ayahPlays: 2, playlistPlays: 2),
      );
      await player.play(p, labels);
      expect(await playAll(), [
        '2:255', '2:255', 'b112', '112:1', '112:1', //
        '2:255', '2:255', 'b112', '112:1', '112:1',
      ]);
      expect(st().rangeCycle, 2);
      expect(st().status, QuranAudioStatus.ended);
    });

    test('playlist repeats also work without ayah repeats', () async {
      final p = playlist([
        ayah(2, 255),
        ayah(2, 256),
      ], listening: const QuranPlaylistListening(playlistPlays: 3));
      await player.play(p, labels);
      for (var pass = 1; pass <= 3; pass++) {
        expect(st().rangeCycle, pass);
        engine.index.add(1);
        engine.complete();
        await pumpEventQueue();
      }
      expect(st().status, QuranAudioStatus.ended);
      // Without settings a playlist still plays once (Phase 02).
      await c().setOptions(const QuranPlaybackOptions(rangePlays: 3));
      await player.play(playlist([ayah(2, 255), ayah(2, 256)]), labels);
      engine.index.add(1);
      engine.complete();
      await pumpEventQueue();
      expect(st().status, QuranAudioStatus.ended);
    });

    test('the listener\'s own options come back after it', () async {
      // The listener's own: ×2 range, 1.25x.
      await player.play(playlist([ayah(2, 255)]), labels);
      const mine = QuranPlaybackOptions(rangePlays: 2, speed: 1.25);
      await c().setOptions(mine);
      final p = playlist(
        [ayah(2, 255)],
        id: 'p2',
        listening: const QuranPlaylistListening(ayahPlays: 5),
      );
      await player.play(p, labels);
      // Its own repeats, the listener's speed (it has none of its own).
      expect(st().options.ayahPlays, 5);
      expect(st().options.rangePlays, 1);
      expect(st().options.speed, 1.25);
      // A change while it plays is for this session only.
      await c().setOptions(st().options.copyWith(ayahPlays: 10));
      // Something else starts: the listener's options are back.
      await c().start(range2(2, 30, 2, 31));
      expect(st().options, mine);
      expect(engine.speed, 1.25);
    });

    test('its own speed; stopping gives the listener\'s back', () async {
      await player.play(playlist([ayah(2, 255)]), labels);
      await c().setOptions(const QuranPlaybackOptions(speed: 1.0));
      final p = playlist([
        ayah(2, 255),
      ], listening: const QuranPlaylistListening(speed: 0.75));
      await player.play(p, labels);
      expect(st().options.speed, 0.75);
      expect(engine.speed, 0.75);
      await c().stop();
      expect(st().options, const QuranPlaybackOptions());
      expect(engine.speed, 1.0);
      // Two playlists with settings one after the other: the listener's
      // options are kept from before the first.
      await c().setOptions(const QuranPlaybackOptions(speed: 1.15));
      await player.play(p, labels);
      await player.play(
        playlist(
          [ayah(2, 255)],
          id: 'p3',
          listening: const QuranPlaylistListening(ayahPlays: 2),
        ),
        labels,
      );
      await c().start(range2(2, 30, 2, 31));
      expect(st().options, const QuranPlaybackOptions(speed: 1.15));
    });

    test('another reciter keeps the settings and the pass', () async {
      final p = playlist(
        [ayah(2, 255), ayah(2, 256)],
        listening: const QuranPlaylistListening(
          ayahPlays: 2,
          playlistPlays: 2,
          speed: 0.85,
        ),
      );
      await player.play(p, labels);
      expect(
        await player.changeRecording('husary', QuranAudioQuality.kbps128),
        isTrue,
      );
      expect(st().plan!.reciterId, 'husary');
      expect(st().plan!.queue!.options, isNotNull);
      expect(st().options.ayahPlays, 2);
      expect(st().options.speed, 0.85);
      expect((await playAll()).length, 8);
    });

    group('where it stopped', () {
      const daily = QuranPlaylistListening(start: QuranPlaylistStart.lastPlace);

      Future<void> stopAt(int clip, Duration position) async {
        engine.index.add(clip);
        engine.positions.add(position);
        await pumpEventQueue();
        await saver.idle;
      }

      test('starts there the next time, at the same second', () async {
        final p = playlist([surah(67), ayah(2, 255)], listening: daily);
        await player.play(p, labels);
        await stopAt(12, const Duration(seconds: 7));
        final point = await points.pointOf('p1', 'user:a');
        expect(point!.ayah, const QuranRef(67, 12));
        expect(point.entryIndex, 0);
        await c().stop();
        await player.play(p, labels);
        expect(engine.loads.last.at, 12);
        expect(engine.loads.last.pos, const Duration(seconds: 7));
      });

      test('played to its end: from the start again', () async {
        final p = playlist([ayah(2, 255), ayah(2, 256)], listening: daily);
        await player.play(p, labels);
        engine.index.add(1);
        engine.complete();
        await pumpEventQueue();
        await saver.idle;
        expect((await points.pointOf('p1', 'user:a'))!.finished, isTrue);
        await player.play(p, labels);
        expect(engine.loads.last.at, 0);
      });

      test('"from the start" ignores it; a chosen entry wins', () async {
        final p = playlist([surah(67), ayah(2, 255)], listening: daily);
        await player.play(p, labels);
        await stopAt(12, const Duration(seconds: 3));
        await player.play(p, labels, fromStart: true);
        expect(engine.loads.last.at, 0);
        await player.play(p, labels, entryIndex: 1);
        expect(engine.loads.last.at, 31);
      });

      test('always where it stopped, with or without settings', () async {
        // The old "from the start" setting and no settings at all.
        for (final l in [
          daily.copyWith(start: QuranPlaylistStart.beginning),
          null,
        ]) {
          final p = playlist([surah(67), ayah(2, 255)], listening: l);
          await player.play(p, labels);
          await stopAt(9, const Duration(seconds: 2));
          await c().stop();
          await player.play(p, labels);
          expect(engine.loads.last.at, 9, reason: '$l');
          await c().stop();
        }
      });

      test('edited since: same entry by id, or what stands there', () async {
        final mulk = surah(67);
        final kursi = ayah(2, 255);
        final ikhlas = surah(112);
        var p = playlist([mulk, kursi, ikhlas], listening: daily);
        await player.play(p, labels);
        await stopAt(31, const Duration(seconds: 4)); // 2:255
        // An entry put before it: still 2:255, by its id.
        p = p.copyWith(entries: [ayah(1, 1), mulk, kursi, ikhlas]);
        await player.play(p, labels);
        expect(st().clip!.ref, const QuranRef(2, 255));
        expect(engine.loads.last.pos, const Duration(seconds: 4));
        await stopAt(st().index, const Duration(seconds: 2));
        // That entry removed: what now stands in its place (Ikhlas).
        p = p.copyWith(entries: [ayah(1, 1), mulk, ikhlas]);
        await player.play(p, labels);
        expect(quranPlaylistProgress(st())!.entry.id, ikhlas.id);
        expect(engine.loads.last.pos, Duration.zero);
      });

      test('another recording keeps the ayah, not the second', () async {
        var p = playlist([surah(67)], listening: daily);
        await player.play(p, labels);
        await stopAt(5, const Duration(seconds: 9));
        p = QuranPlaylist(
          id: p.id,
          name: p.name,
          entries: p.entries,
          reciterId: 'husary',
          quality: QuranAudioQuality.kbps128,
          listening: daily,
          createdAt: at,
          updatedAt: at,
        );
        await player.play(p, labels);
        expect(st().clip!.ref, const QuranRef(67, 5));
        expect(engine.loads.last.pos, Duration.zero);
      });

      test('kept per account and per playlist', () async {
        final p = playlist([surah(67)], listening: daily);
        await player.play(p, labels);
        await stopAt(8, Duration.zero);
        account = 'user:b';
        await player.play(p, labels);
        expect(engine.loads.last.at, 0);
        await player.play(
          playlist([surah(67)], id: 'other', listening: daily),
          labels,
        );
        expect(engine.loads.last.at, 0);
        account = 'user:a';
        await player.play(p, labels);
        expect(engine.loads.last.at, 8);
      });

      test('a collection played directly leaves nothing', () async {
        final pick = quranPlaylistPick(
          const [QuranRef(2, 255), QuranRef(13, 28)],
          inSource: {const QuranRef(2, 255), const QuranRef(13, 28)},
          data: quran,
        );
        await player.play(
          quranTransientPlaylist('c1', pick),
          labels,
          source: QuranAudioQueueSource.collection,
        );
        await stopAt(1, Duration.zero);
        expect(await points.load(), isEmpty);
      });
    });
  });

  group('the store of places', () {
    test('one per playlist and account, the newest kept', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = QuranPlaylistResumeStore(() async => prefs, 3);
      QuranPlaylistResumePoint point(String id, int a, [String? acc]) =>
          QuranPlaylistResumePoint(
            playlistId: id,
            account: acc ?? 'user:a',
            entryId: 'e',
            entryIndex: 0,
            ayah: QuranRef(2, a),
            isBismillah: false,
            position: Duration.zero,
            finished: false,
            reciterId: 'alafasy',
            quality: QuranAudioQuality.kbps64,
            savedAt: at,
          );
      // Quick saves one after another never lose each other.
      await Future.wait([
        store.save(point('a', 1)),
        store.save(point('b', 1)),
        store.save(point('a', 2)),
        store.save(point('a', 3, 'user:b')),
      ]);
      expect((await store.pointOf('a', 'user:a'))!.ayah.ayah, 2);
      expect((await store.pointOf('a', 'user:b'))!.ayah.ayah, 3);
      await store.save(point('c', 1));
      // Only the newest three are kept.
      expect(await store.load(), hasLength(3));
      expect(await store.pointOf('b', 'user:a'), isNull);
      await store.remove('c', 'user:a');
      expect(await store.pointOf('c', 'user:a'), isNull);
      // Broken data reads as none.
      await prefs.setString(QuranPlaylistResumeStore.key, '{oops');
      expect(await store.load(), isEmpty);
    });
  });
}

QuranAudioPlan range2(int s1, int a1, int s2, int a2) => planQuranAudio(
  data: quran,
  start: QuranRef(s1, a1),
  end: QuranRef(s2, a2),
  reciterId: 'alafasy',
  quality: QuranAudioQuality.kbps64,
);
