import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DailyAmalActionsRow extends StatelessWidget {
  const DailyAmalActionsRow({
    required this.onAddPressed,
    required this.onPresetPressed,
    super.key,
  });

  final VoidCallback onAddPressed;
  final VoidCallback onPresetPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final presetButton = OutlinedButton.icon(
      onPressed: onPresetPressed,
      icon: const Icon(Icons.auto_awesome_rounded),
      label: FittedBox(child: Text(l10n.addFromPresets)),
    );
    final addButton = FilledButton.icon(
      onPressed: onAddPressed,
      icon: const Icon(Icons.add),
      label: FittedBox(child: Text(l10n.addDailyAmal)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              presetButton,
              const SizedBox(height: AppSpacing.sm),
              addButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: presetButton),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: addButton),
          ],
        );
      },
    );
  }
}
