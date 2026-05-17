import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

int dhikrTargetFor(TrackerItem item, DhikrLog? log) {
  return log?.targetCount ?? item.targetValue?.round() ?? 0;
}

String shortDhikrDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String longDhikrDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
}

IconData dhikrIconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.motion_photos_on_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    _ => Icons.motion_photos_on_rounded,
  };
}

TrackerItem? effectiveSelectedDhikrItem(
  List<TrackerItem> items,
  String? itemId,
) {
  if (items.isEmpty) {
    return null;
  }
  if (itemId != null) {
    for (final item in items) {
      if (item.id == itemId) {
        return item;
      }
    }
  }
  return items.first;
}

TrackerCategory? findDhikrCategory(
  List<TrackerCategory> categories,
  String id,
) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}
