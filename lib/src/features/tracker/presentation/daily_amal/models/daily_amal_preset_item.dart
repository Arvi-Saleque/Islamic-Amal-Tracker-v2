import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/database_enums.dart';

class DailyAmalPresetItem {
  const DailyAmalPresetItem({
    required this.key,
    required this.title,
    required this.categoryName,
    required this.iconKey,
    this.routineSlot,
    this.onCreated,
  });

  final String key;
  final String title;
  final String categoryName;
  final String iconKey;
  final RoutineSlot? routineSlot;
  final Future<void> Function(WidgetRef ref, String trackerItemId)? onCreated;
}
