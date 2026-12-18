import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

enum AppSection {
  today,
  prayer,
  amal,
  dhikr,
  reading,
  dua,
  reflection,
  stats,
  friendSharing,
  settings,
  reminders,
  routines,

  /// The bottom bar's "আরও" page (last: branch index = enum index).
  more;

  IconData get icon {
    return switch (this) {
      AppSection.today => Icons.today_outlined,
      AppSection.prayer => Icons.mosque_outlined,
      AppSection.amal => Icons.checklist_outlined,
      AppSection.dhikr => Icons.repeat_outlined,
      AppSection.reading => Icons.auto_stories_outlined,
      AppSection.dua => Icons.menu_book_outlined,
      AppSection.reflection => Icons.psychology_alt_outlined,
      AppSection.stats => Icons.analytics_outlined,
      AppSection.friendSharing => Icons.group_outlined,
      AppSection.settings => Icons.settings_outlined,
      AppSection.reminders => Icons.notifications_outlined,
      AppSection.routines => Icons.view_timeline_outlined,
      AppSection.more => Icons.grid_view_outlined,
    };
  }

  IconData get selectedIcon {
    return switch (this) {
      AppSection.today => Icons.today,
      AppSection.prayer => Icons.mosque,
      AppSection.amal => Icons.checklist,
      AppSection.dhikr => Icons.repeat,
      AppSection.reading => Icons.auto_stories,
      AppSection.dua => Icons.menu_book,
      AppSection.reflection => Icons.psychology_alt,
      AppSection.stats => Icons.analytics_rounded,
      AppSection.friendSharing => Icons.group_rounded,
      AppSection.settings => Icons.settings,
      AppSection.reminders => Icons.notifications_rounded,
      AppSection.routines => Icons.view_timeline_rounded,
      AppSection.more => Icons.grid_view_rounded,
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.today,
      AppSection.prayer => l10n.prayer,
      AppSection.amal => l10n.amal,
      AppSection.dhikr => l10n.dhikr,
      AppSection.reading => l10n.reading,
      AppSection.dua => l10n.quranAndDua,
      AppSection.reflection => l10n.reflection,
      AppSection.stats => l10n.statsLabel,
      AppSection.friendSharing => l10n.friendSharingLabel,
      AppSection.settings => l10n.settings,
      AppSection.reminders => l10n.reminders,
      AppSection.routines => l10n.routines,
      AppSection.more => l10n.more,
    };
  }

  String subtitle(AppLocalizations l10n) {
    return switch (this) {
      AppSection.today => l10n.todaySubtitle,
      AppSection.prayer => l10n.prayerSubtitle,
      AppSection.amal => l10n.amalSubtitle,
      AppSection.dhikr => l10n.dhikrSubtitle,
      AppSection.reading => l10n.readingSubtitle,
      AppSection.dua => l10n.quranAndDuaSubtitle,
      AppSection.reflection => l10n.reflectionSubtitle,
      AppSection.stats => l10n.statsSubtitle,
      AppSection.friendSharing => l10n.friendSharingSubtitle,
      AppSection.settings => l10n.settingsSubtitle,
      AppSection.reminders => l10n.remindersSubtitle,
      AppSection.routines => l10n.routinesSubtitle,
      AppSection.more => l10n.morePageSubtitle,
    };
  }

  Color accentColor(AppThemeTokens tokens) {
    return switch (this) {
      AppSection.today => tokens.primaryAccent,
      AppSection.prayer => tokens.prayer,
      AppSection.amal => tokens.amal,
      AppSection.dhikr => tokens.dhikr,
      AppSection.reading => tokens.readingAccent,
      AppSection.dua => tokens.dua,
      AppSection.reflection => tokens.reflectionAccent,
      AppSection.stats => tokens.primaryAccent,
      AppSection.friendSharing => tokens.secondaryAccent,
      AppSection.settings => tokens.primaryAccent,
      AppSection.reminders => tokens.secondaryAccent,
      AppSection.routines => tokens.amal,
      AppSection.more => tokens.primaryAccent,
    };
  }
}
