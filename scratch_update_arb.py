import json

def update_arb(file_path, new_entries):
    with open(file_path, 'r', encoding='utf-8') as f:
        data = json.load(f)
    
    data.update(new_entries)
    
    with open(file_path, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

en_entries = {
  "settingsGroupGeneral": "General",
  "settingsGroupIbadahTime": "Ibadah & Time",
  "settingsGroupDeviceData": "Device & Data",
  "settingsTileAppearanceLanguage": "Appearance & Language",
  "settingsTileAppearanceLanguageSubtitle": "Theme, language, numbers & time format",
  "settingsTileTextReading": "Text & Reading",
  "settingsTileTextReadingSubtitle": "Fonts, text size & Arabic text",
  "settingsTilePrayerCalendar": "Prayer & Islamic Calendar",
  "settingsTilePrayerCalendarSubtitle": "Location, calculation & Hijri date",
  "settingsTileRemindersAlarms": "Reminders & Alarms",
  "settingsTileRemindersAlarmsSubtitle": "Sounds, snooze & alarm behavior",
  "settingsTileDevicePermissions": "Device Permissions",
  "settingsTileDevicePermissionsSubtitleDone": "{done} of {total} completed",
  "@settingsTileDevicePermissionsSubtitleDone": {
    "placeholders": {
      "done": {"type": "int"},
      "total": {"type": "int"}
    }
  },
  "settingsTileDataBackupSync": "Data, Backup & Sync",
  "settingsTileDataBackupSyncSubtitleSynced": "Last sync: Today {time}",
  "@settingsTileDataBackupSyncSubtitleSynced": {
    "placeholders": {
      "time": {"type": "String"}
    }
  },
  "settingsTilePrivacySecurity": "Privacy & Security",
  "settingsTilePrivacySecuritySubtitle": "Sharing, app lock & personal data"
}

bn_entries = {
  "settingsGroupGeneral": "সাধারণ",
  "settingsGroupIbadahTime": "ইবাদত ও সময়",
  "settingsGroupDeviceData": "ডিভাইস ও ডেটা",
  "settingsTileAppearanceLanguage": "অ্যাপিয়ারেন্স ও ভাষা",
  "settingsTileAppearanceLanguageSubtitle": "থিম, ভাষা, সংখ্যা ও সময় ফরম্যাট",
  "settingsTileTextReading": "লেখা ও পাঠ",
  "settingsTileTextReadingSubtitle": "ফন্ট, লেখার আকার ও আরবি পাঠ",
  "settingsTilePrayerCalendar": "নামাজ ও ইসলামিক ক্যালেন্ডার",
  "settingsTilePrayerCalendarSubtitle": "লোকেশন, সময় হিসাব ও হিজরি তারিখ",
  "settingsTileRemindersAlarms": "রিমাইন্ডার ও অ্যালার্ম",
  "settingsTileRemindersAlarmsSubtitle": "সাউন্ড, স্নুজ ও অ্যালার্ম আচরণ",
  "settingsTileDevicePermissions": "ডিভাইস পারমিশন",
  "settingsTileDevicePermissionsSubtitleDone": "{total}টির মধ্যে {done}টি সম্পন্ন",
  "@settingsTileDevicePermissionsSubtitleDone": {
    "placeholders": {
      "done": {"type": "int"},
      "total": {"type": "int"}
    }
  },
  "settingsTileDataBackupSync": "ডেটা, ব্যাকআপ ও সিঙ্ক",
  "settingsTileDataBackupSyncSubtitleSynced": "সর্বশেষ সিঙ্ক: আজ {time}",
  "@settingsTileDataBackupSyncSubtitleSynced": {
    "placeholders": {
      "time": {"type": "String"}
    }
  },
  "settingsTilePrivacySecurity": "প্রাইভেসি ও নিরাপত্তা",
  "settingsTilePrivacySecuritySubtitle": "শেয়ারিং, অ্যাপ লক ও ব্যক্তিগত ডেটা"
}

update_arb('lib/l10n/app_en.arb', en_entries)
update_arb('lib/l10n/app_bn.arb', bn_entries)
