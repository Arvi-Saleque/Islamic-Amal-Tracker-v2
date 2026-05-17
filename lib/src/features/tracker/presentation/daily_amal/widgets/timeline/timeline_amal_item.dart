import 'package:flutter/material.dart';

import '../../../../../../core/database/app_database.dart';
import 'timeline_amal_checkbox.dart';
import 'timeline_amal_content.dart';

class TimelineAmalItem extends StatelessWidget {
  const TimelineAmalItem({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onReminder,
    required this.onRemove,
    required this.onChanged,
    super.key,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onReminder;
  final VoidCallback onRemove;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TimelineAmalCheckbox(
            isCompleted: isCompleted,
            isFirst: isFirst,
            isLast: isLast,
            onTap: () => onChanged(!isCompleted),
          ),
          TimelineAmalContent(
            item: item,
            category: category,
            isCompleted: isCompleted,
            icon: dailyAmalIconForKey(item.iconKey),
            onTap: () => onChanged(!isCompleted),
            onLongPress: onEdit,
            onEdit: onEdit,
            onReminder: onReminder,
            onRemove: onRemove,
          ),
        ],
      ),
    );
  }
}

IconData dailyAmalIconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.repeat_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    _ => Icons.checklist_rounded,
  };
}
