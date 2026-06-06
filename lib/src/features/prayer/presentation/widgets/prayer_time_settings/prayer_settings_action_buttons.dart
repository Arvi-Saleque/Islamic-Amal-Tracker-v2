import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class PrayerSettingsActionButtons extends StatelessWidget {
  const PrayerSettingsActionButtons({
    required this.saving,
    required this.onSave,
    super.key,
  });

  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: saving ? null : onSave,
        icon: const Icon(Icons.save_outlined),
        label: Text(l10n.savePrayerTimeSettings),
      ),
    );
  }
}
