import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_collections.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import '../domain/quran_playlist_sources.dart';
import 'quran_audio_service.dart';
import 'quran_playlist_player.dart';
import 'quran_playlist_store.dart';
import 'quran_reader_store.dart';
import 'quran_repository.dart';

/// Which account the app is signed in as, for telling an account change
/// apart: `user:` and the id, `guest`, or null while signing in or out.
String? quranAudioAccountKey(AuthState state) => switch (state) {
  AuthAuthenticated(:final user) => 'user:${user.id}',
  AuthUnauthenticated() => 'guest',
  _ => null,
};

final quranAccountKeyProvider = Provider<String?>(
  (ref) => quranAudioAccountKey(ref.watch(authNotifierProvider)),
);

/// Collections and bookmarks into playlists, and played directly
/// (Playlist Phase 03, docs/notes/quran-playlist.md). It only reads
/// bookmarks and collections; nothing here changes or deletes them. Only
/// Quran references are taken.
class QuranPlaylistImporter {
  QuranPlaylistImporter({
    required QuranPlaylistStore store,
    required QuranPlaylistPlayer player,
    required Future<List<QuranCollection>> Function() collections,
    required Future<List<QuranBookmark>> Function() bookmarks,
    required Future<QuranData> Function() data,
    required String? Function() accountKey,
  }) : _store = store,
       _player = player,
       _collections = collections,
       _bookmarks = bookmarks,
       _data = data,
       _accountKey = accountKey;

  final QuranPlaylistStore _store;
  final QuranPlaylistPlayer _player;
  final Future<List<QuranCollection>> Function() _collections;
  final Future<List<QuranBookmark>> Function() _bookmarks;
  final Future<QuranData> Function() _data;
  final String? Function() _accountKey;

  // ---- Picking ----

  /// The collection's ayahs in its page's order ([sort]), or only [only]
  /// of them. An empty pick when the collection is gone.
  Future<QuranPlaylistPick> fromCollection(
    String collectionId, {
    QuranSavedSort sort = QuranSavedSort.newest,
    Set<QuranRef>? only,
  }) async {
    final data = await _data();
    final c = (await _collections())
        .where((c) => c.id == collectionId)
        .firstOrNull;
    if (c == null) {
      return QuranPlaylistPick(
        refs: const [],
        excluded: [
          for (final r in only ?? const <QuranRef>{})
            (ref: r, reason: QuranPlaylistSkipReason.missing),
        ],
      );
    }
    return quranCollectionPick(c, data, sort: sort, only: only);
  }

  /// [selected] bookmarks in the order they were chosen, or every
  /// bookmark as the list shows them (newest first). Never put in Quran
  /// order unless [mushafOrder].
  Future<QuranPlaylistPick> fromBookmarks({
    List<QuranRef>? selected,
    bool mushafOrder = false,
  }) async {
    final data = await _data();
    final all = [for (final b in await _bookmarks()) b.ref];
    final wanted = [...(selected ?? all)];
    if (mushafOrder) wanted.sort();
    return quranPlaylistPick(wanted, inSource: all.toSet(), data: data);
  }

  // ---- Saving ----

  /// A new, separate playlist with [pick]'s ayahs: later changes to the
  /// collection or bookmarks never touch it.
  Future<QuranPlaylist> createPlaylist(
    String name,
    QuranPlaylistPick pick, {
    String? requestId,
  }) {
    final start = _accountKey();
    return _store.createPlaylistWith(
      name,
      pick.targets,
      requestId: requestId,
      stillSameAccount: () => _accountKey() == start,
    );
  }

  /// [pick]'s ayahs at the end of a saved playlist, all at once.
  Future<List<QuranPlaylistEntry>> addToPlaylist(
    String playlistId,
    QuranPlaylistPick pick, {
    String? requestId,
  }) {
    final start = _accountKey();
    return _store.addEntries(
      playlistId,
      pick.targets,
      requestId: requestId,
      stillSameAccount: () => _accountKey() == start,
    );
  }

  /// A whole surah, one ayah or a range into a saved playlist.
  Future<QuranPlaylistEntry> addSurah(String playlistId, int surah) =>
      _store.addSurah(playlistId, surah);

  Future<QuranPlaylistEntry> addAyah(String playlistId, QuranRef ayah) =>
      _store.addAyah(playlistId, ayah);

  Future<QuranPlaylistEntry> addRange(String playlistId, QuranRange range) =>
      _store.addRange(playlistId, range);

  // ---- Playing directly ----

  /// Plays [pick] now, as a passing copy that is never saved, from
  /// [from] when it is one of its ayahs.
  Future<QuranPlaylistPlayError?> play(
    QuranPlaylistPick pick,
    QuranAudioLabels labels, {
    required QuranAudioQueueSource source,
    required String id,
    QuranRef? from,
  }) {
    final playlist = quranTransientPlaylist(id, pick);
    final at = from == null ? 0 : pick.refs.indexOf(from);
    return _player.play(
      playlist,
      labels,
      entryIndex: at < 0 ? 0 : at,
      source: source,
    );
  }

  /// A collection now, in its page's order (or only [only] of it).
  Future<(QuranPlaylistPick, QuranPlaylistPlayError?)> playCollection(
    String collectionId,
    QuranAudioLabels labels, {
    QuranSavedSort sort = QuranSavedSort.newest,
    Set<QuranRef>? only,
    QuranRef? from,
  }) async {
    final pick = await fromCollection(collectionId, sort: sort, only: only);
    final error = await play(
      pick,
      labels,
      source: QuranAudioQueueSource.collection,
      id: 'collection:$collectionId',
      from: from,
    );
    return (pick, error);
  }

  /// Bookmarks now: [selected] in the order chosen, or all of them.
  Future<(QuranPlaylistPick, QuranPlaylistPlayError?)> playBookmarks(
    QuranAudioLabels labels, {
    List<QuranRef>? selected,
    QuranRef? from,
  }) async {
    final pick = await fromBookmarks(selected: selected);
    final error = await play(
      pick,
      labels,
      source: QuranAudioQueueSource.bookmarks,
      id: 'bookmarks',
      from: from,
    );
    return (pick, error);
  }
}

final quranPlaylistImporterProvider = Provider<QuranPlaylistImporter>((ref) {
  final reader = ref.watch(quranReaderStoreProvider);
  return QuranPlaylistImporter(
    store: ref.watch(quranPlaylistStoreProvider),
    player: ref.watch(quranPlaylistPlayerProvider),
    collections: reader.getCollections,
    bookmarks: reader.getBookmarks,
    data: () => ref.read(quranDataProvider.future),
    accountKey: () => ref.read(quranAccountKeyProvider),
  );
});
