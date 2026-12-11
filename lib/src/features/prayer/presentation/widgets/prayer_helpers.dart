import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../data/prayer_location_service.dart';
import '../../data/prayer_settings_saver.dart';
import '../../domain/prayer_gender.dart';

int prayerOrder(String prayerName) {
  return switch (prayerName) {
    'fajr' => 1,
    'dhuhr' => 2,
    'asr' => 3,
    'maghrib' => 4,
    'isha' => 5,
    _ => 99,
  };
}

String shortPrayerDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String longPrayerDate(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context);
  final formatted = intl.DateFormat.yMMMMEEEEd(l10n.localeName).format(date);
  return AppTimeFormatter.localizeDigits(formatted, l10n.localeName);
}

/// A prayer's name; Dhuhr is "জুমুয়া" when [jumuah] (a brother's Friday).
String prayerNameLabel(
  AppLocalizations l10n,
  String prayerName, {
  bool jumuah = false,
}) {
  if (jumuah && prayerName == 'dhuhr') return l10n.jumuah;
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => prayerName,
  };
}

FardStatus fardStatusFromValue(String value) {
  return FardStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => FardStatus.notMarked,
  );
}

JumuahStatus jumuahStatusFromValue(String value) {
  return JumuahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JumuahStatus.notMarked,
  );
}

FardStatus displayStatusForLog(PrayerLog log) {
  if (!log.isJumuah) {
    return fardStatusFromValue(log.fardStatus);
  }

  return switch (jumuahStatusFromValue(log.jumuahStatus)) {
    JumuahStatus.prayedJumuah ||
    JumuahStatus.prayedDhuhrInstead => FardStatus.prayed,
    JumuahStatus.missed => FardStatus.missed,
    JumuahStatus.excused => FardStatus.excused,
    JumuahStatus.notMarked => FardStatus.notMarked,
  };
}

bool isPrayerCompleted(PrayerLog log) {
  if (log.isJumuah) {
    final status = jumuahStatusFromValue(log.jumuahStatus);
    return status == JumuahStatus.prayedJumuah ||
        status == JumuahStatus.prayedDhuhrInstead;
  }

  return log.fardStatus == FardStatus.prayed.value;
}

bool isPrayerKaza(PrayerLog log) {
  return !log.isJumuah && log.fardStatus == FardStatus.kaza.value;
}

bool isPrayerMissed(PrayerLog log) {
  if (log.isJumuah) {
    return jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.missed;
  }

  return log.fardStatus == FardStatus.missed.value;
}

bool isPrayerInCongregation(PrayerLog log) {
  if (log.isJumuah) {
    return jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.prayedJumuah;
  }

  return log.fardStatus == FardStatus.prayed.value &&
      isCongregationStatus(log.jamaatStatus);
}

/// A fard prayed at the start of its time (alone or, for a woman, with
/// congregation not applying); not Jumu'ah.
bool isPrayerOnTime(PrayerLog log) =>
    !log.isJumuah &&
    log.fardStatus == FardStatus.prayed.value &&
    log.punctualityStatus == PunctualityStatus.onTime.value;

PunctualityStatus punctualityStatusFromValue(String value) {
  return PunctualityStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => PunctualityStatus.notApplicable,
  );
}

JamaatStatus jamaatStatusFromValue(String value) {
  return JamaatStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => JamaatStatus.notApplicable,
  );
}

SunnahStatus sunnahStatusFromValue(String value) {
  return SunnahStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => SunnahStatus.notMarked,
  );
}

WitrStatus witrStatusFromValue(String value) {
  return WitrStatus.values.firstWhere(
    (status) => status.value == value,
    orElse: () => WitrStatus.notMarked,
  );
}

String sunnahStatusLabel(AppLocalizations l10n, SunnahStatus status) {
  return switch (status) {
    SunnahStatus.prayed => l10n.prayed,
    SunnahStatus.missed => l10n.missed,
    SunnahStatus.notMarked => l10n.pending,
    SunnahStatus.notApplicable => l10n.notApplicable,
  };
}

String witrStatusLabel(AppLocalizations l10n, WitrStatus status) {
  return switch (status) {
    WitrStatus.prayed => l10n.prayed,
    WitrStatus.missed => l10n.missed,
    WitrStatus.notMarked => l10n.pending,
    WitrStatus.notApplicable => l10n.notApplicable,
  };
}

Color prayerStatusColor(BuildContext context, FardStatus status) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return switch (status) {
    FardStatus.prayed => tokens.prayer,
    FardStatus.kaza => tokens.warning,
    FardStatus.missed => colorScheme.error,
    FardStatus.excused => colorScheme.onSurfaceVariant,
    FardStatus.notMarked => colorScheme.onSurfaceVariant,
  };
}

IconData prayerStatusIcon(FardStatus status) {
  return switch (status) {
    FardStatus.prayed => Icons.check_rounded,
    FardStatus.kaza => Icons.schedule_rounded,
    FardStatus.missed => Icons.close_rounded,
    FardStatus.excused => Icons.remove_rounded,
    FardStatus.notMarked => Icons.circle_outlined,
  };
}

List<PrayerLog> sortPrayerLogs(List<PrayerLog> logs) {
  final sorted = [...logs];
  sorted.sort(
    (a, b) => prayerOrder(a.prayerName).compareTo(prayerOrder(b.prayerName)),
  );
  return sorted;
}

String? effectiveExpandedId(List<PrayerLog> logs, String? selectedLogId) {
  if (logs.isEmpty) {
    return null;
  }

  if (selectedLogId == '_closed_') {
    return '_closed_';
  }

  if (selectedLogId != null && logs.any((log) => log.id == selectedLogId)) {
    return selectedLogId;
  }

  final firstPending = logs.where(
    (log) =>
        displayStatusForLog(log) == FardStatus.notMarked ||
        (log.isJumuah &&
            jumuahStatusFromValue(log.jumuahStatus) == JumuahStatus.notMarked),
  );
  return firstPending.isNotEmpty ? firstPending.first.id : logs.first.id;
}

String getLocalizedError(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);

  if (error is PrayerSettingsException) {
    return PrayerSettingsLocalizer.errorLabel(context, error.type);
  }

  if (error is PrayerLocationException) {
    switch (error.error) {
      case PrayerLocationError.locationServicesDisabled:
        return l10n.locationServicesDisabled;
      case PrayerLocationError.permissionDenied:
        return l10n.locationPermissionDenied;
      case PrayerLocationError.permissionDeniedForever:
        return l10n.locationPermissionDeniedForever;
      case PrayerLocationError.locationTimeout:
        // A GPS timeout has nothing to do with internet; prayer times are
        // calculated on the device.
        return l10n.locationTimeout;
    }
  }

  return l10n.prayerTimesErrorGeneric;
}
