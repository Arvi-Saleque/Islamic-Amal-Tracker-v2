import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class ReadingNoteField extends StatelessWidget {
  const ReadingNoteField({required this.noteController, super.key});

  final TextEditingController noteController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumTextField(
      controller: noteController,
      minLines: 2,
      maxLines: 4,
      labelText: l10n.readingNote,
    );
  }
}
