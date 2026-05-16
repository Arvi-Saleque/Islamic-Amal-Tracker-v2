import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  return PrayerRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

class PrayerRepository {
  PrayerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Stream<List<PrayerDefinition>> watchPrayerDefinitions() {
    final query = _database.select(_database.prayerDefinitions)
      ..where((definition) => definition.isActive.equals(true))
      ..orderBy([(definition) => OrderingTerm.asc(definition.displayOrder)]);

    return query.watch();
  }

  Stream<List<PrayerLog>> watchPrayerLogsForDate(DateTime date) {
    final prayerDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.prayerLogs)
      ..where((log) => log.prayerDate.equals(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.watch();
  }

  Future<List<PrayerLog>> getPrayerLogsForDate(DateTime date) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final query = _database.select(_database.prayerLogs)
      ..where((log) => log.prayerDate.equals(prayerDate))
      ..orderBy([(log) => OrderingTerm.asc(log.prayerName)]);

    return query.get();
  }

  Future<void> ensurePrayerLogsForDate(DateTime date) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final definitions = await (_database.select(
      _database.prayerDefinitions,
    )..where((definition) => definition.isActive.equals(true))).get();
    final existingLogs = await getPrayerLogsForDate(prayerDate);
    final existingNames = existingLogs.map((log) => log.prayerName).toSet();
    final now = DateTime.now();

    await _database.batch((batch) {
      for (final definition in definitions) {
        if (existingNames.contains(definition.prayerName)) {
          continue;
        }

        batch.insert(
          _database.prayerLogs,
          PrayerLogsCompanion.insert(
            id: _idGenerator.newId(),
            prayerDate: prayerDate,
            prayerName: definition.prayerName,
            fardRakat: definition.fardRakat,
            sunnahBeforeRakat: Value(definition.sunnahBeforeRakat),
            sunnahBeforeStatus: Value(
              definition.sunnahBeforeRakat > 0
                  ? SunnahStatus.notMarked.value
                  : SunnahStatus.notApplicable.value,
            ),
            sunnahAfterRakat: Value(definition.sunnahAfterRakat),
            sunnahAfterStatus: Value(
              definition.sunnahAfterRakat > 0
                  ? SunnahStatus.notMarked.value
                  : SunnahStatus.notApplicable.value,
            ),
            witrRakat: Value(definition.witrRakat),
            witrStatus: Value(
              definition.hasWitr
                  ? WitrStatus.notMarked.value
                  : WitrStatus.notApplicable.value,
            ),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }

  Future<void> updateFardStatus({
    required String prayerLogId,
    required FardStatus fardStatus,
    PunctualityStatus? punctualityStatus,
    JamaatStatus? jamaatStatus,
  }) async {
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        fardStatus: Value(fardStatus.value),
        punctualityStatus: Value(
          punctualityStatus?.value ?? PunctualityStatus.notApplicable.value,
        ),
        jamaatStatus: Value(
          jamaatStatus?.value ?? JamaatStatus.notApplicable.value,
        ),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateSunnahBeforeStatus({
    required String prayerLogId,
    required SunnahStatus status,
  }) async {
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        sunnahBeforeStatus: Value(status.value),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateSunnahAfterStatus({
    required String prayerLogId,
    required SunnahStatus status,
  }) async {
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        sunnahAfterStatus: Value(status.value),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateWitrStatus({
    required String prayerLogId,
    required WitrStatus status,
  }) async {
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        witrStatus: Value(status.value),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateNote({
    required String prayerLogId,
    required String? note,
  }) async {
    final trimmedNote = note?.trim();

    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        note: Value(
          trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        ),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
