import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'expanded_prayer_controls.dart';
import 'prayer_helpers.dart';
import 'prayer_log_summary.dart';
import 'prayer_note_card.dart';

class PrayerLogCard extends ConsumerWidget {
  const PrayerLogCard({
    required this.log,
    required this.isExpanded,
    required this.onSelected,
    super.key,
  });

  final PrayerLog log;
  final bool isExpanded;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fardStatus = displayStatusForLog(log);
    final statusColor = prayerStatusColor(context, fardStatus);

    return PremiumCard(
      selected: isExpanded,
      accent: statusColor,
      onTap: onSelected,
      padding: EdgeInsets.all(isExpanded ? AppSpacing.lg : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PrayerLogSummary(
            log: log,
            isExpanded: isExpanded,
            status: fardStatus,
            onNotePressed: () => showPrayerNoteSheet(context, ref, log),
          ),
          if (isExpanded) ...[
            const SizedBox(height: AppSpacing.lg),
            ExpandedPrayerControls(log: log),
          ],
        ],
      ),
    );
  }
}
