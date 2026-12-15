import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// A coloured circle with a progress ring, a label and a short status
/// under it. Used by Home's quick actions and the More page.
class RingCircle extends StatelessWidget {
  const RingCircle({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
    super.key,
    this.status,
    this.progress,
    this.size = 60,
    this.highlight = false,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String? status;

  /// 0..1 for the ring; null draws only a faint full ring.
  final double? progress;
  final double size;

  /// A dot on the circle (e.g. a timer running).
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final value = progress?.clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label: status == null ? label : '$label, $status',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.square(
                        dimension: size,
                        child: CircularProgressIndicator(
                          value: value ?? 0,
                          strokeWidth: 3.5,
                          strokeCap: StrokeCap.round,
                          backgroundColor: color.withValues(alpha: 0.16),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                      Container(
                        width: size - 14,
                        height: size - 14,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(icon, color: color, size: size * 0.40),
                      ),
                      if (highlight)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.cardBackground,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                if (status != null && status!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    status!,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: tokens.textMuted,
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
