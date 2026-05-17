import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class PrayerSettingsActionButtons extends StatelessWidget {
  const PrayerSettingsActionButtons({
    required this.saving,
    required this.locating,
    required this.onUseCurrentLocation,
    required this.onSave,
    super.key,
  });

  final bool saving;
  final bool locating;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: saving || locating ? null : onUseCurrentLocation,
            icon: const Icon(Icons.my_location_rounded),
            label: Text(
              locating ? l10n.fetchingLocation : l10n.useCurrentLocation,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: FilledButton.icon(
            onPressed: saving || locating ? null : onSave,
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.savePrayerTimeSettings),
          ),
        ),
      ],
    );
  }
}
