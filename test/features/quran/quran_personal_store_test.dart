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
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_personal.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_notes_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/quran_ayah_reminder_notifications.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

/// Step 05 part 2: highlights, notes and ayah reminders
/// (quran-bookmarks.md). Each lives on its own: removing a bookmark, a
/// collection or one of them leaves the others.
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
  final t0 = DateTime.utc(2026, 12, 20, 8);

  test('a highlight is one colour per ayah; changing it replaces it, '
      'removing it can be undone', () async {
    await store.setHighlight(fatiha2, AppHighlightColor.green, now: t0);
    await store.setHighlight(kursi, AppHighlightColor.yellow, now: t0);
    await store.setHighlight(fatiha2, AppHighlightColor.purple, now: t0);
    var list = await store.getHighlights();
    expect(list, hasLength(2));
    expect(
      list.firstWhere((h) => h.ref == fatiha2).color,
      AppHighlightColor.purple,
    );

    final removed = await store.removeHighlight(fatiha2);
    expect(removed?.color, AppHighlightColor.purple);
    expect((await store.getHighlights()).map((h) => h.ref), [kursi]);
    await store.restoreHighlight(removed!);
    list = await store.getHighlights();
    expect(list.map((h) => h.ref), containsAll([fatiha2, kursi]));
  });

  test('removing a bookmark or deleting a collection keeps the ayah\'s '
      'highlight, note and reminder', () async {
    await store.addBookmark(kursi);
    final c = (await store.createCollection(name: 'মুখস্থ করব'))!;
    await store.addToCollection(c.id, [kursi]);
    await store.setHighlight(kursi, AppHighlightColor.blue, now: t0);
    await store.saveNote(kursi, 'রাতে পড়ব', now: t0);
    await store.setAyahReminder(
      kursi,
      t0.add(const Duration(days: 1)),
      now: t0,
    );

    await store.removeBookmark(kursi);
    await store.deleteCollection(c.id);

    expect(await store.getBookmarks(), isEmpty);
    expect((await store.getHighlights()).single.ref, kursi);
    expect((await store.getNotes()).single.text, 'রাতে পড়ব');
    expect((await store.getAyahReminders()).single.ref, kursi);
  });

  test('removing a highlight or a note leaves the bookmark and the other '
      'mark', () async {
    await store.addBookmark(fatiha2);
    await store.setHighlight(fatiha2, AppHighlightColor.pink, now: t0);
    await store.saveNote(fatiha2, 'শুকরিয়া', now: t0);

    await store.removeHighlight(fatiha2);
    expect((await store.getNotes()).single.ref, fatiha2);
    expect((await store.getBookmarks()).single.ref, fatiha2);

    await store.setHighlight(fatiha2, AppHighlightColor.pink, now: t0);
    await store.deleteNote(fatiha2);
    expect((await store.getHighlights()).single.ref, fatiha2);
    expect((await store.getBookmarks()).single.ref, fatiha2);
  });

  test('a note needs no bookmark; saving trims, keeps when it was made, '
      'empty text deletes it, and delete can be undone', () async {
    await store.saveNote(fatiha2, '  প্রথম লেখা  ', now: t0);
    expect(await store.getBookmarks(), isEmpty);
    var note = (await store.getNotes()).single;
    expect(note.text, 'প্রথম লেখা');
    expect(note.createdAt.isAtSameMomentAs(t0), isTrue);

    final later = t0.add(const Duration(hours: 3));
    await store.saveNote(fatiha2, 'দ্বিতীয় লেখা', now: later);
    note = (await store.getNotes()).single;
    expect(note.text, 'দ্বিতীয় লেখা');
    expect(note.createdAt.isAtSameMomentAs(t0), isTrue);
    expect(note.updatedAt.isAtSameMomentAs(later), isTrue);

    // The same text again changes nothing.
    await store.saveNote(
      fatiha2,
      'দ্বিতীয় লেখা',
      now: later.add(const Duration(days: 1)),
    );
    expect(
      (await store.getNotes()).single.updatedAt.isAtSameMomentAs(later),
      isTrue,
    );

    final deleted = await store.deleteNote(fatiha2);
    expect(await store.getNotes(), isEmpty);
    await store.restoreNote(deleted!);
    expect((await store.getNotes()).single.text, 'দ্বিতীয় লেখা');

    await store.saveNote(fatiha2, '   ', now: later);
    expect(await store.getNotes(), isEmpty);
  });

  test('pinned notes come first; the rest by last edit', () async {
    await store.saveNote(fatiha2, 'ক', now: t0);
    await store.saveNote(kursi, 'খ', now: t0.add(const Duration(hours: 1)));
    await store.saveNote(
      const QuranRef(94, 5),
      'গ',
      now: t0.add(const Duration(hours: 2)),
    );
    var sorted = sortQuranNotes(await store.getNotes(), QuranSavedSort.newest);
    expect(sorted.map((n) => n.text), ['গ', 'খ', 'ক']);

    await store.setNotePinned(fatiha2, pinned: true);
    sorted = sortQuranNotes(await store.getNotes(), QuranSavedSort.newest);
    expect(sorted.map((n) => n.text), ['ক', 'গ', 'খ']);
    sorted = sortQuranNotes(await store.getNotes(), QuranSavedSort.mushaf);
    expect(sorted.map((n) => n.text), ['ক', 'খ', 'গ']);
  });

  test('a note is found by its own words or the surah', () {
    final note = QuranNote(
      ref: kursi,
      text: 'Ayatul Kursi before sleep',
      createdAt: t0,
      updatedAt: t0,
    );
    expect(quranNoteMatches(note, 'sleep'), isTrue);
    expect(quranNoteMatches(note, 'বাকারা'), isTrue);
    expect(quranNoteMatches(note, '2:255'), isTrue);
    expect(quranNoteMatches(note, 'fatiha'), isFalse);
  });

  test('one reminder per ayah: setting again moves it and keeps its id; '
      'past ones are dropped; cancel removes only that ayah', () async {
    final first = await store.setAyahReminder(
      kursi,
      t0.add(const Duration(days: 1)),
      now: t0,
    );
    await store.setAyahReminder(
      fatiha2,
      t0.add(const Duration(hours: 1)),
      now: t0,
    );
    final moved = await store.setAyahReminder(
      kursi,
      t0.add(const Duration(days: 7)),
      now: t0.add(const Duration(hours: 2)),
    );
    expect(moved.id, first.id);
    final list = await store.getAyahReminders();
    // Fatiha's was due an hour after t0, so it is gone by now.
    expect(list.map((r) => r.ref), [kursi]);
    expect(
      list.single.at.isAtSameMomentAs(t0.add(const Duration(days: 7))),
      isTrue,
    );

    await store.cancelAyahReminder(kursi);
    expect(await store.getAyahReminders(), isEmpty);
  });

  test('a reminder notification opens its ayah, and only its own kind', () {
    final notice = QuranAyahReminderNotice(
      reminderId: 'r1',
      surah: 2,
      ayah: 255,
      at: t0,
      title: 't',
      body: 'b',
    );
    expect(notice.payload, 'quran_ayah:2:255');
    expect(quranAyahFromPayload(notice.payload), (2, 255));
    expect(quranAyahFromPayload('weekly_review:2026'), isNull);
    expect(quranAyahFromPayload('quran_ayah:115:1'), isNull);
    expect(quranAyahFromPayload('quran_ayah:x'), isNull);
    expect(notice.id, greaterThanOrEqualTo(0x5c000000));
    expect(notice.id, lessThan(0x5d000000));
  });

  test('marks saved with unknown colours or broken entries are skipped, '
      'not lost to a crash', () async {
    await settings.setSettingValue(
      quranHighlightsKey,
      '[{"s":2,"a":255,"color":"neon","at":"2026-12-20T08:00:00Z"},'
      '{"s":1,"a":2,"color":"green","at":"2026-12-20T08:00:00Z"},"x"]',
    );
    await settings.setSettingValue(quranNotesKey, 'not json');
    expect((await store.getHighlights()).single.ref, fatiha2);
    expect(await store.getNotes(), isEmpty);
  });
}
