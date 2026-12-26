import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/amal_challenge_service.dart';

/// A thin line on the Home card while the tester's "see it as users will"
/// switch is on, so the tester never takes it for the real start. Users
/// never see it (the switch is in the tester's Settings only).
class ChallengeLiveViewBanner extends ConsumerWidget {
  const ChallengeLiveViewBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final color = tokens.infoColor;
    return Container(
      key: const ValueKey('challenge-live-view-banner'),
      padding: const EdgeInsets.fromLTRB(10, 2, 2, 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.science_outlined, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.challenge2LiveViewBanner,
              style: text.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('challenge-live-view-off'),
            style: TextButton.styleFrom(
              foregroundColor: color,
              minimumSize: const Size(48, 36),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () =>
                ref.read(challengeLiveViewProvider.notifier).set(false),
            child: Text(l10n.challenge2LiveViewOff),
          ),
        ],
      ),
    );
  }
}
