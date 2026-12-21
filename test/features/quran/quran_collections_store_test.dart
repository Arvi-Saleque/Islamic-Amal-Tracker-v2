import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_mark_palette.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_collections.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_saved_search.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

/// Step 05 part 1: collections and the bookmark rules (quran-bookmarks.md).
void main() {
  late AppDatabase database;
  late SettingsRepository settings;
  late QuranReaderStore store;

  setUp(() async {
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
    store = QuranReaderStore(settings);
  });

  tearDown(() => database.close());

  const fatiha2 = QuranRef(1, 2);
  const kursi = QuranRef(2, 255);

  test('bookmarks saved by an older version still read, with their name '
      'and colour, and stay through collection changes', () async {
    // As 2.3.20 wrote them.
    await settings.setSettingValue(
      quranBookmarksKey,
      jsonEncode([
        {
          'id': 'old-1',
          'surah': 2,
          'ayah': 255,
          'label': 'আয়াতুল কুরসি',
          'color': 'amber',
          'created_at': '2026-12-01T10:00:00.000Z',
        },
      ]),
    );
    final fav = await store.createCollection(name: 'প্রিয় আয়াত');
    await store.setAyahCollections(kursi, {fav!.id});
    await store.addToCollection(fav.id, [fatiha2]);

    final list = await store.getBookmarks();
    final old = list.firstWhere((b) => b.ref == kursi);
    expect(old.id, 'old-1');
    expect(old.label, 'আয়াতুল কুরসি');
    expect(old.color, QuranBookmarkColor.amber);
    expect(list.map((b) => b.ref).toSet(), {kursi, fatiha2});
  });

  test('create: name needed, at most 50 letters, no two alike', () async {
    expect(await store.createCollection(name: '   '), isNull);
    final a = await store.createCollection(
      name: '  Favourite   ayahs ',
      icon: QuranCollectionIcon.heart,
      color: AppMarkColor.pink,
    );
    expect(a!.name, 'Favourite ayahs');
    expect(a.icon, QuranCollectionIcon.heart);
    expect(a.color, AppMarkColor.pink);
    expect(await store.createCollection(name: 'favourite AYAHS'), isNull);
    final long = await store.createCollection(name: 'ক' * 80);
    expect(long!.name.runes.length, quranCollectionNameMax);

    expect(
      await store.updateCollection(long.id, name: 'Favourite ayahs'),
      isFalse,
    );
    expect(await store.updateCollection(long.id, name: 'আবার পড়ব'), isTrue);
    expect((await store.getCollections()).map((c) => c.name), [
      'Favourite ayahs',
      'আবার পড়ব',
    ]);
  });

  test('an ayah in several collections, once in each; out of all of them '
      'it stays bookmarked', () async {
    final a = (await store.createCollection(name: 'A'))!;
    final b = (await store.createCollection(name: 'B'))!;

    await store.setAyahCollections(fatiha2, {a.id, b.id});
    expect(await store.getBookmarks(), hasLength(1));
    await store.addToCollection(a.id, [fatiha2, fatiha2]);
    var list = await store.getCollections();
    expect(list.map((c) => c.count), [1, 1]);

    await store.setAyahCollections(fatiha2, {});
    list = await store.getCollections();
    expect(list.map((c) => c.count), [0, 0]);
    expect((await store.getBookmarks()).single.ref, fatiha2);
  });

  test('deleting a collection keeps its ayahs bookmarked; undo puts it '
      'back in its place', () async {
    final a = (await store.createCollection(name: 'A'))!;
    final b = (await store.createCollection(name: 'B'))!;
    await store.addToCollection(a.id, [fatiha2, kursi]);

    final removed = await store.deleteCollection(a.id);
    expect((await store.getCollections()).single.id, b.id);
    expect((await store.getBookmarks()).map((x) => x.ref).toSet(), {
      fatiha2,
      kursi,
    });

    await store.restoreCollection(removed!.$1, removed.$2);
    final list = await store.getCollections();
    expect(list.map((c) => c.name), ['A', 'B']);
    expect(list.first.count, 2);
  });

  test('removing a bookmark takes the ayah out of its collections; undo '
      'brings back both', () async {
    final a = (await store.createCollection(name: 'A'))!;
    await store.addToCollection(a.id, [kursi]);
    await store.addToCollection(a.id, [fatiha2]);

    final removed = await store.removeBookmark(kursi);
    expect(removed!.memberships.keys, [a.id]);
    expect((await store.getBookmarks()).single.ref, fatiha2);
    expect((await store.getCollections()).single.items.map((i) => i.ref), [
      fatiha2,
    ]);

    await store.restoreBookmark(removed);
    expect((await store.getBookmarks()).map((b) => b.ref).toSet(), {
      fatiha2,
      kursi,
    });
    // Back in its old place (by the time it was added).
    expect((await store.getCollections()).single.items.map((i) => i.ref), [
      kursi,
      fatiha2,
    ]);
  });

  test('remove from one collection, move, reorder, pin', () async {
    final a = (await store.createCollection(name: 'A'))!;
    final b = (await store.createCollection(name: 'B'))!;
    final c = (await store.createCollection(name: 'C'))!;
    await store.addToCollection(a.id, [fatiha2, kursi, const QuranRef(3, 2)]);

    final out = await store.removeFromCollection(a.id, kursi);
    expect(out!.ref, kursi);
    expect(await store.getBookmarks(), hasLength(3));
    await store.restoreToCollection(a.id, out);

    await store.moveToCollection(fatiha2, from: a.id, to: b.id);
    var list = await store.getCollections();
    expect(list[0].contains(fatiha2), isFalse);
    expect(list[1].contains(fatiha2), isTrue);

    await store.reorderCollectionItems(a.id, [const QuranRef(3, 2), kursi]);
    list = await store.getCollections();
    expect(list[0].items.map((i) => i.ref), [const QuranRef(3, 2), kursi]);

    await store.reorderCollections([c.id, a.id, b.id]);
    await store.setCollectionPinned(b.id, pinned: true);
    list = await store.getCollections();
    expect(list.map((x) => x.name), ['C', 'A', 'B']);
    expect(
      sortQuranCollections(list, QuranCollectionSort.custom).map((x) => x.name),
      ['B', 'C', 'A'],
    );
  });

  test(
    'suggested collections: only the picked ones, names not taken twice',
    () async {
      await store.createCollection(name: 'প্রিয় আয়াত');
      final made = await store.createSuggestedCollections([
        ('প্রিয় আয়াত', QuranSuggestedCollection.favourite),
        ('মুখস্থ করব', QuranSuggestedCollection.memorize),
      ]);
      expect(made.single.name, 'মুখস্থ করব');
      expect(made.single.icon, QuranSuggestedCollection.memorize.icon);
      expect(await store.getCollections(), hasLength(2));
    },
  );

  test('sorts', () {
    final t = DateTime(2026, 12, 1);
    QuranCollection col(String name, int count, int day, {bool pin = false}) =>
        QuranCollection(
          id: name,
          name: name,
          pinned: pin,
          createdAt: t,
          updatedAt: t.add(Duration(days: day)),
          items: [
            for (var i = 0; i < count; i++)
              QuranCollectionItem(ref: QuranRef(1, i + 1), addedAt: t),
          ],
        );
    final list = [col('b', 1, 3), col('a', 5, 1), col('c', 2, 2, pin: true)];
    List<String> names(QuranCollectionSort s) =>
        sortQuranCollections(list, s).map((c) => c.name).toList();
    expect(names(QuranCollectionSort.updated), ['c', 'b', 'a']);
    expect(names(QuranCollectionSort.name), ['c', 'a', 'b']);
    expect(names(QuranCollectionSort.mostAyahs), ['c', 'a', 'b']);
    expect(names(QuranCollectionSort.custom), ['c', 'b', 'a']);

    final refs = [
      const QuranRef(2, 5),
      const QuranRef(1, 2),
      const QuranRef(3, 1),
    ];
    final at = {refs[0]: 2, refs[1]: 3, refs[2]: 1};
    List<QuranRef> sorted(QuranSavedSort s) => sortQuranSaved(
      refs,
      s,
      refOf: (r) => r,
      savedAt: (r) => t.add(Duration(days: at[r]!)),
    );
    expect(sorted(QuranSavedSort.newest), [refs[1], refs[0], refs[2]]);
    expect(sorted(QuranSavedSort.oldest), [refs[2], refs[0], refs[1]]);
    expect(sorted(QuranSavedSort.mushaf), [refs[1], refs[0], refs[2]]);
    expect(sorted(QuranSavedSort.custom), refs);
  });

  test('broken collections read as nothing, bad parts dropped', () {
    expect(quranCollectionsFromJson('oops'), isEmpty);
    final list = quranCollectionsFromJson(
      jsonEncode([
        {'id': 'x', 'name': ''},
        {
          'id': 'y',
          'name': 'Y',
          'icon': 'unknown',
          'color': 'nope',
          'items': [
            {'s': 1, 'a': 2},
            {'s': 1, 'a': 2},
            {'s': 'bad'},
          ],
        },
        {'id': 'y', 'name': 'again'},
      ]),
    );
    expect(list.single.name, 'Y');
    expect(list.single.icon, QuranCollectionIcon.folder);
    expect(list.single.color, AppMarkColor.gold);
    expect(list.single.count, 1);
  });

  test('saved search: surah name, number, Arabic and meaning words', () {
    bool m(String q, {String? arabic, String? meaning}) =>
        QuranSavedQuery(q).matches(fatiha2, arabic: arabic, meaning: meaning);
    expect(m(''), isTrue);
    expect(m('ফাতিহা'), isTrue);
    expect(m('fatiha'), isTrue);
    expect(m('১:২'), isTrue);
    expect(m('বাকারা'), isFalse);
    expect(m('الحمد', arabic: 'ٱلْحَمْدُ لِلَّهِ'), isTrue);
    expect(
      m('প্রশংসা আল্লাহ', meaning: 'যাবতীয় প্রশংসা আল্লাহ তাআলার'),
      isTrue,
    );
    expect(m('ধৈর্য', meaning: 'যাবতীয় প্রশংসা'), isFalse);
  });
}
