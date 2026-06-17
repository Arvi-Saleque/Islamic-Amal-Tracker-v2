import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';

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
