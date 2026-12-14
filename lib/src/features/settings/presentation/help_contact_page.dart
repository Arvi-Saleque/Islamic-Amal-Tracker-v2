import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_links.dart';
import '../../app_guide/presentation/app_guide_screen.dart';
import 'settings_expansion_pages.dart';
import 'widgets/settings_list.dart';

/// "প্রশ্নোত্তর ও যোগাযোগ": FAQ and contact / feedback (Settings →
/// সাহায্য). "Support the app" has its own row on the Settings home.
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
          ],
        ),
      ],
    );
  }
}

/// "কীভাবে ব্যবহার করবেন": the in-app video guide and the full guide on
/// the website, behind one Settings row (they were two rows before).
class HowToUsePage extends StatelessWidget {
  const HowToUsePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return SettingsPlainScaffold(
      title: l10n.settingsHowToUseTitle,
      children: [
        SettingsGroup(
          children: [
            SettingsRow(
              icon: Icons.menu_book_rounded,
              iconColor: tokens.primaryAccent,
              title: l10n.settingsAppGuideTitle,
              subtitle: l10n.settingsAppGuideSubtitle,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AppGuideScreen()),
              ),
            ),
            SettingsRow(
              icon: Icons.open_in_new_rounded,
              iconColor: tokens.primaryAccent,
              title: l10n.webGuideTitle,
              subtitle: l10n.webGuideSubtitle,
              onTap: () => openWebGuide(context),
            ),
          ],
        ),
      ],
    );
  }
}
