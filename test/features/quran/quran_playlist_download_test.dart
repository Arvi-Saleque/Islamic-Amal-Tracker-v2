import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_downloads.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_saved.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_downloads.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_files.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist_playback.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';
import 'quran_audio_phase2_test.dart' as p2;

/// Playlist Phase 04 (docs/notes/quran-playlist.md): playlists downloaded
/// for offline listening into the shared files, and removed without
/// touching what anything else needs. Real files in a temp folder.
void main() {
  late Directory tmp;
  late QuranAudioStorage storage;
  late p2.FakeFetcher fetcher;
  late p2.FakeNetwork net;
  late SharedPreferences prefs;
  late QuranAudioDownloadManager manager;
  late QuranAudioSavedStore ranges;
  late QuranPlaylistDownloadStore records;
  late QuranPlaylistDownloads downloads;
  late List<QuranPlaylist> saved;
  String? account = 'user:a';
  QuranAudioController? playing;
  final at = DateTime.utc(2026, 12, 23);
  var ids = 0;

  Future<QuranAudioDownloadManager> newManager() async {
    final m = QuranAudioDownloadManager(
      storage: storage,
      data: quran,
      fetcher: fetcher,
      network: net,
      prefs: prefs,
      maxAttempts: 1,
      retryDelay: Duration.zero,
      checksums: QuranAudioChecksums(
        dir: Directory('${tmp.path}/sums'),
        fetchText: fetcher.text,
      ),
    );
    await m.open();
    return m;
  }

  QuranPlaylistDownloads service(QuranAudioDownloadManager m) =>
      QuranPlaylistDownloads(
        library: QuranAudioLibrary(storage: storage, downloads: m),
        records: records,
        savedRanges: ranges,
        data: () async => quran,
        usualChoice: () async => const QuranAudioChoice(),
        playlists: () async => saved,
        accountKey: () => account,
        playing: () => playing,
      );

  setUp(() async {
    ids = 0;
    account = 'user:a';
    playing = null;
    saved = [];
    tmp = await Directory.systemTemp.createTemp('quran_playlist_p4_');
    storage = QuranAudioStorage(
      downloadsRoot: Directory('${tmp.path}/downloads'),
      cacheRoot: Directory('${tmp.path}/cache'),
    );
    fetcher = p2.FakeFetcher();
    // Every ayah of surahs 1-3 and 112-114 is served (1:1 is also the
    // shared bismillah file).
    for (final s in [1, 2, 3, 112, 113, 114]) {
      fetcher.serveRange(s, 1, quran.surah(s).ayahCount);
    }
    net = p2.FakeNetwork();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    ranges = QuranAudioSavedStore(() async => prefs);
    records = QuranPlaylistDownloadStore(() async => prefs);
    manager = await newManager();
    downloads = service(manager);
  });

  tearDown(() async {
    manager.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Future<void> settle() async {
    for (var i = 0; i < 600; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
      final busy =
          manager.activeFiles > 0 ||
          (manager.wait == QuranAudioWait.none &&
              manager.jobs.any((j) => j.status == QuranAudioJobStatus.active));
      if (!busy) return;
    }
  }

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
    String id,
    List<QuranPlaylistEntry> entries, {
    String? reciterId,
    QuranAudioQuality? quality,
  }) {
    final p = QuranPlaylist(
      id: id,
      name: id,
      entries: entries,
      reciterId: reciterId,
      quality: quality,
      createdAt: at,
      updatedAt: at,
    );
    saved = [
      for (final x in saved)
        if (x.id != id) x,
      p,
    ];
    return p;
  }

  QuranAudioFileKey key(int s, int a) => p2.key(s, a);
  int fetchedOf(int s, int a) =>
      fetcher.fetched.where((u) => u == p2.mainUrl(s, a)).length;

  Future<void> download(QuranPlaylist p) async {
    await downloads.download(p);
    await settle();
  }

  group('what a playlist needs', () {
    test('unique files; repeats played but fetched once', () async {
      final p = playlist('a', [
        surah(112),
        surah(112),
        ayah(2, 255),
        range(2, 255, 2, 256),
        range(2, 286, 3, 2),
      ]);
      final need = await downloads.requirements(p);
      // Ikhlas 4 + bismillah (1:1) + 2:255–256 + 2:286, 3:1, 3:2.
      expect(need.keys, hasLength(10));
      expect(need.keys, contains(key(1, 1)));
      expect(need.occurrences, 4 + 4 + 1 + 2 + 3);
      final s = await downloads.summary(p);
      expect(s.entries, 5);
      expect(s.uniqueFiles, 10);
      expect(s.status, QuranPlaylistDownloadStatus.notDownloaded);
      expect(s.storedBytes, 0);
      expect(s.estimatedMissingBytes, quranAudioEstimateBytes(10, s.quality));
    });

    test('several surah entries need one shared bismillah file', () async {
      final p = playlist('a', [surah(112), surah(113), surah(114)]);
      final need = await downloads.requirements(p);
      expect(need.keys.where((k) => k == key(1, 1)), hasLength(1));
      expect(need.keys, hasLength(4 + 5 + 6 + 1));
    });
  });

  group('downloading', () {
    test('fetches each file once, then is offline ready', () async {
      final p = playlist('a', [surah(112), surah(112), ayah(2, 255)]);
      await download(p);
      final s = await downloads.summary(p);
      expect(s.status, QuranPlaylistDownloadStatus.offlineReady);
      expect(s.presentFiles, 6);
      expect(s.storedBytes, greaterThan(0));
      expect(fetchedOf(112, 1), 1);
      expect(fetchedOf(1, 1), 1);
      // Asking again downloads nothing.
      final again = await downloads.download(p);
      expect(again.newFiles, 0);
      expect(again.job, isNull);
      expect(fetcher.fetched, hasLength(6));
    });

    test('the same ayah in five playlists is one file', () async {
      for (var i = 0; i < 5; i++) {
        await download(playlist('p$i', [ayah(2, 255), surah(112)]));
      }
      expect(fetchedOf(2, 255), 1);
      expect(fetchedOf(112, 2), 1);
      for (final p in saved) {
        expect(
          (await downloads.summary(p)).status,
          QuranPlaylistDownloadStatus.offlineReady,
        );
      }
    });

    test('files a normal download already has are not fetched', () async {
      await manager.add(
        kind: QuranAudioDownloadKind.surah,
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
        start: const QuranRef(112, 1),
        end: const QuranRef(112, 4),
      );
      await settle();
      final p = playlist('a', [surah(112)]);
      final s = await downloads.summary(p);
      expect(s.status, QuranPlaylistDownloadStatus.offlineReady);
      final r = await downloads.download(p);
      expect(r.newFiles, 0);
      expect(fetchedOf(112, 1), 1);
    });

    test('another reciter or quality is kept apart', () async {
      await download(playlist('a', [surah(112)]));
      final q = quranAudioQualitiesFor('husary').first;
      final h = playlist('h', [surah(112)], reciterId: 'husary', quality: q);
      final s = await downloads.summary(h);
      expect(s.reciterId, 'husary');
      expect(s.status, QuranPlaylistDownloadStatus.notDownloaded);
      expect(s.keys.every((k) => k.reciterId == 'husary'), isTrue);
    });

    test('overlapping requests at once fetch each file once', () async {
      final a = playlist('a', [range(2, 30, 2, 40)]);
      final b = playlist('b', [range(2, 35, 2, 50)]);
      await Future.wait([downloads.download(a), downloads.download(b)]);
      await settle();
      for (var x = 30; x <= 50; x++) {
        expect(fetchedOf(2, x), 1, reason: '2:$x');
      }
      expect(
        (await downloads.summary(b)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
    });

    test('cancelling one keeps the files another still asks for', () async {
      fetcher.gate = Completer<void>();
      final a = playlist('a', [range(2, 30, 2, 40)]);
      final b = playlist('b', [range(2, 35, 2, 50)]);
      await downloads.download(a);
      await downloads.download(b);
      expect(
        (await downloads.summary(a)).status,
        anyOf(
          QuranPlaylistDownloadStatus.downloading,
          QuranPlaylistDownloadStatus.queued,
        ),
      );
      await downloads.cancel(a);
      fetcher.gate!.complete();
      await settle();
      final sb = await downloads.summary(b);
      expect(sb.status, QuranPlaylistDownloadStatus.offlineReady);
      // Files only A asked for and not finished were dropped.
      final sa = await downloads.summary(a);
      expect(sa.presentFiles, lessThan(sa.uniqueFiles));
      expect(sa.job, isNull);
    });

    test('pause, resume and a failed file retried', () async {
      fetcher.files.remove(p2.mainUrl(2, 33));
      fetcher.files.remove(p2.fallbackUrl(2, 33));
      final a = playlist('a', [range(2, 30, 2, 35)]);
      fetcher.gate = Completer<void>();
      await downloads.download(a);
      await downloads.pause(a);
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.paused,
      );
      await downloads.resume(a);
      fetcher.gate!.complete();
      await settle();
      final failed = await downloads.summary(a);
      expect(failed.status, QuranPlaylistDownloadStatus.failed);
      expect(failed.presentFiles, 5);
      fetcher.serve(2, 33);
      await downloads.retry(a);
      await settle();
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
    });

    test('a download left open comes back after a restart', () async {
      net.set(QuranNetKind.none);
      final a = playlist('a', [ayah(2, 255), surah(112)]);
      await downloads.download(a);
      manager.dispose();
      manager = await newManager();
      downloads = service(manager);
      final job = manager.jobs.single;
      expect(job.kind, QuranAudioDownloadKind.playlist);
      expect(job.playlistId, 'a');
      expect(job.keys.toSet(), (await downloads.requirements(a)).keys);
      net.set(QuranNetKind.wifi);
      await settle();
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
    });
  });

  group('after downloading', () {
    test('adding ayahs asks only for the new files', () async {
      var a = playlist('a', [surah(112)]);
      await download(a);
      a = playlist('a', [...a.entries, ayah(2, 255), ayah(2, 256)]);
      final s = await downloads.summary(a);
      expect(s.status, QuranPlaylistDownloadStatus.missingNew);
      expect(s.missingFiles, 2);
      final before = fetcher.fetched.length;
      await download(a);
      expect(fetcher.fetched.length - before, 2);
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
    });

    test(
      'reorder, rename, remove an entry: no download, no file lost',
      () async {
        var a = playlist('a', [surah(112), ayah(2, 255)]);
        await download(a);
        final before = fetcher.fetched.length;
        a = playlist('a', a.entries.reversed.toList());
        a = a.copyWith(name: 'New name');
        expect(
          (await downloads.summary(a)).status,
          QuranPlaylistDownloadStatus.offlineReady,
        );
        a = playlist('a', [a.entries.last]);
        expect(await storage.hasDownload(key(2, 255)), isTrue);
        expect(fetcher.fetched.length, before);
      },
    );

    test('a duplicate is offline ready at once', () async {
      final a = playlist('a', [surah(112), ayah(2, 255)]);
      await download(a);
      final copy = playlist('copy', [
        for (final e in a.entries) e.withId('c-${e.id}'),
      ]);
      final s = await downloads.summary(copy);
      expect(s.status, QuranPlaylistDownloadStatus.offlineReady);
      expect((await downloads.download(copy)).newFiles, 0);
    });

    test('another recording keeps the earlier files', () async {
      var a = playlist('a', [surah(112)]);
      await download(a);
      final q = quranAudioQualitiesFor('husary').first;
      a = playlist('a', a.entries, reciterId: 'husary', quality: q);
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.notDownloaded,
      );
      expect(await storage.hasDownload(key(112, 1)), isTrue);
      // The earlier recording's files stay owned by the playlist.
      expect(await downloads.ownedByPlaylists(), contains(key(112, 1)));
    });

    test(
      'deleting the playlist keeps its files, listed and deletable',
      () async {
        final a = playlist('a', [surah(112)]);
        await download(a);
        saved = [];
        expect(await storage.hasDownload(key(112, 2)), isTrue);
        expect(await downloads.liveRecords(), isEmpty);
        expect(await downloads.ownedByPlaylists(), isEmpty);
        // They show in the saved recitations as files without a record.
        final entries = quranAudioSavedEntries(
          data: quran,
          records: const [],
          files: await storage.downloadFiles(),
        );
        expect(
          entries.where((e) => e.range.start == const QuranRef(112, 1)),
          hasLength(1),
        );
      },
    );

    test('a missing or broken file is fetched again, only that one', () async {
      final a = playlist('a', [range(2, 30, 2, 33)]);
      await download(a);
      await storage.download(key(2, 31)).delete();
      // An interrupted one: an empty file with its .part left over.
      final f = storage.download(key(2, 32));
      await f.writeAsBytes(const []);
      await File('${f.path}.part').writeAsBytes([1]);
      final s = await downloads.summary(a);
      expect(s.status, QuranPlaylistDownloadStatus.missingNew);
      expect(s.missingFiles, 2);
      final before = fetcher.fetched.length;
      await download(a);
      expect(fetcher.fetched.length - before, 2);
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
    });

    test('a cached file is not counted as offline', () async {
      final a = playlist('a', [ayah(2, 255)]);
      final c = storage.cache(key(2, 255));
      await c.parent.create(recursive: true);
      await c.writeAsBytes(p2.mp3('x'));
      final s = await downloads.summary(a);
      expect(s.cachedOnly, 1);
      expect(s.offlineReady, isFalse);
      expect(s.status, QuranPlaylistDownloadStatus.notDownloaded);
    });
  });

  group('removing a download', () {
    test('A 30–40 and B 35–50: removing A keeps 35–40', () async {
      final a = playlist('a', [range(2, 30, 2, 40)]);
      final b = playlist('b', [range(2, 35, 2, 50)]);
      await download(a);
      await download(b);
      final plan = await downloads.removePlan(a);
      expect(plan.remove, {for (var x = 30; x <= 34; x++) key(2, x)});
      expect(plan.keep, {for (var x = 35; x <= 40; x++) key(2, x)});
      expect(plan.bytes, greaterThan(0));
      await downloads.removeDownload(a);
      for (var x = 30; x <= 34; x++) {
        expect(await storage.hasDownload(key(2, x)), isFalse);
      }
      expect(
        (await downloads.summary(b)).status,
        QuranPlaylistDownloadStatus.offlineReady,
      );
      // The playlist itself stays.
      expect(saved.map((p) => p.id), contains('a'));
      expect(
        (await downloads.summary(a)).status,
        QuranPlaylistDownloadStatus.partial,
      );
    });

    test('a saved recitation keeps its files when a playlist goes', () async {
      await ranges.add(
        QuranAudioSavedRange(
          reciterId: 'alafasy',
          quality: QuranAudioQuality.kbps64,
          start: const QuranRef(2, 30),
          end: const QuranRef(2, 35),
          kind: QuranAudioDownloadKind.range,
          savedAt: at,
        ),
      );
      final a = playlist('a', [range(2, 30, 2, 40)]);
      await download(a);
      final plan = await downloads.removePlan(a);
      expect(plan.remove, {for (var x = 36; x <= 40; x++) key(2, x)});
    });

    test(
      'and a downloaded playlist keeps its files when a range goes',
      () async {
        final rec = QuranAudioSavedRange(
          reciterId: 'alafasy',
          quality: QuranAudioQuality.kbps64,
          start: const QuranRef(2, 30),
          end: const QuranRef(2, 40),
          kind: QuranAudioDownloadKind.range,
          savedAt: at,
        );
        await ranges.add(rec);
        await manager.add(
          kind: QuranAudioDownloadKind.range,
          reciterId: 'alafasy',
          quality: QuranAudioQuality.kbps64,
          start: rec.start,
          end: rec.end,
        );
        await settle();
        await download(playlist('b', [range(2, 35, 2, 50)]));
        final files = await storage.downloadFiles();
        final entries = quranAudioSavedEntries(
          data: quran,
          records: await ranges.load(),
          files: files,
        );
        final entry = entries.firstWhere((e) => e.record != null);
        final owned = await quranPlaylistOwnedFiles(
          records,
          () async => downloads,
        );
        final plan = quranAudioDeletePlan(
          entry,
          entries,
          files,
          alsoNeeded: owned,
        );
        expect(plan.remove, {for (var x = 30; x <= 34; x++) key(2, x)});
        expect(plan.keep, {for (var x = 35; x <= 40; x++) key(2, x)});
      },
    );

    test(
      'files of a download under way or of the session playing stay',
      () async {
        final a = playlist('a', [range(2, 30, 2, 40)]);
        await download(a);
        // A normal download still asking for 2:39–41.
        net.set(QuranNetKind.none);
        await manager.add(
          kind: QuranAudioDownloadKind.range,
          reciterId: 'alafasy',
          quality: QuranAudioQuality.kbps64,
          start: const QuranRef(2, 39),
          end: const QuranRef(2, 41),
        );
        // The session playing 2:30–31.
        final engine = FakeEngine();
        playing = QuranAudioController(engine);
        await playing!.start(plan(2, 30, 2, 31));
        final p = await downloads.removePlan(a);
        expect(
          p.keep,
          containsAll([key(2, 30), key(2, 31), key(2, 39), key(2, 40)]),
        );
        expect(p.remove, isNot(contains(key(2, 30))));
        playing!.dispose();
      },
    );

    test('another account\'s downloaded playlist stays protected', () async {
      final x = playlist('x', [range(2, 30, 2, 40)]);
      await download(x);
      // Another account signs in: its playlists don't include x.
      account = 'user:b';
      saved = [];
      final mine = playlist('mine', [range(2, 35, 2, 36)]);
      await download(mine);
      final plan = await downloads.removePlan(mine);
      expect(plan.remove, isEmpty);
      expect(plan.keep, {key(2, 35), key(2, 36)});
      expect(await downloads.liveRecords(), hasLength(2));
      // Back on the first account, x deleted there: its record goes.
      account = 'user:a';
      saved = [];
      final live = await downloads.liveRecords();
      expect(live.map((r) => r.playlistId), ['mine']);
    });

    test('a failed delete keeps the record and the queue goes on', () async {
      final a = playlist('a', [range(2, 30, 2, 31)]);
      await download(a);
      final failing = QuranPlaylistDownloads(
        library: QuranAudioLibrary(
          storage: _FailingStorage(storage),
          downloads: manager,
        ),
        records: records,
        savedRanges: ranges,
        data: () async => quran,
        usualChoice: () async => const QuranAudioChoice(),
        playlists: () async => saved,
        accountKey: () => account,
      );
      await expectLater(
        failing.removeDownload(a),
        throwsA(isA<FileSystemException>()),
      );
      expect(await records.load(), hasLength(1));
      // The queue was not left stopped.
      await download(playlist('b', [ayah(2, 255)]));
      expect(await storage.hasDownload(key(2, 255)), isTrue);
    });
  });

  group('playing offline', () {
    test('a downloaded playlist plays from the files on the phone', () async {
      final a = playlist('a', [surah(112), ayah(2, 255), surah(112)]);
      await download(a);
      final p = await QuranAudioLibrary(
        storage: storage,
        downloads: manager,
      ).resolve(await _planOf(a));
      expect(p.plan.clips.every((c) => c.candidates.first.isLocal), isTrue);
      expect(p.downloaded, p.plan.clips.length);
    });
  });
}

Future<QuranAudioPlan> _planOf(QuranPlaylist p) async => planQuranPlaylist(
  data: quran,
  playlist: p,
  reciterId: 'alafasy',
  quality: QuranAudioQuality.kbps64,
);

/// Storage whose deletes always leave the files (a locked folder).
class _FailingStorage extends QuranAudioStorage {
  _FailingStorage(QuranAudioStorage s)
    : super(downloadsRoot: s.downloadsRoot, cacheRoot: s.cacheRoot);

  @override
  Future<int> deleteDownloads(Iterable<QuranAudioFileKey> keys) async =>
      throw const FileSystemException('locked');
}
