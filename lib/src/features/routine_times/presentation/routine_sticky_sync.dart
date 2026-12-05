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
import '../../../core/utils/app_time_formatter.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/day_plan.dart';
import '../../day_planner/domain/plan_block_time.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../reminders/data/routine_nudge_notifications.dart';
import '../../routines/presentation/models/routine_item_progress.dart';
import '../../routines/presentation/providers/routine_progress_provider.dart';
import '../../routines/presentation/widgets/routine_helpers.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import '../data/routine_nudges.dart';
import '../data/routine_sticky.dart';
import '../domain/routine_time.dart';
import '../routine_times_providers.dart';

/// The synced setting of the running notifications and routine support.
const routineStickySettingKey = 'routine_sticky';

/// Routine support (the user, 2026-12-05): one switch puts a running
/// notification on every routine time ([all], a time can still be turned
/// off in its ⋮ menu: [off]); without it, single times can be turned on
/// ([on], the 2026-12-04 per-time switch). [summary] = minute of the day of
/// the day's summary, null = none. [moves] = today's re-planned times.
class RoutineSupportSettings {
  const RoutineSupportSettings({
    this.all = false,
    this.on = const {},
    this.off = const {},
    this.summary = defaultSummary,
    this.movesDay,
    this.moves = const {},
  });

  /// 10 PM.
  static const defaultSummary = 22 * 60;

  final bool all;
  final Set<String> on;
  final Set<String> off;
  final int? summary;
  final String? movesDay;
  final Map<String, (DateTime, DateTime)> moves;

  bool runs(String key) => all ? !off.contains(key) : on.contains(key);

  /// Today's moves (older ones are dropped).
  Map<String, (DateTime, DateTime)> movesOn(DateTime today) =>
      movesDay == routineDayKey(today) ? moves : const {};

  static RoutineSupportSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) return const RoutineSupportSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const RoutineSupportSettings();
      Set<String> keys(Object? list) => {
        for (final key in list is List ? list : const [])
          if (key is String) key,
      };
      final moves = <String, (DateTime, DateTime)>{};
      final rawMoves = json['moves'];
      if (rawMoves is Map) {
        for (final MapEntry(:key, :value) in rawMoves.entries) {
          if (key is String && value is List && value.length == 2) {
            final [from, to] = value;
            if (from is int && to is int) {
              moves[key] = (
                DateTime.fromMillisecondsSinceEpoch(from),
                DateTime.fromMillisecondsSinceEpoch(to),
              );
            }
          }
        }
      }
      return RoutineSupportSettings(
        all: json['all'] == true,
        on: keys(json['on']),
        off: keys(json['off']),
        summary: json.containsKey('summary')
            ? (json['summary'] as num?)?.toInt()
            : defaultSummary,
        movesDay: json['movesDay'] as String?,
        moves: moves,
      );
    } catch (_) {
      return const RoutineSupportSettings();
    }
  }

  String encode() => jsonEncode({
    'all': all,
    'on': on.toList()..sort(),
    'off': off.toList()..sort(),
    'summary': summary,
    if (movesDay != null) 'movesDay': movesDay,
    if (moves.isNotEmpty)
      'moves': {
        for (final MapEntry(:key, value: (from, to)) in moves.entries)
          key: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      },
  });

  RoutineSupportSettings copyWith({
    bool? all,
    Set<String>? on,
    Set<String>? off,
    int? Function()? summary,
    String? movesDay,
    Map<String, (DateTime, DateTime)>? moves,
  }) => RoutineSupportSettings(
    all: all ?? this.all,
    on: on ?? this.on,
    off: off ?? this.off,
    summary: summary != null ? summary() : this.summary,
    movesDay: movesDay ?? this.movesDay,
    moves: moves ?? this.moves,
  );
}

final routineSupportProvider = StreamProvider<RoutineSupportSettings>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(routineStickySettingKey)
      .map(RoutineSupportSettings.decode);
});

Future<RoutineSupportSettings> _current(WidgetRef ref) async =>
    ref.read(routineSupportProvider).value ??
    RoutineSupportSettings.decode(
      await ref
          .read(settingsRepositoryProvider)
          .getSettingValue(routineStickySettingKey),
    );

Future<void> _save(WidgetRef ref, RoutineSupportSettings settings) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(routineStickySettingKey, settings.encode());

Future<void> _askPermission(WidgetRef ref) => ref
    .read(reminderNotificationServiceProvider)
    .requestNotificationPermission();

/// Turns the running notification of one time on or off (asks for the
/// notification permission when turning on).
Future<void> toggleRoutineStickyFor(WidgetRef ref, RoutineTimeKey key) async {
  final current = await _current(ref);
  final turningOn = !current.runs(key.value);
  if (turningOn) await _askPermission(ref);
  final RoutineSupportSettings next;
  if (current.all) {
    final off = {...current.off};
    if (!off.remove(key.value)) off.add(key.value);
    next = current.copyWith(off: off);
  } else {
    final on = {...current.on};
    if (!on.remove(key.value)) on.add(key.value);
    next = current.copyWith(on: on);
  }
  await _save(ref, next);
}

/// The routine support switch.
Future<void> setRoutineSupportOn(WidgetRef ref, bool all) async {
  if (all) await _askPermission(ref);
  await _save(ref, (await _current(ref)).copyWith(all: all));
}

/// The day's summary time (null = no summary).
Future<void> setRoutineSupportSummary(WidgetRef ref, int? minute) async =>
    _save(ref, (await _current(ref)).copyWith(summary: () => minute));

/// Puts times somewhere else today (keeps today's other moves).
Future<void> moveRoutineTimesToday(
  WidgetRef ref,
  DateTime today,
  Map<String, (DateTime, DateTime)> moves,
) async {
  final current = await _current(ref);
  await _save(
    ref,
    current.copyWith(
      movesDay: routineDayKey(today),
      moves: {...current.movesOn(today), ...moves},
    ),
  );
}

class _Texts implements RoutineStickyTexts {
  const _Texts(this.l10n);

  final AppLocalizations l10n;

  @override
  String title(String time, DateTime start, DateTime end) {
    String clock(DateTime t) =>
        plannerClock(t.hour * 60 + t.minute, l10n.localeName);
    return l10n.routineStickyTitle(time, '${clock(start)}–${clock(end)}');
  }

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

/// What "Done ✓" writes for the items of a time: a tick for an amal or
/// habit, the rest of the count for a dhikr; null when an item needs the
/// app (reading, reflection) or there is nothing to mark.
List<RoutineDoneEvent>? routineDoneEvents(
  RoutineTimeKey key,
  List<RoutineItemProgress> items, {
  required bool today,
  String? ownBlockId,
}) {
  if (items.isEmpty) {
    return ownBlockId == null ? null : [RoutineDoneEvent.ownTime(ownBlockId)];
  }
  final events = <RoutineDoneEvent>[];
  for (final p in items) {
    if (today && p.isComplete) continue;
    switch (p.item.section) {
      case 'daily_amal' || 'habit':
        events.add(RoutineDoneEvent.amal(p.item.id));
      case 'dhikr':
        final perTime = getSessionTargetForSlot(p.item, key)?.round();
        final target =
            perTime ??
            p.targetCount?.round() ??
            p.item.targetValue?.round() ??
            0;
        final done = !today
            ? 0
            : perTime != null
            ? (p.sessionCounts?[key.value] ?? 0)
            : (p.completedCount?.round() ?? 0);
        final left = target - done;
        if (left > 0) {
          events.add(RoutineDoneEvent.dhikr(p.item.id, left, key.value));
        }
      default:
        return null;
    }
  }
  return events.isEmpty ? null : events;
}

class RoutineSupportPlan {
  const RoutineSupportPlan({
    required this.windows,
    required this.count,
    required this.summaryAt,
  });

  final List<RoutineStickyWindow> windows;

  /// Today's numbers for the summary: done of all the times that run.
  final ({int done, int total}) count;
  final DateTime? summaryAt;

  static const empty = RoutineSupportPlan(
    windows: [],
    count: (done: 0, total: 0),
    summaryAt: null,
  );
}

/// The running windows to hand to the phone (empty when none is on).
final routineStickyPlanProvider = FutureProvider<RoutineSupportPlan>((
  ref,
) async {
  final settings = await ref.watch(routineSupportProvider.future);
  if (!settings.all && settings.on.isEmpty) return RoutineSupportPlan.empty;
  ref.watch(localeControllerProvider);
  // Sets the device time zone that `tz.local` stands for.
  await ref.read(reminderNotificationServiceProvider).initialize();
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final today = ref.watch(todayDateProvider);
  final times = await ref.watch(visibleRoutineTimesProvider.future);
  final items = await ref.watch(routineItemsByTimeProvider.future);
  final progress = ref.watch(routineProgressProvider).value;
  final statuses = ref.watch(plannerStatusesProvider(today)).value ?? const {};
  final skips = await readRoutineNudgeSkips();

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

  BlockDayState? statusOf(RoutineTime time) => switch (time.blockId) {
    final id? when time.isCustom =>
      statuses[DayPlannerRepository.statusKey(id, today)],
    _ => null,
  };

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
        if (statusOf(time) != null) time.key,
    },
    skippedToday: {
      for (final time in times)
        if (skips.contains('${routineDayKey(today)}|${time.key.value}'))
          time.key,
    },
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
  final on = {
    for (final time in times)
      if (settings.runs(time.key.value)) time.key,
  };
  final byKey = {for (final time in times) time.key: time};
  final windows = planRoutineSticky(
    input,
    today: today,
    on: on,
    texts: _Texts(l10n),
    moves: {
      for (final MapEntry(:key, :value) in settings.movesOn(today).entries)
        ?RoutineTimeKey.tryParse(key): value,
    },
    done: (key, isToday) => routineDoneEvents(
      key,
      isToday
          ? (progress?[key]?.items ?? const [])
          : [
              for (final item in items[key] ?? const [])
                RoutineItemProgress(item: item, progress: 0, isComplete: false),
            ],
      today: isToday,
      ownBlockId: byKey[key]?.isCustom == true ? byKey[key]?.blockId : null,
    ),
  );

  var done = 0, total = 0;
  for (final time in times) {
    if (!on.contains(time.key) || !time.repeat.occursOn(today)) continue;
    total++;
    final state = statusOf(time);
    final summary = progress?[time.key];
    if (state == BlockDayState.done ||
        state == BlockDayState.partial ||
        (summary != null &&
            summary.items.isNotEmpty &&
            summary.items.every((p) => p.isComplete))) {
      done++;
    }
  }
  final summary = settings.all ? settings.summary : null;
  return RoutineSupportPlan(
    windows: windows,
    count: (done: done, total: total),
    summaryAt: summary == null ? null : input.instantOf(today, summary),
  );
});

/// Today's missed routine times, for the routine page's card.
final routineMissedProvider = Provider<List<RoutineStickyWindow>>((ref) {
  final plan = ref.watch(routineStickyPlanProvider).value;
  if (plan == null) return const [];
  return missedRoutineWindows(
    plan.windows,
    today: ref.watch(todayDateProvider),
    now: DateTime.now(),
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
          'windows': encodeRoutineStickyWindows(plan.windows),
          'channelName': l10n.routineStickyChannel,
          'channelDescription': l10n.routineStickyChannelDescription,
          'support': jsonEncode({
            'doneToday': plan.count.done,
            'totalToday': plan.count.total,
            'summaryAt': plan.summaryAt?.millisecondsSinceEpoch,
            'labels': {
              'done': l10n.routineSupportDone,
              'missed': l10n.routineSupportMissedTitle('{n}'),
              'replan': l10n.routineSupportReplan,
              'skipAll': l10n.routineSupportSkipAll,
              'summary': l10n.routineSupportSummaryTitle('{d}', '{t}'),
              'allDone': l10n.routineSupportSummaryAllDone,
              'later': l10n.routineSupportLater,
              'digits': AppTimeFormatter.localizeDigits(
                '0123456789',
                l10n.localeName,
              ),
            },
          }),
        });
      } catch (error) {
        debugPrint('Routine sticky sync failed: $error');
      }
    }());
  }, fireImmediately: true);
});
