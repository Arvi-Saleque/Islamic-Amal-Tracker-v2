/// Identifies a specific showcase tour within the app.
enum ShowcaseTourId {
  home('showcase_tour_home_completed'),
  prayer('showcase_tour_prayer_completed'),
  amal('showcase_tour_amal_completed'),
  dhikr('showcase_tour_dhikr_completed'),
  reading('showcase_tour_reading_completed'),
  dua('showcase_tour_dua_completed'),
  reminders('showcase_tour_reminders_completed'),
  stats('showcase_tour_stats_completed'),
  settings('showcase_tour_settings_completed');

  const ShowcaseTourId(this.storageKey);

  /// The stable key used to persist the completion state of this tour.
  final String storageKey;
}
