/// Settings that stay on the phone they were set on: written local-only,
/// never queued for sync, never adopted on sign-in, and a server row for
/// one is ignored on pull, restore and conflict.
///
/// The app language is one. Synced, a row from another phone, a reinstall
/// or an older build switched people from Bangla back to English (Play
/// reviews, 2026-11).
const deviceOnlySettingKeys = {'app.locale'};

bool isDeviceOnlySetting(String? key) =>
    key != null && deviceOnlySettingKeys.contains(key);
