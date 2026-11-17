import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../phone_reliability_page.dart';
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
            icon: Icons.verified_user_rounded,
            title: l10n.settingsReliabilityTitle,
            subtitle: l10n.settingsReliabilitySubtitle,
            accent: tokens.warningColor,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PhoneReliabilityPage(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
