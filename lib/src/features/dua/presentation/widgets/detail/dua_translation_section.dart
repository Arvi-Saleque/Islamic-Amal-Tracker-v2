import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../detail_text_block.dart';

class DuaTranslationSection extends StatelessWidget {
  const DuaTranslationSection({required this.entry, super.key});

  final DuaEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        if (entry.transliteration != null) ...[
          DetailTextBlock(
            title: l10n.transliteration,
            value: entry.transliteration!,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        DetailTextBlock(title: l10n.meaning, value: entry.englishMeaning),
        if (entry.banglaMeaning != null) ...[
          const SizedBox(height: AppSpacing.md),
          DetailTextBlock(
            title: l10n.banglaMeaning,
            value: entry.banglaMeaning!,
          ),
        ],
      ],
    );
  }
}
