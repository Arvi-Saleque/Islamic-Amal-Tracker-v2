import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/day_planner_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_templates.dart';

void main() {
  late AppDatabase database;
  late DayPlannerRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DayPlannerRepository(
      database,
      clock: () => DateTime.utc(2026, 10, 28, 6),
      deviceIdService: SyncDeviceIdService(
        SyncMetadataDao(database),
        localStore: _MemoryDeviceIdLocalStore(),
      ),
    );
  });

  tearDown(() => database.close());

  Future<String> addStudy() => repository.saveBlock(
    title: ' Math ',
    note: '  ',
    category: 'study',
    start: const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 20),
    end: const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 0),
    repeat: const PlanRepeat(weekdays: PlanRepeat.exceptFriday),
  );

  test('a saved block reads back as the same rule', () async {
    final id = await addStudy();
    final rules = await repository.watchRules().first;
    final rule = rules.single;
    expect(rule.id, id);
    expect(rule.title, 'Math');
    expect(rule.note, isNull);
    expect(
      rule.start,
      const PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 20),
    );
    expect(rule.end, const PlanTimePoint(anchor: PlanAnchor.asr, minutes: 0));
    expect(rule.repeat.weekdays, PlanRepeat.exceptFriday);

    final row = await database.select(database.planBlocks).getSingle();
    // No account reader in this test: every write is queued for sync.
    expect(row.syncStatus, 'pending');
    expect(row.remoteId, row.id);
  });

  test('update keeps the id; delete hides the block', () async {
    final id = await addStudy();
    await repository.saveBlock(
      id: id,
      title: 'Physics',
      category: 'study',
      start: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 600),
      end: const PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 660),
      repeat: PlanRepeat(onDate: DateTime(2026, 11, 2, 15)),
    );
    final updated = (await repository.ruleById(id))!;
    expect(updated.title, 'Physics');
    expect(updated.repeat.onDate, DateTime(2026, 11, 2));

    await repository.deleteBlock(id);
    expect(await repository.watchRules().first, isEmpty);
    expect(await repository.ruleById(id), isNull);
  });

  test('new blocks get the next sort order', () async {
    await addStudy();
    await addStudy();
    final rows = await database.select(database.planBlocks).get();
    expect(rows.map((r) => r.sortOrder).toSet(), {0, 1});
  });

  test(
    'one status per block and day; clearing and setting again reuses the row',
    () async {
      final id = await addStudy();
      final day = DateTime(2026, 10, 28, 22);
      await repository.setStatus(id, day, BlockDayState.partial);
      await repository.setStatus(id, day, BlockDayState.done);
      var statuses = await repository.watchStatuses([day]).first;
      expect(
        statuses[DayPlannerRepository.statusKey(id, day)],
        BlockDayState.done,
      );

      await repository.setStatus(id, day, null);
      statuses = await repository.watchStatuses([day]).first;
      expect(statuses, isEmpty);

      await repository.setStatus(id, day, BlockDayState.skipped);
      statuses = await repository.watchStatuses([
        day,
        DateTime(2026, 10, 27),
      ]).first;
      expect(statuses.values.single, BlockDayState.skipped);
      expect(
        await database.select(database.blockDayStatuses).get(),
        hasLength(1),
      );
    },
  );

  test('user categories: add, rename, archive', () async {
    final id = await repository.addCategory(
      name: ' Quran hifz ',
      iconKey: 'book',
      colorKey: 'teal',
    );
    var categories = await repository.watchCustomCategories().first;
    expect(categories.single.name, 'Quran hifz');

    await repository.updateCategory(
      id,
      name: 'Hifz',
      iconKey: 'star',
      colorKey: 'amber',
    );
    await repository.archiveCategory(id);
    categories = await repository.watchCustomCategories().first;
    expect(categories, isEmpty);
    final all = await repository
        .watchCustomCategories(includeArchived: true)
        .first;
    expect(all.single.name, 'Hifz');
  });

  test('template blocks are added next to the existing ones', () async {
    await addStudy();
    final template = planTemplates.firstWhere((t) => t.key == 'job');
    // Qur'an after Fajr is the built-in "after Fajr" time; Office is own.
    final picked = [template.blocks[0], template.blocks[2]];
    expect(picked[0].builtinKey, 'after_fajr');
    final ids = await repository.addTemplateBlocks(picked, locale: 'bn');
    expect(ids, hasLength(2));

    final rules = await repository.watchRules().first;
    expect(rules, hasLength(2), reason: 'built-in times are not own blocks');
    final all = await repository.watchRoutineTimeRules().first;
    final fajr = all.singleWhere((r) => r.builtinKey == 'after_fajr');
    expect(ids, contains(fajr.id));
    expect(fajr.start, picked[0].start);
    expect(fajr.end, picked[0].end);
    final added = rules.where((r) => ids.contains(r.id)).toList();
    expect(added.map((r) => r.title).toSet(), {picked[1].titleBn});
    final office = added.firstWhere((r) => r.title == picked[1].titleBn);
    expect(office.category, picked[1].category.key);
    expect(office.start, picked[1].start);
    expect(office.end, picked[1].end);
    expect(office.repeat.weekdays, PlanRepeat.exceptFriday);
    // Every new block is queued for sync like a hand-made one.
    final outbox = await database.select(database.syncOutbox).get();
    expect(
      outbox.where((row) => ids.contains(row.recordRemoteId)),
      hasLength(2),
    );

    // Adding the template again leaves the built-in time as it is.
    final again = await repository.addTemplateBlocks([picked[0]], locale: 'bn');
    expect(again, isEmpty);
  });

  test('the block-day unique index exists', () async {
    final rows = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'uq_block_day_statuses_block_day'",
        )
        .get();
    expect(rows, hasLength(1));
  });
}

class _MemoryDeviceIdLocalStore implements SyncDeviceIdLocalStore {
  String? value;

  @override
  Future<String?> readDeviceId() async => value;

  @override
  Future<void> writeDeviceId(String deviceId) async {
    value = deviceId;
  }
}
