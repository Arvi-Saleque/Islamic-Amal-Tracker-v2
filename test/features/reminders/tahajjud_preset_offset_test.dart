import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/block_reminder_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_presets.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/models/reminder_mode.dart';

/// The reminder page's Tahajjud preset rings with the routine's Tahajjud
/// block (the night's last third), and the offset slider can hold it.
void main() {
  test('the Tahajjud preset rings at the routine block\'s time', () {
    final preset = reminderPresets.singleWhere(
      (p) => p.id == 'tahajjud_wakeup',
    );
    final block = blockReminderStartPoint(PlanTimePoint.nightLastThird);

    expect(preset.prayerAnchor, 'fajr');
    expect(block.anchor, PlanAnchor.fajr);
    expect(preset.offsetMinutes, -block.minutes);
    expect(
      preset.offsetMinutes,
      PrayerMinutes.fallback.nightLastThirdBeforeFajr,
    );
  });

  test('the offset slider: four hours before Fajr, an hour elsewhere', () {
    expect(
      reminderOffsetSliderMax(ReminderMode.beforePrayerStart, 'fajr', 0),
      240,
    );
    expect(
      reminderOffsetSliderMax(ReminderMode.beforePrayerStart, 'asr', 0),
      60,
    );
    expect(
      reminderOffsetSliderMax(ReminderMode.afterPrayerStart, 'fajr', 0),
      60,
    );
    // A saved offset beyond the range still fits (rounded up to 5).
    expect(
      reminderOffsetSliderMax(ReminderMode.afterPrayerStart, 'isha', 92),
      95,
    );
    expect(
      reminderOffsetSliderMax(
        ReminderMode.beforePrayerStart,
        'fajr',
        PrayerMinutes.fallback.nightLastThirdBeforeFajr,
      ),
      240,
    );
  });
}
