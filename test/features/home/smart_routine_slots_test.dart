import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/smart_routine_slot_matcher.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  test('an amal in several routine times matches each of them', () {
    const item = HomeAmalItem(
      id: 'a',
      name: 'Azkar',
      isDone: false,
      trackerType: TrackerType.boolean,
      routineSlot: RoutineSlot.afterFajr,
      routineSlots: [RoutineSlot.afterFajr, RoutineSlot.afterIsha],
    );
    expect(
      SmartRoutineSlotMatcher.doesAmalMatchSlot(
        item,
        SmartRoutineSlot.afterIsha,
      ),
      isTrue,
    );
    expect(
      SmartRoutineSlotMatcher.doesAmalMatchSlot(
        item,
        SmartRoutineSlot.afterAsr,
      ),
      isFalse,
    );
  });

  test('a dhikr in several routine times matches each of them', () {
    const item = HomeDhikrItem(
      id: 'd',
      name: 'Tasbih',
      completedCount: 0,
      targetCount: 33,
      isCompleted: false,
      trackerType: TrackerType.counter,
      routineSlots: [RoutineSlot.afterDhuhr, RoutineSlot.beforeSleep],
    );
    expect(
      SmartRoutineSlotMatcher.doesDhikrMatchSlot(
        item,
        SmartRoutineSlot.beforeSleep,
      ),
      isTrue,
    );
  });
}
