import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class ReadingTitleField extends StatelessWidget {
  const ReadingTitleField({
    required this.titleController,
    required this.validator,
    super.key,
  });

  final TextEditingController titleController;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumTextField(
      controller: titleController,
      textInputAction: TextInputAction.next,
      labelText: l10n.readingPlanName,
      validator: validator,
    );
  }
}
