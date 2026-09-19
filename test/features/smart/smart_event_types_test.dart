import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  test('smart enums expose stable database storage values', () {
    expect(SmartItemType.values.map((value) => value.value), [
      'prayer',
      'amal',
      'dhikr',
      'reading',
      'kaza',
      'routine',
      'reminder',
      'reflection',
      'stats',
    ]);
    expect(SmartActionType.values.map((value) => value.value), [
      'completed',
      'uncompleted',
      'incremented',
      'decremented',
      'marked_prayed',
      'marked_missed',
      'marked_late',
      'marked_kaza',
      'skipped',
      'reset',
      'snoozed',
      'dismissed',
      'opened',
      'auto_synced',
    ]);
    expect(SmartEventSource.values.map((value) => value.value), [
      'manual',
      'widget',
      'reminder',
      'smart_card',
      'auto_sync',
      'import',
      'system',
    ]);
    expect(SmartRoutineSlot.values.map((value) => value.value), [
      'tahajjud',
      'after_fajr',
      'after_dhuhr',
      'after_asr',
      'after_maghrib',
      'after_isha',
      'before_sleep',
      'friday',
      'custom',
    ]);
    expect(SmartRecommendationType.values.map((value) => value.value), [
      'current_prayer',
      'missed_prayer',
      'kaza_recovery',
      'morning_azkar',
      'evening_azkar',
      'post_prayer_dhikr',
      'friday_surah_kahf',
      'personal_habit',
      'missed_habit_recovery',
      'streak_protection',
      'weak_prayer',
      'generic_amal',
      'generic_dhikr',
      'review_today',
      'stats_progress',
    ]);
    expect(SmartReasonCode.values.map((value) => value.value), [
      'fajr_started',
      'after_fajr_habit',
      'missed_2_days',
      'friday',
      'streak_risk',
      'prayer_ending_soon',
      'kaza_backlog',
      'weakest_prayer',
      'incomplete_today',
      'after_prayer',
      'before_sleep_window',
      'evening_window',
      'all_core_tasks_complete',
    ]);
    expect(SmartReminderType.values.map((value) => value.value), [
      'fixed_time',
      'prayer_relative',
      'smart_suggestion',
      'streak_protection',
      'habit_recovery',
      'kaza_recovery',
      'weak_prayer',
      'before_sleep',
    ]);
    expect(SmartReminderActionTaken.values.map((value) => value.value), [
      'opened',
      'snoozed',
      'dismissed',
      'completed',
      'ignored',
      'failed',
    ]);
  });
}
