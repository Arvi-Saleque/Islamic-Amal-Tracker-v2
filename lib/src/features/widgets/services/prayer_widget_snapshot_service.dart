import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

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
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/domain/prayer_window_resolver.dart';
import '../../prayer/presentation/widgets/prayer_helpers.dart';
import '../models/prayer_widget_snapshot.dart';

final prayerWidgetSnapshotServiceProvider =
    Provider<PrayerWidgetSnapshotService>(
      (ref) => PrayerWidgetSnapshotService(ref),
    );

class PrayerWidgetSnapshotService {
  PrayerWidgetSnapshotService(this._ref);

  static const snapshotKey = 'current_prayer_widget_snapshot_json';
  static const androidWidgetQualifiedName =
      'com.amaltracker.app.widgets.CurrentPrayerWidgetProvider';

  final Ref _ref;

  Future<void> refreshSnapshot() async {
    if (!Platform.isAndroid) return;

    final l10n = await loadBackgroundL10n(_ref.read(appDatabaseProvider));
    final now = DateTime.now();
    final today = AppDateUtils.dateOnly(now);
    final localeCode = _effectiveLocaleCode(l10n);
    final selectedTheme = _ref.read(themeControllerProvider);
    final themeMode = selectedTheme.name;
    final tokens = AppTheme.tokensForPreset(selectedTheme);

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
        await _saveSnapshot(
          _fallbackSnapshot(
            l10n: l10n,
            localeCode: localeCode,
            themeMode: themeMode,
            tokens: tokens,
            now: now,
            message: l10n.prayerTimesNotConfiguredTitle,
          ),
        );
        return;
      }

      final todayTimesResult = await _ref.read(
        prayerTimesProvider(today).future,
      );
      if (todayTimesResult == null) {
        await _saveSnapshot(
          _fallbackSnapshot(
            l10n: l10n,
            localeCode: localeCode,
            themeMode: themeMode,
            tokens: tokens,
            now: now,
            message: l10n.homePrayerTimesOfflineUnavailable,
          ),
        );
        return;
      }

      final tomorrow = today.add(const Duration(days: 1));
      final tomorrowTimes = await _readTomorrowTimes(tomorrow);
      final logs = await _ref
          .read(prayerRepositoryProvider)
          .getPrayerLogsForDate(today);

      await _saveSnapshot(
        _buildSnapshot(
          l10n: l10n,
          localeCode: localeCode,
          themeMode: themeMode,
          tokens: tokens,
          now: now,
          times: todayTimesResult.times,
          tomorrowTimes: tomorrowTimes,
          logs: logs,
        ),
      );
    } catch (_) {
      await _saveSnapshot(
        _fallbackSnapshot(
          l10n: l10n,
          localeCode: localeCode,
          themeMode: themeMode,
          tokens: tokens,
          now: now,
          message: l10n.homePrayerTimesUnableToLoad,
        ),
      );
    }
  }

  Future<DailyPrayerTimes?> _readTomorrowTimes(DateTime tomorrow) async {
    try {
      final result = await _ref.read(prayerTimesProvider(tomorrow).future);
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
    required DateTime now,
    required DailyPrayerTimes times,
    required DailyPrayerTimes? tomorrowTimes,
    required List<PrayerLog> logs,
  }) {
    const resolver = PrayerWindowResolver();
    final currentWindow = resolver.resolveCurrentWindow(
      times,
      now,
      tomorrowTimes,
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
        : _windowLabel(l10n, displayWindow?.type, displayKey);
    String displayStart = '--';
    String displayEnd = '';

    if (displayWindow != null) {
      final difference = displayWindow.endTime.difference(now);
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
          displayWindow.endTime,
          localeCode,
        );
      }
    }
    final prayers = buildPrayerDaySnapshots(
      l10n: l10n,
      localeCode: localeCode,
      times: times,
      tomorrowTimes: tomorrowTimes,
      logs: logs,
    );
    final parts = activeFardWindow == null || activeLog == null
        ? <PrayerWidgetPartSnapshot>[]
        : buildCurrentPrayerParts(
            l10n: l10n,
            prayerLabel: displayLabel,
            log: activeLog,
            isCurrentFardActive: true,
          );

    final nextPrayerLabel = _windowLabel(l10n, nextFard?.type, '');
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
        final label = _windowLabel(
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

    return PrayerWidgetSnapshot(
      localeCode: localeCode,
      themeMode: themeMode,
      bgColor: _hexColor(tokens.cardBackground),
      primaryTextColor: _hexColor(tokens.textPrimary),
      secondaryTextColor: _hexColor(tokens.textSecondary),
      accentColor: _hexColor(tokens.prayerAccent),
      borderColor: _hexColor(tokens.borderColor),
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
      fardLabel: l10n.localeName == 'bn' ? l10n.fard : 'FARD',
      extraLabel: l10n.localeName == 'bn' ? 'অতিরিক্ত' : 'EXTRA',
      missedLabel: l10n.localeName == 'bn' ? l10n.missed : 'MISSED',
      noneLabel: l10n.none,
      jamaahShortLabel: _jamaahShortLabel(l10n),
      awalShortLabel: _awalShortLabel(l10n),
      lateShortLabel: _lateShortLabel(l10n),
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
    required DateTime now,
    required String message,
  }) {
    return PrayerWidgetSnapshot(
      localeCode: localeCode,
      themeMode: themeMode,
      bgColor: _hexColor(tokens.cardBackground),
      primaryTextColor: _hexColor(tokens.textPrimary),
      secondaryTextColor: _hexColor(tokens.textSecondary),
      accentColor: _hexColor(tokens.prayerAccent),
      borderColor: _hexColor(tokens.borderColor),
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
      fardLabel: l10n.localeName == 'bn' ? l10n.fard : 'FARD',
      extraLabel: l10n.localeName == 'bn' ? 'অতিরিক্ত' : 'EXTRA',
      missedLabel: l10n.localeName == 'bn' ? l10n.missed : 'MISSED',
      noneLabel: l10n.none,
      jamaahShortLabel: _jamaahShortLabel(l10n),
      awalShortLabel: _awalShortLabel(l10n),
      lateShortLabel: _lateShortLabel(l10n),
      currentParts: const [],
      prayers: const [],
      todayFardStatuses: const [],
      missedPrayersText: '',
      snapshotDateIso: _dateIso(AppDateUtils.dateOnly(now)),
      lastUpdatedIso: now.toIso8601String(),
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

String _jamaahShortLabel(AppLocalizations l10n) {
  final isBn = l10n.localeName == 'bn';
  return isBn ? 'জা' : 'J';
}

String _awalShortLabel(AppLocalizations l10n) {
  final isBn = l10n.localeName == 'bn';
  return isBn ? 'আ' : 'A';
}

String _lateShortLabel(AppLocalizations l10n) {
  final isBn = l10n.localeName == 'bn';
  return isBn ? 'লে' : 'L';
}

String _compactPrayerPartLabel(
  AppLocalizations l10n,
  String type,
  bool completed,
) {
  final symbol = completed ? '✓' : '○';
  switch (type) {
    case 'sunnah_before':
      return '${l10n.widgetBeforeShort} $symbol';
    case 'sunnah_after':
      return '${l10n.widgetAfterShort} $symbol';
    case 'witr':
      return '${l10n.widgetWitrShort} $symbol';
    default:
      return symbol;
  }
}

List<PrayerWidgetPartSnapshot> buildCurrentPrayerParts({
  required AppLocalizations l10n,
  required String prayerLabel,
  required PrayerLog log,
  required bool isCurrentFardActive,
}) {
  final prayerKey = log.prayerName;
  final parts = <PrayerWidgetPartSnapshot>[];

  if (log.sunnahBeforeRakat > 0) {
    final label = _partLabel(l10n, 'sunnah_before', log.sunnahBeforeRakat);
    parts.add(
      PrayerWidgetPartSnapshot(
        id: '${prayerKey}_sunnah_before',
        prayerKey: prayerKey,
        type: 'sunnah_before',
        label: label,
        rakat: log.sunnahBeforeRakat,
        status: log.sunnahBeforeStatus,
        compactActionLabel: _compactPrayerPartLabel(
          l10n,
          'sunnah_before',
          false,
        ),
        compactCompletedLabel: _compactPrayerPartLabel(
          l10n,
          'sunnah_before',
          true,
        ),
        actionLabel: label,
        completedActionLabel: '$label ✓',
        isPrimary: false,
        isActionEnabled:
            isCurrentFardActive &&
            log.sunnahBeforeStatus != SunnahStatus.prayed.value,
      ),
    );
  }

  parts.add(
    PrayerWidgetPartSnapshot(
      id: '${prayerKey}_fard',
      prayerKey: prayerKey,
      type: 'fard',
      label: log.isJumuah ? l10n.jumuah : l10n.fard,
      rakat: log.fardRakat,
      status: _fardPartStatus(log),
      compactActionLabel: l10n.widgetMarkFard,
      compactCompletedLabel: l10n.widgetFardDone,
      actionLabel: '${l10n.prayed} $prayerLabel',
      completedActionLabel: '$prayerLabel ✓',
      isPrimary: true,
      isActionEnabled: isCurrentFardActive && !_isFardComplete(log),
    ),
  );

  if (log.sunnahAfterRakat > 0) {
    final label = _partLabel(l10n, 'sunnah_after', log.sunnahAfterRakat);
    parts.add(
      PrayerWidgetPartSnapshot(
        id: '${prayerKey}_sunnah_after',
        prayerKey: prayerKey,
        type: 'sunnah_after',
        label: label,
        rakat: log.sunnahAfterRakat,
        status: log.sunnahAfterStatus,
        compactActionLabel: _compactPrayerPartLabel(
          l10n,
          'sunnah_after',
          false,
        ),
        compactCompletedLabel: _compactPrayerPartLabel(
          l10n,
          'sunnah_after',
          true,
        ),
        actionLabel: label,
        completedActionLabel: '$label ✓',
        isPrimary: false,
        isActionEnabled:
            isCurrentFardActive &&
            log.sunnahAfterStatus != SunnahStatus.prayed.value,
      ),
    );
  }

  if (log.witrRakat > 0) {
    final label = _partLabel(l10n, 'witr', log.witrRakat);
    parts.add(
      PrayerWidgetPartSnapshot(
        id: '${prayerKey}_witr',
        prayerKey: prayerKey,
        type: 'witr',
        label: label,
        rakat: log.witrRakat,
        status: log.witrStatus,
        compactActionLabel: _compactPrayerPartLabel(l10n, 'witr', false),
        compactCompletedLabel: _compactPrayerPartLabel(l10n, 'witr', true),
        actionLabel: label,
        completedActionLabel: '$label ✓',
        isPrimary: false,
        isActionEnabled:
            isCurrentFardActive && log.witrStatus != WitrStatus.prayed.value,
      ),
    );
  }

  return parts;
}

List<PrayerWidgetPrayerSnapshot> buildPrayerDaySnapshots({
  required AppLocalizations l10n,
  required String localeCode,
  required DailyPrayerTimes times,
  required DailyPrayerTimes? tomorrowTimes,
  required List<PrayerLog> logs,
}) {
  final windows = const PrayerWindowResolver()
      .resolveWindows(times, tomorrowTimes)
      .toList();

  return windows.map((window) {
    final prayerKey = window.type.name;
    final log = _logForPrayer(logs, prayerKey);
    final prayerLabel = log?.isJumuah == true
        ? l10n.jumuah
        : _windowLabel(l10n, window.type, prayerKey);

    return PrayerWidgetPrayerSnapshot(
      prayerKey: prayerKey,
      prayerLabel: prayerLabel,
      startText: AppTimeFormatter.formatDateTime(window.startTime, localeCode),
      endText: AppTimeFormatter.formatDateTime(window.endTime, localeCode),
      startMillis: window.startTime.millisecondsSinceEpoch,
      endMillis: window.endTime.millisecondsSinceEpoch,
      isJumuah: log?.isJumuah ?? false,
      parts: log == null
          ? const []
          : buildCurrentPrayerParts(
              l10n: l10n,
              prayerLabel: prayerLabel,
              log: log,
              isCurrentFardActive: true,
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
    if (log.jamaatStatus == JamaatStatus.alone.value) {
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

String _windowLabel(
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

String _hexColor(Color color) {
  final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${value.substring(2)}';
}

extension _FirstWhereOrNull<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T value) test) {
    for (final value in this) {
      if (test(value)) return value;
    }
    return null;
  }
}
