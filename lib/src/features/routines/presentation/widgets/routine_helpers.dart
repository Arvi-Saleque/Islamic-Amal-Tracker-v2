import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../day_planner/domain/day_plan.dart';
import '../models/routine_item_progress.dart';

extension TrackerItemSlotTargets on TrackerItem {
  Map<String, double> get slotTargets {
    if (metadataJson == null || metadataJson!.trim().isEmpty) {
      return const {};
    }
    try {
      final decoded = jsonDecode(metadataJson!);
      if (decoded is Map<String, dynamic> &&
          decoded.containsKey('slot_targets')) {
        final slotTargetsMap = decoded['slot_targets'];
        if (slotTargetsMap is Map<String, dynamic>) {
          return slotTargetsMap.map(
            (key, value) => MapEntry(key, (value as num).toDouble()),
          );
        }
      }
    } catch (_) {}
    return const {};
  }
}

/// The item's target in routine time [time] (`slot_targets`), else its
/// per-session target.
double? getSessionTargetForSlot(TrackerItem item, RoutineTimeKey time) {
  final targets = item.slotTargets;
  if (targets.containsKey(time.value)) {
    return targets[time.value];
  }
  return item.sessionTarget;
}

/// Overall totals across the given routines. An item placed in several
/// routines has one log for the day, so it counts once here (a yes/no amal
/// ticked once is done everywhere). Only a dhikr or reading with a target for
/// that routine keeps a separate count per routine.
({int total, int completed}) overallRoutineTotals(
  Iterable<RoutineSlotSummary> summaries,
) {
  final completedByKey = <String, bool>{};
  for (final summary in summaries) {
    for (final entry in summary.items) {
      final item = entry.item;
      final hasSlotTarget =
          (item.section == TrackerSection.dhikr.value ||
              item.section == TrackerSection.reading.value) &&
          (getSessionTargetForSlot(item, summary.time) ?? 0) > 0;
      final key = hasSlotTarget ? '${item.id}@${summary.time.value}' : item.id;
      completedByKey[key] = (completedByKey[key] ?? false) || entry.isComplete;
    }
  }
  return (
    total: completedByKey.length,
    completed: completedByKey.values.where((done) => done).length,
  );
}

String buildMetadataWithSlotTargets(
  String? existingMetadataJson,
  Map<String, double> slotTargets,
) {
  Map<String, dynamic> metadata = {};
  if (existingMetadataJson != null && existingMetadataJson.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(existingMetadataJson);
      if (decoded is Map<String, dynamic>) {
        metadata = decoded;
      }
    } catch (_) {}
  }

  if (slotTargets.isEmpty) {
    metadata.remove('slot_targets');
  } else {
    metadata['slot_targets'] = slotTargets;
  }

  return metadata.isEmpty ? '' : jsonEncode(metadata);
}

IconData routineSlotIcon(RoutineSlot slot) {
  return switch (slot) {
    RoutineSlot.afterFajr => Icons.wb_twilight_rounded,
    RoutineSlot.duha => Icons.wb_sunny_outlined,

    RoutineSlot.afterAsr => Icons.cloud_rounded,
    RoutineSlot.afterMaghrib => Icons.nights_stay_outlined,
    RoutineSlot.afterIsha => Icons.bedtime_outlined,
    RoutineSlot.beforeSleep => Icons.bedtime_rounded,
    RoutineSlot.tahajjud => Icons.nights_stay_rounded,
    RoutineSlot.afterDhuhr => Icons.sunny_snowing,
    RoutineSlot.friday => Icons.mosque_outlined,
  };
}

String routineSlotLabel(AppLocalizations l10n, RoutineSlot slot) {
  return switch (slot) {
    RoutineSlot.afterFajr => l10n.routineSlotAfterFajr,
    RoutineSlot.duha => l10n.routineSlotDuha,

    RoutineSlot.afterAsr => l10n.routineSlotAfterAsr,
    RoutineSlot.afterMaghrib => l10n.routineSlotAfterMaghrib,
    RoutineSlot.afterIsha => l10n.routineSlotAfterIsha,
    RoutineSlot.beforeSleep => l10n.routineSlotBeforeSleep,
    RoutineSlot.tahajjud => l10n.routineSlotTahajjud,
    RoutineSlot.afterDhuhr => l10n.routineSlotAfterDhuhr,
    RoutineSlot.friday => l10n.routineSlotFriday,
  };
}

// ---------------------------------------------------------------------------
// One time at a time (routine redesign, 2026-11-14): the Today tab shows
// the chosen time only, its items split by kind, the open ones first.

/// The kinds of items a routine time holds, in the order they are shown.
enum RoutineItemCategory { amal, dhikr, reading, dua, habit, reflection }

/// An item added from the dua book (`metadata.source == 'dua'`).
bool isRoutineDuaItem(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.isEmpty) return false;
  try {
    final meta = jsonDecode(raw);
    return meta is Map && meta['source'] == 'dua';
  } catch (_) {
    return false;
  }
}

/// The dua-book id of an item added from the dua book, else null.
String? routineDuaId(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.isEmpty) return null;
  try {
    final meta = jsonDecode(raw);
    if (meta is Map && meta['source'] == 'dua') {
      final id = meta['duaId'];
      if (id is String && id.isNotEmpty) return id;
    }
  } catch (_) {}
  return null;
}

/// The kind of [item]: a dua from the dua book, a dhikr, a reading, a
/// habit, a self-review (reflection and muhasabah) item, else an amal.
RoutineItemCategory routineItemCategory(TrackerItem item) {
  if (isRoutineDuaItem(item)) return RoutineItemCategory.dua;
  return switch (item.section.toLowerCase().trim()) {
    'dhikr' => RoutineItemCategory.dhikr,
    'reading' => RoutineItemCategory.reading,
    'habit' => RoutineItemCategory.habit,
    'reflection' || 'gunah' => RoutineItemCategory.reflection,
    _ => RoutineItemCategory.amal,
  };
}

String routineCategoryLabel(
  AppLocalizations l10n,
  RoutineItemCategory category,
) => switch (category) {
  RoutineItemCategory.amal => l10n.amal,
  RoutineItemCategory.dhikr => l10n.dhikr,
  RoutineItemCategory.reading => l10n.reading,
  RoutineItemCategory.dua => l10n.dua,
  RoutineItemCategory.habit => l10n.routineKindHabit,
  RoutineItemCategory.reflection => l10n.routineKindReflection,
};

/// The chip that shows the whole day on one timeline (the old page).
const routineWholeDayChipId = 'whole_day';

/// The chip id of [block]. A block carried over from the night before has
/// the same rule as tonight's, so it gets its own id.
String routineChipId(PlannedBlock block) =>
    block.carriedOver ? '${block.rule.id}@prev' : block.rule.id;

/// The time to show when the user has not picked one: the running one,
/// else the next one, else the day's last one. On another day ([nowMinute]
/// null) the day's first one.
PlannedBlock? routineAutoBlock(DayPlan plan, int? nowMinute) {
  if (plan.blocks.isEmpty) return null;
  final ownBlocks = plan.blocks.where((block) => !block.carriedOver);
  if (nowMinute == null) return ownBlocks.firstOrNull ?? plan.blocks.first;
  return plan.blockAt(nowMinute) ??
      plan.nextAfter(nowMinute) ??
      ownBlocks.lastOrNull ??
      plan.blocks.last;
}

/// What a time's page says about done items (routine review #8): "all
/// done" only when every item of the time is ([timeDone]); with one kind
/// picked ([filter]) and all of it done ([shown]), that this kind is done;
/// else nothing.
String? routineDoneText(
  AppLocalizations l10n, {
  required bool timeDone,
  required List<RoutineItemProgress> shown,
  RoutineItemCategory? filter,
}) {
  if (timeDone) return l10n.routineTimeAllDone;
  if (filter == null || shown.isEmpty) return null;
  if (!shown.every((entry) => entry.isComplete)) return null;
  return l10n.routineKindAllDone(routineCategoryLabel(l10n, filter));
}

/// The time Home's "routine now" card asked for (rule [ruleId]): the
/// running block when it is that rule (a time carried over past midnight
/// too), else the rule's own block of the day, else any of its blocks.
/// The chips and the timeline both use it, so they pick the same block
/// (routine review #5).
PlannedBlock? routineFocusBlock(DayPlan plan, String ruleId, int? nowMinute) {
  final running = nowMinute == null ? null : plan.blockAt(nowMinute);
  if (running != null && running.rule.id == ruleId) return running;
  final ofRule = plan.blocks.where((block) => block.rule.id == ruleId);
  return ofRule.where((block) => !block.carriedOver).firstOrNull ??
      ofRule.firstOrNull;
}

/// The time the page shows for chip [chipId] (null: follow the clock), or
/// null for the whole day (that chip, or a day without times).
PlannedBlock? routineShownBlock(DayPlan plan, String? chipId, int? nowMinute) {
  if (chipId == routineWholeDayChipId) return null;
  if (chipId != null) {
    for (final block in plan.blocks) {
      if (routineChipId(block) == chipId) return block;
    }
  }
  return routineAutoBlock(plan, nowMinute);
}

/// What a time shows on its own page: the items of [filter] (every kind
/// when null). While some are open the done ones fold away, unless
/// [showDone]; when all are done they all show.
({List<RoutineItemProgress> shown, List<RoutineItemProgress> folded})
routineFocusedItems(
  List<RoutineItemProgress> items, {
  RoutineItemCategory? filter,
  bool showDone = false,
}) {
  final visible = [
    for (final entry in items)
      if (filter == null || routineItemCategory(entry.item) == filter) entry,
  ];
  final open = [
    for (final entry in visible)
      if (!entry.isComplete) entry,
  ];
  if (showDone || open.isEmpty || open.length == visible.length) {
    return (shown: visible, folded: const <RoutineItemProgress>[]);
  }
  return (
    shown: open,
    folded: [
      for (final entry in visible)
        if (entry.isComplete) entry,
    ],
  );
}

/// [all] after moving item [oldIndex] of [subset] (the part on screen) to
/// [newIndex] (both as ReorderableListView reports them, already adjusted).
/// Items outside the subset keep their places; the subset fills its own
/// places in its new order.
List<String> reorderWithinSubset(
  List<String> all,
  List<String> subset,
  int oldIndex,
  int newIndex,
) {
  final moved = List<String>.from(subset);
  final item = moved.removeAt(oldIndex);
  moved.insert(newIndex.clamp(0, moved.length), item);
  final inSubset = subset.toSet();
  var next = 0;
  return [for (final id in all) inSubset.contains(id) ? moved[next++] : id];
}

/// A dhikr's count in routine time [slot] and the target it counts to: the
/// time's own target when it has one (`slot_targets`), else the day's.
({int current, int target}) routineDhikrCount(
  RoutineItemProgress progress,
  RoutineTimeKey slot,
) {
  final sessionTarget =
      getSessionTargetForSlot(progress.item, slot)?.toInt() ?? 0;
  if (sessionTarget > 0) {
    return (
      current: progress.sessionCounts?[slot.value] ?? 0,
      target: sessionTarget,
    );
  }
  return (
    current: progress.completedCount?.toInt() ?? 0,
    target: routineDhikrOverallTarget(progress),
  );
}

/// The day's target of a dhikr (0 when it has none).
int routineDhikrOverallTarget(RoutineItemProgress progress) =>
    progress.targetCount?.toInt() ?? progress.item.targetValue?.toInt() ?? 0;
