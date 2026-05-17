import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import 'daily_amal_motivation_strip.dart';
import 'daily_amal_stat_row.dart';

class DailyAmalProgressSummary extends StatelessWidget {
  const DailyAmalProgressSummary({
    required this.completed,
    required this.total,
    super.key,
  });

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final progress = total == 0 ? 0.0 : completed / total;
    final percent = (progress * 100).round();

    return PremiumProgressCard(
      title: l10n.todaysProgress,
      subtitle: l10n.amongTotalAmal(total),
      progress: progress,
      icon: Icons.checklist_rounded,
      accent: tokens.amalAccent,
      valueLabel: '$percent%',
      metrics: [
        DailyAmalStatRow(completed: completed, total: total),
        const DailyAmalMotivationStrip(),
      ],
    );
  }
}
