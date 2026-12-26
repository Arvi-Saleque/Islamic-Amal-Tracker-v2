import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_data_contract.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../core/utils/hijri_calendar.dart';
import '../../../shared/providers/hijri_offset_provider.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../prayer/domain/prayer_window_resolver.dart';
import '../../settings/data/settings_repository.dart';
import '../../prayer/presentation/widgets/prayer_helpers.dart';
import '../models/prayer_widget_snapshot.dart';
import 'prayer_widget_engine_config.dart';

final prayerWidgetSnapshotServiceProvider =
    Provider<PrayerWidgetSnapshotService>(
      (ref) => PrayerWidgetSnapshotService(ref),
    );

class PrayerWidgetSnapshotService {
  PrayerWidgetSnapshotService(this._ref);

  static const snapshotKey = HomeWidgetDataContract.prayerSnapshotKey;
  static const androidWidgetQualifiedName =
      HomeWidgetDataContract.prayerAndroidWidgetQualifiedName;

  final Ref _ref;

  /// The fard buttons for this person, read at the start of every refresh
  /// (gender plan: a woman has no Jamaat button).
  List<String> _fardButtons = PrayerWidgetSnapshot.defaultFardButtons;

  Future<void> refreshSnapshot() async {
    try {
      final settings = _ref.read(settingsRepositoryProvider);
      // The widgets' Hijri date uses the same offset as the app.
      await HomeWidget.saveWidgetData<String>(
        HijriCalendar.widgetOffsetKey,
        '${await loadHijriOffset(settings)}',
      );
      final gender = prayerGenderFromValue(
        await settings.getSettingValue(prayerGenderSettingKey),
      );
      final split = jamaatSplitApplies(
        gender,
        await settings.getSettingValue(prayerJamaatSplitSettingKey) == '1',
      );
      _fardButtons = [
        for (final mark in widgetFardMarksFor(gender, split: split))
          mark.widgetType,
      ];
    } catch (_) {
      _fardButtons = PrayerWidgetSnapshot.defaultFardButtons;
    }
    if (kIsWeb || !Platform.isAndroid) return;

    final l10n = await loadBackgroundL10n(_ref.read(appDatabaseProvider));
    final now = DateTime.now();
    final today = AppDateUtils.dateOnly(now);
    final localeCode = _effectiveLocaleCode(l10n);
    final selectedTheme = _ref.read(themeControllerProvider);
    final themeMode = selectedTheme.name;
    final tokens = AppTheme.tokensForPreset(selectedTheme);
    final isDark =
        AppTheme.fromPreset(selectedTheme).brightness == Brightness.dark;

    try {
      await _ref.read(databaseSeedProvider.future);
      final settings = await _ref.read(prayerTimeSettingsProvider.future);
      final jumuahTrackingEnabled = await _ref.read(
        jumuahTrackingEnabledProvider.future,
      );

      await _ref
          .read(prayerRepositoryProvider)
          .ensurePrayerLogsForDate(
            today,
            jumuahTrackingEnabled: jumuahTrackingEnabled,
          );

      if (!settings.hasLocation) {
        await _saveEngineConfig(null);
        await _saveSnapshot(
          _fallbackSnapshot(
            l10n: l10n,
            localeCode: localeCode,
            themeMode: themeMode,
            tokens: tokens,
            isDark: isDark,
            now: now,
            message: l10n.prayerTimesNotConfiguredTitle,
            needsLocation: true,
          ),
        );
        return;
      }

      final todayTimesResult = await _ref.read(
        prayerTimesProvider(today).future,
      );
      // Calculated on the device: null only without a location.
      if (todayTimesResult == null) {
        await _saveSnapshot(
          _fallbackSnapshot(
            l10n: l10n,
            localeCode: localeCode,
            themeMode: themeMode,
            tokens: tokens,
            isDark: isDark,
            now: now,
            message: l10n.prayerTimesNotConfiguredTitle,
            needsLocation: true,
          ),
        );
        return;
      }

      final repository = _ref.read(prayerRepositoryProvider);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final tomorrowTimes = await _readTomorrowTimes(tomorrow);
      final yesterdayTimes = await _readTomorrowTimes(yesterday);
      final logs = await repository.getPrayerLogsForDate(today);
      final yesterdayLogs = await repository.getPrayerLogsForDate(yesterday);

      // Lets the widget keep calculating and drawing prayer windows by
      // itself on days the app is not opened.
      await _saveEngineConfig(
        buildPrayerWidgetEngineConfig(
          settings: settings,
          l10n: l10n,
          localeCode: localeCode,
          snapshotTemplate: _fallbackSnapshot(
            l10n: l10n,
            localeCode: localeCode,
            themeMode: themeMode,
            tokens: tokens,
            isDark: isDark,
            now: now,
            message: '',
          ),
          definitions: await repository.getActivePrayerDefinitions(),
          jumuahTrackingEnabled: jumuahTrackingEnabled,
        ),
      );

      await _saveSnapshot(
        _buildSnapshot(
          l10n: l10n,
          localeCode: localeCode,
          themeMode: themeMode,
          tokens: tokens,
          isDark: isDark,
          now: now,
          times: todayTimesResult.times,
          tomorrowTimes: tomorrowTimes,
          yesterdayTimes: yesterdayTimes,
          logs: logs,
          previousDayLogs: yesterdayLogs,
          previousDateIso: _dateIso(yesterday),
        ),
      );
    } catch (_) {
      await _saveSnapshot(
        _fallbackSnapshot(
          l10n: l10n,
          localeCode: localeCode,
          themeMode: themeMode,
          tokens: tokens,
          isDark: isDark,
          now: now,
          message: l10n.homePrayerTimesUnableToLoad,
        ),
      );
    }
  }

  /// Another day's times ([day]: tomorrow or yesterday), null on failure.
  Future<DailyPrayerTimes?> _readTomorrowTimes(DateTime day) async {
    try {
      final result = await _ref.read(prayerTimesProvider(day).future);
      return result?.times;
    } catch (_) {
      return null;
    }
  }

  PrayerWidgetSnapshot _buildSnapshot({
    required AppLocalizations l10n,
    required String localeCode,
    required String themeMode,
    required AppThemeTokens tokens,
    required bool isDark,
    required DateTime now,
    required DailyPrayerTimes times,
    required DailyPrayerTimes? tomorrowTimes,
    DailyPrayerTimes? yesterdayTimes,
    required List<PrayerLog> logs,
    required List<PrayerLog> previousDayLogs,
    required String previousDateIso,
  }) {
    const resolver = PrayerWindowResolver();
    final currentWindow = resolver.resolveCurrentWindow(
      times,
      now,
      tomorrowTimes,
      yesterdayTimes,
    );
    final activeFardWindow = currentWindow?.isFard == true
        ? currentWindow
        : null;
    final nextFard = resolver.resolveNextFard(times, now, tomorrowTimes);
    final displayWindow = activeFardWindow ?? currentWindow ?? nextFard;
    final activePrayerKey = activeFardWindow?.type.name;
    final activeLog = activePrayerKey == null
        ? null
        : _logForPrayer(logs, activePrayerKey);
    final displayKey =
        activePrayerKey ??
        displayWindow?.type.name ??
        nextFard?.type.name ??
        '';
    final displayLabel = activeLog?.isJumuah == true
        ? l10n.jumuah
        : prayerWidgetWindowLabel(l10n, displayWindow?.type, displayKey);
    String displayStart = '--';
    String displayEnd = '';

    if (displayWindow != null) {
      final difference = displayWindow.shownEnd.difference(now);
      if (!difference.isNegative) {
        final hours = difference.inHours;
        final minutes = difference.inMinutes.remainder(60);
        final timeStr = hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
        displayStart = l10n.widgetTimeRemaining(timeStr);
      } else {
        displayStart = AppTimeFormatter.formatDateTime(
          displayWindow.startTime,
          localeCode,
        );
        displayEnd = AppTimeFormatter.formatDateTime(
          displayWindow.shownEnd,
          localeCode,
        );
      }
    }
    final prayers = buildPrayerDaySnapshots(
      l10n: l10n,
      localeCode: localeCode,
      times: times,
      tomorrowTimes: tomorrowTimes,
      yesterdayTimes: yesterdayTimes,
      logs: logs,
      previousDayLogs: previousDayLogs,
      previousDateIso: previousDateIso,
    );
    final parts = activeFardWindow == null || activeLog == null
        ? <PrayerWidgetPartSnapshot>[]
        : buildCurrentPrayerParts(
            l10n: l10n,
            prayerLabel: displayLabel,
            log: activeLog,
            isCurrentFardActive: true,
          );

    final nextPrayerLabel = prayerWidgetWindowLabel(l10n, nextFard?.type, '');
    final nextPrayerTimeText = nextFard == null
        ? ''
        : AppTimeFormatter.formatDateTime(nextFard.startTime, localeCode);

    final missedList = <String>[];
    final sortedLogs = [...logs];
    sortedLogs.sort(
      (a, b) =>
          _prayerOrder(a.prayerName).compareTo(_prayerOrder(b.prayerName)),
    );
    for (final log in sortedLogs) {
      bool isMissed = false;
      if (log.isJumuah) {
        isMissed = log.jumuahStatus == 'missed';
      } else {
        isMissed = log.fardStatus == 'missed';
      }
      if (isMissed) {
        final label = prayerWidgetWindowLabel(
          l10n,
          _windowTypeFromName(log.prayerName),
          log.prayerName,
        );
        missedList.add(label);
      }
    }
    final missedPrayersText = missedList.isEmpty
        ? l10n.none
        : missedList.join(', ');

    // The widget re-checks these deadlines on every render (also while the
    // app is closed), like the snapshots it calculates itself.
    final deadlines = resolver.resolveFardDeadlines(times, tomorrowTimes);
    final dhuhrIsJumuah =
        _logForPrayer(logs, PrayerWindowType.dhuhr.name)?.isJumuah == true;
    final missedTracking = <String, Object?>{
      'deadlines': {
        for (final entry in deadlines.entries)
          entry.key: entry.value.millisecondsSinceEpoch,
      },
      'labels': {
        for (final key in deadlines.keys)
          key: key == PrayerWindowType.dhuhr.name && dhuhrIsJumuah
              ? l10n.jumuah
              : prayerWidgetWindowLabel(l10n, _windowTypeFromName(key), key),
      },
      'none': l10n.none,
    };

    return PrayerWidgetSnapshot(
      localeCode: localeCode,
      themeMode: themeMode,
      backgroundColor: _hexColor(tokens.cardBackground),
      primaryTextColor: _hexColor(tokens.textPrimary),
      secondaryTextColor: _hexColor(tokens.textSecondary),
      accentColor: _hexColor(tokens.prayerAccent),
      borderColor: _hexColor(tokens.borderColor),
      secondarySurfaceColor: _hexColor(tokens.cardBackgroundSoft),
      inverseTextColor: _hexColor(tokens.textInverse),
      disabledColor: _hexColor(tokens.textMuted),
      progressTrackColor: _hexColor(tokens.progressTrack),
      dangerColor: _hexColor(tokens.dangerColor),
      isDark: isDark,
      isCurrentFardActive: activeFardWindow != null,
      currentPrayerKey: displayKey,
      currentPrayerLabel: displayLabel,
      currentPrayerStartText: displayStart,
      currentPrayerEndText: displayEnd,
      nextPrayerKey: nextFard?.type.name ?? '',
      nextPrayerLabel: nextPrayerLabel,
      nextPrayerTimeText: nextPrayerTimeText,
      nextPrayerPrefix: l10n.homeNextPrayer,
      nextPrayerText: nextFard == null
          ? ''
          : '${l10n.homeNextPrayer}: $nextPrayerLabel $nextPrayerTimeText',
      fardCompactActionLabel: l10n.widgetMarkFard,
      fardCompactCompletedLabel: l10n.widgetFardDone,
      openPrayerCompactLabel: l10n.widgetOpenPrayerCompact,
      nextPrayerCompactPrefix: l10n.widgetNextCompact,
      timeRemainingPrefix: l10n.widgetTimeRemainingPrefix,
      fardActionLabel: _fardActionLabel(
        l10n: l10n,
        displayLabel: displayLabel,
        activeFardWindow: activeFardWindow,
        nextPrayerLabel: nextPrayerLabel,
        nextPrayerTimeText: nextPrayerTimeText,
        parts: parts,
      ),
      undoLabel: l10n.undo,
      openAppLabel: l10n.homeOpenPrayer,
      currentParts: parts,
      prayers: prayers,
      todayFardStatuses: buildTodayFardStatuses(
        l10n: l10n,
        logs: logs,
        currentPrayerKey: activePrayerKey,
      ),
      missedPrayersText: missedPrayersText,
      snapshotDateIso: _dateIso(AppDateUtils.dateOnly(now)),
      lastUpdatedIso: now.toIso8601String(),
      rowFardLabel: l10n.widgetRowFard,
      rowExtraLabel: l10n.widgetRowExtra,
      rowMissedLabel: l10n.widgetRowMissed,
      fardJamaahShort: l10n.widgetFardJamaahShort,
      fardAwalShort: l10n.widgetFardAwalShort,
      fardLateShort: l10n.widgetFardLateShort,
      fardTakbirUlaShort: l10n.widgetFardTakbirUlaShort,
      fardMasbuqShort: l10n.widgetFardMasbuqShort,
      fardButtons: _fardButtons,
      missedTracking: missedTracking,
    );
  }

  int _prayerOrder(String name) {
    return switch (name) {
      'fajr' => 1,
      'dhuhr' => 2,
      'asr' => 3,
      'maghrib' => 4,
      'isha' => 5,
      _ => 99,
    };
  }

  PrayerWindowType? _windowTypeFromName(String name) {
    for (final type in PrayerWindowType.values) {
      if (type.name == name) return type;
    }
    return null;
  }

  PrayerWidgetSnapshot _fallbackSnapshot({
    required AppLocalizations l10n,
    required String localeCode,
    required String themeMode,
    required AppThemeTokens tokens,
    required bool isDark,
    required DateTime now,
    required String message,
    bool needsLocation = false,
  }) {
    return PrayerWidgetSnapshot(
      localeCode: localeCode,
      themeMode: themeMode,
      backgroundColor: _hexColor(tokens.cardBackground),
      primaryTextColor: _hexColor(tokens.textPrimary),
      secondaryTextColor: _hexColor(tokens.textSecondary),
      accentColor: _hexColor(tokens.prayerAccent),
      borderColor: _hexColor(tokens.borderColor),
      secondarySurfaceColor: _hexColor(tokens.cardBackgroundSoft),
      inverseTextColor: _hexColor(tokens.textInverse),
      disabledColor: _hexColor(tokens.textMuted),
      progressTrackColor: _hexColor(tokens.progressTrack),
      dangerColor: _hexColor(tokens.dangerColor),
      isDark: isDark,
      isCurrentFardActive: false,
      currentPrayerKey: '',
      currentPrayerLabel: l10n.prayer,
      currentPrayerStartText: '--',
      currentPrayerEndText: '--',
      nextPrayerKey: '',
      nextPrayerLabel: '',
      nextPrayerTimeText: '',
      nextPrayerPrefix: l10n.homeNextPrayer,
      nextPrayerText: message,
      fardCompactActionLabel: l10n.widgetMarkFard,
      fardCompactCompletedLabel: l10n.widgetFardDone,
      openPrayerCompactLabel: l10n.widgetOpenPrayerCompact,
      nextPrayerCompactPrefix: l10n.widgetNextCompact,
      timeRemainingPrefix: l10n.widgetTimeRemainingPrefix,
      fardActionLabel: l10n.homeOpenPrayer,
      undoLabel: l10n.undo,
      openAppLabel: l10n.homeOpenPrayer,
      currentParts: const [],
      prayers: const [],
      todayFardStatuses: const [],
      missedPrayersText: '',
      snapshotDateIso: _dateIso(AppDateUtils.dateOnly(now)),
      lastUpdatedIso: now.toIso8601String(),
      rowFardLabel: l10n.widgetRowFard,
      rowExtraLabel: l10n.widgetRowExtra,
      rowMissedLabel: l10n.widgetRowMissed,
      fardJamaahShort: l10n.widgetFardJamaahShort,
      fardAwalShort: l10n.widgetFardAwalShort,
      fardLateShort: l10n.widgetFardLateShort,
      fardTakbirUlaShort: l10n.widgetFardTakbirUlaShort,
      fardMasbuqShort: l10n.widgetFardMasbuqShort,
      fardButtons: _fardButtons,
      needsLocation: needsLocation,
    );
  }

  Future<void> _saveEngineConfig(Map<String, Object?>? config) {
    return HomeWidget.saveWidgetData<String?>(
      HomeWidgetDataContract.prayerEngineConfigKey,
      config == null ? null : jsonEncode(config),
    );
  }

  Future<void> _saveSnapshot(PrayerWidgetSnapshot snapshot) async {
    await HomeWidget.saveWidgetData<String>(
      snapshotKey,
      jsonEncode(snapshot.toJson()),
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: androidWidgetQualifiedName,
    );
  }
}

String _compactPrayerPartLabel(
  AppLocalizations l10n,
  String type,
  bool completed,
) {
  // Not done: just the name (the pill's colour shows the state); the old
  // "○" wrapped onto its own line on the widget (W1, 2026-11).
  String mark(String label) => completed ? '$label ✓' : label;
  switch (type) {
    case 'sunnah_before':
      return mark(l10n.widgetBeforeShort);
    case 'sunnah_after':
      return mark(l10n.widgetAfterShort);
    case 'witr':
      return mark(l10n.widgetWitrShort);
    default:
      return completed ? '✓' : '○';
  }
}

/// Label of the night window when it carries Isha's actions: Isha (and Witr)
/// stay valid until Fajr, so they can still be marked during Tahajjud.
String prayerWidgetNightIshaLabel(AppLocalizations l10n) =>
    '${l10n.prayerWindowTahajjudNight} · ${l10n.prayerIsha}';

/// Id prefix for parts that belong to the previous prayer day (yesterday's
/// Isha/Witr shown between midnight and Fajr).
const prayerWidgetPreviousDayPartPrefix = 'prev_';

/// The actionable parts of one prayer in display order (Sunnah before, Fard,
/// Sunnah after, Witr), without any status.
///
/// Shared by the Dart snapshot (which overlays the prayer log's statuses) and
/// the native widget engine config, so both render identical labels.
List<PrayerWidgetPartSnapshot> prayerPartTemplates({
  required AppLocalizations l10n,
  required String prayerKey,
  required String prayerLabel,
  required bool isJumuah,
  required int fardRakat,
  required int sunnahBeforeRakat,
  required int sunnahAfterRakat,
  required int witrRakat,
  String idPrefix = '',
  String? dateIso,
}) {
  PrayerWidgetPartSnapshot extra(String type, int rakat) {
    final label = _partLabel(l10n, type, rakat);
    return PrayerWidgetPartSnapshot(
      id: '$idPrefix${prayerKey}_$type',
      prayerKey: prayerKey,
      type: type,
      label: label,
      rakat: rakat,
      status: SunnahStatus.notMarked.value,
      compactActionLabel: _compactPrayerPartLabel(l10n, type, false),
      compactCompletedLabel: _compactPrayerPartLabel(l10n, type, true),
      actionLabel: label,
      completedActionLabel: '$label ✓',
      isPrimary: false,
      isActionEnabled: true,
      dateIso: dateIso,
    );
  }

  return [
    if (sunnahBeforeRakat > 0) extra('sunnah_before', sunnahBeforeRakat),
    PrayerWidgetPartSnapshot(
      id: '$idPrefix${prayerKey}_fard',
      prayerKey: prayerKey,
      type: 'fard',
      label: isJumuah ? l10n.jumuah : l10n.fard,
      rakat: fardRakat,
      status: FardStatus.notMarked.value,
      compactActionLabel: l10n.widgetMarkFard,
      compactCompletedLabel: l10n.widgetFardDone,
      actionLabel: '${l10n.prayed} $prayerLabel',
      completedActionLabel: '$prayerLabel ✓',
      isPrimary: true,
      isActionEnabled: true,
      dateIso: dateIso,
    ),
    if (sunnahAfterRakat > 0) extra('sunnah_after', sunnahAfterRakat),
    if (witrRakat > 0) extra('witr', witrRakat),
  ];
}

List<PrayerWidgetPartSnapshot> buildCurrentPrayerParts({
  required AppLocalizations l10n,
  required String prayerLabel,
  required PrayerLog log,
  required bool isCurrentFardActive,
  String idPrefix = '',
  String? dateIso,
}) {
  final templates = prayerPartTemplates(
    l10n: l10n,
    prayerKey: log.prayerName,
    prayerLabel: prayerLabel,
    isJumuah: log.isJumuah,
    fardRakat: log.fardRakat,
    sunnahBeforeRakat: log.sunnahBeforeRakat,
    sunnahAfterRakat: log.sunnahAfterRakat,
    witrRakat: log.witrRakat,
    idPrefix: idPrefix,
    dateIso: dateIso,
  );

  return [
    for (final part in templates)
      switch (part.type) {
        'fard' => part.copyWith(
          status: _fardPartStatus(log),
          isActionEnabled: isCurrentFardActive && !_isFardComplete(log),
        ),
        'sunnah_before' => part.copyWith(
          status: log.sunnahBeforeStatus,
          isActionEnabled:
              isCurrentFardActive &&
              log.sunnahBeforeStatus != SunnahStatus.prayed.value,
        ),
        'sunnah_after' => part.copyWith(
          status: log.sunnahAfterStatus,
          isActionEnabled:
              isCurrentFardActive &&
              log.sunnahAfterStatus != SunnahStatus.prayed.value,
        ),
        'witr' => part.copyWith(
          status: log.witrStatus,
          isActionEnabled:
              isCurrentFardActive && log.witrStatus != WitrStatus.prayed.value,
        ),
        _ => part,
      },
  ];
}

/// One entry per prayer window of [times]' day, each with the actions that
/// can be marked during it.
///
/// The night windows carry Isha's actions because Isha and Witr remain valid
/// until Fajr: the evening one (after the Islamic midnight) today's Isha, and
/// the early-morning one (midnight until Fajr) the previous day's Isha from
/// [previousDayLogs], tagged with [previousDateIso].
List<PrayerWidgetPrayerSnapshot> buildPrayerDaySnapshots({
  required AppLocalizations l10n,
  required String localeCode,
  required DailyPrayerTimes times,
  required DailyPrayerTimes? tomorrowTimes,
  DailyPrayerTimes? yesterdayTimes,
  required List<PrayerLog> logs,
  List<PrayerLog> previousDayLogs = const [],
  String? previousDateIso,
}) {
  final windows = const PrayerWindowResolver()
      .resolveWindows(times, tomorrowTimes, yesterdayTimes)
      .toList();
  // The early-morning night window is the one that ends at today's Fajr
  // (it starts at last night's Islamic midnight, before 00:00). Compare
  // instants: a TZDateTime is never `==` to a plain DateTime.
  final fajrToday = prayerWallClockDateTime(
    date: AppDateUtils.dateOnly(times.date),
    time: times.fajr,
    timezone: times.timezone,
  );

  return windows.map((window) {
    final prayerKey = window.type.name;
    var log = _logForPrayer(logs, prayerKey);
    var prayerLabel = log?.isJumuah == true
        ? l10n.jumuah
        : prayerWidgetWindowLabel(l10n, window.type, prayerKey);
    var partsLabel = prayerLabel;
    var idPrefix = '';
    String? partsDateIso;

    if (window.type == PrayerWindowType.tahajjudNight) {
      final isEarlyMorning = !window.endTime.isAfter(fajrToday);
      final ishaLog = isEarlyMorning
          ? (previousDateIso == null
                ? null
                : _logForPrayer(previousDayLogs, PrayerWindowType.isha.name))
          : _logForPrayer(logs, PrayerWindowType.isha.name);
      if (ishaLog != null) {
        log = ishaLog;
        prayerLabel = prayerWidgetNightIshaLabel(l10n);
        partsLabel = l10n.prayerIsha;
        if (isEarlyMorning) {
          idPrefix = prayerWidgetPreviousDayPartPrefix;
          partsDateIso = previousDateIso;
        }
      }
    }

    return PrayerWidgetPrayerSnapshot(
      prayerKey: prayerKey,
      prayerLabel: prayerLabel,
      startText: AppTimeFormatter.formatDateTime(window.startTime, localeCode),
      endText: AppTimeFormatter.formatDateTime(window.shownEnd, localeCode),
      startMillis: window.startTime.millisecondsSinceEpoch,
      endMillis: window.endTime.millisecondsSinceEpoch,
      waqtEndMillis: window.shownEnd.millisecondsSinceEpoch,
      isJumuah: log?.isJumuah ?? false,
      parts: log == null
          ? const []
          : buildCurrentPrayerParts(
              l10n: l10n,
              prayerLabel: partsLabel,
              log: log,
              isCurrentFardActive: true,
              idPrefix: idPrefix,
              dateIso: partsDateIso,
            ),
    );
  }).toList();
}

List<PrayerFardStatusSnapshot> buildTodayFardStatuses({
  required AppLocalizations l10n,
  required List<PrayerLog> logs,
  required String? currentPrayerKey,
}) {
  return sortPrayerLogs(logs).map((log) {
    return PrayerFardStatusSnapshot(
      prayerKey: log.prayerName,
      shortLabel: prayerWidgetShortLabel(l10n, log.prayerName),
      status: _fardPartStatus(log),
      isCurrent: currentPrayerKey == log.prayerName,
    );
  }).toList();
}

String prayerWidgetShortLabel(AppLocalizations l10n, String prayerName) {
  final isBn = l10n.localeName == 'bn';
  return switch (prayerName) {
    'fajr' => isBn ? 'ফ' : 'F',
    'dhuhr' => isBn ? 'য' : 'D',
    'asr' => isBn ? 'আ' : 'A',
    'maghrib' => isBn ? 'মা' : 'M',
    'isha' => isBn ? 'ই' : 'I',
    _ => prayerName,
  };
}

String _effectiveLocaleCode(AppLocalizations l10n) {
  final code = l10n.localeName;
  return code.isEmpty ? 'en' : code;
}

String _dateIso(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

PrayerLog? _logForPrayer(List<PrayerLog> logs, String prayerKey) {
  for (final log in logs) {
    if (log.prayerName == prayerKey) return log;
  }
  return null;
}

String _partLabel(AppLocalizations l10n, String type, int rakat) {
  return switch (type) {
    'sunnah_before' => l10n.sunnahBeforeRakat(rakat),
    'sunnah_after' => l10n.sunnahAfterRakat(rakat),
    'witr' => l10n.witrRakat(rakat),
    _ => l10n.fard,
  };
}

String _fardPartStatus(PrayerLog log) {
  if (log.isJumuah) {
    final status = jumuahStatusFromValue(log.jumuahStatus);
    return switch (status) {
      JumuahStatus.prayedJumuah || JumuahStatus.prayedDhuhrInstead => 'jamaah',
      JumuahStatus.missed => FardStatus.missed.value,
      JumuahStatus.excused => FardStatus.excused.value,
      JumuahStatus.notMarked => FardStatus.notMarked.value,
    };
  }

  if (log.fardStatus == FardStatus.prayed.value) {
    if (log.punctualityStatus == PunctualityStatus.lateWithinTime.value) {
      return 'late';
    }
    if (log.jamaatStatus == JamaatStatus.congregation.value) {
      return 'jamaah';
    }
    if (log.jamaatStatus == JamaatStatus.congregationMasbuq.value) {
      return 'masbuq';
    }
    // Alone, or a woman's prayer (congregation does not apply).
    if (log.jamaatStatus == JamaatStatus.alone.value ||
        log.jamaatStatus == JamaatStatus.notApplicable.value) {
      return 'awal';
    }
  }
  return log.fardStatus;
}

bool _isFardComplete(PrayerLog log) {
  if (log.isJumuah) {
    final status = jumuahStatusFromValue(log.jumuahStatus);
    return status == JumuahStatus.prayedJumuah ||
        status == JumuahStatus.prayedDhuhrInstead;
  }
  return log.fardStatus == FardStatus.prayed.value ||
      log.fardStatus == FardStatus.kaza.value ||
      log.fardStatus == FardStatus.excused.value;
}

String _fardActionLabel({
  required AppLocalizations l10n,
  required String displayLabel,
  required PrayerWindow? activeFardWindow,
  required String nextPrayerLabel,
  required String nextPrayerTimeText,
  required List<PrayerWidgetPartSnapshot> parts,
}) {
  final fardPart = parts.firstWhereOrNull((part) => part.isPrimary);
  if (fardPart?.status == FardStatus.prayed.value) {
    return fardPart?.completedActionLabel ?? '$displayLabel ✓';
  }
  if (activeFardWindow == null) {
    return '${l10n.homeNextPrayer}: $nextPrayerLabel $nextPrayerTimeText';
  }
  return '${l10n.prayed} $displayLabel';
}

String prayerWidgetWindowLabel(
  AppLocalizations l10n,
  PrayerWindowType? type,
  String fallbackKey,
) {
  if (type == null) {
    return fallbackKey.isEmpty ? l10n.prayer : fallbackKey;
  }

  return switch (type) {
    PrayerWindowType.fajr => l10n.prayerFajr,
    PrayerWindowType.forbiddenSunrise => l10n.prayerWindowForbiddenSunrise,
    PrayerWindowType.ishraq => l10n.prayerWindowIshraq,
    PrayerWindowType.chasht => l10n.prayerWindowChasht,
    PrayerWindowType.forbiddenZawal => l10n.prayerWindowForbiddenZawal,
    PrayerWindowType.dhuhr => l10n.prayerDhuhr,
    PrayerWindowType.asr => l10n.prayerAsr,
    PrayerWindowType.forbiddenSunset => l10n.prayerWindowForbiddenSunset,
    PrayerWindowType.maghrib => l10n.prayerMaghrib,
    PrayerWindowType.isha => l10n.prayerIsha,
    PrayerWindowType.tahajjudNight => l10n.prayerWindowTahajjudNight,
  };
}

extension _FirstWhereOrNull<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T value) test) {
    for (final value in this) {
      if (test(value)) return value;
    }
    return null;
  }
}

String _hexColor(Color color) {
  final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${value.substring(2)}';
}
