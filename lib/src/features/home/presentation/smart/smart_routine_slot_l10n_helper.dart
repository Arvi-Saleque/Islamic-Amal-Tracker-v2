import '../../../../core/localization/generated/app_localizations.dart';
import '../../../smart/data/smart_event_types.dart';

class SmartRoutineSlotL10nHelper {
  static String localizeSlot(AppLocalizations l10n, SmartRoutineSlot slot) {
    switch (slot) {
      case SmartRoutineSlot.afterFajr:
        return l10n.routineSlotAfterFajr;
      case SmartRoutineSlot.morning:
        return l10n.routineSlotMorning;
      case SmartRoutineSlot.afterAsr:
        return l10n.routineSlotAfterAsr;
      case SmartRoutineSlot.afterMaghrib:
        return l10n.routineSlotAfterMaghrib;
      case SmartRoutineSlot.afterIsha:
        return l10n.routineSlotAfterIsha;
      case SmartRoutineSlot.beforeSleep:
        return l10n.routineSlotBeforeSleep;
      case SmartRoutineSlot.friday:
        return l10n.routineSlotFriday;
      case SmartRoutineSlot.custom:
        return l10n.routineSlotCustom;
    }
  }
}
