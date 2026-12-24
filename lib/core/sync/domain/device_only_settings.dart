/// Settings that stay on the phone they were set on: written local-only,
/// never queued for sync, never adopted on sign-in, and a server row for
/// one is ignored on pull, restore and conflict.
///
/// The app language is one. Synced, a row from another phone, a reinstall
/// or an older build switched people from Bangla back to English (Play
/// reviews, 2026-11). The theme and the other settings below are the same
/// kind: how this phone looks and behaves (user's decision, 2026-11-27).
/// A lock is on only on the phone where it was turned on: its apps and
/// permissions are this phone's.
const deviceOnlySettingKeys = {
  'app.locale',
  'app.theme',
  'time_picker_style',
  // Locks (strict feature).
  'salah_lock',
  'focus_lock',
  'sleep_lock',
  'daily_limits',
  // Strong alarm guidance on this phone.
  'strong_alarm_show_battery_optimization_guidance',
  'strong_alarm_show_autostart_guidance',
  'strong_alarm_strict_reliability_warnings',
  // Daily Quran Journey (J1): local-first, per account inside the value
  // (`journey_store.dart`); not in the cloud until that is decided.
  'quran.journey',
  'quran.journey.live',
  'quran.journey.pace',
};

bool isDeviceOnlySetting(String? key) =>
    key != null && deviceOnlySettingKeys.contains(key);
