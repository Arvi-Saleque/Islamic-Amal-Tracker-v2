import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final duaRepositoryProvider = Provider<DuaRepository>((ref) {
  return DuaRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

class DuaRepository {
  DuaRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Stream<List<DuaCategory>> watchCategories() {
    final query = _database.select(_database.duaCategories)
      ..orderBy([(category) => OrderingTerm.asc(category.sortOrder)]);

    return query.watch();
  }

  Stream<List<DuaEntry>> watchEntries() {
    final query = _database.select(_database.duaEntries)
      ..orderBy([(entry) => OrderingTerm.asc(entry.sortOrder)]);

    return query.watch();
  }

  Stream<List<DuaUserState>> watchUserStates() {
    return _database.select(_database.duaUserStates).watch();
  }

  Future<void> setFavorite({
    required String duaId,
    required bool isFavorite,
  }) async {
    await _upsertUserState(duaId: duaId, isFavorite: Value(isFavorite));
  }

  Future<void> setPersonalNote({
    required String duaId,
    required String? personalNote,
  }) async {
    final trimmedNote = personalNote?.trim();

    await _upsertUserState(
      duaId: duaId,
      personalNote: Value(
        trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      ),
    );
  }

  Future<void> _upsertUserState({
    required String duaId,
    Value<bool> isFavorite = const Value.absent(),
    Value<String?> personalNote = const Value.absent(),
  }) async {
    final now = DateTime.now();
    final existing = await (_database.select(
      _database.duaUserStates,
    )..where((state) => state.duaId.equals(duaId))).getSingleOrNull();

    if (existing == null) {
      await _database
          .into(_database.duaUserStates)
          .insert(
            DuaUserStatesCompanion.insert(
              id: _idGenerator.newId(),
              duaId: duaId,
              isFavorite: isFavorite.present ? isFavorite : const Value(false),
              personalNote: personalNote,
              syncStatus: Value(SyncStatus.pendingCreate.value),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return;
    }

    await (_database.update(
      _database.duaUserStates,
    )..where((state) => state.id.equals(existing.id))).write(
      DuaUserStatesCompanion(
        isFavorite: isFavorite,
        personalNote: personalNote,
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
  }
}
