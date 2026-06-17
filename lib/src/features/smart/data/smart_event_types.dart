abstract interface class SmartStoredValue {
  String get value;
}

enum SmartItemType implements SmartStoredValue {
  prayer('prayer'),
  amal('amal'),
  dhikr('dhikr'),
  reading('reading'),
  kaza('kaza'),
  routine('routine'),
  reminder('reminder'),
  reflection('reflection'),
  stats('stats');

  const SmartItemType(this.value);

  @override
  final String value;
}

enum SmartActionType implements SmartStoredValue {
  completed('completed'),
  uncompleted('uncompleted'),
  incremented('incremented'),
  decremented('decremented'),
  markedPrayed('marked_prayed'),
  markedMissed('marked_missed'),
  markedLate('marked_late'),
  markedKaza('marked_kaza'),
  skipped('skipped'),
  reset('reset'),
  snoozed('snoozed'),
  dismissed('dismissed'),
  opened('opened'),
  autoSynced('auto_synced');

  const SmartActionType(this.value);

  @override
  final String value;
}

enum SmartEventSource implements SmartStoredValue {
  manual('manual'),
  widget('widget'),
  reminder('reminder'),
  smartCard('smart_card'),
  autoSync('auto_sync'),
  imported('import'),
  system('system');

  const SmartEventSource(this.value);

  @override
  final String value;
}

enum SmartRoutineSlot implements SmartStoredValue {
  tahajjud('tahajjud'),
  afterFajr('after_fajr'),
  afterDhuhr('after_dhuhr'),
  afterAsr('after_asr'),
  afterMaghrib('after_maghrib'),
  afterIsha('after_isha'),
  beforeSleep('before_sleep'),
  friday('friday'),
  custom('custom');

  const SmartRoutineSlot(this.value);

  @override
  final String value;
}

enum SmartRecommendationType implements SmartStoredValue {
  currentPrayer('current_prayer'),
  missedPrayer('missed_prayer'),
  kazaRecovery('kaza_recovery'),
  morningAzkar('morning_azkar'),
  eveningAzkar('evening_azkar'),
  postPrayerDhikr('post_prayer_dhikr'),
  fridaySurahKahf('friday_surah_kahf'),
  personalHabit('personal_habit'),
  missedHabitRecovery('missed_habit_recovery'),
  streakProtection('streak_protection'),
  weakPrayer('weak_prayer'),
  genericAmal('generic_amal'),
  genericDhikr('generic_dhikr'),
  reviewToday('review_today'),
  statsProgress('stats_progress');

  const SmartRecommendationType(this.value);

  @override
  final String value;
}

enum SmartReasonCode implements SmartStoredValue {
  fajrStarted('fajr_started'),
  afterFajrHabit('after_fajr_habit'),
  missed2Days('missed_2_days'),
  friday('friday'),
  streakRisk('streak_risk'),
  prayerEndingSoon('prayer_ending_soon'),
  kazaBacklog('kaza_backlog'),
  weakestPrayer('weakest_prayer'),
  incompleteToday('incomplete_today'),
  afterPrayer('after_prayer'),
  beforeSleepWindow('before_sleep_window'),
  eveningWindow('evening_window'),
  allCoreTasksComplete('all_core_tasks_complete');

  const SmartReasonCode(this.value);

  @override
  final String value;
}

enum SmartReminderType implements SmartStoredValue {
  fixedTime('fixed_time'),
  prayerRelative('prayer_relative'),
  smartSuggestion('smart_suggestion'),
  streakProtection('streak_protection'),
  habitRecovery('habit_recovery'),
  kazaRecovery('kaza_recovery'),
  weakPrayer('weak_prayer'),
  beforeSleep('before_sleep');

  const SmartReminderType(this.value);

  @override
  final String value;
}

enum SmartReminderActionTaken implements SmartStoredValue {
  opened('opened'),
  snoozed('snoozed'),
  dismissed('dismissed'),
  completed('completed'),
  ignored('ignored'),
  failed('failed');

  const SmartReminderActionTaken(this.value);

  @override
  final String value;
}
