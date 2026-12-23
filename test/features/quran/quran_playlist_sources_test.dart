import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_library.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_storage.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_import.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_files.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_collections.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist_sources.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 03 (docs/notes/quran-playlist.md): collections and
/// bookmarks played directly, and made into or added to playlists.
void main() {
  late AppDatabase database;
  late SettingsRepository settings;
  late QuranReaderStore reader;
  late QuranPlaylistStore store;
  late FakeEngine engine;
  late FakeHost host;
  late QuranPlaylistPlayer player;
  late QuranPlaylistImporter importer;
  String? account = 'user:a';
  var ids = 0;
  var now = DateTime.utc(2026, 12, 23, 10);
  const labels = QuranAudioLabels(bangla: true);

  setUp(() async {
    ids = 0;
    account = 'user:a';
    now = DateTime.utc(2026, 12, 23, 10);
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final deviceId = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    settings = SettingsRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
      deviceIdService: deviceId,
    );
    await deviceId.getOrCreateDeviceId();
    reader = QuranReaderStore(settings);
    store = QuranPlaylistStore(
      settings,
      data: () async => quran,
      clock: () => now,
      newId: () => 'id${++ids}',
    );
    engine = FakeEngine();
    host = FakeHost(engine);
    player = QuranPlaylistPlayer(
      host: host,
      data: () async => quran,
      usualChoice: () async => const QuranAudioChoice(),
    );
    importer = QuranPlaylistImporter(
      store: store,
      player: player,
      collections: reader.getCollections,
      bookmarks: reader.getBookmarks,
      data: () async => quran,
      accountKey: () => account,
    );
  });

  tearDown(() => database.close());

  QuranAudioState st() => host.current!.value;

  Matcher refused(QuranPlaylistError e) =>
      throwsA(isA<QuranPlaylistException>().having((x) => x.error, 'error', e));

  /// "আমার প্রিয় আয়াত": 2:255, 13:28, 94:5, 94:6, 39:53, added in that
  /// order a minute apart.
  Future<QuranCollection> favourites() async {
    final c = (await reader.createCollection(name: 'আমার প্রিয় আয়াত'))!;
    final refs = [
      const QuranRef(2, 255),
      const QuranRef(13, 28),
      const QuranRef(94, 5),
      const QuranRef(94, 6),
      const QuranRef(39, 53),
    ];
    for (final (i, r) in refs.indexed) {
      await reader.addToCollection(c.id, [
        r,
      ], now: DateTime.utc(2026, 12, 20, 8, i));
    }
    return (await reader.getCollections()).single;
  }

  Future<void> bookmark(QuranRef r, int minute, {String label = ''}) => reader
      .addBookmark(r, label: label, now: DateTime.utc(2026, 12, 21, 8, minute));

  group('a collection played directly', () {
    test('plays in the page order and saves nothing', () async {
      final c = await favourites();
      final (pick, error) = await importer.playCollection(c.id, labels);
      expect(error, isNull);
      // The page opens newest first.
      expect(pick.refs, [
        const QuranRef(39, 53),
        const QuranRef(94, 6),
        const QuranRef(94, 5),
        const QuranRef(13, 28),
        const QuranRef(2, 255),
      ]);
      final queue = st().plan!.queue!;
      expect(queue.source, QuranAudioQueueSource.collection);
      expect(queue.entries, hasLength(5));
      expect(st().plan!.clips.map((x) => x.ref), pick.refs);
      expect(await settings.getSettingValue(quranPlaylistsKey), isNull);
      // The collection itself is untouched.
      expect(
        (await reader.getCollections()).single.items.map((i) => i.ref),
        c.items.map((i) => i.ref),
      );
    });

    test('other orders and a selection keep the page order', () async {
      final c = await favourites();
      final mushaf = await importer.fromCollection(
        c.id,
        sort: QuranSavedSort.mushaf,
      );
      expect(mushaf.refs.first, const QuranRef(2, 255));
      expect(mushaf.refs.last, const QuranRef(94, 6));
      final some = await importer.fromCollection(
        c.id,
        sort: QuranSavedSort.oldest,
        only: {const QuranRef(94, 5), const QuranRef(2, 255)},
      );
      expect(some.refs, [const QuranRef(2, 255), const QuranRef(94, 5)]);
    });

    test('is never stopped for missing from the saved playlists', () async {
      final c = await favourites();
      await importer.playCollection(c.id, labels);
      await store.createPlaylist('Other');
      expect(await player.stopIfGone(await store.getPlaylists()), isFalse);
      expect(await player.stopIfGone(const []), isFalse);
      expect(st().status, isNot(QuranAudioStatus.idle));
    });

    test(
      'an edit or delete of the collection changes nothing that plays',
      () async {
        final c = await favourites();
        await importer.playCollection(c.id, labels);
        final before = st().plan!.clips.length;
        await reader.removeFromCollection(c.id, const QuranRef(2, 255));
        await reader.deleteCollection(c.id);
        expect(st().plan!.clips.length, before);
        expect(st().status, isNot(QuranAudioStatus.idle));
      },
    );

    test('the lock screen says "collection", never its name', () async {
      final c = await favourites();
      await importer.playCollection(c.id, labels);
      final album = labels.playlist(st().plan!, 0);
      expect(album, startsWith('কালেকশন · অংশ ১/৫'));
      expect(album, isNot(contains('প্রিয়')));
      expect(st().plan!.queue!.name, isEmpty);
    });

    test('start from a chosen ayah of it', () async {
      final c = await favourites();
      await importer.playCollection(c.id, labels, from: const QuranRef(13, 28));
      expect(st().plan!.clips[st().index].ref, const QuranRef(13, 28));
    });

    test('empty, gone or with an ayah outside the Quran', () async {
      final empty = (await reader.createCollection(name: 'খালি'))!;
      final (pick, error) = await importer.playCollection(empty.id, labels);
      expect(pick.isEmpty, isTrue);
      expect(error, QuranPlaylistPlayError.empty);
      expect(host.current, isNull);
      final gone = await importer.fromCollection(
        'nope',
        only: {const QuranRef(1, 1)},
      );
      expect(gone.refs, isEmpty);
      expect(gone.excluded.single.reason, QuranPlaylistSkipReason.missing);
      // A saved collection with an ayah that is not in the Quran.
      await settings.setSettingValue(
        quranCollectionsKey,
        quranCollectionsToJson([
          QuranCollection(
            id: 'bad',
            name: 'bad',
            createdAt: now,
            updatedAt: now,
            items: [
              QuranCollectionItem(ref: const QuranRef(2, 300), addedAt: now),
              QuranCollectionItem(ref: const QuranRef(2, 3), addedAt: now),
            ],
          ),
        ]),
      );
      final bad = await importer.fromCollection('bad');
      expect(bad.refs, [const QuranRef(2, 3)]);
      expect(bad.excluded.single.ref, const QuranRef(2, 300));
      expect(bad.excluded.single.reason, QuranPlaylistSkipReason.invalid);
    });
  });

  group('bookmarks', () {
    setUp(() async {
      await bookmark(const QuranRef(2, 255), 1, label: 'my private label');
      await bookmark(const QuranRef(67, 1), 2);
      await bookmark(const QuranRef(1, 1), 3);
    });

    test('a selection plays in the order it was chosen', () async {
      final (pick, error) = await importer.playBookmarks(
        labels,
        selected: [
          const QuranRef(67, 1),
          const QuranRef(1, 1),
          const QuranRef(2, 255),
        ],
      );
      expect(error, isNull);
      expect(pick.refs, [
        const QuranRef(67, 1),
        const QuranRef(1, 1),
        const QuranRef(2, 255),
      ]);
      expect(st().plan!.queue!.source, QuranAudioQueueSource.bookmarks);
      // 67:1 starts its surah: the usual bismillah before it.
      expect(st().plan!.clips.first.isBismillah, isTrue);
      expect(labels.playlist(st().plan!, 1), startsWith('বুকমার্ক · অংশ ১/৩'));
    });

    test(
      'all of them as the list shows them; Quran order only if asked',
      () async {
        final all = await importer.fromBookmarks();
        expect(all.refs, [
          const QuranRef(1, 1),
          const QuranRef(67, 1),
          const QuranRef(2, 255),
        ]);
        final mushaf = await importer.fromBookmarks(mushafOrder: true);
        expect(mushaf.refs.first, const QuranRef(1, 1));
        expect(mushaf.refs.last, const QuranRef(67, 1));
      },
    );

    test('one bookmark, and start from a chosen one', () async {
      final (one, _) = await importer.playBookmarks(
        labels,
        selected: [const QuranRef(2, 255)],
      );
      expect(one.refs, [const QuranRef(2, 255)]);
      expect(st().plan!.clips.single.ref, const QuranRef(2, 255));
      await importer.playBookmarks(labels, from: const QuranRef(67, 1));
      expect(st().plan!.clips[st().index].ref, const QuranRef(67, 1));
      expect(st().plan!.clips[st().index].isBismillah, isTrue);
    });

    test('chosen twice, deleted or empty selection', () async {
      final pick = await importer.fromBookmarks(
        selected: [
          const QuranRef(2, 255),
          const QuranRef(2, 255),
          const QuranRef(3, 3),
        ],
      );
      expect(pick.refs, [const QuranRef(2, 255)]);
      expect(pick.excluded.map((x) => x.reason), [
        QuranPlaylistSkipReason.duplicate,
        QuranPlaylistSkipReason.missing,
      ]);
      final none = await importer.fromBookmarks(selected: const []);
      expect(none.isEmpty, isTrue);
      await expectLater(
        importer.createPlaylist('X', none),
        refused(QuranPlaylistError.emptySelection),
      );
    });

    test('a playlist from bookmarks holds references only', () async {
      final pick = await importer.fromBookmarks();
      final p = await importer.createPlaylist('রাতে', pick);
      expect(p.entries.map((e) => e.start), pick.refs);
      expect(
        p.entries.every((e) => e.kind == QuranPlaylistEntryKind.ayah),
        isTrue,
      );
      final raw = await settings.getSettingValue(quranPlaylistsKey);
      expect(raw, isNot(contains('my private label')));
      // The bookmarks themselves are untouched.
      expect((await reader.getBookmarks()).first.ref, const QuranRef(1, 1));
      expect(await reader.getBookmarks(), hasLength(3));
    });
  });

  group('into saved playlists', () {
    test(
      'a collection becomes its own playlist; later changes stay apart',
      () async {
        final c = await favourites();
        final collectionsBefore = await settings.getSettingValue(
          quranCollectionsKey,
        );
        final p = await importer.createPlaylist(
          'প্রিয়',
          await importer.fromCollection(c.id),
        );
        expect(p.entryCount, 5);
        expect(p.entries.map((e) => e.id).toSet(), hasLength(5));
        expect(
          await settings.getSettingValue(quranCollectionsKey),
          collectionsBefore,
        );
        await reader.removeFromCollection(c.id, const QuranRef(13, 28));
        await reader.deleteCollection(c.id);
        final saved = (await store.getPlaylist(p.id))!;
        expect(saved.entryCount, 5);
        expect(saved.entries[3].start, const QuranRef(13, 28));
      },
    );

    test('add a selection to a playlist: all at once, in order', () async {
      final c = await favourites();
      final p = await store.createPlaylist('Night');
      await store.addSurah(p.id, 67);
      final added = await importer.addToPlaylist(
        p.id,
        await importer.fromCollection(
          c.id,
          only: {const QuranRef(94, 5), const QuranRef(94, 6)},
        ),
        requestId: 'tap-1',
      );
      expect(added.map((e) => e.start), [
        const QuranRef(94, 6),
        const QuranRef(94, 5),
      ]);
      final saved = (await store.getPlaylist(p.id))!;
      expect(saved.entries.map((e) => e.surah), [67, 94, 94]);
    });

    test(
      'the same tap twice adds once; a new tap repeats on purpose',
      () async {
        final c = await favourites();
        final p = await store.createPlaylist('Hifz');
        final pick = await importer.fromCollection(c.id);
        final a = await importer.addToPlaylist(p.id, pick, requestId: 't1');
        final b = await importer.addToPlaylist(p.id, pick, requestId: 't1');
        expect(b.map((e) => e.id), a.map((e) => e.id));
        expect((await store.getPlaylist(p.id))!.entryCount, 5);
        await importer.addToPlaylist(p.id, pick, requestId: 't2');
        expect((await store.getPlaylist(p.id))!.entryCount, 10);
        // Creating twice from one tap makes one playlist.
        final x = await importer.createPlaylist('Once', pick, requestId: 't3');
        final y = await importer.createPlaylist('Once', pick, requestId: 't3');
        expect(y.id, x.id);
        expect(await store.getPlaylists(), hasLength(2));
      },
    );

    test('one bad entry in a bulk add writes nothing', () async {
      final p = await store.createPlaylist('A');
      await expectLater(
        store.addEntries(p.id, [
          const QuranPlaylistTarget.ayah(QuranRef(2, 255)),
          const QuranPlaylistTarget.ayah(QuranRef(2, 300)),
        ]),
        refused(QuranPlaylistError.invalidReference),
      );
      expect((await store.getPlaylist(p.id))!.entries, isEmpty);
      await expectLater(
        store.addEntries(p.id, const []),
        refused(QuranPlaylistError.emptySelection),
      );
    });

    test('surah, ayah and range adds keep their exact bounds', () async {
      final p = await store.createPlaylist('A');
      await importer.addSurah(p.id, 112);
      await importer.addAyah(p.id, const QuranRef(2, 255));
      await importer.addRange(
        p.id,
        const QuranRange(QuranRef(2, 285), QuranRef(3, 2)),
      );
      final saved = (await store.getPlaylist(p.id))!;
      expect(saved.ayahCountIn(quran), 4 + 1 + 4);
      expect(saved.entries.last.end, const QuranRef(3, 2));
    });
  });

  group('accounts', () {
    test('another account signed in meanwhile: nothing is written', () async {
      final c = await favourites();
      final p = await store.createPlaylist('A');
      final pick = await importer.fromCollection(c.id);
      var calls = 0;
      // The account changes after picking, before the write.
      final changing = QuranPlaylistImporter(
        store: store,
        player: player,
        collections: reader.getCollections,
        bookmarks: reader.getBookmarks,
        data: () async => quran,
        accountKey: () => calls++ == 0 ? 'user:a' : 'user:b',
      );
      await expectLater(
        changing.addToPlaylist(p.id, pick),
        refused(QuranPlaylistError.accountChanged),
      );
      calls = 0;
      final again = QuranPlaylistImporter(
        store: store,
        player: player,
        collections: reader.getCollections,
        bookmarks: reader.getBookmarks,
        data: () async => quran,
        accountKey: () => calls++ == 0 ? 'user:a' : 'guest',
      );
      await expectLater(
        again.createPlaylist('B', pick),
        refused(QuranPlaylistError.accountChanged),
      );
      expect(await store.getPlaylists(), hasLength(1));
      expect((await store.getPlaylist(p.id))!.entries, isEmpty);
    });

    test('any queue stops when the account changes', () async {
      final c = await favourites();
      await importer.playCollection(c.id, labels);
      expect(await player.stopIfAccountChanged('user:a', null), isFalse);
      expect(await player.stopIfAccountChanged('user:a', 'user:a'), isFalse);
      expect(st().status, isNot(QuranAudioStatus.idle));
      expect(await player.stopIfAccountChanged('user:a', 'guest'), isTrue);
      expect(st().status, QuranAudioStatus.idle);
      // A single range is left alone.
      await host.current!.start(plan(2, 30, 2, 31));
      expect(await player.stopIfAccountChanged('user:a', 'user:b'), isFalse);
    });

    test('the key: signed in, signed out, or in between', () {
      const user = AuthUser(id: 'u1', email: 'a@b.c');
      expect(quranAudioAccountKey(const AuthAuthenticated(user)), 'user:u1');
      expect(quranAudioAccountKey(const AuthUnauthenticated()), 'guest');
      expect(quranAudioAccountKey(const AuthLoading()), isNull);
      expect(quranAudioAccountKey(const AuthInitial()), isNull);
    });
  });

  group('offline first', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('quran_playlist_p3_');
    });

    tearDown(() => tmp.delete(recursive: true));

    test('a collection played directly uses the files on the phone', () async {
      final storage = QuranAudioStorage(
        downloadsRoot: Directory('${tmp.path}/d'),
        cacheRoot: Directory('${tmp.path}/c'),
      );
      final c = await favourites();
      final pick = await importer.fromCollection(c.id);
      final p = await player.planFor(
        quranTransientPlaylist('collection:${c.id}', pick),
        source: QuranAudioQueueSource.collection,
      );
      final kursi = p.clips.lastWhere((x) => x.ref == const QuranRef(2, 255));
      final f = storage.download(quranAudioKeyOf(p, kursi));
      await f.parent.create(recursive: true);
      await f.writeAsBytes([1, 2, 3]);
      final r = await resolveQuranAudioPlan(p, storage);
      expect(r.plan.queue!.source, QuranAudioQueueSource.collection);
      expect(r.plan.clips.last.candidates.first.sourceId, 'download');
      expect(r.downloaded, 1);
    });
  });
}
