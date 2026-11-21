import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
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

  // One amal, one item (2026-11-20): a dua of the dua book that is an amal
  // of the set is that amal.
  group('a dua that is an amal', () {
    Future<String> duaItem(String duaId, String title) async {
      final categoryId = await tracker.createCategory(
        section: TrackerSection.dailyAmal,
        name: 'Dua',
        iconKey: 'favorite',
        colorToken: 'amal',
      );
      return tracker.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: title,
        trackerType: TrackerType.boolean,
        iconKey: 'favorite',
        colorToken: 'amal',
        metadataJson: '{"source":"dua","duaId":"$duaId"}',
      );
    }

    test('a dua item of আজিরনি counts as the dhikr: no copy', () async {
      await duaItem(
        'masnun_dua_04_save_from_hell',
        'ফজর ও মাগরিবের পর পড়ার দু\'আ',
      );
      final set = [
        for (final amal in routineAmalSet(bn))
          if (amal.key == 'allahumma_ajirni') amal,
      ];
      expect(
        (await service.states(set))['allahumma_ajirni']!.$1,
        RoutineAmalState.missingTimes,
      );
      await service.apply(set);
      expect(await tracker.getItems(TrackerSection.dhikr), isEmpty);
      final dua = (await tracker.getItems(TrackerSection.dailyAmal)).single;
      expect(dua.routineSlot, 'after_fajr,after_maghrib');
    });

    test('adding the dua finds the dhikr the user has', () async {
      final id = await newItem(TrackerSection.dhikr, bn.presetAllahummaAjirni);
      expect(
        (await service.amalItemForDua('masnun_dua_04_save_from_hell'))?.id,
        id,
      );
      expect(await service.amalItemForDua('masnun_dua_01_sleep'), isNull);
    });

    test('the dua card knows each dua\'s routine times', () async {
      final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
      final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);
      final isha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);
      final sleepDua = await duaItem('masnun_dua_01_sleep', 'Sleep dua');
      await tracker.setItemTimeKeys(trackerItemId: sleepDua, keys: [isha]);
      // Ajirni as the dhikr of the set, not a dua book item.
      final ajirni = await newItem(
        TrackerSection.dhikr,
        bn.presetAllahummaAjirni,
      );
      await tracker.setItemTimeKeys(
        trackerItemId: ajirni,
        keys: [fajr, maghrib],
      );
      await newItem(TrackerSection.dhikr, 'Not a dua');

      final times = duaRoutineTimes(await tracker.watchItemsByTimeKey().first);
      expect(times, {
        'masnun_dua_01_sleep': [isha],
        'masnun_dua_04_save_from_hell': [fajr, maghrib],
      });
    });
  });
}
