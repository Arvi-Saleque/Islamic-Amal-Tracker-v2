import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../daily_amal/models/amal_time_group.dart';
import '../daily_amal/providers/amal_view_controller.dart';
import 'time_entries.dart';

/// How many items are "any time" (no routine time) on a page.
int anytimeItemCount(List<TimeSectionItems> sections) => sections
    .where((section) => section.time == null)
    .fold(0, (sum, section) => sum + section.items.length);

/// Whether a by-time view should point at the "any time" items: a prayer
/// is open (not "all", not "any time") and the page has some.
bool showAnytimeMoreHint(AmalViewChoice choice, int anytimeCount) =>
    !choice.isAll && choice.group != AmalTimeGroup.anytime && anytimeCount > 0;

/// Under a prayer's items: "যেকোনো সময়ের আরও ১৪টি আছে · দেখুন", a tap opens
/// the "any time" tab. A user whose own items have no time saw only the
/// challenge's timed items after joining and thought the rest were gone
/// (the owner, 2026-12-08); the prayers stay apart, nothing is mixed in.
class AnytimeMoreHint extends StatelessWidget {
  const AnytimeMoreHint({
    required this.count,
    required this.onTap,
    this.accent,
    super.key,
  });

  final int count;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = this.accent ?? tokens.amal;
    final text = Theme.of(context).textTheme;
    final number = AppTimeFormatter.localizeDigits('$count', l10n.localeName);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Material(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: InkWell(
          key: const ValueKey('anytime-more-hint'),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, size: 18, color: accent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.timeAnytimeMore(number),
                    style: text.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                Text(
                  l10n.timeAnytimeMoreAction,
                  style: text.labelLarge?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
