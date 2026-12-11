import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';

/// "আমল চ্যালেঞ্জ" on the challenge's own dhikr cards, so a user sees which
/// cards count (the owner, 2026-12-11: visible, not only in the data).
class ChallengeCardBadge extends StatelessWidget {
  const ChallengeCardBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final color = tokens.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events_rounded, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            l10n.challengeCardBadge,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

/// Says that a challenge card's count and times are fixed until the
/// challenge ends.
void showChallengeCardLocked(BuildContext context) =>
    _tell(context, AppLocalizations.of(context).challengeCardLocked);

/// Says that a challenge card can't be removed until the challenge ends.
void showChallengeCardNoRemove(BuildContext context) =>
    _tell(context, AppLocalizations.of(context).challengeCardNoRemove);

void _tell(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}
