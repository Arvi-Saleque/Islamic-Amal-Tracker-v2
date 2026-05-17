import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class DuaPersonalNoteEditor extends StatelessWidget {
  const DuaPersonalNoteEditor({
    required this.controller,
    required this.saving,
    required this.onSave,
    super.key,
  });

  final TextEditingController controller;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        PremiumTextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          labelText: l10n.personalNote,
          hintText: l10n.addPersonalNote,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: saving ? null : onSave,
            icon: const Icon(Icons.save_outlined),
            label: Text(l10n.saveNote),
          ),
        ),
      ],
    );
  }
}
