import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class SettingsDetailScaffold extends StatelessWidget {
  const SettingsDetailScaffold({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
    super.key,
    this.accent,
    this.onRefresh,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;
  final Color? accent;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: onRefresh,
      header: PremiumScreenHeader(
        title: title,
        subtitle: subtitle,
        icon: icon,
        accent: accent ?? tokens.primaryAccent,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          style: IconButton.styleFrom(
            backgroundColor: tokens.cardBackgroundSoft,
            foregroundColor: tokens.textPrimary,
          ),
        ),
      ),
      children: children,
    );
  }
}
