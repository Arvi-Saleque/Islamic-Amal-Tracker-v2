import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_fonts.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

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

  test('last read is saved in app_settings (synced) and read back', () async {
    expect(await store.getLastRead(), isNull);
    await store.saveLastRead(const QuranRef(18, 45), page: 298);
    final last = await store.getLastRead();
    expect(last!.ref, const QuranRef(18, 45));
    expect(last.page, 298);
    expect(
      await settings.getSettingValue(quranLastReadKey),
      contains('"surah":18'),
    );
    expect((await store.watchLastRead().first)!.ref, const QuranRef(18, 45));
  });

  test('saving the same ayah again writes nothing', () async {
    await store.saveLastRead(
      const QuranRef(2, 255),
      page: 42,
      now: DateTime(2026, 12, 1),
    );
    await store.saveLastRead(
      const QuranRef(2, 255),
      page: 42,
      now: DateTime(2026, 12, 2),
    );
    expect((await store.getLastRead())!.at, DateTime(2026, 12, 1));
  });

  test(
    'bookmarks: one per ayah, newest first, rename, colour, remove',
    () async {
      await store.addBookmark(
        const QuranRef(2, 255),
        now: DateTime(2026, 12, 1),
      );
      await store.addBookmark(
        const QuranRef(18, 1),
        now: DateTime(2026, 12, 2),
      );
      await store.addBookmark(
        const QuranRef(2, 255),
        now: DateTime(2026, 12, 3),
      );
      var list = await store.getBookmarks();
      expect(list.map((b) => b.ref), const [QuranRef(18, 1), QuranRef(2, 255)]);

      await store.updateBookmark(
        const QuranRef(2, 255),
        label: '  আয়াতুল কুরসি ',
        color: QuranBookmarkColor.amber,
      );
      list = await store.getBookmarks();
      final kursi = list.firstWhere((b) => b.ref == const QuranRef(2, 255));
      expect(kursi.label, 'আয়াতুল কুরসি');
      expect(kursi.color, QuranBookmarkColor.amber);

      await store.removeBookmark(const QuranRef(18, 1));
      expect(
        (await store.watchBookmarks().first).single.ref,
        const QuranRef(2, 255),
      );
    },
  );

  test('broken saved values read as nothing', () {
    expect(quranBookmarksFromJson('not json'), isEmpty);
    expect(quranBookmarksFromJson('[{"surah": "x"}]'), isEmpty);
    expect(QuranLastRead.fromJson('{}'), isNull);
    expect(QuranReaderPrefs.fromJson('oops').font, isNull);
  });

  test('reader prefs: own font and size, else Hafs and the app size', () async {
    const app = ArabicFontSettings.defaults;
    var prefs = await store.watchPrefs().first;
    expect(prefs.effectiveFont, QuranFont.app(ArabicFontMode.notoNaskh));
    expect(prefs.effectiveFont.family, 'Hafs');
    expect(prefs.fontSizeOr(app), ArabicFontSettings.defaultFontSize);

    await store.savePrefs(
      QuranReaderPrefs(
        font: QuranFont.app(ArabicFontMode.amiriQuran),
        fontSize: 80,
      ),
    );
    prefs = await store.watchPrefs().first;
    expect(prefs.effectiveFont, QuranFont.app(ArabicFontMode.amiriQuran));
    expect(prefs.fontSizeOr(app), QuranReaderPrefs.maxFontSize);

    await store.savePrefs(prefs.copyWith(font: QuranFont.kitab));
    prefs = await store.watchPrefs().first;
    expect(prefs.effectiveFont, QuranFont.kitab);
    expect(prefs.effectiveFont.family, 'Kitab');

    // The first drafts' key, and the removed IndoPak font as Noorehuda.
    expect(
      QuranReaderPrefs.fromJson('{"font_mode":"noorehuda"}').font,
      QuranFont.app(ArabicFontMode.noorehudaText),
    );
    expect(QuranReaderPrefs.fromJson('{"font":"nope"}').font, isNull);
  });

  test('the font list: every app font, then Kitab', () {
    final ids = [for (final f in QuranFont.choices) f.id];
    expect(ids.sublist(0, arabicFontChoices.length), [
      for (final m in arabicFontChoices) m.name,
    ]);
    expect(ids.last, 'kitab');
  });

  test('reading style is saved with the reader prefs', () async {
    const prefs = QuranReaderPrefs();
    expect(prefs.readingMode, QuranReadingMode.list);
    expect(prefs.toJson().containsKey('reading_mode'), isFalse);
    final story = prefs.copyWith(readingMode: QuranReadingMode.story);
    expect(story.toJson()['reading_mode'], 'story');
    expect(
      QuranReaderPrefs.fromJson(jsonEncode(story.toJson())).readingMode,
      QuranReadingMode.story,
    );
    expect(QuranReadingMode.byId('nope'), QuranReadingMode.list);
  });

  test('recent searches: newest first, no repeats, at most 8', () async {
    expect(await store.watchRecentSearches().first, isEmpty);
    await store.addRecentSearch('  ধৈর্য  ');
    await store.addRecentSearch('Mercy');
    await store.addRecentSearch('mercy');
    await store.addRecentSearch('   ');
    expect(await store.watchRecentSearches().first, ['mercy', 'ধৈর্য']);
    for (var i = 0; i < 10; i++) {
      await store.addRecentSearch('q$i');
    }
    final list = await store.watchRecentSearches().first;
    expect(list.length, quranRecentSearchLimit);
    expect(list.first, 'q9');
    await store.clearRecentSearches();
    expect(await store.watchRecentSearches().first, isEmpty);
  });
}
