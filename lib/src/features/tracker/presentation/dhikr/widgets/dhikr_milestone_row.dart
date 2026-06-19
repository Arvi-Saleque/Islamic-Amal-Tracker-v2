import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';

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
    if (target == 0) {
      // Endless mode
      final currentBase = (completed ~/ 33) * 33;
      milestones = [
        currentBase,
        currentBase + 33,
        currentBase + 66,
        currentBase + 99,
      ];
    } else if (target <= 33) {
      milestones = [0, target];
    } else if (target <= 66) {
      milestones = [0, 33, target];
    } else if (target <= 100) {
      milestones = [0, 33, 66, target];
    } else {
      final step = target ~/ 3;
      milestones = [0, step, step * 2, target];
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // Connecting lines
          Positioned(
            top:
                6.5, // Center of 14px bead (approx 7, adjusting for visual center)
            left: 14,
            right: 14,
            child: Row(
              children: List.generate(milestones.length - 1, (i) {
                final reached =
                    completed >= milestones[i] &&
                    completed >= milestones[i + 1];
                return Expanded(
                  child: Container(
                    height: 1.5,
                    color: reached
                        ? tokens.dhikrAccent.withValues(alpha: 0.5)
                        : tokens.borderColor.withValues(alpha: 0.2),
                  ),
                );
              }),
            ),
          ),
          // Beads
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: milestones.map((m) {
              final reached = completed >= m;
              return _MilestoneBead(value: m, reached: reached, tokens: tokens);
            }).toList(),
          ),
        ],
      ),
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
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached ? color : tokens.cardBackground,
            gradient: reached
                ? RadialGradient(
                    colors: [color.withValues(alpha: 0.7), color],
                    center: const Alignment(-0.3, -0.3),
                  )
                : null,
            border: Border.all(
              color: reached
                  ? color.withValues(alpha: 0.8)
                  : tokens.borderColor,
              width: 1.5,
            ),
            boxShadow: reached
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 6,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.05),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppTimeFormatter.localizeDigits(
            '$value',
            AppLocalizations.of(context).localeName,
          ),
          style: textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: reached ? FontWeight.w700 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
