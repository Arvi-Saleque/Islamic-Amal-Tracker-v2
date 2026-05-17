import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class ReadingDurationField extends StatelessWidget {
  const ReadingDurationField({required this.durationController, super.key});

  final TextEditingController durationController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumNumberField(
      controller: durationController,
      labelText: l10n.durationMinutes,
    );
  }
}
