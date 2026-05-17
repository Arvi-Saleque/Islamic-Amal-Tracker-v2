import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class TimelineAmalCheckbox extends StatelessWidget {
  const TimelineAmalCheckbox({
    required this.isCompleted,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    super.key,
  });

  final bool isCompleted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SizedBox(
      width: 36,
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: 2,
              color: isFirst
                  ? tokens.cardBackground.withValues(alpha: 0)
                  : tokens.outlineSubtle,
            ),
          ),
          PremiumTimelineCheck(
            isCompleted: isCompleted,
            onTap: onTap,
            accent: tokens.amal,
          ),
          Expanded(
            child: Container(
              width: 2,
              color: isLast
                  ? tokens.cardBackground.withValues(alpha: 0)
                  : tokens.outlineSubtle,
            ),
          ),
        ],
      ),
    );
  }
}
