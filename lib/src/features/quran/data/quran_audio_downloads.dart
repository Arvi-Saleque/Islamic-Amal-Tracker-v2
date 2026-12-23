import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import 'quran_audio_storage.dart';

/// Quran audio downloads, Phase 2 (docs/notes/quran-audio-phase2.md).
///
/// * A download asks for a range (ayah, range, surah, whole Quran) of one
///   reciter at one quality. It is turned into files
///   ([QuranAudioFileKey]); a file already on the phone, or already in the
///   queue for another download, is never fetched again.
/// * The queue is saved, so it carries on after the app was closed. It
///   only runs while the app's process lives (no background worker yet).
/// * Each file is written to `name.part`, checked (size, MP3 header and
///   EveryAyah's published md5), then renamed. A fallback source's file is
///   kept only when its md5 matches the published one.
/// * Downloads never touch the player, alarms or reminders.

/// What kind of network the phone has now.
enum QuranNetKind { none, wifi, mobile, other }

abstract class QuranAudioNetwork {
  Future<QuranNetKind> current();
  Stream<QuranNetKind> get changes;
}

class ConnectivityQuranAudioNetwork implements QuranAudioNetwork {
  final _connectivity = Connectivity();

  static QuranNetKind _kind(List<ConnectivityResult> r) {
    if (r.contains(ConnectivityResult.wifi) ||
        r.contains(ConnectivityResult.ethernet)) {
      return QuranNetKind.wifi;
    }
    if (r.contains(ConnectivityResult.mobile)) return QuranNetKind.mobile;
    if (r.every((e) => e == ConnectivityResult.none)) return QuranNetKind.none;
    return QuranNetKind.other;
  }

  @override
  Future<QuranNetKind> current() async {
    try {
      return _kind(await _connectivity.checkConnectivity());
    } on Object {
      return QuranNetKind.other;
    }
  }

  @override
  Stream<QuranNetKind> get changes =>
      _connectivity.onConnectivityChanged.map(_kind);
}

/// A failed fetch. [retry] false: the address will not work (e.g. 404).
class QuranFetchException implements Exception {
  const QuranFetchException(this.message, {this.retry = true});

  final String message;
  final bool retry;

  @override
  String toString() => message;
}

/// Stops a fetch that is under way.
class QuranFetchCancel {
  bool _cancelled = false;
  final _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final l in _listeners) {
      l();
    }
  }

  void onCancel(void Function() l) => _listeners.add(l);
}

abstract class QuranAudioFetcher {
  /// Writes [url] into [part], going on from its current length when
  /// [resume] is true and the server allows it. Returns the full size the
  /// server announced (null if it said none).
  Future<int?> fetch(
    Uri url,
    File part, {
    required bool resume,
    required QuranFetchCancel cancel,
    void Function(int received, int? total)? onProgress,
  });

  /// A small text file (checksums); null when it can't be had.
  Future<String?> text(Uri url);
}

class HttpQuranAudioFetcher implements QuranAudioFetcher {
  HttpQuranAudioFetcher() : _client = HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 20);
    _client.idleTimeout = const Duration(seconds: 15);
    _client.userAgent = 'AmalTracker-Quran/1.0';
  }

  final HttpClient _client;

  @override
  Future<int?> fetch(
    Uri url,
    File part, {
    required bool resume,
    required QuranFetchCancel cancel,
    void Function(int received, int? total)? onProgress,
  }) async {
    var from = 0;
    if (resume && await part.exists()) from = await part.length();
    final resuming = from > 0;
    final HttpClientRequest req;
    try {
      req = await _client.getUrl(url);
    } on Object catch (e) {
      throw QuranFetchException('network: $e');
    }
    if (from > 0) req.headers.set(HttpHeaders.rangeHeader, 'bytes=$from-');
    cancel.onCancel(() => req.abort());
    final HttpClientResponse res;
    try {
      res = await req.close().timeout(const Duration(seconds: 30));
    } on Object catch (e) {
      throw QuranFetchException('network: $e');
    }
    final range = parseContentRange(
      res.headers.value(HttpHeaders.contentRangeHeader),
    );
    if (res.statusCode == 416 && resuming) {
      await res.drain<void>().catchError((Object _) {});
      // Whole already only if the server says its file is exactly this
      // long; the caller still checks size and md5. Otherwise start over.
      if (range?.total == from) return from;
      return _restart(url, part, cancel, onProgress);
    }
    if (res.statusCode != 200 && res.statusCode != 206) {
      await res.drain<void>().catchError((Object _) {});
      throw QuranFetchException(
        'HTTP ${res.statusCode}',
        retry: res.statusCode >= 500 || res.statusCode == 429,
      );
    }
    if (res.statusCode == 206) {
      // Append only when the server sends exactly the rest of the file.
      final ok =
          range != null &&
          range.start == from &&
          (range.total == null || range.end < range.total!) &&
          (res.contentLength < 0 ||
              res.contentLength == range.end - range.start + 1);
      if (!ok) {
        await res.drain<void>().catchError((Object _) {});
        if (!resuming) {
          throw const QuranFetchException('bad partial response');
        }
        return _restart(url, part, cancel, onProgress);
      }
    }
    final append = res.statusCode == 206 && from > 0;
    if (!append) from = 0;
    final length = res.contentLength;
    final total = res.statusCode == 206 && range?.total != null
        ? range!.total
        : (length < 0 ? null : length + from);
    await part.parent.create(recursive: true);
    final sink = part.openWrite(
      mode: append ? FileMode.append : FileMode.write,
    );
    var received = from;
    try {
      await for (final chunk in res.timeout(const Duration(seconds: 30))) {
        if (cancel.isCancelled) break;
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
    } on FileSystemException {
      rethrow;
    } on Object catch (e) {
      if (!cancel.isCancelled) throw QuranFetchException('network: $e');
    } finally {
      await sink.close().catchError((Object _) {});
    }
    if (cancel.isCancelled) throw const QuranFetchException('cancelled');
    return total;
  }

  /// Drops the partial file and fetches the whole file again.
  Future<int?> _restart(
    Uri url,
    File part,
    QuranFetchCancel cancel,
    void Function(int received, int? total)? onProgress,
  ) async {
    if (await part.exists()) await part.delete();
    return fetch(
      url,
      part,
      resume: false,
      cancel: cancel,
      onProgress: onProgress,
    );
  }

  @override
  Future<String?> text(Uri url) async {
    try {
      final req = await _client.getUrl(url);
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        await res.drain<void>();
        return null;
      }
      return await res.transform(utf8.decoder).join();
    } on Object {
      return null;
    }
  }
}

/// `Content-Range: bytes START-END/TOTAL` or `bytes */TOTAL` (TOTAL may
/// be `*`). Null when missing or malformed.
({int start, int end, int? total})? parseContentRange(String? value) {
  if (value == null) return null;
  final m = RegExp(
    r'^\s*bytes\s+(?:(\d+)-(\d+)|\*)/(\d+|\*)\s*$',
    caseSensitive: false,
  ).firstMatch(value);
  if (m == null) return null;
  final total = m.group(3) == '*' ? null : int.parse(m.group(3)!);
  if (m.group(1) == null) {
    return total == null ? null : (start: -1, end: -1, total: total);
  }
  final start = int.parse(m.group(1)!), end = int.parse(m.group(2)!);
  if (end < start) return null;
  return (start: start, end: end, total: total);
}

/// The progress notification (no sound; nothing happens on a tap).
abstract class QuranDownloadNotifier {
  Future<void> show({
    required String title,
    required int done,
    required int total,
  });
  Future<void> clear();
}

class LocalQuranDownloadNotifier implements QuranDownloadNotifier {
  static const id = 74021;
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<void> show({
    required String title,
    required int done,
    required int total,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: '$done / $total',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'com.amaltracker.app.quran_audio_downloads',
            'কুরআন অডিও ডাউনলোড',
            channelDescription: 'তিলাওয়াতের ফাইল নামানোর অগ্রগতি',
            icon: 'ic_stat_notification',
            importance: Importance.low,
            priority: Priority.low,
            category: AndroidNotificationCategory.progress,
            showProgress: true,
            maxProgress: total,
            progress: done,
            onlyAlertOnce: true,
            silent: true,
            ongoing: true,
            autoCancel: false,
            showWhen: false,
          ),
        ),
      );
    } on Object {
      // Notifications off: the page still shows the progress.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _plugin.cancel(id: id);
    } on Object {
      // nothing to clear
    }
  }
}

enum QuranAudioJobStatus {
  /// Waiting for a free slot or files in progress.
  active,

  /// Paused by the listener.
  paused,

  /// Every file is on the phone.
  done,

  /// Some files failed; the rest are done. Retry asks again.
  failed,
}

/// Why nothing is downloading right now although files are left.
enum QuranAudioWait { none, offline, waitingWifi, storageFull }

/// One download the listener asked for.
class QuranAudioJob {
  QuranAudioJob({
    required this.id,
    required this.kind,
    required this.reciterId,
    required this.quality,
    required this.start,
    required this.end,
    required this.keys,
    this.paused = false,
    this.playlistId,
  });

  final String id;
  final QuranAudioDownloadKind kind;

  /// For a playlist download (Playlist Phase 04): the playlist it was
  /// asked for. [keys] are then the playlist's files when it was asked
  /// (a fixed copy: later edits to the playlist don't change it).
  final String? playlistId;
  final String reciterId;
  final QuranAudioQuality quality;
  final QuranRef start;
  final QuranRef end;
  final List<QuranAudioFileKey> keys;
  bool paused;

  /// Filled by the manager.
  int doneFiles = 0;
  int failedFiles = 0;
  int bytes = 0;
  String? lastError;

  int get totalFiles => keys.length;

  QuranAudioJobStatus get status {
    if (doneFiles >= totalFiles) return QuranAudioJobStatus.done;
    if (paused) return QuranAudioJobStatus.paused;
    if (failedFiles > 0 && doneFiles + failedFiles >= totalFiles) {
      return QuranAudioJobStatus.failed;
    }
    return QuranAudioJobStatus.active;
  }

  Map<String, Object> toJson() => {
    'id': id,
    'kind': kind.name,
    'reciter': reciterId,
    'kbps': quality.kbps,
    'start': '${start.surah}:${start.ayah}',
    'end': '${end.surah}:${end.ayah}',
    'paused': paused,
    if (kind == QuranAudioDownloadKind.playlist) ...{
      'playlist': ?playlistId,
      'keys': [for (final k in keys) k.relativePath],
    },
  };
}

/// Where one file stands in the queue.
enum QuranAudioItemState { queued, downloading, failed }

class _Item {
  _Item(this.key);

  final QuranAudioFileKey key;
  final Set<String> jobs = {};
  QuranAudioItemState state = QuranAudioItemState.queued;
  int attempts = 0;
  DateTime? notBefore;
  QuranFetchCancel? cancel;
  int received = 0;
  String? error;

  /// Completes when the run under way has fully stopped (no more writes).
  Future<void>? running;
}

/// What adding a download did, for the page to say.
class QuranAudioAddResult {
  const QuranAudioAddResult({
    required this.total,
    required this.alreadyOnPhone,
    required this.alreadyQueued,
    required this.newFiles,
    this.job,
  });

  final int total;
  final int alreadyOnPhone;
  final int alreadyQueued;
  final int newFiles;

  /// Null when nothing was left to fetch.
  final QuranAudioJob? job;
}

class QuranAudioDownloadManager extends ChangeNotifier {
  QuranAudioDownloadManager({
    required this.storage,
    required this.data,
    required QuranAudioFetcher fetcher,
    required QuranAudioNetwork network,
    required SharedPreferences prefs,
    QuranAudioChecksums? checksums,
    QuranDownloadNotifier? notifier,
    List<QuranAudioSource> sources = quranAudioSources,
    this.concurrency = 3,
    this.maxAttempts = 3,
    this.retryDelay = const Duration(seconds: 3),
    DateTime Function()? now,
  }) : _fetcher = fetcher,
       _network = network,
       _prefs = prefs,
       _sources = sources,
       _notifier = notifier,
       _now = now ?? DateTime.now,
       checksums =
           checksums ??
           QuranAudioChecksums(
             dir: Directory('${storage.downloadsRoot.path}/../checksums'),
             fetchText: fetcher.text,
           );

  static const queueKey = 'quran_audio_download_queue_v1';
  static const wifiOnlyKey = 'quran_audio_wifi_only_v1';
  static const cacheLimitKey = 'quran_audio_cache_limit_mb_v1';
  static const defaultCacheLimitMb = 100;

  /// Above this, a download on mobile data is asked about first.
  static const largeBytes = 50 * 1000 * 1000;

  final QuranAudioStorage storage;
  final QuranData data;
  final QuranAudioChecksums checksums;
  final QuranAudioFetcher _fetcher;
  final QuranAudioNetwork _network;
  final SharedPreferences _prefs;
  final List<QuranAudioSource> _sources;
  final QuranDownloadNotifier? _notifier;
  final DateTime Function() _now;
  final int concurrency;
  final int maxAttempts;
  final Duration retryDelay;

  final List<QuranAudioJob> _jobs = [];
  final Map<String, _Item> _items = {};
  QuranNetKind _net = QuranNetKind.other;
  QuranAudioWait _wait = QuranAudioWait.none;
  StreamSubscription<QuranNetKind>? _netSub;
  Timer? _retryTimer;
  bool _started = false;
  bool _disposed = false;
  int _seq = 0;
  Future<void>? _restoring;

  List<QuranAudioJob> get jobs => List.unmodifiable(_jobs);
  QuranAudioWait get wait => _wait;
  QuranNetKind get network => _net;
  bool get wifiOnly => _prefs.getBool(wifiOnlyKey) ?? true;
  int get cacheLimitMb => _prefs.getInt(cacheLimitKey) ?? defaultCacheLimitMb;
  int get cacheLimitBytes => cacheLimitMb * 1000 * 1000;

  int get activeFiles => _items.values
      .where((i) => i.state == QuranAudioItemState.downloading)
      .length;

  int get queuedFiles =>
      _items.values.where((i) => i.state != QuranAudioItemState.failed).length;

  /// Loads the saved queue and starts it. Safe to call more than once.
  Future<void> open() => _restoring ??= _start();

  Future<void> _start() async {
    _started = true;
    _net = await _network.current();
    _netSub = _network.changes.listen((n) {
      final was = _net;
      _net = n;
      if (n != was) {
        // A switch (e.g. Wi-Fi to mobile) stops what runs on the old one
        // only if the new one is not allowed; otherwise it goes on.
        if (!_allowed) _abortRunning();
        _pump();
      }
    });
    final raw = _prefs.getString(queueKey);
    if (raw != null) {
      try {
        for (final j
            in (jsonDecode(raw) as List).cast<Map<String, Object?>>()) {
          final job = await _jobFromJson(j);
          if (job != null) await _attach(job, save: false);
        }
      } on Object {
        // A broken saved queue is dropped rather than blocking downloads.
      }
    }
    // Leftover .part files whose download is no longer asked for.
    await _cleanOrphanParts();
    await _save();
    _pump();
  }

  Future<QuranAudioJob?> _jobFromJson(Map<String, Object?> j) async {
    QuranRef? ref(Object? s) {
      final p = '$s'.split(':');
      if (p.length != 2) return null;
      final a = int.tryParse(p[0]), b = int.tryParse(p[1]);
      return a == null || b == null ? null : QuranRef(a, b);
    }

    final start = ref(j['start']), end = ref(j['end']);
    final quality = QuranAudioQuality.values
        .where((q) => q.kbps == j['kbps'])
        .firstOrNull;
    final kind = QuranAudioDownloadKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    final reciter = j['reciter'];
    if (start == null || end == null || quality == null || kind == null) {
      return null;
    }
    if (reciter is! String) return null;
    final List<QuranAudioFileKey> keys;
    if (kind == QuranAudioDownloadKind.playlist) {
      // A playlist download keeps its own list of files (only of its
      // recording; anything else saved there is dropped).
      final raw = j['keys'];
      keys = [
        if (raw is List)
          for (final r in raw)
            if (QuranAudioFileKey.parse('$r') case final k?)
              if (k.reciterId == reciter && k.quality == quality) k,
      ];
    } else {
      keys = quranAudioKeysFor(
        data: data,
        reciterId: reciter,
        quality: quality,
        start: start,
        end: end,
      );
    }
    if (keys.isEmpty) return null;
    final playlist = j['playlist'];
    return QuranAudioJob(
      id: '${j['id']}',
      kind: kind,
      reciterId: reciter,
      quality: quality,
      start: start,
      end: end,
      keys: keys,
      paused: j['paused'] == true,
      playlistId: playlist is String ? playlist : null,
    );
  }

  Future<void> _save() async {
    final open = _jobs.where((j) => j.status != QuranAudioJobStatus.done);
    await _prefs.setString(
      queueKey,
      jsonEncode([for (final j in open) j.toJson()]),
    );
  }

  Future<void> setWifiOnly(bool value) async {
    await _prefs.setBool(wifiOnlyKey, value);
    if (!_allowed) _abortRunning();
    _pump();
  }

  Future<void> setCacheLimitMb(int mb) async {
    await _prefs.setInt(cacheLimitKey, mb);
    await storage.evictCache(cacheLimitBytes);
    notifyListeners();
  }

  bool get _allowed => switch (_net) {
    QuranNetKind.none => false,
    QuranNetKind.mobile => !wifiOnly,
    QuranNetKind.wifi || QuranNetKind.other => true,
  };

  /// True when the page should ask before a download this big starts on
  /// mobile data.
  bool needsMobileDataQuestion(int estimateBytes) =>
      _net == QuranNetKind.mobile && !wifiOnly && estimateBytes >= largeBytes;

  /// The files a download would need and how many are already here.
  Future<({int total, int onPhone, int estimate})> preview({
    required String reciterId,
    required QuranAudioQuality quality,
    required QuranRef start,
    required QuranRef end,
  }) async {
    final keys = quranAudioKeysFor(
      data: data,
      reciterId: reciterId,
      quality: quality,
      start: start,
      end: end,
    );
    var onPhone = 0;
    for (final k in keys) {
      if (await storage.hasDownload(k)) onPhone++;
    }
    return (
      total: keys.length,
      onPhone: onPhone,
      estimate: quranAudioEstimateBytes(keys.length - onPhone, quality),
    );
  }

  /// Asks for a download. Files already on the phone or already queued
  /// are not fetched again.
  Future<QuranAudioAddResult> add({
    required QuranAudioDownloadKind kind,
    required String reciterId,
    required QuranAudioQuality quality,
    required QuranRef start,
    required QuranRef end,
  }) async {
    await open();
    final keys = quranAudioKeysFor(
      data: data,
      reciterId: reciterId,
      quality: quality,
      start: start,
      end: end,
    );
    var onPhone = 0, queued = 0;
    for (final k in keys) {
      if (await storage.hasDownload(k)) {
        onPhone++;
      } else if (_items.containsKey(k.id)) {
        queued++;
      }
    }
    final fresh = keys.length - onPhone - queued;
    if (keys.isEmpty || onPhone == keys.length) {
      return QuranAudioAddResult(
        total: keys.length,
        alreadyOnPhone: onPhone,
        alreadyQueued: 0,
        newFiles: 0,
      );
    }
    final job = QuranAudioJob(
      id: '${_now().microsecondsSinceEpoch}-${_seq++}',
      kind: kind,
      reciterId: reciterId,
      quality: quality,
      start: start,
      end: end,
      keys: keys,
    );
    await _attach(job, save: true);
    _pump();
    return QuranAudioAddResult(
      total: keys.length,
      alreadyOnPhone: onPhone,
      alreadyQueued: queued,
      newFiles: fresh,
      job: job,
    );
  }

  /// Asks for exactly [keys] (Playlist Phase 04: a playlist's unique
  /// files, all of one recording). Files already on the phone or already
  /// queued by any download are not fetched again; a file shared with
  /// another download is fetched once for both. [playlistId] names the
  /// playlist it is for.
  Future<QuranAudioAddResult> addKeys({
    required String reciterId,
    required QuranAudioQuality quality,
    required List<QuranAudioFileKey> keys,
    required String playlistId,
  }) async {
    await open();
    final unique = [
      ...{
        for (final k in keys)
          if (k.reciterId == reciterId && k.quality == quality) k,
      },
    ];
    var onPhone = 0, queued = 0;
    for (final k in unique) {
      if (await storage.hasDownload(k)) {
        onPhone++;
      } else if (_items.containsKey(k.id)) {
        queued++;
      }
    }
    if (unique.isEmpty || onPhone == unique.length) {
      return QuranAudioAddResult(
        total: unique.length,
        alreadyOnPhone: onPhone,
        alreadyQueued: 0,
        newFiles: 0,
      );
    }
    QuranRef refOf(QuranAudioFileKey k) =>
        k.isBismillah ? QuranRef(k.surah, 1) : QuranRef(k.surah, k.ayah);
    final sorted = [...unique]..sort();
    final job = QuranAudioJob(
      id: '${_now().microsecondsSinceEpoch}-${_seq++}',
      kind: QuranAudioDownloadKind.playlist,
      reciterId: reciterId,
      quality: quality,
      start: refOf(sorted.first),
      end: refOf(sorted.last),
      keys: unique,
      playlistId: playlistId,
    );
    await _attach(job, save: true);
    _pump();
    return QuranAudioAddResult(
      total: unique.length,
      alreadyOnPhone: onPhone,
      alreadyQueued: queued,
      newFiles: unique.length - onPhone - queued,
      job: job,
    );
  }

  /// Where each file of [keys] stands in the queue (absent: not queued).
  Map<QuranAudioFileKey, QuranAudioItemState> itemStates(
    Iterable<QuranAudioFileKey> keys,
  ) => {
    for (final k in keys)
      if (_items[k.id] case final item?) k: item.state,
  };

  Future<void> _attach(QuranAudioJob job, {required bool save}) async {
    _jobs.add(job);
    for (final k in job.keys) {
      if (await storage.hasDownload(k)) continue;
      _items.putIfAbsent(k.id, () => _Item(k)).jobs.add(job.id);
    }
    await _recount();
    if (save) await _save();
  }

  Future<void> _recount() async {
    for (final job in _jobs) {
      var done = 0, failed = 0;
      for (final k in job.keys) {
        final item = _items[k.id];
        if (item == null) {
          done++;
        } else if (item.state == QuranAudioItemState.failed) {
          failed++;
        }
      }
      job.doneFiles = done;
      job.failedFiles = failed;
    }
    notifyListeners();
  }

  bool _wanted(_Item item) => item.jobs.any((id) {
    final job = _jobs.where((j) => j.id == id).firstOrNull;
    return job != null && !job.paused;
  });

  void _pump() {
    if (_disposed || !_started || _deleting > 0) return;
    final left = _items.values.where(
      (i) => i.state == QuranAudioItemState.queued && _wanted(i),
    );
    if (left.isEmpty && activeFiles == 0) {
      _setWait(QuranAudioWait.none);
      _updateNotification();
      return;
    }
    if (_wait == QuranAudioWait.storageFull) {
      _updateNotification();
      return;
    }
    if (!_allowed) {
      _setWait(
        _net == QuranNetKind.none
            ? QuranAudioWait.offline
            : QuranAudioWait.waitingWifi,
      );
      _updateNotification();
      return;
    }
    _setWait(QuranAudioWait.none);
    final now = _now();
    for (final item in left.toList()) {
      if (activeFiles >= concurrency) break;
      if (item.notBefore != null && item.notBefore!.isAfter(now)) continue;
      unawaited(_run(item));
    }
    final later = _items.values
        .where(
          (i) =>
              i.state == QuranAudioItemState.queued &&
              i.notBefore != null &&
              i.notBefore!.isAfter(now),
        )
        .map((i) => i.notBefore!)
        .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    _retryTimer?.cancel();
    if (later != null) {
      _retryTimer = Timer(later.difference(now), _pump);
    }
    _updateNotification();
    notifyListeners();
  }

  void _setWait(QuranAudioWait w) {
    if (_wait == w) return;
    _wait = w;
    notifyListeners();
  }

  void _abortRunning({bool Function(_Item)? where}) {
    for (final item in _items.values) {
      if (item.state == QuranAudioItemState.downloading &&
          (where == null || where(item))) {
        item.cancel?.cancel();
      }
    }
  }

  List<(QuranAudioSource, Uri)> _urls(QuranAudioFileKey key) {
    final out = <(QuranAudioSource, Uri)>[];
    for (final s in _sources) {
      if (!s.supports(key.reciterId, key.quality)) continue;
      final Uri? url;
      if (key.isBismillah) {
        url = s.bismillahUrl(key.reciterId, key.quality, key.surah);
      } else {
        final ref = QuranRef(key.surah, key.ayah);
        url = s.ayahUrl(key.reciterId, key.quality, ref, data.indexOf(ref) + 1);
      }
      if (url != null) out.add((s, url));
    }
    return out;
  }

  Future<void> _run(_Item item) {
    final done = Completer<void>();
    item.running = done.future;
    return _runOnce(item).whenComplete(() {
      item.running = null;
      done.complete();
    });
  }

  Future<void> _runOnce(_Item item) async {
    item.state = QuranAudioItemState.downloading;
    item.cancel = QuranFetchCancel();
    item.received = 0;
    notifyListeners();
    final key = item.key;
    try {
      final outcome = await _fetchOne(item);
      if (outcome == null && identical(_items[key.id], item)) {
        // done
        _items.remove(key.id);
      }
    } on FileSystemException catch (e) {
      if (e.osError?.errorCode == 28 || '${e.osError}'.contains('No space')) {
        item.state = QuranAudioItemState.queued;
        item.error = 'storage full';
        _wait = QuranAudioWait.storageFull;
        _abortRunning();
      } else {
        _failed(item, 'file: ${e.message}', retry: true);
      }
    } on Object catch (e) {
      _failed(item, '$e', retry: true);
    } finally {
      if (item.state == QuranAudioItemState.downloading) {
        item.state = QuranAudioItemState.queued;
      }
      item.cancel = null;
    }
    await _recount();
    await _save();
    _pump();
  }

  void _failed(_Item item, String error, {required bool retry}) {
    item.error = error;
    item.attempts++;
    for (final id in item.jobs) {
      _jobs.where((j) => j.id == id).firstOrNull?.lastError = error;
    }
    if (retry && item.attempts < maxAttempts) {
      item.state = QuranAudioItemState.queued;
      item.notBefore = _now().add(retryDelay * math.pow(2, item.attempts - 1));
    } else {
      item.state = QuranAudioItemState.failed;
    }
  }

  /// Fetches one file. Returns null when it is on the phone; otherwise the
  /// item's state says why not.
  Future<String?> _fetchOne(_Item item) async {
    final key = item.key;
    if (await storage.hasDownload(key)) return null;
    final expected = await checksums.md5For(key);
    final dst = storage.download(key);
    // A file the player kept while streaming: reuse it if it checks out,
    // and only count it once the permanent copy is there and checks out
    // too; otherwise download it.
    if (expected != null && await storage.hasCache(key)) {
      if (await md5OfFile(storage.cache(key)) == expected) {
        if (item.cancel!.isCancelled) return 'cancelled';
        final promoted = await storage.promoteCache(key);
        if (promoted &&
            await storage.hasDownload(key) &&
            await md5OfFile(dst) == expected) {
          return null;
        }
        await _deleteQuiet(dst);
      }
    }
    final part = File('${dst.path}.part');
    final src = File('${dst.path}.src');
    final urls = _urls(key);
    if (urls.isEmpty) {
      _failed(item, 'no source', retry: false);
      return 'no source';
    }
    String? lastError;
    var retryable = false;
    for (final (i, (source, url)) in urls.indexed) {
      if (item.cancel!.isCancelled) break;
      final isMain = i == 0;
      // A fallback file is kept only if it is the published file itself.
      if (!isMain && expected == null) {
        lastError = _join(lastError, '${source.id}: no checksum to verify');
        continue;
      }
      final sameSource =
          await src.exists() && (await src.readAsString()) == source.id;
      if (!sameSource && await part.exists()) await part.delete();
      await part.parent.create(recursive: true);
      await src.writeAsString(source.id);
      int? total;
      try {
        total = await _fetcher.fetch(
          url,
          part,
          resume: sameSource,
          cancel: item.cancel!,
          onProgress: (r, t) {
            item.received = r;
          },
        );
      } on QuranFetchException catch (e) {
        if (item.cancel!.isCancelled) {
          if (!identical(_items[key.id], item)) {
            await _deleteQuiet(part);
            await _deleteQuiet(src);
          }
          return 'cancelled';
        }
        lastError = _join(lastError, '${source.id}: ${e.message}');
        retryable = retryable || e.retry;
        continue;
      }
      final problem = await _check(part, total, expected);
      if (problem != null) {
        await _deleteQuiet(part);
        lastError = _join(lastError, '${source.id}: $problem');
        retryable = true;
        continue;
      }
      // Paused, cancelled or deleted meanwhile: never (re)create the file.
      if (item.cancel!.isCancelled) {
        if (!identical(_items[key.id], item)) {
          await _deleteQuiet(part);
          await _deleteQuiet(src);
        }
        return 'cancelled';
      }
      await part.rename(dst.path);
      await _deleteQuiet(src);
      for (final id in item.jobs) {
        final job = _jobs.where((j) => j.id == id).firstOrNull;
        if (job != null) job.bytes += await dst.length();
      }
      return null;
    }
    if (item.cancel!.isCancelled) return 'cancelled';
    _failed(item, lastError ?? 'failed', retry: retryable);
    return lastError;
  }

  static String _join(String? a, String b) => a == null ? b : '$a; $b';

  /// Why the downloaded file is not good, or null.
  static Future<String?> _check(File part, int? total, String? md5) async {
    if (!await part.exists()) return 'missing';
    final size = await part.length();
    if (total != null && size != total) return 'incomplete $size/$total';
    if (size < 1024) return 'too small ($size B)';
    final raf = await part.open();
    final head = await raf.read(4);
    await raf.close();
    if (!looksLikeMp3(head)) return 'not an MP3';
    if (md5 != null && await md5OfFile(part) != md5) return 'checksum mismatch';
    return null;
  }

  static Future<void> _deleteQuiet(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } on FileSystemException {
      // ignore
    }
  }

  Future<void> _cleanOrphanParts() async {
    final root = storage.downloadsRoot;
    if (!await root.exists()) return;
    await for (final e in root.list(recursive: true)) {
      if (e is! File) continue;
      final p = e.path;
      final isPart = p.endsWith('.mp3.part');
      final isSrc = p.endsWith('.mp3.src');
      if (!isPart && !isSrc) continue;
      final mp3 = p.substring(0, p.length - (isPart ? 5 : 4));
      final key = QuranAudioFileKey.parse(mp3.substring(root.path.length + 1));
      if (key == null || !_items.containsKey(key.id)) await _deleteQuiet(e);
    }
  }

  QuranAudioJob? _job(String id) => _jobs.where((j) => j.id == id).firstOrNull;

  Future<void> pause(String jobId) async {
    final job = _job(jobId);
    if (job == null) return;
    job.paused = true;
    _abortRunning(where: (i) => i.jobs.contains(jobId) && !_wanted(i));
    await _save();
    await _recount();
    _pump();
  }

  Future<void> resume(String jobId) async {
    final job = _job(jobId);
    if (job == null) return;
    job.paused = false;
    if (_wait == QuranAudioWait.storageFull) _wait = QuranAudioWait.none;
    await _save();
    await _recount();
    _pump();
  }

  /// Removes the download from the queue. Files already finished stay.
  Future<void> cancel(String jobId) async {
    final job = _job(jobId);
    if (job == null) return;
    _jobs.remove(job);
    for (final item in _items.values.toList()) {
      item.jobs.remove(jobId);
      if (item.jobs.isEmpty) {
        item.cancel?.cancel();
        _items.remove(item.key.id);
        final dst = storage.download(item.key);
        await _deleteQuiet(File('${dst.path}.part'));
        await _deleteQuiet(File('${dst.path}.src'));
      }
    }
    await _save();
    await _recount();
    _pump();
  }

  /// Asks again for the files that failed (and anything left).
  Future<void> retry(String jobId) async {
    final job = _job(jobId);
    if (job == null) return;
    job.paused = false;
    job.lastError = null;
    if (_wait == QuranAudioWait.storageFull) _wait = QuranAudioWait.none;
    for (final k in job.keys) {
      final item = _items[k.id];
      if (item != null && item.state == QuranAudioItemState.failed) {
        item
          ..state = QuranAudioItemState.queued
          ..attempts = 0
          ..notBefore = null
          ..error = null;
      }
    }
    await _save();
    await _recount();
    _pump();
  }

  /// Takes finished downloads off the list.
  Future<void> clearFinished() async {
    _jobs.removeWhere((j) => j.status == QuranAudioJobStatus.done);
    await _save();
    notifyListeners();
  }

  /// Files being fetched right now (for the page), with bytes so far.
  List<({QuranAudioFileKey key, int received, String? error})> get running => [
    for (final i in _items.values)
      if (i.state == QuranAudioItemState.downloading)
        (key: i.key, received: i.received, error: i.error),
  ];

  /// Files of [jobId] that failed, with why.
  List<({QuranAudioFileKey key, String? error})> failedOf(String jobId) => [
    for (final i in _items.values)
      if (i.state == QuranAudioItemState.failed && i.jobs.contains(jobId))
        (key: i.key, error: i.error),
  ];

  int _deleting = 0;

  /// Before files are deleted. Nothing new starts until [afterDelete].
  /// Every download that includes a file being deleted is removed (so
  /// none of it comes back by itself), its files still queued are dropped,
  /// and this waits until their transfers under way have stopped, so no
  /// late write recreates a deleted file.
  Future<void> beforeDelete(
    bool Function(QuranAudioFileKey key) matches,
  ) async {
    _deleting++;
    final gone = {
      for (final j in _jobs)
        if (j.keys.any(matches)) j.id,
    };
    _jobs.removeWhere((j) => gone.contains(j.id));
    final stopping = <Future<void>>[];
    for (final item in _items.values.toList()) {
      item.jobs.removeAll(gone);
      if (item.jobs.isEmpty || matches(item.key)) {
        _items.remove(item.key.id);
        item.cancel?.cancel();
        if (item.running case final r?) stopping.add(r);
      }
    }
    await Future.wait(stopping);
    await _save();
    await _recount();
  }

  /// After files were deleted: leftovers of dropped files go, the counts
  /// are read again and the rest of the queue goes on.
  Future<void> afterDelete() async {
    for (final job in _jobs.toList()) {
      if (job.status == QuranAudioJobStatus.done) _jobs.remove(job);
    }
    await _cleanOrphanParts();
    await _recount();
    await _save();
    if (_deleting > 0) _deleting--;
    _pump();
  }

  var _lastNote = '';

  void _updateNotification() {
    final n = _notifier;
    if (n == null) return;
    final open = _jobs.where((j) => j.status == QuranAudioJobStatus.active);
    if (open.isEmpty || (_wait != QuranAudioWait.none && activeFiles == 0)) {
      if (_lastNote != '') {
        _lastNote = '';
        unawaited(n.clear());
      }
      return;
    }
    final total = open.fold(0, (s, j) => s + j.totalFiles);
    final done = open.fold(0, (s, j) => s + j.doneFiles);
    final note = '$done/$total';
    if (note == _lastNote) return;
    _lastNote = note;
    unawaited(
      n.show(title: 'কুরআন তিলাওয়াত নামানো হচ্ছে', done: done, total: total),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _netSub?.cancel();
    _retryTimer?.cancel();
    _abortRunning();
    super.dispose();
  }
}
