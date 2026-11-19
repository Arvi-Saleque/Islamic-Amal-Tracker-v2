import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Routine plan step 6 (2026-11-19): every day template brings the regular
/// amal, each in its routine time, never a second copy.
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  final en = lookupAppLocalizations(const Locale('en'));
  late AppDatabase database;
  late TrackerRepository tracker;
  late RoutineAmalSetService service;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    tracker = buildTestTrackerRepository(database: database);
    service = RoutineAmalSetService(tracker);
  });

  tearDown(() => database.close());

  Future<List<TrackerItem>> all() async => [
    for (final section in const [
      TrackerSection.dailyAmal,
      TrackerSection.dhikr,
      TrackerSection.reading,
    ])
      ...await tracker.getItems(section),
  ];

  Future<String> newItem(
    TrackerSection section,
    String title, {
    String category = 'Tasbih',
  }) async {
    final categoryId = await tracker.createCategory(
      section: section,
      name: category,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
    return tracker.createTrackerItem(
      section: section,
      categoryId: categoryId,
      title: title,
      trackerType: section == TrackerSection.dhikr
          ? TrackerType.counter
          : TrackerType.boolean,
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
  }

  test('every title maps back to its own key', () {
    for (final l10n in [bn, en]) {
      for (final amal in routineAmalSet(l10n)) {
        expect(
          routineAmalTitleKey(amal.section, amal.title),
          amal.key,
          reason: amal.title,
        );
      }
    }
  });

  test('a fresh user gets the whole set once, each in its times', () async {
    final set = routineAmalSet(bn);
    expect(await service.apply(set), set.length);
    final items = await all();
    expect(items, hasLength(set.length));
    final mulk = items.singleWhere((i) => i.title == bn.presetReadSurahMulk);
    expect(mulk.routineSlot, 'before_sleep');
    final tasbih = items.singleWhere((i) => i.title == bn.presetSubhanAllah);
    expect(
      tasbih.routineSlot,
      'after_fajr,after_dhuhr,after_asr,after_maghrib,after_isha',
    );
    final duha = items.singleWhere((i) => i.title == bn.presetDuhaPrayer);
    expect(duha.routineSlot, 'duha');

    // A second template: nothing new, nothing changed.
    expect(await service.apply(routineAmalSet(en)), 0);
    expect(await all(), hasLength(set.length));
  });

  test('an item the user has gets only its missing times', () async {
    final id = await newItem(TrackerSection.dhikr, 'সুবহানাল্লাহ');
    await tracker.updateTrackerItemRoutineSlots(
      trackerItemId: id,
      slots: const [RoutineSlot.afterFajr],
    );
    final set = [
      for (final amal in routineAmalSet(bn))
        if (amal.key == 'subhanallah') amal,
    ];
    final states = await service.states(set);
    expect(states['subhanallah']!.$1, RoutineAmalState.missingTimes);
    expect(await service.apply(set), 1);
    final items = await tracker.getItems(TrackerSection.dhikr);
    expect(items, hasLength(1));
    expect(
      items.single.routineSlot,
      'after_fajr,after_dhuhr,after_asr,after_maghrib,after_isha',
    );
  });

  test('the old split-up Ayatul Kursi items count as having it', () async {
    await newItem(
      TrackerSection.dailyAmal,
      'Ayatul Kursi (Fajr)',
      category: 'Quran',
    );
    final set = [
      for (final amal in routineAmalSet(bn))
        if (amal.key == 'ayatul_kursi') amal,
    ];
    expect(
      (await service.states(set))['ayatul_kursi']!.$1,
      RoutineAmalState.present,
    );
    expect(await service.apply(set), 0);
    expect(await tracker.getItems(TrackerSection.dailyAmal), hasLength(1));
  });
}
