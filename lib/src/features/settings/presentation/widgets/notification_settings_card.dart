import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../strong_alarm_readiness_screen.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';

class NotificationSettingsCard extends StatelessWidget {
  const NotificationSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: l10n.settingsRemindersTitle,
      description: l10n.settingsRemindersDescription,
      child: Column(
        children: [
          SettingsActionTile(
            icon: Icons.notifications_active_outlined,
            title: l10n.settingsRemindersManageTitle,
            subtitle: l10n.settingsRemindersDescription,
            accent: tokens.settingsAccent,
            onTap: () {
              context.go('/reminders');
            },
          ),
          Divider(color: tokens.borderColor),
          SettingsActionTile(
            icon: Icons.alarm_on_rounded,
            title: l10n.strongAlarm_reliabilitySettingsTitle,
            subtitle: l10n.strongAlarm_reliabilitySettingsDescription,
            accent: tokens.warningColor,
            onTap: () {
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                backgroundColor: Colors.transparent,
                builder: (_) => FractionallySizedBox(
                  heightFactor: 0.92,
                  child: ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(tokens.panelRadius),
                    ),
                    child: const StrongAlarmReadinessScreen(),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
