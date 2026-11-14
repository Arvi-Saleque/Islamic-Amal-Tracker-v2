import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'settings_expansion_pages.dart';
import 'widgets/settings_list.dart';

/// "প্রশ্নোত্তর ও যোগাযোগ": FAQ, contact and feedback, and helping the
/// app, in one place (Settings → সাহায্য).
class HelpContactPage extends StatelessWidget {
  const HelpContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    void open(Widget page) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    return SettingsPlainScaffold(
      title: l10n.settingsHelpContactTitle,
      children: [
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.help_outline_rounded,
              iconColor: tokens.infoColor,
              title: l10n.settingsFaqTitle,
              subtitle: l10n.settingsFaqSubtitle,
              onTap: () => open(const HelpSupportPage()),
            ),
            SettingsRow(
              icon: Icons.chat_bubble_outline_rounded,
              iconColor: tokens.infoColor,
              title: l10n.settingsContactTitle,
              subtitle: l10n.settingsContactSubtitle,
              onTap: () => open(const ContactFeedbackPage()),
            ),
            SettingsRow(
              icon: Icons.favorite_rounded,
              iconColor: tokens.primaryAccent,
              title: l10n.settingsSupportAppTitle,
              subtitle: l10n.settingsSupportAppSubtitle,
              onTap: () => open(const SupportAppPage()),
            ),
          ],
        ),
      ],
    );
  }
}
