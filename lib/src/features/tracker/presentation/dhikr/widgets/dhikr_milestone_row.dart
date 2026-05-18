import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme_tokens.dart';

class DhikrMilestoneRow extends StatelessWidget {
  const DhikrMilestoneRow({
    required this.completed,
    required this.target,
    super.key,
  });

  final int completed;
  final int target;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    
    List<int> milestones;
    if (target > 66) {
      milestones = [0, 33, 66, target];
    } else if (target > 33) {
      milestones = [0, 33, target];
    } else if (target > 0) {
      milestones = [0, target];
    } else {
      // Endless mode
      final currentBase = (completed ~/ 33) * 33;
      milestones = [currentBase, currentBase + 33, currentBase + 66, currentBase + 99];
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: milestones.map((m) {
        final reached = completed >= m;
        return _MilestoneBead(
          value: m,
          reached: reached,
          tokens: tokens,
        );
      }).toList(),
    );
  }
}

class _MilestoneBead extends StatelessWidget {
  const _MilestoneBead({
    required this.value,
    required this.reached,
    required this.tokens,
  });

  final int value;
  final bool reached;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final color = reached ? tokens.dhikrAccent : tokens.textMuted;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached ? color : tokens.cardBackgroundSoft,
            border: Border.all(
              color: reached ? color : tokens.borderColor,
              width: 2,
            ),
            boxShadow: reached
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 4,
                      spreadRadius: 1,
                    )
                  ]
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '$value',
          style: textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: reached ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
