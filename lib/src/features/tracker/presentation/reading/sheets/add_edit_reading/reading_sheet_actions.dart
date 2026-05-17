import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';

class ReadingSheetActions extends StatelessWidget {
  const ReadingSheetActions({
    required this.saving,
    required this.onCancel,
    required this.onSave,
    super.key,
  });

  final bool saving;
  final VoidCallback? onCancel;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: saving ? null : onCancel,
            child: Text(l10n.cancel),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: FilledButton(
            onPressed: saving ? null : onSave,
            child: Text(l10n.save),
          ),
        ),
      ],
    );
  }
}
