import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/data/dua_repository.dart';

void main() {
  late AppDatabase database;
  late DuaRepository repository;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = DuaRepository(database: database, idGenerator: IdGenerator());
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  test('watches seeded dua categories and entries', () async {
    final categories = await repository.watchCategories().first;
    final entries = await repository.watchEntries().first;

    expect(
      categories.map((category) => category.name),
      contains('Quranic Duas'),
    );
    expect(
      entries.map((entry) => entry.sourceReference),
      contains('Quran 2:201'),
    );
  });

  test('saves favorite and personal note state for a dua', () async {
    const duaId = 'dua_rabbi_zidni_ilma';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    await repository.setPersonalNote(
      duaId: duaId,
      personalNote: 'Read before study.',
    );

    final states = await repository.watchUserStates().first;
    final state = states.singleWhere((state) => state.duaId == duaId);

    expect(state.isFavorite, isTrue);
    expect(state.personalNote, 'Read before study.');
    expect(state.syncStatus, SyncStatus.pendingUpdate.value);
  });

  test('clears blank personal note without removing favorite state', () async {
    const duaId = 'dua_la_ilaha_illa_anta';

    await repository.setFavorite(duaId: duaId, isFavorite: true);
    await repository.setPersonalNote(duaId: duaId, personalNote: '  ');

    final state = (await repository.watchUserStates().first).single;

    expect(state.isFavorite, isTrue);
    expect(state.personalNote, isNull);
  });
}
