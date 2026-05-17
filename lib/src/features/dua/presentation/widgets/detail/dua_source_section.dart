import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../detail_text_block.dart';

class DuaSourceSection extends StatelessWidget {
  const DuaSourceSection({required this.sourceReference, super.key});

  final String sourceReference;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DetailTextBlock(title: l10n.source, value: sourceReference);
  }
}
