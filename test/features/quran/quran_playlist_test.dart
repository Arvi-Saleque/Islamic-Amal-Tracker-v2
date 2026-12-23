import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_playlist_test_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 01 (docs/notes/quran-playlist.md): the model, its
/// rules and the store.
void main() {
  late AppDatabase database;
  late SettingsRepository settings;
  late QuranPlaylistStore store;
  var ids = 0;
  var now = DateTime.utc(2026, 12, 23, 10);

  SettingsRepository makeSettings() {
    final deviceId = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    return SettingsRepository(
      database: database,
      outboxWriter: SyncOutboxWriter(SyncOutboxDao(database)),
      deviceIdService: deviceId,
    );
  }

  QuranPlaylistStore makeStore(SettingsRepository s) => QuranPlaylistStore(
    s,
    data: () async => quran,
    clock: () => now,
    newId: () => 'id${++ids}',
  );

  setUp(() async {
    ids = 0;
    now = DateTime.utc(2026, 12, 23, 10);
    database = AppDatabase.forTesting(NativeDatabase.memory());
    settings = makeSettings();
    store = makeStore(settings);
  });

  tearDown(() => database.close());

  Matcher refused(QuranPlaylistError e) =>
      throwsA(isA<QuranPlaylistException>().having((x) => x.error, 'error', e));

  /// The user's example: Mulk, Baqarah 255, 285–286, Ikhlas, Falaq, Nas.
  Future<QuranPlaylist> sleepList() async {
    final p = await store.createPlaylist('ঘুমানোর আগে');
    await store.addSurah(p.id, 67);
    await store.addAyah(p.id, const QuranRef(2, 255));
    await store.addRange(
      p.id,
      const QuranRange(QuranRef(2, 285), QuranRef(2, 286)),
    );
    for (final s in [112, 113, 114]) {
      await store.addSurah(p.id, s);
    }
    return (await store.getPlaylist(p.id))!;
  }

  group('playlists', () {
    test('create keeps the name, timestamps and an empty list', () async {
      final p = await store.createPlaylist('  সকালের   তিলাওয়াত ');
      expect(p.name, 'সকালের তিলাওয়াত');
      expect(p.entries, isEmpty);
      expect(p.createdAt, now);
      expect(p.updatedAt, now);
      expect(p.ayahCountIn(quran), 0);
      expect(await store.getPlaylists(), hasLength(1));
    });

    test('names: empty, taken (any case) and too long', () async {
      await store.createPlaylist('Morning');
      await expectLater(
        store.createPlaylist('   '),
        refused(QuranPlaylistError.emptyName),
      );
      await expectLater(
        store.createPlaylist(' morning '),
        refused(QuranPlaylistError.nameTaken),
      );
      final long = await store.createPlaylist('ক' * 80);
      expect(long.name.runes.length, quranPlaylistNameMax);
    });

    test('rename, and a rename to its own name in another case', () async {
      final a = await store.createPlaylist('A');
      await store.createPlaylist('B');
      now = now.add(const Duration(minutes: 5));
      final renamed = await store.renamePlaylist(a.id, 'Night');
      expect(renamed.name, 'Night');
      expect(renamed.updatedAt, now);
      expect(renamed.createdAt, a.createdAt);
      await expectLater(
        store.renamePlaylist(a.id, 'b'),
        refused(QuranPlaylistError.nameTaken),
      );
      expect((await store.renamePlaylist(a.id, 'NIGHT')).name, 'NIGHT');
      await expectLater(
        store.renamePlaylist('missing', 'X'),
        refused(QuranPlaylistError.notFound),
      );
    });

    test('delete removes only that playlist and gives its place', () async {
      final a = await store.createPlaylist('A');
      final b = await store.createPlaylist('B');
      final (gone, at) = await store.deletePlaylist(a.id);
      expect(gone.id, a.id);
      expect(at, 0);
      expect((await store.getPlaylists()).map((p) => p.id), [b.id]);
      await expectLater(
        store.deletePlaylist(a.id),
        refused(QuranPlaylistError.notFound),
      );
    });

    test('reorder playlists needs every playlist once', () async {
      final a = await store.createPlaylist('A');
      final b = await store.createPlaylist('B');
      await store.reorderPlaylists([b.id, a.id]);
      expect((await store.getPlaylists()).map((p) => p.name), ['B', 'A']);
      await expectLater(
        store.reorderPlaylists([b.id]),
        refused(QuranPlaylistError.invalidPosition),
      );
      await expectLater(
        store.reorderPlaylists([b.id, b.id]),
        refused(QuranPlaylistError.invalidPosition),
      );
    });

    test('preferred reciter and quality, and back to the usual', () async {
      final p = await store.createPlaylist('A');
      final q = quranAudioQualitiesFor('husary').first;
      final set = await store.setPlaylistAudio(
        p.id,
        reciterId: 'husary',
        quality: q,
      );
      expect(set.reciterId, 'husary');
      expect(set.quality, q);
      final missing = QuranAudioQuality.values
          .where((x) => !quranAudioQualitiesFor('husary').contains(x))
          .firstOrNull;
      if (missing != null) {
        await expectLater(
          store.setPlaylistAudio(p.id, reciterId: 'husary', quality: missing),
          refused(QuranPlaylistError.unknownAudio),
        );
      }
      await expectLater(
        store.setPlaylistAudio(p.id, reciterId: 'nobody'),
        refused(QuranPlaylistError.unknownAudio),
      );
      final cleared = await store.setPlaylistAudio(p.id);
      expect(cleared.reciterId, isNull);
      expect(cleared.quality, isNull);
    });
  });

  group('entries', () {
    test('the sample playlist: order, kinds and counts', () async {
      final p = await sleepList();
      expect(p.entries.map((e) => e.kind), [
        QuranPlaylistEntryKind.surah,
        QuranPlaylistEntryKind.ayah,
        QuranPlaylistEntryKind.range,
        QuranPlaylistEntryKind.surah,
        QuranPlaylistEntryKind.surah,
        QuranPlaylistEntryKind.surah,
      ]);
      expect(p.entries.map((e) => e.surah), [67, 2, 2, 112, 113, 114]);
      expect(p.entryCount, 6);
      // Mulk 30 + 1 + 2 + Ikhlas 4 + Falaq 5 + Nas 6.
      expect(p.ayahCountIn(quran), 48);
      expect(
        p.rangesIn(quran).first,
        const QuranRange(QuranRef(67, 1), QuranRef(67, 30)),
      );
      expect(p.entries.map((e) => e.id).toSet(), hasLength(6));
    });

    test('a range may run over surahs and is counted whole', () async {
      final p = await store.createPlaylist('A');
      final e = await store.addRange(
        p.id,
        const QuranRange(QuranRef(2, 285), QuranRef(3, 5)),
      );
      expect(e.ayahCountIn(quran), 7);
    });

    test('boundaries: first and last ayahs pass, outside fails', () async {
      final p = await store.createPlaylist('A');
      await store.addAyah(p.id, const QuranRef(1, 1));
      await store.addAyah(p.id, const QuranRef(114, 6));
      await store.addSurah(p.id, 1);
      await store.addSurah(p.id, 114);
      await store.addRange(
        p.id,
        const QuranRange(QuranRef(1, 1), QuranRef(114, 6)),
      );
      for (final bad in <Future<Object?> Function()>[
        () => store.addSurah(p.id, 0),
        () => store.addSurah(p.id, 115),
        () => store.addAyah(p.id, const QuranRef(1, 8)),
        () => store.addAyah(p.id, const QuranRef(2, 0)),
        () => store.addAyah(p.id, const QuranRef(115, 1)),
        () => store.addRange(
          p.id,
          const QuranRange(QuranRef(2, 10), QuranRef(2, 5)),
        ),
        () => store.addRange(
          p.id,
          const QuranRange(QuranRef(3, 1), QuranRef(2, 286)),
        ),
        () => store.addRange(
          p.id,
          const QuranRange(QuranRef(2, 280), QuranRef(2, 287)),
        ),
      ]) {
        await expectLater(bad(), refused(QuranPlaylistError.invalidReference));
      }
      final saved = (await store.getPlaylist(p.id))!;
      expect(saved.entryCount, 5);
      expect(saved.ayahCountIn(quran), 1 + 1 + 7 + 6 + quran.ayahCount);
    });

    test('intentional repeats are kept and counted each time', () async {
      final p = await store.createPlaylist('Hifz');
      for (var i = 0; i < 3; i++) {
        await store.addAyah(p.id, const QuranRef(2, 255));
      }
      await store.addSurah(p.id, 112);
      await store.addSurah(p.id, 112);
      final saved = (await store.getPlaylist(p.id))!;
      expect(saved.entryCount, 5);
      expect(saved.entries.map((e) => e.id).toSet(), hasLength(5));
      expect(saved.ayahCountIn(quran), 3 + 4 + 4);
    });

    test('the same submission twice adds one entry', () async {
      final p = await store.createPlaylist('A');
      final results = await Future.wait([
        store.addAyah(p.id, const QuranRef(2, 255), requestId: 'tap-1'),
        store.addAyah(p.id, const QuranRef(2, 255), requestId: 'tap-1'),
      ]);
      expect(results[0].id, results[1].id);
      await store.addAyah(p.id, const QuranRef(2, 255), requestId: 'tap-2');
      expect((await store.getPlaylist(p.id))!.entryCount, 2);
    });

    test('quick changes in a row all land', () async {
      final p = await store.createPlaylist('A');
      await Future.wait([
        for (var s = 1; s <= 10; s++) store.addSurah(p.id, s),
      ]);
      final saved = (await store.getPlaylist(p.id))!;
      expect(saved.entries.map((e) => e.surah), [
        for (var s = 1; s <= 10; s++) s,
      ]);
    });

    test('add at a place, and a place outside the list', () async {
      final p = await store.createPlaylist('A');
      await store.addSurah(p.id, 112);
      await store.addSurah(p.id, 114);
      await store.addEntry(p.id, QuranPlaylistTarget.surah(113), index: 1);
      expect((await store.getPlaylist(p.id))!.entries.map((e) => e.surah), [
        112,
        113,
        114,
      ]);
      await expectLater(
        store.addEntry(p.id, QuranPlaylistTarget.surah(1), index: 9),
        refused(QuranPlaylistError.invalidPosition),
      );
    });

    test('remove one copy keeps the others; returns its place', () async {
      final p = await store.createPlaylist('A');
      final a = await store.addSurah(p.id, 112);
      final b = await store.addSurah(p.id, 112);
      final (gone, at) = await store.removeEntry(p.id, a.id);
      expect(gone.id, a.id);
      expect(at, 0);
      expect((await store.getPlaylist(p.id))!.entries.single.id, b.id);
      await expectLater(
        store.removeEntry(p.id, a.id),
        refused(QuranPlaylistError.notFound),
      );
    });

    test('move and reorder keep exactly the order asked for', () async {
      final p = await sleepList();
      final moved = await store.moveEntry(p.id, 5, 0);
      expect(moved.entries.map((e) => e.surah), [114, 67, 2, 2, 112, 113]);
      final back = await store.moveEntry(p.id, 0, 5);
      expect(back.entries.map((e) => e.id), p.entries.map((e) => e.id));
      final reversed = await store.reorderEntries(
        p.id,
        p.entries.reversed.map((e) => e.id).toList(),
      );
      expect(reversed.entries.map((e) => e.surah), [114, 113, 112, 2, 2, 67]);
      await expectLater(
        store.moveEntry(p.id, 0, 6),
        refused(QuranPlaylistError.invalidPosition),
      );
      await expectLater(
        store.reorderEntries(p.id, [p.entries.first.id]),
        refused(QuranPlaylistError.invalidPosition),
      );
    });

    test('edit keeps the id and place, checks the new reference', () async {
      final p = await sleepList();
      final target = p.entries[1];
      final edited = await store.editEntry(
        p.id,
        target.id,
        QuranPlaylistTarget.range(
          const QuranRange(QuranRef(2, 255), QuranRef(2, 257)),
        ),
      );
      expect(edited.entries[1].id, target.id);
      expect(edited.entries[1].kind, QuranPlaylistEntryKind.range);
      expect(edited.ayahCountIn(quran), 50);
      await expectLater(
        store.editEntry(
          p.id,
          target.id,
          const QuranPlaylistTarget.ayah(QuranRef(2, 300)),
        ),
        refused(QuranPlaylistError.invalidReference),
      );
      await expectLater(
        store.editEntry(p.id, 'missing', QuranPlaylistTarget.surah(1)),
        refused(QuranPlaylistError.notFound),
      );
    });

    test('clear empties the playlist but keeps it', () async {
      final p = await sleepList();
      final cleared = await store.clearPlaylist(p.id);
      expect(cleared.entries, isEmpty);
      expect(cleared.name, 'ঘুমানোর আগে');
      expect(await store.getPlaylists(), hasLength(1));
    });
  });

  group('duplicate', () {
    test('a copy has new ids and changes apart from the original', () async {
      final p = await sleepList();
      await store.setPlaylistAudio(p.id, reciterId: 'alafasy');
      final copy = await store.duplicatePlaylist(p.id);
      expect(copy.name, 'ঘুমানোর আগে (2)');
      expect(copy.id, isNot(p.id));
      expect(copy.reciterId, 'alafasy');
      expect(
        copy.entries
            .map((e) => e.id)
            .toSet()
            .intersection(p.entries.map((e) => e.id).toSet()),
        isEmpty,
      );
      expect(copy.ayahCountIn(quran), p.ayahCountIn(quran));
      final list = await store.getPlaylists();
      expect(list.map((x) => x.id), [p.id, copy.id]);

      await store.removeEntry(copy.id, copy.entries.first.id);
      await store.renamePlaylist(copy.id, 'Copy');
      final original = (await store.getPlaylist(p.id))!;
      expect(original.entryCount, 6);
      expect(original.name, 'ঘুমানোর আগে');

      final third = await store.duplicatePlaylist(p.id);
      expect(third.name, 'ঘুমানোর আগে (2)');
      final fourth = await store.duplicatePlaylist(p.id);
      expect(fourth.name, 'ঘুমানোর আগে (3)');
    });

    test('a copy does not inherit the double-tap guard', () async {
      final p = await store.createPlaylist('A');
      await store.addSurah(p.id, 1, requestId: 'tap');
      final copy = await store.duplicatePlaylist(p.id);
      await store.addSurah(copy.id, 1, requestId: 'tap');
      expect((await store.getPlaylist(copy.id))!.entryCount, 2);
    });

    test('a copy of a full-length name stays within the limit', () async {
      final p = await store.createPlaylist('ক' * 50);
      final copy = await store.duplicatePlaylist(p.id);
      expect(copy.name.runes.length, lessThanOrEqualTo(quranPlaylistNameMax));
      expect(copy.name, endsWith(' (2)'));
    });
  });

  group('persistence', () {
    test('survives a restart (a new repository on the same data)', () async {
      final p = await sleepList();
      final q = quranAudioQualitiesFor('husary').first;
      await store.setPlaylistAudio(p.id, reciterId: 'husary', quality: q);
      final again = makeStore(makeSettings());
      final read = (await again.getPlaylist(p.id))!;
      expect(read.name, 'ঘুমানোর আগে');
      expect(read.entries.map((e) => e.id), p.entries.map((e) => e.id));
      expect(read.entries.map((e) => e.kind), p.entries.map((e) => e.kind));
      expect(read.ayahCountIn(quran), 48);
      expect(read.reciterId, 'husary');
      expect(read.quality, q);
      expect(read.createdAt, p.createdAt);
    });

    test('saved as versioned JSON with references only', () async {
      await sleepList();
      final raw = await settings.getSettingValue(quranPlaylistsKey);
      final json = jsonDecode(raw!) as Map<String, Object?>;
      expect(json['v'], quranPlaylistsVersion);
      final entries =
          ((json['playlists']! as List).single as Map)['entries'] as List;
      expect(entries.first, containsPair('k', 'surah'));
      expect(entries.first, containsPair('s', 67));
      expect((entries.first as Map).containsKey('a'), isFalse);
      expect(entries[2], containsPair('s2', 2));
      expect(raw, isNot(contains('ٱ')));
    });

    test('watch sends each change', () async {
      final seen = <int>[];
      final sub = store.watchPlaylists().listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await store.createPlaylist('A');
      await pumpEventQueue();
      await store.createPlaylist('B');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, containsAllInOrder([0, 1, 2]));
    });

    test('bookmarks and collections stay as they were', () async {
      final reader = QuranReaderStore(settings);
      final c = (await reader.createCollection(name: 'আয়াতুল কুরসি'))!;
      await reader.addToCollection(c.id, [const QuranRef(2, 255)]);
      final bookmarksBefore = await settings.getSettingValue(quranBookmarksKey);
      final collectionsBefore = await settings.getSettingValue(
        quranCollectionsKey,
      );
      final p = await sleepList();
      await store.duplicatePlaylist(p.id);
      await store.clearPlaylist(p.id);
      await store.deletePlaylist(p.id);
      expect(
        await settings.getSettingValue(quranBookmarksKey),
        bookmarksBefore,
      );
      expect(
        await settings.getSettingValue(quranCollectionsKey),
        collectionsBefore,
      );
    });
  });

  group('saved data that is broken', () {
    Future<List<QuranPlaylist>> readRaw(String raw) async {
      await settings.setSettingValue(quranPlaylistsKey, raw);
      return store.getPlaylists();
    }

    test('not JSON, wrong shape or empty reads as no playlists', () async {
      expect(await readRaw('{oops'), isEmpty);
      expect(await readRaw('[1,2]'), isEmpty);
      expect(await readRaw('{"v":1,"playlists":"x"}'), isEmpty);
      expect(await readRaw(''), isEmpty);
      // And it can be written over.
      final p = await store.createPlaylist('A');
      expect((await store.getPlaylists()).single.id, p.id);
    });

    test('bad playlists and entries are skipped, the rest kept', () async {
      final list = await readRaw(
        jsonEncode({
          'v': 1,
          'playlists': [
            {'id': '', 'name': 'no id'},
            {'id': 'x', 'name': '   '},
            'junk',
            {
              'id': 'p1',
              'name': 'Good',
              'kbps': 999,
              'created': 'not a date',
              'entries': [
                {'id': 'e1', 'k': 'surah', 's': 112},
                {'id': 'e2', 'k': 'surah', 's': 200},
                {'id': 'e3', 'k': 'ayah', 's': 2, 'a': 300},
                {'id': 'e4', 'k': 'range', 's': 2, 'a': 10, 's2': 2, 'a2': 5},
                {'id': 'e5', 'k': 'nonsense', 's': 1},
                {'id': 'e6', 'k': 'ayah', 's': 2},
                {'id': 'e1', 'k': 'surah', 's': 113},
                {'id': 'e7', 'k': 'ayah', 's': 2, 'a': 255},
              ],
            },
            {'id': 'p1', 'name': 'Same id again'},
          ],
        }),
      );
      expect(list, hasLength(1));
      final p = list.single;
      expect(p.name, 'Good');
      expect(p.entries.map((e) => e.id), ['e1', 'e7']);
      expect(p.quality, isNull);
      expect(p.createdAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
      // The next change writes the good part back.
      await store.addSurah('p1', 114);
      final again = (await makeStore(makeSettings()).getPlaylist('p1'))!;
      expect(again.entries.map((e) => e.surah), [112, 2, 114]);
    });

    test('data from a newer version is read but never rewritten', () async {
      final raw = jsonEncode({
        'v': quranPlaylistsVersion + 1,
        'playlists': [
          {'id': 'p1', 'name': 'Future', 'extra': true},
        ],
      });
      final list = await readRaw(raw);
      expect(list.single.name, 'Future');
      await expectLater(
        store.createPlaylist('New'),
        refused(QuranPlaylistError.newerData),
      );
      expect(await settings.getSettingValue(quranPlaylistsKey), raw);
    });
  });

  group('dev page input', () {
    test('reads surahs, ayahs and ranges, in Bangla digits too', () {
      final s = quranPlaylistParseTarget(' 67 ')!;
      expect(s.kind, QuranPlaylistEntryKind.surah);
      expect(s.start.surah, 67);
      final a = quranPlaylistParseTarget('২:২৫৫')!;
      expect(a.kind, QuranPlaylistEntryKind.ayah);
      expect(a.start, const QuranRef(2, 255));
      final r = quranPlaylistParseTarget('2:285–286')!;
      expect(r.kind, QuranPlaylistEntryKind.range);
      expect(r.end, const QuranRef(2, 286));
      final x = quranPlaylistParseTarget('2:285-3:5')!;
      expect(x.end, const QuranRef(3, 5));
      expect(quranPlaylistParseTarget('abc'), isNull);
      expect(quranPlaylistParseTarget('2:'), isNull);
    });
  });
}
