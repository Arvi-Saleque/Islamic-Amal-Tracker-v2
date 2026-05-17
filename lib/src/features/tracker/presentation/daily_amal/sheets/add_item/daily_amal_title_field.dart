import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class DailyAmalTitleField extends StatelessWidget {
  const DailyAmalTitleField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumTextField(
      controller: controller,
      textInputAction: TextInputAction.done,
      labelText: l10n.itemName,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return l10n.itemNameRequired;
        }
        return null;
      },
    );
  }
}
