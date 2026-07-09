/// Identifies a specific showcase tour within the app.
enum ShowcaseTourId {
  home('showcase_tour_home_completed'),
  prayer('showcase_tour_prayer_completed'),
  kaza('showcase_tour_kaza_v2_completed'),
  kazaLifetime('showcase_tour_kaza_lifetime_completed'),
  kazaMonthlySummary('showcase_tour_kaza_monthly_completed'),
  amal('showcase_tour_amal_completed'),
  dhikr('showcase_tour_dhikr_completed'),
  reading('showcase_tour_reading_completed'),
  dua('showcase_tour_dua_completed'),
  reminders('showcase_tour_reminders_completed'),
  routine('showcase_tour_routine_completed'),
  stats('showcase_tour_stats_completed'),
  reflection('showcase_tour_reflection_completed'),
  reflectionSelfCorrection(
    'showcase_tour_reflection_self_correction_completed',
  ),
  sharing('showcase_tour_sharing_completed'),
  settings('showcase_tour_settings_completed'),
  appGuide('showcase_tour_app_guide_completed'),
  duaBookIndex('showcase_tour_dua_book_index_completed');

  const ShowcaseTourId(this.storageKey);

  /// The stable key used to persist the completion state of this tour.
  final String storageKey;
}
