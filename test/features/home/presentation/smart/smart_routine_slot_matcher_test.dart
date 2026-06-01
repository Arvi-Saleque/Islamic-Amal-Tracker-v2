import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/smart_routine_slot_matcher.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  group('SmartRoutineSlotMatcher Dhikr Matching', () {
    test(
      'Dhikr item with routineSlot matches correctly regardless of name/category',
      () {
        const item = HomeDhikrItem(
          id: '1',
          name: 'Random Text',
          completedCount: 0,
          targetCount: 10,
          isCompleted: false,
          trackerType: TrackerType.counter,
          routineSlot: RoutineSlot.morning,
          categoryId: 'evening_category_id', // Wrong category ID
          categoryName: 'Nightly', // Wrong category name
        );

        // Should match morning because of routineSlot metadata
        expect(
          SmartRoutineSlotMatcher.doesDhikrMatchSlot(
            item,
            SmartRoutineSlot.morning,
          ),
          isTrue,
        );
        // Should NOT match evening despite categoryId containing 'evening' or categoryName 'Nightly'
        expect(
          SmartRoutineSlotMatcher.doesDhikrMatchSlot(
            item,
            SmartRoutineSlot.afterMaghrib,
          ),
          isFalse,
        );
      },
    );

    test(
      'Dhikr item with null routineSlot and categoryName matching slot can fallback correctly, if categoryName exists',
      () {
        const item = HomeDhikrItem(
          id: '2',
          name: 'Azkar', // generic name
          completedCount: 0,
          targetCount: 10,
          isCompleted: false,
          trackerType: TrackerType.counter,
          routineSlot: null,
          categoryId: 'random_id',
          categoryName: 'Morning Adhkar', // 'morning' is here
        );

        expect(
          SmartRoutineSlotMatcher.doesDhikrMatchSlot(
            item,
            SmartRoutineSlot.morning,
          ),
          isTrue,
        );
        expect(
          SmartRoutineSlotMatcher.doesDhikrMatchSlot(
            item,
            SmartRoutineSlot.afterAsr,
          ),
          isFalse,
        );
      },
    );

    test(
      'Dhikr item with null routineSlot should not match only because categoryId contains some text',
      () {
        const item = HomeDhikrItem(
          id: '3',
          name: 'Special Item',
          completedCount: 0,
          targetCount: 10,
          isCompleted: false,
          trackerType: TrackerType.counter,
          routineSlot: null,
          categoryId: 'morning_vibes', // "morning" is in ID, not name
          categoryName: 'Generic Category',
        );

        // Should be false because we don't search categoryId for 'morning'
        expect(
          SmartRoutineSlotMatcher.doesDhikrMatchSlot(
            item,
            SmartRoutineSlot.morning,
          ),
          isFalse,
        );
      },
    );

    test('categoryId remains available for analytics', () {
      const item = HomeDhikrItem(
        id: '4',
        name: 'Analytics Item',
        completedCount: 0,
        targetCount: 10,
        isCompleted: false,
        trackerType: TrackerType.counter,
        routineSlot: null,
        categoryId: 'analytics_category_123',
      );

      // Just assert it holds the ID properly and doesn't get overwritten
      expect(item.categoryId, 'analytics_category_123');
    });
  });
}
