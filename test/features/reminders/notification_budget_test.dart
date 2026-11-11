import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/notification_budget.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('repeatingNotificationCount', () {
    test('a daily rule takes one place, a weekly rule one per weekday', () {
      expect(repeatingNotificationCount(const []), 0);
      expect(repeatingNotificationCount(const [0]), 1);
      expect(repeatingNotificationCount(const [0, 3, 7]), 11);
    });
  });

  group('iosPrayerWindowDays', () {
    test('the usual set of rules gets several days', () {
      // 64 - 8 - 8 - 14 - 4 = 30 free; 3 fixed reminders leave 27.
      expect(
        iosPrayerWindowDays(rulesPerDay: 7, repeatingReminders: 3, maxDays: 7),
        3,
      );
    });

    test('few rules never go past the Android window', () {
      expect(
        iosPrayerWindowDays(rulesPerDay: 2, repeatingReminders: 0, maxDays: 7),
        7,
      );
      expect(
        iosPrayerWindowDays(rulesPerDay: 0, repeatingReminders: 0, maxDays: 7),
        7,
      );
    });

    test('many rules still get today', () {
      expect(
        iosPrayerWindowDays(
          rulesPerDay: 20,
          repeatingReminders: 30,
          maxDays: 7,
        ),
        1,
      );
    });

    test('the plan stays inside the limit whenever more than a day fits', () {
      for (var rules = 1; rules <= 15; rules++) {
        for (var repeating = 0; repeating <= 20; repeating++) {
          final days = iosPrayerWindowDays(
            rulesPerDay: rules,
            repeatingReminders: repeating,
            maxDays: 7,
          );
          final total =
              days * rules +
              repeating +
              iosFocusTimerSlots +
              iosRoutineNudgeSlots +
              iosDhikrSlots +
              iosSpareSlots;
          if (days > 1) {
            expect(total, lessThanOrEqualTo(iosPendingNotificationLimit));
          }
        }
      }
    });
  });

  group('platform', () {
    test('Android keeps the whole window and every item', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(limitsPendingNotifications, isFalse);
      expect(
        prayerWindowDaysFor(rulesPerDay: 12, repeatingReminders: 9, maxDays: 7),
        7,
      );
      expect(focusBoundaryLimit(48), 48);
      final all = List<int>.generate(30, (i) => i);
      expect(
        routineNudgesWithinBudget(all, (i) => DateTime(2026, 1, 1, 0, i)),
        all,
      );
    });

    test('iOS shortens the window and keeps the nearest items', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(limitsPendingNotifications, isTrue);
      expect(
        prayerWindowDaysFor(rulesPerDay: 7, repeatingReminders: 3, maxDays: 7),
        3,
      );
      expect(focusBoundaryLimit(48), iosFocusTimerSlots - 1);
      expect(focusBoundaryLimit(4), 4);
      final minutes = [50, 5, 40, 10, 30, 20, 45, 15, 35, 25, 55, 1, 2, 3, 4];
      final kept = routineNudgesWithinBudget(
        minutes,
        (m) => DateTime(2026, 1, 1, 8, m),
      );
      expect(kept, hasLength(iosRoutineNudgeSlots));
      expect(kept.first, 1);
      expect(kept, isNot(contains(55)));
      expect(kept, isNot(contains(50)));
      expect(kept, isNot(contains(45)));
    });
  });

  test('nearestWithinBudget sorts by time and cuts at the limit', () {
    final kept = nearestWithinBudget([3, 1, 2], (d) => DateTime(2026, 1, d), 2);
    expect(kept, [1, 2]);
  });
}
