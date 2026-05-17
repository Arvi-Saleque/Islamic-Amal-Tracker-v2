import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../models/daily_amal_preset_item.dart';
import '../../widgets/timeline/timeline_amal_item.dart';

class DailyAmalPresetItemTile extends StatelessWidget {
  const DailyAmalPresetItemTile({required this.item, super.key});

  final DailyAmalPresetItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(dailyAmalIconForKey(item.iconKey), size: AppIconSizes.sm),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
