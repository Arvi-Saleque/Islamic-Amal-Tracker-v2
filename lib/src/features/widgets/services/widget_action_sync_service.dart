import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_data_contract.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/domain/prayer_window_resolver.dart';
import '../../settings/data/settings_repository.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../../smart/data/smart_event_types.dart';
import '../../day_planner/data/day_planner_repository.dart';
import '../../day_planner/domain/day_plan.dart';
import '../../reminders/data/routine_nudge_notifications.dart';
import '../../routine_times/data/routine_sticky.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_tap_target.dart';
import '../models/widget_action_event.dart';
import 'amal_widget_snapshot_service.dart';
import 'dhikir_widget_snapshot_service.dart';
import 'prayer_widget_snapshot_service.dart';
import 'routine_widget_snapshot_service.dart';

final widgetActionSyncServiceProvider = Provider<WidgetActionSyncService>(
  (ref) => WidgetActionSyncService(ref),
);

class WidgetActionSyncService {
  WidgetActionSyncService(this._ref);

  static const pendingActionsKey =
      HomeWidgetDataContract.pendingPrayerActionsKey;
  static const pendingAmalActionsKey =
      HomeWidgetDataContract.pendingAmalActionsKey;
  static const pendingDhikirActionsKey =
      HomeWidgetDataContract.pendingDhikirActionsKey;
  static const optimisticSnapshotKey =
      HomeWidgetDataContract.optimisticPrayerSnapshotKey;

  final Ref _ref;

  Future<void> syncPendingWidgetActions() async {
    if (kIsWeb || !Platform.isAndroid) return;

    final pendingJson = await HomeWidget.getWidgetData<String>(
      pendingActionsKey,
      defaultValue: '[]',
    );
    final events = _decodeEvents(pendingJson ?? '[]');
    final pendingAmalJson = await HomeWidget.getWidgetData<String>(
      pendingAmalActionsKey,
      defaultValue: '[]',
    );
    final amalEvents = _decodeEvents(pendingAmalJson ?? '[]');
    final pendingDhikirJson = await HomeWidget.getWidgetData<String>(
      pendingDhikirActionsKey,
      defaultValue: '[]',
    );
    final dhikirEvents = _decodeEvents(pendingDhikirJson ?? '[]');

    if (events.isEmpty && amalEvents.isEmpty && dhikirEvents.isEmpty) {
      await HomeWidget.saveWidgetData<String?>(optimisticSnapshotKey, null);
      await _ref.read(prayerWidgetSnapshotServiceProvider).refreshSnapshot();
      await _ref.read(amalWidgetSnapshotServiceProvider).refreshSnapshot();
      await _ref.read(dhikirWidgetSnapshotServiceProvider).refreshSnapshot();
      await _refreshRoutineSnapshot();
      return;
    }

    // Every event read here is handled unless applying it failed for a
    // reason worth retrying. Undo pairs collapsed away count as handled.
    final handledPrayer = {for (final event in events) event.id: event.amount};
    final handledAmal = {
      for (final event in amalEvents) event.id: event.amount,
    };
    final handledDhikir = {
      for (final event in dhikirEvents) event.id: event.amount,
    };

    for (final event in _collapseUndoEvents(events)) {
      if (event.synced) continue;
      try {
        await _applyPrayerEvent(event);
      } catch (_) {
        handledPrayer.remove(event.id);
      }
    }

    for (final event in amalEvents) {
      if (event.synced) continue;
      try {
        await _applyAmalEvent(event);
      } on ArgumentError {
        // Invalid historical tracker actions are permanent failures.
        // Drop them instead of retrying on every app startup.
        continue;
      } catch (_) {
        handledAmal.remove(event.id);
      }
    }

    for (final event in dhikirEvents) {
      if (event.synced) continue;
      try {
        await _applyDhikirEvent(event);
      } on ArgumentError {
        // Invalid historical tracker actions are permanent failures.
        // Drop them instead of retrying on every app startup.
        continue;
      } catch (_) {
        handledDhikir.remove(event.id);
      }
    }

    // Re-read each queue and remove only what was handled: a widget tap or
    // a "Recited" made while the events above were being applied must stay.
    await _removeHandled(pendingActionsKey, handledPrayer);
    await _removeHandled(pendingAmalActionsKey, handledAmal);
    await _removeHandled(pendingDhikirActionsKey, handledDhikir);
    await HomeWidget.saveWidgetData<String?>(optimisticSnapshotKey, null);
    await _ref.read(prayerWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(amalWidgetSnapshotServiceProvider).refreshSnapshot();
    await _ref.read(dhikirWidgetSnapshotServiceProvider).refreshSnapshot();
    await _refreshRoutineSnapshot();
  }

  /// The routine widget (W5) is drawn from its own snapshot, so it is
  /// refreshed with the others; a failure there must not undo this sync.
  Future<void> _refreshRoutineSnapshot() async {
    try {
      await _ref.read(routineWidgetSnapshotServiceProvider).refreshSnapshot();
    } catch (_) {
      // Best effort: the next sync writes it again.
    }
  }

  Future<void> _removeHandled(String key, Map<String, int> handled) async {
    if (handled.isEmpty) return;
    final currentJson = await HomeWidget.getWidgetData<String>(
      key,
      defaultValue: '[]',
    );
    final remaining = pendingWidgetEventsAfterHandled(
      _decodeEvents(currentJson ?? '[]'),
      handled,
    );
    await HomeWidget.saveWidgetData<String>(
      key,
      jsonEncode(remaining.map((event) => event.toJson()).toList()),
    );
  }

  Future<void> _applyPrayerEvent(WidgetActionEvent event) async {
    if (event.type == 'undo_last_prayer_widget_action') return;

    if (event.type != 'mark_prayer_part') return;

    final prayerKey = event.prayerKey;
    final partType = event.partType;
    if (prayerKey == null || partType == null) return;

    final actionTime = DateTime.parse(event.createdAtIso);
    final date = AppDateUtils.dateOnly(DateTime.parse(event.dateIso));
    final jumuahTrackingEnabled = await _ref.read(
      jumuahTrackingEnabledProvider.future,
    );
    await _ref
        .read(prayerRepositoryProvider)
        .ensurePrayerLogsForDate(
          date,
          jumuahTrackingEnabled: jumuahTrackingEnabled,
        );

    final logs = await _ref
        .read(prayerRepositoryProvider)
        .getPrayerLogsForDate(date);
    final log = logs.where((log) => log.prayerName == prayerKey).firstOrNull;
    if (log == null) return;

    // Every fard button type (takbir-e-ula and masbuq too); a type missing
    // here was dropped without a word (2.3.6: split jamaat marks).
    if (isFardWidgetPartType(partType)) {
      await _markFardWithStatus(log, partType, actionTime);
      return;
    }

    switch (partType) {
      case 'sunnah_before':
        if (log.sunnahBeforeRakat > 0 &&
            log.sunnahBeforeStatus != SunnahStatus.prayed.value) {
          await _ref
              .read(prayerRepositoryProvider)
              .updateSunnahBeforeStatus(
                prayerLogId: log.id,
                status: SunnahStatus.prayed,
                source: SmartEventSource.widget,
                actionAt: actionTime,
              );
        }
        break;
      case 'sunnah_after':
        if (log.sunnahAfterRakat > 0 &&
            log.sunnahAfterStatus != SunnahStatus.prayed.value) {
          await _ref
              .read(prayerRepositoryProvider)
              .updateSunnahAfterStatus(
                prayerLogId: log.id,
                status: SunnahStatus.prayed,
                source: SmartEventSource.widget,
                actionAt: actionTime,
              );
        }
        break;
      case 'witr':
        if (log.witrRakat > 0 && log.witrStatus != WitrStatus.prayed.value) {
          await _ref
              .read(prayerRepositoryProvider)
              .updateWitrStatus(prayerLogId: log.id, status: WitrStatus.prayed);
        }
        break;
    }
  }

  /// Applies one routine notification event (also used by the routine
  /// page's re-plan sheet).
  Future<void> applyRoutineEvent(WidgetActionEvent event) =>
      event.type == 'increment_dhikir_count'
      ? _applyDhikirEvent(event)
      : _applyAmalEvent(event);

  Future<void> _applyAmalEvent(WidgetActionEvent event) async {
    if (event.type == routineTimeDoneEventType ||
        event.type == routineTimeSkipEventType) {
      await _applyRoutineTimeEvent(event);
      return;
    }
    if (event.type != 'mark_daily_amal_done') return;

    final trackerItemId = await _localTrackerItemId(event.trackerItemId);
    if (trackerItemId == null) return;

    final date = AppDateUtils.dateOnly(DateTime.parse(event.dateIso));
    final actionAt = DateTime.parse(event.createdAtIso);
    await _ref
        .read(trackerRepositoryProvider)
        .setDailyAmalCompletion(
          trackerItemId: trackerItemId,
          date: date,
          isCompleted: true,
          source: SmartEventSource.widget,
          actionAt: actionAt,
        );
  }

  /// "Done ✓" on an own time with nothing in it, or "skip today" on any
  /// time (routine support): an own time gets its day status; a built-in
  /// time is skipped like a nudge's "skip today".
  Future<void> _applyRoutineTimeEvent(WidgetActionEvent event) async {
    final key = RoutineTimeKey.tryParse(event.routineSlot ?? '');
    if (key == null) throw ArgumentError('routine time key');
    final date = AppDateUtils.dateOnly(DateTime.parse(event.dateIso));
    final done = event.type == routineTimeDoneEventType;
    final time = (await _ref.read(
      visibleRoutineTimesProvider.future,
    )).where((t) => t.key == key).firstOrNull;
    final blockId = time?.isCustom == true ? time?.blockId : null;
    if (blockId != null) {
      await _ref
          .read(dayPlannerRepositoryProvider)
          .setStatus(
            blockId,
            date,
            done ? BlockDayState.done : BlockDayState.skipped,
          );
    } else if (!done) {
      await addRoutineNudgeSkip(routineDayKey(date), key.value);
    }
  }

  Future<void> _applyDhikirEvent(WidgetActionEvent event) async {
    if (event.type != 'increment_dhikir_count') return;

    final trackerItemId = await _localTrackerItemId(event.trackerItemId);
    if (trackerItemId == null) return;

    var date = AppDateUtils.dateOnly(DateTime.parse(event.dateIso));
    final actionAt = DateTime.parse(event.createdAtIso);
    final tracker = _ref.read(trackerRepositoryProvider);
    // "Recited" on a Durood/Istighfar reminder: counted in full, in the
    // reminders' own count.
    if (event.source == dhikrReminderEventSource) {
      await tracker.addDhikrCount(
        trackerItemId: trackerItemId,
        date: date,
        amount: event.amount,
        source: SmartEventSource.reminder,
        actionAt: actionAt,
        fromReminder: true,
      );
      return;
    }
    final slot = event.routineSlot;
    // The routine widget's "+" counts in its time too (#9); the Dhikir
    // widget's "+" (no time) counts into the time the tap's clock says.
    RoutineTimeKey? routineSlot = slot == null
        ? null
        : RoutineTimeKey.tryParse(slot);
    if (routineSlot == null && event.amount > 0) {
      final target = await _tapTarget(trackerItemId, date, actionAt);
      if (target.blocked != null) return;
      routineSlot = target.slot;
      // Last night's time (Tahajjud after midnight) counts for yesterday.
      if (target.lastNight) {
        date = DateTime(date.year, date.month, date.day - 1);
      }
    }
    await tracker.addDhikrCount(
      trackerItemId: trackerItemId,
      date: date,
      amount: event.amount,
      source: SmartEventSource.widget,
      actionAt: actionAt,
      routineSlot: routineSlot,
    );
  }

  /// Where a Dhikir widget "+" made at [at] counts ([dhikrTapTargetFor]);
  /// the whole day when the routine cannot be read.
  Future<DhikrTapTarget> _tapTarget(
    String trackerItemId,
    DateTime date,
    DateTime at,
  ) async {
    try {
      final tracker = _ref.read(trackerRepositoryProvider);
      final item = (await tracker.getItems(
        TrackerSection.dhikr,
      )).where((item) => item.id == trackerItemId).firstOrNull;
      if (item == null) return const DhikrTapTarget.day();
      final log = (await tracker.watchDhikrLogsForDate(date).first)
          .where((log) => log.trackerItemId == trackerItemId)
          .firstOrNull;
      final yesterdayLog =
          (await tracker
                  .watchDhikrLogsForDate(
                    DateTime(date.year, date.month, date.day - 1),
                  )
                  .first)
              .where((log) => log.trackerItemId == trackerItemId)
              .firstOrNull;
      RoutineDayView? view;
      try {
        view = await _ref.read(routineDayViewProvider(date).future);
      } catch (_) {
        // Without the day view a dhikr with per-time counts still goes to
        // one of its times (dhikrTapTargetFor), never to the day alone.
        view = null;
      }
      return dhikrTapTargetFor(
        item: item,
        log: log,
        view: view,
        date: date,
        now: at,
        yesterdayLog: yesterdayLog,
      );
    } catch (_) {
      return const DhikrTapTarget.day();
    }
  }

  /// The local id for an event's tracker item (events may carry a remote
  /// id). An item that no longer exists is a permanent failure, so the event
  /// is dropped instead of retried forever.
  Future<String?> _localTrackerItemId(String? id) async {
    if (id == null || id.isEmpty) return null;
    // A Durood/Istighfar "Recited" before any such item existed.
    if (dhikrIntervalKindForPendingItemId(id) != null) {
      final created = await _ref
          .read(dhikrIntervalServiceProvider)
          .resolvePendingTrackerItemId(id);
      if (created == null) {
        // Not an unknown item: retry on the next start.
        throw StateError('Dhikr reminder item could not be created yet.');
      }
      return created;
    }
    final localId = await _ref
        .read(trackerRepositoryProvider)
        .resolveTrackerItemLocalId(id);
    if (localId == null) {
      throw ArgumentError.value(id, 'trackerItemId', 'Unknown tracker item.');
    }
    return localId;
  }

  Future<void> _markFardWithStatus(
    PrayerLog log,
    String specificType,
    DateTime actionTime,
  ) async {
    if (_isFardAlreadyComplete(log)) return;

    if (log.isJumuah) {
      await _ref
          .read(prayerRepositoryProvider)
          .updateJumuahStatus(
            prayerLogId: log.id,
            status: JumuahStatus.prayedJumuah,
            source: SmartEventSource.widget,
            actionAt: actionTime,
          );
      return;
    }

    final date = AppDateUtils.dateOnly(log.prayerDate);
    final times = await _readTimes(date);
    final tomorrowTimes = await _readTimes(
      DateTime(date.year, date.month, date.day + 1),
    );
    // Qaza only once the prayer's *valid* time is over (Asr at sunset,
    // Isha at the next Fajr) — not when its preferred window ends.
    final deadline = times == null
        ? null
        : const PrayerWindowResolver().resolveFardDeadlines(
            times,
            tomorrowTimes,
          )[log.prayerName];

    final isAfterDeadline = deadline != null && !actionTime.isBefore(deadline);
    if (isAfterDeadline) {
      await _ref
          .read(prayerRepositoryProvider)
          .updateFardStatus(
            prayerLogId: log.id,
            fardStatus: FardStatus.kaza,
            punctualityStatus: PunctualityStatus.notApplicable,
            jamaatStatus: JamaatStatus.notApplicable,
            source: SmartEventSource.widget,
            actionAt: actionTime,
          );
    } else {
      final fardStatus = FardStatus.prayed;
      // The same statuses as the prayer page's button (a woman's prayer
      // keeps congregation "not applicable", gender plan 2026-11-17).
      final gender = prayerGenderFromValue(
        await _ref
            .read(settingsRepositoryProvider)
            .getSettingValue(prayerGenderSettingKey),
      );
      final statuses = fardMarkStatuses(
        fardMarkForWidgetType(specificType) ?? FardMark.awal,
        gender,
      );
      final punctualityStatus = statuses.punctuality;
      final jamaatStatus = statuses.jamaat;

      await _ref
          .read(prayerRepositoryProvider)
          .updateFardStatus(
            prayerLogId: log.id,
            fardStatus: fardStatus,
            punctualityStatus: punctualityStatus,
            jamaatStatus: jamaatStatus,
            source: SmartEventSource.widget,
            actionAt: actionTime,
          );
    }
  }

  Future<DailyPrayerTimes?> _readTimes(DateTime date) async {
    try {
      return (await _ref.read(prayerTimesProvider(date).future))?.times;
    } catch (_) {
      return null;
    }
  }
}

/// Whether a widget prayer part [partType] marks the fard: the old plain
/// `fard` and every [FardMark.widgetType].
bool isFardWidgetPartType(String partType) =>
    partType == 'fard' || fardMarkForWidgetType(partType) != null;

List<WidgetActionEvent> _decodeEvents(String rawJson) {
  try {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(WidgetActionEvent.fromJson)
        .where((event) => event.id.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
}

List<WidgetActionEvent> _collapseUndoEvents(List<WidgetActionEvent> events) {
  final collapsed = <WidgetActionEvent>[];
  for (final event in events) {
    if (event.type == 'undo_last_prayer_widget_action') {
      final index = collapsed.lastIndexWhere(
        (candidate) => candidate.type == 'mark_prayer_part',
      );
      if (index >= 0) collapsed.removeAt(index);
      continue;
    }
    collapsed.add(event);
  }
  return collapsed;
}

bool _isFardAlreadyComplete(PrayerLog log) {
  if (log.isJumuah) {
    return log.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        log.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value ||
        log.jumuahStatus == JumuahStatus.excused.value;
  }
  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value ||
      log.fardStatus == FardStatus.excused.value;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
