part of 'reminder_repository.dart';

extension ReminderRepositorySaveFixedTimeExtension on ReminderRepository {
  Future<ReminderRule> saveFixedTimeReminder({
    required ReminderTargetType targetType,
    required String targetId,
    required String title,
    required int hour,
    required int minute,
    List<int> daysOfWeek = const [],
    ReminderTone tone = ReminderTone.gentle,
    String? note,
    String? categoryId,
    DeliveryMode? deliveryMode,
    SnoozePolicy? snoozePolicy,
    bool? vibrationEnabled,
  }) async {
    _validateFixedTime(hour: hour, minute: minute, daysOfWeek: daysOfWeek);

    final now = DateTime.now();
    final existingRules = await getRulesForTarget(
      targetType: targetType,
      targetId: targetId,
    );
    final existing = existingRules.isEmpty
        ? null
        : _selectReminderRuleKeeper(existingRules);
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
                fixedTimeMinutes: Value(hour * 60 + minute),
                repeatDays: Value(daysValue),
                scheduleType: Value(ReminderScheduleType.fixedTime.value),
                tone: Value(tone.value),
                note: Value(note),
                categoryId: Value(categoryId),
                deliveryMode: deliveryMode != null
                    ? Value(deliveryMode.value)
                    : const Value.absent(),
                snoozePolicy: snoozePolicy != null
                    ? Value(snoozePolicy.value)
                    : const Value.absent(),
                vibrationEnabled: vibrationEnabled != null
                    ? Value(vibrationEnabled)
                    : const Value.absent(),
                syncStatus: Value(SyncStatus.pendingCreate.value),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
        await _setTrackerItemReminderFlag(
          _database,
          targetType,
          targetId,
          true,
          now,
        );

        return (await getRuleForTarget(
          targetType: targetType,
          targetId: targetId,
        ))!;
      }

      await _softDeleteDuplicateReminderRules(
        database: _database,
        keepRuleId: existing.id,
        duplicateRules: existingRules,
        now: now,
      );

      await (_database.update(
        _database.reminderRules,
      )..where((rule) => rule.id.equals(existing.id))).write(
        ReminderRulesCompanion(
          title: Value(title.trim()),
          scheduleType: Value(ReminderScheduleType.fixedTime.value),
          hour: Value(hour),
          minute: Value(minute),
          daysOfWeek: Value(daysValue),
          fixedTimeMinutes: Value(hour * 60 + minute),
          repeatDays: Value(daysValue),
          tone: Value(tone.value),
          note: Value(note),
          categoryId: Value(categoryId),
          isEnabled: const Value(true),
          deliveryMode: deliveryMode != null
              ? Value(deliveryMode.value)
              : const Value.absent(),
          snoozePolicy: snoozePolicy != null
              ? Value(snoozePolicy.value)
              : const Value.absent(),
          vibrationEnabled: vibrationEnabled != null
              ? Value(vibrationEnabled)
              : const Value.absent(),
          syncStatus: Value(SyncStatus.pendingUpdate.value),
          updatedAt: Value(now),
          deletedAt: const Value(null),
        ),
      );
      await _setTrackerItemReminderFlag(
        _database,
        targetType,
        targetId,
        true,
        now,
      );

      return (await getRuleForTarget(
        targetType: targetType,
        targetId: targetId,
      ))!;
    });
  }
}

Future<void> _softDeleteDuplicateReminderRules({
  required AppDatabase database,
  required String keepRuleId,
  required List<ReminderRule> duplicateRules,
  required DateTime now,
}) async {
  for (final duplicate in duplicateRules) {
    if (duplicate.id == keepRuleId) continue;
    await (database.update(
      database.reminderRules,
    )..where((rule) => rule.id.equals(duplicate.id))).write(
      ReminderRulesCompanion(
        isEnabled: const Value(false),
        syncStatus: Value(SyncStatus.pendingDelete.value),
        updatedAt: Value(now),
        deletedAt: Value(now),
      ),
    );
  }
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
