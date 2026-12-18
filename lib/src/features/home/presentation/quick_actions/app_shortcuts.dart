import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../focus/presentation/focus_start_sheet.dart';
import '../../../focus/presentation/focus_timer_controller.dart';
import '../../../focus/presentation/focus_timer_screen.dart';
import '../../../prayer/data/jamaah_settings_repository.dart';
import '../../../prayer/presentation/jamaah_times_screen.dart';
import '../../../prayer/presentation/kaza_screen.dart';
import '../../../quran/data/quran_reader_store.dart';
import '../../../quran/presentation/quran_home_screen.dart';
import '../../../reminders/presentation/providers/reminders_providers.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../routines/presentation/providers/routine_progress_provider.dart';
import '../../../routines/presentation/widgets/routine_helpers.dart';
import '../providers/home_dashboard_provider.dart';
import '../providers/home_date_provider.dart';
import '../providers/today_dashboard_providers.dart';
import 'dhikr_reminder_home_card.dart';

/// A place in the app that Home's quick actions and the More page open as a
/// coloured circle with a progress ring.
enum AppShortcut {
  dua,
  routine,
  reminders,
  reflection,
  stats,
  focus,
  kaza,
  jamaat,
  reading,
  friends,
  durood,
  quran;

  IconData get icon => switch (this) {
    AppShortcut.dua => Icons.volunteer_activism_rounded,
    AppShortcut.routine => Icons.view_timeline_rounded,
    AppShortcut.reminders => Icons.notifications_active_rounded,
    AppShortcut.reflection => Icons.psychology_alt_rounded,
    AppShortcut.stats => Icons.analytics_rounded,
    AppShortcut.focus => Icons.timer_rounded,
    AppShortcut.kaza => Icons.history_rounded,
    AppShortcut.jamaat => Icons.groups_rounded,
    AppShortcut.reading => Icons.auto_stories_rounded,
    AppShortcut.friends => Icons.group_rounded,
    AppShortcut.durood => Icons.spa_rounded,
    AppShortcut.quran => Icons.menu_book_rounded,
  };

  Color color(AppThemeTokens tokens) => switch (this) {
    AppShortcut.dua => tokens.dua,
    AppShortcut.routine => tokens.amal,
    AppShortcut.reminders => tokens.secondaryAccent,
    AppShortcut.reflection => tokens.reflectionAccent,
    AppShortcut.stats => tokens.primaryAccent,
    AppShortcut.focus => tokens.success,
    AppShortcut.kaza => tokens.warning,
    AppShortcut.jamaat => tokens.prayer,
    AppShortcut.reading => tokens.readingAccent,
    AppShortcut.friends => tokens.secondaryAccent,
    AppShortcut.durood => tokens.dhikr,
    AppShortcut.quran => tokens.primaryAccent,
  };

  String label(AppLocalizations l10n) => switch (this) {
    AppShortcut.dua => l10n.dua,
    AppShortcut.routine => l10n.routines,
    AppShortcut.reminders => l10n.reminders,
    AppShortcut.reflection => l10n.reflection,
    AppShortcut.stats => l10n.homeStatsShortcut,
    AppShortcut.focus => l10n.quickFocusLabel,
    AppShortcut.kaza => l10n.quickKazaLabel,
    AppShortcut.jamaat => l10n.quickJamaatLabel,
    AppShortcut.reading => l10n.quickReadingLabel,
    AppShortcut.friends => l10n.quickFriendsLabel,
    AppShortcut.durood => l10n.dhikrCardTitle,
    AppShortcut.quran => l10n.quran,
  };
}

/// What Home's quick actions can show (Durood & Istighfar has its own big
/// card above them).
const homeShortcutChoices = <AppShortcut>[
  AppShortcut.dua,
  AppShortcut.routine,
  AppShortcut.reminders,
  AppShortcut.reflection,
  AppShortcut.stats,
  AppShortcut.focus,
  AppShortcut.kaza,
  AppShortcut.jamaat,
  AppShortcut.reading,
  AppShortcut.friends,
];

/// Shown by default; the rest start hidden.
const homeShortcutDefaults = <AppShortcut>[
  AppShortcut.dua,
  AppShortcut.routine,
  AppShortcut.reminders,
  AppShortcut.reflection,
  AppShortcut.stats,
  AppShortcut.focus,
  AppShortcut.kaza,
  AppShortcut.jamaat,
];

/// Which quick actions Home shows, in which order. Kept on the phone only.
class HomeQuickLayout {
  const HomeQuickLayout({required this.order, required this.hidden});

  static final defaults = HomeQuickLayout(
    order: homeShortcutChoices,
    hidden: {
      for (final s in homeShortcutChoices)
        if (!homeShortcutDefaults.contains(s)) s,
    },
  );

  /// Every choice, once, in the user's order.
  final List<AppShortcut> order;
  final Set<AppShortcut> hidden;

  List<AppShortcut> get visible => [
    for (final s in order)
      if (!hidden.contains(s)) s,
  ];

  String toJson() => jsonEncode({
    'order': [for (final s in order) s.name],
    'hidden': [
      for (final s in order)
        if (hidden.contains(s)) s.name,
    ],
  });

  /// Reads a stored layout. Unknown names are dropped; choices it does not
  /// name (added in a later version) go to the end, hidden.
  static HomeQuickLayout fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return defaults;
      AppShortcut? byName(Object? name) {
        for (final s in homeShortcutChoices) {
          if (s.name == name) return s;
        }
        return null;
      }

      final order = <AppShortcut>[];
      for (final name in (map['order'] as List?) ?? const []) {
        final s = byName(name);
        if (s != null && !order.contains(s)) order.add(s);
      }
      final hidden = <AppShortcut>{
        for (final name in (map['hidden'] as List?) ?? const []) ?byName(name),
      };
      for (final s in homeShortcutChoices) {
        if (!order.contains(s)) {
          order.add(s);
          hidden.add(s);
        }
      }
      return HomeQuickLayout(order: order, hidden: hidden);
    } catch (_) {
      return defaults;
    }
  }
}

const homeQuickLayoutKey = 'home.quick_actions.layout';

final homeQuickLayoutProvider =
    NotifierProvider<HomeQuickLayoutNotifier, HomeQuickLayout>(
      HomeQuickLayoutNotifier.new,
    );

class HomeQuickLayoutNotifier extends Notifier<HomeQuickLayout> {
  @override
  HomeQuickLayout build() {
    _load();
    return HomeQuickLayout.defaults;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = HomeQuickLayout.fromJson(prefs.getString(homeQuickLayoutKey));
  }

  Future<void> save(HomeQuickLayout layout) async {
    state = layout;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(homeQuickLayoutKey, layout.toJson());
  }

  Future<void> reset() async {
    state = HomeQuickLayout.defaults;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(homeQuickLayoutKey);
  }
}

/// The ring and the line under a circle.
typedef ShortcutStatus = ({double? progress, String? text, bool highlight});

/// Live status of [shortcut]; call from a widget's build.
ShortcutStatus watchShortcutStatus(
  WidgetRef ref,
  AppLocalizations l10n,
  AppShortcut shortcut,
) {
  ShortcutStatus plain(String text) =>
      (progress: null, text: text, highlight: false);
  switch (shortcut) {
    case AppShortcut.dua:
      return plain(l10n.quickStatusDua);
    case AppShortcut.kaza:
      return plain(l10n.quickStatusKaza);
    case AppShortcut.reading:
      return plain(l10n.quickStatusReading);
    case AppShortcut.friends:
      return plain(l10n.quickStatusFriends);
    case AppShortcut.routine:
      final today = ref.watch(todayDateProvider);
      final map = ref.watch(routineProgressProvider).value;
      final view = ref.watch(routineDayViewProvider(today)).value;
      if (map == null || view == null) return plain('');
      final keys = {
        for (final block in view.plan.blocks)
          if (!block.carriedOver) ?view.timeOf(block)?.key,
      };
      final totals = overallRoutineTotals(
        map.entries.where((e) => keys.contains(e.key)).map((e) => e.value),
      );
      if (totals.total == 0) return plain(l10n.quickStatusNothing);
      final left = totals.total - totals.completed;
      return (
        progress: totals.completed / totals.total,
        text: left <= 0 ? l10n.quickStatusAllDone : l10n.quickStatusLeft(left),
        highlight: false,
      );
    case AppShortcut.reminders:
      return plain(l10n.quickStatusOn(ref.watch(activeRemindersCountProvider)));
    case AppShortcut.reflection:
      final logs = ref.watch(todayReflectionLogsProvider).value;
      if (logs == null) return plain('');
      final written = logs.isNotEmpty;
      return (
        progress: written ? 1 : 0,
        text: written ? l10n.quickStatusWritten : l10n.quickStatusNotWritten,
        highlight: false,
      );
    case AppShortcut.stats:
      final today = ref.watch(todayDateProvider);
      final value = ref.watch(homeDailyProgressProvider(today)).value;
      if (value == null) return plain('');
      return (
        progress: value,
        text: l10n.quickStatusToday((value * 100).round()),
        highlight: false,
      );
    case AppShortcut.focus:
      if (ref.watch(focusTimerProvider) != null) {
        return (progress: null, text: l10n.quickStatusRunning, highlight: true);
      }
      final today = ref.watch(todayDateProvider);
      final seconds = ref.watch(focusSecondsByDayProvider)[today] ?? 0;
      final minutes = seconds ~/ 60;
      return plain(
        minutes > 0 ? l10n.quickStatusMinutes(minutes) : l10n.quickStatusStart,
      );
    case AppShortcut.jamaat:
      final count = ref
          .watch(jamaahSettingsProvider)
          .value
          ?.regularTimes
          .length;
      if (count == null) return plain('');
      if (count == 0) return plain(l10n.quickStatusJamaatNone);
      return (
        progress: count / 5,
        text: l10n.quickStatusJamaatSet(count),
        highlight: false,
      );
    case AppShortcut.quran:
      final last = ref.watch(quranLastReadProvider).value;
      if (last == null) return plain(l10n.quickStatusStart);
      return plain(
        AppNumberFormatter.localizeDigits(
          '${last.ref.surah}:${last.ref.ayah}',
          l10n.localeName,
        ),
      );
    case AppShortcut.durood:
      final today = ref.watch(dhikrReminderTodayProvider);
      return (
        progress: today.target > 0 ? today.count / today.target : null,
        text: dhikrReminderTodayText(l10n, today),
        highlight: false,
      );
  }
}

/// Opens [shortcut]'s page.
void openShortcut(BuildContext context, WidgetRef ref, AppShortcut shortcut) {
  switch (shortcut) {
    case AppShortcut.dua:
      context.go('/dua');
    case AppShortcut.routine:
      context.go('/routines');
    case AppShortcut.reminders:
      context.go('/reminders');
    case AppShortcut.reflection:
      context.go('/reflection');
    case AppShortcut.stats:
      context.go('/stats');
    case AppShortcut.reading:
      context.go('/reading');
    case AppShortcut.friends:
      context.go('/friend-sharing');
    case AppShortcut.focus:
      if (ref.read(focusTimerProvider) != null) {
        showFocusTimerScreen(context);
      } else {
        showFocusStartSheet(context);
      }
    case AppShortcut.kaza:
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen()));
    case AppShortcut.jamaat:
      openJamaahTimes(context);
    case AppShortcut.durood:
      openDhikrReminderSettings(context);
    case AppShortcut.quran:
      openQuranHome(context);
  }
}
