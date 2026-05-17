import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class CountPill extends StatelessWidget {
  const CountPill({
    required this.completed,
    required this.target,
    required this.selected,
    super.key,
  });

  final int completed;
  final int target;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumSelectablePill(
      label: target == 0 ? '$completed' : '$completed/$target',
      selected: selected,
      accent: tokens.dhikr,
      dense: true,
    );
  }
}
