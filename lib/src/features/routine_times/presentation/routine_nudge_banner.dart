import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'routine_nudge_sync.dart';

/// On the routine page: a card offering automatic reminders while they are
/// off (until put away), else a row with their switch.
class RoutineNudgeBanner extends ConsumerWidget {
  const RoutineNudgeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(routineNudgeSettingsProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final hidden = ref.watch(routineNudgeCardHiddenProvider);

    if (!settings.on && !hidden) {
      return PremiumCard(
        accent: tokens.primaryAccent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: tokens.primaryAccent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.routineNudgeCardTitle,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.routineNudgeCardBody,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      ref.read(routineNudgeCardHiddenProvider.notifier).hide(),
                  child: Text(l10n.routineNudgeNotNow),
                ),
                const SizedBox(width: AppSpacing.sm),
                PremiumPillButton(
                  label: l10n.routineNudgeTurnOn,
                  leadingIcon: Icons.notifications_active_rounded,
                  accentColor: tokens.primaryAccent,
                  onPressed: () => setRoutineNudgesOn(ref, true),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(
        Icons.notifications_active_outlined,
        color: settings.on ? tokens.primaryAccent : tokens.textMuted,
      ),
      title: Text(l10n.routineNudgeOnLabel),
      subtitle: Text(l10n.routineNudgeOnHint),
      value: settings.on,
      onChanged: (on) => setRoutineNudgesOn(ref, on),
    );
  }
}
