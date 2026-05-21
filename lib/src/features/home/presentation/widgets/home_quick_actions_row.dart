import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeQuickActionsRow extends StatelessWidget {
  const HomeQuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    const actions = [
      _QuickGridAction(
        icon: Icons.volunteer_activism_rounded, // Dua hands representation
        label: "Dua",
        subtitle: "Daily supplications",
        route: '/dua',
        badgeColor: Color(0xFFE8E0F5), // Soft elegant purple
        iconColor: Color(0xFF8E63CF), // Deep premium purple
      ),
      _QuickGridAction(
        icon: Icons.edit_note_rounded, // Pen and paper
        label: "Reflection",
        subtitle: "Write thoughts",
        route: '/reflection',
        badgeColor: Color(0xFFDCEAF9), // Soft blue
        iconColor: Color(0xFF4A7CBD), // Deep blue
      ),
      _QuickGridAction(
        icon: Icons.description_outlined, // Report sheet
        label: "Report",
        subtitle: "Weekly & monthly",
        route: '/reports',
        badgeColor: Color(0xFFFDECDA), // Soft orange
        iconColor: Color(0xFFDF802E), // Deep orange
      ),
      _QuickGridAction(
        icon: Icons.bar_chart_rounded, // Bar chart stats
        label: "Stats",
        subtitle: "Track progress",
        route: '/stats',
        badgeColor: Color(0xFFE2F4E9), // Soft green
        iconColor: Color(0xFF4E9E6D), // Deep green
      ),
      _QuickGridAction(
        icon: Icons.notifications_active_outlined, // Alarm bell
        label: "Reminder",
        subtitle: "Never miss habits",
        route: '/reminders',
        badgeColor: Color(0xFFFEE2DF), // Soft coral/red
        iconColor: Color(0xFFE65C4B), // Deep red/coral
      ),
      _QuickGridAction(
        icon: Icons.calendar_today_outlined, // Calendar routine
        label: "Routine",
        subtitle: "Plan your day",
        route: '/routines',
        badgeColor: Color(0xFFE1F5F4), // Soft teal
        iconColor: Color(0xFF38A39C), // Deep teal
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                "QUICK ACCESS",
                style: TextStyle(
                  color: Color(0xFF8C8A82),
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => context.go('/settings'),
                child: const Text(
                  "Edit",
                  style: TextStyle(
                    color: Color(0xFFD4A325), // Gold Accent
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Grid (2 rows, 3 columns)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFFFCFAF3), // Premium soft card ivory
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE6E3DA), // Soft border
              width: 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x05000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              // Left Circular Colored Icon Badge
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: action.badgeColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  action.icon,
                  color: action.iconColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),

              // Text Labels
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action.label,
                      style: const TextStyle(
                        color: Color(0xFF2E2D2A),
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
                      style: const TextStyle(
                        color: Color(0xFF8C8A82),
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
