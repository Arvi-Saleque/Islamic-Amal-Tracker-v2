import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/database_enums.dart';

class DailyAmalPresetItem {
  const DailyAmalPresetItem({
    required this.key,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    this.routineSlots = const [],
    this.legacyKeys = const [],
    this.onCreated,
  });

  final String key;
  final String title;
  final String categoryName;
  final String iconKey;

  /// The routine times the item is put in (one item can be in several).
  final List<RoutineSlot> routineSlots;

  /// Keys of older presets that this one replaces (e.g. the five
  /// "Ayatul Kursi (Fajr)" ... items): an item with one of them counts as
  /// already added.
  final List<String> legacyKeys;
  final Future<void> Function(WidgetRef ref, String trackerItemId)? onCreated;
}
