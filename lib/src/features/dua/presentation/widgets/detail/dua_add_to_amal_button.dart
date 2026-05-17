import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DuaAddToAmalButton extends StatelessWidget {
  const DuaAddToAmalButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return IconButton(
      tooltip: l10n.addDuaToDailyAmal,
      onPressed: onPressed,
      icon: Icon(Icons.playlist_add_check_rounded, color: context.tokens.dua),
    );
  }
}
