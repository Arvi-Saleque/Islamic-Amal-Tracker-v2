import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_test_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_downloads.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_files.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Phase 2: offline downloads, storage, cache and local-first playback
/// (docs/notes/quran-audio-phase2.md). Real files in a temp folder; no
/// network.

const _q = QuranAudioQuality.kbps64;

QuranAudioFileKey key(int s, int a) => QuranAudioFileKey(
  reciterId: 'alafasy',
  edition: quranReciterAlafasy.edition,
  quality: _q,
  surah: s,
  ayah: a,
);

/// A small fake MP3 that differs per file.
List<int> mp3(String name) => [
  0xFF,
  0xFB,
  0x90,
  0x64,
  ...List.filled(1500, 0),
  ...utf8.encode(name),
];

String mainUrl(int s, int a) =>
    plan(s, a, s, a).clips.last.candidates[0].url.toString();
String fallbackUrl(int s, int a) =>
    plan(s, a, s, a).clips.last.candidates[1].url.toString();

class FakeNetwork implements QuranAudioNetwork {
  FakeNetwork([this.kind = QuranNetKind.wifi]);

  QuranNetKind kind;
  final _c = StreamController<QuranNetKind>.broadcast();

  void set(QuranNetKind k) {
    kind = k;
    _c.add(k);
  }

  @override
  Future<QuranNetKind> current() async => kind;

  @override
  Stream<QuranNetKind> get changes => _c.stream;
}

class FakeFetcher implements QuranAudioFetcher {
  /// What each address serves (missing: HTTP 404).
  final files = <String, List<int>>{};

  /// Addresses that fail with this instead.
  final errors = <String, Object>{};

  /// Addresses whose transfer stops half way while announcing the full
  /// size.
  final truncated = <String>{};
  final fetched = <String>[];
  String? checksums;

  /// Blocks fetches until completed (to test pause/cancel mid-way).
  Completer<void>? gate;

  /// Writes the whole file even after a cancel (a transfer that was
  /// already finishing when the delete came).
  bool ignoreCancel = false;

  void serve(int s, int a, {bool fallback = false, List<int>? bytes}) {
    final url = fallback ? fallbackUrl(s, a) : mainUrl(s, a);
    files[url] = bytes ?? mp3(mainUrl(s, a));
  }

  void serveRange(int s, int from, int to) {
    for (var a = from; a <= to; a++) {
      serve(s, a);
    }
  }

  /// Publishes the md5 of every main file served so far.
  void publishChecksums() {
    final b = StringBuffer();
    for (final e in files.entries) {
      b.writeln('${md5.convert(e.value)}  ${e.key.split('/').last}');
    }
    checksums = b.toString();
  }

  @override
  Future<int?> fetch(
    Uri url,
    File part, {
    required bool resume,
    required QuranFetchCancel cancel,
    void Function(int received, int? total)? onProgress,
  }) async {
    final u = url.toString();
    fetched.add(u);
    if (gate case final g?) await g.future;
    if (cancel.isCancelled && !ignoreCancel) {
      throw const QuranFetchException('cancelled');
    }
    if (errors[u] case final e?) throw e;
    final bytes = files[u];
    if (bytes == null) {
      throw const QuranFetchException('HTTP 404', retry: false);
    }
    await part.parent.create(recursive: true);
    final body = truncated.contains(u)
        ? bytes.sublist(0, bytes.length ~/ 2)
        : bytes;
    await part.writeAsBytes(body);
    onProgress?.call(body.length, bytes.length);
    return bytes.length;
  }

  @override
  Future<String?> text(Uri url) async => checksums;
}

class FakeNotifier implements QuranDownloadNotifier {
  final shown = <String>[];
  var cleared = 0;

  @override
  Future<void> show({
    required String title,
    required int done,
    required int total,
  }) async => shown.add('$done/$total');

  @override
  Future<void> clear() async => cleared++;
}

late Directory tmp;
late QuranAudioStorage storage;
late FakeFetcher fetcher;
late FakeNetwork net;
late SharedPreferences prefs;

Future<QuranAudioDownloadManager> manager({
  FakeNotifier? notifier,
  int maxAttempts = 2,
}) async {
  final m = QuranAudioDownloadManager(
    storage: storage,
    data: quran,
    fetcher: fetcher,
    network: net,
    prefs: prefs,
    notifier: notifier,
    maxAttempts: maxAttempts,
    retryDelay: Duration.zero,
    checksums: QuranAudioChecksums(
      dir: Directory('${tmp.path}/sums'),
      fetchText: fetcher.text,
    ),
  );
  await m.open();
  return m;
}

/// Waits until nothing is downloading and nothing runnable is left.
Future<void> settle(QuranAudioDownloadManager m) async {
  for (var i = 0; i < 500; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final busy =
        m.activeFiles > 0 ||
        (m.wait == QuranAudioWait.none &&
            m.jobs.any((j) => j.status == QuranAudioJobStatus.active));
    if (!busy) return;
  }
}

Future<QuranAudioAddResult> addRange(
  QuranAudioDownloadManager m,
  int s,
  int a1,
  int a2,
) => m.add(
  kind: QuranAudioDownloadKind.range,
  reciterId: 'alafasy',
  quality: _q,
  start: QuranRef(s, a1),
  end: QuranRef(s, a2),
);

void main() {
  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('quran_audio_p2_');
    storage = QuranAudioStorage(
      downloadsRoot: Directory('${tmp.path}/downloads'),
      cacheRoot: Directory('${tmp.path}/cache'),
    );
    fetcher = FakeFetcher();
    net = FakeNetwork();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  group('file names', () {
    test('a key is reciter/edition/quality/surah+ayah and parses back', () {
      final k = key(2, 30);
      expect(k.relativePath, 'alafasy/murattal-everyayah/64/002030.mp3');
      expect(QuranAudioFileKey.parse(k.relativePath), k);
      expect(QuranAudioFileKey.parse('x/y/99/002030.mp3'), isNull);
    });

    test('a range needs its ayahs plus the bismillah file at ayah 1', () {
      final keys = quranAudioKeysFor(
        data: quran,
        reciterId: 'alafasy',
        quality: _q,
        start: const QuranRef(2, 1),
        end: const QuranRef(2, 3),
      );
      // The bismillah is the reciter's 1:1, a file of its own.
      expect(keys.map((k) => '${k.surah}:${k.ayah}'), [
        '1:1',
        '2:1',
        '2:2',
        '2:3',
      ]);
      final whole = quranAudioKeysFor(
        data: quran,
        reciterId: 'alafasy',
        quality: _q,
        start: const QuranRef(1, 1),
        end: const QuranRef(114, 6),
      );
      // Every ayah once; the bismillahs share 1:1.
      expect(whole.length, 6236);
    });
  });

  group('downloads', () {
    test('30–40 then 35–50 fetches only 41–50', () async {
      fetcher.serveRange(2, 30, 50);
      fetcher.publishChecksums();
      final m = await manager();
      final first = await addRange(m, 2, 30, 40);
      expect(first.newFiles, 11);
      await settle(m);
      expect(fetcher.fetched.length, 11);
      fetcher.fetched.clear();

      final second = await addRange(m, 2, 35, 50);
      expect(second.alreadyOnPhone, 6);
      expect(second.newFiles, 10);
      await settle(m);
      expect(
        fetcher.fetched,
        unorderedEquals([for (var a = 41; a <= 50; a++) mainUrl(2, a)]),
      );
      for (var a = 30; a <= 50; a++) {
        expect(await storage.hasDownload(key(2, a)), isTrue, reason: '$a');
      }
      expect(
        Directory(storage.downloadsRoot.path)
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.part')),
        isEmpty,
      );
    });

    test('overlapping requests share queued files', () async {
      fetcher.serveRange(2, 30, 50);
      fetcher.publishChecksums();
      net.kind = QuranNetKind.none;
      final m = await manager();
      await addRange(m, 2, 30, 40);
      final second = await addRange(m, 2, 35, 50);
      expect(second.alreadyQueued, 6);
      expect(second.newFiles, 10);
      expect(m.wait, QuranAudioWait.offline);
      net.set(QuranNetKind.wifi);
      await settle(m);
      expect(fetcher.fetched.length, 21);
      expect(fetcher.fetched.toSet().length, 21);
      expect(m.jobs.every((j) => j.status == QuranAudioJobStatus.done), isTrue);
    });

    test('everything already here starts no download', () async {
      fetcher.serveRange(2, 30, 31);
      final m = await manager();
      await addRange(m, 2, 30, 31);
      await settle(m);
      final again = await addRange(m, 2, 30, 31);
      expect(again.job, isNull);
      expect(again.alreadyOnPhone, 2);
    });

    test('the queue is saved and carries on after a restart', () async {
      fetcher.serveRange(2, 30, 40);
      fetcher.publishChecksums();
      net.kind = QuranNetKind.none;
      final m1 = await manager();
      await addRange(m1, 2, 30, 40);
      final job = m1.jobs.single;
      await m1.pause(job.id);
      m1.dispose();
      expect(
        prefs.getString(QuranAudioDownloadManager.queueKey),
        contains('2:30'),
      );

      net.kind = QuranNetKind.wifi;
      final m2 = await manager();
      expect(m2.jobs.single.status, QuranAudioJobStatus.paused);
      await settle(m2);
      expect(fetcher.fetched, isEmpty);
      await m2.resume(m2.jobs.single.id);
      await settle(m2);
      expect(m2.jobs.single.status, QuranAudioJobStatus.done);
      expect(fetcher.fetched.length, 11);
      final saved = jsonDecode(
        prefs.getString(QuranAudioDownloadManager.queueKey)!,
      );
      expect(saved, isEmpty);
    });

    test('a corrupted file is never kept (checksum mismatch)', () async {
      fetcher.serve(2, 30);
      fetcher.publishChecksums();
      fetcher.serve(2, 30, bytes: mp3('something else'));
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      expect(m.jobs.single.status, QuranAudioJobStatus.failed);
      expect(m.failedOf(m.jobs.single.id).single.error, contains('checksum'));
      expect(
        File('${storage.download(key(2, 30)).path}.part').existsSync(),
        isFalse,
      );
    });

    test('an incomplete transfer is not kept and can be retried', () async {
      fetcher.serve(2, 30);
      fetcher.truncated.add(mainUrl(2, 30));
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      expect(m.failedOf(m.jobs.single.id).single.error, contains('incomplete'));
      fetcher.truncated.clear();
      await m.retry(m.jobs.single.id);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isTrue);
    });

    test('something that is not an MP3 is refused', () async {
      fetcher.serve(2, 30, bytes: utf8.encode('<html>${'x' * 2000}</html>'));
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
    });

    test('a fallback file is kept only when its md5 matches', () async {
      fetcher.serve(2, 30);
      fetcher.publishChecksums();
      // The main source is down; the fallback serves the same file.
      fetcher.files[fallbackUrl(2, 30)] = fetcher.files.remove(mainUrl(2, 30))!;
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isTrue);
      expect(fetcher.fetched.last, fallbackUrl(2, 30));

      // A different fallback file is refused.
      fetcher.serve(2, 31);
      fetcher.publishChecksums();
      fetcher.files[fallbackUrl(2, 31)] = mp3('other recording');
      fetcher.files.remove(mainUrl(2, 31));
      final m2 = await manager();
      await addRange(m2, 2, 31, 31);
      await settle(m2);
      expect(await storage.hasDownload(key(2, 31)), isFalse);
    });

    test('without published sums a fallback file is not kept', () async {
      fetcher.serve(2, 30, fallback: true);
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      expect(m.jobs.single.status, QuranAudioJobStatus.failed);
    });

    test('a full phone pauses downloads with a reason', () async {
      fetcher.serveRange(2, 30, 31);
      fetcher.errors[mainUrl(2, 30)] = const FileSystemException(
        'write failed',
        'x',
        OSError('No space left on device', 28),
      );
      final m = await manager();
      await addRange(m, 2, 30, 31);
      await settle(m);
      expect(m.wait, QuranAudioWait.storageFull);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      fetcher.errors.clear();
      await m.resume(m.jobs.single.id);
      await settle(m);
      expect(m.jobs.single.status, QuranAudioJobStatus.done);
    });

    test('Wi-Fi only waits on mobile data and goes on with Wi-Fi', () async {
      fetcher.serveRange(2, 30, 31);
      net.kind = QuranNetKind.mobile;
      final m = await manager();
      expect(m.wifiOnly, isTrue);
      await addRange(m, 2, 30, 31);
      await settle(m);
      expect(m.wait, QuranAudioWait.waitingWifi);
      expect(fetcher.fetched, isEmpty);
      expect(m.needsMobileDataQuestion(100 * 1000 * 1000), isFalse);
      await m.setWifiOnly(false);
      expect(m.needsMobileDataQuestion(100 * 1000 * 1000), isTrue);
      expect(m.needsMobileDataQuestion(1000), isFalse);
      await settle(m);
      expect(m.jobs.single.status, QuranAudioJobStatus.done);
    });

    test('switching to mobile data stops downloads when Wi-Fi only', () async {
      fetcher.serveRange(2, 30, 31);
      fetcher.gate = Completer();
      final m = await manager();
      await addRange(m, 2, 30, 31);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(m.activeFiles, 2);
      net.set(QuranNetKind.mobile);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      fetcher.gate!.complete();
      await settle(m);
      expect(m.wait, QuranAudioWait.waitingWifi);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      fetcher.gate = null;
      net.set(QuranNetKind.wifi);
      await settle(m);
      expect(m.jobs.single.status, QuranAudioJobStatus.done);
    });

    test('cancel removes the download; finished files stay', () async {
      fetcher.serveRange(2, 30, 32);
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      fetcher.gate = Completer();
      await addRange(m, 2, 31, 32);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final job = m.jobs.last;
      await m.cancel(job.id);
      fetcher.gate!.complete();
      await settle(m);
      expect(m.jobs.where((j) => j.id == job.id), isEmpty);
      expect(await storage.hasDownload(key(2, 30)), isTrue);
      expect(await storage.hasDownload(key(2, 31)), isFalse);
      expect(m.queuedFiles, 0);
    });

    test('a file the player cached is reused, not fetched again', () async {
      fetcher.serve(2, 30);
      fetcher.publishChecksums();
      final cached = storage.cache(key(2, 30));
      await cached.parent.create(recursive: true);
      await cached.writeAsBytes(fetcher.files[mainUrl(2, 30)]!);
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await settle(m);
      expect(fetcher.fetched, isEmpty);
      expect(await storage.hasDownload(key(2, 30)), isTrue);
    });

    test(
      'progress goes to the notification and is cleared at the end',
      () async {
        fetcher.serveRange(2, 30, 32);
        final n = FakeNotifier();
        final m = await manager(notifier: n);
        await addRange(m, 2, 30, 32);
        await settle(m);
        expect(n.shown.first, '0/3');
        expect(n.cleared, greaterThan(0));
      },
    );
  });

  group('storage', () {
    Future<void> put(
      QuranAudioFileKey k, {
      bool cache = false,
      int size = 2000,
    }) async {
      final f = cache ? storage.cache(k) : storage.download(k);
      await f.parent.create(recursive: true);
      await f.writeAsBytes(List.filled(size, 1));
    }

    test(
      'usage per reciter, quality and surah; complete and partial',
      () async {
        for (var a = 1; a <= 7; a++) {
          await put(key(1, a));
        }
        await put(key(2, 0));
        await put(key(2, 1));
        final u = await storage.downloadsUsage();
        final set = u.sets.single;
        expect(set.id, 'alafasy/murattal-everyayah/64');
        expect(set.ayahCount, 8);
        expect(set.surahs[1]!.ayahs.length, 7);
        expect(set.surahs[2]!.hasBismillah, isTrue);
        expect(u.bytes, 9 * 2000);
      },
    );

    test('delete surah, reciter and all; the cache is separate', () async {
      await put(key(1, 1));
      await put(key(2, 1));
      await put(key(2, 2), cache: true);
      await storage.deleteSurah('alafasy/murattal-everyayah/64', 1);
      expect(await storage.hasDownload(key(1, 1)), isFalse);
      expect(await storage.hasDownload(key(2, 1)), isTrue);
      await storage.deleteReciter('alafasy');
      expect(await storage.hasDownload(key(2, 1)), isFalse);
      expect(await storage.hasCache(key(2, 2)), isTrue);
      await put(key(3, 1));
      await storage.clearCache();
      expect(await storage.hasCache(key(2, 2)), isFalse);
      expect(await storage.hasDownload(key(3, 1)), isTrue);
      await storage.deleteAllDownloads();
      expect((await storage.downloadsUsage()).sets, isEmpty);
    });

    test(
      'the cache drops the oldest files first, never the playing ones',
      () async {
        final keys = [for (var a = 1; a <= 5; a++) key(2, a)];
        for (final (i, k) in keys.indexed) {
          await put(k, cache: true, size: 1000);
          await storage
              .cache(k)
              .setLastModified(DateTime(2026, 1, 1).add(Duration(minutes: i)));
        }
        final freed = await storage.evictCache(2500, keep: {keys[0].id});
        expect(freed, 3000);
        expect(await storage.hasCache(keys[0]), isTrue); // playing
        expect(await storage.hasCache(keys[1]), isFalse);
        expect(await storage.hasCache(keys[2]), isFalse);
        expect(await storage.hasCache(keys[3]), isFalse);
        expect(await storage.hasCache(keys[4]), isTrue);
      },
    );

    test('a half-written file does not count', () async {
      await put(key(2, 1));
      await File('${storage.download(key(2, 1)).path}.part').writeAsString('x');
      expect(await storage.hasDownload(key(2, 1)), isFalse);
    });

    test('md5 lists are read from EveryAyah\'s format', () {
      final sums = QuranAudioChecksums.parse(
        'd41d8cd98f00b204e9800998ecf8427e  002030.mp3\n'
        'D41D8CD98F00B204E9800998ECF8427F *./002031.mp3\n'
        'junk line\n',
      );
      expect(sums['002030.mp3'], 'd41d8cd98f00b204e9800998ecf8427e');
      expect(sums['002031.mp3'], 'd41d8cd98f00b204e9800998ecf8427f');
      expect(sums.length, 2);
    });
  });

  group('playback order', () {
    test(
      'download first, then cache, then the stream; streams stay as fallback',
      () async {
        final p = plan(2, 30, 2, 32);
        await storage.download(key(2, 30)).create(recursive: true);
        await storage.download(key(2, 30)).writeAsBytes([1, 2, 3]);
        await storage.cache(key(2, 31)).create(recursive: true);
        await storage.cache(key(2, 31)).writeAsBytes([1, 2, 3]);
        final r = await resolveQuranAudioPlan(p, storage);
        expect(r.downloaded, 1);
        expect(r.cached, 1);
        final c = r.plan.clips;
        expect(
          c[0].candidates.first.sourceId,
          QuranAudioCandidate.downloadSourceId,
        );
        expect(c[0].candidates.first.url.scheme, 'file');
        expect(c[0].candidates.length, 3);
        expect(
          c[1].candidates.first.sourceId,
          QuranAudioCandidate.cacheSourceId,
        );
        expect(c[2].candidates.first.sourceId, 'everyayah');
        expect(c[2].candidates.first.cacheFile, storage.cache(key(2, 32)).path);
        // The same address without the cache, then the fallback source.
        expect(c[2].candidates[1].cacheFile, isNull);
        expect(c[2].candidates[1].url, c[2].candidates[0].url);
        expect(c[2].candidates[2].sourceId, 'islamic-network');
        expect(c[2].candidates, hasLength(3));
        expect(r.plan.range, p.range);
      },
    );

    test(
      'offline, a missing file stops with an error instead of skipping',
      () async {
        final p = plan(2, 30, 2, 31);
        await storage.download(key(2, 30)).create(recursive: true);
        await storage.download(key(2, 30)).writeAsBytes([1]);
        final r = await resolveQuranAudioPlan(p, storage);
        final engine = FakeEngine();
        final c = QuranAudioController(engine);
        await c.start(r.plan);
        expect(engine.lastUrls.first, startsWith('file://'));
        engine.index.add(1);
        // Ayah 31 isn't on the phone and every stream fails (offline).
        for (var i = 0; i < r.plan.clips[1].candidates.length; i++) {
          engine.errors.add((index: 1, message: 'offline'));
          await pumpEventQueue();
        }
        expect(c.value.status, QuranAudioStatus.error);
        expect(c.value.index, 1);
        expect(c.value.skipped, isEmpty);
      },
    );

    test('a file deleted while playing falls back to the stream', () async {
      final p = plan(2, 30, 2, 30);
      await storage.download(key(2, 30)).create(recursive: true);
      await storage.download(key(2, 30)).writeAsBytes([1]);
      final r = await resolveQuranAudioPlan(p, storage);
      await storage.deleteSurah(key(2, 30).setId, 2);
      final engine = FakeEngine();
      final c = QuranAudioController(engine);
      await c.start(r.plan);
      engine.errors.add((index: 0, message: 'file not found'));
      await pumpEventQueue();
      expect(engine.lastUrls.first, mainUrl(2, 30));
      expect(c.value.status, isNot(QuranAudioStatus.error));
    });

    test('the engine is told where to keep a streamed file', () async {
      final r = await resolveQuranAudioPlan(plan(2, 30, 2, 30), storage);
      final engine = FakeEngine();
      await QuranAudioController(engine).start(r.plan);
      expect(engine.loads.last.items.single.cacheFile, isNotNull);
    });
  });

  group('pages', () {
    testWidgets('download a range, see it on the storage page, delete it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 3200) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      fetcher.serveRange(2, 30, 40);
      late QuranAudioDownloadManager m;
      await tester.runAsync(() async => m = await manager());
      final lib = QuranAudioLibrary(storage: storage, downloads: m);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            quranDataProvider.overrideWith((ref) async => quran),
            quranAudioHostProvider.overrideWithValue(FakeHost(FakeEngine())),
            quranAudioLibraryProvider.overrideWith((ref) async => lib),
          ],
          child: MaterialApp(
            locale: const Locale('bn'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamDark),
            home: const QuranAudioTestScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('audio-dl-range')));
        for (var i = 0; i < 200 && m.jobs.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        await settle(m);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(find.textContaining('নতুন নামবে ১১টা'), findsOneWidget);
      expect(find.textContaining('১১/১১'), findsOneWidget);

      // Audio UI batch 4: the storage page, then the saved list.
      Future<void> waitFor(Finder f, {bool gone = false}) async {
        for (
          var i = 0;
          i < 80 && (f.evaluate().isEmpty != gone);
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
      }

      await tester.tap(find.byKey(const Key('audio-open-storage')));
      await tester.pump(const Duration(milliseconds: 500));
      await waitFor(find.byKey(const Key('storage-chart')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('storage-chart')), findsOneWidget);
      await tester.tap(find.byKey(const Key('storage-manage')));
      await tester.pumpAndSettle();
      const row = Key('dl-saved-alafasy-64-2:30-2:40');
      await waitFor(find.byKey(row));
      await tester.pumpAndSettle();
      expect(find.byKey(row), findsOneWidget);
      expect(find.text('অফলাইনে প্রস্তুত'), findsOneWidget);

      await tester.tap(find.byKey(row));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dl-saved-delete')));
      await tester.pumpAndSettle();
      expect(find.text('১১টি ফাইল মুছে যাবে'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dl-delete-yes')));
      await tester.pump();
      await waitFor(find.byKey(row), gone: true);
      expect(find.byKey(row), findsNothing);
      expect(
        await tester.runAsync(() => storage.hasDownload(key(2, 30))),
        isFalse,
      );
      m.dispose();
    });
  });

  group('review fixes', () {
    List<File> leftovers() => storage.downloadsRoot.existsSync()
        ? storage.downloadsRoot
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.part') || f.path.endsWith('.src'))
              .toList()
        : const [];

    test('deleting a surah mid-download: nothing comes back', () async {
      fetcher.serveRange(2, 30, 35);
      fetcher.serveRange(3, 1, 2);
      // Surah 3's own bismillah file comes with it.
      final bismillah = plan(3, 1, 3, 1).clips.first;
      expect(bismillah.isBismillah, isTrue);
      fetcher.files[bismillah.candidates.first.url.toString()] = mp3('b3');
      fetcher.gate = Completer();
      fetcher.ignoreCancel = true;
      final m = await manager();
      await addRange(m, 2, 30, 35);
      await m.add(
        kind: QuranAudioDownloadKind.range,
        reciterId: 'alafasy',
        quality: _q,
        start: const QuranRef(3, 1),
        end: const QuranRef(3, 2),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(m.activeFiles, 3); // 2:30-32 in flight, the rest queued
      final before = m.beforeDelete((k) => k.surah == 2);
      // The transfers under way finish writing after the delete began.
      fetcher.gate!.complete();
      await before;
      await storage.deleteSurah(key(2, 30).setId, 2);
      await m.afterDelete();
      await settle(m);
      for (var a = 30; a <= 35; a++) {
        expect(await storage.hasDownload(key(2, a)), isFalse, reason: '$a');
      }
      expect(fetcher.fetched.where((u) => u.contains('/002')).length, 3);
      // Another download goes on.
      expect(await storage.hasDownload(key(3, 1)), isTrue);
      expect(await storage.hasDownload(key(3, 2)), isTrue);
      expect(m.jobs.where((j) => j.start.surah == 2), isEmpty);
      expect(leftovers(), isEmpty);

      // Nor after a restart.
      m.dispose();
      final m2 = await manager();
      await settle(m2);
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      expect(fetcher.fetched.where((u) => u.contains('/002')).length, 3);
    });

    test(
      'delete all while downloading leaves nothing and queues nothing',
      () async {
        fetcher.serveRange(2, 30, 40);
        fetcher.gate = Completer();
        fetcher.ignoreCancel = true;
        final m = await manager();
        await addRange(m, 2, 30, 40);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        final before = m.beforeDelete((_) => true);
        fetcher.gate!.complete();
        await before;
        await storage.deleteAllDownloads();
        await m.afterDelete();
        await settle(m);
        expect((await storage.downloadsUsage()).sets, isEmpty);
        expect(m.jobs, isEmpty);
        expect(m.queuedFiles, 0);
        expect(fetcher.fetched.length, 3);
        expect(
          jsonDecode(prefs.getString(QuranAudioDownloadManager.queueKey)!),
          isEmpty,
        );
      },
    );

    test('cancel while a transfer finishes does not create the file', () async {
      fetcher.serveRange(2, 30, 30);
      fetcher.gate = Completer();
      fetcher.ignoreCancel = true;
      final m = await manager();
      await addRange(m, 2, 30, 30);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await m.cancel(m.jobs.single.id);
      fetcher.gate!.complete();
      await settle(m);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(await storage.hasDownload(key(2, 30)), isFalse);
      expect(leftovers(), isEmpty);
    });

    for (final mode in ['fails', 'lies', 'corrupts']) {
      test('cache promotion that $mode falls back to downloading', () async {
        storage = _PromoteStorage(storage, mode);
        fetcher.serve(2, 30);
        fetcher.publishChecksums();
        final cached = storage.cache(key(2, 30));
        await cached.parent.create(recursive: true);
        await cached.writeAsBytes(fetcher.files[mainUrl(2, 30)]!);
        final m = await manager();
        await addRange(m, 2, 30, 30);
        await settle(m);
        expect(fetcher.fetched, [mainUrl(2, 30)]);
        expect(await storage.hasDownload(key(2, 30)), isTrue);
        expect(
          await storage.download(key(2, 30)).readAsBytes(),
          fetcher.files[mainUrl(2, 30)],
        );
        expect(m.jobs.single.status, QuranAudioJobStatus.done);
      });
    }

    test('Content-Range is read', () {
      expect(parseContentRange('bytes 500-1519/1520'), (
        start: 500,
        end: 1519,
        total: 1520,
      ));
      expect(parseContentRange('bytes */1520')?.total, 1520);
      expect(parseContentRange('bytes 0-9/*')?.total, isNull);
      expect(parseContentRange('bytes */*'), isNull);
      expect(parseContentRange('bytes 9-1/20'), isNull);
      expect(parseContentRange(null), isNull);
    });

    group('HTTP resume', () {
      late HttpServer server;
      late Uri url;
      late List<int> full;
      late File part;
      final ranges = <String?>[];
      late Future<void> Function(HttpRequest req) handle;
      HttpOverrides? overrides;

      setUp(() async {
        // The test binding answers every HttpClient with 400; this group
        // talks to a real local server.
        overrides = HttpOverrides.current;
        HttpOverrides.global = null;
        full = mp3('resume test');
        part = File('${tmp.path}/x.mp3.part');
        ranges.clear();
        server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        url = Uri.parse('http://127.0.0.1:${server.port}/002030.mp3');
        server.listen((req) async {
          ranges.add(req.headers.value(HttpHeaders.rangeHeader));
          await handle(req);
          await req.response.close();
        });
      });

      tearDown(() async {
        await server.close(force: true);
        HttpOverrides.global = overrides;
      });

      Future<void> whole(HttpRequest req) async {
        req.response.contentLength = full.length;
        req.response.add(full);
      }

      Future<int?> fetch() => HttpQuranAudioFetcher().fetch(
        url,
        part,
        resume: true,
        cancel: QuranFetchCancel(),
      );

      test('a correct 206 is appended', () async {
        await part.writeAsBytes(full.sublist(0, 500));
        handle = (req) async {
          final res = req.response..statusCode = 206;
          res.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes 500-${full.length - 1}/${full.length}',
          );
          res.contentLength = full.length - 500;
          res.add(full.sublist(500));
        };
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
        expect(ranges, ['bytes=500-']);
      });

      test('a 206 for another range starts over', () async {
        await part.writeAsBytes(full.sublist(0, 500));
        handle = (req) async {
          if (req.headers.value(HttpHeaders.rangeHeader) == null) {
            return whole(req);
          }
          final res = req.response..statusCode = 206;
          res.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes 0-${full.length - 1}/${full.length}',
          );
          res.contentLength = full.length;
          res.add(full);
        };
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
        expect(ranges, ['bytes=500-', null]);
      });

      test('a 206 without Content-Range starts over', () async {
        await part.writeAsBytes(full.sublist(0, 500));
        handle = (req) async {
          if (req.headers.value(HttpHeaders.rangeHeader) == null) {
            return whole(req);
          }
          req.response.statusCode = 206;
          req.response.add(full.sublist(500));
        };
        await fetch();
        expect(await part.readAsBytes(), full);
        expect(ranges.length, 2);
      });

      test('416 counts as whole only when the size matches', () async {
        await part.writeAsBytes(full);
        handle = (req) async {
          req.response.statusCode = 416;
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes */${full.length}',
          );
        };
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
        expect(ranges.length, 1);
      });

      test('416 with another size starts over', () async {
        // Longer than the real file (e.g. joined wrongly before).
        await part.writeAsBytes([...full, 1, 2, 3]);
        handle = (req) async {
          if (req.headers.value(HttpHeaders.rangeHeader) == null) {
            return whole(req);
          }
          req.response.statusCode = 416;
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes */${full.length}',
          );
        };
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
        expect(ranges.length, 2);
      });

      test('416 without Content-Range starts over', () async {
        await part.writeAsBytes(full.sublist(0, 700));
        handle = (req) async {
          if (req.headers.value(HttpHeaders.rangeHeader) == null) {
            return whole(req);
          }
          req.response.statusCode = 416;
        };
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
      });

      test('a 200 to a resume request replaces the partial file', () async {
        await part.writeAsBytes(List.filled(500, 7));
        handle = whole;
        expect(await fetch(), full.length);
        expect(await part.readAsBytes(), full);
      });
    });
  });
}

/// Storage whose cache copy fails, claims success without a file, or
/// copies the wrong bytes.
class _PromoteStorage extends QuranAudioStorage {
  _PromoteStorage(QuranAudioStorage s, this.mode)
    : super(downloadsRoot: s.downloadsRoot, cacheRoot: s.cacheRoot);

  final String mode;

  @override
  Future<bool> promoteCache(QuranAudioFileKey key) async {
    switch (mode) {
      case 'fails':
        return false;
      case 'lies':
        return true;
      default:
        final f = download(key);
        await f.parent.create(recursive: true);
        await f.writeAsBytes(mp3('wrong bytes'));
        return true;
    }
  }
}
