import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../domain/life_category.dart';
import '../domain/plan_block_time.dart';

/// Icons for `iconKey` values (built-in and user categories).
IconData plannerIcon(String key) => switch (key) {
  'mosque' => Icons.mosque_rounded,
  'school' => Icons.school_rounded,
  'build' => Icons.build_rounded,
  'work' => Icons.work_rounded,
  'fitness' => Icons.fitness_center_rounded,
  'family' => Icons.family_restroom_rounded,
  'coffee' => Icons.coffee_rounded,
  'bedtime' => Icons.bedtime_rounded,
  'book' => Icons.menu_book_rounded,
  'code' => Icons.code_rounded,
  'brush' => Icons.brush_rounded,
  'music' => Icons.headphones_rounded,
  'travel' => Icons.directions_bus_rounded,
  'shopping' => Icons.shopping_bag_rounded,
  'volunteer' => Icons.volunteer_activism_rounded,
  _ => Icons.star_rounded,
};

/// The colour of a category tone, taken from the active theme. Unknown keys
/// (e.g. from an early test build) fall back to the accent.
Color plannerColor(String key, AppThemeTokens tokens) => switch (key) {
  'soft' => tokens.secondaryAccent,
  'muted' => tokens.textMuted,
  _ => tokens.primaryAccent,
};

/// How a category looks: name, icon and colour.
class PlannerCategoryLook {
  const PlannerCategoryLook({
    required this.key,
    required this.name,
    required this.icon,
    required this.color,
    this.isCustom = false,
    this.isArchived = false,
  });

  final String key;
  final String name;
  final IconData icon;
  final Color color;
  final bool isCustom;
  final bool isArchived;
}

String defaultCategoryName(AppLocalizations l10n, LifeCategoryDefault c) =>
    switch (c) {
      LifeCategoryDefault.ibadah => l10n.plannerCatIbadah,
      LifeCategoryDefault.study => l10n.plannerCatStudy,
      LifeCategoryDefault.skill => l10n.plannerCatSkill,
      LifeCategoryDefault.work => l10n.plannerCatWork,
      LifeCategoryDefault.health => l10n.plannerCatHealth,
      LifeCategoryDefault.family => l10n.plannerCatFamily,
      LifeCategoryDefault.rest => l10n.plannerCatRest,
      LifeCategoryDefault.sleep => l10n.plannerCatSleep,
    };

/// Built-in categories first, then the user's (archived ones only when
/// [includeArchived], so old blocks still show their category).
List<PlannerCategoryLook> plannerCategoryLooks(
  AppLocalizations l10n,
  AppThemeTokens tokens,
  List<LifeCategory> custom, {
  bool includeArchived = false,
}) => [
  for (final c in LifeCategoryDefault.values)
    PlannerCategoryLook(
      key: c.key,
      name: defaultCategoryName(l10n, c),
      icon: plannerIcon(c.iconKey),
      color: plannerColor(c.colorKey, tokens),
    ),
  for (final c in custom)
    if (includeArchived || !c.isArchived)
      PlannerCategoryLook(
        key: c.id,
        name: c.name,
        icon: plannerIcon(c.iconKey),
        color: plannerColor(c.colorKey, tokens),
        isCustom: true,
        isArchived: c.isArchived,
      ),
];

PlannerCategoryLook plannerCategoryLook(
  AppLocalizations l10n,
  AppThemeTokens tokens,
  List<LifeCategory> custom,
  String key,
) {
  for (final look in plannerCategoryLooks(
    l10n,
    tokens,
    custom,
    includeArchived: true,
  )) {
    if (look.key == key) return look;
  }
  return PlannerCategoryLook(
    key: key,
    name: l10n.plannerCategory,
    icon: Icons.star_rounded,
    color: tokens.textMuted,
  );
}

String plannerPrayerName(AppLocalizations l10n, String prayer) =>
    switch (prayer) {
      'fajr' => l10n.fajr,
      'sunrise' => l10n.sunrise,
      'dhuhr' => l10n.dhuhr,
      'jumuah' => l10n.jumuah,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      _ => prayer,
    };

String plannerAnchorName(AppLocalizations l10n, PlanAnchor anchor) =>
    plannerPrayerName(l10n, anchor.value);

/// "9:30 AM" for minutes after 00:00 (wraps past midnight).
String plannerClock(int minutes, String locale) {
  final wrapped = ((minutes % 1440) + 1440) % 1440;
  return AppTimeFormatter.formatTimeOfDay(
    TimeOfDay(hour: wrapped ~/ 60, minute: wrapped % 60),
    locale,
  );
}

/// "1 h 20 min" / "১ ঘণ্টা ২০ মিনিট".
String plannerDuration(AppLocalizations l10n, int minutes) {
  final locale = l10n.localeName;
  String n(int value) => AppTimeFormatter.localizeDigits('$value', locale);
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return l10n.plannerDurationM(n(rest));
  if (rest == 0) return l10n.plannerDurationH(n(hours));
  return l10n.plannerDurationHm(n(hours), n(rest));
}

/// "Dhuhr + 20 min" style description of one end of a block.
String plannerPointLabel(AppLocalizations l10n, PlanTimePoint point) {
  if (point.isNightLastThird) return l10n.plannerNightLastThird;
  if (point.anchor == PlanAnchor.fixed) {
    return plannerClock(point.minutes, l10n.localeName);
  }
  final prayer = plannerAnchorName(l10n, point.anchor);
  final minutes = AppTimeFormatter.localizeDigits(
    '${point.minutes.abs()}',
    l10n.localeName,
  );
  if (point.minutes == 0) return l10n.plannerOffsetAt(prayer);
  return point.minutes > 0
      ? l10n.plannerOffsetAfter(prayer, minutes)
      : l10n.plannerOffsetBefore(prayer, minutes);
}

/// "Mon, Wed" style list, or "Every day" / "Except Friday".
String plannerRepeatLabel(
  AppLocalizations l10n,
  PlanRepeat repeat,
  String Function(DateTime) formatDate,
) {
  final date = repeat.onDate;
  if (date != null) return formatDate(date);
  if (repeat.weekdays.length == 7) return l10n.plannerEveryDay;
  if (repeat.weekdays.length == 6 &&
      !repeat.weekdays.contains(DateTime.friday)) {
    return l10n.plannerExceptFriday;
  }
  final names = l10n.plannerWeekdaysShort.split(',');
  final sorted = repeat.weekdays.toList()..sort();
  return sorted.map((d) => names[d - 1]).join(', ');
}
