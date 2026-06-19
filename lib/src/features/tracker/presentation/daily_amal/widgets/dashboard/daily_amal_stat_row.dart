import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../core/utils/app_time_formatter.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class DailyAmalStatRow extends StatelessWidget {
  const DailyAmalStatRow({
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

    return PremiumMetricChip(
      icon: Icons.check_circle_outline_rounded,
      label: l10n.completed,
      value: AppTimeFormatter.localizeDigits(
        '$completed/$total',
        l10n.localeName,
      ),
      color: tokens.amalAccent,
    );
  }
}
