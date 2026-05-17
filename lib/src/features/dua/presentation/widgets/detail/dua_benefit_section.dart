import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../detail_text_block.dart';

class DuaBenefitSection extends StatelessWidget {
  const DuaBenefitSection({required this.benefitNote, super.key});

  final String? benefitNote;

  @override
  Widget build(BuildContext context) {
    final note = benefitNote;
    if (note == null) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        const SizedBox(height: AppSpacing.md),
        DetailTextBlock(title: l10n.note, value: note),
      ],
    );
  }
}
