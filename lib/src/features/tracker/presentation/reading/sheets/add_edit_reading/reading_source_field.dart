import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class ReadingSourceField extends StatelessWidget {
  const ReadingSourceField({required this.sourceController, super.key});

  final TextEditingController sourceController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumTextField(
      controller: sourceController,
      labelText: l10n.sourceName,
      hintText: l10n.sourceNameHint,
      prefixIcon: Icons.menu_book_rounded,
      textInputAction: TextInputAction.next,
    );
  }
}
