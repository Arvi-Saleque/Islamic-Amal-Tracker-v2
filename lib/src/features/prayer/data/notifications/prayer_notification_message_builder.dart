part of 'prayer_notification_scheduler.dart';

// Default offsets (minutes AFTER prayer time) for default prayer notifications.
const _defaultPrayerOffsets = {
  'fajr': 5,
  'dhuhr': 60,
  'asr': 15,
  'maghrib': 10,
  'isha': 30,
};

const _prayerChannelId = 'prayer_times';
const _prayerChannelName = 'Prayer times';
const _prayerChannelDesc = 'Notifications at or near prayer times.';
const _dhikrChannelId = 'dhikr_times';
const _dhikrChannelName = 'Dhikr reminders';
const _dhikrChannelDesc = 'Morning and evening dhikr reminders.';
