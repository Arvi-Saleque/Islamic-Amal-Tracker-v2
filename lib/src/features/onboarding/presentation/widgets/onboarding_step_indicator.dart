import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

class OnboardingStepIndicator extends StatelessWidget {
  const OnboardingStepIndicator({
    required this.count,
    required this.selectedIndex,
    required this.accent,
    super.key,
  });

  final int count;
  final int selectedIndex;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        for (var index = 0; index < count; index++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 6,
              decoration: BoxDecoration(
                color: index <= selectedIndex ? accent : tokens.dividerColor,
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
            ),
          ),
          if (index < count - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}
