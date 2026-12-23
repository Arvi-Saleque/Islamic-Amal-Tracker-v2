import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../settings/data/settings_repository.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import 'quran_audio_prefs.dart';
import 'quran_repository.dart';

/// Where the playlists are kept: one JSON value in the app settings, like
/// the bookmarks and collections. That store is offline first, belongs to
/// the signed-in account and syncs with it, so playlists need no new
/// database and follow the same account rules.
const quranPlaylistsKey = 'quran.audio_playlists';

/// Playlist management, Phase 01 (docs/notes/quran-playlist.md).
///
/// Every change reads the saved list, checks it against the Quran data
/// and writes it back. Changes run one at a time, so two quick taps never
/// lose each other's work. Errors come back as [QuranPlaylistException].
///
/// A playlist only points at Quran references: deleting or clearing one
/// never touches downloaded audio, bookmarks or collections.
class QuranPlaylistStore {
  QuranPlaylistStore(
    this._settings, {
    required Future<QuranData> Function() data,
    DateTime Function()? clock,
    String Function()? newId,
  }) : _data = data,
       _clock = clock ?? DateTime.now,
       _newId = newId ?? _uuid.v4;

  static const _uuid = Uuid();

  final SettingsRepository _settings;
  final Future<QuranData> Function() _data;
  final DateTime Function() _clock;
  final String Function() _newId;

  Future<void> _queue = Future.value();

  // ---- Reading ----

  /// The playlists in the user's order; broken saved data reads as the
  /// part that is still good.
  Stream<List<QuranPlaylist>> watchPlaylists() =>
      _settings.watchSettingValue(quranPlaylistsKey).asyncMap((raw) async {
        final data = await _data();
        return quranPlaylistsFromJson(raw, data: data).playlists;
      });

  Future<List<QuranPlaylist>> getPlaylists() async => (await _read()).playlists;

  Future<QuranPlaylist?> getPlaylist(String id) async =>
      (await getPlaylists()).where((p) => p.id == id).firstOrNull;

  Future<QuranPlaylistsRead> _read() async => quranPlaylistsFromJson(
    await _settings.getSettingValue(quranPlaylistsKey),
    data: await _data(),
  );

  /// Runs [change] after every earlier change has finished. [change] gets
  /// the saved list and returns the new one (or null to write nothing)
  /// with its result.
  Future<T> _change<T>(
    FutureOr<(List<QuranPlaylist>?, T)> Function(
      List<QuranPlaylist> list,
      QuranData data,
    )
    change,
  ) {
    final done = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        final read = await _read();
        if (read.newer) {
          throw const QuranPlaylistException(QuranPlaylistError.newerData);
        }
        final (next, result) = await change(read.playlists, await _data());
        if (next != null) {
          await _settings.setSettingValue(
            quranPlaylistsKey,
            quranPlaylistsToJson(next),
          );
        }
        done.complete(result);
      } catch (e, s) {
        done.completeError(e, s);
      }
    });
    return done.future;
  }

  /// [change] applied to one playlist, whose updated time moves on.
  Future<QuranPlaylist> _changeOne(
    String id,
    QuranPlaylist Function(QuranPlaylist p, QuranData data) change,
  ) => _change((list, data) {
    final i = list.indexWhere((p) => p.id == id);
    if (i < 0) _fail(QuranPlaylistError.notFound);
    final next = change(list[i], data).copyWith(updatedAt: _clock());
    return ([...list]..[i] = next, next);
  });

  // ---- Playlists ----

  /// A new, empty playlist at the end of the list.
  Future<QuranPlaylist> createPlaylist(
    String name, {
    String? reciterId,
    QuranAudioQuality? quality,
  }) => _change((list, _) {
    final clean = _checkedName(list, name);
    _checkAudio(reciterId, quality);
    final at = _clock();
    final p = QuranPlaylist(
      id: _newId(),
      name: clean,
      reciterId: reciterId,
      quality: quality,
      createdAt: at,
      updatedAt: at,
    );
    return ([...list, p], p);
  });

  Future<QuranPlaylist> renamePlaylist(String id, String name) =>
      _change((list, _) {
        final i = list.indexWhere((p) => p.id == id);
        if (i < 0) _fail(QuranPlaylistError.notFound);
        final clean = _checkedName(list, name, exceptId: id);
        final next = list[i].copyWith(name: clean, updatedAt: _clock());
        return ([...list]..[i] = next, next);
      });

  /// The reciter and quality to play this playlist in; both null to use
  /// the listener's usual choice.
  Future<QuranPlaylist> setPlaylistAudio(
    String id, {
    String? reciterId,
    QuranAudioQuality? quality,
  }) => _changeOne(id, (p, _) {
    _checkAudio(reciterId, quality);
    return reciterId == null && quality == null
        ? p.copyWith(clearAudio: true)
        : QuranPlaylist(
            id: p.id,
            name: p.name,
            entries: p.entries,
            reciterId: reciterId,
            quality: quality,
            listening: p.listening,
            createdAt: p.createdAt,
            updatedAt: p.updatedAt,
          );
  });

  /// The playlist's own listening settings (Phase 05); null removes them,
  /// so it plays as before.
  Future<QuranPlaylist> setListening(
    String id,
    QuranPlaylistListening? listening,
  ) => _changeOne(id, (p, _) {
    if (listening != null && !listening.isValid) {
      _fail(QuranPlaylistError.invalidSettings);
    }
    return listening == null
        ? p.copyWith(clearListening: true)
        : p.copyWith(listening: listening);
  });

  /// Removes the playlist and nothing else. Returns it with its place, so
  /// it can be put back.
  Future<(QuranPlaylist, int)> deletePlaylist(String id) => _change((list, _) {
    final i = list.indexWhere((p) => p.id == id);
    if (i < 0) _fail(QuranPlaylistError.notFound);
    return ([...list]..removeAt(i), (list[i], i));
  });

  /// Puts a deleted playlist back at [index] (an undo), as it was. Nothing
  /// happens when a playlist with its id is there again; a name taken
  /// since gets a copy's name.
  Future<QuranPlaylist> restorePlaylist(
    QuranPlaylist playlist,
    int index,
  ) => _change((list, _) {
    final there = list.where((p) => p.id == playlist.id).firstOrNull;
    if (there != null) return (list, there);
    final taken = list.any(
      (p) =>
          quranPlaylistNameKey(p.name) == quranPlaylistNameKey(playlist.name),
    );
    final back = taken
        ? playlist.copyWith(name: quranPlaylistCopyName(list, playlist.name))
        : playlist;
    final at = index.clamp(0, list.length);
    return ([...list]..insert(at, back), back);
  });

  /// A separate copy right after the original: new ids for the playlist
  /// and every entry, so changing one never changes the other.
  Future<QuranPlaylist> duplicatePlaylist(String id, {String? name}) =>
      _change((list, _) {
        final i = list.indexWhere((p) => p.id == id);
        if (i < 0) _fail(QuranPlaylistError.notFound);
        final source = list[i];
        final clean = name == null
            ? quranPlaylistCopyName(list, source.name)
            : _checkedName(list, name);
        final at = _clock();
        final copy = QuranPlaylist(
          id: _newId(),
          name: clean,
          entries: [for (final e in source.entries) e.withId(_newId())],
          reciterId: source.reciterId,
          quality: source.quality,
          listening: source.listening,
          createdAt: at,
          updatedAt: at,
        );
        return ([...list]..insert(i + 1, copy), copy);
      });

  /// Puts the playlists in [ids]' order; [ids] must be every playlist.
  Future<void> reorderPlaylists(List<String> ids) => _change((list, _) {
    final byId = {for (final p in list) p.id: p};
    if (ids.length != list.length ||
        ids.toSet().length != ids.length ||
        !ids.every(byId.containsKey)) {
      _fail(QuranPlaylistError.invalidPosition);
    }
    return ([for (final id in ids) byId[id]!], null);
  });

  // ---- Entries ----

  /// Adds [target] at the end (or at [index]). The same reference may be
  /// added again on purpose; a repeat of the same [requestId] (one tap
  /// sent twice) adds nothing and returns the entry the first one added.
  Future<QuranPlaylistEntry> addEntry(
    String playlistId,
    QuranPlaylistTarget target, {
    String? requestId,
    int? index,
  }) => _change((list, data) {
    final i = list.indexWhere((p) => p.id == playlistId);
    if (i < 0) _fail(QuranPlaylistError.notFound);
    final p = list[i];
    if (requestId != null) {
      final earlier = p.entries
          .where((e) => e.requestId == requestId)
          .firstOrNull;
      if (earlier != null) return (null, earlier);
    }
    final entry = target.toEntry(
      id: _newId(),
      addedAt: _clock(),
      requestId: requestId,
    );
    if (!entry.isValidIn(data)) _fail(QuranPlaylistError.invalidReference);
    final at = index ?? p.entries.length;
    if (at < 0 || at > p.entries.length) {
      _fail(QuranPlaylistError.invalidPosition);
    }
    final next = p.copyWith(
      entries: [...p.entries]..insert(at, entry),
      updatedAt: _clock(),
    );
    return ([...list]..[i] = next, entry);
  });

  /// Adds every one of [targets] at the end, in their order, in one
  /// write: all of them or none. A repeat of the same [requestId] adds
  /// nothing and returns the entries the first one added. References the
  /// playlist already has are added again (repeats are allowed).
  ///
  /// [stillSameAccount] is asked just before writing; false (another
  /// account signed in meanwhile) writes nothing.
  Future<List<QuranPlaylistEntry>> addEntries(
    String playlistId,
    List<QuranPlaylistTarget> targets, {
    String? requestId,
    bool Function()? stillSameAccount,
  }) => _change((list, data) {
    if (stillSameAccount != null && !stillSameAccount()) {
      _fail(QuranPlaylistError.accountChanged);
    }
    final i = list.indexWhere((p) => p.id == playlistId);
    if (i < 0) _fail(QuranPlaylistError.notFound);
    final p = list[i];
    if (requestId != null) {
      final earlier = [
        for (final e in p.entries)
          if (e.requestId == requestId) e,
      ];
      if (earlier.isNotEmpty) return (null, earlier);
    }
    if (targets.isEmpty) _fail(QuranPlaylistError.emptySelection);
    final at = _clock();
    final added = [
      for (final t in targets)
        t.toEntry(id: _newId(), addedAt: at, requestId: requestId),
    ];
    if (!added.every((e) => e.isValidIn(data))) {
      _fail(QuranPlaylistError.invalidReference);
    }
    final next = p.copyWith(entries: [...p.entries, ...added], updatedAt: at);
    return ([...list]..[i] = next, added);
  });

  /// A new playlist already holding [targets], in one write. With a
  /// [requestId] seen before (one tap sent twice), the playlist that
  /// request made is returned and nothing is added.
  Future<QuranPlaylist> createPlaylistWith(
    String name,
    List<QuranPlaylistTarget> targets, {
    String? requestId,
    bool Function()? stillSameAccount,
  }) => _change((list, data) {
    if (stillSameAccount != null && !stillSameAccount()) {
      _fail(QuranPlaylistError.accountChanged);
    }
    if (requestId != null) {
      for (final p in list) {
        if (p.entries.isNotEmpty && p.entries.first.requestId == requestId) {
          return (null, p);
        }
      }
    }
    if (targets.isEmpty) _fail(QuranPlaylistError.emptySelection);
    final clean = _checkedName(list, name);
    final at = _clock();
    final entries = [
      for (final t in targets)
        t.toEntry(id: _newId(), addedAt: at, requestId: requestId),
    ];
    if (!entries.every((e) => e.isValidIn(data))) {
      _fail(QuranPlaylistError.invalidReference);
    }
    final p = QuranPlaylist(
      id: _newId(),
      name: clean,
      entries: entries,
      createdAt: at,
      updatedAt: at,
    );
    return ([...list, p], p);
  });

  Future<QuranPlaylistEntry> addSurah(
    String playlistId,
    int surah, {
    String? requestId,
  }) => addEntry(
    playlistId,
    QuranPlaylistTarget.surah(surah),
    requestId: requestId,
  );

  Future<QuranPlaylistEntry> addAyah(
    String playlistId,
    QuranRef ayah, {
    String? requestId,
  }) => addEntry(
    playlistId,
    QuranPlaylistTarget.ayah(ayah),
    requestId: requestId,
  );

  Future<QuranPlaylistEntry> addRange(
    String playlistId,
    QuranRange range, {
    String? requestId,
  }) => addEntry(
    playlistId,
    QuranPlaylistTarget.range(range),
    requestId: requestId,
  );

  /// Changes what one entry covers; it keeps its id and place.
  Future<QuranPlaylist> editEntry(
    String playlistId,
    String entryId,
    QuranPlaylistTarget target,
  ) => _changeOne(playlistId, (p, data) {
    final j = p.entries.indexWhere((e) => e.id == entryId);
    if (j < 0) _fail(QuranPlaylistError.notFound);
    final next = p.entries[j].retargeted(target);
    if (!next.isValidIn(data)) _fail(QuranPlaylistError.invalidReference);
    return p.copyWith(entries: [...p.entries]..[j] = next);
  });

  /// Removes one entry (other copies of the same reference stay). Returns
  /// it with its place, so it can be put back with [addEntry]'s index.
  Future<(QuranPlaylistEntry, int)> removeEntry(
    String playlistId,
    String entryId,
  ) async {
    late (QuranPlaylistEntry, int) removed;
    await _changeOne(playlistId, (p, _) {
      final j = p.entries.indexWhere((e) => e.id == entryId);
      if (j < 0) _fail(QuranPlaylistError.notFound);
      removed = (p.entries[j], j);
      return p.copyWith(entries: [...p.entries]..removeAt(j));
    });
    return removed;
  }

  /// Puts a removed entry back where it was (an undo): the same entry, id
  /// included. Nothing happens when an entry with its id is there again.
  Future<QuranPlaylist> restoreEntry(
    String playlistId,
    QuranPlaylistEntry entry,
    int index,
  ) => _changeOne(playlistId, (p, data) {
    if (p.entries.any((e) => e.id == entry.id)) return p;
    if (!entry.isValidIn(data)) _fail(QuranPlaylistError.invalidReference);
    final at = index.clamp(0, p.entries.length);
    return p.copyWith(entries: [...p.entries]..insert(at, entry));
  });

  /// Moves the entry at [from] so that it ends up at [to].
  Future<QuranPlaylist> moveEntry(String playlistId, int from, int to) =>
      _changeOne(playlistId, (p, _) {
        final n = p.entries.length;
        if (from < 0 || from >= n || to < 0 || to >= n) {
          _fail(QuranPlaylistError.invalidPosition);
        }
        final entries = [...p.entries];
        entries.insert(to, entries.removeAt(from));
        return p.copyWith(entries: entries);
      });

  /// Puts the entries in [entryIds]' order; it must hold every entry once.
  Future<QuranPlaylist> reorderEntries(
    String playlistId,
    List<String> entryIds,
  ) => _changeOne(playlistId, (p, _) {
    final byId = {for (final e in p.entries) e.id: e};
    if (entryIds.length != p.entries.length ||
        entryIds.toSet().length != entryIds.length ||
        !entryIds.every(byId.containsKey)) {
      _fail(QuranPlaylistError.invalidPosition);
    }
    return p.copyWith(entries: [for (final id in entryIds) byId[id]!]);
  });

  /// Removes every entry; the playlist stays.
  Future<QuranPlaylist> clearPlaylist(String playlistId) =>
      _changeOne(playlistId, (p, _) => p.copyWith(entries: const []));

  // ---- Checks ----

  static String _checkedName(
    List<QuranPlaylist> list,
    String name, {
    String? exceptId,
  }) {
    final clean = quranPlaylistCleanName(name);
    if (clean.isEmpty) _fail(QuranPlaylistError.emptyName);
    if (quranPlaylistNameTaken(list, clean, exceptId: exceptId)) {
      _fail(QuranPlaylistError.nameTaken);
    }
    return clean;
  }

  static void _checkAudio(String? reciterId, QuranAudioQuality? quality) {
    if (reciterId != null && quranReciterById(reciterId) == null) {
      _fail(QuranPlaylistError.unknownAudio);
    }
    if (reciterId != null &&
        quality != null &&
        !quranAudioQualitiesFor(reciterId).contains(quality)) {
      _fail(QuranPlaylistError.unknownAudio);
    }
  }
}

Never _fail(QuranPlaylistError error) => throw QuranPlaylistException(error);

final quranPlaylistStoreProvider = Provider<QuranPlaylistStore>(
  (ref) => QuranPlaylistStore(
    ref.watch(settingsRepositoryProvider),
    data: () => ref.read(quranDataProvider.future),
  ),
);

/// The user's playlists, in their order.
final quranPlaylistsProvider = StreamProvider<List<QuranPlaylist>>(
  (ref) => ref.watch(quranPlaylistStoreProvider).watchPlaylists(),
);
