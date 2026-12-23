import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_audio_files.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import '../domain/quran_playlist_playback.dart';
import 'quran_audio_downloads.dart';
import 'quran_audio_library.dart';
import 'quran_audio_player.dart';
import 'quran_audio_prefs.dart';
import 'quran_audio_saved.dart';
import 'quran_audio_service.dart';
import 'quran_audio_storage.dart';
import 'quran_playlist_import.dart';
import 'quran_playlist_store.dart';
import 'quran_repository.dart';

/// Playlist Phase 04 (docs/notes/quran-playlist.md): a saved playlist
/// downloaded for offline listening, on the app's one download queue and
/// into the same shared files as every other download (one file per
/// reciter + edition + quality + ayah). A playlist never gets files of
/// its own; it is only an owner of shared ones, remembered as a small
/// record, so removing it removes only what nothing else needs.

/// That a playlist was downloaded in one recording, by one account.
class QuranPlaylistDownloadRecord {
  const QuranPlaylistDownloadRecord({
    required this.playlistId,
    required this.account,
    required this.reciterId,
    required this.quality,
    required this.keys,
    required this.savedAt,
  });

  final String playlistId;

  /// The account that asked ([quranAudioAccountKey]); null if unknown.
  final String? account;
  final String reciterId;
  final QuranAudioQuality quality;

  /// The playlist's files when it was last asked for: what it owns even
  /// when the playlist itself can't be read (another account).
  final Set<QuranAudioFileKey> keys;
  final DateTime savedAt;

  bool sameAs(QuranPlaylistDownloadRecord o) =>
      o.playlistId == playlistId &&
      o.account == account &&
      o.reciterId == reciterId &&
      o.quality == quality;

  bool isFor(String id, String reciter, QuranAudioQuality q) =>
      playlistId == id && reciterId == reciter && quality == q;

  Map<String, Object?> toJson() => {
    'playlist': playlistId,
    'account': ?account,
    'reciter': reciterId,
    'kbps': quality.kbps,
    'keys': [for (final k in keys) k.relativePath],
    'saved': savedAt.toUtc().toIso8601String(),
  };

  static QuranPlaylistDownloadRecord? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['playlist'];
    final reciter = j['reciter'];
    final quality = QuranAudioQuality.values
        .where((q) => q.kbps == j['kbps'])
        .firstOrNull;
    if (id is! String || reciter is! String || quality == null) return null;
    final raw = j['keys'];
    final account = j['account'];
    return QuranPlaylistDownloadRecord(
      playlistId: id,
      account: account is String ? account : null,
      reciterId: reciter,
      quality: quality,
      keys: {
        if (raw is List)
          for (final r in raw)
            if (QuranAudioFileKey.parse('$r') case final k?)
              if (k.reciterId == reciter && k.quality == quality) k,
      },
      savedAt:
          DateTime.tryParse('${j['saved']}') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

/// The records, on this phone (like the files themselves).
class QuranPlaylistDownloadStore {
  QuranPlaylistDownloadStore([Future<SharedPreferences> Function()? prefs])
    : _prefs = prefs ?? SharedPreferences.getInstance;

  static const key = 'quran_audio_playlist_downloads_v1';

  final Future<SharedPreferences> Function() _prefs;

  Future<List<QuranPlaylistDownloadRecord>> load() async {
    final raw = (await _prefs()).getString(key);
    if (raw == null) return [];
    try {
      return [
        for (final j in jsonDecode(raw) as List)
          ?QuranPlaylistDownloadRecord.fromJson(j),
      ];
    } on Object {
      return [];
    }
  }

  Future<void> _write(List<QuranPlaylistDownloadRecord> all) async =>
      (await _prefs()).setString(
        key,
        jsonEncode([for (final r in all) r.toJson()]),
      );

  /// Saves [record], replacing one for the same playlist, account and
  /// recording.
  Future<void> put(QuranPlaylistDownloadRecord record) async {
    final all = await load();
    await _write([
      for (final r in all)
        if (!r.sameAs(record)) r,
      record,
    ]);
  }

  Future<void> remove(QuranPlaylistDownloadRecord record) async {
    final all = await load();
    await _write([
      for (final r in all)
        if (!r.sameAs(record)) r,
    ]);
  }
}

/// Where a playlist's download stands, from the files really on the
/// phone and what the playlist needs now.
enum QuranPlaylistDownloadStatus {
  /// None of its files are downloaded.
  notDownloaded,

  /// Some are; it was never fully downloaded in this recording.
  partial,

  /// Asked for, waiting for a slot, the network or Wi-Fi.
  queued,

  /// Files are coming in now.
  downloading,

  /// Paused by the listener.
  paused,

  /// Every file it needs is downloaded (a temporary cache never counts).
  offlineReady,

  /// It was fully downloaded, then gained ayahs that are not.
  missingNew,

  /// Some files failed; retry asks again.
  failed,
}

/// A playlist's offline picture, in one recording. Sizes of files on the
/// phone are real; the size still to come is only an estimate.
class QuranPlaylistDownloadSummary {
  const QuranPlaylistDownloadSummary({
    required this.reciterId,
    required this.quality,
    required this.entries,
    required this.occurrences,
    required this.keys,
    required this.present,
    required this.cachedOnly,
    required this.storedBytes,
    required this.estimatedMissingBytes,
    required this.status,
    this.job,
    this.doneFiles = 0,
  });

  final String reciterId;
  final QuranAudioQuality quality;

  /// The playlist's entries, and every ayah it plays (repeats each time).
  final int entries;
  final int occurrences;

  /// The unique files it needs (a bismillah file and a repeated ayah
  /// once each).
  final Set<QuranAudioFileKey> keys;

  /// Of those, downloaded and complete.
  final Set<QuranAudioFileKey> present;

  /// Of the missing ones, only in the temporary cache (they play offline
  /// for now, but can be cleared at any time; not counted as offline).
  final int cachedOnly;

  /// Real size of [present].
  final int storedBytes;

  /// Rough size of what is missing ([quranAudioEstimateBytes]).
  final int estimatedMissingBytes;
  final QuranPlaylistDownloadStatus status;

  /// The download under way for it, if any.
  final QuranAudioJob? job;

  /// Files of [job] done so far (unique files, not ayahs played).
  final int doneFiles;

  int get uniqueFiles => keys.length;
  int get presentFiles => present.length;
  int get missingFiles => keys.length - present.length;
  bool get offlineReady => missingFiles == 0 && keys.isNotEmpty;
}

/// What removing a playlist's download does: the files only it needs go;
/// files another owner needs stay.
class QuranPlaylistRemovePlan {
  const QuranPlaylistRemovePlan({
    required this.remove,
    required this.keep,
    required this.bytes,
    required this.records,
  });

  /// Its files that nothing else needs (and are on the phone).
  final Set<QuranAudioFileKey> remove;

  /// Its files that another playlist, saved recitation, download under
  /// way or the session playing still needs.
  final Set<QuranAudioFileKey> keep;

  /// Room it frees (real sizes).
  final int bytes;

  /// Its records, taken away once the files are gone.
  final List<QuranPlaylistDownloadRecord> records;
}

/// The playlist downloads, on top of the app's download manager.
class QuranPlaylistDownloads {
  QuranPlaylistDownloads({
    required this.library,
    required this.records,
    required QuranAudioSavedStore savedRanges,
    required Future<QuranData> Function() data,
    required Future<QuranAudioChoice> Function() usualChoice,
    required Future<List<QuranPlaylist>> Function() playlists,
    required String? Function() accountKey,
    QuranAudioController? Function()? playing,
  }) : _savedRanges = savedRanges,
       _data = data,
       _usualChoice = usualChoice,
       _playlists = playlists,
       _accountKey = accountKey,
       _playing = playing;

  final QuranAudioLibrary library;
  final QuranPlaylistDownloadStore records;
  final QuranAudioSavedStore _savedRanges;
  final Future<QuranData> Function() _data;
  final Future<QuranAudioChoice> Function() _usualChoice;
  final Future<List<QuranPlaylist>> Function() _playlists;
  final String? Function() _accountKey;
  final QuranAudioController? Function()? _playing;

  QuranAudioDownloadManager get manager => library.downloads;
  QuranAudioStorage get storage => library.storage;

  // ---- What a playlist needs ----

  /// The playlist's recording (its own, else the usual) and the unique
  /// files it needs in it, with the same bismillah rules as playback.
  Future<
    ({
      String reciterId,
      QuranAudioQuality quality,
      Set<QuranAudioFileKey> keys,
      int occurrences,
    })
  >
  requirements(QuranPlaylist playlist) async {
    final usual = (await _usualChoice()).checked;
    final rec = quranPlaylistRecording(
      playlist,
      usualReciterId: usual.reciterId,
      usualQuality: usual.quality,
      qualitiesFor: quranAudioQualitiesFor,
    );
    final keys = await keysIn(playlist, rec.reciterId, rec.quality);
    final data = await _data();
    return (
      reciterId: rec.reciterId,
      quality: rec.quality,
      keys: keys,
      occurrences: playlist.ayahCountIn(data),
    );
  }

  /// The unique files [playlist] needs in one recording.
  Future<Set<QuranAudioFileKey>> keysIn(
    QuranPlaylist playlist,
    String reciterId,
    QuranAudioQuality quality,
  ) async {
    final plan = planQuranPlaylist(
      data: await _data(),
      playlist: playlist,
      reciterId: reciterId,
      quality: quality,
    );
    if (!plan.isValid) return {};
    return {for (final c in plan.clips) quranAudioKeyOf(plan, c)};
  }

  // ---- Where it stands ----

  QuranAudioJob? jobOf(
    String playlistId,
    String reciterId,
    QuranAudioQuality quality,
  ) => manager.jobs
      .where(
        (j) =>
            j.playlistId == playlistId &&
            j.reciterId == reciterId &&
            j.quality == quality &&
            j.status != QuranAudioJobStatus.done,
      )
      .lastOrNull;

  /// The playlist's offline picture now: one look at each file it needs
  /// (no full scan of the phone, no file is read).
  Future<QuranPlaylistDownloadSummary> summary(QuranPlaylist playlist) async {
    await manager.open();
    final need = await requirements(playlist);
    final present = <QuranAudioFileKey>{};
    var cachedOnly = 0, bytes = 0;
    for (final k in need.keys) {
      if (await storage.hasDownload(k)) {
        present.add(k);
        bytes += await storage.download(k).length();
      } else if (await storage.hasCache(k)) {
        cachedOnly++;
      }
    }
    final job = jobOf(playlist.id, need.reciterId, need.quality);
    final recorded = (await records.load()).any(
      (r) => r.isFor(playlist.id, need.reciterId, need.quality),
    );
    final missing = need.keys.length - present.length;
    final states = job == null
        ? const <QuranAudioFileKey, QuranAudioItemState>{}
        : manager.itemStates(job.keys);
    final status = switch (job?.status) {
      QuranAudioJobStatus.paused => QuranPlaylistDownloadStatus.paused,
      QuranAudioJobStatus.failed => QuranPlaylistDownloadStatus.failed,
      QuranAudioJobStatus.active
          when states.values.contains(QuranAudioItemState.downloading) =>
        QuranPlaylistDownloadStatus.downloading,
      QuranAudioJobStatus.active => QuranPlaylistDownloadStatus.queued,
      _ when need.keys.isNotEmpty && missing == 0 =>
        QuranPlaylistDownloadStatus.offlineReady,
      _ when present.isEmpty => QuranPlaylistDownloadStatus.notDownloaded,
      _ when recorded => QuranPlaylistDownloadStatus.missingNew,
      _ => QuranPlaylistDownloadStatus.partial,
    };
    return QuranPlaylistDownloadSummary(
      reciterId: need.reciterId,
      quality: need.quality,
      entries: playlist.entryCount,
      occurrences: need.occurrences,
      keys: need.keys,
      present: present,
      cachedOnly: cachedOnly,
      storedBytes: bytes,
      estimatedMissingBytes: quranAudioEstimateBytes(missing, need.quality),
      status: status,
      job: job,
      doneFiles: job?.doneFiles ?? 0,
    );
  }

  // ---- Downloading ----

  /// Downloads what the playlist needs and is not on the phone. Files
  /// already downloaded, or queued by any other download, are never
  /// fetched again. The request is a fixed copy: editing the playlist
  /// meanwhile changes nothing that is downloading (a later call asks
  /// for what is still missing).
  Future<QuranAudioAddResult> download(QuranPlaylist playlist) async {
    final need = await requirements(playlist);
    if (need.keys.isEmpty) {
      return const QuranAudioAddResult(
        total: 0,
        alreadyOnPhone: 0,
        alreadyQueued: 0,
        newFiles: 0,
      );
    }
    final old = (await records.load())
        .where(
          (r) =>
              r.isFor(playlist.id, need.reciterId, need.quality) &&
              r.account == _accountKey(),
        )
        .firstOrNull;
    await records.put(
      QuranPlaylistDownloadRecord(
        playlistId: playlist.id,
        account: _accountKey(),
        reciterId: need.reciterId,
        quality: need.quality,
        // What it owned before stays owned until it is removed.
        keys: {...?old?.keys, ...need.keys},
        savedAt: DateTime.now(),
      ),
    );
    return manager.addKeys(
      reciterId: need.reciterId,
      quality: need.quality,
      keys: need.keys.toList(),
      playlistId: playlist.id,
    );
  }

  Future<QuranAudioJob?> _job(QuranPlaylist playlist) async {
    final need = await requirements(playlist);
    return jobOf(playlist.id, need.reciterId, need.quality);
  }

  Future<void> pause(QuranPlaylist p) async {
    if (await _job(p) case final j?) await manager.pause(j.id);
  }

  Future<void> resume(QuranPlaylist p) async {
    if (await _job(p) case final j?) await manager.resume(j.id);
  }

  /// Stops asking for the playlist's files. Files already downloaded
  /// stay; a file another download still asks for keeps coming.
  Future<void> cancel(QuranPlaylist p) async {
    if (await _job(p) case final j?) await manager.cancel(j.id);
  }

  Future<void> retry(QuranPlaylist p) async {
    if (await _job(p) case final j?) await manager.retry(j.id);
  }

  // ---- Owners ----

  /// The records still in force. A record of this account whose playlist
  /// is gone (the playlist was deleted) is dropped here: its files stay
  /// on the phone, are listed with the saved recitations, and can be
  /// deleted there. Records of another account always stay (their
  /// playlists can't be read from here).
  Future<List<QuranPlaylistDownloadRecord>> liveRecords() async {
    final all = await records.load();
    final account = _accountKey();
    if (account == null) return all;
    final ids = {for (final p in await _playlists()) p.id};
    final live = <QuranPlaylistDownloadRecord>[];
    for (final r in all) {
      if (r.account == account && !ids.contains(r.playlistId)) {
        await records.remove(r);
      } else {
        live.add(r);
      }
    }
    return live;
  }

  /// Every file a downloaded playlist owns: what each record remembers,
  /// and what its playlist needs now in that recording (when it can be
  /// read). [except] leaves one playlist out.
  Future<Set<QuranAudioFileKey>> ownedByPlaylists({String? except}) async {
    final live = await liveRecords();
    final byId = {for (final p in await _playlists()) p.id: p};
    final account = _accountKey();
    final owned = <QuranAudioFileKey>{};
    for (final r in live) {
      if (r.playlistId == except && r.account == account) continue;
      owned.addAll(r.keys);
      final p = byId[r.playlistId];
      if (p != null && r.account == account) {
        owned.addAll(await keysIn(p, r.reciterId, r.quality));
      }
    }
    return owned;
  }

  /// Files other owners need: the saved recitations (each one the
  /// listener asked for), the other downloaded playlists, every download
  /// not finished (whatever it is for) and the session playing now.
  Future<Set<QuranAudioFileKey>> _otherOwners(String playlistId) async {
    final data = await _data();
    final ranges = await _savedRanges.load();
    final playing = _playing?.call()?.value;
    final plan = playing?.plan;
    return {
      for (final r in ranges)
        ...quranAudioKeysFor(
          data: data,
          reciterId: r.reciterId,
          quality: r.quality,
          start: r.start,
          end: r.end,
        ),
      ...await ownedByPlaylists(except: playlistId),
      for (final j in manager.jobs)
        if (j.status != QuranAudioJobStatus.done && j.playlistId != playlistId)
          ...j.keys,
      if (plan != null && playing!.status != QuranAudioStatus.idle)
        for (final c in plan.clips) quranAudioKeyOf(plan, c),
    };
  }

  /// What removing [playlist]'s download would do, in its current
  /// recording (and any earlier record of it in another recording).
  Future<QuranPlaylistRemovePlan> removePlan(QuranPlaylist playlist) async {
    final account = _accountKey();
    final mine = [
      for (final r in await liveRecords())
        if (r.playlistId == playlist.id && r.account == account) r,
    ];
    final need = await requirements(playlist);
    final owned = <QuranAudioFileKey>{
      ...need.keys,
      for (final r in mine) ...r.keys,
      for (final r in mine) ...await keysIn(playlist, r.reciterId, r.quality),
    };
    final others = await _otherOwners(playlist.id);
    final remove = <QuranAudioFileKey>{};
    final keep = <QuranAudioFileKey>{};
    var bytes = 0;
    for (final k in owned) {
      if (!await storage.hasDownload(k)) continue;
      if (others.contains(k)) {
        keep.add(k);
      } else {
        remove.add(k);
        bytes += await storage.download(k).length();
      }
    }
    return QuranPlaylistRemovePlan(
      remove: remove,
      keep: keep,
      bytes: bytes,
      records: mine,
    );
  }

  /// Removes [playlist]'s download; the playlist itself stays. Its own
  /// download under way stops first; the owners are worked out again
  /// right before deleting, nothing downloads those files meanwhile, the
  /// queue always goes on afterwards, and the records go only when every
  /// file did. Returns what was done.
  Future<QuranPlaylistRemovePlan> removeDownload(QuranPlaylist playlist) async {
    for (final j in manager.jobs.toList()) {
      if (j.playlistId == playlist.id) await manager.cancel(j.id);
    }
    final plan = await removePlan(playlist);
    await manager.beforeDelete(plan.remove.contains);
    try {
      await storage.deleteDownloads(plan.remove);
    } finally {
      await manager.afterDelete();
    }
    for (final r in plan.records) {
      await records.remove(r);
    }
    return plan;
  }
}

final quranPlaylistDownloadStoreProvider = Provider<QuranPlaylistDownloadStore>(
  (ref) => QuranPlaylistDownloadStore(),
);

final quranPlaylistDownloadsProvider = FutureProvider<QuranPlaylistDownloads>((
  ref,
) async {
  final lib = await ref.watch(quranAudioLibraryProvider.future);
  final host = ref.watch(quranAudioHostProvider);
  return QuranPlaylistDownloads(
    library: lib,
    records: ref.watch(quranPlaylistDownloadStoreProvider),
    savedRanges: ref.watch(quranAudioSavedStoreProvider),
    data: () => ref.read(quranDataProvider.future),
    usualChoice: () => ref.read(quranAudioChoiceStoreProvider).load(),
    playlists: () => ref.read(quranPlaylistStoreProvider).getPlaylists(),
    accountKey: () => ref.read(quranAccountKeyProvider),
    playing: () => host.current,
  );
});

/// The files downloaded playlists own, for the saved recitations' own
/// delete (Scene 18): a file a downloaded playlist needs is never removed
/// there. With no playlist download on the phone nothing more is read.
/// Empty when the playlist downloads can't be read (no phone storage).
Future<Set<QuranAudioFileKey>> quranPlaylistOwnedFiles(
  QuranPlaylistDownloadStore records,
  Future<QuranPlaylistDownloads> Function() downloads,
) async {
  try {
    final all = await records.load();
    if (all.isEmpty) return const {};
    return await (await downloads()).ownedByPlaylists();
  } on Object {
    // Unreadable: protect at least what the records remember.
    try {
      return {for (final r in await records.load()) ...r.keys};
    } on Object {
      return const {};
    }
  }
}
