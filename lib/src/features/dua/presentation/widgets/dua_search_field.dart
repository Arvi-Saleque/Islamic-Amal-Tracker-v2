import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class DuaSearchField extends StatelessWidget {
  const DuaSearchField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumSearchField(
      controller: controller,
      hintText: l10n.duaSearchHint,
      clearTooltip: l10n.clearSearch,
    );
  }
}
