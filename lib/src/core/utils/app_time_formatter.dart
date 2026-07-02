import 'package:flutter/material.dart' show TimeOfDay;
import 'package:intl/intl.dart';

import '../localization/generated/app_localizations.dart';
import 'app_number_formatter.dart';

class AppTimeFormatter {
  static String formatDateTime(DateTime dt, [String? locale]) {
    final resolvedLocale = locale ?? Intl.getCurrentLocale();
    final formatted = DateFormat.jm(resolvedLocale).format(dt);

    return localizeDigits(formatted, resolvedLocale);
  }

  static String formatTimeOfDay(TimeOfDay tod, [String? locale]) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);

    return formatDateTime(dt, locale);
  }

  static String formatRange(DateTime start, DateTime end, [String? locale]) {
    return '${formatDateTime(start, locale)} - '
        '${formatDateTime(end, locale)}';
  }

  static String localizeDigits(String text, String locale) {
    return AppNumberFormatter.localizeDigits(text, locale);
  }

  static String formatCountdown(
    AppLocalizations l10n,
    DateTime scheduledTime, [
    DateTime? now,
  ]) {
    final baseNow = now ?? DateTime.now();
    final remaining = scheduledTime.difference(baseNow);

    String result;

    if (remaining.isNegative) {
      result = l10n.homeCountdownCompactHoursMinutes(0, 0);
    } else {
      final hours = remaining.inHours;
      final minutes = remaining.inMinutes % 60;

      if (hours > 0) {
        result = l10n.homeCountdownCompactHoursMinutes(hours, minutes);
      } else {
        result = l10n.homeCountdownCompactMinutes(minutes);
      }
    }

    return localizeDigits(result, l10n.localeName);
  }
}
