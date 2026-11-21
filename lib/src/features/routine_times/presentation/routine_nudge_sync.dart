import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/database_provider.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/block_reminders.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../reminders/data/routine_nudge_notifications.dart';
import '../../routines/presentation/providers/routine_progress_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import '../data/routine_nudges.dart';
import '../routine_times_providers.dart';

/// The synced setting of automatic routine reminders.
const routineNudgeSettingKey = 'routine_nudges';

class RoutineNudgeSettings {
  const RoutineNudgeSettings({this.on = false, this.off = const {}});

  /// Off until the user turns it on (user's choice, 2026-11-01).
  final bool on;

  /// Time keys turned off one by one.
  final Set<String> off;

  static RoutineNudgeSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const RoutineNudgeSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const RoutineNudgeSettings();
      return RoutineNudgeSettings(
        on: json['on'] == true,
        off: {
          for (final key in json['off'] is List ? json['off'] as List : [])
            if (key is String) key,
        },
      );
    } catch (_) {
      return const RoutineNudgeSettings();
    }
  }

  String encode() => jsonEncode({'on': on, 'off': off.toList()..sort()});

  RoutineNudgeSettings copyWith({bool? on, Set<String>? off}) =>
      RoutineNudgeSettings(on: on ?? this.on, off: off ?? this.off);
}

final routineNudgeSettingsProvider = StreamProvider<RoutineNudgeSettings>((
  ref,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(routineNudgeSettingKey)
      .map(RoutineNudgeSettings.decode);
});

Future<void> saveRoutineNudgeSettings(
  WidgetRef ref,
  RoutineNudgeSettings settings,
) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(routineNudgeSettingKey, settings.encode());

/// Turns the automatic reminders on or off (asks for the notification
/// permission when turning on).
Future<void> setRoutineNudgesOn(WidgetRef ref, bool on) async {
  if (on) {
    await ref
        .read(reminderNotificationServiceProvider)
        .requestNotificationPermission();
  }
  final current =
      ref.read(routineNudgeSettingsProvider).value ??
      const RoutineNudgeSettings();
  await saveRoutineNudgeSettings(ref, current.copyWith(on: on));
}

/// Turns the automatic reminder of one time off or back on.
Future<void> toggleRoutineNudgeFor(WidgetRef ref, RoutineTimeKey key) {
  final current =
      ref.read(routineNudgeSettingsProvider).value ??
      const RoutineNudgeSettings();
  final off = {...current.off};
  if (!off.remove(key.value)) off.add(key.value);
  return saveRoutineNudgeSettings(ref, current.copyWith(off: off));
}

const _cardHiddenKey = 'routine_nudge_card_hidden';

/// Whether the "turn on reminders?" card was put away on this phone.
final routineNudgeCardHiddenProvider =
    NotifierProvider<RoutineNudgeCardHidden, bool>(RoutineNudgeCardHidden.new);

class RoutineNudgeCardHidden extends Notifier<bool> {
  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_cardHiddenKey) ?? false) state = true;
    } catch (_) {}
  }

  Future<void> hide() async {
    state = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cardHiddenKey, true);
    } catch (_) {}
  }
}

class _Texts implements RoutineNudgeTexts {
  const _Texts(this.l10n);

  final AppLocalizations l10n;

  String _n(int value) => l10n.localeName.startsWith('bn')
      ? value.toString().replaceAllMapped(
          RegExp('[0-9]'),
          (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)],
        )
      : '$value';

  @override
  String startTitle(String time, int minutes) =>
      l10n.routineNudgeStartTitle(time, _n(minutes));

  @override
  String endTitle(String time, int minutes) =>
      l10n.routineNudgeEndTitle(time, _n(minutes));

  @override
  String itemsBody(List<String> items) {
    const shown = 4;
    final head = items.take(shown).join(' · ');
    return items.length <= shown
        ? head
        : '$head · ${l10n.routineNudgeMore(_n(items.length - shown))}';
  }

  @override
  String emptyStartBody(String time) => l10n.routineNudgeEmptyStart(time);
}

String _itemTitle(AppLocalizations l10n, String section, String title) =>
    switch (section) {
      'daily_amal' => DailyAmalL10nHelper.localizeItemTitleWithL10n(
        l10n,
        title,
      ),
      'dhikr' => DhikrL10nHelper.localizeItemTitleWithL10n(l10n, title),
      'reading' => ReadingL10nHelper.localizeItemTitleWithL10n(l10n, title),
      'habit' => DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, title),
      _ => title,
    };

/// The nudges to schedule now (empty when turned off).
final routineNudgePlanProvider = FutureProvider<List<RoutineNudge>>((
  ref,
) async {
  final settings = await ref.watch(routineNudgeSettingsProvider.future);
  if (!settings.on) return const [];
  ref.watch(localeControllerProvider);
  // Sets the device time zone that `tz.local` stands for.
  await ref.read(reminderNotificationServiceProvider).initialize();
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final today = ref.watch(todayDateProvider);
  final times = await ref.watch(visibleRoutineTimesProvider.future);
  final items = await ref.watch(routineItemsByTimeProvider.future);
  final progress = ref.watch(routineProgressProvider).value;
  final statuses = ref.watch(plannerStatusesProvider(today)).value ?? const {};
  final reminderIds = {
    for (final time in times) blockReminderTargetId(time.toEditableRule()),
  }.toList()..sort();
  final withReminder =
      ref.watch(blocksWithReminderProvider(reminderIds.join(','))).value ??
      const <String>{};
  final skips = await readRoutineNudgeSkips();

  final days = [
    for (var i = 0; i <= routineNudgeDays; i++)
      DateTime(today.year, today.month, today.day + i),
  ];
  final prayerDays = {
    for (final day in days)
      day: await ref.watch(plannerPrayerDayProvider(day).future),
  };
  final timezone = prayerDays[today]?.timezone ?? '';
  final location = timezone.trim().isEmpty
      ? tz.local
      : resolvePrayerTimeLocation(timezone);

  String dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  final input = RoutineNudgeInput(
    now: DateTime.now(),
    times: times,
    names: {for (final time in times) time.key: routineTimeName(l10n, time)},
    itemTitles: {
      for (final entry in items.entries)
        entry.key: [
          for (final item in entry.value)
            _itemTitle(l10n, item.section, item.title),
        ],
    },
    pendingToday: {
      if (progress != null)
        for (final entry in progress.entries)
          entry.key: [
            for (final p in entry.value.items)
              if (!p.isComplete) _itemTitle(l10n, p.item.section, p.item.title),
          ],
    },
    markedToday: {
      for (final time in times)
        if (time.blockId case final id?
            when time.isCustom &&
                statuses.containsKey(DayPlannerRepository.statusKey(id, today)))
          time.key,
    },
    skippedToday: {
      for (final time in times)
        if (skips.contains('${dayKey(today)}|${time.key.value}')) time.key,
    },
    withOwnReminder: {
      for (final time in times)
        if (withReminder.contains(blockReminderTargetId(time.toEditableRule())))
          time.key,
    },
    turnedOff: {
      for (final time in times)
        if (settings.off.contains(time.key.value)) time.key,
    },
    prayersOf: (day) =>
        prayerDays[DateTime(day.year, day.month, day.day)]?.minutes ??
        PrayerMinutes.fallback,
    instantOf: (day, minute) => tz.TZDateTime(
      location,
      day.year,
      day.month,
      day.day,
    ).add(Duration(minutes: minute)),
  );
  return planRoutineNudges(input, today: today, texts: _Texts(l10n));
});

/// Keeps this phone's scheduled nudges equal to the plan (watched by the
/// app root once onboarding is done).
final routineNudgeSyncProvider = Provider<void>((ref) {
  var running = false;
  List<RoutineNudge>? waiting;

  Future<void> apply(List<RoutineNudge> plan) async {
    if (running) {
      waiting = plan;
      return;
    }
    running = true;
    try {
      var next = plan;
      while (true) {
        final service = ref.read(reminderNotificationServiceProvider);
        await service.initialize();
        final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
        final channel = ReminderNotificationChannelLabels.fromL10n(l10n);
        await replaceRoutineNudges(
          plugin: service.plugin,
          nudges: next,
          labels: RoutineNudgeLabels(
            snooze: l10n.routineNudgeSnooze,
            skip: l10n.routineNudgeSkip,
            channelName: channel.gentleName,
            channelDescription: channel.gentleDescription,
          ),
          exactAllowed: await service.checkExactAlarmPermission(),
          schedule: service.schedulePluginNotification,
        );
        final again = waiting;
        if (again == null) break;
        waiting = null;
        next = again;
      }
    } catch (error) {
      debugPrint('Routine nudge sync failed: $error');
    } finally {
      running = false;
    }
  }

  ref.listen(routineNudgePlanProvider, (_, next) {
    final plan = next.value;
    if (plan != null && !next.isLoading) unawaited(apply(plan));
  }, fireImmediately: true);
});
