import 'dart:convert';
import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';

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

double? getSessionTargetForSlot(TrackerItem item, RoutineSlot slot) {
  final targets = item.slotTargets;
  if (targets.containsKey(slot.value)) {
    return targets[slot.value];
  }
  return item.sessionTarget;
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
