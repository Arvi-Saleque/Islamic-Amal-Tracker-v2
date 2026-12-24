import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import 'quran_audio_player.dart';

/// Where a saved playlist stopped (Playlist Phase 05,
/// docs/notes/quran-playlist.md), kept on this phone only, like the last
/// range for "চালিয়ে যান". A playlist set to start where it stopped
/// starts here; nothing plays by itself.
class QuranPlaylistResumePoint {
  const QuranPlaylistResumePoint({
    required this.playlistId,
    required this.account,
    required this.entryId,
    required this.entryIndex,
    required this.ayah,
    required this.isBismillah,
    required this.position,
    required this.finished,
    required this.reciterId,
    required this.quality,
    required this.savedAt,
  });

  final String playlistId;

  /// The account it was played under (`quranAudioAccountKey`); another
  /// account's point is never used.
  final String? account;

  /// The entry by its id, and its place then (used when that entry was
  /// removed since: what now stands there plays).
  final String entryId;
  final int entryIndex;

  /// The clip: its ayah, or that surah's bismillah.
  final QuranRef ayah;
  final bool isBismillah;
  final Duration position;

  /// Played to its end: the next play starts from the beginning.
  final bool finished;
  final String reciterId;
  final QuranAudioQuality quality;
  final DateTime savedAt;

  bool isFor(String playlistId, String? account) =>
      this.playlistId == playlistId && this.account == account;

  Map<String, Object?> toJson() => {
    'p': playlistId,
    'acc': account,
    'e': entryId,
    'ei': entryIndex,
    'at': [ayah.surah, ayah.ayah],
    'b': isBismillah,
    'ms': position.inMilliseconds,
    'done': finished,
    'rec': reciterId,
    'kbps': quality.kbps,
    'saved': savedAt.toUtc().toIso8601String(),
  };

  static QuranPlaylistResumePoint? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      final at = json['at']! as List;
      final kbps = (json['kbps'] as num).toInt();
      final quality = QuranAudioQuality.values
          .where((q) => q.kbps == kbps)
          .firstOrNull;
      if (quality == null) return null;
      return QuranPlaylistResumePoint(
        playlistId: json['p']! as String,
        account: json['acc'] as String?,
        entryId: json['e']! as String,
        entryIndex: (json['ei'] as num).toInt(),
        ayah: QuranRef((at[0] as num).toInt(), (at[1] as num).toInt()),
        isBismillah: json['b'] == true,
        position: Duration(milliseconds: (json['ms'] as num?)?.toInt() ?? 0),
        finished: json['done'] == true,
        reciterId: json['rec']! as String,
        quality: quality,
        savedAt:
            DateTime.tryParse(json['saved'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
    } catch (_) {
      return null;
    }
  }

  /// Where [plan] (the same playlist, maybe edited or in another
  /// recording since) starts again, or null for its beginning.
  ({int clip, Duration position})? placeIn(QuranAudioPlan plan) {
    final queue = plan.queue;
    if (finished || queue == null || queue.entries.isEmpty) return null;
    final i = queue.entries.indexWhere((e) => e.id == entryId);
    if (i < 0) {
      // The entry was removed: go on with what now stands in its place.
      if (entryIndex < 0 || entryIndex >= queue.entries.length) return null;
      return (
        clip: queue.entries[entryIndex].firstClip,
        position: Duration.zero,
      );
    }
    final e = queue.entries[i];
    final sameRecording =
        plan.reciterId == reciterId && plan.quality == quality;
    int? ayahClip;
    for (var c = e.firstClip; c < e.endClip; c++) {
      final clip = plan.clips[c];
      if (clip.ref != ayah) continue;
      if (clip.isBismillah == isBismillah) {
        return (clip: c, position: sameRecording ? position : Duration.zero);
      }
      if (!clip.isBismillah) ayahClip ??= c;
    }
    // Stopped on a bismillah no longer there: its ayah; an ayah no longer
    // in the entry (edited): the entry's start.
    return (clip: ayahClip ?? e.firstClip, position: Duration.zero);
  }
}

/// Every playlist's last place on this phone; the newest [keep] are kept.
class QuranPlaylistResumeStore {
  QuranPlaylistResumeStore([
    Future<SharedPreferences> Function()? prefs,
    this.keep = 50,
  ]) : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'quran_audio_playlist_resume_v1';

  final Future<SharedPreferences> Function() _prefs;
  final int keep;
  Future<void> _last = Future.value();

  Future<List<QuranPlaylistResumePoint>> load() async {
    final raw = (await _prefs()).getString(key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [for (final j in list) ?QuranPlaylistResumePoint.fromJson(j)];
    } catch (_) {
      return const [];
    }
  }

  /// That playlist's last place for [account]. While the app is still
  /// signing in ([account] null, as for a few seconds after a cold start)
  /// the newest one for that playlist is used: a playlist's id is its
  /// own, so its places come from the account that has it.
  Future<QuranPlaylistResumePoint?> pointOf(
    String playlistId,
    String? account,
  ) async {
    for (final p in await load()) {
      if (account == null
          ? p.playlistId == playlistId
          : p.isFor(playlistId, account)) {
        return p;
      }
    }
    return null;
  }

  /// Saves [point] in place of that playlist's earlier one. Saves run one
  /// at a time, so quick saves never overwrite each other.
  Future<void> save(QuranPlaylistResumePoint point) => _serial(() async {
    final list = [
      point,
      for (final p in await load())
        if (!p.isFor(point.playlistId, point.account)) p,
    ];
    await _write(list.take(keep).toList());
  });

  Future<void> remove(String playlistId, String? account) => _serial(() async {
    await _write([
      for (final p in await load())
        if (!p.isFor(playlistId, account)) p,
    ]);
  });

  Future<void> _write(List<QuranPlaylistResumePoint> list) async =>
      (await _prefs()).setString(
        key,
        jsonEncode([for (final p in list) p.toJson()]),
      );

  Future<void> _serial(Future<void> Function() job) {
    final run = _last.then((_) => job());
    _last = run.catchError((_) {});
    return run;
  }
}

/// Saves where the saved playlist now playing stands: when the ayah or
/// the status changes, and every few seconds while it plays. A collection
/// or bookmarks played directly are never saved.
class QuranPlaylistResumeSaver {
  QuranPlaylistResumeSaver(
    this.store, {
    this.every = const Duration(seconds: 5),
    DateTime Function()? clock,
    String? Function()? accountKey,
  }) : _clock = clock ?? DateTime.now,
       _accountKey = accountKey;

  final QuranPlaylistResumeStore store;

  /// The account now, for a playlist started while the app was still
  /// signing in.
  final String? Function()? _accountKey;
  final Duration every;
  final DateTime Function() _clock;

  QuranAudioController? _controller;
  QuranAudioQueue? _queue;
  String? _account;
  QuranAudioStatus? _lastStatus;
  int? _lastIndex;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);

  /// The saves made so far, for tests.
  Future<void> _pending = Future.value();
  Future<void> get idle => _pending;

  /// Follows [queue] on [controller] from now on, saved for [account].
  void follow(
    QuranAudioController controller,
    QuranAudioQueue queue,
    String? account,
  ) {
    if (!identical(_controller, controller)) {
      _controller?.removeListener(_sync);
      _controller = controller;
      controller.addListener(_sync);
    }
    _queue = queue.source.isTransient ? null : queue;
    _account = account;
    _lastStatus = null;
    _lastIndex = null;
  }

  void _sync() {
    final queue = _queue;
    final s = _controller?.value;
    if (queue == null || s == null) return;
    final plan = s.plan;
    // Something else plays now (or the same playlist again, which comes
    // with its own follow).
    if (plan == null || !identical(plan.queue, queue)) return;
    final clip = s.clip;
    if (clip == null) return;
    if (s.status == QuranAudioStatus.idle ||
        s.status == QuranAudioStatus.loading) {
      return;
    }
    final now = _clock();
    final changed = s.status != _lastStatus || s.index != _lastIndex;
    // The second only moves while it plays; a position change otherwise
    // (stopping resets it) must not overwrite where it was paused.
    if (!changed &&
        (s.status != QuranAudioStatus.playing ||
            now.difference(_lastSave) < every)) {
      return;
    }
    _lastStatus = s.status;
    _lastIndex = s.index;
    _lastSave = now;
    final i = queue.entryAt(s.index);
    final account = _account ??= _accountKey?.call();
    final point = QuranPlaylistResumePoint(
      playlistId: queue.playlistId,
      account: account,
      entryId: queue.entries[i].id,
      entryIndex: i,
      ayah: clip.ref,
      isBismillah: clip.isBismillah,
      position: s.position,
      finished: s.status == QuranAudioStatus.ended,
      reciterId: plan.reciterId,
      quality: plan.quality,
      savedAt: now,
    );
    _pending = store.save(point).catchError((_) {});
  }

  void dispose() {
    _controller?.removeListener(_sync);
    _controller = null;
  }
}

final quranPlaylistResumeStoreProvider = Provider<QuranPlaylistResumeStore>(
  (ref) => QuranPlaylistResumeStore(),
);
