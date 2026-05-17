import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class PrayerLocationSection extends StatelessWidget {
  const PrayerLocationSection({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumTextField(
      controller: controller,
      labelText: l10n.prayerLocationLabel,
      textInputAction: TextInputAction.next,
    );
  }
}
