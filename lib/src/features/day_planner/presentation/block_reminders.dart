import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/controllers/reminder_sheet_submit_controller.dart';
import '../../reminders/presentation/models/reminder_form_state.dart';
import '../../reminders/presentation/models/reminder_mode.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../domain/block_reminder_time.dart';
import '../domain/day_plan.dart';
import '../domain/plan_block_time.dart';

// A block's reminder is an ordinary `custom` reminder rule whose target id
// is the block id: it shows in the reminder list, has every delivery option,
// syncs like any reminder, and old app builds still ring it. A built-in
// routine time's reminder uses the target id `routine:<key>`
// (docs/notes/time_system_design.md, 3.3), so it does not depend on a row.

const _target = ReminderTargetType.custom;

/// The prefix of a built-in routine time's reminder target id.
const routineReminderPrefix = 'routine:';

/// The reminder target id of [rule]: `routine:<key>` for a built-in routine
/// time, else the block id.
String blockReminderTargetId(PlanBlockRule rule) => switch (rule.builtinKey) {
  final String key => '$routineReminderPrefix$key',
  null => rule.id,
};

/// The reminder of one block (null when it has none or it was removed).
final blockReminderProvider = StreamProvider.family<ReminderRule?, String>((
  ref,
  blockId,
) {
  return ref
      .watch(reminderRepositoryProvider)
      .watchRuleForTarget(targetType: _target, targetId: blockId)
      .map((rule) => rule == null || rule.deletedAt != null ? null : rule);
});

/// Ids of the blocks that have a reminder that is on (for the bell on the
/// timeline cards). The key is the block ids joined by commas (a string, so
/// equal lists share one provider).
final blocksWithReminderProvider = StreamProvider.family<Set<String>, String>((
  ref,
  joinedBlockIds,
) {
  final blockIds = joinedBlockIds.isEmpty
      ? const <String>[]
      : joinedBlockIds.split(',');
  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(targetType: _target, targetIds: blockIds)
      .map(
        (rules) => {
          for (final rule in rules)
            if (rule.deletedAt == null && rule.isEnabled) rule.targetId,
        },
      );
});

PlanAnchor? _prayerAnchor(String? name) => switch (name) {
  'sunset' => PlanAnchor.maghrib,
  _ => switch (PlanAnchor.fromValue(name)) {
    PlanAnchor.fixed => null,
    final anchor => anchor,
  },
};

/// The rule's time in block terms, or null for kinds a block reminder never
/// uses (before the prayer ends, around the jamaah).
BlockReminderTime? blockReminderTimeOf(ReminderRule rule) {
  final offset = (rule.offsetMinutes ?? rule.anchorOffset ?? 0).abs();
  final type = rule.scheduleType;
  if (type == ReminderScheduleType.fixedTime.value) {
    final minutes = rule.hour != null && rule.minute != null
        ? rule.hour! * 60 + rule.minute!
        : rule.fixedTimeMinutes;
    return minutes == null
        ? null
        : BlockReminderTime(PlanAnchor.fixed, minutes % 1440);
  }
  final anchor = _prayerAnchor(rule.prayerName ?? rule.anchorPrayer);
  if (anchor == null) return null;
  if (type == ReminderScheduleType.afterPrayerStart.value) {
    return BlockReminderTime(anchor, offset);
  }
  if (type == ReminderScheduleType.beforePrayerStart.value) {
    return BlockReminderTime(anchor, -offset);
  }
  return null;
}

ReminderMode _modeFor(BlockReminderTime time) {
  if (time.anchor == PlanAnchor.fixed) return ReminderMode.fixedTime;
  return time.minutes < 0
      ? ReminderMode.beforePrayerStart
      : ReminderMode.afterPrayerStart;
}

/// What a new reminder in the reminder sheet starts at.
typedef ReminderStart = ({
  String scheduleType,
  int? hour,
  int? minute,
  String? prayer,
  int? offset,
  List<int>? weekdays,
});

/// A new reminder at [start] (a block's or routine time's start), on
/// [weekdays] (empty = every day).
ReminderStart reminderStartAt(
  PlanTimePoint start, {
  List<int> weekdays = const [],
}) {
  final time = blockReminderAt(start, 0);
  final fixed = time.anchor == PlanAnchor.fixed;
  return (
    scheduleType: switch (_modeFor(time)) {
      ReminderMode.fixedTime => ReminderScheduleType.fixedTime.value,
      ReminderMode.beforePrayerStart =>
        ReminderScheduleType.beforePrayerStart.value,
      _ => ReminderScheduleType.afterPrayerStart.value,
    },
    hour: fixed ? time.minutes ~/ 60 : null,
    minute: fixed ? time.minutes % 60 : null,
    prayer: fixed ? null : time.anchor.value,
    offset: fixed ? null : time.minutes.abs(),
    weekdays: weekdays.isEmpty ? null : weekdays,
  );
}

/// Opens the reminder sheet for [block] (a block, or a built-in routine
/// time's rule): the existing [reminder], or a new one set to its start.
/// [title] names a built-in time (its rule has no title).
Future<void> showBlockReminderSheet(
  BuildContext context, {
  required PlanBlockRule block,
  required Color accent,
  ReminderRule? reminder,
  String? title,
}) {
  final start = reminderStartAt(
    block.start,
    weekdays: blockReminderWeekdays(block),
  );
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ReminderSheet(
      targetType: _target,
      targetId: blockReminderTargetId(block),
      title: title ?? block.title,
      accentColor: accent,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
      initialScheduleType: start.scheduleType,
      initialHour: start.hour,
      initialMinute: start.minute,
      initialPrayerAnchor: start.prayer,
      initialOffsetMinutes: start.offset,
      initialWeekdays: start.weekdays,
    ),
  );
}

/// After [before] was saved as [after]: moves the block's reminder by the
/// same distance from the start, and takes over the new title and days.
/// A reminder the user tied to something else keeps its time. A block that
/// became one-off loses its reminder. [title] names a built-in routine
/// time. Never throws: the block is saved.
Future<void> followBlockReminder(
  WidgetRef ref, {
  required PlanBlockRule before,
  required PlanBlockRule after,
  String? title,
}) async {
  final targetId = blockReminderTargetId(after);
  final newTitle = title ?? after.title;
  try {
    final rule = await ref
        .read(reminderRepositoryProvider)
        .getRuleForTarget(targetType: _target, targetId: targetId);
    if (rule == null || rule.deletedAt != null || !rule.isEnabled) return;
    if (!blockCanHaveReminder(after.repeat)) {
      await removeBlockReminder(ref, targetId);
      return;
    }
    final current = blockReminderTimeOf(rule);
    if (current == null) return;

    final lead = blockReminderLead(before.start, current);
    final next = lead == null ? current : blockReminderAt(after.start, lead);
    final currentDays = decodeReminderDaysOfWeek(
      rule.repeatDays ?? rule.daysOfWeek,
    );
    final List<int> nextDays;
    if (next.anchor != PlanAnchor.fixed) {
      nextDays = const [];
    } else if (lead != null &&
        setEquals(currentDays.toSet(), blockReminderWeekdays(before).toSet())) {
      nextDays = blockReminderWeekdays(after);
    } else {
      nextDays = currentDays;
    }
    if (next == current &&
        rule.title == newTitle &&
        setEquals(nextDays.toSet(), currentDays.toSet())) {
      return;
    }

    final form = ReminderFormState(
      selectedTime: next.anchor == PlanAnchor.fixed
          ? TimeOfDay(hour: next.minutes ~/ 60, minute: next.minutes % 60)
          : const TimeOfDay(hour: 0, minute: 0),
      selectedDays: nextDays.toSet(),
      mode: _modeFor(next),
      anchorPrayer: next.anchor == PlanAnchor.fixed
          ? (rule.prayerName ?? rule.anchorPrayer ?? 'fajr')
          : next.anchor.value,
      offsetMinutes: next.minutes.abs(),
      saving: false,
      deliveryMode: deliveryModeFromValue(rule.deliveryMode),
      snoozePolicy: SnoozePolicy.values.firstWhere(
        (policy) => policy.value == rule.snoozePolicy,
        orElse: () => SnoozePolicy.disabled,
      ),
      tone: ReminderTone.values.firstWhere(
        (tone) => tone.value == rule.tone,
        orElse: () => ReminderTone.defaultTone,
      ),
      vibrationEnabled: rule.vibrationEnabled,
      missionType: rule.missionType,
      missionTarget: rule.missionTarget,
      missionDhikrText: rule.missionDhikrText,
    );
    await ReminderSheetSubmitController(ref).save(
      form: form,
      targetType: _target,
      targetId: targetId,
      title: newTitle,
      note: rule.note,
      categoryId: rule.categoryId,
    );
  } catch (error) {
    debugPrint('Block reminder follow failed: $error');
  }
}

/// Removes the reminder of target [blockId] (a block id, or `routine:<key>`
/// for a built-in routine time) and its scheduled alarms. Never throws.
Future<void> removeBlockReminder(WidgetRef ref, String blockId) async {
  try {
    final rule = await ref
        .read(reminderRepositoryProvider)
        .getRuleForTarget(targetType: _target, targetId: blockId);
    if (rule == null || rule.deletedAt != null) return;
    await ReminderSheetSubmitController(
      ref,
    ).disable(reminder: rule, targetType: _target, targetId: blockId);
  } catch (error) {
    debugPrint('Block reminder removal failed: $error');
  }
}
