import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_data_contract.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/day_plan.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../dua/utils/dua_item_title.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/presentation/widgets/prayer_day_excused.dart';
import '../../prayer/presentation/widgets/prayer_helpers.dart';
import '../../routine_times/data/routine_times_repository.dart';
import '../../routine_times/domain/routine_time.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/dhikr/widgets/dhikr_helpers.dart';
import '../models/routine_widget_snapshot.dart';
import '../../prayer/domain/prayer_gender.dart';

final routineWidgetSnapshotServiceProvider =
    Provider<RoutineWidgetSnapshotService>(
      (ref) => RoutineWidgetSnapshotService(ref),
    );

/// Writes the "আজকের রুটিন" widget's snapshot (W4); the native widget comes
/// in W5. Runs with the other widget snapshots
/// (`HomeWidgetUpdateService.syncAndRefresh`).
class RoutineWidgetSnapshotService {
  RoutineWidgetSnapshotService(this._ref);

  static const snapshotKey = HomeWidgetDataContract.routineSnapshotKey;
  static const androidWidgetQualifiedName =
      HomeWidgetDataContract.routineAndroidWidgetQualifiedName;

  final Ref _ref;

  Future<void> refreshSnapshot() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final database = _ref.read(appDatabaseProvider);
    final l10n = await loadBackgroundL10n(database);
    final localeCode = l10n.localeName.isEmpty ? 'en' : l10n.localeName;
    final tokens = AppTheme.tokensForPreset(_ref.read(themeControllerProvider));
    final today = AppDateUtils.dateOnly(DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    RoutineWidgetSnapshot snapshot;
    try {
      await _ref.read(databaseSeedProvider.future);
      final view = await _ref.read(routineDayViewProvider(today).future);
      final tracker = _ref.read(trackerRepositoryProvider);
      final itemsByTime = await _ref
          .read(routineTimesRepositoryProvider)
          .watchItemsByTime()
          .first;
      snapshot = buildRoutineWidgetSnapshot(
        snapshotDateIso: _dateIso(today),
        localeCode: localeCode,
        l10n: l10n,
        tokens: tokens,
        plan: view.plan,
        timesByRuleId: view.timesByRuleId,
        itemsByTime: itemsByTime,
        titleOverrides: await duaAwareItemTitles(database, [
          for (final list in itemsByTime.values) ...list,
        ], bangla: localeCode == 'bn'),
        // Habits' ticks too (they show as amal rows).
        amalLogs: await tracker.watchRoutineTickLogsForDate(today).first,
        dhikrLogs: await tracker.watchDhikrLogsForDate(today).first,
        // A time carried over past midnight belongs to the day before
        // (routine review #7).
        previousDateIso: _dateIso(yesterday),
        previousAmalLogs: await tracker
            .watchRoutineTickLogsForDate(yesterday)
            .first,
        previousDhikrLogs: await tracker.watchDhikrLogsForDate(yesterday).first,
        prayerLogs: await _ref
            .read(prayerRepositoryProvider)
            .watchPrayerLogsForDate(today)
            .first,
        statuses: await _ref.read(dayPlannerRepositoryProvider).watchStatuses([
          yesterday,
          today,
        ]).first,
      );
    } catch (_) {
      snapshot = buildRoutineWidgetSnapshot(
        snapshotDateIso: _dateIso(today),
        localeCode: localeCode,
        l10n: l10n,
        tokens: tokens,
        plan: DayPlan(day: today, prayers: const [], blocks: const []),
        timesByRuleId: const {},
        itemsByTime: const {},
        amalLogs: const [],
        dhikrLogs: const [],
        prayerLogs: const [],
        statuses: const {},
      );
    }
    await HomeWidget.saveWidgetData<String>(
      snapshotKey,
      jsonEncode(snapshot.toJson()),
    );
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: androidWidgetQualifiedName,
      );
    } catch (_) {
      // No such widget on this build yet (W5) or none placed.
    }
  }
}

/// Today's routine in time order: prayers and routine times by start (a
/// prayer first at the same minute), each time followed by its amal and
/// dhikr items. Reading and reflection items are left out (the user wanted
/// only the main things on the widget).
RoutineWidgetSnapshot buildRoutineWidgetSnapshot({
  required String snapshotDateIso,
  required String localeCode,
  required AppLocalizations l10n,
  required AppThemeTokens tokens,
  required DayPlan plan,
  required Map<String, RoutineTime> timesByRuleId,
  required Map<RoutineTimeKey, List<TrackerItem>> itemsByTime,
  required List<DailyAmalLog> amalLogs,
  required List<DhikrLog> dhikrLogs,
  required List<PrayerLog> prayerLogs,
  required Map<String, BlockDayState> statuses,

  /// Item id to the title to show instead (a dua's name in the app's
  /// language, `duaAwareItemTitles`).
  Map<String, String> titleOverrides = const {},

  /// The day before (yyyy-MM-dd) and its logs: the items of a time carried
  /// over past midnight show and mark that day (routine review #7). They
  /// are not part of today's progress.
  String previousDateIso = '',
  List<DailyAmalLog> previousAmalLogs = const [],
  List<DhikrLog> previousDhikrLogs = const [],
}) {
  String digits(String text) => _localizeDigits(text, localeCode);
  String clock(int minute) => plannerClock(minute, localeCode);

  Set<String> doneIds(List<DailyAmalLog> logs) => {
    for (final log in logs)
      if (log.isCompleted) log.trackerItemId,
  };
  final amalDone = doneIds(amalLogs);
  final dhikrById = {for (final log in dhikrLogs) log.trackerItemId: log};
  final previousAmalDone = doneIds(previousAmalLogs);
  final previousDhikrById = {
    for (final log in previousDhikrLogs) log.trackerItemId: log,
  };

  final entries = <_Entry>[];
  var countable = 0;
  var done = 0;
  final countedItems = <String>{};

  for (final spot in plan.prayers) {
    final log = _logFor(prayerLogs, spot.prayer);
    final (state, label) = _prayerState(l10n, log);
    if (state != RoutineWidgetRowState.excused) {
      countable++;
      if (state == RoutineWidgetRowState.done ||
          state == RoutineWidgetRowState.kaza) {
        done++;
      }
    }
    entries.add(
      _Entry(spot.span.start, 0, [
        RoutineWidgetRow(
          kind: RoutineWidgetRowKind.prayer,
          id: spot.prayer,
          title: _prayerName(l10n, spot.prayer),
          start: spot.span.start,
          end: spot.span.end,
          timeLabel: clock(spot.span.start),
          state: state,
          stateLabel: label,
        ),
      ]),
    );
  }

  for (final block in plan.blocks) {
    final time = timesByRuleId[block.rule.id];
    final items = [
      for (final item
          in time == null
              ? const <TrackerItem>[]
              : itemsByTime[time.key] ?? const <TrackerItem>[])
        if (item.section == TrackerSection.dailyAmal.value ||
            item.section == TrackerSection.habit.value ||
            item.section == TrackerSection.dhikr.value)
          item,
    ];
    final rows = <RoutineWidgetRow>[];
    var itemsDone = 0;
    final carried = block.carriedOver;
    for (final item in items) {
      // A habit ticks like an amal.
      final isAmal = item.section != TrackerSection.dhikr.value;
      final log = (carried ? previousDhikrById : dhikrById)[item.id];
      // A dhikr with its own target in this time counts the time's count
      // to it, as the routine page does (routine review #9).
      final slotTarget = isAmal || time == null
          ? 0
          : dhikrRoutineSlotTarget(item, time.key);
      final slotOwn = slotTarget > 0;
      final count = isAmal
          ? 0
          : slotOwn
          ? DhikrLogCounts.of(log).sessionCounts[time!.key.value] ?? 0
          : (log?.completedCount ?? 0);
      final target = isAmal
          ? 0
          : slotOwn
          ? slotTarget
          : dhikrTargetFor(item, log);
      final complete = isAmal
          ? (carried ? previousAmalDone : amalDone).contains(item.id)
          : (target > 0 && count >= target);
      if (complete) itemsDone++;
      final countKey = slotOwn ? '${item.id}@${time!.key.value}' : item.id;
      if (!carried && countedItems.add(countKey)) {
        countable++;
        if (complete) done++;
      }
      rows.add(
        RoutineWidgetRow(
          kind: isAmal ? RoutineWidgetRowKind.amal : RoutineWidgetRowKind.dhikr,
          id: item.id,
          title: isAmal
              ? DailyAmalL10nHelper.localizeItemTitleWithL10n(
                  l10n,
                  titleOverrides[item.id] ?? item.title,
                )
              : DhikrL10nHelper.localizeItemTitleWithL10n(l10n, item.title),
          start: block.span.start,
          end: block.span.end,
          timeLabel: '',
          state: complete
              ? RoutineWidgetRowState.done
              : RoutineWidgetRowState.open,
          stateLabel: '',
          count: count,
          target: target,
          countLabel: isAmal
              ? ''
              : digits(target > 0 ? '$count/$target' : '$count'),
          slot: time?.key.value ?? '',
          slotOwn: slotOwn,
          dateIso: carried ? previousDateIso : '',
        ),
      );
    }

    final String state;
    final String stateLabel;
    final String countLabel;
    if (items.isNotEmpty) {
      state = itemsDone == items.length
          ? RoutineWidgetRowState.done
          : itemsDone > 0
          ? RoutineWidgetRowState.partial
          : RoutineWidgetRowState.open;
      stateLabel = '';
      countLabel = digits('$itemsDone/${items.length}');
    } else {
      final mark =
          statuses[DayPlannerRepository.statusKey(
            block.rule.id,
            block.statusDay,
          )];
      (state, stateLabel) = switch (mark) {
        BlockDayState.done => (
          RoutineWidgetRowState.done,
          l10n.plannerStatusDone,
        ),
        BlockDayState.partial => (
          RoutineWidgetRowState.partial,
          l10n.plannerStatusPartial,
        ),
        BlockDayState.skipped => (
          RoutineWidgetRowState.skipped,
          l10n.plannerStatusSkipped,
        ),
        null => (RoutineWidgetRowState.open, ''),
      };
      countLabel = '';
    }
    entries.add(
      _Entry(block.span.start, 1, [
        RoutineWidgetRow(
          kind: RoutineWidgetRowKind.time,
          id: block.rule.id,
          title: routineBlockTitle(l10n, block.rule),
          start: block.span.start,
          end: block.span.end,
          timeLabel: clock(block.span.start),
          state: state,
          stateLabel: stateLabel,
          countLabel: countLabel,
        ),
        ...rows,
      ]),
    );
  }

  entries.sort((a, b) {
    final byStart = a.start.compareTo(b.start);
    return byStart != 0 ? byStart : a.rank.compareTo(b.rank);
  });
  final percent = countable == 0 ? 0 : (done * 100 / countable).round();

  return RoutineWidgetSnapshot(
    snapshotDateIso: snapshotDateIso,
    localeCode: localeCode,
    title: l10n.routineWidgetTitle,
    nowLabel: l10n.routineWidgetNow,
    emptyTitle: l10n.routineWidgetEmpty,
    progressPercent: percent,
    progressLabel: digits('$percent%'),
    rows: [for (final entry in entries) ...entry.rows],
    bgColor: _hexColor(tokens.cardBackground),
    primaryTextColor: _hexColor(tokens.textPrimary),
    secondaryTextColor: _hexColor(tokens.textSecondary),
    accentColor: _hexColor(tokens.primaryAccent),
    borderColor: _hexColor(tokens.borderColor),
    prayerColor: _hexColor(tokens.prayer),
  );
}

class _Entry {
  const _Entry(this.start, this.rank, this.rows);

  final int start;

  /// At the same minute: prayer (0) before time (1).
  final int rank;
  final List<RoutineWidgetRow> rows;
}

/// Today's log of [prayer]; Jumu'ah is the Dhuhr row marked as Jumu'ah.
PrayerLog? _logFor(List<PrayerLog> logs, String prayer) {
  final name = prayer == 'jumuah' ? PrayerName.dhuhr.value : prayer;
  for (final log in logs) {
    if (log.prayerName == name && log.deletedAt == null) return log;
  }
  return null;
}

(String, String) _prayerState(AppLocalizations l10n, PrayerLog? log) {
  if (log == null) return (RoutineWidgetRowState.open, '');
  if (isPrayerExcusedLog(log)) {
    return (RoutineWidgetRowState.excused, l10n.excused);
  }
  if (isPrayerCompleted(log)) {
    final jamaat = isCongregationStatus(log.jamaatStatus);
    return (
      RoutineWidgetRowState.done,
      jamaat ? '${l10n.congregation} ✓' : '✓',
    );
  }
  if (isPrayerKaza(log)) return (RoutineWidgetRowState.kaza, l10n.kaza);
  if (isPrayerMissed(log)) return (RoutineWidgetRowState.missed, l10n.missed);
  return (RoutineWidgetRowState.open, '');
}

String _prayerName(AppLocalizations l10n, String prayer) => switch (prayer) {
  'fajr' => l10n.prayerFajr,
  'dhuhr' => l10n.prayerDhuhr,
  'jumuah' => l10n.jumuah,
  'asr' => l10n.prayerAsr,
  'maghrib' => l10n.prayerMaghrib,
  _ => l10n.prayerIsha,
};

String _localizeDigits(String text, String localeCode) {
  if (localeCode != 'bn') return text;
  const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => bn[m.group(0)!.codeUnitAt(0) - 48],
  );
}

String _dateIso(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _hexColor(Color color) {
  final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${value.substring(2)}';
}
