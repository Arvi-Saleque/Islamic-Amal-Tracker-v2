import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/presentation/iam_showcase_scope.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/floating_bottom_nav_item.dart';
import '../../../shared/widgets/navigation/floating_notched_bottom_nav.dart';
import '../../focus/presentation/focus_widgets.dart';
import '../../goals/presentation/weekly_review_sync.dart';
import '../../quran/presentation/quran_ayah_reminder_sync.dart';
import '../../quran/presentation/widgets/quran_audio_mini_player.dart';
import '../../quran_journey/application/journey_reminder_sync.dart';
import '../../quran_journey/presentation/journey_reminder_lab_section.dart';
import '../../routine_times/presentation/routine_nudge_open_listener.dart';
import 'section_page.dart';

/// The 4 primary tabs always visible in the bottom bar. A dedicated "More"
/// tab opens the More page (`AppSection.more`, a full page since
/// 2026-12-15) with the remaining sections, so the bar never feels cramped. Amal is back on the bar; My Day merged into
/// Routines (user's choice, 2026-10-31; docs/notes/app_flow_plan.md).
const _primarySections = <AppSection>[
  AppSection.today,
  AppSection.prayer,
  AppSection.amal,
  AppSection.dhikr,
];

/// Sections reached from the More page: the "আরও" tab stays lit there and
/// Back returns to the More page.
const _moreSections = <AppSection>[
  AppSection.more,
  AppSection.reading,
  AppSection.dua,
  AppSection.reflection,
  AppSection.stats,
  AppSection.friendSharing,
  AppSection.reminders,
  AppSection.routines,
  AppSection.settings,
];

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return FocusTimerListener(
      child: WeeklyReviewOpenListener(
        child: QuranAyahReminderOpenListener(
          child: QuranJourneyReminderOpenListener(
            onOpen: openJourneyFromReminder,
            child: RoutineNudgeOpenListener(
              child: IamShowcaseScope(
                child: PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, result) async {
                    if (didPop) return;

                    final current =
                        AppSection.values[navigationShell.currentIndex];
                    if (current != AppSection.more &&
                        _moreSections.contains(current)) {
                      navigationShell.goBranch(AppSection.more.index);
                    } else if (navigationShell.currentIndex != 0) {
                      navigationShell.goBranch(0);
                    } else {
                      final l10n = AppLocalizations.of(context);
                      final tokens = context.tokens;
                      final shouldExit = await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            backgroundColor: tokens.elevatedCardBackground,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                tokens.cardRadius,
                              ),
                            ),
                            title: Text(
                              l10n.exitAppTitle,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            content: Text(
                              l10n.exitAppMessage,
                              style: TextStyle(color: tokens.textSecondary),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: Text(
                                  l10n.exitAppCancel,
                                  style: TextStyle(color: tokens.primaryAccent),
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(true),
                                child: Text(
                                  l10n.exitAppConfirm,
                                  style: TextStyle(color: tokens.dangerColor),
                                ),
                              ),
                            ],
                          );
                        },
                      );

                      if (shouldExit ?? false) {
                        SystemNavigator.pop();
                      }
                    }
                  },
                  // The Quran mini player sits above the bar while
                  // recitation is loaded (audio UI Scene 12).
                  child: QuranMiniPlayerScaffold(
                    body: navigationShell,
                    bottomBar: _PremiumBottomBar(
                      navigationShell: navigationShell,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumBottomBar extends StatelessWidget {
  const _PremiumBottomBar({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  int get _currentIndex => navigationShell.currentIndex;

  bool get _isOnMoreSection =>
      _moreSections.contains(AppSection.values[_currentIndex]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // If we are on a 'More' section, the 'More' tab (index 4) is active.
    final bottomNavIndex = _isOnMoreSection
        ? _primarySections.length
        : _primarySections.indexOf(AppSection.values[_currentIndex]);

    return FloatingNotchedBottomNav(
      currentIndex: bottomNavIndex == -1 ? 0 : bottomNavIndex,
      items: [
        for (final section in _primarySections)
          FloatingBottomNavItem(
            icon: section.icon,
            selectedIcon: section.selectedIcon,
            label: section.label(l10n),
            onTap: () => _goToSection(section),
          ),
        FloatingBottomNavItem(
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
          label: l10n.more,
          onTap: () => _goToSection(AppSection.more),
        ),
      ],
    );
  }

  void _goToSection(AppSection section) {
    final index = AppSection.values.indexOf(section);
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}
