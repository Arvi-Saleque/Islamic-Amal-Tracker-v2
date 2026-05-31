import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';
import '../../smart/data/smart_event_types.dart';
import '../../tracker/data/tracker_action_event_repository.dart';
import '../domain/prayer_window_resolver.dart';
import 'prayer_time_models.dart';

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  return PrayerRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    actionEventRepository: ref.watch(trackerActionEventRepositoryProvider),
  );
});

class PrayerRepository {
  PrayerRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
    TrackerActionEventRepository? actionEventRepository,
  }) : _database = database,
       _idGenerator = idGenerator,
       _actionEventRepository =
           actionEventRepository ??
           TrackerActionEventRepository(
             database: database,
             idGenerator: idGenerator,
           );

  final AppDatabase _database;
  final IdGenerator _idGenerator;
  final TrackerActionEventRepository _actionEventRepository;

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

  Future<void> ensurePrayerLogsForDate(
    DateTime date, {
    bool jumuahTrackingEnabled = false,
  }) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    final definitions = await (_database.select(
      _database.prayerDefinitions,
    )..where((definition) => definition.isActive.equals(true))).get();
    final existingLogs = await getPrayerLogsForDate(prayerDate);
    final existingByName = {
      for (final log in existingLogs) log.prayerName: log,
    };
    final now = DateTime.now();

    await _database.batch((batch) {
      for (final definition in definitions) {
        final shouldUseJumuah =
            jumuahTrackingEnabled &&
            prayerDate.weekday == DateTime.friday &&
            definition.prayerName == PrayerName.dhuhr.value;
        final existingLog = existingByName[definition.prayerName];

        if (existingLog != null) {
          if (existingLog.isJumuah != shouldUseJumuah) {
            batch.update(
              _database.prayerLogs,
              PrayerLogsCompanion(
                fardRakat: Value(shouldUseJumuah ? 2 : definition.fardRakat),
                fardStatus: Value(FardStatus.notMarked.value),
                punctualityStatus: Value(PunctualityStatus.notApplicable.value),
                jamaatStatus: Value(JamaatStatus.notApplicable.value),
                sunnahBeforeRakat: Value(
                  shouldUseJumuah ? 4 : definition.sunnahBeforeRakat,
                ),
                sunnahBeforeStatus: Value(
                  (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                      ? SunnahStatus.notApplicable.value
                      : SunnahStatus.notMarked.value,
                ),
                sunnahAfterRakat: Value(
                  shouldUseJumuah ? 4 : definition.sunnahAfterRakat,
                ),
                sunnahAfterStatus: Value(
                  (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
                      ? SunnahStatus.notApplicable.value
                      : SunnahStatus.notMarked.value,
                ),
                witrRakat: Value(shouldUseJumuah ? 0 : definition.witrRakat),
                witrStatus: Value(
                  shouldUseJumuah || !definition.hasWitr
                      ? WitrStatus.notApplicable.value
                      : WitrStatus.notMarked.value,
                ),
                isJumuah: Value(shouldUseJumuah),
                jumuahStatus: Value(JumuahStatus.notMarked.value),
                syncStatus: Value(SyncStatus.pendingUpdate.value),
                updatedAt: Value(now),
              ),
              where: (log) => log.id.equals(existingLog.id),
            );
          }
          continue;
        }

        batch.insert(
          _database.prayerLogs,
          PrayerLogsCompanion.insert(
            id: _idGenerator.newId(),
            prayerDate: prayerDate,
            prayerName: definition.prayerName,
            fardRakat: shouldUseJumuah ? 2 : definition.fardRakat,
            sunnahBeforeRakat: Value(
              shouldUseJumuah ? 4 : definition.sunnahBeforeRakat,
            ),
            sunnahBeforeStatus: Value(
              (!shouldUseJumuah && definition.sunnahBeforeRakat == 0)
                  ? SunnahStatus.notApplicable.value
                  : SunnahStatus.notMarked.value,
            ),
            sunnahAfterRakat: Value(
              shouldUseJumuah ? 4 : definition.sunnahAfterRakat,
            ),
            sunnahAfterStatus: Value(
              (!shouldUseJumuah && definition.sunnahAfterRakat == 0)
                  ? SunnahStatus.notApplicable.value
                  : SunnahStatus.notMarked.value,
            ),
            witrRakat: Value(shouldUseJumuah ? 0 : definition.witrRakat),
            witrStatus: Value(
              !shouldUseJumuah && definition.hasWitr
                  ? WitrStatus.notMarked.value
                  : WitrStatus.notApplicable.value,
            ),
            isJumuah: Value(shouldUseJumuah),
            jumuahStatus: Value(JumuahStatus.notMarked.value),
            createdAt: Value(now),
            updatedAt: Value(now),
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
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final now = DateTime.now();
    final existing = await _getPrayerLog(prayerLogId);
    if (existing == null) return;
    final resolvedPunctuality =
        punctualityStatus?.value ?? PunctualityStatus.notApplicable.value;
    final resolvedJamaat =
        jamaatStatus?.value ?? JamaatStatus.notApplicable.value;
    if (existing.fardStatus == fardStatus.value &&
        existing.punctualityStatus == resolvedPunctuality &&
        existing.jamaatStatus == resolvedJamaat) {
      return;
    }
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        fardStatus: Value(fardStatus.value),
        punctualityStatus: Value(resolvedPunctuality),
        jamaatStatus: Value(resolvedJamaat),
        loggedAt: Value(now),
        completedAt: Value(_isCompletedFardStatus(fardStatus) ? now : null),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
    await _recordPrayerAction(
      log: existing,
      actionType: _actionTypeForFardStatus(
        fardStatus,
        punctualityStatus: punctualityStatus,
      ),
      source: source,
      actionAt: actionAt ?? now,
      part: 'fard',
    );
  }

  Future<void> markElapsedPendingPrayerPartsMissed({
    required DateTime date,
    required DailyPrayerTimes times,
    DailyPrayerTimes? tomorrowTimes,
    required DateTime now,
  }) async {
    final prayerDate = AppDateUtils.dateOnly(date);
    if (AppDateUtils.dateOnly(now).isBefore(prayerDate)) return;

    final windows = const PrayerWindowResolver()
        .resolveWindows(times, tomorrowTimes)
        .where(
          (window) =>
              window.isFard &&
              (window.type != PrayerWindowType.isha || tomorrowTimes != null) &&
              !now.isBefore(window.endTime),
        );
    final elapsedPrayerNames = windows
        .map((window) => window.type.name)
        .toSet();
    if (elapsedPrayerNames.isEmpty) return;

    final currentLogs = await getPrayerLogsForDate(prayerDate);
    final elapsedLogs = currentLogs.where(
      (log) => elapsedPrayerNames.contains(log.prayerName),
    );

    final updatedAt = DateTime.now();
    final autoMissedLogs = <PrayerLog>[];
    await _database.batch((batch) {
      for (final log in elapsedLogs) {
        final companion = _missedCompanionForElapsedPendingParts(
          log,
          updatedAt,
        );
        if (companion == null) continue;
        if ((!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) ||
            (log.isJumuah &&
                log.jumuahStatus == JumuahStatus.notMarked.value)) {
          autoMissedLogs.add(log);
        }

        batch.update(
          _database.prayerLogs,
          companion,
          where: (row) => row.id.equals(log.id),
        );
      }
    });
    for (final log in autoMissedLogs) {
      await _recordPrayerAction(
        log: log,
        actionType: SmartActionType.markedMissed,
        source: SmartEventSource.autoSync,
        actionAt: now,
        part: log.isJumuah ? 'jumuah' : 'fard',
      );
    }
  }

  PrayerLogsCompanion? _missedCompanionForElapsedPendingParts(
    PrayerLog log,
    DateTime updatedAt,
  ) {
    var hasUpdate = false;

    var fardStatus = const Value<String>.absent();
    var punctualityStatus = const Value<String>.absent();
    var jamaatStatus = const Value<String>.absent();
    var jumuahStatus = const Value<String>.absent();
    var completedAt = const Value<DateTime?>.absent();
    if (!log.isJumuah && log.fardStatus == FardStatus.notMarked.value) {
      hasUpdate = true;
      fardStatus = Value(FardStatus.missed.value);
      punctualityStatus = Value(PunctualityStatus.notApplicable.value);
      jamaatStatus = Value(JamaatStatus.notApplicable.value);
      completedAt = const Value(null);
    }
    if (log.isJumuah && log.jumuahStatus == JumuahStatus.notMarked.value) {
      hasUpdate = true;
      jumuahStatus = Value(JumuahStatus.missed.value);
      completedAt = const Value(null);
    }

    var sunnahBeforeStatus = const Value<String>.absent();
    if (log.sunnahBeforeRakat > 0 &&
        log.sunnahBeforeStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      sunnahBeforeStatus = Value(SunnahStatus.missed.value);
    }

    var sunnahAfterStatus = const Value<String>.absent();
    if (log.sunnahAfterRakat > 0 &&
        log.sunnahAfterStatus == SunnahStatus.notMarked.value) {
      hasUpdate = true;
      sunnahAfterStatus = Value(SunnahStatus.missed.value);
    }

    var witrStatus = const Value<String>.absent();
    if (log.witrRakat > 0 && log.witrStatus == WitrStatus.notMarked.value) {
      hasUpdate = true;
      witrStatus = Value(WitrStatus.missed.value);
    }

    if (!hasUpdate) return null;
    return PrayerLogsCompanion(
      fardStatus: fardStatus,
      punctualityStatus: punctualityStatus,
      jamaatStatus: jamaatStatus,
      jumuahStatus: jumuahStatus,
      completedAt: completedAt,
      sunnahBeforeStatus: sunnahBeforeStatus,
      sunnahAfterStatus: sunnahAfterStatus,
      witrStatus: witrStatus,
      loggedAt: Value(updatedAt),
      syncStatus: Value(SyncStatus.pendingUpdate.value),
      updatedAt: Value(updatedAt),
    );
  }

  Future<void> updateSunnahBeforeStatus({
    required String prayerLogId,
    required SunnahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final now = DateTime.now();
    final existing = await _getPrayerLog(prayerLogId);
    if (existing == null || existing.sunnahBeforeStatus == status.value) return;
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        sunnahBeforeStatus: Value(status.value),
        loggedAt: Value(now),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
    await _recordSunnahActionIfTracked(
      log: existing,
      previousStatus: existing.sunnahBeforeStatus,
      status: status,
      source: source,
      actionAt: actionAt ?? now,
      part: 'sunnah_before',
    );
  }

  Future<void> updateSunnahAfterStatus({
    required String prayerLogId,
    required SunnahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final now = DateTime.now();
    final existing = await _getPrayerLog(prayerLogId);
    if (existing == null || existing.sunnahAfterStatus == status.value) return;
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        sunnahAfterStatus: Value(status.value),
        loggedAt: Value(now),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
    await _recordSunnahActionIfTracked(
      log: existing,
      previousStatus: existing.sunnahAfterStatus,
      status: status,
      source: source,
      actionAt: actionAt ?? now,
      part: 'sunnah_after',
    );
  }

  Future<void> updateWitrStatus({
    required String prayerLogId,
    required WitrStatus status,
  }) async {
    final now = DateTime.now();
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        witrStatus: Value(status.value),
        loggedAt: Value(now),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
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

  Future<void> updateJumuahStatus({
    required String prayerLogId,
    required JumuahStatus status,
    SmartEventSource source = SmartEventSource.manual,
    DateTime? actionAt,
  }) async {
    final now = DateTime.now();
    final existing = await _getPrayerLog(prayerLogId);
    if (existing == null || existing.jumuahStatus == status.value) return;
    await (_database.update(
      _database.prayerLogs,
    )..where((log) => log.id.equals(prayerLogId))).write(
      PrayerLogsCompanion(
        jumuahStatus: Value(status.value),
        fardStatus: Value(FardStatus.notMarked.value),
        punctualityStatus: Value(PunctualityStatus.notApplicable.value),
        jamaatStatus: Value(JamaatStatus.notApplicable.value),
        loggedAt: Value(now),
        completedAt: Value(_isCompletedJumuahStatus(status) ? now : null),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(now),
      ),
    );
    await _recordPrayerAction(
      log: existing,
      actionType: _actionTypeForJumuahStatus(status),
      source: source,
      actionAt: actionAt ?? now,
      part: 'jumuah',
    );
  }

  Future<PrayerLog?> _getPrayerLog(String id) {
    return (_database.select(
      _database.prayerLogs,
    )..where((log) => log.id.equals(id))).getSingleOrNull();
  }

  Future<void> _recordSunnahActionIfTracked({
    required PrayerLog log,
    required String previousStatus,
    required SunnahStatus status,
    required SmartEventSource source,
    required DateTime actionAt,
    required String part,
  }) {
    if (status != SunnahStatus.prayed &&
        !(previousStatus == SunnahStatus.prayed.value &&
            status == SunnahStatus.notMarked)) {
      return Future.value();
    }
    return _recordPrayerAction(
      log: log,
      actionType: status == SunnahStatus.prayed
          ? SmartActionType.completed
          : SmartActionType.uncompleted,
      source: source,
      actionAt: actionAt,
      part: part,
    );
  }

  Future<void> _recordPrayerAction({
    required PrayerLog log,
    required SmartActionType actionType,
    required SmartEventSource source,
    required DateTime actionAt,
    required String part,
  }) {
    return _actionEventRepository.recordAction(
      userId: log.userId,
      itemType: SmartItemType.prayer,
      itemId: log.id,
      actionType: actionType,
      actionAt: actionAt,
      relatedPrayer: log.prayerName,
      source: source,
      metadataJson: jsonEncode({'part': part}),
    );
  }
}

SmartActionType _actionTypeForFardStatus(
  FardStatus status, {
  PunctualityStatus? punctualityStatus,
}) {
  if (status == FardStatus.prayed &&
      punctualityStatus == PunctualityStatus.lateWithinTime) {
    return SmartActionType.markedLate;
  }
  return switch (status) {
    FardStatus.prayed => SmartActionType.markedPrayed,
    FardStatus.missed => SmartActionType.markedMissed,
    FardStatus.kaza => SmartActionType.markedKaza,
    FardStatus.excused => SmartActionType.skipped,
    FardStatus.notMarked => SmartActionType.uncompleted,
  };
}

SmartActionType _actionTypeForJumuahStatus(JumuahStatus status) {
  return switch (status) {
    JumuahStatus.prayedJumuah ||
    JumuahStatus.prayedDhuhrInstead => SmartActionType.markedPrayed,
    JumuahStatus.missed => SmartActionType.markedMissed,
    JumuahStatus.excused => SmartActionType.skipped,
    JumuahStatus.notMarked => SmartActionType.uncompleted,
  };
}

bool _isCompletedFardStatus(FardStatus status) {
  return status == FardStatus.prayed ||
      status == FardStatus.kaza ||
      status == FardStatus.excused;
}

bool _isCompletedJumuahStatus(JumuahStatus status) {
  return status == JumuahStatus.prayedJumuah ||
      status == JumuahStatus.prayedDhuhrInstead ||
      status == JumuahStatus.excused;
}
