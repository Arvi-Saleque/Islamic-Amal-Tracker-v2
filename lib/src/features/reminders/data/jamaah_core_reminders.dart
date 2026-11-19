import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../prayer/data/jamaah_settings_repository.dart';
import '../../prayer/data/prayer_notification_scheduler.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../settings/data/settings_repository.dart';
import 'reminder_notification_service.dart';
import 'reminder_repository.dart';
import 'reminder_schedule_snapshot.dart';

/// "Jamaat first" (user's decision, 2026-11-13): when a prayer has a
/// regular jamaat time, its core reminder rings a few minutes before the
/// jamaat instead of at its own time, so there is no second jamaat
/// reminder. The core reminder's own schedule is put aside (synced setting
/// `reminders.core_before_jamaah.<prayer>`) and comes back when the jamaat
/// time is cleared. The today-only change and Friday's Jumu'ah time are
/// followed by the before-jamaat schedule itself.
class JamaahCoreReminders {
  JamaahCoreReminders({
    required this.reminders,
    required this.jamaah,
    required this.settings,
    required this.reschedule,
    required this.turnOff,
    Future<bool> Function()? jamaatApplies,
    Future<PrayerGender?> Function()? gender,
    Future<void> Function(ReminderRule rule)? switchOff,
  }) : jamaatApplies = jamaatApplies ?? _always,
       gender = gender ?? _noGender,
       switchOff =
           switchOff ??
           ((rule) => reminders.toggleReminderEnabled(rule.id, false));

  static Future<bool> _always() async => true;
  static Future<PrayerGender?> _noGender() async => null;

  final ReminderRepository reminders;
  final JamaahSettingsRepository jamaah;
  final SettingsRepository settings;

  /// Cancels what [before] scheduled and schedules [after].
  final Future<void> Function(ReminderRule before, ReminderRule after)
  reschedule;

  /// Turns a reminder rule off and cancels what it scheduled.
  final Future<void> Function(ReminderRule rule) turnOff;

  /// False for a woman (gender plan G3, 2026-11-17): jamaat times then do
  /// not move the core reminders, which keep their own time.
  final Future<bool> Function() jamaatApplies;

  /// "ভাই" / "বোন" (null: not answered). Picks the core reminders' own
  /// time: awal for a woman (reminder plan, 2026-11-18).
  final Future<PrayerGender?> Function() gender;

  /// Switches a reminder off and cancels what it scheduled, keeping it in
  /// the list so the user can switch it on again ([turnOff] removes it).
  final Future<void> Function(ReminderRule rule) switchOff;

  static const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const defaultLeadMinutes = 10;
  static const leadChoices = [5, 10, 15, 20, 30];

  static String savedScheduleKey(String prayer) =>
      'reminders.core_before_jamaah.$prayer';

  /// Minutes after the start of the time for a woman's core reminders
  /// (awal: early in the time). Maghrib: [coreMaghribOffsetMinutes] for
  /// everyone.
  static const awalOffsetMinutes = 10;

  /// Minutes after the start of the time for the other core reminders
  /// (Maghrib: [coreMaghribOffsetMinutes]).
  static const coreOffsetMinutes = 30;

  /// The core reminder's own schedule (no jamaat): Maghrib 5 minutes after
  /// the start for everyone; the others at awal (10) for a woman, 30 after
  /// for the rest. Dhuhr is no longer a fixed 1 pm (reminder plan,
  /// 2026-11-18).
  static ReminderScheduleSnapshot defaultScheduleFor(
    String prayer, {
    PrayerGender? gender,
  }) {
    final offset = prayer == 'maghrib'
        ? coreMaghribOffsetMinutes
        : gender == PrayerGender.female
        ? awalOffsetMinutes
        : coreOffsetMinutes;
    return ReminderScheduleSnapshot(
      scheduleType: 'after_prayer_start',
      prayerName: prayer,
      anchorPrayer: prayer,
      offsetMinutes: offset,
      anchorOffset: offset,
    );
  }

  /// A time the app gave [prayer]'s core reminder (now or before), not one
  /// the user chose: those follow ভাই/বোন, others are left alone. A clock
  /// time on Dhuhr counts at any minute: the user cannot pick a clock time
  /// for a prayer reminder, it only came from the old 1 pm default (user's
  /// decision, 2026-11-18), so the sister's excused days reach it too.
  static bool isAppDefault(String prayer, ReminderScheduleSnapshot schedule) {
    if (schedule.isFixedTime) return prayer == 'dhuhr';
    if (schedule.scheduleType != 'after_prayer_start') return false;
    if ((schedule.prayerName ?? schedule.anchorPrayer) != prayer) return false;
    final offset = schedule.offsetMinutes ?? schedule.anchorOffset;
    return offset == awalOffsetMinutes ||
        offset ==
            (prayer == 'maghrib'
                ? coreMaghribOffsetMinutes
                : coreOffsetMinutes) ||
        (prayer == 'maghrib' && offset == legacyCoreMaghribOffsetMinutes);
  }

  static bool _sameSchedule(
    ReminderScheduleSnapshot a,
    ReminderScheduleSnapshot b,
  ) =>
      a.scheduleType == b.scheduleType &&
      (a.prayerName ?? a.anchorPrayer) == (b.prayerName ?? b.anchorPrayer) &&
      (a.offsetMinutes ?? a.anchorOffset) ==
          (b.offsetMinutes ?? b.anchorOffset) &&
      // A clock time only counts for a clock-time schedule: a rule moved
      // off the old 1 pm keeps its stale fixed_time_minutes column.
      (!a.isFixedTime || a.fixedTimeMinutes == b.fixedTimeMinutes);

  Future<ReminderRule?> coreRuleFor(String prayer) async {
    final rules = await reminders.getRulesForTarget(
      targetType: ReminderTargetType.prayer,
      targetId: prayer,
    );
    for (final rule in rules) {
      if (rule.isCore && rule.deletedAt == null) return rule;
    }
    return null;
  }

  /// Puts [prayer]'s core reminder before the jamaat when a regular jamaat
  /// time is set, and back to its own time when not. True when it changed.
  ///
  /// The put-aside schedule also marks "already moved": if the user later
  /// gives the core reminder another time on the reminder page while the
  /// jamaat time stays, app starts leave that choice alone; only setting
  /// the jamaat time again ([userSetJamaah]) moves it before the jamaat.
  Future<bool> follow(String prayer, {bool userSetJamaah = false}) async {
    if (!prayers.contains(prayer)) return false;
    final core = await coreRuleFor(prayer);
    if (core == null) return false;
    final hasJamaah =
        await jamaatApplies() &&
        (await jamaah.getJamaahSettings()).getRegular(prayer) != null;
    final current = ReminderScheduleSnapshot.of(core);
    final saved = await settings.getSettingValue(savedScheduleKey(prayer));

    if (!hasJamaah && !current.isJamaah) {
      if (saved != null) {
        await settings.clearSettingValue(savedScheduleKey(prayer));
      }
      return false;
    }
    if (hasJamaah && !current.isJamaah) {
      if (saved != null && !userSetJamaah) return false;
      await settings.setSettingValue(
        savedScheduleKey(prayer),
        current.encode(),
      );
      final lead =
          await _takeOverSeparateReminder(prayer) ?? defaultLeadMinutes;
      return _apply(core, ReminderScheduleSnapshot.jamaah(prayer, lead));
    }
    if (!hasJamaah && current.isJamaah) {
      final before = ReminderScheduleSnapshot.decode(saved);
      await settings.clearSettingValue(savedScheduleKey(prayer));
      // Nothing put aside (set by hand to "before jamaat"): its default, so
      // the core reminder never goes silent for want of a jamaat time.
      return _apply(
        core,
        before != null && !before.isJamaah
            ? before
            : defaultScheduleFor(prayer, gender: await gender()),
      );
    }
    return false;
  }

  /// [follow] for all five prayers (app start: jamaat times set on an older
  /// version or on another phone). True when any reminder changed.
  Future<bool> followAll() async {
    var changed = false;
    for (final prayer in prayers) {
      try {
        changed = await follow(prayer) || changed;
      } catch (_) {
        // One prayer failing must not stop the others.
      }
    }
    return changed;
  }

  /// Gives every core prayer reminder that still has an app time (see
  /// [isAppDefault]) the time for the current ভাই/বোন: awal for a woman.
  /// Reminders before the jamaat and times the user chose stay. True when
  /// any changed.
  Future<bool> followGenderDefaults() async {
    final current = await gender();
    var changed = false;
    for (final prayer in prayers) {
      try {
        final core = await coreRuleFor(prayer);
        if (core == null) continue;
        final schedule = ReminderScheduleSnapshot.of(core);
        if (schedule.isJamaah || !isAppDefault(prayer, schedule)) continue;
        final target = defaultScheduleFor(prayer, gender: current);
        if (_sameSchedule(schedule, target)) continue;
        changed = await _apply(core, target) || changed;
      } catch (_) {
        // One prayer failing must not stop the others.
      }
    }
    return changed;
  }

  /// Synced setting: the 2026-11-18 defaults were applied once.
  static const defaultsV3Key = 'reminders.core_defaults_v3';

  /// The evening azkar's new time: 25 minutes after the start of Maghrib,
  /// 20 minutes after the Maghrib prayer reminder (+5; user's decision,
  /// 2026-11-18).
  static const eveningAzkarDefault = ReminderScheduleSnapshot(
    scheduleType: 'after_prayer_start',
    prayerName: 'maghrib',
    anchorPrayer: 'maghrib',
    offsetMinutes: 25,
    anchorOffset: 25,
  );

  /// Once per install (app start): the core prayer reminders follow
  /// ভাই/বোন ([followGenderDefaults]; Dhuhr leaves its fixed 1 pm), and
  /// the evening azkar moves from 30 to 25 minutes after Maghrib (20 after
  /// the Maghrib reminder), if it still has the old app time. True when any
  /// changed.
  Future<bool> applyDefaultsV3Once() async {
    if (await settings.getSettingValue(defaultsV3Key) == '1') return false;
    var changed = await followGenderDefaults();
    try {
      changed = await _moveEveningAzkar() || changed;
    } catch (_) {}
    await settings.setSettingValue(defaultsV3Key, '1');
    return changed;
  }

  Future<bool> _moveEveningAzkar() async {
    final rules = await reminders.getRulesForTarget(
      targetType: ReminderTargetType.custom,
      targetId: 'evening_azkar',
    );
    for (final rule in rules) {
      if (!rule.isCore || rule.deletedAt != null) continue;
      final schedule = ReminderScheduleSnapshot.of(rule);
      if (schedule.scheduleType == 'after_prayer_start' &&
          (schedule.prayerName ?? schedule.anchorPrayer) == 'maghrib' &&
          (schedule.offsetMinutes ?? schedule.anchorOffset) == 30) {
        return _apply(rule, eveningAzkarDefault);
      }
    }
    return false;
  }

  /// Turns off the separate before/after-jamaat reminders (Jumu'ah's too),
  /// without deleting them: "বোন" chosen (G3). The user can turn them on
  /// again. How many were turned off.
  Future<int> turnOffSeparateReminders() async {
    var count = 0;
    for (final target in [
      for (final prayer in prayers) '${prayer}_jamaah',
      'jumuah_jamaah',
    ]) {
      final rules = await reminders.getRulesForTarget(
        targetType: ReminderTargetType.prayer,
        targetId: target,
      );
      for (final rule in rules) {
        if (rule.isCore || !rule.isEnabled || rule.deletedAt != null) continue;
        if (rule.scheduleType != ReminderScheduleType.beforeJamaah.value &&
            rule.scheduleType != ReminderScheduleType.afterJamaah.value) {
          continue;
        }
        await switchOff(rule);
        count++;
      }
    }
    return count;
  }

  /// How many minutes before the jamaat [prayer]'s core reminder rings.
  Future<bool> setLead(String prayer, int minutes) async {
    final core = await coreRuleFor(prayer);
    if (core == null || !ReminderScheduleSnapshot.of(core).isJamaah) {
      return false;
    }
    return _apply(core, ReminderScheduleSnapshot.jamaah(prayer, minutes));
  }

  Future<bool> _apply(
    ReminderRule before,
    ReminderScheduleSnapshot schedule,
  ) async {
    final after = await reminders.replaceReminderSchedule(
      ruleId: before.id,
      schedule: schedule,
    );
    if (after == null) return false;
    await reschedule(before, after);
    return true;
  }

  /// A separate "before jamaat" reminder of [prayer] from the old jamaat
  /// panel: its minutes are kept, and it is turned off (the core reminder
  /// takes over, so it does not ring twice). For Dhuhr the Jumu'ah one goes
  /// too: Friday's Dhuhr core reminder follows the Jumu'ah jamaat.
  Future<int?> _takeOverSeparateReminder(String prayer) async {
    final rules = [
      for (final target in [
        '${prayer}_jamaah',
        if (prayer == 'dhuhr') 'jumuah_jamaah',
      ])
        ...await reminders.getRulesForTarget(
          targetType: ReminderTargetType.prayer,
          targetId: target,
        ),
    ];
    int? lead;
    for (final rule in rules) {
      if (rule.isCore || !rule.isEnabled || rule.deletedAt != null) continue;
      if (rule.scheduleType != ReminderScheduleType.beforeJamaah.value) {
        continue;
      }
      final minutes = rule.offsetMinutes ?? rule.anchorOffset;
      if (minutes != null && minutes > 0) lead ??= minutes;
      await turnOff(rule);
    }
    return lead;
  }
}

bool _isPrayerRelative(ReminderRule rule) =>
    rule.scheduleType != ReminderScheduleType.fixedTime.value &&
    rule.scheduleType != 'fixed_time';

final jamaahCoreRemindersProvider = Provider<JamaahCoreReminders>((ref) {
  final scheduler = ref.read(prayerNotificationSchedulerProvider);
  final service = ref.read(reminderNotificationServiceProvider);
  final repository = ref.read(reminderRepositoryProvider);

  Future<void> cancel(ReminderRule rule) async {
    if (_isPrayerRelative(rule)) {
      await scheduler.cancelPrayerRelativeRuleForDays(rule);
    } else {
      await service.cancelReminder(rule);
    }
  }

  return JamaahCoreReminders(
    reminders: repository,
    jamaah: ref.read(jamaahSettingsRepositoryProvider),
    settings: ref.read(settingsRepositoryProvider),
    jamaatApplies: () async =>
        prayerGenderFromValue(
          await ref
              .read(settingsRepositoryProvider)
              .getSettingValue(prayerGenderSettingKey),
        ) !=
        PrayerGender.female,
    gender: () async => prayerGenderFromValue(
      await ref
          .read(settingsRepositoryProvider)
          .getSettingValue(prayerGenderSettingKey),
    ),
    reschedule: (before, after) async {
      await cancel(before);
      if (_isPrayerRelative(after)) {
        final settings = await ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          await scheduler.scheduleRuleForDays(after, settings);
        }
      } else {
        await service.scheduleReminder(after);
      }
    },
    switchOff: (rule) async {
      await repository.toggleReminderEnabled(rule.id, false);
      await cancel(rule);
    },
    turnOff: (rule) async {
      await repository.disableReminderForTarget(
        targetType: ReminderTargetType.prayer,
        targetId: rule.targetId,
      );
      await cancel(rule);
    },
  );
});
