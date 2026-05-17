import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/id_generator.dart';
import '../../../core/utils/id_generator_provider.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(
    database: ref.watch(appDatabaseProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
});

class ReminderRepository {
  ReminderRepository({
    required AppDatabase database,
    required IdGenerator idGenerator,
  }) : _database = database,
       _idGenerator = idGenerator;

  final AppDatabase _database;
  final IdGenerator _idGenerator;

  Stream<ReminderRule?> watchRuleForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.equals(targetId),
      )
      ..limit(1);

    return query.watchSingleOrNull();
  }

  Stream<List<ReminderRule>> watchRulesForTargets({
    required ReminderTargetType targetType,
    required List<String> targetIds,
  }) {
    if (targetIds.isEmpty) {
      return Stream.value(const <ReminderRule>[]);
    }

    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.isIn(targetIds),
      );

    return query.watch();
  }

  Stream<List<ReminderRule>> watchEnabledRules() {
    final query = _database.select(_database.reminderRules)
      ..where((rule) => rule.isEnabled.equals(true) & rule.deletedAt.isNull());

    return query.watch();
  }

  Future<List<ReminderRule>> getPrayerRelativeRules() {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.isEnabled.equals(true) &
            rule.deletedAt.isNull() &
            rule.anchorPrayer.isNotNull(),
      );
    return query.get();
  }

  Future<ReminderRule?> getRuleForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) {
    final query = _database.select(_database.reminderRules)
      ..where(
        (rule) =>
            rule.targetType.equals(targetType.value) &
            rule.targetId.equals(targetId),
      )
      ..limit(1);

    return query.getSingleOrNull();
  }

  Future<ReminderRule> saveFixedTimeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required int hour,
    required int minute,
    List<int> daysOfWeek = const [],
    ReminderTone tone = ReminderTone.gentle,
  }) async {
    _validateFixedTime(hour: hour, minute: minute, daysOfWeek: daysOfWeek);

    final now = DateTime.now();
    final existing = await getRuleForTarget(
      targetType: targetType,
      targetId: targetId,
    );
    final daysValue = _encodeDaysOfWeek(daysOfWeek);

    return _database.transaction(() async {
      if (existing == null) {
        final id = _idGenerator.newId();

        await _database
            .into(_database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: id,
                targetType: targetType.value,
                targetId: targetId,
                title: title.trim(),
                hour: Value(hour),
                minute: Value(minute),
                daysOfWeek: Value(daysValue),
                tone: Value(tone.value),
                syncStatus: Value(SyncStatus.pendingCreate.value),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _setTrackerItemReminderFlag(targetType, targetId, true, now);

        return (await getRuleForTarget(
          targetType: targetType,
          targetId: targetId,
        ))!;
      }

      await (_database.update(
        _database.reminderRules,
      )..where((rule) => rule.id.equals(existing.id))).write(
        ReminderRulesCompanion(
          title: Value(title.trim()),
          scheduleType: Value(ReminderScheduleType.fixedTime.value),
          hour: Value(hour),
          minute: Value(minute),
          daysOfWeek: Value(daysValue),
          tone: Value(tone.value),
          isEnabled: const Value(true),
          syncStatus: Value(SyncStatus.pendingUpdate.value),
          updatedAt: Value(now),
          deletedAt: const Value(null),
        ),
      );
      await _setTrackerItemReminderFlag(targetType, targetId, true, now);

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }

  Future<ReminderRule> savePrayerRelativeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required ReminderScheduleType scheduleType,
    required String anchorPrayer,
    required int anchorOffset,
    ReminderTone tone = ReminderTone.gentle,
  }) async {
    final now = DateTime.now();
    final existing = await getRuleForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    return _database.transaction(() async {
      if (existing == null) {
        final id = _idGenerator.newId();

        await _database
            .into(_database.reminderRules)
            .insert(
              ReminderRulesCompanion.insert(
                id: id,
                targetType: targetType.value,
                targetId: targetId,
                title: title.trim(),
                scheduleType: Value(scheduleType.value),
                anchorPrayer: Value(anchorPrayer),
                anchorOffset: Value(anchorOffset),
                tone: Value(tone.value),
                syncStatus: Value(SyncStatus.pendingCreate.value),
                createdAt: now,
                updatedAt: now,
              ),
            );
        await _setTrackerItemReminderFlag(targetType, targetId, true, now);
      } else {
        await (_database.update(
          _database.reminderRules,
        )..where((rule) => rule.id.equals(existing.id))).write(
          ReminderRulesCompanion(
            title: Value(title.trim()),
            scheduleType: Value(scheduleType.value),
            hour: const Value(null),
            minute: const Value(null),
            daysOfWeek: const Value(null),
            anchorPrayer: Value(anchorPrayer),
            anchorOffset: Value(anchorOffset),
            tone: Value(tone.value),
            isEnabled: const Value(true),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
            deletedAt: const Value(null),
          ),
        );
        await _setTrackerItemReminderFlag(targetType, targetId, true, now);
      }

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }

  Future<void> disableReminderForTarget({
    required ReminderTargetType targetType,
    required String targetId,
  }) async {
    final now = DateTime.now();
    final existing = await getRuleForTarget(
      targetType: targetType,
      targetId: targetId,
    );

    await _database.transaction(() async {
      if (existing != null) {
        await (_database.update(
          _database.reminderRules,
        )..where((rule) => rule.id.equals(existing.id))).write(
          ReminderRulesCompanion(
            isEnabled: const Value(false),
            syncStatus: Value(SyncStatus.pendingUpdate.value),
            updatedAt: Value(now),
          ),
        );
      }
      await _setTrackerItemReminderFlag(targetType, targetId, false, now);
    });
  }

  Future<void> _setTrackerItemReminderFlag(
    ReminderTargetType targetType,
    String targetId,
    bool enabled,
    DateTime updatedAt,
  ) async {
    if (targetType != ReminderTargetType.trackerItem) {
      return;
    }

    await (_database.update(
      _database.trackerItems,
    )..where((item) => item.id.equals(targetId))).write(
      TrackerItemsCompanion(
        reminderEnabled: Value(enabled),
        syncStatus: Value(SyncStatus.pendingUpdate.value),
        updatedAt: Value(updatedAt),
      ),
    );
  }
}

List<int> decodeReminderDaysOfWeek(String? value) {
  if (value == null || value.trim().isEmpty) {
    return const <int>[];
  }

  return value
      .split(',')
      .map(int.tryParse)
      .whereType<int>()
      .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
      .toList(growable: false);
}

String? _encodeDaysOfWeek(List<int> daysOfWeek) {
  final uniqueDays =
      daysOfWeek
          .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
          .toSet()
          .toList()
        ..sort();

  if (uniqueDays.isEmpty) {
    return null;
  }

  return uniqueDays.join(',');
}

void _validateFixedTime({
  required int hour,
  required int minute,
  required List<int> daysOfWeek,
}) {
  if (hour < 0 || hour > 23) {
    throw ArgumentError.value(hour, 'hour', 'Must be between 0 and 23.');
  }
  if (minute < 0 || minute > 59) {
    throw ArgumentError.value(minute, 'minute', 'Must be between 0 and 59.');
  }
  for (final day in daysOfWeek) {
    if (day < DateTime.monday || day > DateTime.sunday) {
      throw ArgumentError.value(
        daysOfWeek,
        'daysOfWeek',
        'Weekdays must use DateTime weekday values from 1 to 7.',
      );
    }
  }
}
