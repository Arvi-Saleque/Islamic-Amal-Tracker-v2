import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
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

    RoutineSlot.afterAsr => l10n.routineSlotAfterAsr,
    RoutineSlot.afterMaghrib => l10n.routineSlotAfterMaghrib,
    RoutineSlot.afterIsha => l10n.routineSlotAfterIsha,
    RoutineSlot.beforeSleep => l10n.routineSlotBeforeSleep,
    RoutineSlot.tahajjud => l10n.routineSlotTahajjud,
    RoutineSlot.afterDhuhr => l10n.routineSlotAfterDhuhr,
    RoutineSlot.friday => l10n.routineSlotFriday,
  };
}
