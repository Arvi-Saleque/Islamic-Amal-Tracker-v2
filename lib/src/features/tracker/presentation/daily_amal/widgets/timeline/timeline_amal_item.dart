import 'package:flutter/material.dart';

import '../../../../../../core/database/app_database.dart';
import 'timeline_amal_checkbox.dart';
import 'timeline_amal_content.dart';

class TimelineAmalItem extends StatefulWidget {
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
    this.index = 0,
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
  final int index;

  @override
  State<TimelineAmalItem> createState() => _TimelineAmalItemState();
}

class _TimelineAmalItemState extends State<TimelineAmalItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    // Schedule the staggered slide-in
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TimelineAmalCheckbox(
                isCompleted: widget.isCompleted,
                isFirst: widget.isFirst,
                isLast: widget.isLast,
                onTap: () => widget.onChanged(!widget.isCompleted),
              ),
              TimelineAmalContent(
                item: widget.item,
                category: widget.category,
                isCompleted: widget.isCompleted,
                icon: dailyAmalIconForKey(widget.item.iconKey),
                onTap: () => widget.onChanged(!widget.isCompleted),
                onLongPress: widget.onEdit,
                onEdit: widget.onEdit,
                onReminder: widget.onReminder,
                onRemove: widget.onRemove,
              ),
            ],
          ),
        ),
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
