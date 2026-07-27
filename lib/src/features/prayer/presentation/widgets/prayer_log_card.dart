import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/expanded_prayer_log_controller.dart';
import 'expanded_prayer_controls.dart';
import 'prayer_helpers.dart';
import 'prayer_log_summary.dart';

class PrayerLogCard extends ConsumerWidget {
  const PrayerLogCard({
    required this.log,
    required this.timeOfDay,
    required this.isExpanded,
    required this.onSelected,
    super.key,
  });

  final PrayerLog log;
  final TimeOfDay? timeOfDay;
  final bool isExpanded;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fardStatus = displayStatusForLog(log);
    final goldColor = tokens.primaryAccent;

    // Warm, beautiful color palette matching the mockup
    final cardBg = isExpanded
        ? tokens.cardBackgroundSoft
        : tokens.cardBackground;

    final borderColor = isExpanded
        ? goldColor.withValues(alpha: 0.8)
        : (isDark
              ? tokens.borderColor
              : tokens.mutedAccent.withValues(alpha: 0.4));

    final radius = BorderRadius.circular(24);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelected,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: radius,
            border: Border.all(
              color: borderColor,
              width: isExpanded ? 1.2 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(
                  alpha: isDark ? 0.2 : 0.03,
                ),
                blurRadius: isExpanded ? 20 : 12,
                offset: Offset(0, isExpanded ? 10 : 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: isExpanded ? AppSpacing.lg : AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PrayerLogSummary(
                        log: log,
                        timeOfDay: timeOfDay,
                        isExpanded: isExpanded,
                        status: fardStatus,
                      ),
                      if (isExpanded) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Listener(
                          onPointerDown: (_) {
                            ref
                                .read(expandedPrayerLogIdProvider.notifier)
                                .lock(log.id);
                          },
                          child: ExpandedPrayerControls(log: log),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isExpanded)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 4.5,
                      decoration: BoxDecoration(
                        color: goldColor,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(24),
                          bottomLeft: Radius.circular(24),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
