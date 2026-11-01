import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import 'focus_text.dart';
import 'time_stats_providers.dart';

/// One line on the muhasabah page: the day's focused time and how much of
/// the plan (or the targets) it was. Nothing when there is neither.
class ReflectionTimeSummary extends ConsumerWidget {
  const ReflectionTimeSummary({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final value = ref.watch(routineTimeScoreProvider(date)).value;
    if (value == null || (value.actualSeconds == 0 && value.goalMinutes == 0)) {
      return const SizedBox.shrink();
    }
    final focused = value.actualSeconds == 0
        ? focusDigits(l10n, 0)
        : focusDuration(l10n, value.actualSeconds);
    final text = value.goalMinutes == 0
        ? l10n.reflectionFocusLine(focused)
        : l10n.reflectionFocusOfPlan(
            focused,
            plannerDuration(l10n, value.goalMinutes),
            focusDigits(
              l10n,
              (value.actualSeconds / 60 / value.goalMinutes * 100).round(),
            ),
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumInfoStrip(
        icon: Icons.timer_outlined,
        accent: tokens.primaryAccent,
        child: Text(text),
      ),
    );
  }
}
