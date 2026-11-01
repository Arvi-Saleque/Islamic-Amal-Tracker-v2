import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../../../smart/data/smart_event_types.dart';
import '../models/home_dashboard_data.dart';
import 'home_smart_context.dart';

class SmartRoutineSlotMatcher {
  const SmartRoutineSlotMatcher._();

  /// Maps the current prayer window and time to a list of applicable active routine slots.
  static List<SmartRoutineSlot> getCurrentRoutineSlots(
    HomeSmartContext context,
  ) {
    final slots = <SmartRoutineSlot>[];

    // Friday routine check
    if (context.today.weekday == DateTime.friday) {
      slots.add(SmartRoutineSlot.friday);
    }

    if (context.currentWindowType != null) {
      switch (context.currentWindowType!) {
        case PrayerWindowType.fajr:
        case PrayerWindowType.ishraq:
        case PrayerWindowType.chasht:
          slots.addAll([SmartRoutineSlot.afterFajr]);
          break;
        case PrayerWindowType.dhuhr:
          slots.addAll([SmartRoutineSlot.afterDhuhr]);
          break;
        case PrayerWindowType.asr:
          slots.addAll([SmartRoutineSlot.afterAsr]);
          break;
        case PrayerWindowType.maghrib:
          slots.addAll([SmartRoutineSlot.afterMaghrib]);
          break;
        case PrayerWindowType.isha:
          slots.addAll([
            SmartRoutineSlot.afterIsha,
            SmartRoutineSlot.beforeSleep,
          ]);
          break;
        case PrayerWindowType.tahajjudNight:
          slots.addAll([SmartRoutineSlot.tahajjud]);
          break;
        default:
          break;
      }
    } else {
      // Fallback based on hour if no prayer times / window is null
      final hour = context.now.hour;
      if (hour >= 4 && hour < 10) {
        slots.addAll([SmartRoutineSlot.afterFajr]);
      } else if (hour >= 12 && hour < 15) {
        slots.addAll([SmartRoutineSlot.afterDhuhr]);
      } else if (hour >= 15 && hour < 18) {
        slots.addAll([SmartRoutineSlot.afterAsr]);
      } else if (hour >= 18 && hour < 20) {
        slots.addAll([SmartRoutineSlot.afterMaghrib]);
      } else if (hour >= 20 || hour < 4) {
        slots.addAll([
          SmartRoutineSlot.afterIsha,
          SmartRoutineSlot.beforeSleep,
        ]);
      }
    }

    return slots;
  }

  /// Determines if an Amal item matches a target slot using metadata first, then keyword fallback.
  static bool doesAmalMatchSlot(HomeAmalItem item, SmartRoutineSlot slot) {
    if (item.routineSlots.isNotEmpty) {
      return item.routineSlots.any(
        (itemSlot) => _doesRoutineSlotMatchSmartSlot(itemSlot, slot),
      );
    }
    if (item.routineSlot != null) {
      return _doesRoutineSlotMatchSmartSlot(item.routineSlot!, slot);
    }
    return _doesKeywordMatchSlot(item.name, item.categoryName, slot);
  }

  static bool doesDhikrMatchSlot(HomeDhikrItem item, SmartRoutineSlot slot) {
    if (item.routineSlots.isNotEmpty) {
      return item.routineSlots.any(
        (itemSlot) => _doesRoutineSlotMatchSmartSlot(itemSlot, slot),
      );
    }
    if (item.routineSlot != null) {
      return _doesRoutineSlotMatchSmartSlot(item.routineSlot!, slot);
    }
    return _doesKeywordMatchSlot(item.name, item.categoryName, slot);
  }

  static bool _doesRoutineSlotMatchSmartSlot(
    RoutineSlot itemSlot,
    SmartRoutineSlot targetSlot,
  ) {
    switch (targetSlot) {
      case SmartRoutineSlot.afterFajr:
        return itemSlot == RoutineSlot.afterFajr;
      case SmartRoutineSlot.afterAsr:
        return itemSlot == RoutineSlot.afterAsr;
      case SmartRoutineSlot.afterMaghrib:
        return itemSlot == RoutineSlot.afterMaghrib;
      case SmartRoutineSlot.afterIsha:
        return itemSlot == RoutineSlot.afterIsha;
      case SmartRoutineSlot.beforeSleep:
        return itemSlot == RoutineSlot.beforeSleep;
      case SmartRoutineSlot.friday:
        return itemSlot == RoutineSlot.friday;
      case SmartRoutineSlot.tahajjud:
        return itemSlot == RoutineSlot.tahajjud;
      case SmartRoutineSlot.afterDhuhr:
        return itemSlot == RoutineSlot.afterDhuhr;
      case SmartRoutineSlot.custom:
        return false;
    }
  }

  static bool _doesKeywordMatchSlot(
    String name,
    String? categoryName,
    SmartRoutineSlot slot,
  ) {
    final keywords = _keywordsForSlot(slot);
    final nameLower = name.toLowerCase();
    final catLower = categoryName?.toLowerCase() ?? '';
    // Whole words only: "am" must not match inside "salam" or "namaz".
    return keywords.any(
      (k) => _containsWord(nameLower, k) || _containsWord(catLower, k),
    );
  }

  static bool _containsWord(String text, String word) {
    return RegExp('(^|[^a-z])${RegExp.escape(word)}(\$|[^a-z])').hasMatch(text);
  }

  static List<String> _keywordsForSlot(SmartRoutineSlot slot) {
    switch (slot) {
      case SmartRoutineSlot.afterFajr:
        return ['morning', 'fajr', 'am'];
      case SmartRoutineSlot.afterAsr:
        return ['afternoon', 'asr'];
      case SmartRoutineSlot.afterMaghrib:
        return ['evening', 'maghrib', 'pm'];
      case SmartRoutineSlot.afterIsha:
        return ['isha'];
      case SmartRoutineSlot.beforeSleep:
        return ['sleep', 'night'];
      case SmartRoutineSlot.friday:
        return ['friday', 'jumuah'];
      case SmartRoutineSlot.tahajjud:
        return ['tahajjud', 'night'];
      case SmartRoutineSlot.afterDhuhr:
        return ['dhuhr', 'noon'];
      default:
        return [];
    }
  }

  /// Provides the localized label for a routine slot.
  static String getRoutineSlotLabel(
    AppLocalizations l10n,
    SmartRoutineSlot slot,
  ) {
    switch (slot) {
      case SmartRoutineSlot.afterFajr:
        return l10n.routineSlotAfterFajr;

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
      case SmartRoutineSlot.tahajjud:
        return l10n.routineSlotTahajjud;
      case SmartRoutineSlot.afterDhuhr:
        return l10n.routineSlotAfterDhuhr;
      case SmartRoutineSlot.custom:
        return l10n.routineSlotCustom;
    }
  }
}
