import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import '../domain/quran_playlist_playback.dart';
import 'quran_audio_library.dart';
import 'quran_audio_player.dart';
import 'quran_audio_prefs.dart';
import 'quran_audio_service.dart';
import 'quran_playlist_import.dart' show quranAccountKeyProvider;
import 'quran_playlist_resume.dart';
import 'quran_repository.dart';

/// Why a playlist did not start.
enum QuranPlaylistPlayError {
  /// No entries.
  empty,

  /// No source has the recording, or an entry is outside the Quran.
  cannotPlan,

  /// The player could not be set up.
  player,
}

/// Plays playlists on the app's one shared player (Playlist Phase 02,
/// docs/notes/quran-playlist.md). It builds the joined plan, puts the
/// phone's own files first (download > cache > stream) and hands it to
/// the same controller that plays single ranges, so the notification, lock
/// screen, interruptions, alarms, errors and options all work the same.
/// Starting a playlist replaces whatever was playing; nothing starts by
/// itself.
class QuranPlaylistPlayer {
  QuranPlaylistPlayer({
    required QuranAudioHost host,
    required Future<QuranData> Function() data,
    required Future<QuranAudioChoice> Function() usualChoice,
    Future<QuranAudioLibrary> Function()? library,
    List<QuranAudioSource> sources = quranAudioSources,
    QuranPlaylistResumeSaver? resume,
    String? Function()? accountKey,
  }) : _host = host,
       _data = data,
       _usualChoice = usualChoice,
       _library = library,
       _sources = sources,
       _resume = resume,
       _accountKey = accountKey ?? (() => null);

  /// Where each saved playlist stopped (Phase 05); null keeps nothing.
  final QuranPlaylistResumeSaver? _resume;

  /// What [play] found of the last place, for the player's log.
  String? _resumeNote;
  final String? Function() _accountKey;

  QuranPlaylistResumeStore? get resumeStore => _resume?.store;

  final QuranAudioHost _host;
  final Future<QuranData> Function() _data;
  final Future<QuranAudioChoice> Function() _usualChoice;
  final Future<QuranAudioLibrary> Function()? _library;
  final List<QuranAudioSource> _sources;

  /// The plan [playlist] plays in now: its own recording, else the usual.
  Future<QuranAudioPlan> planFor(
    QuranPlaylist playlist, {
    QuranAudioQueueSource source = QuranAudioQueueSource.playlist,
  }) async {
    final data = await _data();
    final usual = (await _usualChoice()).checked;
    final rec = quranPlaylistRecording(
      playlist,
      usualReciterId: usual.reciterId,
      usualQuality: usual.quality,
      qualitiesFor: (id) => quranAudioQualitiesFor(id, sources: _sources),
    );
    return planQuranPlaylist(
      data: data,
      playlist: playlist,
      reciterId: rec.reciterId,
      quality: rec.quality,
      sources: _sources,
      source: source,
    );
  }

  /// Plays [playlist] from the entry at [entryIndex], or from [ayah]
  /// inside that entry. With neither, a saved playlist goes on where it
  /// stopped last time on this phone, or starts from its first entry when
  /// it was played to its end, was never played, or [fromStart] asks for
  /// that (owner, 2026-12-24: always where it stopped). Its settings (repeats, pauses, playlist repeats, speed)
  /// are used by themselves. The playlist is copied now: later edits to
  /// the saved one change nothing that plays. Null when it started, else
  /// why not.
  Future<QuranPlaylistPlayError?> play(
    QuranPlaylist playlist,
    QuranAudioLabels labels, {
    int? entryIndex,
    QuranRef? ayah,
    bool fromStart = false,
    QuranAudioQueueSource source = QuranAudioQueueSource.playlist,
  }) async {
    if (playlist.entries.isEmpty) return QuranPlaylistPlayError.empty;
    final plan = await planFor(playlist, source: source);
    if (!plan.isValid || plan.queue == null) {
      return plan.error == QuranAudioPlanError.empty
          ? QuranPlaylistPlayError.empty
          : QuranPlaylistPlayError.cannotPlan;
    }
    final queue = plan.queue!;
    final account = _accountKey();
    var from = 0;
    var position = Duration.zero;
    if (entryIndex != null || ayah != null) {
      final e = (entryIndex ?? 0).clamp(0, queue.entries.length - 1);
      from =
          (ayah == null ? null : quranPlaylistClipOf(plan, e, ayah)) ??
          queue.entries[e].firstClip;
    } else if (!source.isTransient && !fromStart) {
      final point = await _resume?.store.pointOf(playlist.id, account);
      final place = point?.placeIn(plan);
      if (place != null) {
        from = place.clip;
        position = place.position;
      }
      _resumeNote =
          'resume: ${point == null ? 'no place' : '${point.ayah} '
                    '${point.finished ? '(ended)' : ''}'} '
          '-> #$from ${position.inSeconds}s';
    }
    final QuranAudioController controller;
    try {
      controller = await _host.obtain(labels);
    } on Object {
      return QuranPlaylistPlayError.player;
    }
    final resolved = await _resolved(plan);
    _resume?.follow(controller, resolved.queue!, account);
    await controller.start(resolved, fromClip: from, position: position);
    if (_resumeNote case final note?) controller.note(note);
    _resumeNote = null;
    return null;
  }

  /// The playing playlist in another recording, at the same entry and
  /// ayah; what was heard stays heard. False when nothing is playing a
  /// playlist or the recording cannot play it.
  Future<bool> changeRecording(
    String reciterId,
    QuranAudioQuality quality,
  ) async {
    final controller = _host.current;
    final s = controller?.value;
    final old = s?.plan;
    if (controller == null || s == null || old == null || !old.isPlaylist) {
      return false;
    }
    final data = await _data();
    final playlist = _snapshotOf(old, data);
    final plan = planQuranPlaylist(
      data: data,
      playlist: playlist,
      reciterId: reciterId,
      quality: quality,
      sources: _sources,
      source: old.queue!.source,
    );
    if (!plan.isValid) return false;
    final at = quranPlaylistSamePlace(old, s.index, plan);
    final resolved = await _resolved(plan);
    _resume?.follow(controller, resolved.queue!, _accountKey());
    final sameClip =
        old.clips[s.index].isBismillah == plan.clips[at].isBismillah;
    await controller.start(
      resolved,
      fromClip: at,
      position: sameClip ? s.position : Duration.zero,
      play:
          s.status == QuranAudioStatus.playing ||
          s.status == QuranAudioStatus.buffering ||
          s.status == QuranAudioStatus.loading,
      keepSleepTimer: true,
      keepOptions: true,
      heard: {
        for (final c in s.heard)
          if (c < old.clips.length && !old.clips[c].isBismillah)
            quranPlaylistSamePlace(old, c, plan),
      },
    );
    return true;
  }

  /// Stops the player when the playlist it plays is no longer in [saved]
  /// (deleted, or another account signed in). The playing copy is never
  /// changed by an edit; only its disappearance stops it.
  Future<bool> stopIfGone(List<QuranPlaylist> saved) async {
    final controller = _host.current;
    final queue = controller?.value.plan?.queue;
    if (controller == null || queue == null) return false;
    // A collection or bookmarks played directly were never saved: never
    // stopped for missing from the saved playlists.
    if (queue.source.isTransient) return false;
    if (controller.value.status == QuranAudioStatus.idle) return false;
    if (saved.any((p) => p.id == queue.playlistId)) return false;
    controller.note('playlist gone: stop');
    await controller.stop();
    return true;
  }

  /// Stops whatever queue plays (a playlist, a collection or bookmarks)
  /// when the signed-in account changed since it started: [startKey] and
  /// [nowKey] from [quranAudioAccountKey]; null (signing in or out right
  /// now) decides nothing.
  Future<bool> stopIfAccountChanged(String? startKey, String? nowKey) async {
    final controller = _host.current;
    final queue = controller?.value.plan?.queue;
    if (controller == null || queue == null) return false;
    if (controller.value.status == QuranAudioStatus.idle) return false;
    if (startKey == null || nowKey == null || startKey == nowKey) return false;
    controller.note('account changed: stop');
    await controller.stop();
    return true;
  }

  Future<QuranAudioPlan> _resolved(QuranAudioPlan plan) async {
    final library = _library;
    if (library == null) return plan;
    try {
      return (await (await library()).resolve(plan)).plan;
    } on Object {
      return plan;
    }
  }

  /// The playlist a joined plan was made from (its fixed copy), to plan
  /// it again in another recording.
  static QuranPlaylist _snapshotOf(QuranAudioPlan plan, QuranData data) {
    final queue = plan.queue!;
    final at = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final o = queue.options;
    return QuranPlaylist(
      id: queue.playlistId,
      name: queue.name,
      // Its settings go with it, so another recording repeats the same.
      listening: o == null
          ? null
          : QuranPlaylistListening(
              ayahPlays: o.ayahPlays,
              gap: o.gap,
              playlistPlays: o.rangePlays,
              speed: queue.ownSpeed ? o.speed : null,
            ),
      createdAt: at,
      updatedAt: at,
      entries: [
        for (final e in queue.entries)
          QuranPlaylistEntry.range(id: e.id, range: e.range, addedAt: at),
      ],
    );
  }
}

/// Where a playlist stands in [s], or null when [s] is not a playlist.
QuranPlaylistProgress? quranPlaylistProgress(QuranAudioState s) =>
    quranPlaylistProgressOf(
      s.plan,
      clip: s.index,
      heard: s.heard,
      skipped: s.skipped,
    );

final quranPlaylistPlayerProvider = Provider<QuranPlaylistPlayer>((ref) {
  final resume = QuranPlaylistResumeSaver(
    ref.watch(quranPlaylistResumeStoreProvider),
    accountKey: () => ref.read(quranAccountKeyProvider),
  );
  ref.onDispose(resume.dispose);
  return QuranPlaylistPlayer(
    host: ref.watch(quranAudioHostProvider),
    data: () => ref.read(quranDataProvider.future),
    usualChoice: () => ref.read(quranAudioChoiceStoreProvider).load(),
    library: () => ref.read(quranAudioLibraryProvider.future),
    resume: resume,
    accountKey: () => ref.read(quranAccountKeyProvider),
  );
});
