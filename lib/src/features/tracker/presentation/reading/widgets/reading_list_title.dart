import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class ReadingListTitle extends StatelessWidget {
  const ReadingListTitle({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumSectionTitle(label: l10n.readingList);
  }
}
