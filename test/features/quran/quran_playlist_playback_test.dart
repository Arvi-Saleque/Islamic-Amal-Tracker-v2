import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_files.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist_playback.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 02 (docs/notes/quran-playlist.md): a playlist played in
/// order on the one shared player.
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
    String? reciterId,
    QuranAudioQuality? quality,
  }) => QuranPlaylist(
    id: id,
    name: 'ঘুমানোর আগে',
    entries: entries,
    reciterId: reciterId,
    quality: quality,
    createdAt: at,
    updatedAt: at,
  );

  /// The owner's example: Mulk, 2:255, 2:285–286, Ikhlas twice, Falaq,
  /// Nas.
  QuranPlaylist sleep() => playlist([
    surah(67),
    ayah(2, 255),
    range(2, 285, 2, 286),
    surah(112),
    surah(112),
    surah(113),
    surah(114),
  ]);

  QuranAudioPlan planOf(
    QuranPlaylist p, {
    String reciter = 'alafasy',
    QuranAudioQuality q = QuranAudioQuality.kbps64,
    bool withBismillah = true,
  }) => planQuranPlaylist(
    data: quran,
    playlist: p,
    reciterId: reciter,
    quality: q,
    withBismillah: withBismillah,
  );

  setUp(() => ids = 0);

  group('the joined plan', () {
    test('plays every entry in order and nothing between them', () {
      final p = planOf(sleep());
      expect(p.isValid, isTrue);
      expect(p.isPlaylist, isTrue);
      expect(p.range, isNull);
      final refs = [
        for (final c in p.clips) '${c.isBismillah ? 'b' : ''}${c.ref}',
      ];
      expect(refs.first, 'b67:1');
      expect(refs.sublist(1, 31), [for (var a = 1; a <= 30; a++) '67:$a']);
      expect(refs.sublist(31, 34), ['2:255', '2:285', '2:286']);
      expect(refs.sublist(34), [
        'b112:1', '112:1', '112:2', '112:3', '112:4', //
        'b112:1', '112:1', '112:2', '112:3', '112:4', //
        'b113:1', '113:1', '113:2', '113:3', '113:4', '113:5', //
        'b114:1', '114:1', '114:2', '114:3', '114:4', '114:5', '114:6',
      ]);
      // No ayah between 2:255 and 2:285 is played.
      expect(p.clips.where((c) => c.ref == const QuranRef(2, 256)), isEmpty);
      expect(p.ayahCount, 52);
      expect(p.queue!.ayahCount, 52);
      expect(p.queue!.entries.map((e) => e.firstClip), [
        0,
        31,
        32,
        34,
        39,
        44,
        50,
      ]);
      expect(p.queue!.entries.map((e) => e.clipCount), [31, 1, 2, 5, 5, 6, 7]);
    });

    test('repeats stay apart: their own clips and own entry ids', () {
      final p = planOf(sleep());
      final q = p.queue!;
      expect(q.entries[3].id, isNot(q.entries[4].id));
      expect(q.entries[3].range, q.entries[4].range);
      expect(q.entryAt(36), 3);
      expect(q.entryAt(41), 4);
    });

    test('bismillah only where an entry starts a surah (rules unchanged)', () {
      final p = planOf(
        playlist([
          ayah(2, 255),
          ayah(112, 1),
          surah(1),
          surah(9),
          range(2, 285, 3, 2),
        ]),
      );
      final refs = [
        for (final c in p.clips) '${c.isBismillah ? 'b' : ''}${c.ref}',
      ];
      // 2:255 alone has none; 112:1 alone starts its surah, as for any
      // range; Fatihah's bismillah is its ayah 1; Tawbah has none; a range
      // over surahs gets the next surah's before its ayah 1.
      expect(refs.take(3), ['2:255', 'b112:1', '112:1']);
      expect(refs.skip(3).take(7), [for (var a = 1; a <= 7; a++) '1:$a']);
      expect(refs[10], '9:1');
      expect(refs.skip(10 + 129), ['2:285', '2:286', 'b3:1', '3:1', '3:2']);
    });

    test('bismillah off is kept per entry', () {
      final p = planOf(playlist([surah(112)]), withBismillah: false);
      expect(p.clips.where((c) => c.isBismillah), isEmpty);
    });

    test('overlapping and single-ayah entries are each played whole', () {
      final p = planOf(
        playlist([range(2, 1, 2, 5), range(2, 3, 2, 7), ayah(2, 4)]),
      );
      expect(p.clips.map((c) => '${c.isBismillah ? 'b' : ''}${c.ref.ayah}'), [
        'b1',
        '1',
        '2',
        '3',
        '4',
        '5',
        '3',
        '4',
        '5',
        '6',
        '7',
        '4',
      ]);
    });

    test('first and last ayahs of the Quran', () {
      final p = planOf(playlist([ayah(1, 1), ayah(114, 6)]));
      expect(p.clips.map((c) => c.ref), [
        const QuranRef(1, 1),
        const QuranRef(114, 6),
      ]);
    });

    test('empty, outside the Quran, or a recording with no source', () {
      expect(planOf(playlist(const [])).error, QuranAudioPlanError.empty);
      final bad = QuranPlaylist.fromMap({
        'id': 'x',
        'name': 'x',
        'entries': [
          {'id': 'a', 'k': 'ayah', 's': 2, 'a': 300},
        ],
      })!;
      expect(planOf(bad).isValid, isFalse);
      final none = planOf(sleep(), reciter: 'nobody');
      expect(none.error, QuranAudioPlanError.noSource);
      expect(none.clips, isEmpty);
    });

    test('one recording for every entry, never mixed', () {
      final p = planOf(
        sleep(),
        reciter: 'husary',
        q: QuranAudioQuality.kbps128,
      );
      expect(p.reciterId, 'husary');
      for (final c in p.clips) {
        expect(c.candidates.first.url.toString(), contains('Husary'));
      }
    });
  });

  group('the recording', () {
    List<QuranAudioQuality> qualities(String id) => quranAudioQualitiesFor(id);

    test('its own when it has one, else the usual', () {
      final own = quranPlaylistRecording(
        playlist(const [], reciterId: 'husary'),
        usualReciterId: 'alafasy',
        usualQuality: QuranAudioQuality.kbps64,
        qualitiesFor: qualities,
      );
      expect(own.reciterId, 'husary');
      expect(qualities('husary'), contains(own.quality));
      final usual = quranPlaylistRecording(
        playlist(const []),
        usualReciterId: 'alafasy',
        usualQuality: QuranAudioQuality.kbps64,
        qualitiesFor: qualities,
      );
      expect(usual.reciterId, 'alafasy');
      expect(usual.quality, QuranAudioQuality.kbps64);
    });

    test('a reciter that no longer exists falls back to the usual', () {
      final r = quranPlaylistRecording(
        playlist(const [], reciterId: 'gone'),
        usualReciterId: 'alafasy',
        usualQuality: QuranAudioQuality.kbps64,
        qualitiesFor: qualities,
      );
      expect(r.reciterId, 'alafasy');
    });
  });

  group('progress', () {
    test('entry, ayah in entry and occurrence, never by reference', () {
      final p = planOf(sleep());
      final first = quranPlaylistProgressOf(p, clip: 0)!;
      expect(first.entryIndex, 0);
      expect(first.ayahInEntry, isNull); // the bismillah
      final mulkLast = quranPlaylistProgressOf(p, clip: 30)!;
      expect(mulkLast.ayahInEntry, 30);
      expect(mulkLast.ayahOccurrence, 30);
      final kursi = quranPlaylistProgressOf(p, clip: 31)!;
      expect(kursi.entryIndex, 1);
      expect(kursi.ayahOccurrence, 31);
      // 112:2 in the first and the second Ikhlas entry.
      final a = quranPlaylistProgressOf(p, clip: 36)!;
      final b = quranPlaylistProgressOf(p, clip: 41)!;
      expect(a.entryId, isNot(b.entryId));
      expect(a.ayahInEntry, 2);
      expect(b.ayahInEntry, 2);
      expect(a.ayahOccurrence, 35);
      expect(b.ayahOccurrence, 39);
      expect(b.entryCount, 7);
      expect(b.ayahCount, 52);
      final last = quranPlaylistProgressOf(p, clip: p.clips.length - 1)!;
      expect(last.isLastEntry, isTrue);
      expect(last.ayahOccurrence, 52);
    });

    test('heard and skipped count occurrences; skipped never heard', () {
      final p = planOf(sleep());
      final s = quranPlaylistProgressOf(
        p,
        clip: 41,
        heard: {0, 35, 36, 40, 41},
        skipped: {41, 37},
      )!;
      // 0 is a bismillah; 41 is skipped.
      expect(s.heardAyahs, 3);
      expect(s.skippedAyahs, 2);
    });

    test('a range plan has no playlist progress', () {
      expect(quranPlaylistProgressOf(plan(2, 30, 2, 40), clip: 0), isNull);
    });

    test('an ayah inside an entry, and the same place in another plan', () {
      final p = planOf(sleep());
      expect(quranPlaylistClipOf(p, 2, const QuranRef(2, 286)), 33);
      expect(quranPlaylistClipOf(p, 4, const QuranRef(112, 1)), 39);
      expect(quranPlaylistClipOf(p, 2, const QuranRef(2, 255)), isNull);
      final plain = planOf(sleep(), withBismillah: false);
      // 112:2 of the second Ikhlas: clip 41 with bismillahs, 38 without.
      expect(quranPlaylistSamePlace(p, 41, plain), 38);
      expect(plain.clips[38].ref, const QuranRef(112, 2));
      // A bismillah with no counterpart goes to its ayah.
      expect(quranPlaylistSamePlace(p, 39, plain), 37);
      expect(quranPlaylistSamePlace(plain, 38, p), 41);
    });
  });

  group('playing on the shared player', () {
    late FakeEngine engine;
    late FakeHost host;
    late QuranPlaylistPlayer player;
    const labels = QuranAudioLabels(bangla: true);

    setUp(() {
      engine = FakeEngine();
      host = FakeHost(engine);
      player = QuranPlaylistPlayer(
        host: host,
        data: () async => quran,
        usualChoice: () async => const QuranAudioChoice(),
      );
    });

    QuranAudioController c() => host.current!;
    QuranAudioState st() => c().value;

    test('one load of every clip in order, from the first', () async {
      final p = sleep();
      expect(await player.play(p, labels), isNull);
      expect(host.obtained, 1);
      expect(engine.loads, hasLength(1));
      expect(engine.loads.single.items, hasLength(57));
      expect(engine.loads.single.at, 0);
      expect(st().plan!.queue!.playlistId, 'p1');
      expect(engine.lastUrls[31], endsWith('002255.mp3'));
      expect(engine.lastUrls[32], endsWith('002285.mp3'));
    });

    test('goes on across entries and stops after the last', () async {
      await c0(player, sleep(), labels);
      c().setOptions(const QuranPlaybackOptions(rangePlays: 3));
      // Playback moves from Mulk's last ayah into 2:255 by itself.
      engine.index.add(30);
      engine.index.add(31);
      expect(st().heard, contains(30));
      expect(quranPlaylistProgress(st())!.entryIndex, 1);
      engine.index.add(56);
      engine.complete();
      await pumpEventQueue();
      // Ended, never wrapped round, though range repeats were on.
      expect(st().status, QuranAudioStatus.ended);
      expect(st().heard, contains(56));
      expect(c().hasNext, isFalse);
      expect(engine.loads, hasLength(1));
    });

    test('start from an entry, or from an ayah in it', () async {
      final p = sleep();
      await player.play(p, labels, entryIndex: 4);
      expect(engine.loads.last.at, 39);
      expect(quranPlaylistProgress(st())!.entryIndex, 4);
      await player.play(p, labels, entryIndex: 2, ayah: const QuranRef(2, 286));
      expect(st().index, 33);
      // An ayah the entry does not hold starts the entry.
      await player.play(p, labels, entryIndex: 2, ayah: const QuranRef(9, 9));
      expect(st().index, 32);
      expect(
        await player.play(playlist(const []), labels),
        QuranPlaylistPlayError.empty,
      );
    });

    test('next and previous entry stay inside the playlist', () async {
      await c0(player, sleep(), labels);
      await c().previousEntry();
      expect(st().index, 0);
      await c().nextEntry();
      expect(st().index, 31);
      await c().nextEntry();
      expect(st().index, 32);
      await c().previousEntry();
      expect(st().index, 31);
      for (var i = 0; i < 10; i++) {
        await c().nextEntry();
      }
      expect(quranPlaylistProgress(st())!.entryIndex, 6);
      expect(st().index, 50);
    });

    test(
      'next and previous ayah cross entries; seek stays in the ayah',
      () async {
        await c0(player, sleep(), labels);
        await c().jumpTo(30);
        await c().next();
        expect(st().index, 31);
        await c().next();
        expect(st().index, 32);
        await c().previous();
        expect(st().index, 31);
        await c().seek(const Duration(seconds: 3));
        expect(engine.calls.last, 'seek 3s');
        expect(st().index, 31);
        await c().jumpTo(56);
        await c().next();
        expect(st().index, 56);
      },
    );

    test('rapid entry taps land on the last one asked for', () async {
      await c0(player, sleep(), labels);
      final loadsBefore = engine.loads.length;
      unawaited(c().nextEntry());
      unawaited(c().nextEntry());
      unawaited(c().nextEntry());
      await pumpEventQueue();
      expect(st().index, 34);
      expect(engine.loads.length, loadsBefore + 3);
      expect(engine.loads.last.at, 34);
    });

    test('pause, resume and stop', () async {
      await c0(player, sleep(), labels);
      engine.processing.add(QuranEngineProcessing.ready);
      expect(st().status, QuranAudioStatus.playing);
      await c().playPause();
      expect(st().status, QuranAudioStatus.paused);
      await c().playPause();
      expect(st().status, QuranAudioStatus.playing);
      await c().stop();
      expect(st().status, QuranAudioStatus.idle);
      // A late event from the engine after stop changes nothing.
      engine.complete();
      engine.index.add(5);
      await pumpEventQueue();
      expect(st().status, QuranAudioStatus.idle);
    });

    test('a failed ayah stops there; retry, or skip (never heard)', () async {
      await c0(player, sleep(), labels);
      await c().jumpTo(41); // 112:2 of the second Ikhlas
      // Both sources fail.
      engine.errors.add((index: 41, message: 'Source error 404'));
      await pumpEventQueue();
      engine.errors.add((index: 41, message: 'Source error 404'));
      await pumpEventQueue();
      expect(st().status, QuranAudioStatus.error);
      expect(st().errorIndex, 41);
      expect(c().canSkipFailed, isTrue);
      await c().retry();
      expect(st().status, isNot(QuranAudioStatus.error));
      engine.errors.add((index: 41, message: 'x'));
      await pumpEventQueue();
      engine.errors.add((index: 41, message: 'x'));
      await pumpEventQueue();
      await c().skipFailed();
      expect(st().skipped, {41});
      expect(st().heard, isNot(contains(41)));
      // The same ayah in the first Ikhlas entry is untouched.
      expect(st().skipped, isNot(contains(36)));
      expect(st().index, 42);
      final pr = quranPlaylistProgress(st())!;
      expect(pr.skippedAyahs, 1);
      expect(pr.entryIndex, 4);
    });

    test('a failure on the very last ayah cannot be skipped past', () async {
      await c0(player, sleep(), labels);
      await c().jumpTo(56);
      engine.errors.add((index: 56, message: 'x'));
      await pumpEventQueue();
      engine.errors.add((index: 56, message: 'x'));
      await pumpEventQueue();
      expect(st().status, QuranAudioStatus.error);
      expect(c().canSkipFailed, isFalse);
      await c().skipFailed();
      expect(st().status, QuranAudioStatus.error);
    });

    test('a playlist replaces a range, and a range replaces it', () async {
      final ctl = await host.obtain(labels);
      await ctl.start(plan(2, 30, 2, 40));
      expect(st().plan!.isPlaylist, isFalse);
      await player.play(sleep(), labels);
      expect(st().plan!.isPlaylist, isTrue);
      expect(st().index, 0);
      expect(st().heard, isEmpty);
      await ctl.start(plan(2, 30, 2, 40));
      expect(st().plan!.queue, isNull);
      expect(host.obtained, 2);
      // One controller, one engine, all along.
      expect(identical(ctl, host.current), isTrue);
    });

    test('the playing copy never changes with the saved playlist', () async {
      final p = sleep();
      await player.play(p, labels);
      final edited = p.copyWith(entries: [p.entries.last]);
      expect(edited.entries, hasLength(1));
      expect(st().plan!.queue!.entries, hasLength(7));
      expect(await player.stopIfGone([edited]), isFalse);
      expect(st().status, isNot(QuranAudioStatus.idle));
    });

    test('deleted (or another account): playback stops', () async {
      await player.play(sleep(), labels);
      expect(await player.stopIfGone(const []), isTrue);
      expect(st().status, QuranAudioStatus.idle);
      // A range playing is never stopped for a playlist list change.
      await c().start(plan(2, 30, 2, 40));
      expect(await player.stopIfGone(const []), isFalse);
      expect(st().status, isNot(QuranAudioStatus.idle));
    });

    test('another reciter keeps the entry, ayah and what was heard', () async {
      await player.play(sleep(), labels);
      engine.index.add(35);
      engine.index.add(36);
      engine.index.add(41);
      engine.pos = const Duration(seconds: 2);
      engine.positions.add(const Duration(seconds: 2));
      c().setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 30)));
      final q = quranAudioQualitiesFor('husary').first;
      expect(await player.changeRecording('husary', q), isTrue);
      expect(st().plan!.reciterId, 'husary');
      final pr = quranPlaylistProgress(st())!;
      expect(pr.entryIndex, 4);
      expect(pr.ayahInEntry, 2);
      expect(engine.loads.last.pos, const Duration(seconds: 2));
      expect(st().sleep, isNotNull);
      expect(st().heard.length, greaterThanOrEqualTo(2));
      expect(await player.changeRecording('nobody', q), isFalse);
    });

    test('the lock screen shows the playlist, item and ayah', () {
      final p = planOf(sleep());
      expect(labels.playlist(p, 41), 'ঘুমানোর আগে · অংশ ৫/৭ · আয়াত ২/৪');
      expect(labels.playlist(p, 0), 'ঘুমানোর আগে · অংশ ১/৭ · বিসমিল্লাহ');
      const en = QuranAudioLabels(bangla: false);
      expect(en.playlist(p, 31), 'ঘুমানোর আগে · item 2/7 · ayah 1/1');
    });

    test('a single range still plays as before', () async {
      final ctl = await host.obtain(labels);
      final r = plan(2, 30, 2, 33);
      await ctl.start(r);
      expect(engine.loads.single.items, hasLength(4));
      engine.index.add(3);
      engine.complete();
      await pumpEventQueue();
      expect(st().status, QuranAudioStatus.ended);
      expect(st().completion, isNotNull);
    });

    test('the handler sends playlist words to the notification', () async {
      final ctl = await host.obtain(labels);
      final handler = QuranAudioHandler(ctl, labels: labels, store: _NoStore());
      await player.play(sleep(), labels);
      engine.index.add(31);
      expect(
        handler.mediaItem.value!.album,
        'ঘুমানোর আগে · অংশ ২/৭ · আয়াত ১/১',
      );
      expect(handler.mediaItem.value!.title, 'সূরা আল-বাকারা, আয়াত ২৫৫');
      await handler.stop();
    });
  });

  group('offline first', () {
    late Directory tmp;
    late QuranAudioStorage storage;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('quran_playlist_p2_');
      storage = QuranAudioStorage(
        downloadsRoot: Directory('${tmp.path}/d'),
        cacheRoot: Directory('${tmp.path}/c'),
      );
    });

    tearDown(() => tmp.delete(recursive: true));

    test('downloaded, then cached, then the stream; repeats too', () async {
      final p = planOf(playlist([surah(112), ayah(2, 255), surah(112)]));
      Future<void> put(File f) async {
        await f.parent.create(recursive: true);
        await f.writeAsBytes([1, 2, 3]);
      }

      final ikhlas2 = p.clips[2];
      await put(storage.download(quranAudioKeyOf(p, ikhlas2)));
      await put(storage.cache(quranAudioKeyOf(p, p.clips[5])));
      final r = await resolveQuranAudioPlan(p, storage);
      expect(r.plan.queue, isNotNull);
      // 112:2 is downloaded: both Ikhlas entries use the one file.
      expect(r.plan.clips[2].candidates.first.sourceId, 'download');
      expect(r.plan.clips[8].candidates.first.sourceId, 'download');
      expect(r.plan.clips[5].candidates.first.sourceId, 'cache');
      expect(r.plan.clips[3].candidates.first.isLocal, isFalse);
      expect(r.downloaded, 2);
      // No file is copied for the repeat.
      final files = await storage.downloadFiles();
      expect(files, hasLength(1));
    });
  });
}

/// Starts [p] and waits for the load.
Future<void> c0(
  QuranPlaylistPlayer player,
  QuranPlaylist p,
  QuranAudioLabels labels,
) async {
  expect(await player.play(p, labels), isNull);
}

class _NoStore extends QuranAudioSessionStore {
  @override
  Future<void> save(QuranAudioSession s) async {}
}
