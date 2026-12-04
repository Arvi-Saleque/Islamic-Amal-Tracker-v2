import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/database_provider.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/platform/app_platform.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../routines/presentation/providers/routine_progress_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import '../data/routine_nudges.dart';
import '../data/routine_sticky.dart';
import '../routine_times_providers.dart';

/// The synced setting: the routine times whose running notification is on
/// (none by default, the user's choice).
const routineStickySettingKey = 'routine_sticky';

Set<String> decodeRoutineStickyOn(String? raw) {
  if (raw == null || raw.isEmpty) return const {};
  try {
    final json = jsonDecode(raw);
    if (json is! Map || json['on'] is! List) return const {};
    return {
      for (final key in json['on'] as List)
        if (key is String) key,
    };
  } catch (_) {
    return const {};
  }
}

final routineStickyOnProvider = StreamProvider<Set<String>>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(routineStickySettingKey)
      .map(decodeRoutineStickyOn);
});

/// Turns the running notification of one time on or off (asks for the
/// notification permission when turning on).
Future<void> toggleRoutineStickyFor(WidgetRef ref, RoutineTimeKey key) async {
  final current = {...?ref.read(routineStickyOnProvider).value};
  if (!current.remove(key.value)) {
    current.add(key.value);
    await ref
        .read(reminderNotificationServiceProvider)
        .requestNotificationPermission();
  }
  await ref
      .read(settingsRepositoryProvider)
      .setSettingValue(
        routineStickySettingKey,
        jsonEncode({'on': current.toList()..sort()}),
      );
}

class _Texts implements RoutineStickyTexts {
  const _Texts(this.l10n);

  final AppLocalizations l10n;

  @override
  String title(String time) => l10n.routineStickyTitle(time);

  @override
  String left(List<String> items) {
    const shown = 4;
    final head = items.take(shown).join(' · ');
    final count = l10n.routineStickyLeft(items.length);
    return '$count: $head${items.length > shown ? ' …' : ''}';
  }

  @override
  String empty() => l10n.routineStickyEmpty;
}

String _itemTitle(AppLocalizations l10n, String section, String title) =>
    switch (section) {
      'daily_amal' ||
      'habit' => DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, title),
      'dhikr' => DhikrL10nHelper.localizeItemTitleWithL10n(l10n, title),
      'reading' => ReadingL10nHelper.localizeItemTitleWithL10n(l10n, title),
      _ => title,
    };

/// The running windows to hand to the phone (empty when none is on).
final routineStickyPlanProvider = FutureProvider<List<RoutineStickyWindow>>((
  ref,
) async {
  final on = await ref.watch(routineStickyOnProvider.future);
  if (on.isEmpty) return const [];
  ref.watch(localeControllerProvider);
  // Sets the device time zone that `tz.local` stands for.
  await ref.read(reminderNotificationServiceProvider).initialize();
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final today = ref.watch(todayDateProvider);
  final times = await ref.watch(visibleRoutineTimesProvider.future);
  final items = await ref.watch(routineItemsByTimeProvider.future);
  final progress = ref.watch(routineProgressProvider).value;
  final statuses = ref.watch(plannerStatusesProvider(today)).value ?? const {};

  final days = [
    for (var i = 0; i <= routineStickyDays; i++)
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
    skippedToday: const {},
    withOwnReminder: const {},
    turnedOff: const {},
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
  return planRoutineSticky(
    input,
    today: today,
    on: {for (final key in on) ?RoutineTimeKey.tryParse(key)},
    texts: _Texts(l10n),
  );
});

/// Keeps the phone's running-notification plan equal to [routineStickyPlanProvider]
/// (watched by the app root once onboarding is done; Android only).
final routineStickySyncProvider = Provider<void>((ref) {
  if (!hasAndroidNativeFeatures) return;
  const channel = MethodChannel('iam/native_alarm');
  ref.listen(routineStickyPlanProvider, (_, next) {
    final plan = next.value;
    if (plan == null || next.isLoading) return;
    unawaited(() async {
      try {
        final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
        await channel.invokeMethod<bool>('setRoutineSticky', {
          'windows': encodeRoutineStickyWindows(plan),
          'channelName': l10n.routineStickyChannel,
          'channelDescription': l10n.routineStickyChannelDescription,
        });
      } catch (error) {
        debugPrint('Routine sticky sync failed: $error');
      }
    }());
  }, fireImmediately: true);
});
