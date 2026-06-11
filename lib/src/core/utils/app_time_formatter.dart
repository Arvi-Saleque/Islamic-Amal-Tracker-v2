import 'package:flutter/material.dart' show TimeOfDay;
import 'package:intl/intl.dart';
import '../localization/generated/app_localizations.dart';

class AppTimeFormatter {
  static String formatDateTime(DateTime dt, [String? locale]) {
    return DateFormat.jm(locale).format(dt);
  }

  static String formatTimeOfDay(TimeOfDay tod, [String? locale]) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, tod.hour, tod.minute);
    return DateFormat.jm(locale).format(dt);
  }

  static String formatRange(DateTime start, DateTime end, [String? locale]) {
    return '${formatDateTime(start, locale)} - ${formatDateTime(end, locale)}';
  }

  static String localizeDigits(String text, String locale) {
    if (!locale.startsWith('bn')) return text;
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const bengali = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    for (int i = 0; i < english.length; i++) {
      text = text.replaceAll(english[i], bengali[i]);
    }
    return text;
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
