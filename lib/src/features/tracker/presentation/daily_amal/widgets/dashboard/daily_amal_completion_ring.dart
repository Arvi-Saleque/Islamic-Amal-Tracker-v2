import 'package:flutter/material.dart';

import '../../../../../../shared/widgets/premium_widgets.dart';

class DailyAmalCompletionRing extends StatelessWidget {
  const DailyAmalCompletionRing({
    required this.percent,
    required this.accent,
    super.key,
  });

  final int percent;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return PremiumMetricChip(
      icon: Icons.insights_rounded,
      label: '$percent%',
      accent: accent,
    );
  }
}
