import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class ReadingListTitle extends StatelessWidget {
  const ReadingListTitle({required this.onAddPressed, super.key});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumSectionTitle(
      label: l10n.readingList,
      trailing: IconButton(
        onPressed: onAddPressed,
        icon: Icon(Icons.add_circle_rounded, color: tokens.readingAccent),
        tooltip: l10n.addReading,
      ),
    );
  }
}
