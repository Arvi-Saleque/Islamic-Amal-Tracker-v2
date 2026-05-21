import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    final actions = [
      _QuickGridAction(
        icon: Icons.volunteer_activism_rounded, // Dua hands representation
        label: l10n.homeDuaTitle,
        subtitle: l10n.homeQuickActionDuaSubtitle,
        route: '/dua',
        badgeColor: tokens.duaAccent.withValues(alpha: 0.12),
        iconColor: tokens.duaAccent,
      ),
      _QuickGridAction(
        icon: Icons.edit_note_rounded, // Pen and paper
        label: l10n.homeReflectionTitle,
        subtitle: l10n.homeQuickActionReflectionSubtitle,
        route: '/reflection',
        badgeColor: tokens.reflectionAccent.withValues(alpha: 0.12),
        iconColor: tokens.reflectionAccent,
      ),
      _QuickGridAction(
        icon: Icons.description_outlined, // Report sheet
        label: l10n.homeReportsTitle,
        subtitle: l10n.homeQuickActionReportsSubtitle,
        route: '/reports',
        badgeColor: tokens.reportsAccent.withValues(alpha: 0.12),
        iconColor: tokens.reportsAccent,
      ),
      _QuickGridAction(
        icon: Icons.bar_chart_rounded, // Bar chart stats
        label: l10n.homeStatsShortcut,
        subtitle: l10n.homeQuickActionStatsSubtitle,
        route: '/stats',
        badgeColor: tokens.prayerAccent.withValues(alpha: 0.12),
        iconColor: tokens.prayerAccent,
      ),
      _QuickGridAction(
        icon: Icons.notifications_active_outlined, // Alarm bell
        label: l10n.homeRemindersTitle,
        subtitle: l10n.homeQuickActionRemindersSubtitle,
        route: '/reminders',
        badgeColor: tokens.dangerColor.withValues(alpha: 0.12),
        iconColor: tokens.dangerColor,
      ),
      _QuickGridAction(
        icon: Icons.calendar_today_outlined, // Calendar routine
        label: l10n.routines,
        subtitle: l10n.homeQuickActionRoutinesSubtitle,
        route: '/routines',
        badgeColor: tokens.successColor.withValues(alpha: 0.12),
        iconColor: tokens.successColor,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Row(
          children: [
            Text(
              l10n.homeQuickActionsTitle.toUpperCase(),
              style: TextStyle(
                color: tokens.textMuted,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: 0.6,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => context.go('/settings'),
              child: Text(
                l10n.edit,
                style: TextStyle(
                  color: tokens.primaryAccent, // Gold/Primary Accent
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Grid (2 rows, 3 columns)
        Column(
          children: [
            // Row 1
            Row(
              children: [
                Expanded(
                  child: _GridItem(
                    action: actions[0],
                    onTap: () => context.go(actions[0].route),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GridItem(
                    action: actions[1],
                    onTap: () => context.go(actions[1].route),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GridItem(
                    action: actions[2],
                    onTap: () => context.go(actions[2].route),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Row 2
            Row(
              children: [
                Expanded(
                  child: _GridItem(
                    action: actions[3],
                    onTap: () => context.go(actions[3].route),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GridItem(
                    action: actions[4],
                    onTap: () => context.go(actions[4].route),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _GridItem(
                    action: actions[5],
                    onTap: () => context.go(actions[5].route),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickGridAction {
  const _QuickGridAction({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.route,
    required this.badgeColor,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final String route;
  final Color badgeColor;
  final Color iconColor;
}

class _GridItem extends StatelessWidget {
  const _GridItem({required this.action, required this.onTap});

  final _QuickGridAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: tokens.cardBackground, // Premium soft card background
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: tokens.borderColor, // Soft border
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Row(
            children: [
              // Left Circular Colored Icon Badge
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: action.badgeColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  action.icon,
                  color: action.iconColor,
                  size: 13,
                ),
              ),
              const SizedBox(width: 5),

              // Text Labels
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action.label,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      action.subtitle,
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontWeight: FontWeight.w500,
                        fontSize: 9.5,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

