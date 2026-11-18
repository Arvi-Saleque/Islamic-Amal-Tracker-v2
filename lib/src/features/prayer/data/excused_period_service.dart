import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../reminders/data/jamaah_core_reminders.dart';
import '../../settings/data/settings_repository.dart';
import '../../widgets/services/home_widget_update_service.dart';
import '../domain/excused_period.dart';
import '../domain/prayer_gender.dart';
import '../presentation/widgets/prayer_day_excused.dart';
import 'prayer_notification_scheduler.dart';
import 'prayer_repository.dart';
import 'prayer_settings_repository.dart';

/// The first day of a sister's excused days, or null when the switch is off.
final prayerExcusedPeriodStartProvider = StreamProvider<DateTime?>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(prayerExcusedPeriodSettingKey)
      .map(parseExcusedPeriodStart);
});

final excusedPeriodServiceProvider = Provider<ExcusedPeriodService>(
  ExcusedPeriodService.new,
);

/// A sister's "ছাড়" switch on the profile (2026-11-18): while it is on the
/// five core prayer reminders do not ring, each day's prayers are marked
/// excused, and after [excusedPeriodDays] days it turns itself off.
class ExcusedPeriodService {
  ExcusedPeriodService(this._ref);

  final Ref _ref;

  SettingsRepository get _settings => _ref.read(settingsRepositoryProvider);

  Future<void> turnOn() async {
    final today = AppDateUtils.dateOnly(DateTime.now());
    await _settings.setSettingValue(
      prayerExcusedPeriodSettingKey,
      excusedPeriodDayValue(today),
    );
    await _try(syncDays);
    await _try(_rescheduleCoreReminders);
    await _try(_refreshWidgets);
  }

  /// Off by hand (or no longer "বোন"): today's prayers that the switch
  /// excused go back to "not marked"; earlier days stay excused.
  Future<void> turnOff() async {
    final wasOn =
        await _settings.getSettingValue(prayerExcusedPeriodSettingKey) != null;
    await _settings.clearSettingValue(prayerExcusedPeriodSettingKey);
    if (!wasOn) return;
    await _try(
      () => _setDayExcused(AppDateUtils.dateOnly(DateTime.now()), on: false),
    );
    await _try(_rescheduleCoreReminders);
    await _try(_refreshWidgets);
  }

  /// App start: marks every covered day up to today as excused (once per
  /// day), and turns the switch off when the days are over or she is no
  /// longer "বোন". True when anything changed.
  Future<bool> syncDays() async {
    final start = parseExcusedPeriodStart(
      await _settings.getSettingValue(prayerExcusedPeriodSettingKey),
    );
    if (start == null) return false;
    final gender = prayerGenderFromValue(
      await _settings.getSettingValue(prayerGenderSettingKey),
    );
    final today = AppDateUtils.dateOnly(DateTime.now());
    if (gender != PrayerGender.female ||
        today.isAfter(excusedPeriodLastDay(start))) {
      await _settings.clearSettingValue(prayerExcusedPeriodSettingKey);
      await _try(_rescheduleCoreReminders);
      return true;
    }
    var changed = false;
    for (
      var day = start;
      !day.isAfter(today);
      day = AppDateUtils.addCalendarDays(day, 1)
    ) {
      if (await _settings.getSettingValue(prayerDayExcusedSettingKey(day)) ==
          '1') {
        continue;
      }
      await _setDayExcused(day, on: true);
      changed = true;
    }
    if (changed) await _try(_refreshWidgets);
    return changed;
  }

  /// The prayer page's whole-day switch for [day], set or cleared.
  Future<void> _setDayExcused(DateTime day, {required bool on}) async {
    final flagKey = prayerDayExcusedSettingKey(day);
    if (!on && await _settings.getSettingValue(flagKey) != '1') return;
    final repository = _ref.read(prayerRepositoryProvider);
    if (on) await repository.ensurePrayerLogsForDate(day);
    final logs = await repository.getPrayerLogsForDate(day);
    for (final log in dayExcusedTargets(logs, on: on)) {
      if (log.isJumuah) {
        await repository.updateJumuahStatus(
          prayerLogId: log.id,
          status: on ? JumuahStatus.excused : JumuahStatus.notMarked,
        );
      } else {
        await repository.updateFardStatus(
          prayerLogId: log.id,
          fardStatus: on ? FardStatus.excused : FardStatus.notMarked,
        );
      }
    }
    if (on) {
      await _settings.setSettingValue(flagKey, '1');
    } else {
      await _settings.clearSettingValue(flagKey);
    }
  }

  /// The core prayer reminders scheduled for the coming days again: the
  /// scheduler skips the excused days ([isExcusedPeriodDay]).
  Future<void> _rescheduleCoreReminders() async {
    final link = _ref.read(jamaahCoreRemindersProvider);
    final scheduler = _ref.read(prayerNotificationSchedulerProvider);
    final settings = await _ref.read(prayerTimeSettingsProvider.future);
    for (final prayer in JamaahCoreReminders.prayers) {
      final rule = await link.coreRuleFor(prayer);
      if (rule == null ||
          rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        continue;
      }
      await scheduler.cancelPrayerRelativeRuleForDays(rule);
      if (settings.hasLocation && rule.isEnabled) {
        await scheduler.scheduleRuleForDays(rule, settings);
      }
    }
  }

  Future<void> _refreshWidgets() =>
      _ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh();

  static Future<void> _try(Future<Object?> Function() step) async {
    try {
      await step();
    } catch (_) {}
  }
}
