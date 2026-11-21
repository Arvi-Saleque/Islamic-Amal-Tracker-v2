import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/widgets/quran_arabic_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/dua_item_title.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/utils/dua_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Duas added from the dua book show their name in the app's language on
/// the Amal page and the widgets (2026-11-16); Hafs gets the mark it draws.
void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> item(String title, {String? duaId}) async {
    final tracker = buildTestTrackerRepository(database: database);
    final category = (await tracker.getCategories(
      TrackerSection.dailyAmal,
    )).first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
      metadataJson: duaId == null
          ? null
          : jsonEncode({'source': 'dua', 'duaId': duaId}),
    );
    return (database.select(
      database.trackerItems,
    )..where((row) => row.id.equals(id))).getSingle();
  }

  test('only duas titled in the other language get a new name', () async {
    final english = await item(
      'Good in this world and the next',
      duaId: 'dua_rabbana_atina',
    );
    final ownBangla = await item('আমার দোয়া', duaId: 'dua_rabbana_atina');
    final amal = await item('Walk to the park');

    final bn = await duaAwareItemTitles(database, [
      english,
      ownBangla,
      amal,
    ], bangla: true);
    expect(bn.keys, [english.id]);
    expect(RegExp(r'[ঀ-৿]').hasMatch(bn[english.id]!), isTrue);

    // In English nothing changes: these titles are English or the user's.
    final en = await duaAwareItemTitles(database, [
      english,
      amal,
    ], bangla: false);
    expect(en, isEmpty);
    expect(duaIdOfItem(amal), isNull);
  });

  // 2026-11-21: in English the routine and widgets showed preset names in
  // Bangla. A name the app made follows the language; the user's does not.
  test('a preset name follows the app language', () async {
    final bnL10n = lookupAppLocalizations(const Locale('bn'));
    final enL10n = lookupAppLocalizations(const Locale('en'));
    final kursi = await item(bnL10n.presetAyatulKursi);
    final own = await item('আমার নিজের আমল');

    expect(appItemTitle(enL10n, kursi), enL10n.presetAyatulKursi);
    expect(appItemTitle(bnL10n, kursi), bnL10n.presetAyatulKursi);
    expect(appItemTitle(enL10n, own), 'আমার নিজের আমল');

    final en = await duaAwareItemTitles(database, [kursi, own], bangla: false);
    expect(en, {kursi.id: enL10n.presetAyatulKursi});
  });

  test('Hafs draws the silent-alef mark as its own U+06E0', () {
    const word = 'قَالُوٓا۟';
    final hafs = QuranArabicText.displayTextFor(word, 'Hafs');
    expect(hafs.contains('۟'), isFalse);
    expect(hafs.contains('۠'), isTrue);
    expect(QuranArabicText.displayTextFor(word, 'AmiriQuran'), word);
  });

  test("the dua book's names spell dua as দোয়া (2026-11-20)", () {
    expect(
      DuaL10nHelper.standardSpelling("নিদ্রা যাইবার সময়ের দু'আ"),
      'নিদ্রা যাইবার সময়ের দোয়া',
    );
    expect(
      DuaL10nHelper.standardSpelling('মাসনূন দু‘আসমূহ'),
      'মাসনূন দোয়াসমূহ',
    );
    expect(DuaL10nHelper.standardSpelling('দুআ'), 'দোয়া');
    expect(DuaL10nHelper.standardSpelling('দোয়া'), 'দোয়া');
  });
}
